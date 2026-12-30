# Shopkeeper — Play-test tuning guide

This is the field guide for sitting down with the Spectre and a 4-year-old. The
game's job in this phase isn't to look finished (the art is placeholder) — it's
to find out whether the *loop* is reachable and fun for her hands and attention
span. Everything you'd want to adjust while watching her play is a single value
in `game/config.cfg`; there is no code to touch. Watch, change one knob, play
again.

A reminder before you start: **don't judge the art or sound.** The customers
and walls are flat placeholders and the sounds are placeholder beeps — Phase 3 replaces all
of it. What you're testing is whether she can grab an item, carry it to the
customer, and wants to do it again.

## How to change a knob

1. Open `game/config.cfg` in any text editor (Notepad is fine).
2. Change one value. Keep the quotes where they already have them
   (`interaction_mode="drag"`, `hint_glow="on"`); numbers have no quotes.
3. Save, then press **Play** again in Godot. The new value takes effect on
   restart — nothing is baked into the build.

Change **one thing at a time** between sessions, or you won't know which knob did
it.

## The quick map: what you see → what to turn

| What she does / you notice | Turn this | Which way |
| --- | --- | --- |
| Keeps missing the item, grabs empty space | `hit_box_size` | **up** (e.g. 0.22 → 0.30) |
| Forgets what was asked, or the sound is off | no knob | the bubble over the customer shows the picture; show her that tapping the customer makes them say it again |
| Dragging is hard — lifts her finger partway and the item drops | `interaction_mode` | set to `"tap_tap"` (tap item, then tap customer) |
| Gets the item but it won't "arrive" at the customer | `drop_zone_size` | **up** (0.33 → 0.45) |
| Grabs the wrong item next to the one she wanted | `hit_box_size` | **down** a little, or `items_on_shelf` **down** |
| Can't tell which item to fetch | `hint_glow` `"on"`, `hint_rounds` | **up** (glow lasts more rounds) |
| She seems stuck, just watches | `idle_repeat_seconds` | **down** (help comes sooner): after this many quiet seconds the customer asks again, after twice that the right thing wiggles; the attract pause never comes before the wiggle |
| Keeps offering wrong things | `help_clear_after` | **down** (→ 2): after this many wrong tries the other things step back and only the right one is left |
| Too easy, breezes through | `items_on_shelf` **up** (→ 8), `hint_glow` `"off"` | harder to find |
| Frustrated, too hard | `items_on_shelf` **down** (→ 3), `hit_box_size` **up** | fewer, bigger targets |
| Loses interest before the end | `rounds_per_session` | **down** (→ 5 or 6) |
| "Again! Again!" | `rounds_per_session` | **up** |
| Wants the same shop again | `theme` | set to that shop, e.g. `"pet_shop"` (only its button shows) |
| Stuck on the start screen, can't choose | `theme` | `"any"` (one button, a shop picked for her) |
| The restock in the middle loses her, or she asks to skip to customers | `activities` | set to `""` (customers only) |
| Memorizes positions, goes robotic | `shuffle_every` | **down** (shuffle more often; 1 = every round) |

## Knob reference

All of these live in `game/config.cfg`. Defaults are what ships; ranges are what
the game accepts (values outside are clamped).

**`interaction_mode`** — `"drag"` (default) or `"tap_tap"`. Drag = touch the item
and slide it onto the customer. Tap-tap = tap the item to pick it up, then tap the
customer to hand it over. Tap-tap is the easier fallback if a continuous drag is
too much coordination for her.

**`hit_box_size`** — default `0.22`, range `0.02`–`1.0`. How big the *grab target*
is around each item, as a fraction of screen width. The picture can be small while
the target is big. This is your main "she can't grab it" dial.

**Any screen shape fits.** From 4:3 to 21:9 the 16:9 play area is centered, the
background runs to every edge, and a finger lands exactly where things are drawn.
"Screen width" above means the play area's width, which is the full width on 4:3
and 16:10 tablets.

**`drop_zone_size`** — default `0.33`, range `0.05`–`1.0`. How wide the customer
drop strip on the left is (the warm pool of light behind the customer marks it and
brightens when a carried thing is near). She only has to get the item "over there,"
not onto a precise spot — widen this if delivery feels fiddly.

**`rounds_per_session`** — default `10`, minimum `1`. How many successful
deliveries before "closing time." This is the session-length / attention dial.

**`items_on_shelf`** — default `6`, range `2`–`8`. How many items are out at once.
Fewer = easier to find the right one; more = a harder search.

**`hint_glow`** — default `"on"` (`"on"`/`"off"`). Whether the correct item glows
softly from the start of a turn, in the first rounds. Whatever this says, help
grows inside a turn: one wrong try gives the soft glow, two the strong glow with
a wiggle (the others dim), and `help_clear_after` tries leave only the right one.

**`hint_rounds`** — default `3`, minimum `0`. How many opening rounds the glow
lasts before the training wheels come off. Raise it if she needs the hint longer;
`0` turns the hint off even when `hint_glow="on"`.

**`shuffle_every`** — default `3`, minimum `0`. Re-shuffle which slot holds which
item every N rounds, so positions don't become rote. `1` = every round; `0` =
never shuffle.

**`theme`** — default `"choose"`: the start screen shows a picture button per
shop and she picks one herself. A shop's id (`"fruit_stand"`, `"bakery"`,
`"toy_shop"`, `"pet_shop"`, `"corner_shop"`) shows only that shop's button. `"any"`
shows one green start button and opens a different shop each session, never the
same one twice running.

**`idle_repeat_seconds`** — default `8`, range `3`–`60`. On the start screen, how
long it waits without a touch before saying "Let's open a shop!" again (the
buttons hop as it does). In the shop, how many quiet seconds before the customer
asks for the order again (with a hop and the bubble's pulse); after twice that
the right thing wiggles. Quiet counts only while she could act: not while a line
is spoken, not while she holds something. Raise it if the repeats annoy her; the
attract pause then waits at least two and a half times this, so the wiggle
always comes first.

**`screen_awake_seconds`** — default `180`, range `30`–`3600`, `0` = never. After
this many seconds with no touch the tablet may dim and sleep as it usually does;
touching it brings the game back where it was (in the attract pause). Only a
tablet acts on it.

**`help_clear_after`** — default `3`, range `2`–`5`. Wrong tries in one turn
before the other things shrink, fade and cannot be picked up, so only the right
one is left to hand over. She still makes the delivery herself.

**`activities`** — default `"restock"`; missing or `""` = customers only. Which
activities besides serving may be played, in the order she first meets them. One
visit a session, half way through the day. Later items add `coins`, `bagging` and
the shape box to the shipped value.

*What she does in the restock:* a delivery crate appears on the counter and the
shopkeeper says "Let's put these away." (the bubble shows a crate with an arrow
up to a shelf). Two open shelves stand across the top, each with a picture tag:
at level 1 one shelf is for one kind of thing (say fruit) and the other for
another (say toys), and the right shelf has a yellow frame from the start. One
thing at a time pops out of the crate; she carries it (drag, or tap then tap)
to its shelf, where it stays. A wrong shelf: a giggle, the thing's name ("Hee
hee, that's a banana!"), it floats back and the right shelf's frame comes on;
after `help_clear_after` wrong tries the other shelf steps back. Letting go
anywhere else costs nothing. After four things: confetti and "All put away!",
then customers come again. No coins change hands. Worth watching: does she look
at the tags, or only follow the frame? Does she wait for the next thing to pop
out? About 30 to 50 seconds.

**`order_skills`** (`[learning]`) — default `"find,count,color,size,shape"`. Which kinds of order
customers make. `find` is one named thing and is always on. Every other
customer (never the last) asks one of the others, in turn. `count`: a number of one thing ("Can I have three
apples, please?"); she hands them over one at a time, the customer counts each
one aloud and the bubble's pale pictures fill in; she cannot give too many.
`color`: the same thing in several colours on the shelf, "Can I have the red
balloon, please?". `size`: the same thing big and small, "the big teddy"; the
bubble shows every size with the wanted one in full colour and the rest pale.
`shape`: wooden shape pieces all one colour, "Can I have a star, please?". A
wrong one gets the giggle and its own name ("that's the blue balloon!"). Set
`"find"` to turn them all off, or list only the ones you want. Not yet chosen by her pace: M3-8 does that. `hint_glow` and
`hint_rounds` rule plain orders only: at level 1 a counting turn glows from the
start (a soft yellow halo behind one of the pile), whatever they say.

**`fixed_level`** (`[learning]`) — default `0`. `0` = the game picks the level
(for now level 1: up to three, with the right thing glowing). `1`–`4` plays every
kind of order at that level: 2 = up to five, 3 = up to five among other things,
4 = six to ten. For a grown-up trying things out.

**`voice_speed`** — default `0.9`, range `0.5`–`2.0`. How fast the device's
built-in speech talks. Customers now speak every line: the order ("Can I have an
apple, please?"), a kind answer to a wrong item ("Hee hee, that's a teddy!" and
then the order again), and "Thank you!". Lower it if she misses the words.
Recorded clips, once they exist, play at their own speed and ignore this knob.

**`tts`** — default `"on"`. `"off"` silences the device speech (recorded clips
still play).

**`tts_voice`** — default `""`: an offline English voice, US first, then British,
the same one every time the game opens (a voice that needs the internet is never
picked when another will do). Put part of a voice name or id here to prefer it,
for example `"Samantha"`, `"Zira"` or `"rjs"`.

**`tts_volume`** — default `80`, range `0`–`100`. Loudness of the device speech.

If the customers are silent: the device has no speech voice installed. On
Windows add one under Settings → Time & language → Speech; on Linux install
`speech-dispatcher` and a voice. The game plays fine without one.

## On a tablet

Back (the button or a swipe in from the edge) does nothing: it never quits and
never makes a sound. Home stops the voice at once and sends anything she was
carrying back to its shelf; when she comes back the shop is where she left it,
and the customer asks once more. The picture turns with the tablet (either
landscape way up, when auto-rotate is on), never portrait. The speech engine
wakes a few seconds after the app opens, so "Let's open a shop!" can come up to
four seconds after the buttons; if no voice turns up, the game keeps looking for
half a minute and shows every order as a picture meanwhile. The tablet may sleep
after `screen_awake_seconds` without a touch. To quit, hold the top-right corner
(as on a computer).

## A good first session

Start at the shipped defaults — they're already aimed at a 4-year-old. If you want
a gentler very-first run, try:

```
[interaction]
interaction_mode="drag"   ; switch to "tap_tap" if dragging frustrates her
hit_box_size=0.28         ; a bit more forgiving than default
drop_zone_size=0.40       ; generous delivery

[session]
rounds_per_session=6      ; short enough to end on a high note
items_on_shelf=4          ; fewer things to hunt through
hint_glow="on"
hint_rounds=6             ; keep the hint up the whole short session
```

Then, over a few sessions, walk it back toward (and past) the defaults as she gets
it: more items, fewer hint rounds, shorter `shuffle_every`. The goal is that she
always finishes wanting one more customer.

## What you can't tune here (yet)

The real art, recorded voice clips (the device's speech stands in until then), and the music/SFX are **Phase 3** — none of
that is adjustable in `config.cfg` because it isn't built yet. If something about
the *feel* can't be fixed with a knob above (for example, the item should animate
differently, or a new interaction is needed), jot it down from the play-test and
it becomes input for a later phase rather than a config change.
