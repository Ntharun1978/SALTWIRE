# SALTWIRE | The Unlisted Sea

A story-driven, open-world action-adventure for landscape phones

> The post office scale says the letter weighs 1,204 people. Your brother is one of them.

Game design and implementation brief · Version 2.0 · Original concept · Android first · Ready for an AI coding agent

## How to read this brief

**Part one, sections 01–29,** is the design. It says what the game is. **Part two, sections 30–36,** is the build contract. It says how an agent builds and proves it. If the two disagree, part two wins for numbers, IDs and file formats, and part one wins for story and feel. Record the conflict in the decision log.

### What changed in version 2

| Area | Version 1 | Version 2 |
| --- | --- | --- |
| Scope | Build the whole campaign in one run | Release 1 is the Quay and Rainroot. Everything else waits for the owner’s approval. |
| Main twist | Could leak in the first eight minutes or on Lantern Deep | Protected until the fourth slip, with an automatic check |
| Boss length | A skilled player could finish the heron in two openings | Every opening has a damage limit, so fights hold their length |
| Growth | Four plain upgrades | Four upgrades with two swappable fittings each |
| Right thumb | Five buttons plus the camera | Four buttons, with an automatic combat camera |
| Colour code | Iri’s red and the link gold matched the scenery | Two reserved colours and a new scenery palette |
| Length | 5–7 hours, untested | 3–5 hours for the main story, measured at each milestone |
| Names | The bird was called Pip | The bird is called Tuck, and Saltwire is a working title |
| For the agent | Milestones and rules in prose | Tasks with proof, data files, a layout, checks and stop points |

## 01 / Start here / Instructions for the coding agent

Build Saltwire as a playable, offline, third-person 3D adventure. The player controls Iri at every crossing. The world is a physical interpretation of the internet, with tidal cables, living archives and migrating messages. Everything runs locally. There is no live web access in the game.

### Copy this instruction with the full brief

> Act as the lead developer of this game. Read sections 01 and 30–36 of the brief completely, then read other sections when a task points to them. Inspect the repository first. Preserve existing work and give this game its own project if the repository contains another game. Create the files that section 30 asks for, extract the data files from section 33 and run the validator. Then complete the tasks in section 34 in order, starting with T-001. Work on one task at a time. A task is done only when its proof exists and every earlier check still passes. Never invent a test result. Stop after task T-034, report what is finished and what is not, and wait for the owner.

### Five facts to hold on to

1. **Release 1 is the goal.** It contains the Quay, a real stretch of sea, all of Rainroot and the first radio scene. It must feel like a complete short game.
2. **Later islands are reference.** Sections 13–18 and 20–23 describe them so that systems are built with room to grow. Do not build their art, scenes or bosses yet.
3. **Data drives content.** Health, timings, quests and dialogue live in the data files. Never type these numbers into a script.
4. **Grey boxes come first.** Make each route playable with plain shapes. Add art only after it passes its checks.
5. **The owner decides some things.** Section 36 lists them, with a default for each so work never has to wait.

### Engine and delivery

Use Godot 4.8 stable, GDScript and the Mobile renderer. Record the exact version string. If that version blocks a task, record the reason and use the newest patch of the same minor version. Produce original assets, including models, animation, UI and sound. Record sources and licences for any dependency. Keep signing secrets outside source control. Deliver source, a locally installable test APK where supported, build steps, test results and remaining issues. Do not publish externally.

### What has to survive every iteration

**Freedom.** In the full game, four domains open in any order after a short introduction. In Release 1 the player can still walk away from any job, sail between the two islands, leave a boss and return later. The map is a guide. The terrain is playable.

**One tool.** Iri’s spool makes bridges, returns dangerous signals and ultimately lets people decide who can reach them. Teach each use through movement before testing it in a fight.

**A finite story.** The full game has one home port, four outer domains, one hidden town, four mid-bosses, four domain guardians, one final boss, eight side stories and three endings. Aim for 3–5 hours on the main route and 5–7 with everything. Release 1 should take 45–75 minutes. Validate by playtesting. No grinding, energy timers, gacha or login.

## 02 / World atlas / A sea made of messages

Ships sail on copper currents between settlements. When a route is listed, mail, visitors and rescue crews can follow it. When it is removed, the destination still exists. The fog simply returns incoming travellers to the last known buoy.

### Routes and places

| Place | Coordinates in metres (east, north) | Landmark and purpose |
| --- | --- | --- |
| H · Spindle Quay | 0, 0 | Brass sorting wheel, home, training, outfit bench and post office |
| A · Rainroot | −620, 410 | An upside-down tree with rain climbing its roots. Routes and names. |
| B · Kiln Sound | 490, 600 | A glass ribbon curls out of a furnace. Copies and saved memories. |
| C · The Fold | 710, −350 | A flock of sails hangs motionless in the wind. Broadcast and repetition. |
| D · Lantern Deep | −520, −590 | A lighthouse shines down into the water. Privacy and permission. |
| E · Bellwake | 0, 950 | A bell tower rising straight out of the water. A community erased from the directory. |

### Build a continuous coast

Connect H to A, B, C and D by navigable water. Outer routes A–B, B–C, C–D and D–A form a loop of shoals, paths and ferry cables. Add a northern channel between A and B for E. Until opened, a looping wake and a warning buoy turn the skiff gently back. No forced return to H.

Each outer island is about 420–540 m across. Give each a dock, a lookout, two walking routes, a mid-boss site, an inner sanctuary, two side stories and three optional discoveries. Keep a surprising sight within 20–40 seconds of normal travel. Use metres as layout targets. The coordinates define centres, not collision boundaries.

**Axis rule.** Every coordinate in this brief is (east, north) in metres. In Godot, east is +X, up is +Y and north is −Z, so (−620, 410) becomes `Vector3(-620, y, -410)`. Convert in one helper function and nowhere else.

## 03 / Cast / The people behind the addresses

### Iri Sen · player character, 23

A courier who left Bellwake after a quarrel with her younger brother. She promised to return for the boat festival, then took another shift. She believes a delivery is successful when it arrives. Her final lesson is to ask whether anyone wants to receive it.

**Read at phone size.** Brown skin, dark curls tied high, triangular vermilion cape, ink trousers, strapped sandals, square cream satchel, large brass spool between the shoulders. An orange thread tied around her finger is Teo’s reminder. The spool spins visibly before a throw. On landing, she drops one hand to the ground and the cape settles a beat later.

**Playable performance.** Walk with a careful heel, lean into a run, counterbalance on cable, turn shoulders into a throw. At rest she checks the satchel twice. After finding Teo she checks it once. Keep the face visible in conversation and the silhouette clear from behind.

### Teo Sen · boatbuilder, 19

*Agent note. The next paragraph contains the main twist. The player may not learn it before all four slips are found. See section 19.*

Blue work apron, one sleeve rolled high, folding oar. Teo fixes physical things and distrusts grand promises. He orchestrated the town’s disappearance at its residents’ request. He hid a distress channel inside the only object he knew Iri would never discard, a returned letter. He wants medicine, supplies and the right to say no to strangers.

### Tuck · mechanical paper swift

An ivory bird with a forked tail and a brass date stamp for a foot. It points its beak at an interesting sound and folds flat when danger approaches. It can replay only sounds already recorded. Its name comes from the way it tucks itself flat. Three notes gradually become the ferry whistle from Iri’s childhood. Tuck has no combat damage or health bar.

### Sela and the Registrar

**Sela**, the port postmaster, wears a green visor and keeps two mugs at her desk. She approved the automatic delivery policy that started the crisis. Her clipped instructions give way to a public admission. She will eventually ask before opening a letter.

**The Registrar** is a service built to keep every resident reachable after an earlier flood. Its smiling porcelain face is a stamp mounted on a rotating sorting carousel. It believes refusing a delivery is indistinguishable from dying. It sincerely wants to save the town.

## 04 / Opening script / A letter too heavy to lift

### Q00 · The last shift

**0:00–0:30.** A bell rings once. A little boat bumps an empty berth. Iri walks into the post office carrying a single damp envelope. A close shot shows her own handwriting and a red RETURNED stamp. The scale bends through the counter. Show the weight in people. Cut to player control as a wheel rolls away.

> Sela — “What did you put in there?” / Iri — “An apology.” / Sela — “For the whole island?”

**0:30–2:00.** Walk to the wheel with the left stick. Drag to look at the empty space on the wall map. Tap Use to refit the wheel. The map spits out residents’ name tags. Let the player turn over Teo’s tag. Tuck drops out of the envelope and plays two short notes. Teo’s voice breaks through.

> Teo — “Iri, if this reaches you, the town is still here. Whatever you do, don’t—” [Salt crackle.]

**2:00–4:00.** Follow Tuck or explore the fish market. A handcart has broken the footbridge. Both sockets are visible. Tap Thread to span the canal and walk across. A fish seller follows. Looking back reveals a line of customers crossing the player’s bridge. On the far bank, the seller gives Iri a healing flask.

**4:00–6:00.** At the pier, a Nipper grips the mooring. Sidestep its striped lunge and strike the clasp. A buoy launches a harmless pulse. Thread the buoy to a bell and return the pulse. The bell rings the third note. Failure repeats just that lesson. Offer a guided demonstration after two misses.

**6:00–8:00.** Stamp the Quay post. Sela hands over the skiff key and four blank witness slips. The horizon clears. Point the camera briefly towards each landmark. Iri can take the tiller immediately, talk to Sela or walk around the market.

> Sela — “Bring me a name, a memory, a voice and a choice. Then I can find the channel.” / Iri — “And then I bring him home.” / Sela — “Then you ask him.”

**Protect the mystery.** Iri must leave the Quay believing that something took the town. No line, sign or journal entry in Q00 may suggest that Bellwake chose to disappear.

**Commit Q00.** Save the skiff, Tuck, spool, flask, H post and all four leads together. Default camera faces Rainroot. No compulsory first island. All timings are first-play targets.

## 05 / Landscape HUD / Two thumbs, a full horizon

### Touch layout

| Control | Position within usable screen | Behaviour |
| --- | --- | --- |
| Move | Left thumb, 14% x / 72% y | Floating stick or fixed base. Walk, run, steer. Full tilt sustains sprint outside combat. |
| Look | Unoccupied right half | Drag to orbit. Release to ease behind travel after 1.5 s. Disable auto-centre in settings. |
| Strike | 91% / 70% | Tap or hold for a three-hit chain. On skiff, hold for full sail. |
| Dodge | 79% / 84% | Directional dash. At sea, brake. |
| Thread | 77% / 58% | Tap to connect highlighted pair. Hold to preview alternatives. |
| Step | 91% / 43% | Jump, mantle, board, talk or inspect as labelled. In a fight this stays Jump. |
| Heal | Left thumb, 11% / 34% | Tap the flask. Show count and refill rule. Hide at full health outside combat. |

### Layout contract

Reserve the centre for the route and enemy tells. Top left shows health and two dodge pips. Top centre shows compass or boss health. Top right opens chart and pause. Tap a visible enemy for lock, tap again to release. No action requires simultaneous camera drag and button press.

**Four buttons on the right thumb, never five.** Heal sits above the left stick, because the player stops to drink anyway. While an enemy is locked, or during any boss fight, the camera frames Iri and the target by itself. A player must be able to win every fight without touching the camera.

 In combat, Thread also operates highlighted puzzle levers. After combat, Step handles Release and Listen.

Use at least 48 dp Android hit areas and 44 pt iOS for primary controls. Use 60–68 dp for Strike when space permits. Percentages are starting centres after safe insets. Solve overlaps using real device units and 8 dp gaps, then shift controls inward as needed. These starting centres keep 8 dp gaps at 568 × 320, 640 × 360, 800 × 360, 891 × 411 and 1024 × 768 dp with a 24 dp inset on each side. Recheck whenever a size changes. Provide left-handed mirroring, 80–140% visual scale with minimum hit areas, opacity and drag-to-reposition with reset.

Capture each finger by ID at touch-down until release or cancel. A camera swipe across Strike never attacks. Clear held inputs on pause, focus loss and scene change. Allow movement with any single action. Provide press highlights, optional haptics and text feedback.

## 06 / App flow / From launch to coming back

### First launch and return

| Screen | Player action and result |
| --- | --- |
| Boot | Load preferences, validate local saves, show logo once and allow skip. Open in either landscape rotation. Respect insets and reflow on window resize. |
| First visit | Select text size, contrast, handedness, difficulty and subtitles with a live sample. Defaults work in one tap. Open title with harbour ambience. |
| Title | New Voyage, Continue if valid, Load, Settings, Credits. Show last location, playtime, objective and slot. Three local slots. Confirm replacement with the location and date. |
| New Voyage | Select a blank slot, then Q00. On a replay, offer tutorial skips that grant identical state. |
| Sailing or walking | One tracked objective and distance on compass. Tap chart for Map, Letters, Gear and People. Close to previous view, keeping camera and focus. |
| Conversation | Speaker, two short lines, advance, log and skip. Pause simulation. Skipping stops before choices and applies all mandatory events once. |
| Pause | Resume, Settings, Save and Quit, Return to Last Post, Title. Warn where combat will restart. System Back closes the innermost layer first. |
| Defeat | Retry Encounter, Change Assists or Leave Arena. Restore encounter supplies. Retain all permanent progress. |
| Credits | Skippable after the ending flag saves. Continue loads the changed world. Load Before Decision replays the choice in a separate branch. |

### The player should always know what to do next

The map opens at the player and shows discovered posts, hand-drawn landmark outlines, named shipping lanes and one personal pin. Tap an unknown silhouette for a rumour, never an instant warp. Letters lists active jobs, completed jobs and one plain-language next step per job. Selecting Track changes guidance without cancelling other jobs.

If the player returns after leaving the app, show a dismissible recap with the last event, goal and nearby post. Example wording is “You freed the rain bell. Follow the rising rain to the hanging orchard.” Pause simulation and audio on interruption. Return to a Resume overlay.

## 07 / Traversal / The road you carry

### Ground, air and water

Walk at 2.2 m/s, run at 5.5 and sprint at 7.2. Give the jump a 1.2 m apex, 120 ms late-jump grace and 150 ms input buffer. Auto-mantle marked rims up to 1.6 m. Ordinary slopes up to 42 degrees are walkable. Use slanted edges and foamy runoff to show slippery surfaces. Catch low ledges on a near miss.

Set the camera about 4.8 m behind and 2.3 m above Iri. Start with 60° vertical field of view. Shorten the camera arm at walls, fade near leaves, maintain a clear view of landing surfaces, and pull back during group fights. Give a separate sensitivity slider per axis. The skiff widens the view without forced roll.

At a mooring, tap Board. Push forward for 9 m/s or hold Sail for 16 m/s. Release to coast. Auto-align to a dock within 5 m at low speed. Permit free landing at sandy beaches. At sea, Step becomes Land near a shore. Iri swims at 3 m/s, can climb ladders and can call the skiff from any safe shore or calm open water. No drowning timer. Disable skiff collision damage.

### Thread rules

Brass rings with matching etchings indicate legal pairs. Stand within 4 m of an origin. Highlight a visible partner up to 22 m away by view angle, then distance, then stable ID. Show a dotted path and destination symbol. Tap to commit. Hold for 0.25 s to preview, drag to another compatible ring and release. A cancel zone and a tap-to-cycle mode support one-thumb use.

A bridge forms in 0.4 s. Its bright core has a 1.6 m walkable ribbon and gentle centre assistance. Only one temporary bridge per player. Block replacement while any traveller occupies it and display “Someone is crossing.” Stamp a far-side clasp to turn a designated shortcut into a permanent road. Others retract when replaced. A permanent road consumes no slot.

Combat signals use a separate temporary link. Pair a charged source to a matching receiver. The next pulse takes that path and the link dissolves. It never deletes a bridge. If no valid target exists show an empty ring and keep the input free. A missed pulse always regenerates.

## 08 / Teleportation / The post that remembers you

### Eleven stamp posts

H0 at the brass wheel. Each outer island has a public dock post and a second post near the guardian entrance. E0 stands in Bellwake market and E1 at the sorting hall. Stamp H0 during Q00. Other posts are optional. Keep retry pads available independently. Posts are separate from automatic retry checkpoints.

A post starts as a closed brass mouth. Walk within 3 m and tap Stamp. Ink spreads across the map, the post opens like a flower, supplies refill and a pinpoint appears. From any safe grounded position, open Map, pick a stamped post, review its name and nearby objective, then tap Travel. Free, unlimited and optional. Back cancels before confirmation.

### A trip from Rainroot to Kiln Sound

Iri is on a dry bank with A0 and B0 stamped. She selects B0. Tuck folds around the screen. The camera follows the envelope through a cable for up to 1.2 s, then shows a progress mark if loading takes longer. She unfolds facing Kiln Sound’s glass ribbon. The skiff is waiting at its dock. Her tracked Rainroot letter remains selected until changed.

| Situation | Required response |
| --- | --- |
| Unstamped destination | Offer Place Pin and a route hint. Explain that visiting unlocks travel. |
| Swimming, falling or sailing | Explain “Reach dry ground first.” Offer nearest landing marker. |
| Encounter or pursuit | Show “Break pursuit to travel.” Allow after 5 safe seconds. Boss pause offers Leave Arena with a reset warning. |
| Dialogue, scripted choice or active transfer | Finish or cancel the interaction before opening the travel selector. Ignore duplicate confirms. |
| Failed load or interruption | Restore origin and supplies. Keep destination unlocks. Retry or return to map. |
| Unsafe arrival | Fall back to the region’s tested dock pad, then H0. Face away from edges. Give 3 seconds of protection. |

### Protect exploration

Activate each post in person on foot. A stamped sanctuary never bypasses an unfinished encounter. After a warp, recall the skiff to the destination’s dock, retain permanent shortcuts and retract empty temporary bridges. In settings, offer a short fade in place of the cable ride. Walking routes stay open after every ending.

## 09 / Combat / Read the signal, turn it back

Iri attacks machine clasps with a blunt brass shuttle. Defeated constructs unfold into everyday tools. A guardian returns to work after Iri removes its faulty order. There is no reward for harming a resident.

### Starting values for playtests

| System | Initial tuning |
| --- | --- |
| Iri | 100 health. Three flask charges, 35 health each, 0.65 s drink. Posts and fresh encounter attempts refill supplies. |
| Strike | 2.4 m reach. Three hits deal 10, 12 and 18 over 1.35 s. Chain resets after 0.8 s idle. Short forward assist stops at edges. |
| Dodge | 3.5 m over 0.38 s. Protected from 0.06 to 0.30 s. Two charges, one restored per 1.6 s. No sprint cost. |
| Aim | Prefer the nearest visible enemy in a forward cone of 55° either side. Lock up to 14 m. Break after 1 s behind solid cover. |
| Threats | Light hits 8, heavy hits 18, field ticks 5 per second. Give 0.65 s protection after a hit. Avoid chained knockdowns. |
| Signal | Receiver highlights at least 1.5 s before a required return. Wrong pairing fizzles with no cost. Offer a visual replay after two misses. |
| Recovery | Normal enemies return after rest or region reload. Bosses stay resolved. No currency or story item loss on defeat. |

### How fights change with route order

Listed HP covers both halves. Outside a specified opening, armoured bosses take no damage.

**Each opening has a limit.** A mid-boss clasp absorbs at most one quarter of maximum health per opening. A guardian absorbs at most one sixth. When the limit is reached, the clasp snaps shut with a bright chime, the boss staggers and the next pattern starts. Damage never carries across the halfway line. This gives a mid-boss at least four openings and a guardian at least six, so a skilled player sees the whole fight and a new player needs only two short chains per opening.

 Lock rank at the first entry into each individual boss fight. Rank equals the number of outer guardians already resolved. Multiply listed boss health by 1.00, 1.05, 1.10 or 1.15 for ranks 0–3. Telegraph windows and puzzle rules stay constant. Round to nearest integer. The final encounter has fixed values. Mid-boss target is 60–120 seconds. Guardian target is 2–4 minutes including puzzles.

A simple timing model supports these values. It estimates about 75 seconds for a skilled player and 90 for an average one against a mid-boss, and about 2 minutes 20 seconds and 2 minutes 50 seconds against a guardian. A new player may need about 2 minutes 20 seconds and 3 minutes 40 seconds. The model uses assumed reaction times, so replace it with recorded playtests at M1.

**Story** reduces incoming damage to 60%, expands required signal windows by 0.75 s and offers automatic pairing. **Voyage** uses the defaults. **Storm** adds 20% incoming damage. Permit changes on pause and retry. Separate assists include hold-to-attack, slower combat, longer tells, no camera shake and invulnerability. All endings remain available.

## 10 / Ecology / What lives on the routes

### Field encounters

| Creature | Recognisable tell and player response |
| --- | --- |
| Nipper · 30 HP | A slate-blue crab with a stapler claw. Three clicks and a dashed lane precede a 0.9 s lunge. Sidestep and hit its back. |
| Misprint · 40 HP | A sheet of wet newsprint folds into a dog. Its shadow peels away 1 s before a pounce. Dodge toward the empty sheet. |
| Drummer · 45 HP | A barrel on legs raises two mallets for 1.2 s. Jump the ground ring or dodge through it. A broken beat exposes its lid. |
| Scanner · 35 HP | A glass ray traces a cone for 1.4 s. Leave the striped area or take cover. Returning a pulse grounds it for 4 s. |
| Knot · 55 HP | An animated coil hides under a patterned grate. A rising spiral warns of a 1 s snare. Move out or strike the loop to escape. |
| Repeater · 50 HP | A kite parrots a nearby attack once, 1.6 s later. The echo carries a double outline. Sever its ground tie to cancel the copy. |

### Encounter director

Start with two visible enemies after Q00. Allow up to four in a standard camp and at most two attackers preparing hits at once. Maintain 1.2 s between overlapping strikes at the player’s position. Never spawn inside the camera view or within 12 m of a post. A pursuing creature returns home after 35 m. Boss arenas clear ordinary enemies before closing.

Rainroot pairs Nippers with Knots. Kiln Sound introduces Misprints beside Drummers. The Fold uses Repeaters and Drummers. Lantern Deep combines Scanners with Knots. Bellwake’s streets are safe. Optional seaborne encounters involve following wildlife through a current. Avoid combat on the boat.

### Power without grinding

Each outer guardian grants +10 maximum health, one permanent traversal technique and a witness slip. Each side story awards one brass seal and a visual souvenir. Spend two seals at the Quay bench per upgrade, once each, in any order. Eight seals buy all four.

Every upgrade offers two fittings. Buying the upgrade unlocks both, one is active at a time, and the bench swaps them for free. All effects are numbers in `data/upgrades.json`, so no fitting needs new animation.

| Upgrade | Fitting one | Fitting two |
| --- | --- | --- |
| Sail | Fair Wind. Skiff is 15% faster. | Sure Keel. Turns 30% tighter and stops in half the distance. |
| Flask | Deep Flask. Heals 10 more. | Quick Sip. Drinks in 0.35 s instead of 0.65 s. |
| Dodge | Light Feet. A charge returns 0.2 s sooner. | Long Step. Dodge covers 4.5 m instead of 3.5 m. |
| Tuck | Keen Ear. Doubles the range of discovery hints. | Early Bird. Signal receivers light up 0.4 s sooner. |

Any build can finish the story. There are no levels, loot or damage upgrades. Call the game an action-adventure, not an RPG.

At every dock, pair a small practice rig with the local puzzle rule. A player arriving here first can learn it without taking damage. After ten seconds of inactivity, Tuck indicates the first valid socket.

## 11 / Domain A / Rainroot and the stolen names

**Witness A · Name.** Green rain rises from the sea into a vast canopy. Cable roots curl around terraced houses. The village ferry announces destinations nobody has ever heard of. The dock sign changes each time the player turns away.

### A1 · A boat for Nobody

At A0, the ferryman Lio is trying to take his sleeping daughter home. Each time he reads their address, the ferry circles the pier. Pick up a waterproof name tile and compare its fish symbol to the one sewn inside her coat.

> Lio — “She used to know the way with her eyes shut.” / Iri — “Then let’s follow what she remembers.” / Daughter, half asleep — “Fish. Drum. Big bird.”

Go through the fish-shaped root by the low mud trail or climb the canopy ropes for a quieter approach. Both meet at the drum sluice. Route an upward pulse into the drum to lift a gate. Tuck stamps the fish, drum and bird into the journal as visual clues. The sailcloth heron dives on the last note.

### A2 · The orchard overhead

Free the heron and ride its lowered wing to the aqueduct. Stamp the shortcut back to Lio. At the hanging orchard, match the fish, drum and bird symbols on three rotating fruit baskets. A wrong symbol shakes and stays editable. Matching opens the rain lift to post A1 at the upper cistern.

Walk around the cistern to see a hundred names threaded onto one address. Find Teo’s orange boat tag in the tangle. Face the Root Clerk. The restored rain runs downhill, the correct dock signs stay fixed and the ferry finally reaches the sleeping girl’s house.

### A3 · A name is a person

The Clerk releases an order grouping the town’s names under a single rescue address. A handwritten objection reads “There are 1,204 answers to this question.” The signature is Teo’s. Tuck records the first proof that the residents were treated as one recipient.

> Lio — “You can bring a hundred people to a pier. You still have to ask each one where they’re going.”

**Grant Rootline.** Green vine rings now extend a bridge up to 35 m instead of 22. A long span leads to the tree’s crown and a shortcut to the western shipping lane. No mandatory passage in another outer domain requires it.

## 12 / Encounters A / The heron and the Root Clerk

### Mid-boss MA · Hem, the sailcloth heron

**Appearance.** A pearl-white wading bird, three times Iri’s height, with wooden ribs, jointed brass legs and a sailmaker’s needle for a beak. One torn wing has been sewn to the aqueduct by a bad delivery order. The fight takes place across three stone arches over a shallow pool.

**First half · 240 HP.** Hem sights down its beak. A stitched lane appears for 1.2 s. Dodge beside a marked seam so the needle pins itself to stone. Its ankle clasp opens for 5 s. Between pins, an unfurled wing sweeps low after a 1 s whistle. Jump or dodge. The next seam appears near the player.

**Below half.** One arch drops. Build a cable crossing or circle through the shallow pool. Route the charge from a sparking needle to the grounded sewing wheel to open both clasps for 7 s. Repeat as necessary. If the player falls, a water chute returns them to the nearest arch. At zero, tap Release or wait for Tuck to cut the final stitch.

> Iri — “Easy. That’s a wing. They’ve been using it as a signature.”

### Guardian GA · The Root Clerk

**Arena and read.** A walking banyan with four filing drawers for knees stands in a circular cistern. Paper leaves shake before an attack. Three labelled drains occupy the rim. The active drawer displays the same cutout as its matching drain.

**First half · 620 HP.** A stamp foot lifts for 1.4 s before crushing a marked circle. Lure it onto a rain jet. Thread the lit foot to its matching drain. The Clerk kneels for an 8 s damage window. Hitting a closed drawer makes its symbol ring and Tuck points to the drain.

**Below half.** Roots split the floor into lanes. One always leads to the lit drain. Two heavy stamps alternate with a slow ring wave. The correct drain now moves one socket clockwise between cycles, announced by leaf movement. Use the same return to expose the ledger.

**Resolution.** The drawers become ferry ticket boxes. Save GA, restore the route, grant the A reward once and play A3. Retry starts on the cistern rim with the orchard puzzle preserved.

## 13 / Domain B / Kiln Sound and the perfect copy

**Witness B · Memory.** Salt flats reflect a ribbon of molten glass. Black basalt shelves split in the heat. In a workshop, a woman places two bowls at a table, empties one and sets it down again. A minute later she repeats the movement exactly.

### B1 · Six minutes of breakfast

Talk to Rumi, a glassworker sheltering behind the workshop. The woman at the table is a recording of her mother. A machine keeps replaying the morning before the flood. Rumi needs one detail the loop keeps hiding.

> Rumi — “Watch her hand. She’s about to write something.” / Iri — “On the bowl?” / Rumi — “On the steam.”

Follow the cool shadows under the salt barges or jump the black stepping stones along the kiln. Hot glass hisses for 2 s before it burns. Shaded tiles and wooden paths stay safe. Connect a steam vent to the workshop window. The writing appears backwards. Walk around the glass to read “DON’T SEND TWICE.”

### B2 · A room full of yesterday

The warning wakes the Cinder Twins. Defeat them to release the cooling cart. Push it along either rail by connecting the active vent to the desired switch. The left rail reveals the original bowl. The right reveals an optional kiln view and loops back. Compare the bowl’s repaired crack with three stamped replicas.

Place the original in the empty window. The image advances beyond breakfast for the first time. Rumi’s mother, once a dispatcher, marks a second outbound parcel with exactly the same delivery number as the first. Pass the upper post and enter the circular annealing chamber.

### B3 · Keep the crack

After the Glassmother fight, Rumi lets the recording finish. Her mother drops the bowl, laughs, then leaves for work. A paper roll reveals that every unanswered rescue message was sent again, with previous copies still waiting. The backlog has grown into a tide capable of sinking the island’s landing platforms.

> Rumi — “I’d forgotten that laugh. They always cut it off before the mistake.” / Iri — “Shall I save this version?” / Rumi — “Just the sound, please.”

**Grant Heatstep.** Tap Jump again over a striped updraft for a 4 m lift. It opens rooftop routes in the port and a high viewpoint over the northern channel. The breakfast table stays empty. Rumi starts making visibly repaired bowls.

## 14 / Encounters B / Two reflections and a furnace

### Mid-boss MB · The Cinder Twins

**Appearance.** Two blue ceramic hares with bellows for lungs and gold fracture lines. One is an image projected by the other. The real hare compresses the sand and leaves square footprints. The false one throws an outline with no weight.

**First half · one shared 260 HP bar.** Both crouch for 1.1 s and spring in opposite arcs. Move out of the two landing rings, follow the prints and strike the real hare during the 5 s refill. Hitting the false one pops a harmless puff and highlights the next footprint. The copy cannot deal contact damage.

**Below half.** Steam hides the tracks. Connect either vent to the cold wall. Condensation draws the true silhouette for 7 s. Both hares trade sides after each opening. A missed connection vents safely and resets in 4 s. Release the shared clasp to turn the pair into the cooling cart’s two pumps.

### Guardian GB · Glassmother

**Arena and read.** A glassblower’s furnace on six fingers crawls around a mirrored turntable. Its central bowl contains a tiny breakfast room. The long furnace neck draws a bright chalk line before breathing flame. Matte floor panels stay safe.

**First half · 640 HP.** A 1.6 s inhale indicates a sweeping fan. Hide behind a stone baffle or dash past the neck. Heat a black panel with the fan. Link the panel to a cooling nozzle before the following breath. The shock opens the furnace door for 9 s. A quenched panel returns after each cycle.

**Below half.** The back wall projects a second neck that mimics the sweep a beat late. Only the real neck casts a moving floor shadow and shakes dust from the baffles. Link a panel heated by the true fan. The false sweep outlines the route but never hurts. One baffle remains between the player and each real sweep.

**Resolution.** The central bowl breaks open without harming its memory. Glassmother becomes a communal kiln. Save GB and B3, cool the main floor, open a ramp back to B0 and add Rumi’s repaired cup to the post office. Retry restores panel state and leaves the original bowl installed.

## 15 / Domain C / The Fold and the runaway choir

**Witness C · Voice.** Cliffs fold like paper fans. Bright fishing kites hang above the steps of an amphitheatre. A voice calls “Help” from a hundred sails. Every answer makes the cry louder. Dock workers have begun communicating in hand signs.

### C1 · The space between calls

Meet Venn, a conductor wearing a scarf covered in knots. He taps two short beats and holds his palm up. The nearest sail goes quiet. Tuck repeats the two notes in Teo’s recording. They match the ferry whistle.

> Venn — “A call has a space at the end. That’s where somebody else gets a turn.” / Iri — “Who took the space?” / Venn — “We did. We were so eager to help.”

Follow the sheltered cliff stairs or ride a gust across the footbridge. Windsocks flatten and white lines stream across the floor 2 s before each gust. A waist-high parapet protects the inside lane. On the platform, thread the loudspeaker to a wool screen. Walk through the opening made by its silence.

### C2 · A song with a hole in it

Fight the Bellram at the abandoned bandstand. Use its released bell as a counterweight to lower the upper stairs. At three wind organs, select two short reeds and one closed shutter, matching the knot pattern on Venn’s scarf. The rhythm can be entered in any tempo. Replaying the clue displays the same sequence as raised bars.

The organ stops for one breath. In that gap, Tuck catches a much quieter reply from Bellwake. Pass the high post, turn the listening horn toward the quiet sail and confront the Chorus Ray.

### C3 · An answer, at last

The Ray folds its wings. One unamplified voice comes through, recorded by a rescue nurse. “We have fresh water. Send insulin and lamp oil. Please stop the empty ferries.” The Registrar kept broadcasting the original call while drowning out every update. Teo can still send messages through tiny gaps.

> Venn — “What do we play for them?” / Iri — “Nothing for a moment. I want to know if there’s more.”

**Grant Sailskin.** Hold Jump after leaving a ledge, or use its toggle, to spread Iri’s cape for up to 6 s. Glide at 6 m/s with a slow descent. Wind lifts on marked routes recharge it. The choir becomes a quiet weather station.

## 16 / Encounters C / The rhythm of an opening

### Mid-boss MC · Bellram

**Appearance.** A mountain goat built from curved horn speakers, its clapper swinging below its chin. Square hooves tap two beats. Its chest grille expands in time with the matching bars on the ground. The bandstand has springy canvas walls and two wool screens.

**First half · 250 HP.** After two visible hoof taps over 1.4 s, Bellram runs straight. Stand before a wool screen and leave the lane before impact. The screen muffles its horns, opening the chest for 6 s. A charge into ordinary canvas bounces it back along a second clearly marked lane.

**Below half.** The ram kicks a screen loose. Thread the loose screen to a floor weight to hold it for the next charge. The second screen stays usable but lies across a gust lane. The ram shakes its head for 2 s before it turns. After release, its bell becomes the stair weight and the quiet animal noses Iri’s hand.

### Guardian GC · Chorus Ray

**Arena and read.** An enormous manta made of fifty hand-painted kites circles the open amphitheatre. Its tail trails little flags. The shadow draws the actual strike path, while stationary shadows are harmless echoes. Two cloth-covered receivers face each other across the stage.

**First half · 600 HP.** A slow dive shows a narrowing fan for 1.8 s. Run out of the outline and route the tail’s broadcast into either muffled receiver. The Ray settles on the stage for 8 s. Hit the windlass at the wing root. A missed dive is followed by a waist-high wave with a visible break.

**Below half.** A second set of kite shadows follows the Ray. Watch for the tail with moving flags. Its two pulses are 2 s apart. Send the first into one receiver and the second into the other. The first receiver remains charged until success, even across loops. Both discharge when the Ray lands for a 10 s opening.

**Resolution.** Its kites distribute as weather vanes across the island. Commit GC and C3. Let the player glide from a safe balcony to the stage or take the stairs. Retry clears charges, keeps the organ solution and restarts on the stage.

## 17 / Domain D / Lantern Deep and the closed door

**Witness D · Choice.** A lighthouse beams into a hollow beneath a black reef. Inside the air-filled caverns, mirrored tide pools shine like windows into private kitchens. The rooms go dark one by one as the beam reaches them.

### D1 · Knock before entering

At the cave mouth a keeper named Una closes the night gate. She will let a courier in only if they understand her lamp. A lit open palm means welcome. A shutter crossed by a bar means wait. Tap Knock at the gate. Wait 2 s without using Thread when the barred shutter appears. Iri lowers the spool. Una opens it herself.

> Una — “A door can be closed with someone perfectly alive behind it.” / Iri — “You know my brother.” / Una — “I know his knock.”

Walk the upper catwalk past moving pools of light or take a longer low path through tide caves. Water marks rise for 3 s before a wave. Climb a marked shelf or let the wave carry Iri to a safe lower ladder. No underwater oxygen sequence.

### D2 · The door that chose

Two open palms request lantern light. Connect each source only to the matching open shutter. The closed room remains unlit and its resident opens a side passage. A wrong link bounces harmlessly. At the passage exit, the Locksmith Eel mistakes Iri’s spool for a tool of forced entry.

Free the Eel, then descend in a glass lift. Find a wall of brass switches, too long to count, each with its own worn handle. One by one, their tiny shutters closed on the same night. A salt crust hides the counter that would say how many there are. The keeper offers a lens for reading worn ink. Pass the lower post and enter the Inward Light.

### D3 · Closed from the inside

The Inward Light turns to the sea. Through Una’s lens, the wear on the handles tells the story. Every switch was closed from the inside, by hand, on one night. Beneath the last switch lies a sealed register, crusted shut. Tuck takes an impression of the seal. The Choice slip proves that people acted. It does not yet say who they were, how they decided or why.

> Iri — “Every one of these was closed from the inside.” / Una — “By hand. All in one night.” / Iri — “What were they hiding from?” / Una — “You’re asking the reef. Ask them.”

Keep the register sealed on screen until the player holds four slips. A player who starts here should leave with a stronger question, not the answer.

**Grant Shade.** Thread a striped light beam to a black mirror and a 10 s corridor of shade appears. It reveals hidden routes behind reflected walls and protects against scanner cones. The keeper replaces the public viewing windows with shutters controlled from inside.

## 18 / Encounters D / What the lighthouse sees

### Mid-boss MD · Locksmith Eel

**Appearance.** A long brass eel whose backbone is a row of piano keys. A large padlock makes up its jaw. It swims through the open channels between three dry stepping platforms. A raised key and a chevron in the water show its next exit.

**First half · 270 HP.** A ripple widens for 1.5 s before the Eel breaches across a platform. Dodge sideways. The jaw catches in the rail for 5 s if the player is near its end. Hit the raised key or connect the jaw to an open palm receiver to extend the opening by 2 s.

**Below half.** The Eel locks one platform behind a barred shutter. Knock at the adjacent lamp. Wait until the palm opens, then send the Eel’s next pulse through it to expose the key for 8 s. A rushed return bounces. The lamp opens again on each pass. Safe rails around the two other platforms keep the first strategy viable.

### Guardian GD · The Inward Light

**Arena and read.** An enormous hermit crab carries a lighthouse instead of a shell. It rotates a single faceted eye around the room. Its claws guard the base of the tower. Four freestanding shutter screens scatter across a circular dry floor.

**First half · 660 HP.** The eye narrows for 1.8 s before a sweeping beam. Move behind a screen. A resident opens a palm on one of two wall lamps. Link the beam collector beside the screen to the open palm. The reflection turns the shell and reveals the winding key for 9 s.

**Below half.** A claw slams the previous hiding place after a marked 1.4 s wind-up. Change screens. A barred lamp lights first as a decoy. Wait for the palm, then return the beam. Keep a minimum of two screens intact. If fewer remain, the next claw raises a replacement from the floor.

**Resolution.** The crab walks out through a sea gate and sets its light on the reef, guiding ships in. Commit GD and D3. The shutters now show only invited messages. Retry restores all screens, preserves the glass lift and positions Iri at the entrance.

## 19 / Story structure / Four truths in any order

### Let discoveries change the conversation

Store the four slips as a set. Each local closing scene delivers exactly one fact. Then play the next count-based radio scene on safe ground. If interrupted, queue it until heard or skipped. The nearest post relays Sela’s voice to Iri’s spool. The player does not need to sail back to hear it.

| Count | Scene and permanent change |
| --- | --- |
| 1 · Receipt | Sela asks Iri to weigh the envelope again. It still weighs 1,204 people. “That’s no parcel. It’s a list of people who never answered.” The Quay hangs one coloured sail for each recovered slip. |
| 2 · Confession | Sela admits she signed an order after the flood. “I told the machine to keep trying until everyone answered. I never gave it a stopping point.” The wheel at H jams and residents begin manually sorting the mail. |
| 3 · The second mug | Iri asks why Sela keeps two mugs. “Teo sat here all night asking me to change the rule. I thought he’d come back tomorrow.” Tuck taps the mug twice. A quiet wedge becomes visible in the northern fog. |
| 4 · Return address | The four slips form a routing card. Name identifies the residents, Memory removes copies, Voice isolates the reply and Choice opens the sealed register. It lists 1,204 switches and 1,204 votes. The town chose to close its public address until someone repaired the system, and Teo filed the request. Tuck replays the unbroken recording. Unlock the northern channel and save Q40. |

> Iri — “I thought somebody had taken him.” / Una, by lamp-wire — “He asked us to leave you a door. Small enough to close from his side.”

> Teo — “Whatever you do, don’t put us back on the public chart. Come alone. We need the medicine boat. I need my sister.”

### Keep the twist until the fourth slip

The main surprise is that Bellwake chose to disappear. Islands open in any order, so no single island may reveal it. Tag every line, journal entry, sign and rumour that touches one of these facts. The validator in section 35 rejects a scene that can play too early.

| Fact ID | What the player learns | Earliest slip count |
| --- | --- | --- |
| F_TEO_OBJECTED | Teo protested against the single rescue address | 1 |
| F_CLOSED_BY_HAND | The shutters were closed from inside on one night | 1 |
| F_SWITCH_COUNT | There were exactly 1,204 switches | 4 |
| F_TOWN_VOTED | The whole town chose to leave the directory | 4 |
| F_TEO_FILED | Teo filed the request for them | 4 |

### Conditional lines

If D is known before the confession, Iri says “Somebody closed those shutters by hand.” Otherwise she says “What happens if somebody can’t answer?” If B is known, Sela adds “So you saw the copies.” If C is known, the harbour prepares crates during the next visit. Otherwise those crates arrive when C closes. Never show the contents of an unknown slip in an early scene.

### A route that cuts across the story

A player may beat MA, abandon A, finish GD, GB and GA, then return to C. The heron stays free. Rainroot’s orchard retains every matched basket. Only completed guardians advance the four radio scenes. When all four are done, the channel stays open even if the final quest is untracked. The player can still explore or finish side stories.

## 20 / Bellwake / The address behind the fog

### Q41 · One small boat

At either northern buoy, show a three-note whistle and the four stamped slips. Approach in the skiff and tap Reply. The second note lifts a curtain of fog. On the third, a silhouette resolves into hundreds of boats lashed together beneath a bell tower. Let the player steer straight into town. No combat or countdown.

A supply launch carrying medicine follows the new invitation. Find post E0. A nurse accepts the crates and hands Iri Teo’s broken oar. Walk the market past a wall of counterfeit parcels. The bakery sells bread by shouting from its roof. Children collect loose envelopes for paper lamps. A town can be alive without being listed.

### Q42 · The other end of the thread

Find Teo under the bell, using the other half of the oar to hold up a collapsed platform. Tap Brace to take the weight. Walk sideways together while he lashes the plank. The camera stays low enough to show both faces. Their first conversation happens while their hands are busy.

> Teo — “You’re late.” / Iri — “I came as fast as I could.” / Teo — “I meant the festival.” / Iri — “I know.”

Offer “I should have come home” or “I thought there’d be another boat.” Teo answers “I saved you a seat” or “There was. I watched every one.” Store the reply for the epilogue. Neither answer locks an ending.

Teo explains that the returned apology carried every outstanding receipt on its back. He used it because the return path belonged to Iri alone. Opening that path also woke the Registrar. Its sorting drum is about to tip years of outstanding copies into the harbour. The danger advances only when the player enters the hall.

### Q43 · Up to the sorting hall

Use Rootline to reach the bell cable. Heatstep from a striped vent, glide across the open bell with Sailskin and divert the searchlight with Shade. Place a safe ledge after every action. On two failed jumps, show a preview or offer a ladder. Pass E1 and lower the permanent lift to the market.

Tap Enter Hall to see “Start the final encounter? You can leave and return.” Save a checkpoint. A smiling face prints itself onto the inside of a porcelain mask. The music drops to the click of a sorting wheel.

## 21 / Final boss / The Registrar of Lost Things

A three-storey carousel rises from a dry sorting floor. Its arms are stamp presses. A porcelain face turns independently, smiling at each name it reads. Hundreds of folded boats orbit a small, familiar desk with two mugs. The arena is 32 m across with four letter-shaped piers. Keep Iri visible below the boss.

> Registrar — “I have stayed awake for 1,204 people. How many did you come for?” / Iri — “One.” / Registrar — “Then I am the kinder of us.”

### Phase 1 · Sort the names

Three trays carry fish, bowl and sail emblems. Stand by the tray matching the raised stamp, then dodge the 1.6 s impact. Connect its loose lead to the matching receiver and strike the exposed 60 HP hinge. Repeat for each tray. A wrong stamp pushes Iri back without undoing previous trays. Between stamps, jump a sorting wave or use its marked gap. The last hinge breaks the smiling mask.

### Phase 2 · Stop the copies

The face becomes a ring of three mirrors. A single reflection leaves footprints and moving flags. Cross to it with Rootline and use a striped vent to rise above a 2 s expanding paper wave. Glide onto the platform, thread its hot panel to the cooling wheel and strike the 90 HP copy drum. Two drums, one per cycle. Missing the glide lands on a spring net and resets the vent. Completed drums stay broken.

> Registrar — “The flood took everyone I could not find.” / Teo, by horn — “You found us. Can you hear us now?”

### Phase 3 · Wait for an answer

Use Shade to make a corridor through the slow scanner. Three neighbourhoods call in turn. For an open palm, connect its line to the harbour. For a barred shutter, tap the local Hold lever and leave the line alone. Sequence is open, barred, open. A premature connection releases one slow wave and repeats only that call. Time alone cannot fail the phase.

The final prompt reads Listen. Strike is disabled. Tap it. All sound stops for two seconds. A neighbour asks for lamp oil. The machine writes down one bottle. The tide drops. Save FINAL_CLEAR before the choice. Retry begins at the current phase with full supplies. Leaving the hall preserves completed phases.

## 22 / Resolution / Who gets to find a home?

### Q50 · A decision at the desk

The desk offers three ways to run the repaired network. Teo and the town council agree the old public listing must remain closed. The player is choosing who maintains deliveries. Show the exact consequence of each option, allow Back and require one explicit confirmation. Preserve an immutable pre-choice save. The corrected system always discards duplicates and honours a closed shutter.

### E-A · Keep a private ferry

Available after the final battle. Only residents can send invitations. Iri becomes the captain of a small delivery boat. New visitors need a resident’s reply before they can board. The town is quieter, and some non-urgent deliveries wait for the next crossing.

> Teo — “Do you know how to steer that thing?” / Iri — “No. Save me a seat.”

Play the last shot from the boat as the festival lamps drift past. Iri gives up her courier shifts and moves home. In free roam, Bellwake is visible to Iri through her invitation. A new scheduled ferry can be ridden from H or ignored in favour of her skiff.

### E-B · Open a staffed exchange

Available after the final battle. Sela resigns as sole postmaster and trains a rotating crew. The public chart lists a floating exchange outside the fog. People request a visit there. Each household answers separately. This restores trade but keeps the crew working in shifts.

> Sela — “Where do I sign?” / Iri — “At the back of the queue, with the rest of us.”

The camera follows a single parcel from hand to hand. Iri stays at the Quay to train the crew and visits Bellwake on festival days. In free roam, a new exchange barge beside the northern buoy displays letters from people Iri helped.

### E-C · Share the work

Requires S-A1, S-B1, S-C1 and S-D1. Their volunteers offer four independent routes. A resident chooses their carrier and can pause deliveries locally. The volunteers must keep meeting to settle disagreements. Show missing names and offer Return to World before deciding.

> Registrar — “What will I do?” / Teo — “You can take Tuesdays.”

Four small boats light the harbour in sequence. The sorting face becomes a clock. The volunteers appear at their posts. Iri takes one route a week and spends the rest of her time building boats with Teo. All endings return to the repaired dock. If Iri apologised, Teo slides her a festival ticket. Otherwise she gets there early and saves him a seat. Credits begin on their shared whistle.

## 23 / Side stories / Four people who can carry the mail

Each of these letters is available at the outer dock from first arrival, independent of the local boss. The journal marks them with a small boat and the explanation “Recruits a carrier for the council.” They remain open after the credits. Each awards one seal, a souvenir and a named volunteer. Never require one to unlock a mandatory route.

### S-A1 · A boat with two names

Lio’s apprentice Jaya receives two ferry boards with the same name. Walk the two banks and compare the carved hull numbers. The low bank board is a memorial to a boat that sank. Its replacement uses the original name. Give both boards to Jaya, then choose a painted stripe or a carved flower for the new boat.

> Jaya — “I wanted to keep the name. I didn’t know I was allowed to keep the story too.”

Both boats appear on the village mural. Jaya volunteers her skiff. The chosen stripe or flower becomes a hull decal.

### S-B1 · Fragile, this way up

At the kiln dock, porter Dev needs to carry a cracked medicine case across the flats. Link two shades along the short path or open the long cart tunnel by pulling its lever. Walk with the porter. If the case heats up, he rests under the last shelter. No escort death or restart. At the forge he lines the case with cooled glass. “This one can go by sea.” Earn Dev and a blue glass flask skin.

### S-C1 · A quiet signal

Kite pilot Nim cannot hear the warning bell over the wind. Raise her square flag at the training mast. Walk to two more masts and point them toward the striped safe lane using the visible windsocks. A boat follows the signals home. Nim asks to keep the system even when the choir stops. “It works with the wind against me.” Earn Nim and a square sail pattern. Keep all accessibility cues available from first launch.

### S-D1 · A window with curtains

A lamplighter named Omi needs a way to call for help without lighting her entire room. Bring a discarded shutter from the dock ladder. Place a narrow aperture facing the keeper’s booth and test both the open and closed states. “Now I can call Una without telling the whole reef I’m awake.” Earn Omi and a crescent lantern. If the Registrar has fallen, show the new council option immediately.

## 24 / Free roam / Stories off the main road

### S-A2 · The impatient garden

At the lower bank, a gardener asks why her plants bloom only on ferry days. Follow a trail of drifting pollen to a mooring rope. Thread the rope across two planters so the wind shakes the flowers even between crossings. The gardener laughs at the ingenuity of bees that commute. Receive one seal and a yellow cape lining. Wildflowers spread along the permanent shortcut after it opens.

### S-B2 · A useful mistake

A potter leaves a tray of warped glass lenses by the original bowl room. Look through three lenses at the sun and pick the one casting a fish-shaped shadow. Fit it above the nursery door. It projects moving shoals across the ceiling. The potter decides to sell the rejected pieces as toys. Receive one seal and a fish-shaped camera frame for the in-game photo view.

### S-C2 · The wind owes me a hat

After the bandstand opens, spot a hat caught on a weather kite. Choose the cliff route to pull the kite in or glide out from the balcony after GC. The owner recognises her grandfather’s initials inside and insists Iri wear it for a photograph. “He’d have wanted it to see more than one hill.” Receive one seal and a straw hat toggle.

### S-D2 · The keeper’s night off

After the glass lift opens, volunteer for a watch. Guide three model boats through the reef by operating left, centre and right lamps in the order printed on their flags. A mistake loops that boat safely. Una returns with hot tea and sand on her shoes. “I’d forgotten how close the beach was.” Receive one seal and a warm light for the skiff.

### Twelve optional discoveries

At each island, inspect one lookout, one lost object and one hidden sound. A has a crown nest, a ferry punch and rain inside a gourd. B has the kiln rim, a cracked lens and singing sand. C has a cliff arch, a knotted baton and a whistling spar. D has a reef shelf, a brass eyelid and a breathing cave. Gate one per island with its own traversal reward, in order the crown nest, kiln rim, cliff arch and breathing cave.

Each trio adds an illustrated journal spread and a layered sound at H. All twelve unlock Tuck’s handwritten route from Bellwake to the original envelope. After credits, allow boss practice at the Quay wheel with no repeat rewards. Photo mode freezes the scene, hides the HUD and uses a bounded orbit. A photo quest needs only an in-game pose, with no device permission.

## 25 / Art direction / A world you can read at speed

### Materials and silhouette

Start with salt-stained wood, folded paper, wet basalt, ceramic glaze and brushed brass. Build cables as thick readable curves, with occasional lights travelling in the direction of flow. Landmarks rise above noisy foreground detail. Distance haze separates islands. Vermilion belongs to Iri, signal yellow to active links, chalk stripes to damage, open palms to consent and crossbars to refusal.

**Reserved colours.** Vermilion #E23B24 appears only on Iri’s cape and the RETURNED stamp on her letter. Signal yellow #FFD400 appears only on links, rings and the pulses that travel along them. Give every active link a white core and a moving dash, so colour is never the only cue. No scenery, enemy, sign or menu decoration may use either colour. The palette below keeps both at least 20 units (CIEDE2000) from every scenery colour in normal, red-weak and green-weak vision.

| Location | Palette | Motion and sound |
| --- | --- | --- |
| Quay | Teal #11676C, sandstone #C9BFA8 | Sorting wheels, bicycle bells, cutlery and a plucked three-note theme. |
| Rainroot | Leaf #3F9B80, mist #BDDCCE | Droplets rise before GA and fall afterwards. Hollow bamboo and wet wood. |
| Kiln Sound | Ash #4A4646, cobalt #315A91 | Slow heat shimmer outside safe lanes. Glass taps and a single bowed note. |
| The Fold | Sky #7ABBD4, plum #7C5A8C | Gusts bend banners before acting. Drums fall away when a reply arrives. |
| Lantern Deep | Indigo #253960, pearl #D5DCDD | Moving shutters and reflected slivers. Low reeds and an audible knock. |
| Bellwake | Night #152F42, lilac lantern #D9C8EE | Boats bob out of phase. Community voices replace the sorting rhythm. |

### The three-note theme

The ferry whistle is the heart of the soundtrack. It is D5, A4, E5, with two short notes and one long one. The player hears two notes in Q00, earns the third from the bell, meets the pattern again in the Fold’s wind organs and finally hears the whole whistle at Bellwake.

| Note | Frequency | Length | First heard |
| --- | --- | --- | --- |
| D5 | 587.33 Hz | 0.35 s | Tuck falls out of the envelope |
| A4 | 440.00 Hz | 0.35 s | Straight after the first |
| E5 | 659.25 Hz | 0.90 s | The bell in the pulse lesson |

Each island plays the theme on its own material. Quay plucks it, Rainroot blows it through bamboo, Kiln Sound taps it on glass, the Fold leaves the third note silent, Lantern Deep knocks it and Bellwake sings it. Build music from short loops in layers: a calm bed, a travel pulse and a danger layer that fades in over 0.5 s. Section 33 lists every sound that Release 1 needs.

### Minimum asset list for the full build

One rigged Iri with locomotion, jump, mantle, swim, glide, skiff poses, casts, three strikes, dodge, hurt, release and dialogue gestures. Tuck needs flight, point, fold, replay and stamp. Build a shared human rig with distinct clothing, shape, gait and faces for the speaking cast. Model the six creatures and nine boss encounters with visibly functional hinges and attack poses. Release 1 needs far less. Its exact list and budgets are in section 31.

Create modular harbour, tree, glass, kite, reef and sorting hall sets. Include damaged and repaired variants, interior collision, large landmark silhouettes, one skiff rig, ferry, posts, two ring types for distance, combat sockets and weather cues. Keep two visual reads for every threat, such as raised limb plus floor shape. Pair important sounds with captions and visible pulses. Add independent music, speech and effects levels. Ship text and expressive vocal sounds first. Full voice acting is optional.

## 26 / Implementation / Systems and persistent state

### Suggested Godot project boundaries

| Owner | Responsibility |
| --- | --- |
| App and InputRouter | Boot, settings, focus, input action map and screen stack. Keyboard and controller bindings map to the same actions as touch. |
| Player and ThreadTool | CharacterBody3D, movement states, camera arm, target scoring, bridge occupancy and signal links. |
| WorldStream and Travel | Terrain cells, collision readiness, distant landmarks, skiff recall, posts, validated spawn pads and travel recovery. |
| QuestBook and Dialogue | Stable IDs, prerequisites, event queue, conditional text, scene replay and independent objective tracking. |
| Encounter and Actor | State transitions for approach, tell, action, recovery, exposed and resolved. Reusable pattern data, local boss logic and checkpoint resets. |
| SaveStore | Versioned local snapshots, backup rotation, migrations, unique grants and branch selection. UI reads committed state. |

Section 31 turns these boundaries into folders, autoloads and signals. Section 33 supplies the data files.

### IDs and rules the agent must implement

Use A, B, C, D for outer regions. Prefix post IDs with POST_ and quest IDs with Q_ internally. A1 in the story means Q_A1. A1 as a post means POST_A1. Save stable IDs for discovered places, stamped posts, completed tasks, individual puzzle pieces, permanent bridges, boss ranks, resolved bosses, claimed rewards, choices, playtime, settings and a safe transform. Rebuild temporary props from these records.

Each domain follows Q00 → arrival → local first task → mid-boss → second task → guardian → closing scene. Start side letters by their stated physical access. Award a guardian slip, health, world change, movement technique and completion in one transaction. Compute max HP as 100 + 10 × distinct guardian clears. Derive channel access from exactly four distinct slips. Store heard scenes separately from earned slips.

**When rewards are granted.** The guardian’s resolution grants the slip, health, technique and world change. The closing scene that follows only tells the story. If the app dies between the two, the reward stays and the scene is queued.

**Completion predicates.** Q40 plus the northern reply admits E. Q42 plus reaching the lift opens Q43. Final phase three sets FINAL_CLEAR. Offer E-C only when all four carrier tasks are complete. Carry all earned flags into a replay of the decision while saving each previously chosen outcome separately. No replay grants duplicate seals.

**Interruption.** Save on every permanent event, encounter boundary, safe pause and every 30 s on safe terrain. Write and validate a new snapshot before replacing the previous valid one. Preserve a backup and schema version. On recovery, clear transient links, rehome stranded actors and use the last safe bank or phase entry. Show recovery status.

## 27 / Production / Build the risky parts first

Each milestone ends in a playable build. The exact tasks for M0 to M2 are in section 34.

### M0 · Foundation

Create a reproducible Android build, landscape shell, input actions, data loading, validator, test runner and save system. Log the engine, export templates, Android toolchain and target phones. Test a fresh install, save, relaunch and update. If no phone is available, record the gap and continue with desktop and emulator checks.

### M1 · First playable route

Build the post office, working scale, fish seller, skiff, a real stretch of sea, Rainroot dock and Hem in grey boxes. Include one shortcut, a Nipper, both Thread uses, post travel back to H, defeat and retry, and persistent changes.

**Exit test.** From a clean slot, walk, look, cross, fight, sail, pin the heron, free it, stamp the route, return home and relaunch without debug commands. Capture an uninterrupted landscape recording.

**Owner check 1.** The owner plays the grey-box build and answers one question. Is crossing, sailing and fighting already enjoyable without art? Continue with M2 tasks that do not depend on the answer. If the answer is no, fix movement and combat before adding any art.

### M2 · Release 1, the Rainroot voyage

Finish the orchard, Root Clerk, A3, both Rainroot stories, the three discoveries and the first radio scene. Replace grey boxes on this route with first-pass art and sound. End on the radio scene, with three unexplored landmarks visible across the water. Then let the player keep roaming.

**Owner check 2. Stop here.** At least five people who have never seen the game should play it on real phones. Record where they get lost, how long they take, how often they lose each fight and whether they want to sail on. Do not start M3 until the owner says so in conversation. A note in a file is not approval.

### M3 · The open sea, one island at a time

Build Kiln Sound, then The Fold, then Lantern Deep. Finish, test and release each before starting the next. Add the ring routes, remaining enemies, order-dependent dialogue and optional content as each island arrives. When the third is finished, open all four from the end of Q00 and validate every order. Existing saves must keep working.

### M4 · Homecoming

Build Bellwake, the cooperative repair, final climb, three-phase Registrar, council choices, credits, separate replay branches and changed free roam. Test endings first with zero volunteers and then four. Test leaving at the decision to recruit the fourth.

### M5 · Release candidate

Finish art, animation, audio, localisation-ready UI, accessibility, profiling, recovery, device checks and credits. Remove debug shortcuts from release builds. Package source, test APK, checksums, controls, asset licences, known issues and build instructions. Distinguish a debug installation from a store release. Treat iOS as a separate export and device validation pass.

### If time or budget runs short

Cut in this order and record each cut. Remove the third discovery on an island, then the second walking route, then the second side story, then the field creature unique to that island. Never cut accessibility, save safety, the fish seller crossing the bridge or the closing scenes.

## 28 / Verification / Prove a player can finish

Run the checks that apply to the current milestone. Section 35 gives the commands and lists which checks belong to Release 1.

### Regression suite

| Test | Expected result |
| --- | --- |
| All 24 outer orders | After each guardian, exactly one new slip, 10 HP and one new scene. Fourth reveals E. Repeating a result cannot increase health above 140. |
| Interrupted routes | Clear all four mid-bosses first, mix unfinished puzzles and change the tracked letter. No reset, locked gate or early channel. |
| Boundary abuse | Reach fog before Q40, glide over sanctuary walls, try a locked post and summon the skiff inside a cave. Redirect safely with a visible cause. |
| Recovery | Kill the app during a warp, a grant, a boss transition and credits. Recover a valid origin, committed reward or last phase. Corrupt the newest test snapshot and restore backup. |
| Two-thumb play | Move while attacking, change fingers, drag through buttons, mirror controls, pause while holding, resume, and rotate landscape. No stuck input or unintended press. |
| Boss readability | Finish with sound muted and then with reduced effects. All cues remain visible. Lose on purpose three times. Check assists and arena exit. |
| End states | Test every subset of four volunteers. Only the complete set enables E-C. Replay all endings. Confirm old branches, supplies and world variants persist. |
| Mystery order | In all 24 island orders, no scene, sign, rumour or journal page reveals a protected fact before its slip count. |
| Skilled boss clear | Play each boss with perfect hits. No mid-boss ends in under 60 seconds and no guardian in under 2 minutes. |
| Offline boot | Use airplane mode from first launch to credits. No accounts, permission prompts for photo mode or unreachable remote assets. |

### Performance targets to validate on real phones

Aim for 30 fps sustained on the declared baseline Android device and optional 60 fps on faster hardware. Start with 128 m terrain cells, preload adjacent cells in the travel direction and show distant islands as simplified meshes. Stage scene attachment on the main thread. Keep old collision active until the new bank is safe. Profile before expanding streaming distance.

Test 16:9 and 20:9 phones with system insets, plus a 4:3 tablet. Run a 30-minute loop across sea, town, foliage and the final fight. Log actual model, OS, renderer, frame-time percentiles, memory growth, heat and battery change. Target a 95th percentile under 40 ms at the 30 fps setting after warmup. Reduce shadows, particles and reflections before touching gameplay cues.

A build is complete only with evidence against the applicable tests. Label unavailable devices, unmeasured targets and incomplete assets honestly. Keep the last working build and its exact reproduction command.

## 29 / Design notes / Research and assumptions

This is an original game proposal. The narrative, art direction, measurements, balance values and time estimates are design choices for prototyping. The references below informed the approach. They do not establish that the game runs, that the pacing works or that a particular phone meets the targets.

### Exploration, narrative and combat

[Sparking Curiosity-Driven Exploration Through Narrative · GDC](https://gdcvault.com/play/1027008/Independent-Games-Summit-Sparking-Curiosity) — Place an unexplained sight in view before asking the player to choose a destination. Here, rain rising into the sky is the first invitation.

[Narrative Sorcery · GDC](https://gdcvault.com/play/1023989/Narrative-Sorcery-Coherent-Storytelling-in) — Separate what the player knows from the order in which places are visited. Saltwire uses independent local evidence and four count-based scenes.

[Boss Up · Itay Keren, GDC](https://media.gdcvault.com/gdc2018/presentations/Keren_Itay_BossUp.pdf) — Each phase changes a task the player has rehearsed. The final phase lets the player win by responding appropriately.

[Fast Travel Sucks · Game Developer](https://www.gamedeveloper.com/design/fast-travel-sucks) — A critical perspective on the cost of skipping journeys. Here, walking discovers a route and teleportation makes repeat journeys optional.

### Findings checked in December 2026

**Name.** Another project, *Saltwire: A Castaway Robot Survival*, was already online, and SaltWire was a Canadian news brand. Treat Saltwire as a working title. *A Short Sail*, a cozy sailing and mail delivery game planned for early 2027, has a pelican called Postman Pip, so this version renames the bird Tuck.

**AI-built games.** In the SWE-Game benchmark, the best agent scored about 50 out of 100 when building a Godot game from a short brief. Missing requirements and faulty game logic were the most common failures. Sections 30, 34 and 35 exist to counter those two problems.

**Market.** Paid mobile games are a small segment, and an AppMagic executive has said successful paid indie games tend to sell for 5–10 US dollars. Price remains an owner decision.

[SWE-Game summary · AI Weekly](https://aiweekly.co/alerts/swe-game-opus5-leads-247-godot-agent-tasks-still-below-60), [A Short Sail · Steam](https://store.steampowered.com/app/5728900), [Premium games on phones · Recognizing Patterns](https://recognizingpatterns.substack.com/p/premium-games-are-coming-to-your), [Godot 4.8 · official archive](https://godotengine.org/download/archive/4.8-stable/), [Godot command line](https://docs.godotengine.org/en/4.8/tutorials/editor/command_line_tutorial.html), [Android 16 behaviour changes](https://developer.android.com/about/versions/16/behavior-changes-16) and [Google Play target API levels · Median](https://median.co/blog/google-plays-target-api-level-requirement-for-android-apps).

### Mobile interaction and engineering

[Game controls · Apple](https://developer.apple.com/design/human-interface-guidelines/game-controls) and [Designing for games · Apple](https://developer.apple.com/design/human-interface-guidelines/designing-for-games) — Thumb reach, visible press states, safe areas, legible cues and alternate inputs.

[Accessible touch targets · Android](https://developer.android.com/guide/topics/ui/accessibility/apps) and [Technical quality · Android](https://developer.android.com/quality/technical) — Touch areas and sustained performance inform the layout and device checks.

[Renderer overview · Godot](https://docs.godotengine.org/en/stable/tutorials/rendering/renderers.html), [background loading](https://docs.godotengine.org/en/stable/tutorials/io/background_loading.html) and [Android export](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html) — Verify renderer support and the actual export pipeline against the pinned engine. Evaluate Compatibility separately if older phones are required.

**First question for playtesting.** When the first customer follows Iri across her bridge, does the player turn around to watch? If they miss it, change the timing and camera before adding more tutorial text.

# Part two / The build contract

## 30 / Agent rules / How to work without losing the thread

An agent that builds a large game from prose tends to skip requirements and mark work finished too early. These rules make both visible.

### Set up the project memory

Create these files during T-001 and keep them current. They let a new session continue without rereading everything.

| File | Contents |
| --- | --- |
| `docs/BRIEF.md` | An unchanged copy of this brief |
| `AGENTS.md` | The working rules below in short form, the exact commands and the pinned versions. If your tool reads another file name, such as `CLAUDE.md`, point that file here. |
| `docs/LEDGER.md` | One row per task with status, proof, commit and remaining problem |
| `docs/DECISIONS.md` | Date, question, choice, reason and how to undo it |
| `docs/ASSETS.md` | Every asset with its stage, source, licence, triangles and texture size |
| `docs/PLAYTESTS.md` | Who played, on what device, what they did and what confused them |

### Follow this loop for every task

1. Read `AGENTS.md`, the last five ledger rows and the task’s listed sections.
2. Write the task’s acceptance points into the ledger as a checklist before changing code.
3. Write or update the automated test first when the task has one.
4. Build the smallest version that passes.
5. Run the full check command from section 35, not only the new test.
6. Play the changed part through its real input path. Use the input actions, never a direct call to the function being tested.
7. Save the proof, update the ledger and commit with the task ID in the message.

### What counts as proof

| Claim | Accepted proof |
| --- | --- |
| Logic works | Test name and its passing output |
| A route can be completed | An automated input playthrough, plus a recording when a display is available |
| Something looks right | A screenshot that the agent has opened and described |
| It runs on Android | Install log, device model and Android version |
| It performs well | Frame-time figures from a named device |
| It is fun, clear or well paced | Notes from people who played it. The agent cannot supply this proof. |

Use only four status words. **Todo**, **Doing**, **Done** with proof, or **Blocked** with the reason. If a check could not run, write “not run” and why.

### Rules that prevent common failures

- Work on one task at a time. Do not start the next until the current one is Done or Blocked.
- After three failed attempts at the same problem, stop repeating. Record what was tried, make the simplest safe fallback and move on if later tasks allow it.
- Never weaken, skip or delete a test to make it pass. If a test is wrong, explain why in the decision log before changing it.
- Look up engine functions in the documentation for the pinned version. Older tutorials often describe a different API.
- Do not add plugins, paid assets, network access, analytics or advertising code.
- Do not add features that no section asks for. Put ideas in the decision log.
- Keep each script under about 400 lines and give it one job.
- Keep the last working build. A broken main branch blocks all other work.

### Stop and ask the owner

Stop after T-034. Also stop before anything that spends money, publishes, contacts people, deletes existing work, changes the story’s ending or removes a protected item listed in section 27. For smaller questions, use the default in section 36, record it and continue.

## 31 / Project structure / Folders, systems and names

### Folder layout

```text
project.godot      export_presets.cfg      AGENTS.md
data/              the JSON files from section 33
docs/              brief, ledger, decisions, assets, playtests
tools/             extract_data.py, validate_data.py
tests/             run_all.gd and test_*.gd
scripts/core/      autoloads and helpers
scripts/player/    movement, camera, combat, thread tool
scripts/actors/    enemies, bosses, people, Tuck
scripts/world/     posts, skiff, streaming, triggers
scripts/ui/        touch controls, map, dialogue, menus
scenes/            app, player, actors, regions/quay, regions/rainroot, ui
assets/            models, textures, audio, fonts
build/             ignored by source control
```

### Autoloads

Create them in this order. A system may use the ones above it and must not reach into the ones below.

| Autoload | Owns | Main calls |
| --- | --- | --- |
| `Data` | Read-only access to every JSON file | `Data.tuning`, `Data.boss(id)` |
| `Events` | Signals shared between systems. Holds no state. | See the next table |
| `Settings` | Preferences, saved apart from the game slots | `Settings.get_value(key)` |
| `SaveStore` | Slots, snapshots, backups, migration | `commit(reason)`, `load_slot(n)` |
| `QuestBook` | Quest state, rewards, facts | `complete(id)`, `is_open(id)`, `slip_count()` |
| `Dialogue` | Scene queue and playback | `request(scene_id)` |
| `Audio` | Buses, music layers, captions | `play(cue_id, at)` |
| `Travel` | Regions, posts, skiff recall, safe pads | `go_to_post(id)` |
| `App` | Boot, screens, pause, focus loss | `push_screen(name)`, `pop_screen()` |

`QuestBook.complete()` is the only function that grants anything. It checks the claimed list, applies every reward at once, asks `SaveStore` to commit and then emits its signal. Calling it twice must change nothing.

### Shared signals

| Signal | Sent when |
| --- | --- |
| `quest_completed(id)` | A quest and its rewards are saved |
| `scene_finished(id)` | Dialogue ends or is skipped |
| `thread_linked(origin, target, kind)` | A bridge or signal link forms |
| `opening_started(boss_id, seconds)` | A clasp opens |
| `opening_capped(boss_id)` | An opening reaches its damage limit |
| `encounter_ended(id, result)` | Won, lost or left |
| `region_ready(id)` | Collision and safe pad are loaded |
| `input_mode_changed(mode)` | Touch, gamepad or keyboard is active |

### State machines

| Thing | States |
| --- | --- |
| Iri | Ground, Air, Mantle, Swim, Climb, Dodge, Strike, Hurt, Drink, Thread, Skiff, Talk, Down |
| Field creature | Idle, Notice, Approach, Tell, Act, Recover, Exposed, Return, Released |
| Boss | Intro, Pattern, Tell, Act, Exposed, Capped, HalfBreak, Released |
| Encounter | Waiting, Active, Lost, Left, Won |
| Thread | Empty, Highlight, Preview, Forming, Linked, Retracting |

Only the Exposed state accepts damage. Capped ignores all damage, including hits already in progress.

### Input actions and collision layers

| Action | Touch | Gamepad | Keyboard |
| --- | --- | --- | --- |
| `move` | Left stick | Left stick | W A S D |
| `look` | Drag right side | Right stick | Mouse |
| `strike` | Strike | X or Square | Left mouse |
| `dodge` | Dodge | B or Circle | Shift |
| `thread` | Thread | Y or Triangle | E |
| `step` | Step | A or Cross | Space |
| `heal` | Heal | D-pad up | Q |
| `lock` | Tap enemy | Right stick press | Tab |
| `chart` | Map | View or Share | M |
| `pause` | Pause | Menu or Options | Escape |

`move` and `look` are each four actions in the input map. Number the collision layers 1 World, 2 Player, 3 People, 4 Enemy body, 5 Enemy attack, 6 Player attack, 7 Clasp, 8 Thread ring, 9 Trigger, 10 Water and 11 Temporary bridge.

### Names

Use `snake_case` for files and functions, `PascalCase` for classes and the exact IDs in the data files. Put all player-facing text in the data files or one translation table. Read the game’s title from `Data.tuning.project.working_title`, so that a rename changes one line.

### How to make art without an artist

Move each asset through three stages and record the stage in `docs/ASSETS.md`.

| Stage | Meaning | How |
| --- | --- | --- |
| 0 · Grey box | Correct size, collision and pivot | Godot primitive shapes |
| 1 · First pass | Correct silhouette, palette and motion | Low-poly meshes built by script, in Blender if available or with Godot mesh tools. Flat colours or vertex colours. |
| 2 · Finished | Release quality | An artist, or first-pass work the owner accepts |

The agent delivers Release 1 at stage 1. The cover painting shows the mood, not the polygon budget. Build animation from simple keyed poses. Get the wind-up, hit and settle poses right before adding frames between them. Make sound by script from the cues in section 33, and save it as WAV or OGG.

### Release 1 asset budget

These are starting limits to test on the baseline phone, not measured facts.

| Asset | Count | Triangles each |
| --- | --- | --- |
| Iri, with the 14 clips below | 1 | 8,000 |
| Tuck, with fly, point, fold, replay and stamp | 1 | 1,200 |
| Speaking people on one shared rig | 6 | 4,000 |
| Crossing customers and villagers | 4 variants | 1,500 |
| Hem and the Root Clerk | 2 | 12,000 |
| Nipper and Knot | 2 | 2,000 |
| Skiff and Lio’s ferry | 2 | 3,000 |
| Quay building kit | 14 pieces | 800 |
| Rainroot kit | 18 pieces | 1,000 |
| Landmark silhouettes for A, B, C and D | 4 | 1,500 |

Iri’s clips are idle, walk, run, sprint, jump, land, mantle, swim, dodge, three-part strike, hurt, drink, thread cast and skiff steer. Keep a typical view under 150 draw calls and 150,000 triangles. Use one shadow-casting light, no more than 60 live particles per effect and textures no larger than 1024 pixels. Draw repeated plants and props with MultiMesh.

## 32 / Release 1 layout / The Quay and Rainroot in metres

The table gives the order, the job and the time target. The exact points are in `data/layout_r1.json` as east, north, up. Place grey boxes at those points first, then adjust by playing. If a point moves, update the data file and rerun the validator.

### Beat by beat

| Beat | Where | What the player does | Minutes |
| --- | --- | --- | --- |
| 1 | SPAWN to POST_H0 | Weigh the letter, walk, look, refit the wheel | 2 |
| 2 | CANAL_RING_E to CANAL_RING_W, 12 m | Thread the first bridge, get the flask, watch people follow | 2 |
| 3 | NIPPER_1, then BUOY_RING to BELL_RING, 10 m | Learn to sidestep, strike and return a pulse | 2 |
| 4 | POST_H0 and DOCK | Stamp the post, get the skiff, see four landmarks | 2 |
| 5 | Open sea, 463 m dock to dock | Sail. The ferry circling its pier is visible halfway across. | 1 |
| 6 | DOCK to SLUICE_RING | Meet Lio, match the tile, choose the mud trail or the ropes, open the drum gate | 6 |
| 7 | MA_ARENA | Free Hem | 3–5 |
| 8 | SHORTCUT_RING_TOP to ORCHARD | Open the permanent shortcut, solve the baskets, ride the rain lift | 8 |
| 9 | GA_ARENA | Free the Root Clerk | 4–6 |
| 10 | SCALE_TRAY | Read the order, hear the first radio scene, see the ending card | 3 |
| Optional | JAYA, GARDENER, three DISC points | Two side stories and three discoveries | 16 |

The main route takes about 33–37 minutes without mistakes. Optional content and retries should bring a first play to 45–75 minutes.

### Rules for this space

- The walk from Rainroot’s dock to the guardian is about 340 m, or just over a minute at a run. Place one thing to notice every 40–60 m.
- Keep each combat space at least 14 m across, or 24 m for bosses, with no camera obstruction above 2 m near the rim.
- The mud trail and the canopy ropes start at FISH_ROOT and CANOPY_ROPE. They rejoin at SLUICE_RING.
- CROWN_RING_1 to CROWN_RING_2 is about 33 m. It cannot be crossed until the Root Clerk grants Rootline.
- Both rings of a pair must be visible from the origin. Add a landing at least 3 m deep behind each.
- Put safe pads at POST_H0, DOCK, POST_A0, MA_PAD, POST_A1 and GA_PAD.

### The edge of Release 1

Kiln Sound, The Fold and Lantern Deep stand on the horizon as silhouettes with a light in each. Sail towards one and the fog turns the skiff around gently. Tuck folds flat and the compass reads “This route opens in a later voyage.” The chart shows them as outlines with a rumour each. Never show a locked button, a price or a countdown.

## 33 / Data files / The numbers and words the game reads

Run the extractor once during T-002. After that, the files in `data/` are the source of truth, and the brief’s tables explain them. If a table in part one and a data file differ, use the data file and record the difference.

```python
# FILE: tools/extract_data.py
"""Usage: python3 tools/extract_data.py docs/BRIEF.md
Writes every fenced block that starts with a 'FILE: path' line."""
import pathlib, re, sys
text = pathlib.Path(sys.argv[1]).read_text(encoding="utf-8")
root = pathlib.Path.cwd().resolve()
found = re.findall(r"^```\w+\n(?:#|//) FILE: (\S+)\n(.*?)^```$", text, re.M | re.S)
for name, body in found:
    path = (root / name).resolve()
    if root not in path.parents:
        sys.exit(f"Refusing to write outside the project: {name}")
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(body, encoding="utf-8")
    print("wrote", name)
print(len(found), "files")
```

To run it for the first time, copy the script above into `tools/extract_data.py` by hand. Then use the command in section 35.

### Schema notes

| File | Notes |
| --- | --- |
| `tuning.json` | Seconds end in `_s` and metres in `_m`. Strike times count from the start of the chain. |
| `quests.json` | `requires` lists quests that must be complete. `requires_slips` counts slips. `release` is 1 for Rainroot, 2 for Kiln Sound, 3 for The Fold, 4 for Lantern Deep and 5 for Homecoming. Hide anything above `max_release`. |
| `bosses.json` | Health covers both halves. Divide each half by the openings per half in `tuning.json` to get the damage limit for one opening. |
| `dialogue.json` | `needs` lists completed quests. `min_slips` is the smallest slip count. `facts` marks protected story facts. Every line in Release 1 is included. |
| `layout_r1.json` | Points are east, north, up. Convert them with the axis rule in section 02. |
| `save_example.json` | A complete save partway through Rainroot. `safe_transform` uses Godot axes. |

### Starting data

```json
// FILE: data/tuning.json
{
  "project": {"working_title": "Saltwire", "subtitle": "The Unlisted Sea", "max_release": 1, "data_version": 2},
  "move": {"walk": 2.2, "run": 5.5, "sprint": 7.2, "jump_apex": 1.2, "coyote_s": 0.12, "jump_buffer_s": 0.15, "mantle_max": 1.6, "max_slope_deg": 42, "swim": 3.0},
  "camera": {"back": 4.8, "up": 2.3, "fov_deg": 60, "recentre_s": 1.5, "auto_frame_on_lock": true},
  "skiff": {"push": 9.0, "sail": 16.0, "dock_align_m": 5.0, "collision_damage": 0},
  "thread": {"origin_m": 4.0, "range_m": 22.0, "range_rootline_m": 35.0, "hold_preview_s": 0.25, "form_s": 0.4, "width_m": 1.6, "max_temporary": 1},
  "player": {"health": 100, "health_per_guardian": 10, "flask_charges": 3, "flask_heal": 35, "drink_s": 0.65, "hit_protection_s": 0.65},
  "strike": {"reach_m": 2.4, "damage": [10, 12, 18], "hit_at_s": [0.45, 0.9, 1.35], "chain_reset_s": 0.8},
  "dodge": {"distance_m": 3.5, "time_s": 0.38, "safe_from_s": 0.06, "safe_to_s": 0.3, "charges": 2, "recharge_s": 1.6},
  "lock": {"cone_deg": 55, "range_m": 14.0, "break_behind_cover_s": 1.0},
  "threat": {"light": 8, "heavy": 18, "field_per_s": 5, "signal_min_lead_s": 1.5, "director_gap_s": 1.2, "max_attackers": 2, "max_in_camp": 4, "leash_m": 35, "spawn_clear_of_post_m": 12},
  "post": {"stamp_m": 3.0, "safe_after_combat_s": 5.0, "arrival_protection_s": 3.0, "cable_s": 1.2},
  "difficulty": {"story": {"damage_in": 0.6, "signal_bonus_s": 0.75, "auto_pair": true}, "voyage": {"damage_in": 1.0, "signal_bonus_s": 0.0, "auto_pair": false}, "storm": {"damage_in": 1.2, "signal_bonus_s": 0.0, "auto_pair": false}},
  "boss": {"rank_health": [1.0, 1.05, 1.1, 1.15], "mid_openings_per_half": 2, "guardian_openings_per_half": 3, "stagger_after_cap_s": 1.0},
  "save": {"slots": 3, "autosave_s": 30, "backups": 2, "schema": 1}
}
```

```json
// FILE: data/quests.json
{
  "Q_00": {"title": "The last shift", "release": 1, "requires": [], "next_step": "Put the wheel back, then follow the bird to the pier.", "grants": ["skiff", "tuck", "spool", "flask", "POST_H0"]},
  "Q_A1": {"title": "A boat for Nobody", "release": 1, "requires": ["Q_00"], "next_step": "Help Lio find where Nobody lives.", "grants": []},
  "B_MA": {"title": "Mid-boss MA", "release": 1, "requires": ["Q_A1"], "next_step": "Free the heron.", "grants": [], "boss": "MA"},
  "Q_A2": {"title": "The orchard overhead", "release": 1, "requires": ["B_MA"], "next_step": "Match her three clues in the hanging orchard.", "grants": []},
  "B_GA": {"title": "Guardian GA", "release": 1, "requires": ["Q_A2"], "next_step": "Follow the names to the Root Clerk.", "grants": ["slip_name", "tech_rootline", "max_health_10", "world_A_restored"], "boss": "GA"},
  "Q_A3": {"title": "A name is a person", "release": 1, "requires": ["B_GA"], "next_step": "Hear what the Clerk was holding.", "grants": []},
  "Q_B1": {"title": "Six minutes of breakfast", "release": 2, "requires": ["Q_00"], "next_step": "Read what Rumi’s mother wrote.", "grants": []},
  "B_MB": {"title": "Mid-boss MB", "release": 2, "requires": ["Q_B1"], "next_step": "Calm the two hares.", "grants": [], "boss": "MB"},
  "Q_B2": {"title": "A room full of yesterday", "release": 2, "requires": ["B_MB"], "next_step": "Find the real bowl.", "grants": []},
  "B_GB": {"title": "Guardian GB", "release": 2, "requires": ["Q_B2"], "next_step": "Reach the annealing chamber.", "grants": ["slip_memory", "tech_heatstep", "max_health_10", "world_B_restored"], "boss": "GB"},
  "Q_B3": {"title": "Keep the crack", "release": 2, "requires": ["B_GB"], "next_step": "Let the recording finish.", "grants": []},
  "Q_C1": {"title": "The space between calls", "release": 3, "requires": ["Q_00"], "next_step": "Find out who took the silence.", "grants": []},
  "B_MC": {"title": "Mid-boss MC", "release": 3, "requires": ["Q_C1"], "next_step": "Free the Bellram.", "grants": [], "boss": "MC"},
  "Q_C2": {"title": "A song with a hole in it", "release": 3, "requires": ["B_MC"], "next_step": "Play the pattern on Venn’s scarf.", "grants": []},
  "B_GC": {"title": "Guardian GC", "release": 3, "requires": ["Q_C2"], "next_step": "Climb to the Chorus Ray.", "grants": ["slip_voice", "tech_sailskin", "max_health_10", "world_C_restored"], "boss": "GC"},
  "Q_C3": {"title": "An answer, at last", "release": 3, "requires": ["B_GC"], "next_step": "Listen to the quiet voice.", "grants": []},
  "Q_D1": {"title": "Knock before entering", "release": 4, "requires": ["Q_00"], "next_step": "Learn Una’s lamp signs.", "grants": []},
  "B_MD": {"title": "Mid-boss MD", "release": 4, "requires": ["Q_D1"], "next_step": "Free the Eel.", "grants": [], "boss": "MD"},
  "Q_D2": {"title": "The door that chose", "release": 4, "requires": ["B_MD"], "next_step": "Follow the wall of switches.", "grants": []},
  "B_GD": {"title": "Guardian GD", "release": 4, "requires": ["Q_D2"], "next_step": "Face the Inward Light.", "grants": ["slip_choice", "tech_shade", "max_health_10", "world_D_restored"], "boss": "GD"},
  "Q_D3": {"title": "Closed from the inside", "release": 4, "requires": ["B_GD"], "next_step": "Look closely at the handles.", "grants": []},
  "S_A1": {"title": "A boat with two names", "release": 1, "requires": ["Q_00"], "next_step": "Compare the two ferry boards for Jaya.", "grants": ["seal", "volunteer_jaya", "hull_decal"]},
  "S_A2": {"title": "The impatient garden", "release": 1, "requires": ["Q_00"], "next_step": "Follow the pollen to the mooring rope.", "grants": ["seal", "cape_lining_yellow"]},
  "S_B1": {"title": "Fragile, this way up", "release": 2, "requires": ["Q_00"], "next_step": "Help Dev carry the medicine case.", "grants": ["seal", "volunteer_dev", "flask_blue"]},
  "S_B2": {"title": "A useful mistake", "release": 2, "requires": ["B_MB"], "next_step": "Find the lens with a fish in it.", "grants": ["seal", "camera_frame_fish"]},
  "S_C1": {"title": "A quiet signal", "release": 3, "requires": ["Q_00"], "next_step": "Raise Nim’s flag.", "grants": ["seal", "volunteer_nim", "sail_square"]},
  "S_C2": {"title": "The wind owes me a hat", "release": 3, "requires": ["B_MC"], "next_step": "Reach the hat on the kite.", "grants": ["seal", "straw_hat"]},
  "S_D1": {"title": "A window with curtains", "release": 4, "requires": ["Q_00"], "next_step": "Fit Omi’s shutter.", "grants": ["seal", "volunteer_omi", "lantern_crescent"]},
  "S_D2": {"title": "The keeper’s night off", "release": 4, "requires": ["B_MD"], "next_step": "Take Una’s watch.", "grants": ["seal", "skiff_light_warm"]},
  "Q_40": {"title": "Return address", "release": 5, "requires": [], "next_step": "Listen to the whole message.", "grants": ["northern_channel"], "requires_slips": 4},
  "Q_41": {"title": "One small boat", "release": 5, "requires": ["Q_40"], "next_step": "Answer the whistle at a northern buoy.", "grants": []},
  "Q_42": {"title": "The other end of the thread", "release": 5, "requires": ["Q_41"], "next_step": "Find Teo under the bell.", "grants": []},
  "Q_43": {"title": "Up to the sorting hall", "release": 5, "requires": ["Q_42"], "next_step": "Climb the bell cable to the hall.", "grants": []},
  "B_BF": {"title": "The Registrar", "release": 5, "requires": ["Q_43"], "next_step": "Give the Registrar an answer.", "grants": ["FINAL_CLEAR"], "boss": "BF"},
  "Q_50A": {"title": "Keep a private ferry", "release": 5, "requires": ["B_BF"], "next_step": "Decide at the desk.", "grants": ["ending_A"]},
  "Q_50B": {"title": "Open a staffed exchange", "release": 5, "requires": ["B_BF"], "next_step": "Decide at the desk.", "grants": ["ending_B"]},
  "Q_50C": {"title": "Share the work", "release": 5, "requires": ["B_BF", "S_A1", "S_B1", "S_C1", "S_D1"], "next_step": "Decide at the desk.", "grants": ["ending_C"]}
}
```

```json
// FILE: data/bosses.json
{
  "MA": {"name": "Hem, the sailcloth heron", "kind": "mid", "region": "A", "release": 1, "health": 240, "half_one": {"open_s": 5, "opens_when": "needle pins itself in a marked seam", "attacks": [{"id": "stitch", "tell_s": 1.2, "damage": "heavy", "answer": "dodge beside the seam"}, {"id": "wing", "tell_s": 1.0, "damage": "light", "answer": "jump or dodge"}]}, "half_two": {"open_s": 7, "opens_when": "needle charge is threaded to the sewing wheel", "attacks": [{"id": "stitch", "tell_s": 1.2, "damage": "heavy", "answer": "dodge beside the seam"}, {"id": "wing", "tell_s": 1.0, "damage": "light", "answer": "jump or dodge"}]}, "arena": "three arches over a shallow pool", "retry_at": "MA_PAD"},
  "GA": {"name": "The Root Clerk", "kind": "guardian", "region": "A", "release": 1, "health": 620, "half_one": {"open_s": 8, "opens_when": "lit foot is threaded to its matching drain", "attacks": [{"id": "stamp", "tell_s": 1.4, "damage": "heavy", "answer": "leave the marked circle"}]}, "half_two": {"open_s": 8, "opens_when": "lit foot is threaded to the drain that moved one place clockwise", "attacks": [{"id": "double_stamp", "tell_s": 1.4, "damage": "heavy", "answer": "leave both circles in turn"}, {"id": "ring_wave", "tell_s": 1.4, "damage": "light", "answer": "jump the slow ring"}]}, "arena": "circular cistern with three labelled drains", "retry_at": "GA_PAD"},
  "MB": {"name": "The Cinder Twins", "kind": "mid", "region": "B", "release": 2, "health": 260, "half_one": {"open_s": 5, "opens_when": "the real hare lands and refills", "attacks": [{"id": "spring", "tell_s": 1.1, "damage": "heavy", "answer": "leave both landing rings"}]}, "half_two": {"open_s": 7, "opens_when": "a vent is threaded to the cold wall", "attacks": [{"id": "spring", "tell_s": 1.1, "damage": "heavy", "answer": "leave both landing rings"}]}, "arena": "sand yard with two vents and a cold wall", "retry_at": "MB_PAD"},
  "GB": {"name": "Glassmother", "kind": "guardian", "region": "B", "release": 2, "health": 640, "half_one": {"open_s": 9, "opens_when": "a panel heated by the fan is threaded to a cooling nozzle", "attacks": [{"id": "fan", "tell_s": 1.6, "damage": "heavy", "answer": "hide behind a baffle or dash past the neck"}]}, "half_two": {"open_s": 9, "opens_when": "a panel heated by the true fan is threaded to a nozzle", "attacks": [{"id": "fan", "tell_s": 1.6, "damage": "heavy", "answer": "follow the moving floor shadow"}]}, "arena": "mirrored turntable with matte safe floor", "retry_at": "GB_PAD"},
  "MC": {"name": "Bellram", "kind": "mid", "region": "C", "release": 3, "health": 250, "half_one": {"open_s": 6, "opens_when": "a charge hits a wool screen", "attacks": [{"id": "charge", "tell_s": 1.4, "damage": "heavy", "answer": "leave the lane before impact"}]}, "half_two": {"open_s": 6, "opens_when": "a charge hits the threaded loose screen or the second screen", "attacks": [{"id": "charge", "tell_s": 2.0, "damage": "heavy", "answer": "leave the lane before impact"}]}, "arena": "bandstand with canvas walls and two screens", "retry_at": "MC_PAD"},
  "GC": {"name": "Chorus Ray", "kind": "guardian", "region": "C", "release": 3, "health": 600, "half_one": {"open_s": 8, "opens_when": "the tail broadcast is threaded to a muffled receiver", "attacks": [{"id": "dive", "tell_s": 1.8, "damage": "heavy", "answer": "leave the narrowing fan"}, {"id": "wave", "tell_s": 1.4, "damage": "light", "answer": "use the visible break"}]}, "half_two": {"open_s": 10, "opens_when": "two pulses fill two receivers, and charge is kept between loops", "attacks": [{"id": "dive", "tell_s": 1.8, "damage": "heavy", "answer": "follow the tail with moving flags"}]}, "arena": "open amphitheatre with two receivers", "retry_at": "GC_PAD"},
  "MD": {"name": "Locksmith Eel", "kind": "mid", "region": "D", "release": 4, "health": 270, "half_one": {"open_s": 5, "opens_when": "the jaw catches in the rail", "attacks": [{"id": "breach", "tell_s": 1.5, "damage": "heavy", "answer": "dodge sideways"}]}, "half_two": {"open_s": 8, "opens_when": "a pulse passes through an open palm, or the jaw catches in a rail", "attacks": [{"id": "breach", "tell_s": 1.5, "damage": "heavy", "answer": "dodge sideways"}]}, "arena": "three dry platforms between channels", "retry_at": "MD_PAD"},
  "GD": {"name": "The Inward Light", "kind": "guardian", "region": "D", "release": 4, "health": 660, "half_one": {"open_s": 9, "opens_when": "the beam collector is threaded to an open palm lamp", "attacks": [{"id": "beam", "tell_s": 1.8, "damage": "heavy", "answer": "stand behind a screen"}]}, "half_two": {"open_s": 9, "opens_when": "the beam is returned after the palm opens", "attacks": [{"id": "beam", "tell_s": 1.8, "damage": "heavy", "answer": "stand behind a screen"}, {"id": "claw", "tell_s": 1.4, "damage": "heavy", "answer": "change screens"}]}, "arena": "circular dry floor with four screens", "retry_at": "GD_PAD"},
  "BF": {"name": "The Registrar of Lost Things", "kind": "final", "region": "E", "release": 5, "phases": [{"id": "sort", "parts": 3, "part_health": 60, "tell_s": 1.6}, {"id": "copies", "parts": 2, "part_health": 90, "tell_s": 2.0}, {"id": "answer", "calls": ["open", "barred", "open"], "ends_with": "listen"}], "arena": "32 m floor with four piers", "retry_at": "current phase"}
}
```

```json
// FILE: data/enemies.json
{
  "nipper": {"name": "Nipper", "health": 30, "regions": ["H", "A"], "release": 1, "attack": "lunge", "tell_s": 0.9, "damage": "light", "tells": ["three clicks", "dashed lane"], "answer": "sidestep, hit the back"},
  "knot": {"name": "Knot", "health": 55, "regions": ["A", "D"], "release": 1, "attack": "snare", "tell_s": 1.0, "damage": "field", "tells": ["rising spiral", "patterned grate"], "answer": "move out or strike the loop"},
  "misprint": {"name": "Misprint", "health": 40, "regions": ["B"], "release": 2, "attack": "pounce", "tell_s": 1.0, "damage": "light", "tells": ["shadow peels away", "crouch"], "answer": "dodge toward the empty sheet"},
  "drummer": {"name": "Drummer", "health": 45, "regions": ["B", "C"], "release": 2, "attack": "ring", "tell_s": 1.2, "damage": "heavy", "tells": ["raised mallets", "ground ring"], "answer": "jump or dodge the ring"},
  "repeater": {"name": "Repeater", "health": 50, "regions": ["C"], "release": 2, "attack": "echo", "tell_s": 1.6, "damage": "light", "tells": ["double outline", "taut ground tie"], "answer": "cut the ground tie"},
  "scanner": {"name": "Scanner", "health": 35, "regions": ["D"], "release": 2, "attack": "cone", "tell_s": 1.4, "damage": "field", "tells": ["striped cone", "glass ray"], "answer": "cover, or return a pulse for a 4 s opening"}
}
```

```json
// FILE: data/upgrades.json
{
  "sail": {"cost": 2, "fittings": {"fair_wind": {"skiff_speed_mult": 1.15}, "sure_keel": {"skiff_turn_mult": 1.3, "skiff_stop_mult": 0.5}}},
  "flask": {"cost": 2, "fittings": {"deep_flask": {"flask_heal_add": 10}, "quick_sip": {"drink_s_set": 0.35}}},
  "dodge": {"cost": 2, "fittings": {"light_feet": {"dodge_recharge_add": -0.2}, "long_step": {"dodge_distance_set": 4.5}}},
  "tuck": {"cost": 2, "fittings": {"keen_ear": {"hint_range_mult": 2.0}, "early_bird": {"signal_lead_add": 0.4}}}
}
```

```json
// FILE: data/layout_r1.json
{
  "note": "points are [east, north, up] in metres; quay is relative to world origin, rainroot is relative to its centre",
  "origins": {
    "quay": [0, 0, 0],
    "rainroot": [-620, 410, 0]
  },
  "quay": {
    "SPAWN": [0, -10, 3],
    "POST_H0": [0, 0, 3],
    "WALL_MAP": [-4, 3, 3],
    "SELA_DESK": [4, 4, 3],
    "CANAL_RING_E": [-14, 10, 2],
    "CANAL_RING_W": [-26, 10, 2],
    "MARKET": [-34, 4, 2],
    "BENCH": [8, -4, 3],
    "NIPPER_1": [-44, 18, 2],
    "BUOY_RING": [-58, 22, 0.5],
    "BELL_RING": [-50, 28, 3],
    "DOCK": [-52, 12, 1]
  },
  "rainroot": {
    "POST_A0": [186, -122, 2],
    "DOCK": [192, -127, 1],
    "LIO": [180, -118, 2],
    "NAME_TILE": [172, -104, 2],
    "JAYA": [176, -140, 2],
    "BOARD_LOW": [196, -150, 1],
    "BOARD_HIGH": [150, -136, 6],
    "GARDENER": [128, -140, 3],
    "PLANTER_RING_1": [118, -136, 3],
    "PLANTER_RING_2": [106, -128, 3],
    "FISH_ROOT": [150, -96, 3],
    "CANOPY_ROPE": [140, -80, 12],
    "SLUICE_RING": [96, -58, 5],
    "DRUM_RING": [84, -50, 8],
    "MA_PAD": [52, -28, 8],
    "MA_ARENA": [38, -20, 8],
    "WHEEL_RING": [30, -10, 8],
    "SHORTCUT_RING_TOP": [34, -34, 8],
    "SHORTCUT_RING_LOW": [46, -50, 3],
    "ORCHARD": [-20, 40, 14],
    "RAIN_LIFT": [-46, 60, 14],
    "POST_A1": [-58, 74, 30],
    "GA_PAD": [-64, 84, 30],
    "GA_ARENA": [-80, 104, 30],
    "CROWN_RING_1": [-72, 88, 30],
    "CROWN_RING_2": [-98, 106, 38],
    "DISC_CROWN_NEST": [-120, 122, 46],
    "DISC_FERRY_PUNCH": [204, -96, 1],
    "DISC_GOURD_RAIN": [16, 62, 12],
    "SCALE_TRAY": [-56, 78, 30]
  },
  "thread_pairs": [
    ["quay", "CANAL_RING_E", "CANAL_RING_W", "base"],
    ["quay", "BUOY_RING", "BELL_RING", "base"],
    ["rainroot", "PLANTER_RING_1", "PLANTER_RING_2", "base"],
    ["rainroot", "SLUICE_RING", "DRUM_RING", "base"],
    ["rainroot", "SHORTCUT_RING_TOP", "SHORTCUT_RING_LOW", "base"],
    ["rainroot", "CROWN_RING_1", "CROWN_RING_2", "rootline"]
  ],
  "main_route": [
    "DOCK",
    "LIO",
    "FISH_ROOT",
    "SLUICE_RING",
    "MA_PAD",
    "ORCHARD",
    "RAIN_LIFT",
    "POST_A1",
    "GA_PAD"
  ]
}
```

```json
// FILE: data/hud.json
{
  "unit": "percent of usable screen, sizes in dp",
  "min_gap_dp": 8,
  "min_hit_dp": 48,
  "controls": {
    "move": {"x": 14, "y": 72, "d": 112},
    "heal": {"x": 11, "y": 34, "d": 48},
    "strike": {"x": 91, "y": 70, "d": 64},
    "dodge": {"x": 79, "y": 84, "d": 52},
    "thread": {"x": 77, "y": 58, "d": 52},
    "step": {"x": 91, "y": 43, "d": 52}
  },
  "test_screens_dp": [
    [568, 320],
    [640, 360],
    [800, 360],
    [891, 411],
    [1024, 768]
  ],
  "test_inset_dp": 24
}
```

```json
// FILE: data/palette.json
{
  "reserved": {"vermilion": "#E23B24", "signal": "#FFD400"},
  "min_delta_e": 20,
  "scenery": {"quay_teal": "#11676C", "quay_sandstone": "#C9BFA8", "rainroot_leaf": "#3F9B80", "rainroot_mist": "#BDDCCE", "kiln_ash": "#4A4646", "kiln_cobalt": "#315A91", "fold_sky": "#7ABBD4", "fold_plum": "#7C5A8C", "deep_indigo": "#253960", "deep_pearl": "#D5DCDD", "bell_night": "#152F42", "bell_lantern": "#D9C8EE"}
}
```

```json
// FILE: data/dialogue.json
{
  "max_chars": 110,
  "facts": {
    "F_TEO_OBJECTED": 1,
    "F_CLOSED_BY_HAND": 1,
    "F_SWITCH_COUNT": 4,
    "F_TOWN_VOTED": 4,
    "F_TEO_FILED": 4
  },
  "scenes": [
    {"id": "Q00_SCALE", "when": "Iri sets the envelope on the scale", "needs": [], "lines": [["Sela", "What did you put in there?"], ["Iri", "An apology."], ["Sela", "For the whole island?"]]},
    {"id": "Q00_WHEEL", "when": "the wheel rolls away", "needs": [], "lines": [["Sela", "Catch that, would you? Nothing sorts without it."], ["Iri", "It’s heading for the door."]]},
    {"id": "Q00_TAGS", "when": "the map spits out name tags", "needs": [], "lines": [["Iri", "These are all Bellwake names."], ["Sela", "Bellwake isn’t on the map."], ["Iri", "It was there last week."]]},
    {"id": "Q00_VOICE", "when": "Iri turns over Teo’s tag", "needs": [], "lines": [["Teo", "Iri, if this reaches you, the town is still here. Whatever you do, don’t—"], ["Caption", "[Salt crackle.]"], ["Iri", "Teo?"], ["Sela", "That bird isn’t one of mine."]]},
    {"id": "Q00_CANAL", "when": "Iri reaches the broken footbridge", "needs": [], "lines": [["Fish seller", "Cart went through the boards. Ice won’t wait for a carpenter."], ["Iri", "Both posts are standing. Give me some room."]]},
    {"id": "Q00_CROSSED", "when": "the fish seller reaches the far bank", "needs": [], "lines": [["Fish seller", "Well. That’s a road."], ["Fish seller", "Take this flask. You’ll need it more than the mackerel do."]]},
    {"id": "Q00_NIPPER", "when": "Iri nears the pier", "needs": [], "lines": [["Sela", "It’s only holding on because something told it to. Hit the clasp."], ["Iri", "Sorry. Let go."]]},
    {"id": "Q00_PULSE", "when": "the Nipper is released", "needs": [], "lines": [["Sela", "That buoy is harmless. Thread it to the bell and wait."], ["Iri", "That’s three notes. I know this."]]},
    {"id": "Q00_SEND", "when": "Iri stamps the Quay post", "needs": [], "lines": [["Sela", "Bring me a name, a memory, a voice and a choice. Then I can find the channel."], ["Iri", "And then I bring him home."], ["Sela", "Then you ask him."]]},
    {"id": "A1_ARRIVE", "when": "first landing at Rainroot", "needs": ["Q_00"], "lines": [["Lio", "Next stop, Nobody. Nobody, next stop."], ["Iri", "Is that a place?"], ["Lio", "It’s what the sign says. It said Thursday a minute ago."]]},
    {"id": "A1_DAUGHTER", "when": "Iri compares the tile with the coat", "needs": ["Q_00"], "lines": [["Lio", "She used to know the way with her eyes shut."], ["Iri", "Then let’s follow what she remembers."], ["Daughter", "Fish. Drum. Big bird."]]},
    {"id": "A1_SLUICE", "when": "the drum sluice opens", "needs": ["Q_00"], "lines": [["Iri", "That’s the fish and the drum."], ["Iri", "So where’s the big bird?"]]},
    {"id": "MA_START", "when": "Hem dives", "needs": ["Q_A1"], "lines": [["Iri", "Found it."]]},
    {"id": "MA_FREE", "when": "Iri releases Hem", "needs": ["B_MA"], "lines": [["Iri", "Easy. That’s a wing. They’ve been using it as a signature."]]},
    {"id": "A2_BASKETS", "when": "the three baskets match", "needs": ["B_MA"], "lines": [["Iri", "Fish, drum, big bird. She wasn’t dreaming."]]},
    {"id": "A2_NAMES", "when": "Iri finds the tangle of names", "needs": ["B_MA"], "lines": [["Iri", "A hundred names on one hook."], ["Iri", "Orange. That’s from Teo’s boat."]]},
    {"id": "GA_START", "when": "the Root Clerk rises", "needs": ["Q_A2"], "lines": [["Clerk", "One address. One recipient. Next."], ["Iri", "Which one of them?"]]},
    {"id": "GA_HALF", "when": "the Clerk drops below half", "needs": ["Q_A2"], "lines": [["Clerk", "Recipient did not answer. Recipient will be asked again."]]},
    {"id": "GA_FREE", "when": "Iri releases the Clerk", "needs": ["B_GA"], "lines": [["Clerk", "Tickets, please. One each."]]},
    {"id": "A3_NOTE", "when": "Iri reads the order", "needs": ["B_GA"], "facts": ["F_TEO_OBJECTED"], "lines": [["Iri", "“There are 1,204 answers to this question.”"], ["Iri", "That’s Teo’s handwriting."], ["Lio", "You can bring a hundred people to a pier. You still have to ask each one where they’re going."]]},
    {"id": "A3_HOME", "when": "the ferry reaches the right house", "needs": ["B_GA"], "lines": [["Lio", "She’s asleep again."], ["Iri", "Then we got it right."]]},
    {"id": "SA1_START", "when": "Iri talks to Jaya", "needs": ["Q_00"], "lines": [["Jaya", "Two boards, one name. I only ordered one boat."], ["Iri", "Did the other one come back?"], ["Jaya", "Check the hull numbers. I haven’t been brave enough."]]},
    {"id": "SA1_BOARDS", "when": "both boards are found", "needs": ["Q_00"], "lines": [["Iri", "The low one went down with the first boat."], ["Jaya", "And somebody put her name on mine."]]},
    {"id": "SA1_END", "when": "Iri gives Jaya both boards", "needs": ["Q_00"], "choice": {"id": "C_JAYA_MARK", "options": ["A painted stripe", "A carved flower"]}, "lines": [["Jaya", "I wanted to keep the name. I didn’t know I was allowed to keep the story too."], ["Jaya", "If you ever need another pair of hands, I have a boat now."]]},
    {"id": "SA2_START", "when": "Iri talks to the gardener", "needs": ["Q_00"], "lines": [["Gardener", "They only open on ferry days. I’ve tried water. I’ve tried shouting."], ["Iri", "What does the ferry do that you don’t?"]]},
    {"id": "SA2_END", "when": "the rope shakes both planters", "needs": ["Q_00"], "lines": [["Gardener", "It was the rope. All this time, bees that commute."], ["Iri", "They just needed a regular service."]]},
    {"id": "RADIO_1", "when": "safe ground after the first slip", "needs": [], "min_slips": 1, "lines": [["Sela", "You’re by a post. Put the envelope on the tray."], ["Iri", "It still weighs 1,204 people."], ["Sela", "That’s no parcel. It’s a list of people who never answered."], ["Iri", "Teo answered."], ["Sela", "Then find out what he said."]]},
    {"id": "R1_END", "when": "after RADIO_1 while max_release is 1", "needs": ["Q_A3"], "lines": [["Caption", "Three lights are still burning across the water."], ["Caption", "End of the first voyage. You can keep exploring."]]},
    {"id": "RADIO_2", "when": "safe ground after the second slip", "needs": [], "min_slips": 2, "lines": [["Sela", "I signed an order after the flood. I told the machine to keep trying until everyone answered."], ["Sela", "I never gave it a stopping point."]]},
    {"id": "RADIO_3", "when": "safe ground after the third slip", "needs": [], "min_slips": 3, "lines": [["Iri", "Why do you keep two mugs?"], ["Sela", "Teo sat here all night asking me to change the rule. I thought he’d come back tomorrow."]]},
    {"id": "D3_SWITCHES", "when": "the Inward Light is released", "needs": ["B_GD"], "facts": ["F_CLOSED_BY_HAND"], "lines": [["Iri", "Every one of these was closed from the inside."], ["Una", "By hand. All in one night."], ["Iri", "What were they hiding from?"], ["Una", "You’re asking the reef. Ask them."]]},
    {"id": "RADIO_4", "when": "safe ground after the fourth slip", "needs": [], "min_slips": 4, "facts": ["F_SWITCH_COUNT", "F_TOWN_VOTED", "F_TEO_FILED"], "lines": [["Sela", "The register is open. There were 1,204 switches and 1,204 votes."], ["Iri", "I thought somebody had taken him."], ["Una", "He asked us to leave you a door. Small enough to close from his side."], ["Teo", "Whatever you do, don’t put us back on the public chart. Come alone."], ["Teo", "We need the medicine boat. I need my sister."]]}
  ]
}
```

```json
// FILE: data/audio_r1.json
[
  {"id": "motif_1", "bus": "sfx", "seconds": 0.35, "sound": "D5, plucked reed", "caption": "[First note]"},
  {"id": "motif_2", "bus": "sfx", "seconds": 0.35, "sound": "A4, plucked reed", "caption": "[Second note]"},
  {"id": "motif_3", "bus": "sfx", "seconds": 0.9, "sound": "E5, struck bell", "caption": "[Third note]"},
  {"id": "salt_crackle", "bus": "sfx", "seconds": 0.8, "sound": "filtered noise burst", "caption": "[Salt crackle]"},
  {"id": "thread_cast", "bus": "sfx", "seconds": 0.4, "sound": "spool whirr, rising", "caption": ""},
  {"id": "thread_lock", "bus": "sfx", "seconds": 0.2, "sound": "brass click on A4", "caption": ""},
  {"id": "thread_fail", "bus": "sfx", "seconds": 0.3, "sound": "soft slack twang", "caption": "[No match]"},
  {"id": "bridge_cross", "bus": "sfx", "seconds": 0.25, "sound": "rope creak", "caption": ""},
  {"id": "step_wood", "bus": "sfx", "seconds": 0.12, "sound": "dull knock, four variants", "caption": ""},
  {"id": "step_wet", "bus": "sfx", "seconds": 0.12, "sound": "short splash, four variants", "caption": ""},
  {"id": "strike_1", "bus": "sfx", "seconds": 0.2, "sound": "shuttle tap, low", "caption": ""},
  {"id": "strike_2", "bus": "sfx", "seconds": 0.2, "sound": "shuttle tap, middle", "caption": ""},
  {"id": "strike_3", "bus": "sfx", "seconds": 0.3, "sound": "shuttle tap, high and bright", "caption": ""},
  {"id": "dodge", "bus": "sfx", "seconds": 0.3, "sound": "cape snap", "caption": ""},
  {"id": "hurt", "bus": "voice", "seconds": 0.3, "sound": "short breath", "caption": "[Iri winces]"},
  {"id": "drink", "bus": "sfx", "seconds": 0.5, "sound": "cork and gulp", "caption": ""},
  {"id": "tell_nipper", "bus": "sfx", "seconds": 0.9, "sound": "three stapler clicks", "caption": "[Click click click]"},
  {"id": "tell_knot", "bus": "sfx", "seconds": 1.0, "sound": "rising coil whine", "caption": "[Coil rising]"},
  {"id": "tell_stitch", "bus": "sfx", "seconds": 1.2, "sound": "thread pulled tight", "caption": "[Needle aims]"},
  {"id": "tell_wing", "bus": "sfx", "seconds": 1.0, "sound": "falling whistle", "caption": "[Wing sweeps]"},
  {"id": "tell_stamp", "bus": "sfx", "seconds": 1.4, "sound": "wood groan, rising", "caption": "[Foot lifts]"},
  {"id": "tell_ring", "bus": "sfx", "seconds": 1.4, "sound": "paper rustle, rising", "caption": "[Ring coming]"},
  {"id": "clasp_open", "bus": "sfx", "seconds": 0.5, "sound": "latch and warm chord", "caption": "[Clasp open]"},
  {"id": "clasp_cap", "bus": "sfx", "seconds": 0.6, "sound": "bright chime and snap shut", "caption": "[Clasp shuts]"},
  {"id": "boss_free", "bus": "sfx", "seconds": 1.8, "sound": "cloth unfurls over the motif", "caption": "[Set free]"},
  {"id": "post_stamp", "bus": "sfx", "seconds": 0.7, "sound": "ink thump and petal click", "caption": ""},
  {"id": "ui_tap", "bus": "ui", "seconds": 0.08, "sound": "paper tick", "caption": ""},
  {"id": "ui_back", "bus": "ui", "seconds": 0.1, "sound": "paper slide", "caption": ""},
  {"id": "sea_loop", "bus": "ambience", "seconds": 16, "sound": "slow water, seamless", "caption": ""},
  {"id": "quay_loop", "bus": "music", "seconds": 24, "sound": "plucked theme, calm layer", "caption": ""},
  {"id": "rainroot_loop", "bus": "music", "seconds": 24, "sound": "bamboo theme, calm layer", "caption": ""},
  {"id": "travel_layer", "bus": "music", "seconds": 24, "sound": "light pulse at 92 bpm", "caption": ""},
  {"id": "danger_layer", "bus": "music", "seconds": 24, "sound": "low drum at 92 bpm", "caption": ""}
]
```

```json
// FILE: data/save_example.json
{
  "schema": 1,
  "slot": 1,
  "release": 1,
  "playtime_s": 1832,
  "difficulty": "voyage",
  "region": "A",
  "safe_transform": {"pos": [-434, 2, -288], "yaw": 1.2},
  "tracked": "Q_A2",
  "quests_done": ["Q_00", "Q_A1", "B_MA"],
  "puzzle": {"orchard_basket_1": "fish", "orchard_basket_2": null, "orchard_basket_3": null},
  "slips": [],
  "posts": ["POST_H0", "POST_A0"],
  "bridges": ["BR_A_SHORTCUT"],
  "discoveries": ["DISC_FERRY_PUNCH"],
  "boss_rank": {"MA": 0},
  "claimed": ["Q_00", "B_MA"],
  "seals_earned": [],
  "upgrades": {},
  "choices": {},
  "scenes_heard": ["Q00_SCALE", "A1_ARRIVE"],
  "scene_queue": [],
  "checksum": "sha256 of the file without this field"
}
```

## 34 / Task list / Release 1 in 34 steps

Do the tasks in order unless one is blocked. “Read” names the sections to load. A task is Done only when its proof exists and all earlier checks still pass.

### M0 · Foundation

| Task | Build | Read | Done when |
| --- | --- | --- | --- |
| T-001 | Project, folders, memory files, pinned versions | 01, 30, 31 | The project opens and imports with no errors. The five memory files and the brief copy exist. |
| T-002 | Extractor, data files, validator, test runner | 33, 35 | The validator passes and the test runner reports at least one passing test. |
| T-003 | `Data`, `Events` and `Settings` | 31 | A test reads one value from every data file and preferences survive a restart. |
| T-004 | Input actions, touch controls, multi-touch capture | 05, 31 | Tests cover a held finger, a drag across Strike, focus loss, mirroring and all five screen sizes. |
| T-005 | App shell, screens, pause, System Back | 06 | Back closes one layer at a time. Losing focus pauses and shows Resume. |
| T-006 | `SaveStore` with checksum, backups and migration | 26, 33 | Tests load the example save, reject a damaged one, restore its backup and migrate a schema 0 file. |
| T-007 | Android debug export | 35 | An APK exists with its size and checksum. Installation is proved, or recorded as not run. |

### M1 · First playable route, in grey boxes

| Task | Build | Read | Done when |
| --- | --- | --- | --- |
| T-008 | Iri’s walk, run, sprint, jump, mantle and swim | 07 | Tests confirm speeds within 3%, jump height, late-jump grace and slope limit. |
| T-009 | Camera arm, wall handling, lock framing | 05, 07 | The camera never passes through a wall on a scripted lap. Lock keeps both figures in view. |
| T-010 | Thread bridges with all rules | 07 | Tests cover range, target order, cancel, one bridge at a time and an occupied bridge. |
| T-011 | Thread signals | 07, 09 | A pulse follows its link once. A wrong pair costs nothing. A missed pulse returns. |
| T-012 | Quay grey box and layout loader | 32 | Every Quay point is placed from data and reachable on foot. |
| T-013 | `QuestBook`, `Dialogue`, captions and log | 06, 19, 26 | Completing a quest twice grants nothing extra. Skipping a scene still applies its events. |
| T-014 | Strike, dodge, lock, heal, hurt and defeat | 09 | Tests confirm damage, timing, protection windows and charge recovery. |
| T-015 | Shared creature logic and Nipper | 09, 10 | The full tell always plays before harm. The creature returns home past its leash. |
| T-016 | Q00 from start to finish | 04, 32 | An input playthrough completes it. At least three customers cross the bridge behind Iri. |
| T-017 | Skiff and the sea between H and A | 07 | Board, sail, coast, dock, land on a beach and recall. No route leaves the player stranded. |
| T-018 | Rainroot grey box from the dock to the arches | 11, 32 | Both paths reach the drum sluice and the name puzzle can be solved. |
| T-019 | Shared boss logic with opening limits | 09, 12 | Tests confirm damage only while Exposed, the limit, the halfway lock and rank health. |
| T-020 | Hem, the sailcloth heron | 12 | A scripted perfect fight lasts at least 60 s. Both halves can be won without moving the camera. |
| T-021 | Posts, travel, defeat, retry, permanent shortcut | 08 | Every row of the travel table in section 08 has a passing test. |
| T-022 | M1 exit test and owner check 1 | 27, 28 | The route in section 27 runs start to finish from a clean slot and after a relaunch. |

### M2 · Release 1, the Rainroot voyage

| Task | Build | Read | Done when |
| --- | --- | --- | --- |
| T-023 | Orchard, baskets, rain lift and cistern | 11, 32 | Baskets stay saved through a relaunch and a trip home. |
| T-024 | Knot and the encounter director | 10 | No more than two attackers prepare at once. Nothing appears on screen or near a post. |
| T-025 | The Root Clerk | 12 | A scripted perfect fight lasts at least 120 s. The moving drain is announced before it changes. |
| T-026 | Restored world, Rootline, A3, first radio scene and ending card | 11, 19, 32 | Rain falls, signs settle and the ferry arrives. Killing the app after the win loses nothing. |
| T-027 | Side stories S-A1 and S-A2 | 23, 24 | Each works before or after the guardian and gives one seal once. |
| T-028 | Three discoveries, bench and first upgrade | 10, 24 | Two seals buy one upgrade. Both of its fittings work and swap for free. |
| T-029 | Map, letters, gear, people and the return recap | 06 | Every open quest shows its `next_step`. The recap matches the last saved event. |
| T-030 | First-pass art for the whole route | 25, 31 | Every asset is at stage 1 and within budget. No scenery uses a reserved colour. |
| T-031 | Sound, music layers and captions | 25, 33 | Every cue in `audio_r1.json` plays. The route can be finished with sound off. |
| T-032 | Difficulty, assists and accessibility | 06, 09 | Tests cover each difficulty and assist, text size, mirroring and reduced motion. |
| T-033 | Performance and recovery | 26, 28 | A 30-minute loop is logged. Forced closes during travel, a reward and a boss recover correctly. |
| T-034 | Release 1 package, then stop | 27, 28, 35 | The package below is complete and the owner has the report. |

### The Release 1 package

Deliver the source, test APK, checksums, one-page controls guide, asset and licence list, ledger, known issues, a recording if the environment can make one, and exact build steps. In the report, list what was **proved**, what was **not run** and what **needs people to judge**.

### After approval

Write tasks T-101 onward for Kiln Sound, T-201 for The Fold, T-301 for Lantern Deep and T-401 for Homecoming, using the same columns. Raise `max_release` only when that island passes every check.

## 35 / Automated checks / Commands and test list

### Commands

Run these from the project folder. Replace `godot` with the full path if needed.

```bash
# Once, after copying the extractor by hand
python3 tools/extract_data.py docs/BRIEF.md

# Before every commit
python3 tools/validate_data.py
godot --headless --path . --import
godot --headless --path . --script res://tests/run_all.gd

# Android test build. The preset name must match export_presets.cfg
mkdir -p build
godot --headless --path . --export-debug "Android Debug" build/game-debug.apk
```

Unknown engine options are ignored without a warning, so check spelling. Headless mode draws nothing. Screenshots and recordings need a display, or a virtual one with a software graphics driver. If neither works, record “not run”.

### Android setup

The Godot 4.8 documentation recommends OpenJDK 17. It lists these SDK packages: platform tools, build tools 36.1.0, platform 36, command-line tools, NDK 29.0.14206865 and CMake 3.22.1. The editor can also install them through Project, then Setup Android Build. Install the matching export templates. Set the target API to 36, which Google Play has required for new apps since 31 August 2026. Pass keystore details through the `GODOT_ANDROID_KEYSTORE_*` environment variables.

Apps that target API 36 receive Android’s newer Back gesture on Android 16. Test System Back on that version and confirm that it still closes one layer at a time.

### Test runner

```gdscript
# FILE: tests/run_all.gd
# Runs every test_*.gd file in res://tests and exits with 1 if anything fails.
# godot --headless --path . --script res://tests/run_all.gd
extends SceneTree

func _initialize() -> void:
	_run()

func _run() -> void:
	await process_frame
	var failures: int = 0
	var count: int = 0
	for file: String in DirAccess.get_files_at("res://tests"):
		if not (file.begins_with("test_") and file.ends_with(".gd")):
			continue
		var script: GDScript = load("res://tests/" + file)
		if script == null or not script.can_instantiate():
			failures += 1
			printerr("FAIL %s did not load" % file)
			continue
		for method: Dictionary in script.get_script_method_list():
			var test_name: String = method["name"]
			if not test_name.begins_with("test_"):
				continue
			count += 1
			var test: Node = script.new()
			root.add_child(test)
			var error: String = str(await test.call(test_name))
			test.queue_free()
			if error == "":
				print("PASS %s.%s" % [file, test_name])
			else:
				failures += 1
				printerr("FAIL %s.%s: %s" % [file, test_name, error])
	print("%d tests, %d failures" % [count, failures])
	quit(1 if failures > 0 or count == 0 else 0)
```

```gdscript
# FILE: tests/test_data.gd
# A test returns "" when it passes, or a short reason when it fails.
extends Node

func test_tuning_loads() -> String:
	var text: String = FileAccess.get_file_as_string("res://data/tuning.json")
	var data: Variant = JSON.parse_string(text)
	if not data is Dictionary:
		return "tuning.json is not a dictionary"
	return "" if data["move"]["run"] == 5.5 else "run speed changed"
```

Do not name an autoload inside `run_all.gd`, because it loads before they do. Test files may use them.

### Data validator

This script checks quest logic across all 24 island orders, protected story facts, boss openings, thread distances, button spacing, colour separation, upgrade costs and the example save.

```python
# FILE: tools/validate_data.py
"""Usage: python3 tools/validate_data.py   (exit code 0 means every check passed)"""
import itertools, json, math, pathlib, sys
D = {p.stem: json.loads(p.read_text(encoding="utf-8")) for p in pathlib.Path("data").glob("*.json")}
T, Q, B, errors = D["tuning"], D["quests"], D["bosses"], []
def need(ok, msg):
    if not ok: errors.append(msg)

# 1. Quests: every requirement exists, everything can be reached
for qid, q in Q.items():
    for r in q["requires"]: need(r in Q, f"{qid}: unknown requirement {r}")
    need(q["next_step"].endswith("."), f"{qid}: next_step must be a sentence")
    if "boss" in q: need(q["boss"] in B, f"{qid}: unknown boss")
def closure(done, allowed):
    done = set(done)
    while True:
        slips = sum(g.startswith("slip_") for d in done for g in Q[d]["grants"])
        new = {i for i, q in Q.items() if i not in done and allowed(i, q)
               and set(q["requires"]) <= done and slips >= q.get("requires_slips", 0)}
        if not new: return done
        done |= new
r1 = {i for i, q in Q.items() if q["release"] == 1}
need(closure([], lambda i, q: q["release"] == 1) == r1, "Release 1 cannot be completed")
need(closure([], lambda i, q: True) == set(Q), "Some quests can never be reached")
if errors: sys.exit("\n".join("FAIL " + e for e in errors))  # the checks below need a sound quest list

# 2. All 24 island orders: one slip and 10 health each, channel only after the fourth
main = lambda x: [f"Q_{x}1", f"B_M{x}", f"Q_{x}2", f"B_G{x}", f"Q_{x}3"]
for order in itertools.permutations("ABCD"):
    done = {"Q_00"}
    for n, x in enumerate(order, 1):
        need("Q_40" not in closure(done, lambda i, q: i[0] == "Q" and i[2] == "4"), f"{order}: channel opens early")
        for step in main(x):
            need(set(Q[step]["requires"]) <= done, f"{order}: {step} blocked"); done.add(step)
        grants = [g for d in done for g in Q[d]["grants"]]
        need(sum(g.startswith("slip_") for g in grants) == n, f"{order}: wrong slip count")
        hp = T["player"]["health"] + grants.count("max_health_10") * T["player"]["health_per_guardian"]
        need(hp == 100 + 10 * n, f"{order}: wrong health")
    need("Q_40" in closure(done, lambda i, q: i == "Q_40"), f"{order}: channel stays shut")

# 3. Mystery: a scene may not show a fact before its slip count
def ancestors(q):
    out = {q}
    for r in Q[q]["requires"]: out |= ancestors(r)
    return out
seen = set()
for s in D["dialogue"]["scenes"]:
    need(s["id"] not in seen, f"duplicate scene {s['id']}"); seen.add(s["id"])
    for n in s["needs"]: need(n in Q, f"{s['id']}: unknown quest {n}")
    held = set().union(*(ancestors(n) for n in s["needs"])) if s["needs"] else set()
    earliest = max(s.get("min_slips", 0), sum(g.startswith("slip_") for h in held for g in Q[h]["grants"]))
    for f in s.get("facts", []):
        need(earliest >= D["dialogue"]["facts"][f], f"{s['id']} reveals {f} too early")
    for who, line in s["lines"]:
        need(len(line) <= D["dialogue"]["max_chars"], f"{s['id']}: line too long: {line[:30]}")

# 4. Bosses: a player who starts 1.5 s late can still fill an opening's limit
hits, dmg = T["strike"]["hit_at_s"], T["strike"]["damage"]
def damage_in(seconds):
    total, chain = 0, 0
    while True:
        for t, d in zip(hits, dmg):
            if chain * hits[-1] + t > seconds + 1e-9: return total
            total += d
        chain += 1
for bid, b in B.items():
    if b["kind"] == "final": continue
    share = b["health"] / 2 / T["boss"][b["kind"] + "_openings_per_half"]
    for half in ("half_one", "half_two"):
        need(damage_in(b[half]["open_s"] - 1.5) >= share, f"{bid} {half}: opening too short")
        for a in b[half]["attacks"]: need(a["tell_s"] >= 1.0, f"{bid} {a['id']}: tell too short")
for eid, e in D["enemies"].items(): need(len(e["tells"]) >= 2, f"{eid}: needs two visual tells")

# 5. Layout: every thread pair is in range, and Rootline pairs really need Rootline
L = D["layout_r1"]
for area, a, b, kind in L["thread_pairs"]:
    d = math.dist(L[area][a], L[area][b])
    if kind == "base": need(d <= T["thread"]["range_m"], f"{a}-{b}: {d:.1f} m is too far")
    else: need(T["thread"]["range_m"] < d <= T["thread"]["range_rootline_m"], f"{a}-{b}: {d:.1f} m")

# 6. Touch buttons: size, gaps and screen edges
H = D["hud"]
for w, h in H["test_screens_dp"]:
    inset = H["test_inset_dp"]
    pos = {k: (inset + (w - 2 * inset) * c["x"] / 100, h * c["y"] / 100, c["d"]) for k, c in H["controls"].items()}
    for (n1, p), (n2, q) in itertools.combinations(pos.items(), 2):
        need(math.dist(p[:2], q[:2]) - (p[2] + q[2]) / 2 >= H["min_gap_dp"], f"{w}x{h}: {n1} is too close to {n2}")
    for n, (x, y, d) in pos.items():
        need(d >= H["min_hit_dp"] and x - d/2 >= 0 and x + d/2 <= w and y + d/2 <= h, f"{w}x{h}: {n} size or edge")

# 7. Reserved colours stay distinct in normal, red-weak and green-weak vision
VISION = {"normal": ((1,0,0),(0,1,0),(0,0,1)),
  "red-weak": ((.152286,1.052583,-.204868),(.114503,.786281,.099216),(-.003882,-.048116,1.051998)),
  "green-weak": ((.367322,.860646,-.227968),(.280085,.672501,.047413),(-.01182,.04294,.968881))}
def lab(code, m):
    v = [int(code[i:i+2], 16) / 255 for i in (1, 3, 5)]
    v = [c / 12.92 if c <= .04045 else ((c + .055) / 1.055) ** 2.4 for c in v]
    v = [min(1, max(0, sum(a * b for a, b in zip(r, v)))) for r in m]
    rows = ((.4124,.3576,.1805,.9505), (.2126,.7152,.0722,1), (.0193,.1192,.9505,1.089))
    f = [sum(a * b for a, b in zip(r, v)) / r[3] for r in rows]
    f = [t ** (1/3) if t > .008856 else 7.787 * t + 16/116 for t in f]
    return 116 * f[1] - 16, 500 * (f[0] - f[1]), 200 * (f[1] - f[2])
def ciede2000(p, q):
    (l1, a1, b1), (l2, a2, b2), rad = p, q, math.radians
    c = (math.hypot(a1, b1) + math.hypot(a2, b2)) / 2
    g = .5 * (1 - math.sqrt(c**7 / (c**7 + 25**7)))
    a1, a2 = a1 * (1 + g), a2 * (1 + g)
    c1, c2 = math.hypot(a1, b1), math.hypot(a2, b2)
    h1, h2 = math.degrees(math.atan2(b1, a1)) % 360, math.degrees(math.atan2(b2, a2)) % 360
    dh = (h2 - h1 + 180) % 360 - 180
    hm, lm, cm = (h1 + dh / 2) % 360, (l1 + l2) / 2, (c1 + c2) / 2
    dhh = 2 * math.sqrt(c1 * c2) * math.sin(rad(dh / 2))
    t = 1 - .17*math.cos(rad(hm-30)) + .24*math.cos(rad(2*hm)) + .32*math.cos(rad(3*hm+6)) - .2*math.cos(rad(4*hm-63))
    sl, sc, sh = 1 + .015*(lm-50)**2 / math.sqrt(20+(lm-50)**2), 1 + .045*cm, 1 + .015*cm*t
    rt = -2 * math.sqrt(cm**7 / (cm**7 + 25**7)) * math.sin(rad(60 * math.exp(-((hm-275)/25)**2)))
    x, y, z = (l2-l1)/sl, (c2-c1)/sc, dhh/sh
    return math.sqrt(x*x + y*y + z*z + rt*y*z)
P, worst = D["palette"], 999
for (rn, rc), (sn, scol), (vn, m) in itertools.product(P["reserved"].items(), P["scenery"].items(), VISION.items()):
    d = ciede2000(lab(rc, m), lab(scol, m)); worst = min(worst, d)
    need(d >= P["min_delta_e"], f"{rn} vs {sn} in {vn} vision: {d:.1f}")

# 8. Upgrades and the example save
seals = sum(q["grants"].count("seal") for q in Q.values())
need(seals == sum(u["cost"] for u in D["upgrades"].values()), "seals earned and seals spent differ")
S = D["save_example"]
need(S["schema"] == T["save"]["schema"], "save schema differs from tuning")
for i in S["quests_done"] + S["claimed"]: need(i in Q, f"save: unknown quest {i}")
for i in S["scenes_heard"]: need(i in seen, f"save: unknown scene {i}")

print(f"{len(Q)} quests, {len(seen)} scenes, {len(B)} bosses, closest reserved colour {worst:.1f}")
print("\n".join("FAIL " + e for e in errors) or "ALL CHECKS PASSED")
sys.exit(bool(errors))
```

### Tests for Release 1

| Area | Automated by the agent | Judged by people |
| --- | --- | --- |
| Movement | Speeds, jump, mantle, swim, stuck detection | Does running and landing feel good? |
| Touch | Finger capture, mirroring, five screen sizes | Do thumbs reach everything comfortably? |
| Thread | Range, order, occupancy, signals | Does the first bridge feel like a discovery? |
| Combat | Damage, windows, limits, retries | Are attacks readable on a small screen? |
| Bosses | Perfect run, slow run, loss and retry | Are the fights the right length? |
| Story | Order, protected facts, skipping, queueing | Do players care about finding Teo? |
| Saves | Damage, migration, forced close, old versions | Does the recap help? |
| Performance | Frame times on named devices | Does the phone get uncomfortably warm? |

Skip these regression rows until their content exists: all 24 orders in the running game, end states and airplane mode to credits. The validator already checks the order logic in data. For Release 1, run airplane mode from first launch to the ending card.

## 36 / Owner decisions / Defaults that keep work moving

Use the default until the owner answers. Record it in the decision log.

| Decision | Default | Why it matters |
| --- | --- | --- |
| Final title | Working title Saltwire, with *The Unlisted Sea* as the fallback | Other projects already use Saltwire. A proper trademark search is needed before release. |
| Application ID | `com.example.saltwire`, for test builds only | It cannot change after a store release. |
| Baseline phone | A mid-range Android phone with 4–6 GB of memory and Vulkan support, named by the owner | Performance targets mean little without a real device. |
| Oldest Android version | The pinned engine’s default minimum | Older phones may need the Compatibility renderer. |
| Price | None. Add no shop, payment or advertising code. | One idea is a free Rainroot chapter and a paid full game. |
| Final art | First-pass art made by the agent | A human artist would make the largest visible difference. |
| Voices | Text and short vocal sounds | Full voice acting is optional. |
| Languages | English, with all text kept separate from code | Others can follow without code changes. |
| Work after Release 1 | Stop and wait | Player feedback may change the later islands. |

### The one-minute summary for a new session

Saltwire is an offline 3D adventure for Android, made in Godot 4.8 with GDScript. Iri is a courier with one tool, a spool that threads bridges and returns signals. Release 1 covers the Quay and Rainroot only. Open `AGENTS.md`, find the first task in `docs/LEDGER.md` that is not Done, read its sections and continue from there. Finish with proof, not with a promise.
