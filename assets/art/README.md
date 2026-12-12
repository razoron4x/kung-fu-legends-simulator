# Kung Fu Legends art (2D)
Icons: `assets/art/icons/<kind>_<id>.png` (transparent, 384px; frames/buttons/panels are tight-cropped, up to 640px wide).
Kinds: sword, style, pet, egg, aura, element, currency, rank, ui_btn, frame, button, panel, banner, tab, bar, pill, sign, scroll.
Ids match `Config` where they exist (bokken, crane, mochi, meadow, lotus, fire...). Themed extras (bamboo, grass, lava, glacier, electro, shadow, diamond, quantum, demon, sorcerer, angelic, supermaster) are listed in docs/ART_ITEMS.md.
Raw Gemini sheets: `assets/art/raw/`. Re-slice: `python3 tools/slice_ninja.py assets/art/raw assets/art/icons`.
Pending: eggs_auras_2 sheet (tempest, shadow, diamond, demon, angelic eggs + shadow, diamond, quantum, electro auras) once Gemini's image limit resets.

## Later batches (2026-12-12)
Belts (belt_*), blades, styles, Mythic/Ultra Mythic pets, skins, passes, products, earned auras, realm emblems and the island-unlock banner. `thumbs512/` holds the 512px navy pass and product thumbnails for the Roblox pass pages. Uploaded ids live in `assets/ids.json` and `src/shared/ArtIds.luau`.
