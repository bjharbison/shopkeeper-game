# Shopkeeper — rules for anyone working in this repo

A touch game for a 4-5 year old who cannot read yet. Godot 4.4.1, GDScript. The Godot project is in `game/`.
`docs/DESIGN.md` describes what is built today. The approved plan for what comes next is `docs/superpowers/specs/2026-12-10-v1-design.md`; the work queue is `docs/BACKLOG.md`;
scheduled runs follow `docs/RUN_RULES.md`.

## Hard boundaries

1. **No fail state.** Nothing is lost, no timer, no score that goes down, no "wrong" buzzer. A wrong item gets a giggle, a gentle re-ask and a hint.
2. **No reading required.** Every instruction is spoken and shown as a picture. Text on screen is decoration or for the grown-up menu only.
3. **Input goes through the seam.** Game code reads `InputProvider.Pointer` (normalized 0..1) and nothing else. No `InputEvent` handling above `game/input/`.
4. **Speech goes through `scripts/audio.gd`.** Game code asks for a line by slug (`play_order`, `play_thanks`, ...). A recorded clip wins when one exists; otherwise the device's built-in speech says the same words. Nothing else calls `DisplayServer.tts_*` or plays a voice file. The words for every line live in one table (`tools/voice_lines.csv` is the source).
5. **Assets load by slug** through `scripts/assets.gd`, and a missing asset never crashes (see `docs/DESIGN.md`, "Asset naming contract"). Brian's ComfyUI art and Kokoro voice must keep dropping in with no code change.
6. **Logic does not know how it looks.** Rules live in plain scripts like `shop_model.gd`, with no nodes, textures or 2D/3D types; a view layer like `shop.gd` draws them. The art style must be swappable without touching rules or tests.
7. **Knobs live in `game/config.cfg`,** never in code: hit-box sizes, round counts, shelf size, speech rate, session length, difficulty steps.
8. **Private by construction.** No network permission, no accounts, no analytics, no ads, no purchases, no links out. Recording only when a grown-up turns it on.
9. **Kid-safe content.** Friendly, gentle, no violence, no scary characters, no brands, no real people. All text and art original or CC0.
10. **Big targets.** Anything a child must touch is at least `hit_box_size` of screen width, and stays clear of screen edges and system gesture areas.
