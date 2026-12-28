# Installing a playtest build

Checkpoint builds live on the `playtest-builds` branch of this repository (they never merge into `main`). Each folder there has a short README naming the `main` commit it was built from.

Nothing to set up: the game needs no account, no network and no install step. It keeps nothing on the computer except Godot's own settings folder.

The Android tablet build is different: it is one file under `android/` on the same branch (not in a dated folder), and it is installed like an app. See "Android tablet" at the bottom.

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

The tablet build is made on GitHub by the "Android build" workflow every time the game changes on `main`, and put on the `playtest-builds` branch only when asked. Its first publish needs the password secret of backlog item M5-1c.

0. **What is in this build.** Five shops, customers who ask for one thing or for a few of one thing ("three apples"), and help when she is stuck. No stickers, no grown-up menu and no other jobs yet.
1. **Get it.** On the tablet, open `https://github.com/bjharbison/shopkeeper-game/raw/playtest-builds/android/shopkeeper-debug.apk` in the browser. Open the downloaded file. Android asks once to allow installs from the browser: allow it, then Install. "Play Protect" may warn about an unknown developer: choose "Install anyway". It is your own build.
2. **Updating.** The same steps; it installs over the old one. Nothing is saved between sessions yet.
3. **Which build is this?** Settings → Apps → Shopkeeper shows the version `0.5.N`. `android/BUILD.txt` on `playtest-builds` says which commit N was built from.
4. **Make it hers for the session.** Turn on Android's app pinning (Settings → Security → App pinning; on some tablets "Pin windows" or "Screen pinning"), open the game, and pin it from the recent-apps screen. Home and the screen edges then do nothing until you unpin it (hold Back and Recents together, or swipe up and hold). The game cannot do this for you. Unpin before you leave the game (step 6).
5. **If it closes by itself, or the customers do not talk.** Check these and write down what you saw:
   - Does the game stay open? If it closes by itself at the start screen or at the first customer, write that down first: the speech engine was asked too early, and the fix is a longer wait. And: do you hear "Let's open a shop!" within a few seconds of the shop buttons appearing?
   - Do the customers talk? If not: Settings → System → Languages & input → Text-to-speech output. Pick "Speech Recognition & Synthesis from Google" (or the tablet's own engine), install the English voice data, and press "Play" to hear it. The game shows every order as a picture meanwhile, so she can still play.
   - Does the voice sound the same each time the game is opened?
   - Press Home in the middle of a spoken order: does the voice stop?
   - Leave it alone for four minutes: does the screen go dark, and does a touch bring the game back?
   - Turn the tablet the other way up: does the picture follow? (Auto-rotate must be on.)
6. **To leave the game:** press and hold the very top-right corner for three seconds. The game closes. Press, do not swipe: a swipe from the top edge shows Android's bars instead. What the hold does while the game is pinned was not tried; if the game comes straight back, unpin first.
7. **What it can and cannot do:** it asks for no permissions, it never uses the network, and nothing leaves the tablet.
8. **What to write down for the runs** in `docs/PLAYTEST_NOTES.md` (or tell Claude in chat): the tablet's make, size and Android version; whether she could grab and carry things; anything the screen did that she did not mean (a menu sliding in, the game vanishing); and what she did: what she liked, where she got stuck, what bored her (backlog M3-16).
