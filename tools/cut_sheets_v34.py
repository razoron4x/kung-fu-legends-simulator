"""Cut the v34 Dreamina 3x3 icon sheets into 512px transparent PNG icons.

Each cell: estimate the background colour from the cell border, flood-fill the background
from the border (so white inside the art stays), soften the edge, drop small stray blobs
(cell numbers, the AI watermark), then crop to the art and fit it in a 512x512 canvas.
Usage: py -3 tools/cut_sheets_v34.py
"""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

ICONS = Path(__file__).resolve().parent.parent / "assets" / "art" / "icons"
DIR = ICONS / "v34"
V35 = ICONS / "v35"
OUT = 512

SHEETS = {
    "sheet1.jpeg": ["pet_lotus_koi", "pet_dawn_crane", "pet_void_panda",
                    "pet_sun_kirin", "pet_eclipse_fox", "pet_heaven_phoenix",
                    "pet_sun_emperor_dragon", "egg_lotus", "star_sun"],
    "sheet2.jpeg": ["sword_dawnpetal", "sword_lotus_glaive", "sword_voidpetal",
                    "sword_phoenix_plume", "sword_heaven_staffblade", "sword_eclipse_crown",
                    "sword_sunthrone", "sword_eternal_sun", "chest_sky6"],
    "sheet3.jpeg": ["style_dawn_lotus", "style_void_serpent", "style_golden_crane",
                    "style_phoenix_emperor", "style_eclipse_monk", "style_eternal_sun",
                    "aura_voidflame", "aura_sunlotus", "aura_heaven_wings"],
    "sheet4.jpeg": ["chest_sunvault", "chest_daily7", "belt_dawn",
                    "belt_golden_lotus", "belt_sunfire", "belt_heavenly",
                    "belt_eternal_sun", "element_void", "element_solar"],
    # second v34 batch: new sword looks (A, B, C), Starfall pets, Moonwell styles, belts + v35 store icons.
    # None = an empty or unused cell.
    "swords_a.jpeg": ["sword_moonwell_katana", "sword_starfall_rapier", "sword_lunar_glaive",
                      "sword_nebula_cleaver", "sword_comet_scythe", "sword_astral_staffblade",
                      "sword_celestial_halo", None, None],
    "swords_b.jpeg": ["sword_dawnpetal", "sword_lotus_glaive", "sword_voidpetal",
                      "sword_phoenix_plume", "sword_heaven_staffblade", "sword_eclipse_crown",
                      "sword_sunthrone", "sword_eternal_sun", "sword_cosmic_eternity"],
    "swords_c.jpeg": ["sword_cinder", "sword_forgeheart", "sword_magma_king",
                      "sword_tidecutter", "sword_snowpetal", "sword_thunderfang",
                      "sword_skysplitter", "sword_legend", None],
    "pets_d.jpeg": ["pet_moon_bunny", "pet_spore_owl", "pet_astral_fox",
                    "pet_nebula_kirin", "pet_starlight_phoenix", "pet_cosmic_dragon",
                    "pet_moonwell_spirit", "pet_lotus_koi", "pet_dawn_crane"],
    "styles_e.jpeg": ["style_moonwell_palm", "style_starlight_crane", "style_nebula_fist",
                      "style_astral_mantis", "style_lunar_dragon", "style_cosmic_sovereign",
                      "aura_moonwell", "element_cosmic", None],
    "belts_f.jpeg": ["belt_moonwell", "belt_starlight", "belt_nebula",
                     "belt_astral", "belt_cosmic_master", "pass_lucky",
                     "product_lucky_potion", "product_power_hour", "product_season_premium"],
    "../v35/season_g.jpeg": ["pet_snow_lantern_fox", "pet_frostjade_owl", "pet_winter_jade_dragon",
                             "skin_winter_wanderer", "skin_frostjade_emperor", None, None, None, None],
}
# these sheets draw thin grid lines between cells: cut further in
WIDE_INSET = {"pets_d.jpeg", "../v35/season_g.jpeg"}
V35_KEYS = {"pass_lucky", "product_lucky_potion", "product_power_hour", "product_season_premium",
            "pet_snow_lantern_fox", "pet_frostjade_owl", "pet_winter_jade_dragon",
            "skin_winter_wanderer", "skin_frostjade_emperor"}


def out_path(name: str) -> Path:
    return (V35 if name in V35_KEYS else DIR) / f"{name}.png"


# soft glow that runs to the cell edge: fade it out in a circle instead of a square
GLOWY = {"aura_heaven_wings", "aura_sunlotus", "style_eternal_sun", "style_dawn_lotus", "belt_heavenly",
         "belt_eternal_sun", "star_sun", "element_solar", "pet_sun_emperor_dragon", "egg_lotus",
         "sword_eternal_sun", "pet_heaven_phoenix", "style_phoenix_emperor", "style_eclipse_monk"}
# belts: the white hole inside the loop is background too
HOLES = {"belt_dawn", "belt_golden_lotus", "belt_sunfire", "belt_heavenly", "belt_eternal_sun",
         "belt_moonwell", "belt_starlight", "belt_nebula", "belt_astral", "belt_cosmic_master"}


# art painted on a full background (dark scenes, white fox on snow): keep the scene as a round badge
BADGE = {"style_starlight_crane", "style_lunar_dragon", "style_cosmic_sovereign",
         "pet_snow_lantern_fox", "pet_frostjade_owl", "pet_winter_jade_dragon",
         "skin_winter_wanderer", "skin_frostjade_emperor"}


def badge_cell(cell: np.ndarray) -> Image.Image:
    h, w, _ = cell.shape
    yy, xx = np.mgrid[0:h, 0:w]
    r = np.hypot((yy - h / 2) / (h / 2), (xx - w / 2) / (w / 2))
    alpha = np.clip((0.97 - r) / 0.03, 0, 1)
    rgba = np.dstack([cell.astype(np.float32), alpha * 255]).astype(np.uint8)
    return Image.fromarray(rgba, "RGBA").resize((OUT, OUT), Image.LANCZOS)


def cut_cell(cell: np.ndarray, name: str, cut_bottom: int | None = None) -> Image.Image:
    if name in BADGE:
        return badge_cell(cell)
    h, w, _ = cell.shape
    rgb = cell.astype(np.float32)
    border = np.concatenate([rgb[:4].reshape(-1, 3), rgb[-4:].reshape(-1, 3),
                             rgb[:, :4].reshape(-1, 3), rgb[:, -4:].reshape(-1, 3)])
    bg = np.median(border, axis=0)
    dist = np.sqrt(((rgb - bg) ** 2).sum(axis=2))

    # background = pixels close to the bg colour that connect to the cell edge
    near = dist < 38
    lab, _ = ndimage.label(near)
    edge_labels = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
    bgmask = np.isin(lab, list(edge_labels))
    if name in HOLES:
        white = np.sqrt(((rgb - 255) ** 2).sum(axis=2)) < 30
        hl, hn = ndimage.label(white & ~bgmask)
        if hn:
            sizes = ndimage.sum(np.ones_like(hl), hl, range(1, hn + 1))
            cents = ndimage.center_of_mass(np.ones_like(hl), hl, range(1, hn + 1))
            for k, (s, (cy, cx)) in enumerate(zip(sizes, cents), 1):
                # only the hole inside the loop (upper middle), not white silk tails
                if s > h * w * 0.01 and 0.15 * h < cy < 0.5 * h and 0.3 * w < cx < 0.7 * w:
                    bgmask |= hl == k

    # soft alpha: fully opaque away from the background, ramp over the colour distance near it
    alpha = np.clip((dist - 10) / 45, 0, 1)
    alpha[~bgmask] = 1.0
    grown = ndimage.binary_dilation(~bgmask, iterations=2)
    alpha[~grown] = 0.0

    if name in GLOWY:
        yy, xx = np.mgrid[0:h, 0:w]
        r = np.hypot((yy - h / 2) / (h / 2), (xx - w / 2) / (w / 2))
        vig = np.clip((1.0 - r) / 0.18, 0, 1)
        pale = np.sqrt(((rgb - 255) ** 2).sum(axis=2)) < 120
        alpha = np.where(pale, alpha * vig, alpha)
    if cut_bottom is not None:  # the "Dreamina AI" watermark sits along the sheet's bottom-right
        ramp = np.clip((cut_bottom - np.arange(h)) / 30, 0, 1)
        alpha = alpha * ramp[:, None]

    # keep the main art: drop small separate blobs (numbers, watermark)
    solid = alpha > 0.5
    lab2, n = ndimage.label(solid)
    if n > 1:
        sizes = ndimage.sum(solid, lab2, range(1, n + 1))
        big = sizes.max()
        keep = np.zeros(n + 1, bool)
        keep[1:] = sizes >= big * 0.04
        keepmask = ndimage.binary_dilation(keep[lab2], iterations=6)
        alpha[~keepmask] = 0.0

    # un-blend the background from soft edge pixels so no white halo remains
    a3 = alpha[..., None]
    fg = np.where(a3 > 0.02, (rgb - bg * (1 - a3)) / np.maximum(a3, 0.02), rgb)
    fg = np.clip(fg, 0, 255)
    rgba = np.dstack([fg, alpha * 255]).astype(np.uint8)
    img = Image.fromarray(rgba, "RGBA")

    box = img.getchannel("A").point(lambda v: 255 if v > 8 else 0).getbbox()
    if box:
        img = img.crop(box)
    side = int(max(img.size) * 1.06)
    canvas = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    canvas.paste(img, ((side - img.width) // 2, (side - img.height) // 2))
    return canvas.resize((OUT, OUT), Image.LANCZOS)


def main(only=None):
    for sheet, names in SHEETS.items():
        if only and sheet not in only:
            continue
        im = np.array(Image.open(DIR / sheet).convert("RGB"))
        H, W, _ = im.shape
        ch, cw = H / 3, W / 3
        inset = 0.06 if "season_g" in sheet else 0.045 if sheet in WIDE_INSET else 0.025
        for i, name in enumerate(names):
            if name is None:
                continue
            r, c = divmod(i, 3)
            y0, y1 = int(r * ch + ch * inset), int((r + 1) * ch - ch * inset)
            x0, x1 = int(c * cw + cw * inset), int((c + 1) * cw - cw * inset)
            cut = int(H * 1428 / 1536) - y0 if i == 8 else None
            cut_cell(im[y0:y1, x0:x1], name, cut).save(out_path(name))
            print("saved", name)


if __name__ == "__main__":
    import sys
    main(sys.argv[1:] or None)  # optional: sheet names to cut, e.g. swords_a.jpeg
