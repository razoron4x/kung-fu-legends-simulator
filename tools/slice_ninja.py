"""Slice Kung Fu Legends 3x3 magenta sheets. usage: slice_ninja.py <raw dir> <out dir>"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from PIL import Image
import slice_icons as S

SHEETS = {
 "swords_1": ["sword_bokken","sword_ironwind","sword_emberfang","sword_frostthorn","sword_stormcaller","sword_jadeserpent","sword_moonshard","sword_sunfall","sword_voidreaver"],
 "swords_2_styles": ["sword_dragonedge","style_wanderer","style_crane","style_tiger","style_drunken","style_thunder","style_mantis","style_lotus","style_dragon"],
 "swords_3_themed": ["sword_bamboo_blade","sword_grassreed","sword_oakheart","sword_lavafang","sword_glacier","sword_electro_edge","sword_shadowfang","sword_diamond_edge","sword_quantum_saber"],
 "elements_currency": ["element_fire","element_water","element_wind","element_earth","element_lightning","element_spirit","currency_coins","currency_chi","currency_gems"],
 "pets_1": ["pet_mochi","pet_kitsu","pet_tanuki","pet_hoot","pet_bamboo","pet_wisp","pet_dragonling","pet_kirin","pet_phoenix"],
 "pets_eggs_auras_1": ["pet_starfox","egg_meadow","egg_forge","egg_frost","egg_celestial","aura_lotus","aura_ember","aura_tidal","aura_gale"],
 "auras_ranks_1": ["aura_stone","aura_storm","aura_starfall","aura_dragonsoul","rank_1_initiate","rank_2_blade_novice","rank_3_disciple","rank_4_adept","rank_5_warden"],
 "ranks_2": ["rank_6_sentinel","rank_7_master","rank_8_grand_master","rank_9_sage","rank_10_ascendant","rank_11_dragon_sage","rank_12_immortal","currency_souls","ui_rebirth"],
 "ui_buttons": ["ui_btn_shop","ui_btn_pets","ui_btn_codes","ui_btn_boards","ui_btn_wheel","ui_btn_settings","ui_btn_rebirth","ui_btn_trade","ui_btn_map"],
 "rarity_frames": ["frame_common","frame_uncommon","frame_rare","frame_epic","frame_legendary","button_green","button_red","button_blue","button_gold"],
 "ui_panels": ["panel_window","banner_title","button_close","tab_button","bar_progress","pill_currency","sign_shop","button_round","scroll_banner"],
 "styles_2_themed": ["style_bamboo_staff","style_wood_fist","style_grass_dance","style_ice_palm","style_electro_fist","style_shadow_step","style_diamond_body","style_quantum_fist","style_supermaster"],
 "pets_2_themed": ["pet_leaf_sprout","pet_bamboo_cub","pet_lava_pup","pet_frost_penguin","pet_storm_cat","pet_shadow_wolf","pet_diamond_turtle","pet_quantum_fox","pet_demon_imp"],
 "mixed_3_demon_angel": ["sword_demon_king","sword_sorcerer_staffblade","sword_angelic","style_demon_king_sorcerer","style_angelic_wings","style_sorcerer_palm","pet_sorcerer_cat","pet_angel_dove","pet_demon_dragon"],
 "eggs_auras_2": ["egg_tempest","egg_shadow","egg_diamond","egg_demon","egg_angelic","aura_shadow","aura_diamond","aura_quantum","aura_electro"],
}
TIGHT = ("frame_","button_","panel_","banner_","tab_","bar_","pill_","sign_","scroll_")
def tight(cell, maxside=640):
    al = cell[...,3] > 24
    ys, xs = np.flatnonzero(al.any(axis=1)), np.flatnonzero(al.any(axis=0))
    im = Image.fromarray(cell[ys[0]:ys[-1]+1, xs[0]:xs[-1]+1], "RGBA")
    s = maxside/max(im.size)
    return im.resize((round(im.width*s), round(im.height*s)), Image.LANCZOS) if s<1 else im
raw, out = sys.argv[1], sys.argv[2]
os.makedirs(out, exist_ok=True)
for sheet, names in SHEETS.items():
    p = os.path.join(raw, sheet+".jpeg")
    if not os.path.exists(p): print("missing", sheet); continue
    rgba = S.key(Image.open(p))
    n=0
    for name, cell in zip(names, S.cells(rgba)):
        if not (cell[...,3]>24).any(): print("empty", name); continue
        im = tight(cell) if name.startswith(TIGHT) else S.finish(cell)
        im.save(os.path.join(out, name+".png")); n+=1
    print(sheet, n)
