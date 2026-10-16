# PROPOSAL (not approved): Warlock 1.02 spell kit, reskinned for Canopy Clash
- Date: 2026-10-15. Status: **PROPOSAL ONLY**. No code, data, controls or the binding cut were changed.
- Requested by: owner, relayed by Warlock Sage.
- Fixed names from the request: Fireball → **Coconut**, Boomerang → **Banana**. Lightning, Teleport and similar spells keep their names.
- Sources: `/workspace/warlock-kb/spells.md`, `spell_tooltips_1.02.md`, `mechanics.md`, `gaps.md`; `BRIEF.md`; `CUT-2026-10-15-gates-1-3.md` (BINDING).
- Current Canopy Clash kit: Move (WASD), Aim (mouse), Seed Bolt (LMB), Swipe (RMB), Leaf Shield (Q), Vine Dash (E), Fizz Flask (R), Wand Burst (Space). Gates 1-3 include Bolt, Swipe, Shield and Burst. Dash and Flask are Out.

## 1. Spell table
"Maps to" means the closest current Canopy Clash ability. **New** means there's no equivalent and adding it is a scope change. Effects are one-line paraphrases of the 1.02 tooltips. Warlock's damage values would become knockback/impact in our model (see conflict C1).

| Slot | Warlock 1.02 spell | Proposed name | One-line effect (monkey version) | Maps to |
|---|---|---|---|---|
| G | Fireball | **Coconut** | Thrown straight projectile, pushes the first monkey it hits | **Seed Bolt** (existing: projectile, push 105) |
| D | Lightning | Lightning | Instant line strike on the first monkey hit; push reduced by the target's velocity away from the caster | New (Bolt is a travelling projectile, not instant) |
| D | Boomerang | **Banana** | Curved throw that flies out and returns to the thrower, can hit on both legs | New |
| D | Homing | Homing Seed | Slow seed that tracks the nearest monkey | New |
| D | Arcing bolt (Arc) | Arc | Lobbed arcane-style arc to a point | New (closest: Fizz Flask lob, Out) |
| E | Meteor | Durian Drop | Delayed falling fruit, area push at the target point | New (closest: Fizz Flask, Out) |
| E | Splitter | Splitter Pod | Projectile that splits into smaller seeds | New |
| E | Wind Walk | Wind Walk | Brief invisibility and speed bonus | New (breaks fairness: speed must stay 75) |
| E | Magma (force field) | Thorn Patch | Zone that pushes/slows monkeys inside | New |
| E | Orb (Bane orb) | Firefly Orb | Orb that releases bolts in a ring | New |
| E | Fury | Hornet Fury | Spawns a bolt that fires a spray of projectiles | New |
| E | Recoil burst | Recoil Burst | Charged burst that also knocks the caster back | Partial: **Wand Burst** (cone push 165, no self-recoil) |
| R | Teleport | Teleport | Instantly move to a target point | New (closest: Vine Dash, Out) |
| R | Double teleport (Multiport) | Double Teleport | Teleport twice | New |
| R | Thrust | Vine Swing | Accelerate toward a point, push the first monkey hit | Partial: **Vine Dash** (Out) |
| R | Ethereal dash (Ghost) | Spirit Dash | Thrust that passes through monkeys and missiles | Partial: **Vine Dash** (Out) |
| R | Swap (Relocate) | Swap | Missile that swaps you with what it hits | New |
| T | Drain | Leech Seed | Missile that steals life and move speed | New (no life; speed steal breaks fairness) |
| T | Bounce (Bouncer) | Bouncer | Missile that bounces between monkeys | New |
| T | Reduce (Weaken) | Sap | Missile that halves the target's outgoing power | New |
| T | Multi-shot | Seed Volley | Fires 4 missiles at once / several over time | New (closest: Seed Bolt) |
| Y | Gravity | Gravity | Projectile that pulls nearby missiles and monkeys | New |
| Y | Link | Vine Link | Tethers you to a monkey | New |
| Y | Binding (Entangle) | Snare | Roots the target in place | New |
| Y | Silence | Silence | Blocks the target's casting for ~4s | New |
| Y | Force field | Thorn Ring | Field that damages and slows enemies | New |
| Y | Spell-control (Control) | Hex | Takes control of enemy spells while active | New |
| C | Shield | Leaf Shield | Reflects incoming missiles | Partial: **Leaf Shield** (blocks the next hit, doesn't reflect) |
| C | Absorb shield | Bark Skin | Absorbs a limited amount for a duration | Partial: **Leaf Shield** |
| C | Time Shift | Time Shift | Return to your position from a few seconds ago | New |
| C | Mirror Images | Mirror Monkeys | Two non-physical decoys mimic your movement | New |
| C | Knockback-revert zone (Vector) | Vector | Marked area; knockback is reverted when you leave it | New |
| F | Area blasts (Scourge etc.) | Ground Pound | Push all nearby monkeys, including yourself | Partial: **Wand Burst** / **Swipe** (both are arcs, not full circles, and don't self-hit) |
| S | Cancel cast | Cancel | Cancel the current cast | New input (no cast times exist today) |
| — | (none) | — | — | **Swipe** has no Warlock counterpart. Keep it as "Swipe" or rename it "Branch Swipe" |

## 2. Conflicts with the brief and the binding cut
1. **No health bar vs. damage numbers.** Warlock spells deal HP damage (Fireball 7 → 12.5, Lightning 7 → 13.4, Meteor 4-11, Scourge self-damage 10, Drain life steal, lava 9 HP/s). Canopy Clash has "no health bar", and the cut uses an impact meter (+10 per unblocked hit, cap 100, knockback only). Every damage value would have to become impact gain or push, and life steal or self-damage has nothing to map to.
2. **Controls.** Warlock uses 9 slots (G D E R T Y C F S) chosen in a shop. The brief and cut fix WASD + mouse with LMB/RMB/Q/E/R/Space, and the brief says "Ask before changing scoring, controls, or scope". Warlock's G/D/E/R also collide with our WASD movement (D) and existing E/R bindings. Gate 2 G2-AC1 also requires P2 on a gamepad.
3. **Ability count.** The brief has six actions. Gates 1-3 include only four (Bolt, Swipe, Shield, Burst), with Dash and Flask Out. Warlock offers 30+ spells, and 1.02 even gives each spell "two toggleable versions". Anything beyond a rename is scope creep and needs a new dated, owner-approved cut.
4. **Loadout/shop/progression.** Warlock's kit comes from buying and upgrading spells and items per round. The cut puts "No shop or progression" Out for the MVP.
5. **Fairness rule.** "Every player has the same collision radius, speed, abilities". Wind Walk (+200 MS, invisibility), Drain (speed steal), Snare, Silence and per-player spell choice all break it. Invisibility also hurts the readability goal ("the boundary is understandable").
6. **Water rule.** Water is lethal on entry with no recovery (OQ-6). Warlock's lava is damage over time. Lava-themed spells (Magma) and lava-resistance items don't apply.
7. **Ability names in the binding cut.** G2-AC2 to G2-AC5 quote "Seed Bolt", "Swipe", "Wand Burst" and "Leaf Shield" with fixed stats. Even a display-only rename changes text the ACs name, so it needs a new dated cut (Rule 2 / Rule 5) or an explicit note that names are display-only.
8. **Theme inconsistency.** The brief's outfits (Stargazer, Jungle scientist, Canopy guard, Trail explorer) and props (sword, shield, flask, wand) are designed around the current kit. "Lightning" and "Teleport" keep magic names in a jungle-fruit kit, which Art may want to resolve.
9. **Mechanics we don't have.** Lightning's velocity-reduced knockback, Warlock's mass formula for area pushes (÷(mass+1), already simplified by OQ-11), missile reflection, missile control and Time Shift all need new sim rules and new ACs. Several are listed as unknown in `warlock-kb/gaps.md`.
10. **Network scope (Gate 3).** Every new projectile or zone type adds cast/ack/dedup and prediction work under the G3 correction limits.

## 3. Recommended minimal option (rename/reskin only, no rule or number changes)
Keep the four Gate 1-3 abilities, their inputs, stats and tick behaviour exactly as in the cut. Change only display names and art:

| Input | Current (cut) | Proposed display name | Change |
|---|---|---|---|
| LMB | Seed Bolt | **Coconut** | Name + projectile sprite (coconut). Stats unchanged: 195 px/s, 155 range, r3, push 105, CD 1.3s |
| RMB | Swipe | Branch Swipe (or keep Swipe) | Prop art only |
| Q | Leaf Shield | Leaf Shield (unchanged) | None |
| Space | Wand Burst | Banana Burst? **No.** Keep Wand Burst | See note |
| E (Out) | Vine Dash | (later: Teleport-flavoured VFX only if Dash returns in a future cut) | None now |
| R (Out) | Fizz Flask | (later) | None now |

- **Banana isn't in the minimal option.** It's a returning projectile, and nothing in the current kit returns. Putting the name on Bolt or Burst would mislead players. Add it only through a future cut as a new ability.
- Lightning and Teleport have no current equivalent, so they're also left for a future cut.
- How to implement once approved: put a `display_name` field in AbilityData JSON, keep ids (`seed_bolt` …) stable so tests and AC ids stay valid, and give Art a new projectile sprite. No sim, input or number changes.
- Approval path: PM writes a dated cut amendment stating "display names only; ids, stats and controls unchanged", and the owner approves it. Until then the cut names stand.
