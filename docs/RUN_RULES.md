# Rules for scheduled runs

These runs are unattended. Nobody is watching. Never ask a question: take the most reasonable reading, write the call and the reason in `docs/RUNLOG.md`, and finish. Two exceptions: an action that cannot be undone and could reasonably go either way, and anything marked `[BRIAN]` in the backlog. Prepare those, describe them in the report, and leave them for Brian.

There are two runs a day: the **Design run** (5:48 AM ET) and the **Build run** (6:52 PM ET).

## Start of every run

1. Clone `bjharbison/shopkeeper-game` (push access), check out `main`, set `git config user.name "Claude"`, `user.email "noreply@anthropic.com"`.
2. Read, in order: `CLAUDE.md`, `README.md`, `docs/DESIGN.md`, `docs/superpowers/specs/2026-12-10-v1-design.md`, `docs/BACKLOG.md`, the last 6 entries of `docs/RUNLOG.md`, `docs/PLAYTEST_NOTES.md`, `docs/PLAYTEST.md`, then `docs/ARCHITECTURE.md` and `docs/LEARNING.md` once they exist.
3. Get Godot 4.4.1: download `Godot_v4.4.1-stable_linux.x86_64.zip` from `https://github.com/godotengine/godot/releases/download/4.4.1-stable/`, unzip outside the repo, export `GODOT_BIN`. Only GitHub is reachable from the shell; do not try other hosts, and do not try pip or npm installs.
4. `git fetch origin` and list remote branches. If an unmerged `run/*` branch exists, finishing or fixing it is the first job. Exception: a branch whose last commit is less than 3 hours old may belong to a run in progress; leave it alone.
5. Run `bash tools/run_tests.sh`. If `main` is red, fixing `main` is the first job.

## Picking work

- Take the top item in `docs/BACKLOG.md` that is not done, not blocked, and matches the run's role: `[F]` for the Design run, `[O]` for the Build run. The Build run may only take an `[O]` item whose spec exists in `docs/specs/<item-id>.md`. If none is ready it takes the top `[O-free]` item (needs no spec) in the earliest milestone with open items; if there is none, it adds test coverage and says so. It never jumps to a later milestone.
- `[BRIAN]` items are never done by a run. Work around them; do not wait on them.
- One item finished and tested beats three started. Stop starting new items when roughly two thirds of the session's budget is used.
- If an item proves much larger than written, split it in the backlog and do the first part.
- New backlog items come only from: playtest notes, bot findings, bugs, or a gap against section 3 of the design. Do not invent features beyond the design.

## Doing work

- Branch `run/YYYYMMDD-<role>-<item-id>` from current `main`.
- Tests first for logic. Keep every hard boundary in `CLAUDE.md` and the design's anti-goals.
- Anything that changes how something looks follows `docs/STYLE_GUIDE.md` (the style Brian chose) and runs its section 11 checks.
- Visual work: render with `bash tools/screenshot.sh NAME [WIDTHxHEIGHT] [OUT_DIR]` or `bash tools/screenshot.sh --all OUT_DIR` (it wraps `xvfb-run -a -s "-screen 0 1920x1080x24" "$GODOT_BIN" --path game --rendering-driver opengl3 --resolution 1920x1080 -- --screenshot=/abs/out.png --fixture=NAME`; fixture names: `tools/screenshot.sh --list`; render to a directory outside the repo unless a spec asks for the picture to be committed) and look at the images at 1920x1080 and at 1280x800. The cloud renderer is a software approximation: judge composition, readability, target sizes and regressions, not final lighting or frame rate.
- Speech: the cloud has no speech voice. Test against a log of the lines `audio.gd` was asked to speak. Every spoken line must also have a picture.
- Child fit, checked on every item that changes play: one thing to do at a time; no reading; targets at least `hit_box_size` wide; nothing waits longer than about 30 seconds without a prompt; wrong answers are kind; a session fits in about five minutes.
- Learning content follows `docs/LEARNING.md`. Numbers, colors and shapes must be correct, and spoken and pictured the same way every time.
- Assets: original (drawn or generated in code), or CC0 from GitHub repos reachable by `git clone` (Kenney and KayKit packs are known good, for example `KenneyNL/*` and `KayKit-Game-Assets/*`). Read each pack's license file before copying; copy only the files used; clone packs outside the repo. Record every pack in `game/assets/LICENSES.md`. Keep the slug contract in `docs/DESIGN.md`; when adding items, customers or lines, add their rows to `tools/assets.csv` and `tools/voice_lines.csv` so Brian's Mac pipeline can regenerate them. The `tools/` Python scripts run on Brian's Mac only; do not run them. No brands, no real people, no copyrighted characters. Keep the repo under 300 MB.
- Keep `README.md`, `docs/DESIGN.md` and `docs/PLAYTEST.md` true when behavior or knobs change.
- Do not weaken or delete a test to get green. If a test is wrong, fix it and explain in the run log.

## Finishing

- Green (`bash tools/run_tests.sh` passes, screenshots looked at): `git fetch origin main`, rebase the run branch on it, re-run tests, fast-forward `main`, push `main`.
- Not green: push the run branch, leave `main` alone, write exactly what fails in the run log.
- Never force-push. Never delete or rewrite branches, tags or history. Never commit secrets, tokens or build outputs (except on `playtest-builds`, below).
- Update `docs/BACKLOG.md` (mark done with date and commit; add found items in the right milestone) and append a `docs/RUNLOG.md` entry. These two files may be committed straight to `main` even when the code branch is not merged.
- An item that has failed in three runs: mark it `BLOCKED` with the reason and say so in the report.
- End commit messages with the attribution lines the session's system reminders specify.

## Checkpoint builds

When the last item of a milestone is done, the run that finishes it:
1. Downloads `Godot_v4.4.1-stable_export_templates.tpz` from the same GitHub release and installs the templates.
2. Exports Windows x86_64 and Linux x86_64, zips each, and smoke-tests the Linux build headless.
3. Commits the zips, `docs/INSTALL.md` and a short README (build name, main commit, what to try with the child) to the `playtest-builds` branch, which never merges into `main`. This is the one place build outputs are committed. Once the Android workflow exists (M5), the APK goes there too.
4. Tells Brian the checkpoint is ready and the two or three things to watch for when his child plays. Runs do not wait for him.

## Bot check

Once the bot player exists (M0-6), the Build run, after its item, runs a full session per theme headless (`bash tools/bot.sh --theme=ID --bot-seed=1` and `bash tools/bot.sh --theme=ID --bot-seed=2 --mode=tap_tap` for each of `fruit_stand`, `bakery`, `toy_shop`, `pet_shop`, `corner_shop`) and pastes the result line in its run log entry. A session that does not finish is a finding: add it at the top of the current milestone.

## Report

SendUserMessage, under 120 words, phone-friendly: item worked, whether it reached `main`, one notable decision, anything waiting on Brian, what is next, and progress as "N of M backlog items done". The Build run attaches one fresh screenshot with SendUserFile once the screenshot tool exists. Then a PushNotification with a one-line summary if that tool is available.

## Stop condition

When every item in `docs/BACKLOG.md` except `[BRIAN]` items is done and section 3 of the design is met, the Design run publishes the final checkpoint as `v1.0`, calls `list_triggers`, turns off (`update_trigger` with `enabled=false`) the two scheduled tasks whose names start with "Shopkeeper —", and tells Brian. No run deletes a scheduled task or touches any other scheduled task.
