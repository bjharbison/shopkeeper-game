# Installing a playtest build

Checkpoint builds live on the `playtest-builds` branch of this repository (they never merge into `main`). Each folder there has a short README naming the `main` commit it was built from.

Nothing to set up: the game needs no account, no network and no install step. It keeps nothing on the computer except Godot's own settings folder.

## Windows (64-bit)

1. On GitHub, open the `playtest-builds` branch, then the newest folder, and download `shopkeeper-*-windows-x86_64.zip` (the "Download raw file" button).
2. Right-click the zip → **Extract All…** Keep `Shopkeeper.exe` and `Shopkeeper.pck` together in the same folder.
3. Double-click `Shopkeeper.exe`. Windows SmartScreen may say "Windows protected your PC", because the build is not signed: **More info → Run anyway**.
4. It opens in a window; maximise it. To quit: hold the very top-right corner of the game for about three seconds (the grown-up exit), or close the window.

A touch-screen laptop is the closest thing to her tablet. With a mouse, a click-and-drag is a finger.

## Linux (x86_64)

1. Download `shopkeeper-*-linux-x86_64.zip` from the same folder and unzip it.
2. `chmod +x Shopkeeper.x86_64`, then run `./Shopkeeper.x86_64`. Keep the `.pck` beside it.

## If something looks wrong

- Only coloured boxes or no shops: the build lost its data files. Write it in `docs/PLAYTEST_NOTES.md`; the next run will look (the build was checked for exactly this before it was published).
- No voice: the game speaks with the computer's built-in voice. On Windows that is on by default; check the volume. Recorded voice clips come later from Brian's Mac.

## Android tablet

Not yet: the APK arrives with milestone M5 (`docs/specs/M5-2b.md` adds that section here).
