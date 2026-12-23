# Stupid Tower Defense — design and worker handoff

This document captures the owner's vision and subsequent requirements clarifications for a fast mobile browser game. It is a starting design for implementation workers, with room for the owner to extend it.

Items described as **confirmed** come from the owner's request. Items described as **recommended** are proposed implementation choices. Open decisions remain open and must not become permanent game rules through implementation alone.

## 1. Vision

Build a small, fast game that players can open directly in a mobile browser. Players defend their side of a large grid of square tiles using towers and bases, while troops travel through a network of paths. The opponent occupies the other side of the board.

The battlefield composition is similar to Clash Royale. Tower upgrades take inspiration from Bloons. These references describe layout and interaction ideas, without specifying either game's combat rules, economy, art, or progression.

### Confirmed requirements

- Mobile browser delivery, with a strong emphasis on small downloads and speed.
- Portrait-only play with clean vector graphics. Each defensive half fills roughly one playable viewport. The local side is below the opponent’s side.
- Essential live multiplayer with guest access, a list of joinable games and a **Create game** button.
- Detailed end-of-match reports for batch balance analysis. Replays are outside the current scope.
- Design for hundreds of towers and potentially thousands of simultaneous projectiles.
- Multiple maps and a map editor where users draw paths on the grid.
- Three basic tile categories, free, blocked, and path.
- Support for one or multiple troop starts and one or multiple destination bases.
- Random direction selection at branch points. Loops are allowed, including the possibility of troops continuing around a loop indefinitely.
- Different tower types, potentially with different footprints, and tower upgrades.
- A bottom interaction menu that changes with the selected object and scrolls horizontally.
- At least two currencies, coins and research points, with room for more.
- A shared HP pool for each player. Depleting the opponent's HP wins the match.
- Competent AI opponents, at least for automated balance testing.
- Two defensive halves that may be asymmetric, with a mirror tool in the map editor.
- One-way routes belonging to each player's troops. Troops travel toward opposing bases and do not fight or otherwise interact with other troops, even where routes cross.
- Fixed map spawn points and one global recruitment queue per player. Every purchased troop pack is bound to one spawn point. Packs finish in order without overlap. Matching automatic waves run independently of purchased packs and increase in difficulty.
- Ordinary towers can be built on free tiles within the owner's half. All building placement is restricted to the owner's half.
- Troops disappear on reaching an opposing base and damage that player's HP pool by a troop-type stat.
- Troops do not attack towers. Towers persist indefinitely unless sold and cannot be destroyed in the current scope.
- Three upgrade styles, stat modifiers, tower-type transformations that retain modifiers, and paid actions that may be repeatable.
- Full visibility of gameplay information for both players, including currencies, income, towers, upgrades, and recruitment queues.
- All gameplay progression resets between matches, providing fair matches without persistent gameplay advantages.

### Current direction and open details

Selecting a troop spawn point exposes recruitment purchases. A purchase can represent a pack released over time or in a quick burst. The owner is considering defining each option as a sequence of troop spawns and delays.

Additional buildings will likely spawn troops periodically when placed beside a path. Specialty towers may allow placement on path tiles. Both features are tentative. Passive currency income and income upgrades remain tentative. Currency conversion is a supported example of a paid action, with its building type and balance values still open.

Match duration and tie handling remain open. Choose default map dimensions after testing on phones.

## 2. Technology recommendation

**Recommended architecture** runs multiplayer matches on an authoritative server. Try native Odin for the simulation and server if integration is straightforward. Share the simulation with the accelerated AI runner. Start with PixiJS and TypeScript on the phone.

| Choice | Fit for this design | Recommendation |
| --- | --- | --- |
| PixiJS | A 2D rendering library suited to sprites, tile layers, effects, and hit testing | Preferred renderer for the current vision |
| Three.js | A 3D rendering library suited to cameras, meshes, lighting, and depth | Revisit if actual 3D becomes an art or gameplay requirement |
| Native Odin | Shared match rules for live play and batch simulations | Benchmark the server and validate networking integration early |
| WebSockets | A widely supported persistent bidirectional connection for real-time browser matches | Recommended transport |

Browser WebAssembly is optional. Consider it later for local simulation or offline previews. The initial multiplayer browser can display server state without downloading the simulation.

### Recommended division of responsibilities

- **Odin simulation** owns map rules, troop movement, spawn queues, targeting, combat, player HP, tower state, upgrades, currencies, and seeded gameplay randomness. Expose a way to advance simulation without rendering for AI balance testing.
- **TypeScript browser layer** owns browser startup, pointer input, audio integration, WebSockets, and connecting simulation state to presentation.
- **PixiJS** draws the battlefield, troops, towers, highlights, and lightweight effects.
- **HTML/CSS** provides the bottom menu, readable currency counters, dialogs, and editor controls. Use native scrolling and accessible controls where practical.
- **Match server** receives player commands, advances all gameplay including projectile collisions, and sends updates. The browser draws the results.

Show selection, aim and placement previews immediately. Confirm purchases and damage from server updates. For straight shots, transmit launch time, position and velocity, then impact or removal. Send corrections for changing trajectories and include live projectiles in reconnect snapshots. This reduces traffic when thousands of shots are in flight.

Suggested official references for implementation workers are [PixiJS](https://pixijs.com/), [Three.js](https://threejs.org/), [Odin](https://odin-lang.org/), and [the browser WebSocket API](https://developer.mozilla.org/en-US/docs/Web/API/WebSocket). Exact versions and toolchain compatibility have not yet been selected or tested.

## 3. Battlefield and mobile presentation

Use square tiles with adjustable column and row counts. The proposed board is a tall rectangle with two equal halves stacked vertically. Start with each half’s aspect ratio close to the usable portrait area after subtracting status controls, browser chrome, safe areas and the bottom tray. Preserve tile proportions across devices.

The board contains two defensive halves. They need not be mirrored, although the owner expects most maps to be mirrored. Each player's troops follow their own route network, typically beginning in their own territory and continuing toward the opponent's bases. Maps may place a start close to the halfway border. A troop's route can extend through both halves, and the two players' networks may overlap spatially.

Every player sees their own side at the bottom. Keep shared map coordinates stable and transform the view for the opposing player. Convert touches back into shared coordinates before issuing commands.

Draw a clear halfway line. Buildings must remain within their owner's half, while troop routes can cross the border. Towers may shoot across the line within their normal range. Validate territory permissions in the simulation as well as the placement UI.

**Portrait only.** Open on the local half. Keep the status area and horizontally scrolling action tray fixed. The full map stays accessible without fitting both halves onscreen at once. Full information includes inspecting offscreen objects.

| Camera position | Top of play area | Bottom of play area |
| --- | --- | --- |
| Home (default) | Halfway border | Local bases |
| Opponent | Opponent bases | Halfway border |

**Proposed controls** allow a vertical swipe on the battlefield and a one-tap switch between halves. Cancel placement taps during a drag. Keep cross-border projectiles and targeting active while offscreen. Test tile selection and returning home on phones before choosing default dimensions.

Start with clean vector artwork. For frequently repeated graphics, benchmark rendering vector assets into shared textures at suitable resolutions.

## 4. Maps, paths, and troop movement

### Map representation

Separate tile appearance and occupancy from route connectivity. A set of adjacent painted tiles alone cannot describe every intended junction, crossing, or loop unambiguously.

**Recommended representation** combines a tile grid with explicit directed path graphs. Record route ownership separately from the territory a tile occupies. Starts and ends are markers referencing the path network. Store destination bases separately from route markers so multiple ends can refer to the same base if the final rules allow it. Each base belongs to a player whose shared HP pool determines defeat.

The graph must represent multiple starts, multiple ends, branches, merges, and cycles. Support distinct route nodes or lanes at the same tile coordinate, preventing accidental connections between overlapping networks. Troops from opposing sides do not collide, fight, or block one another at crossings. Separate lanes within one player's network that cross without forming a junction are a tentative feature. Keep that representation possible while the owner decides.

### Random branching and loops

At a branch, a troop chooses randomly among the eligible outgoing connections. It can revisit tiles and junctions. Returning to a junction causes another choice, without a permanent visited set that prevents loops.

Workers must preserve this behavior. Automatic shortest-path routing, silently removing cycles, or forcing a troop toward an end would change the requested design.

**Confirmed routing rule** uses one-way connections. A non-branching node follows its next connection. A troop follows connections belonging to its own route network, including when another route occupies the same coordinates. **Recommended prototype behavior** assigns equal probability among eligible outgoing connections. Weighted branch chances remain a possible future extension.

Only authored directed connections permit movement. Adjacency alone must not introduce a reverse edge. Whether the editor permits explicitly authored immediate reversals remains open.

An indefinitely looping troop is a permitted consequence of the requested design. The owner clarified that this explains routing semantics and is not a goal of making troops loop forever. Do not silently add a time-to-live or loop escape rule. Resource limits still need a decision, because unlimited continued spawning into loops could exhaust memory or simulation time. A visible active-troop cap or spawn throttling is a recommendation to evaluate with the owner.

### HP and combat

Each player has one HP pool. Depleting the opponent's pool wins. Multiple bases must not implicitly create independent defeat conditions.

A troop reaching an opposing base is consumed and damages that player's HP pool. Each troop type defines a base-damage stat. Starting HP, damage values, any base-specific behavior, and simultaneous-depletion handling remain undecided.

Troops never fight each other and do not attack towers in the current scope. Towers cannot be destroyed and have no combat-limited lifespan, although their owner can sell them. Enemy troops in either half are eligible targets within range.

### Targeting, attacks, and rewards

Players choose a targeting priority for each tower. **First** targets the eligible troop closest to dealing base damage. Other candidate priorities include last, strongest, weakest, and nearest to the tower.

**Proposed estimate** ranks by shortest remaining travel time to any reachable enemy base along the troop’s directed route, using current speed and progress along the current segment. Last reverses that ranking. Future random turns can change the outcome. This estimate never determines a troop’s actual branch choice.

Support manual tile targeting for suitable towers. A mortar is a likely example. A player selects the tower, chooses aim, and taps a tile within range. Keeping that aim until changed is a proposed default.

| Attack | How damage resolves |
| --- | --- |
| Simulated projectile | Simulate travel after firing. A collision triggers damage, so the shot can miss its intended target. |
| Hitscan | Damage the selected target immediately when the tower fires. Visual effects can follow. |
| Homing missile (tentative) | Steer toward a moving target during flight. Behavior if the target dies is open. |

Some projectiles pierce multiple troops. A proposed per-projectile hit limit counts distinct troops, so a limit of two permits hits on two different troops even if the projectile overlaps the first for several ticks. Explosions will likely support damage that decreases with distance from the blast center. The falloff curve remains open.

Kills and base arrivals grant no default economic reward. A tower upgrade or ability could explicitly grant money on qualifying kills. More advanced troop attributes and abilities are deferred for a later design discussion.

### Map editor

Assign ordered IDs such as `sp1`, `sp2`, and `sp3` within each side. Three is an expected upper range, not a hard limit. Preserve matching IDs when mirroring. Flag duplicate IDs within a side and unmatched IDs across sides so authors can check wave eligibility.

The editor should support the following workflow.

1. Create, load or resize a grid. Allow editing width and height. Preview each half with the mobile controls visible and flag any routes or markers affected by shrinking the map.
2. Paint free tiles, blocked tiles, and paths by dragging across the grid.
3. Add, move, and remove start and end markers.
4. Inspect and edit branch connections and directions using visible route overlays.
5. Preview troops moving through the authored routes.
6. Save and reload the map.

Provide a mirror tool as a confirmed editor requirement. Mirroring is optional when authoring a map. **Recommended behavior** copies selected map content across the halfway line, transforms route geometry and footprints, and swaps side ownership where appropriate. Preserve intended travel direction under the transformation. Preview the result and protect existing content from accidental overwrites. The exact mirror operation and whether later edits remain linked are open.

Recommended supporting features are an eraser, undo/redo, local JSON import/export, and clear selection feedback. These are proposed editor features. Sharing maps publicly, accounts, moderation, and a map marketplace are outside the currently described scope.

Validate dimensions, marker references, tile categories, connections, and required starts and ends. Report dead ends and disconnected routes clearly. Warn when a start cannot reach any end, or a reachable loop has no exit. Cycles themselves are allowed and must not be rejected automatically. Whether maps with no possible exit are playable remains an owner decision.

Use the same map format and route implementation in the editor preview and the game. Preserve an immutable map version for a running match so editor changes cannot alter it midway through play.

## 5. Towers and upgrades

### Proof of concept

Build instantly. Each attacking tower has one weapon. Some types have a limited turn rate and must aim before firing. Support glue, ice and burning effects and passive bonuses to nearby friendly towers. Show damage, kills and coins generated for each tower and retain those totals for match reports.

Building prerequisites and global research are planned for later. Defer the entire tech tree until after the playable prototype.

Tower types define their footprint, appearance, combat behavior, and available upgrades. Represent a footprint as occupied tile offsets from an anchor so the format can support different sizes. Rotation and irregular shapes are open decisions.

Show the proposed footprint before committing placement and explain why a placement is invalid. Check every occupied tile against map bounds, occupied cells, terrain permissions, and the owner's territory. Every occupied tile must remain within the owner's half. Ordinary towers can occupy free tiles. Specialty path towers are tentative, so define allowed terrain per tower type. Do not assume occupying a path changes or blocks its connections. Any route-changing behavior requires an explicit rule.

### Selling

Each tower type defines a refund fraction such as `refund_rate = 0.33`. Each upgrade has a boolean `refundable` flag. When the owner sells a tower, add its original build cost to the amounts actually paid for upgrades marked refundable, then multiply that total by the tower type’s refund fraction. Preserve purchase history through transformations.

For example, a tower built for 200 coins with 100 coins in refundable upgrades and 50 coins in nonrefundable purchases returns 99 coins at 33%. The sale excludes the 50 coins. Rounding, treatment of multiple currencies, and which type supplies the rate after transformation remain open.

Periodic troop-producing buildings are a likely additional building type. They should be placeable beside a path and emit a troop every configured interval. Their footprints, meaning of adjacency, chosen route connection, and interaction with purchased spawn queues remain open.

Selecting an existing tower shows its identity, relevant stats, and available upgrades in the bottom tray. Upgrade options should be data driven and support more entries than fit onscreen, including a possible ten-option menu.

### Three confirmed upgrade styles

| Style | Behavior | Owner's illustrative example |
| --- | --- | --- |
| Stat modifier | Adds or changes a modifier on an existing tower | Increase damage by 20% |
| Tower transformation | Changes the tower into another tower type, including behavior and skin, while retaining its existing modifiers | Transform a dart-throwing tower into a catapult |
| Paid action | Executes an effect when purchased, potentially allowing repeat purchases | Arrow barrage, temporary troop-speed boost, or coins exchanged for research points |

The examples describe supported mechanics. Specific tower names, prices, percentages, and durations are not final balance values.

Percentage modifiers to the same stat add together. Two +20% damage upgrades give +40%. If a tower with both upgrades transforms into a catapult with 100 base damage, it deals 140 damage before other effects.

**Recommended representation** separates a tower instance's identity, owner, location, current type, and retained modifiers. A transformation replaces the current type and its behavior and visual definition, preserving the same instance and modifiers. Define how modifiers apply when the new type uses different attacks. Do not silently discard a modifier during transformation. Footprint changes, prerequisite chains, branching choices, and transformation availability remain open.

Paid actions are purchases whose effects execute on activation. They can produce an immediate attack, apply a timed effect, or perform a resource transaction. The owner gave examples of spending 50 coins on an arrow barrage, 20 coins on a 20% troop-speed boost for 10 seconds, and 100 coins for 35 research points. Treat those numbers as examples. Repeatability, cooldowns, and targeting are content rules to define explicitly.

While a temporary buff is active, disable its purchase button and reject attempts to buy it again without charging the player. Show the remaining time. Once the buff expires, repeatable purchases become available again if their other requirements are met. Use simulation time in both live and accelerated matches.

Open questions include whether the lock applies across multiple towers offering the same buff, whether newly spawned troops receive an active buff, and whether selling or transforming the source ends it.

Each purchasable option needs a stable identifier, style, cost by currency, prerequisites, availability state, repeatability, and effect definition. Distinguish permanent modifier ownership from action activation history. A repeatable action must remain purchasable when its conditions allow.

Workers may use clearly labeled placeholder towers and upgrades in the prototype. Their names, prices, damage values, and progression are provisional content.

## 6. Bottom menu and touch interaction

The bottom tray is the main place for context-sensitive interactions.

| Selection | Intended menu content | Status |
| --- | --- | --- |
| Owned tower | Information, modifiers, transformations, paid actions, and selling | Confirmed |
| Troop spawn point | Purchasable troop packs and recruitment options | Confirmed, exact presentation open |
| Troop-producing building | Production information and applicable actions | Tentative |
| Empty buildable tile | Available towers or a build action | Recommended |
| Opponent object, base, or troop | Full relevant gameplay information. Changes to opponent objects remain disallowed | Full information confirmed, presentation open |

Allow horizontal scrolling without losing the selected battlefield object. Show that additional actions exist offscreen. Distinguish dragging the tray from tapping an action, and prevent tray gestures from placing towers or panning the battlefield underneath.

Show readable names, costs, prerequisites, and disabled reasons. Keep currency balances visible during purchases. Avoid hover-dependent interactions and respect mobile safe areas. A roughly 44 CSS-pixel touch target is a proposed usability baseline.

Purchase commands must account for insufficient currency, stale selection, already owned non-repeatable upgrades, and repeated taps. A retry of the same command must not execute twice. Separate intentional purchases of a repeatable action use distinct commands. For multiplayer, show a pending state until the server accepts or rejects a command. Reconcile the UI to the authoritative result.

Full information includes the opponent's buildings, modifiers, current tower types, troop purchases, spawn queues, currency balances, and income rates. Provide a way to inspect these on mobile without granting control of the opponent's assets. Exact layout and inspection interactions remain open.

## 7. Economy and recruitment

Coins and research points are confirmed currencies. The owner is considering a base trickle of each and buildings or upgrades that increase income. A paid action can exchange coins for a lump sum of research points, potentially through a market-like building. Income mechanics, building assignments, rates, costs, and purchase limits still need content decisions.

All gameplay progression resets between matches, including balances, research, upgrades, and gameplay unlock progression. Players should enter fair matches without persistent gameplay advantages. Initial balances, HP, and available content need match rules. Map asymmetry remains allowed. Any future cosmetic progression has not been specified.

Represent costs as amounts keyed by currency identifier so more currencies can be introduced without rewriting purchase logic. Apply a purchase atomically, validating every required currency and prerequisite before deducting balances and applying its effects.

### Purchased spawn sequences

Fixed spawn points are authored in the map. Each player has one global purchased-recruitment queue across their spawn points. Every purchased pack is tied to one spawn point, where its troops are released over time. An option might produce ten troops spread out or five in a rapid burst. These quantities illustrate supported patterns and are not final content or balance values.

**Recommended data representation** gives each purchase option a price and a sequence of troop events with relative spawn times, represented in simulation ticks. This can express single troops, staggered packs, bursts, and mixed sequences without separate scheduling systems. The event format is a proposal based on the owner's suggestion of spawn chains and delays.

Process packs in purchase order. Finish spawning every troop in the active pack before starting the next pack, even when the packs use different spawn points. Troops already on the board can continue marching while the next pack spawns. Show each pack’s spawn point and progress in the global queue from any spawn menu.

### Standard waves and periodic production

Both players automatically send identical troop sequences toward each other. The first rounds are deliberately easy, with difficulty increasing over successive waves. Match length remains undecided.

1. Allow a short preparation period before wave one. Choose one shared spawn ID at the start of the wave from IDs present on both sides. If the choice is `sp2`, each player sends the entire wave from their own `sp2`, even on an asymmetric map. The selection method remains open.
2. Run the wave’s timed spawn queue independently of both players’ purchased queues. A purchased pack and a wave can release troops at the same time. Neither delays the other.
3. Both players wait until both wave spawn sequences are complete and every troop from that wave on either side has died or reached a base. Gaps between spawns cannot end a wave. Purchased troops never count toward completion.
4. After the wave clears, wait a short interval before starting the next wave. Combat determines wave duration. The preparation and break lengths are still open.

Track living wave troops by wave ID across both sides. A base arrival deals damage and removes the troop from the count without triggering kill rewards. A looping wave troop can delay both sides indefinitely under this rule.

Periodic buildings can reuse the timed spawning mechanism, while their production schedule remains separately defined until its relationship to purchased queues is decided. Simulated time must govern all spawning, including accelerated headless matches and backgrounded browser clients receiving server state.

## 8. Guest multiplayer and balance testing

### Home screen

Guests open directly to a list of joinable games and a prominent **Create game** button. Joining and hosting require no account. Recommended list entries show map, available seats and a Join action. Refresh availability when a game fills or closes. If two guests claim the final seat, admit one and return the other to the updated list. Show Create game even when the list is empty.

### Server and browser

Use a secure WebSocket connection to an authoritative server. The server owns currency balances, accepted placements, tower modifiers and transformations, paid actions, timed effects, selling, global recruitment queues, branch decisions, damage, and victory state. Clients render state and send commands. Replicate full gameplay information to both players. Full information does not grant permission to control the opponent or predict future random outcomes from internal RNG state.

**Recommended starting approach** is a fixed-step server simulation with snapshots or deltas, plus interpolation on clients. Tick rate and update frequency should come from profiling. Avoid requiring cross-platform deterministic lockstep for the first version. Seeded server randomness is useful for reproducible tests, without making client predictions authoritative.

Specify match and player identifiers, command identifiers, ordering, acknowledgments, and map/content versions. Repeated commands must not double-charge players. Recover a resumed client with a current authoritative snapshot, with timeout and match-forfeit rules left for design approval.

Mobile tabs can pause or disconnect when backgrounded. Do not assume the browser simulation or socket continues running. Bound outgoing queues and avoid sending every entity on every render frame. A local offline prototype can exercise gameplay before a server exists, but it does not validate multiplayer.

### Required AI and balance-testing workflow

The owner requires AI that plays competently enough to help test balance. A random legal-action bot alone does not demonstrate that requirement. The precise strength benchmark needs agreement, and automated results should be interpreted alongside the bot's strategy limitations.

**Recommended first implementation** is a configurable heuristic bot that budgets income, chooses defense placement and upgrades, purchases troop packs, and evaluates economy investments as those mechanics are defined. More advanced search or learning can be evaluated after this baseline. No external AI service is required by the current design.

Use the same validated gameplay commands as human players. Full gameplay information is available to both sides, so the bot can inspect the opponent's economy, upgrades, and queue as a player can. **Recommended default** uses the same action constraints and excludes internal future RNG state. Any diagnostic advantages must be explicit in test settings. Include modifiers, transformations, paid actions, and selling in the bot's decision interface as those mechanics become playable.

Provide headless AI-versus-AI matches that can run faster than real time. Reuse the actual simulation, HP rules, route randomness, economy, and spawn scheduler. Record map and content versions, seeds, bot configuration, results, match duration, HP history, spending, recruitment, and surviving troops. Keep bot randomness separate from routing randomness for reproducible comparisons.

For asymmetric maps, compare policies with sides swapped and repeated seeds. Report unfinished or stalled matches separately. A balance runner may stop at a configured simulation-time limit and record an unfinished result, without adding an unapproved match timer or despawning loops in the game itself.

Proposed competence checks include legal economy management, purposeful defense against incoming troops, effective attack purchasing, and measurable improvement over a simple fixed-policy baseline across representative maps. Agree on evaluation maps and thresholds before claiming the AI is competent or that the game is balanced.

### End-of-match reports

Provide a readable result for players and detailed, machine-readable results for automated analysis. Recommended export is one versioned JSON record per match, including unfinished runs. Use stable identifiers so results can be compared across batches.

| Scope | Suggested fields |
| --- | --- |
| Run | Match ID, simulation and balance versions, map revision, seed, bot strategy and parameters per side |
| Outcome | Winner or unfinished status, reason, elapsed simulation time, final wave, remaining HP per side |
| Economy | Starting, earned, spent, refunded and ending amounts by currency, spending by category |
| Combat | Builds, upgrades, sales, damage and kills by tower type, troop counts spawned, killed and reaching bases by type and source |
| Wave | Shared spawn ID, start and end ticks, HP lost per side, survivors at cutoff |

Validate with side-swapped AI batches. Compute win rates by map and strategy, time to defeat and damage per coin. Report unfinished counts separately and verify that troop counts reconcile with survivors. No replay playback is required.

## 9. Performance goals and validation

Small downloads and fast mobile play are confirmed priorities. The following are **proposed prototype targets**, requiring measurement and owner review.

- Target smooth 60 fps on an agreed representative phone at the agreed maximum entity count.
- Start with a compressed initial playable payload target of 3 MB or less, including runtime code and essential assets. Load extra maps and content on demand.
- Define a cold-load time target after choosing a test phone and network profile.
- Set and measure maximum active troops, towers, effects, and simulation memory before promising match capacity.

Record JavaScript, WebAssembly, and asset sizes separately. Measure cold startup, sustained frame times, simulation tick cost, peak memory, and multiplayer bandwidth. Test Safari on iOS and Chrome on Android. Record the device, browser, match load, and network conditions with every result.

Benchmark hundreds of towers with thousands of concurrent projectiles, including a burst concentrated on the visible half. Measure phone frame times while changing views, server tick times, memory per match and bandwidth per client as concurrent matches increase. Cull offscreen drawing while continuing full server simulation. Record measured capacity before setting limits.

## 10. Work packages and acceptance criteria

These packages describe a proposed implementation order. No implementation workers have been started by this document.

| Package | Deliverable | Evidence required before completion |
| --- | --- | --- |
| A. Networked phone prototype | Native simulation experiment, browser renderer and touch tray | Two portrait clients render server updates, switch halves and select tiles on different grid sizes. Record startup, frame time, server cost and traffic |
| B. Map format and routing | Versioned map data and simulation independent of rendering | Tests cover separate directed networks, overlapping routes without troop interaction, multiple starts and ends, branches, merges, cycles, and repeatable seeded choices |
| C. Map editor | Drawing, markers, connectivity controls, mirror tool, preview, save/load | Asymmetric and mirrored maps preserve route direction, ownership, and markers through mirroring and save/load, and behave the same in preview and gameplay |
| C2. Balance editor | Edit tower, troop, upgrade, and wave values | Save a damage change and a wave timing change, run a test match using both, and restore the original values |
| D. Gameplay and menu | Territory placement, three upgrade styles, selling, currencies, HP, global recruitment queues, standard waves, full-information inspection, and touch menu | Enforces troop-type base damage and consumption, HP defeat, territory rules, modifier retention through transformations, action repeatability and expiry, valid sales and purchases, pack spawn-point binding and scheduling, and complete match resets. A ten-action tray scrolls reliably on touch |
| D2. AI and balance runner | Configurable opponent, headless matches, reproducible result output | Agreed competence scenarios pass, runs reproduce from seeds and versions, and side-swapped comparisons include unfinished-match results |
| E. Multiplayer prototype | Guest lobby and authoritative matches | Guests create and join a game without accounts. Both clients receive full gameplay information, show the same accepted state, reject commands controlling opponent assets, avoid duplicate purchases or actions, and recover state after reconnecting |
| F. Mobile performance pass | Profiled representative match and loading flow | Reports results against agreed device, payload, entity, memory, and network budgets |

### Balance editor workflow

Developers can add new tower behaviors in code with AI assistance. The editor should make routine balance changes easy. Recommended controls include tower damage, range, fire interval and pierce, troop HP and speed, upgrade costs and effects, and wave counts and delays. Show units and validate references before saving. Load versioned values into new playable matches and automated AI runs without recompiling. Keep ongoing matches on their starting version.

Test an asymmetric map with two starts per side. Force a shared choice of `sp2` and verify every automatic spawn uses the correct side’s `sp2`. Clear one side early and verify the break waits for the other. Check that a piercing projectile can hit two distinct troops and that a player can aim a compatible tower at a tile.

Gameplay acceptance checks should include a tower firing across the border while placement across it fails, two +20% upgrades surviving a transformation, a rejected buff repurchase leaving balances unchanged, and the 99-coin sale example. Queue two packs at different starts and verify the second waits for the final spawn of the first. Verify standard waves occur even when neither player buys a pack.

Test wave timing with a gap between spawns, a purchased pack spawning during that gap, and a purchased troop still alive after the final wave kill. Verify the break starts only once the wave queue is empty and its last troop is gone. Check that changing target priority changes aim, that a moving troop can dodge a simulated shot, and that hitscan applies damage immediately. Check balances with ordinary kills and base arrivals while accounting for passive income.

Agree on map coordinates, route connectivity, content identifiers, command shapes, and simulation/render boundaries before assigning overlapping implementations. Keep the work packages compatible through small versioned interfaces. AI planning begins with the simulation interface, and competence evaluation follows a playable set of mechanics in D. Package E depends on remaining owner decisions about the match rules. Performance measurement begins in A and continues throughout implementation.

For routing acceptance, verify that seeded runs are reproducible, every eligible exit can be selected across suitable test seeds, and troops can revisit a loop without forced escape or removal. A finite test cannot demonstrate infinite movement. Inspect the movement rules as well as repeated traversal tests.

## 11. Decisions needed from the owner

The highest-impact questions for the next design conversation are the following.

1. What starting HP and troop base-damage values should the first version use? What happens if both players reach zero HP together?
2. Should first use estimated arrival time or remaining route distance? What ends a missed shot’s flight, and should homing missiles retarget?
3. Should wave spawn IDs be chosen randomly, rotate in order, or follow an authored schedule? Can queued purchases be canceled or refunded?
4. For periodic spawning buildings, how is an adjacent route selected, when is the first troop produced, and does production share a queue with purchases?
5. Should same-network crossings without junctions be supported? Can authors create explicit immediate reversals? What exact mirror operation should the editor provide?
6. Which passive income, income upgrades, currency conversion actions, and starting balances should the first playable version include?
7. Which refund rate applies after a transformation? How should refunds handle rounding and multiple currencies? Does a buff lock all copies of the action, affect new spawns, or survive a sale? Can transformations change footprints, and can towers move?
8. Should guests also be able to play against AI? What benchmark defines competent AI for balance testing?
9. Will ordinary players use the editor on mobile? Which camera controls feel best on a phone?
10. Which grid dimensions work best in phone trials? What troop limits and match timer, if any, should apply?

Workers can prepare the browser shell, renderer experiment, map data, editor foundations, and menu interactions while these questions remain open. Keep any temporary rules explicit and configurable. This document does not yet define final combat balance, art direction, server hosting, progression, or monetization.
