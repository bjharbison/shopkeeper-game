# Shopkeeper playtest builds


This branch holds checkpoint builds only and never merges into `main`. Newest: `m2/`. The rest of this page is its README.
Built from `main` at `e1572f4` with Godot 4.4.1 (release templates). How to run it: `docs/INSTALL.md`.

- `shopkeeper-m2-windows-x86_64.zip` — `Shopkeeper.exe` + `Shopkeeper.pck` (unsigned; SmartScreen: More info → Run anyway)
- `shopkeeper-m2-linux-x86_64.zip` — `Shopkeeper.x86_64` + `Shopkeeper.pck`

Checked before publishing: the Linux build, run headless with no project beside it, finds the same pictures, sounds and data as the project (`ASSETS data=files themes=5 sprites=53/53 backgrounds=6/6 sfx=6/6 voice=0/89 config=yes`) and the bot finishes a whole session from it. The Windows build was exported the same way but could not be started in the cloud.

## What is in it

Five shops to pick from by picture on the start screen, ten drawn customers who ask out loud (the computer's own voice) and show what they want in a bubble, help that grows if she waits or picks the wrong thing, coins in the till. Sounds are still beeps.

## What to watch when she plays

1. **The start screen:** can she pick a shop on her own, from the pictures and the names said aloud?
2. **The help:** when she waits or picks the wrong thing, does the repeat, the wiggle and the dimming get her to the right thing without a grown-up — and without it feeling like she got it wrong?
3. **Drag or tap:** does she drag the thing to the customer, or tap it and then the customer? Either works; note which she reaches for.

Write what happened in `docs/PLAYTEST_NOTES.md` on `main`.
