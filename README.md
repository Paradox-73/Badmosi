<div align="center">

<img src="docs/banner.png" alt="Badmosi title screen: the pixel logo over a night skyline, with all 21 members of the Badmosi gang standing on the campus lawn." width="100%">

# Badmosi

**A top-down pixel adventure set on the IIIT-B campus.** The Admin has brainwashed every club and put campus on lockdown. Your gang is the last one still free.

[![Godot 4.7.2](https://img.shields.io/badge/Godot-4.7.2-478CBF?style=for-the-badge&logo=godotengine&logoColor=white)](https://godotengine.org/download/archive/4.7.2-stable/)
[![GDScript](https://img.shields.io/badge/GDScript-100%25-355570?style=for-the-badge)](scripts/)
[![Theme: Pixelated Game](https://img.shields.io/badge/Theme-Pixelated%20Game-f6c445?style=for-the-badge&labelColor=140f1d)](#pixel-rules)
<br>
[![384 x 216](https://img.shields.io/badge/Resolution-384%20x%20216-9bdc4b?style=for-the-badge&labelColor=140f1d)](#pixel-rules)
[![22 characters](https://img.shields.io/badge/Roster-22%20characters-f07ab5?style=for-the-badge&labelColor=140f1d)](#the-gang)
[![13 clubs](https://img.shields.io/badge/Clubs-13%20minigames-5fd3e0?style=for-the-badge&labelColor=140f1d)](#the-clubs)
[![Gamepad](https://img.shields.io/badge/Gamepad-supported-8c4fd6?style=for-the-badge&labelColor=140f1d)](#controls)
<br>
[![All assets made by the team](https://img.shields.io/badge/Assets-all%20made%20by%20the%20team-e2384a?style=for-the-badge&labelColor=140f1d)](CREDITS.md)
[![Windows and Web](https://img.shields.io/badge/Builds-Windows%20%7C%20Web-7d8fb3?style=for-the-badge&labelColor=140f1d)](#running-and-building)

Synergy '26 Game Dev competition entry by Team Claude laggye.

</div>

## The story

It opens on a sepia flashback. Clubs used to run campus life: fest nights, 2 AM chai, pure badmosi. Then the Admin issued Circular No. 404 ("fun is pending approval"), brainwashed every club into enforcing its rules, and locked the campus down. Lifts fall, the lights go out, ceilings cave in, all "for your safety".

You pick one member of the Badmosi gang. Beat a club at its own game and it snaps out of it and joins you. Free all thirteen, then beat the SAC, then the Admin. The game ends with everyone eating at Corner House, then a report card: *Iss sem ki badmosi*.

Every club challenge is a minigame. At any moment you can hold **F** to say `F*** IT!` (censored by a pixel mosaic): the minigame shatters into pixels and turns into a beat 'em up fight with the whole club.

- Web build: _link added on submission day_
- Video: _link added on submission day_

## Where the code is

| Folder | What it holds |
|---|---|
| `scripts/autoload/` | `Px` (palette, sprites drawn from text, pixel font helpers), `Game` (run state, options, input map, saving), `Audio` (chiptune synth and beat clock), `Fx` (hitstop, shake, comic words, pixel bursts, telegraphs), `Analytics` (anonymous play stats, off until a Supabase project is set) |
| `scripts/fight/` | The player, the five enemy archetypes, club heads with eight shared attack pieces, the Admin's phases, the fight manager and attack tokens |
| `scripts/minigames/` | The base minigame (key card, penalties, timer, cursor) and one script per club game |
| `scripts/club_room.gd` | One scene for every club: challenge, minigame, F-it switch, fight, results, membership card, 8-Bit headline |
| `scripts/world/` | The room loader (text files) and the campus hub |
| `scripts/ui/` | HUD, menus, character select, pause, options, dialogue, name cards, result cards, credits |
| `scripts/story/` | Flashback, opening and the Corner House ending |
| `scripts/data/clubs.gd` | Every club's data: names, looks, palette, attacks, lines, headlines, ally perks |
| `scripts/data/roster.gd` | The 22 playable characters: looks, clubs, perks, quirks, theme songs |
| `scripts/data/items.gd` | Everything for sale: food, weapons, hats and outfits, with prices, shops and effects |
| `scripts/data/skills.gd` | Skills bought with Badmosi Points: three ranks each, every rank a stat bonus |
| `scripts/data/talk.gd` | Every gang conversation as a node graph: lines, choices with a tone, and what each choice does |
| `scripts/data/quests.gd` | The side quests: giver, steps, timers, fail conditions, rewards and rival quests |
| `scripts/data/meter.gd` | What the Badmosi meter's GOOD, HELPFUL and FUN levels change in the game |
| `levels/*.txt` | Club rooms, one character per tile (24 x 12) |
| `data/` | Quiz questions, DebSoc speech lines, loading tips and the lore (`lore.md`, read by the Codex) |
| `shaders/` | Mosaic transition, sprite flash and Downscale, club palette, CRT filter |
| `tools/` | Content checks, rule tests and the font builder |

## How to play

Play in the browser: https://paradox-73.github.io/Badmosi/ (rebuilt on every push to `main`).

Pick a character, then walk the campus. It follows the campus Keep Fit board: the main gate beside the football and cricket ground, the fountain lawn, Aryabhatta, the Visvesvaraya and Lilavati hostels with the big tree on the lawn between them, the basketball and volleyball/tennis courts, Ramanujan with the Thinker's statue facing the ground, and the MPH and Bhaskara block around one courtyard. The orange jogging track is the board's 1 km loop. At its corner below Visvesvaraya is the barber who gave Betala his bald cut: the BETALA CUT is +25% speed and +3 hype for two clubs (Betala keeps it all run). Walk into a door to see the clubs inside; each board lists the MAIN clubs (needed for the SAC) before the SIDE clubs (optional, each frees an ally). Beat a club's game to free it and get its card. Free all thirteen to open the SAC room in the MPH; beat the SAC to open the Admin's office at Aryabhatta reception.

College life is the rule set:
- **Attendance** is your only health. Every minigame mistake and every hit costs some. At 0% you get an **SDC warning** from the disciplinary committee and Attendance refills to 50%. The HUD shows warnings as three pips.
- The **3rd SDC warning** gets your parents an email from the SDC, with a new charge each time (curfew break, library fine, unauthorised cartwheel...). You pay a fine in BP, lose the club attempt, and the warnings reset to 0. Your save is kept.
- **Badmosi Points (BP)** are money. Spend them at the shops on campus, on your phone, or on skills (pause > SKILLS, or the study desk in V121). A club won straight pays about 830 BP at 70% accuracy, a club fight drops about 540 BP, and a chai is 75 BP. The **fire extinguisher** (3000 BP, Bhaskara canteen) hits the Admin twice as hard and sprays foam that shoves enemies further: about five or six clubs of saving.
- Each new club card is a **SEM UP**: more fight damage, smaller Attendance losses.
- Every 3 cards unlock a new fight special.

On campus:
- **Security guards** patrol the paths like Pac-Man ghosts. Get spotted on a path and they chase you. Caught means a loitering fine and a walk back to the gate.
- **Shops**: the Bhaskara canteen (food and the extinguisher), the Bhaskara tuck shop (steel ruler), the kit stall by the ground (cricket bat) and the MPH merch counter (hats and outfits). Each shop shows the item, its price and what it does; press J to buy, and J again on something you own to put it on or take it off. Pause > BAG changes your weapon, hat and outfit and eats food found in chests.
- **Chests**: 2 or 3 wait on the lawns each time you come back to campus. The cardboard box is free; the locked trunk and gold locker cost BP and have better odds, but any chest can roll COMMON (less BP than it cost) or CURSED (pet kharab, a fine, or losing your hype). Winning a club sometimes drops a chest by the door.
- **Double or nothing**: before each club you can stake 100 or 250 BP. A straight minigame win pays back exactly twice the stake (no BP boosts); failing or flipping the table loses it. After a win, the REWARDS card shows the BP you made and the best upgrade you can afford.
- **Coffee Cove** (Aryabhatta and Ramanujan): cold coffee for speed, cappuccino for smaller Attendance losses, brownies to heal. Food buffs last until the end of your next club.
- **Your phone** (L, or Y on a pad): order Truffles or Juicy. A rider leaves the main gate 20 seconds later and walks to wherever you are. A Truffles burger is a full heal and more fight damage. Juicy is cheap and heals a little; sometimes it ends in *pet kharab*: slower, with washroom breaks.
- **The jogging track** is a loop. Run all the way round and back to the main gate for a lap: +90 BP and hype. The HUD shows how far you have walked.
- **The gang** hangs out near their clubs: Zense and Placecomm by Ramanujan, Filmdiv and Parvaaz by the auditorium, 8-Bit and the SAC in the MPH, poker players at Bhaskara, Valorant players in the hostel corner. Everyone except the character you play is there. Walk into one to talk. Each line offers 2 to 4 choices tagged with a tone (CHILL, HELP, HONEST, SNARKY, HYPE, BADMOSI), and each choice counts: it moves the Badmosi meter, pays or costs BP, hands you chai or a brownie, changes how much that friend likes you, or starts a quest.
- **Side quests**: a gold **!** over someone means they have a job for you. Eleven quests, some on a timer, some that fail if security catches you, and one pair where helping one friend betrays another. **Q** (BACK on a pad) opens the quest log; **J** there pins a quest, and the HUD shows its current step under the top band.
- **The Badmosi meter** has three parts, GOOD, HELPFUL and FUN, shown as three small bars in the bottom-right corner. Each part is LOW below 30 and HIGH at 70 or more. HIGH GOOD: guards see 3 tiles, not 5, and fines are half; LOW GOOD: guards see 7 tiles, chase faster, and fine 50% more. HIGH HELPFUL: your closest friend in the gang joins every fight; LOW: the gang heckles you for -2 hype. HIGH FUN: +15% BP and small campus surprises; LOW: -15% BP. The whole meter sets shop prices: 15% off when HIGH, 20% more when LOW. The quest log's METER tab shows all of it.
- **Campus cats** wander the lawns. Walk into one to pet it. Some are rare; the report card counts how many kinds you found.
- **Visvesvaraya V121** was Badmosi's room. Nap on the bed for full Attendance (once per club beaten), or look at the photo on the wall to replay the flashback.
- On **8-BIT** difficulty the guards carry torches: they see a cone ahead of them, off the paths too, and the cone is drawn on the ground.
- The music speeds up when you are in trouble: low Attendance in a fight, the last 10 seconds of a minigame, or a guard on your tail. It also builds in layers: below 60% Attendance (or at two SDC warnings) a kick on every beat comes in, then a bass pulse, and boss fights add a fast arpeggio. Every character has their own version of these layers. Rhythm games keep a steady tempo and mix.
- Below 30% Attendance the screen edges pulse red with a heartbeat (steady and faint with reduce flash on).

### Side clubs and committees

Optional. Each one you free becomes an ally with a small perk.

| Where | Clubs |
|---|---|
| Aryabhatta classrooms | Algo club, Quantum club, MOSFIT, E-Cell, Alfaaz, Chess club |
| Ramanujan classrooms | GDSC, Genesys, Lean-In, SquareOne, Turiya, ACM SIGCHI |
| MPH Symphony room | Synergy |
| Bhaskara mess | Aikyam, Prayas |
| Football and cricket ground | Sports committee: chase 26 off the last two overs |
| Basketball court | Basketball club: free throws on a power and arc meter |
| Volleyball and tennis court | Volleyball club (first to 5), Tennis club (one game, with deuce) |

### Quality of life

- Every minigame's key card waits for you to press J (or X/A) before the clock starts.
- Pausing stops the music, so the rhythm games don't count paused beats as misses. The pause menu has CONTROLS (the current minigame's goal and keys), FLIP THE TABLE, RESTART THIS CLUB, and asks before you leave a club or quit.
- The game pauses itself when the window or browser tab loses focus.
- On campus, I (or RB) opens a campus map with you, the guards and every door.
- The window opens at the largest sharp scale that fits your screen, so 1366 x 768 laptops get the whole game.
- The mouse pointer hides while you play with keys or a pad.
- Options has ANONYMOUS PLAY STATS (on by default). When on, the game sends anonymous events (club results, purchases, SDC warnings) with a random install id, and nothing else. Turn it off and nothing is sent.

In fights, the Admin sabotages you every 15 seconds or so: a ceiling collapse, a falling lift, a power cut, the wifi going down (no specials), a random fine, or a fire extinguisher full of foam.

### Controls

| Action | Keys | Gamepad | Touch |
|---|---|---|---|
| Move | W A S D or arrow keys | Left stick or d-pad | Stick under the left thumb |
| Confirm in menus | J, Z or Enter | A / Cross | A, or tap the row |
| Back in menus | K, X or Esc | B / Circle | B |
| Attack (3-hit combo) | J, Z or Enter | X / Square | A |
| Dash (a dodge with a moment of safety) | K or X | A or B | B |
| Special (phone on campus) | L or C | Y / Triangle | C |
| Switch special (map on campus) | I or V | Right bumper | D |
| Flip the table | Hold F for 1 second | Hold both triggers (LT + RT) | Hold FLIP |
| Pause | Esc | Start | II |
| Quest log and Badmosi meter (campus) | Q or Tab | Back / View | Pause, then QUESTS AND METER |
| Fullscreen | F11 | | |

Each club head's name card lists its two attacks and how to beat each. Runs save to one of three slots; NEW GAME and LOAD GAME on the main menu ask which.

Each minigame shows its own keys on a key card before it starts. Menus, minigames and fights all work with a gamepad.

On a phone, play the web build in landscape. The on-screen controls appear at the first touch and hide again when a key or pad is used. They press the same actions as the keys, so every prompt names the button to press (A, B, C, D, FLIP, II). In portrait the game asks you to turn the phone.

The CODEX on the main menu collects the lore (also in [data/lore.md](data/lore.md)). Entries open as you free clubs, meet people and read the Admin's circulars pinned around campus; locked ones show ???.

### The gang

22 characters, each with a theme song, buffs and nerfs, and the clubs they are in (shown on the select card). Eight have a signature quirk.

| Character | Buffs | Nerfs | Signature |
|---|---|---|---|
| Aarpeet | +15% move speed, -30% dodge cooldown | +15% attendance loss | - |
| Ivan | +20% fight damage, -10% attendance loss | -10% move speed | - |
| Dhulli | +30% Badmosi Points earned, +20% minigame time | -10% fight damage | - |
| Gupta | -20% attendance loss, +15% Badmosi Points earned | -15% timing windows | - |
| Betala | +25% timing windows, +3 hype at fight start | -10% move speed | Bald shine: every dodge flashes his head and stuns enemies close by. |
| Kaushal | +15% fight damage, +10% move speed | -20% minigame time | - |
| Modi | +25% Badmosi Points earned, -10% attendance loss | +30% dodge cooldown | - |
| Sachan | -25% attendance loss, +10% fight damage | -5% move speed | Dhairya meter: every hit drains the patience. At zero: 6 s of rage, double damage. |
| Nikunj | +25% minigame time, +15% timing windows | -15% fight damage | - |
| Kanav | +10% fight damage, +10% move speed, +2 hype at fight start | +10% attendance loss | - |
| Jayant | +20% move speed, +2 hype at fight start | -20% Badmosi Points earned | - |
| Tyagi | -30% attendance loss, +1 hype at fight start | -15% move speed | - |
| Nirbhay | +10% fight damage, +1 hype at fight start | -15% minigame time | Black hole special: pulls every enemy in, then collapses. |
| Gary | -40% dodge cooldown, +10% move speed | +20% attendance loss | - |
| Mittal | +20% Badmosi Points earned, +15% timing windows | -10% fight damage | Kunal ka backout: once a fight, a hit that would empty Attendance makes him back out of the fight instead. With a low Badmosi meter it can fail. |
| Antala | +25% fight damage | +30% dodge cooldown, -10% timing windows | - |
| Pratham | +20% minigame time, -15% attendance loss | -10% move speed | - |
| Suryans | +20% timing windows, +10% fight damage | -20% Badmosi Points earned | - |
| Bhavya | +15% move speed, +20% Badmosi Points earned, +1 hype at fight start | - | Phone buzz: the phone buzzes now and then. Press K in time to ignore it. |
| Sodhi | +10% move speed, -20% dodge cooldown | +10% attendance loss | Cartwheel special: cartwheels through a whole line of enemies. |
| Gathik | +3 hype at fight start, +10% fight damage | -15% minigame time | Slowmo special: enemies and their throws slow to 30% for 4 s, and the music drags with them. |
| Batra | +20% timing windows, -20% dodge cooldown | +15% attendance loss | On the beat: a combo finisher on the music's beat hits 50% harder. |

### Speedrun

**Speedrun** on the main menu starts a run on SD with a timer on screen and skips the story scenes. The best time is saved.

### Achievements

Nineteen achievements for skill, discovery, social play and silly moments (get your parents emailed, have Mittal back out, pet every kind of cat). A box slides in when you earn one, and ACHIEVEMENTS on the main menu lists them all. They are kept across runs.

### The clubs

| Club | Game | Pixel twist | Ally perk once freed |
|---|---|---|---|
| Impulse, the dance club | Dance-off: repeat COUNT EIGHT's arrow phrases on the beat | Arrows burst into pixels on a PERFECT | -20% dodge cooldown |
| Symphony, the music club | Piano tiles: each correct press plays the next note of Ode to Joy | Tiles shatter on a wrong note | +1 hype on every combo finisher |
| Quiz Society | Six questions, then a picture round | Pictures start as 4 x 4 blocks and sharpen | +15% minigame time |
| Pioneers, the maths club | Maths sprint, then make 404 from six numbers | Large pixel digits | +10% fight damage |
| 8-Bit, the student magazine | Proofread the cover | Find single wrong pixels | +10% move speed |
| ECLIPSE, the astronomy club | Telescope hunt in a dark sky | Single-pixel stars | shorter power cuts |
| Food Committee | 2 AM rush: build canteen trays | Pixel patience bars | +15% Attendance after every club you free |
| Chhayachitra, the photography club | Golden hour: shoot when the focus is sharp | Focus is a pulsing mosaic | +20% Badmosi Points earned |
| Film Division | Boom operator | Pixel frame edge | +10% timing windows |
| Zense, the developers' club | Bug squash, but green crawlers are features | Pixel-font code | shorter wifi outages |
| Vinci, the art club | Paint a pixel painting from memory | The whole game is pixel art | -10% Attendance loss |
| DebSoc, the debating society | Point of order: object only to fallacies | Pixel audience meter | halves every fine |
| Parvaaz, the theatre club | Stage fright: dodge the spotlights | Dithered pixel spotlights | clears one SDC warning when freed |
| The SAC | House rules that change every 10 seconds | Pixel rule banners | - |
| The Admin | Form 404: a quick round of each club's game, then a stamp | The Admin upscales itself into giant pixels | - |

Each freed club stays an ally for the rest of the run, so the order you free them in changes the run.

**Club select** on the main menu opens any club, the SAC or the Admin straight away, with either the minigame or the fight first. The pause menu has assists (invincible, double damage, skip club) with no penalty.

## Running and building

The project uses **Godot 4.7.2** (standard build, not .NET) with the Compatibility renderer.

1. Install Godot 4.7.2 from https://godotengine.org/download/archive/4.7.2-stable/ and its export templates.
2. Open `project.godot` in Godot, then press F5 to play.

Command line:

```
godot --path .
godot --headless --path . --export-release "Web" build/web/index.html
godot --headless --path . --export-release "Windows Desktop" build/win/Badmosi.exe
```

The web build is exported without thread support, so it runs on any static host such as itch.io or GitHub Pages.

### Checks

```
godot --headless --path . --script res://tools/check_scripts.gd
godot --headless --path . --script res://tools/check_levels.gd
godot --headless --path . --script res://tools/check_content.gd
godot --headless --path . --script res://tools/run_tests.gd
godot --headless --path . --script res://tools/ui_smoke.gd
godot --headless --path . --script res://tools/test_mobile.gd
```

These check that every script compiles, that the room files are valid, that the quiz, debate lines and club data are complete, that the game rules hold, that the hub boards, canteen and pause menu work, and that the touch controls, loading tips, Codex and circulars work and fit the screen. Add `--touch` after `--` to keep the touch controls on screen, for frame captures.

Arguments after `--` open a screen directly, for testing and frame captures: `--screen=<name>`, `--club=<id>`, `--fight`, `--autoplay`, `--bp=<n>`, `--equip=<item id>`, and on campus `--open=<shop id>|bag|skills|chest`.

```
godot --path . --write-movie out/frames.png --fixed-fps 30 --quit-after 200 -- --screen=club --club=impulse --autoplay
```

## The college cast

Every character is an IIIT-B student or campus staff member: tees, hoodies, jeans and white sneakers, with one thing of their own (an ID card on a lanyard, a backpack, headphones, glasses, a club hoodie). Club members carry their club: a guitar for Symphony, a camera for Chhayachitra and Film Div, jerseys for the sports clubs, blazers for the SAC and the Admin. The riders, the guards, Anna at the canteen, the barber and the coach wear their work clothes.

The sprites are 16 x 24, drawn front-on, with idle and two walk frames, and each person has a 38 x 38 portrait for dialogue. They live in `assets/college/`: one folder per look and `pack.json`, which names the sheet for each look's colours and hair (`tools/art_looks.gd` prints every key). Outfits from the merch counter have their own sheets for every gang member, and hats are drawn on top of the sprite. Run with `-- --classic-art` to draw the old code-drawn sprites instead; `tools/test_mobile.gd` checks that every file `pack.json` names exists.

## Pixel rules

- The game renders into a 384 x 216 viewport that is scaled up by whole numbers only, so every game pixel is a sharp square block: 4 x 4 in the default window, 5 x 5 at 1080p.
- An optional CRT filter (on by default) draws row gaps, a phosphor stripe, colour fringing and a vignette at window resolution, so it never blurs the game pixels. Its screen curve is a setting, from flat to 100%.
- Nearest-neighbour filtering everywhere, and pixel snapping on.
- One pixel size for sprites, tiles, UI, text and particles. The font is a 5 x 7 bitmap font built by `tools/make_font.py`.

## Credits

See [CREDITS.md](CREDITS.md). Every sprite, tile, font glyph, sound and music loop in the game was made by the team. Ode to Joy (Beethoven) is in the public domain.

All characters are invented. The Admin is a faceless office, not a person. No real student, faculty or staff member appears in the game.

## License

Code: MIT, see [LICENSE](LICENSE).
