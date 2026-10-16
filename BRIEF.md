# Canopy Clash — build brief (from the user, condensed; every number and rule is kept)

Original 2D pixel-art multiplayer arena brawler. PC first, 2-8 players. Working title (replace it if it can't be cleared).
Make a PLAYABLE game. Movement, knockback, and a full round come first; costumes and content come later. All numbers are initial values.

## Goal
Monkeys with four body shapes (Round, Broad, Lanky, Tufted) wear four outfits (Stargazer, Jungle scientist, Canopy guard, Trail explorer), and every outfit fits every body. The goal is to push others off a shrinking platform into water. Each monkey has a health bar (amended 2026-10-15, owner request; see Amendments A/B). MVP: a complete five-round online match with a lobby, shops, scoring, and a winner.

## MVP scope
One fixed-camera jungle arena with a shrinking circular platform and water around it. Free-for-all, 2-8 players. Six actions. Four bodies and four outfits with contextual props. Between-round shop, spectating, scoreboard, results. Direct-IP or LAN joining only.
Excluded: ranked play, accounts, paid cosmetics, user maps, extra arenas, campaign, mechanically different classes.

## Art
Crisp pixel art. 640x360 logical viewport, 16x16 tiles, about 32x32 character frames, nearest-neighbor filtering, integer scaling.
FAIRNESS: body, outfit, and prop are visual only. Every player has the same collision radius, speed, abilities, and economy. Props appear contextually (sword for swipe, shield, flask, wand).
Animations: idle, run, cast, hit/knockback, shield, water struggle, victory. Front, back, and side sprites (mirror the side). Aim effects cover 8 directions. 1px dark outline, a ground shadow, and an identity marker over each head. Effects differ by shape and animation, not just color. Keep the arena center readable and foliage at the edges.

## Match flow
Lobby: pick body and outfit, then ready up. 20s opening shop with 100 coins each. Spawn evenly at radius about 70 from center. A round ends when one player remains, everyone is out, or 90s pass. Results, then a 12s shop. Five rounds; highest total score wins.
Scoring: sole survivor gets 3. Each credited elimination gets 1, capped at 2 per player per round. If the timer runs out with several survivors, each gets 1 and there's no survivor bonus. If everyone is eliminated on the same tick, there's no bonus. Final ties break on round wins, then total eliminations, then joint winners.

## Arena and elimination
Center (320,180). Safe radius is 136 from 0-20s, shrinks linearly to 50 by 75s, then to 14 by 90s. The collapse visual is jagged tiles, but the server rule is a circle.
Player collision radius is 7. A player is in water when dist + 7 > safe_radius. (Amended 2026-10-15, Warlock Sage per owner request; replaces the exposure/instant-death water rules) Water drains 0.15 HP per tick (9/s), with no slow and no grace; players can walk out. 100 HP, no regen in Gates 1-3, death at 0 HP, full HP each round.
(Amended 2026-10-15) The impact meter is replaced by damage points (DP): spell damage lowers HP and adds the same DP; knockback scales with DP; water adds no DP.

## Controls and abilities
| Input | Ability | Behavior | CD |
|---|---|---|---|
| WASD | Move | 8-direction, 75 px/s | — |
| Mouse | Aim | continuous | — |
| LMB | Seed Bolt | projectile 195 px/s, 155 px range, radius 3, +16 impact, push 105, swept collision | 1.3s |
| RMB | Wooden Sword Swipe | 110° arc, 27 px reach, once per target, +12, push 125 | 2.4s |
| Q | Leaf Shield | blocks the next hostile hit (impact and push) or lasts 1.1s; can move but can't cast | 10s |
| E | Vine Dash | 64 px over 0.18s in the aim direction, crosses water, no invulnerability | 6.5s |
| R | Fizz Flask | lob ≤110 px, bursts after 0.55s, 24 px radius, +7, push 70, slows to 65% for 1.5s | 8s |
| Space | Wand Burst | 65° cone, 52 px, +10, push 165 | 7s |

Push: first add and clamp impact, then push_speed = min(300, base_push*(1+0.008*victim_impact)), directed away from the attack origin, decelerating at 420 px/s². Movement still works during knockback.
Tick order: arena radius, inputs, shields and dashes, move, create attacks, projectiles and hits, water, eliminations and round end. Same-tick hits on a shield resolve in attack-ID order: the shield blocks the first. Each attack instance hits a given player at most once.

## Shop
Start with 100 coins. Each round awards 100, plus 15 per elimination (max 30), plus 20 comeback coins if the player hasn't won a round. Each ability has 2 ranks costing 80 and 120, lasting the match, with no resale. Bolt, Swipe, Flask, and Burst get +6% base push per rank. Shield gets +0.1s per rank. Dash gets +5 px per rank. Purchases only work during the shop phase, and the server validates phase, balance, rank, cost, and duplicates. The UI shows coins, rank, next cost, and the exact numeric benefit.

## Architecture
Godot 4.x with GDScript, exact version pinned. One project containing client scenes, shared rules, and a headless dedicated server (ENet).
Modules: GameRules, MatchServer, PlayerState, AbilityData (data-driven JSON), CombatResolver, ArenaView, CharacterView, HUD, ShopView, NetworkSession.
The server is authoritative for positions, collisions, abilities, cooldowns, coins, water, and scores. Clients send intent plus uniquely numbered cast and purchase requests, which are acknowledged and deduplicated. 60 Hz sim, about 30/s input, about 20/s snapshots. Local prediction with reconciliation; interpolate other players. Don't round sim positions; snap only the render.

## Resources
4 bodies × 4 outfits, jungle tileset with crumble, shallow, and deep water, effects for all 6 abilities, UI screens (lobby, HUD, shop, results, spectator), original SFX. Record the origin and rights of every asset and dependency.

## Risks
Online knockback feel: prototype with 2 clients before art. Visual chaos: distinct shapes, identity markers, a reduced-effects option. Hitbox fairness: same radius for everyone. Runaway leaders: comeback coins and caps. Water edge mismatch: draw the danger ring from the same server radius. Art scope: validate with 2 bodies × 2 outfits first. Estimate is 12-16 weeks (planning only).

## Deliverables and acceptance
Runnable project with a README holding verified commands for a server plus 2 clients. Vertical slice: 2 players join, shop, fight, get eliminated by water, spectate, and play the next round with no developer intervention. MVP: an 8-player lobby finishes 5 rounds with the correct winner. Visual package. Automated tests covering radius, cooldown rejection, shield priority, once-per-attack hits, water recovery, simultaneous elimination, purchases, and tie scoring. Network report: 8 clients, a full match, 100ms RTT, 1% loss, no duplicate casts or client-controlled scores. Asset register.
Visual test: at 1080p a playtester can tell the silhouettes apart, see a raised shield, see the flask area, and see the platform edge, without relying on color.

## Milestones (gates)
1 P0: project, camera, placeholder monkeys, movement, circle platform, water. Gate: the boundary is understandable.
2 P0: Bolt, Swipe, Burst, impact, knockback, shields, local round reset. Gate: pushing feels fun.
3 P0: authoritative server, 2 clients, reconciliation. Gate: hits are intelligible under latency.
4 P0: Dash, Flask, 5 rounds, shop, lobby, spectate, 8-player tests. Gate: a full match with no resets.
5 P1: final art, sound, onboarding, accessibility. 6 P1: balance, tests, performance, packaging.
No large costume work or extra arenas before Gate 3.

## Roles
Lead implementer, gameplay, network, pixel art, UI/UX, sound, QA, producer. Each system gets one named owner.

## Operating rule
Vertical slices. Each checkpoint reports files changed, run commands, test results, a playable demo description, and blockers. No pseudocode or mockups in place of a build. Ask before changing scoring, controls, or scope.
Approval checkpoints: concept, feel, online, alpha, art, release.
If short on time, ship one excellent arena with six polished actions.
