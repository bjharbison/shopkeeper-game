# Shopkeeper — learning design

Written by the Design run on 2026-12-11. This is the rule book for anything the game teaches, says or paces. Specs and content follow it; when a spec and this file disagree, fix one of them in the same run.

The child is 4 turning 5 and does not read. She is the shopkeeper. Nobody quizzes a shopkeeper: customers want things and she helps them. Every skill below is something a customer needs from her, never a question with a right answer on a card.

## 1. What a 4-5 year old can do

| Area | Solid at 4 | Coming in during 4-5 | Too early for v1.0 |
| --- | --- | --- | --- |
| Counting | says 1-10 in order; counts 3 things by touching each | counts 5 things reliably, then up to 10; knows the last number said is "how many" | adding, taking away, numerals as the only cue |
| Seeing "how many" | 1-3 at a glance | 4, and 5 in a dice pattern | 6+ without counting |
| Colors | red, blue, yellow, green | orange, purple, pink, brown, black, white | shades (light blue, teal) |
| Shapes | circle, square, triangle | star, heart, rectangle | oval vs circle, pentagon and up |
| Size | big / small with an obvious difference | biggest / smallest of three | "medium", measuring |
| Sorting | by kind (food / toys) into 2 groups | by color or size; 3 groups | two rules at once |
| Matching | identical pictures | picture to outline; thing to its group | — |
| Listening | one request with one detail | a request with two parts ("an apple and a pear") | three parts; "before / after" orders |
| Hands | tap; short drag that sometimes lifts early | steady drag across the screen | pinch, double-tap, long-press, two hands |
| Attention | 3-5 minutes on one kind of task | 5-10 minutes if the task changes | long sessions without a natural end |

What follows from that table:

- Targets stay at `hit_box_size`; a drag that lifts early never costs anything (the item floats home) and `tap_tap` mode stays fully supported.
- The game never needs a numeral or a word to be read. Numerals may appear as decoration next to the pictures they count.
- One new idea at a time. A turn that introduces a new skill uses the easiest version of everything else.

## 2. The skills ladder

Each skill has levels. A level is a fixed recipe, so content and tests can name it. "Shelf" is how many things she can pick from.

| Skill id | L1 | L2 | L3 | Stretch (grown-up ceiling "high") |
| --- | --- | --- | --- | --- |
| `find` one named thing | shelf 3, hint glow on from the start | shelf 4, hint only after a miss | shelf 6 | shelf 8 |
| `count` | 1-3, picked from a pile of the same thing | 1-5 | 1-5 with other things on the shelf | 6-10, bubble in rows of five |
| `color` | pick by color among 3, same thing in different colors (red, blue, yellow) | adds green, orange, purple; shelf 4 | color and thing both vary ("the red hat") | adds pink, brown, black, white |
| `shape` | circle, square, triangle among 3 | adds star, heart; shelf 4 | adds rectangle; shelf 6, square and rectangle side by side | — |
| `size` | big / small, two of the same thing, one at least 1.6x the other | big / small with a third different thing present | the big or the small one of three sizes (never the middle one) | — |
| `sort` (restock) | 2 shelves by kind, 4 things | 2 shelves by color or size, 5 things | 3 shelves by kind or color, 6 things | — |
| `match` (bagging) | identical picture on the bag; 2 bags, 4 things | outline on the bag; 3 bags, 5 things | group on the bag (all fruit in this one); 2 bags, 6 things | — |
| `fit` (shape box) | circle, square, triangle holes; 3 pieces | 3 holes from five shapes (adds star, heart); 4 pieces | adds rectangle; the square and the rectangle hole side by side; 6 pieces | — |
| `coins` | customer pays 1-3 coins; she moves each into the till while it is counted | 1-5 coins | she takes the right number of coins from a pile for a price shown as coin outlines (1-5) | 6-10 |
| `two_part` | two different things, any order ("an apple and a pear") | one counted, one single ("two apples and a pear") | — | — |

Rules that make the ladder true:

- **Numbers.** Spoken as words, pictured as that many copies of the thing (dice patterns up to 5, rows of five above). The picture count and the spoken count must come from the same field. Each thing handed over fills one outline in the bubble and is counted aloud; the last number is said again with the noun ("…three! Three apples!"). A customer who has all they asked for cannot be given more: the extra thing floats home and the customer says the thank-you. Nothing is taken back, so she cannot overshoot into a mistake.
- **Colors.** Only the names in the table, spelled the same in data and speech. A color order is only built from things whose picture is plainly one of those colors (data field `color`). Never put the red and the green version of the same thing on one shelf: red against green must not be the only difference between two choices. Things that come in colours carry a `colors` list (`docs/specs/M3-3.md`); a fruit is never recoloured.
- **Shapes.** "circle", "square", "triangle", "star", "heart", "rectangle". Not "round", not "ball" for circle. Shape orders use six plain wooden pieces, all one colour, so colour never gives the answer.
- **Size.** The words are "big" and "small" every time, also when three sizes are shown. The bubble shows every size side by side with the wanted one in full colour.
- **Coins.** Every coin is worth 1 and looks the same. No prices in numerals, no change.
- **Attribute data.** `color` and `shape` live on the item in `data/items.json` and are filled only when unarguable; the colour names map to one fixed palette (`Palette`, `docs/specs/M2-4a.md`) and a test checks each picture's main colour against its name. A test rejects an attribute order built from an item without the field. Size is never an item field: a size order shows the same thing at two scales.

### Unlock order

A new child starts with `find` L1 as her only kind of order. A kind of order unlocks when the one before it in this list has been at L2 or above for one whole session:

`find` → `count` → `color` → `size` → `shape` → `two_part`

The skill before must hold L2 (or the top level the ceiling allows, when that is lower) from the start of a session to its end, and be played in it. A skill the build cannot play yet is passed over. A newly unlocked skill is asked for once in its first session; after that the newest skill gets every other turn that is not `find` and the older ones share the rest (`docs/specs/M3-8.md`).

The activities (restocking for `sort`, the till for `coins`, bagging for `match`, the shape box for `fit`) are not links in that chain (changed 2026-12-15, `docs/specs/M3-9.md`). Their first levels are all in the "Solid at 4" column of §1, and a session needs its change of task from the first day. They are met one at a time: one new activity per session, starting with the first session, in the order restock, coins, bagging, shape box, and never in a session that also brings a new kind of order. Their levels step up and down like any skill's; every thing put away or bagged, every piece posted and every customer's payment is one turn. A placement on a shelf, a bag or a hole is helped the same way as a hand-over, with the glow, the wiggle and the stepping back on the places instead of the things. The grown-up corner has a difficulty ceiling (`low` = L1 only, `middle` = up to L3 without the stretch column, `high` = everything; default `middle`) and a "start everything unlocked" switch for a child who is clearly past the start.

## 3. Stepping up and down

Counted per skill, in turns. A **clean turn** is finished on the first try with no strong hint (so: no wrong try, and the quiet-time wiggle never showed). A **missed turn** needed two or more wrong tries.

- Up one level after **3 clean turns in a row** on that skill, never above the ceiling, and never twice in one session for the same skill.
- Down one level after **2 missed turns within the last 4** on that skill. The step is silent: the next turn is simply easier. Never below L1.
- A level change takes effect on the next turn, never mid-turn.
- Levels are saved between sessions, and so are the streak and the last four turns of each skill, so a skill she meets once or twice a session still moves. A session starts one notch easier than it ended for the first two turns (warm-up), then returns; those two turns are remembered but no step up or down is decided on them.

Inside a single turn, help grows and nothing is ever lost:

| Wrong tries so far | What happens |
| --- | --- |
| 0 | the request, spoken and pictured |
| 1 | giggle; the customer names what she offered and asks again; the right thing glows softly |
| 2 | the same; the right thing glows strongly and wiggles; the others dim |
| 3 | the others step back off the shelf so only the right thing is left; she still makes the delivery herself |

Quiet is handled the same way as a wrong try but without the giggle: after `idle_repeat_seconds` (default 8) the customer asks again and the bubble pulses; after another 8 the hint wiggles; the attract pause at `attract_idle_seconds` (default 20) is the last step. Nothing on screen ever counts down.

## 4. A session

A session is a short shop day with a beginning and an end, about five minutes.

| Part | What | About |
| --- | --- | --- |
| Open | the shop opens (shutter up), the shopkeeper waves, first customer walks in | 10 s |
| Block 1 | 4 customers served (`find`, then the newest unlocked order skill) | 60 s |
| Activity | one mini-activity: the new one if this session brings one, else the one she has not played for longest | 50 s |
| Block 2 | 4 customers | 60 s |
| Activity | a different mini-activity (the same again while she has met only one) | 50 s |
| Last customers | 1 to 3, ending on a plain `find` order, so the day ends on a turn she can do | 15-45 s |
| Close | coins counted into the jar, the sticker for today, shutter down, "see you tomorrow" | 20 s |

- The plan is made of turns, not seconds. The session-length setting (3, 5 or 8 minutes; default 5) picks how many turns, using 15 s per serving turn and 50 s per activity until the game has her own average from earlier sessions (from her second session on). The exact rule, and what it gives for quick and slow children, is in `docs/specs/M3-9.md`: 3 minutes is one activity, 8 minutes about four; a serving block is never longer than 4.
- A session never ends in the middle of a turn, and a slow child gets the same number of turns as a quick one. If she is far over time (more than 1.5x the setting, counting only time when the game is not in its attract pause), the plan drops everything that is left and goes to one last customer.
- No more than 4 turns of the same kind in a row. A new skill appears at most once per session, in block 1, when she is freshest.
- The closing screen offers one big "again" target and nothing else. Stopping is always fine: there is no streak, no daily reward, nothing that is lost by not playing.

## 5. How things are said

Every spoken line has a slug, a row in `tools/voice_lines.csv`, and a picture shown at the same moment.

**Rules**

1. One idea per line, at most 8 words (a two-part order may run to 10), in the customer's voice ("Can I have…"), never the teacher's ("Find the…", "Which one is…").
2. The same frame every time, so she learns the frame once and listens for the part that changes:
   - order: `Can I have <what>, please?`
   - after a wrong thing: `Hee hee, that's <what she gave>!` then the order again, unchanged
   - thanks: `Thank you!` and, once M4-5 lands, the thing named back: `Thank you! <What>!`
   - counting along: `One… two… three! Three <things>!` (the customer counts; a counting order says the number even for one: "Can I have one apple, please?")
   - after a wrong thing in a colour or size order, the thing is named with what makes it different: `Hee hee, that's the blue balloon!` / `Hee hee, that's the small teddy!`
   - activity invitations, spoken by the shopkeeper's helper voice: `Let's put these away.` / `Let's count the coins.` / `Let's fill the bags.` / `Let's fit the shapes.`; and when a job with no customer is finished: `All put away!` / `They all fit!`
   - paying: `Here you are!`, or with a pile `Can I pay three coins, please?`; counted like any counting order: `One… two… three! Three coins!`
   - open and close: `The shop is open!` / `The shop is closed. See you soon!`
   - start screen, in the helper voice: `Let's open a shop!` and, when she touches one, its name: `The bakery!`
3. `<what>` is built the same way everywhere: article or number word, then size, then color, then the thing: "an apple", "three apples", "the big red ball", "an apple and a pear". Mass nouns take "some": "some bread".
4. The word that matters comes last before "please", where a listening child catches it.
5. Words the game never says to her: no, wrong, bad, oops, try again, hurry, quick, time, lose, last chance. Praise is warm and specific and never compares ("Thank you! An apple!", or the count said back, "Three! Three apples!"; not "Good girl" and not "Perfect score").
6. Number words are written as words in the CSV ("three", not "3") so device speech and recorded clips agree.
7. Device speech runs a little slow (`voice_speed` default 0.9 for speech) and each customer keeps one pitch for the whole game.
8. A line is never cut off by the next line. A new request waits until the thank-you has finished; tapping the customer repeats the current request once, not in a stack.

**The eight current order lines, rewritten to the frame** (M0-3 applies them):

| Slug | Text |
| --- | --- |
| `order_apple` | Can I have an apple, please? |
| `order_bread` | Can I have some bread, please? |
| `order_teddy` | Can I have a teddy, please? |
| `order_balloon` | Can I have a balloon, please? |
| `order_flower` | Can I have a flower, please? |
| `order_fish` | Can I have a fish, please? |
| `order_cake` | Can I have a cake, please? |
| `order_hat` | Can I have a hat, please? |
| `thanks` | Thank you! |

## 6. Knobs this design adds

All in `game/config.cfg`, with the grown-up corner (M4-4) able to override five of them: session length, sound, speech rate, the difficulty ceiling and drag or tap (`docs/specs/M4-4.md`).

| Key | Default | Meaning |
| --- | --- | --- |
| `[session] session_minutes` | 5 | 3, 5 or 8; replaces `rounds_per_session` as the main length control once M3-9 lands (0 = the old key decides, for tests and tuning) |
| `[session] activities` | "restock,coins,bagging,shapes" | which activities may be played, in the order they are first met (grows as M3-4, M3-5, M3-6, M3-12 land). Shipped today as `restock` (M3-4); M3-5, M3-6 and M3-12 add `coins`, `bagging` and `shapes` |
| `[session] serve_seconds`, `activity_seconds` | 15, 50 | what the plan counts for one customer and one activity before it has measured her |
| `[session] adapt_pace` | "on" | "off" = always plan with those two numbers |
| `[learning] difficulty_ceiling` | "middle" | "low" (L1 only), "middle" (to L3, no stretch), "high" (with stretch) |
| `[learning] start_unlocked` | "off" | "on" skips the unlock order |
| `[voice] voice_speed` | 0.9 | device speech rate |
| `[learning] streak_to_step_up` | 3 | clean turns in a row |
| `[learning] misses_to_step_down` | 2 | missed turns within the last 4 |
| `[session] idle_repeat_seconds` | 8 | quiet time before the request is repeated |
| `[session] help_clear_after` | 3 | wrong tries in one turn before the other things step back (2..5) |
| `[learning] order_skills` | "find,count,color,size,shape,two_part" | which kinds of order may be asked (grows as M3-2, M3-3, M3-7 land). Shipped today as `find,count,color,size,shape` (M3-3); M3-7 adds `two_part` |
| `[learning] adaptive` | "on" | "off" = the fixed difficulty of `items_on_shelf` and `hint_rounds` |
| `[learning] fixed_level` | 0 | 1..4 = every skill at that level, ladder off (for trying things out) |
| `[session] theme` | "choose" | she picks the shop; or a theme id, or "any" |

## 7. Checks for every item that touches learning

- The number, color, shape or size that is spoken is the one that is pictured, read from the same data field.
- The easiest level of a new skill can be finished by a child who only watches the hint.
- Three wrong tries always end with only the right thing left to pick.
- No line breaks rule 5. No turn waits for reading.
- From her second session on (once the game has her pace), a full session at the default length, played by the bot at a child's pace (it listens to each line, then acts after 3-4 seconds), ends between 4 and 6.5 minutes. The first session is planned blind and may be shorter.
- In an activity the tags on the places (shelves, bags, holes) are pictures, each place is at least `hit_box_size` wide, and covering the tags must make the job impossible to work out: the tags, not the layout, carry the rule.
