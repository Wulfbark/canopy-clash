Decision needed: approve Amendment K (8-monkey roster only, no default monkey; unique character select load screen from Gate 1 with a 3 s start countdown; per-character HP, speed, mass and radius in Gate 1)

# Canopy Clash — Amendment K to PRD Cut "Gates 1-3" (CUT-2026-10-15-gates-1-3.md)
- Date: 2026-10-16
- Status: BINDING. Owner approved 2026-10-16 1:33 AM PT after Warlock Sage sign-off (order J, K, L).
- Depends on: Amendments A-I (BINDING). J (DRAFT, Warlock Sage signed off, awaiting owner; camera centre (320, 180.5) and the G1-AC10 end tick 5073) is assumed approved. K's counts build on I/J (25 / 40 / 25).
- Source: owner override, relayed by Warlock Sage (Game Design Lead), with Warlock Sage's calls. K supersedes I's selection rule ("free pick, duplicates allowed, default Patch"), I's Gate placement (Gate 1 default monkey; select in Gate 3), and I's Gate 1 default-monkey row and YAML. The task called these "I items 9-10"; I doesn't number its items, and PM's reading was confirmed by Warlock Sage (Q-K6).
- Rules 1-6 of the binding cut apply. Unlock order unchanged. Units: 60 ticks = 1s, WU, WU/tick; HP and DP stored in thousandths.

## Owner rules (2026-10-16)
1. The roster is only the 8 monkeys. There is no generic or default monkey in any gate.
2. Character select exists from Gate 1.
3. The select screen shows a short description of each monkey's attributes.

## Warlock Sage calls (2026-10-16)
4. Picks are unique. Once a monkey is taken, it is greyed out for everyone else.
5. Pick timer 20 s (1200 ticks); then a random untaken monkey is assigned.
6. Each card shows name, role, HP and a one-line trait matching the owner roster.
7. Gate 1 applies HP, walk speed, mass and body radius per monkey.
8. Regen (Patch, Tuck), Brutus's Slam, Cinder's multipliers, and Flick's and Sage's spell modifiers arrive in Gate 2 with their abilities.
9. Gate 1 fixtures are rebased on Patch vs Cinder (100 HP, walk 1.25, mass 1.00, r 7). J2's 5073 and the 667-tick water death stay valid for that pair.
10. Selection network sync stays in Gate 3. In Gates 1-2, selection is local: the Gate 1 server is authoritative for the pick list and greying out; reconnect and latency handling wait for Gate 3 (Q-K1).
11. (Owner addition, 2026-10-16) Character select is a load screen shown before Gate 1's arena appears. It shows all 8 monkeys with their cards, and the arena loads behind it.
12. (Warlock Sage) The match starts when every player has locked a pick or the 20 s timer ends. A 3 s (180-tick) countdown then runs on the arena.

## Card texts (from proposals/roster-owner-2026-10-15.md; format "Name, Role, HP: trait")
| # | Card text |
|---|---|
| 1 | Boulder, Heavyweight, 115 HP: slowest; hardest to knock back |
| 2 | Brutus, Bruiser, 115 HP: slightly slow; resists knockback; stronger Slam |
| 3 | Tuck, Monk, 115 HP: slow; resists knockback; heals when unhurt |
| 4 | Kip, Runner, 85 HP: fastest; knocked back the most |
| 5 | Flick, Quickcaster, 85 HP: fast; shorter cooldowns; easily knocked away |
| 6 | Sage, Longcaster, 85 HP: longer spell range; weak knockback resistance |
| 7 | Patch, Survivor, 100 HP: normal speed and knockback; heals over time |
| 8 | Cinder, Powercaster, 100 HP: stronger spells; longer cooldowns |
Card 4 is Warlock Sage's example, verbatim. The card text is shown exactly as written in every gate, with no "from Gate 2" labels, even though the perks only act from Gate 2 (Q-K5).

## Defaults (YAML; replaces I's default_gate1, default_pick and selection)
```yaml
characters:
  roster_only: [boulder, brutus, tuck, kip, flick, sage, patch, cinder]   # no default monkey in any gate
  gate1_stats: [hp, walk, mass, r]                                         # perks inactive until Gate 2
  gate2_adds: [patch_regen, tuck_regen, brutus_slam, cinder_multipliers, flick_cooldowns, sage_ranges]
selection:
  from_gate: 1
  unique: true
  taken: greyed_out_for_others
  timer_ticks: 1200                     # 20 s
  on_timeout: random_untaken
  card: "{name}, {role}, {hp} HP: {trait}"
  authority: gate1_server_pick_list     # reconnect/latency in Gate 3 (Q-K1)
  network_sync_gate: 3
  test_monkey_pick: random_untaken_right_after_human_picks   # Q-K2
  timer_ends_early: all_humans_locked                         # Q-K2
  lock: two_step_highlight_then_lock; grey_out_on: lock; timeout_keeps_untaken_highlight: true   # Q-K10
  select_screen: before_match_only; countdown: every_round_start                              # Q-K11
  screen: load_screen_before_arena      # arena loads behind it
  start_when: all_locked_or_timer_end
  countdown_ticks: 180                  # on the arena; round tick 0 is the first tick after it (Q-K9)
gate1_fixture_pair: [patch, cinder]     # 100 HP, 1.25, 1.00, r 7
```

## Superseded or moved ACs (old → new)
### Removed or moved out of Gates 2-3
- I G3-AC25 (character select, Gate 3: free pick, duplicates, default Patch): REMOVED from Gate 3; replaced by G1-AC30 (unique pick, timer, cards).
- I G2-AC39 (character data): MOVED to Gate 1 as G1-AC26. Perk fields still load, but act only from Gate 2 (G2-AC41 to G2-AC44).
- I G2-AC40 (HP tiers and water death): MOVED to Gate 1 as G1-AC27.
- I G2-AC46 (roster art): MOVED to Gate 1 as G1-AC29.
- I G2-AC45 (per-character hitbox): SPLIT. The water, obstacle and monkey-contact parts move to Gate 1 (G1-AC28). The spell parts (Coconut 2.3 + r, Bananarang 3.6 + r, Lightning ≤ r − 2.3, Slam R_s) stay in G2-AC45. Count unchanged.
- I G2-AC38 (unequal-mass walk push): the unequal-mass and unequal-speed walk-push and drift fixtures move to Gate 1 (G1-AC28), because Gate 1 now has mixed masses. Chains and Slam stay in G2-AC38.
- I G3-AC26 (character sync): ADD: the server is the authority for unique picks across clients (a duplicate request is rejected and the client shows it greyed out), plus the timer and random assignment. Proof addition: fixture/test id plus server and client logs (two clients request Kip on the same tick → the one with the lower player id gets it, the other is rejected; timeout assigns an untaken monkey).

### Default-monkey references (all superseded)
- I roster row "Gate 1 default monkey", I YAML `default_gate1` and `default_pick: patch`, I "Selection: free pick, duplicates allowed. Default is Patch.", and I's Gate placement lines: replaced by the YAML above.
- I's supersede lines that say "Gate 1 unchanged" or "Gate 1 unchanged at r 7" (binding G1-AC4, A G1-AC15, A G1-AC7, C/D G1-AC18 and G1-AC19, H G1-AC24): the per-character rule now applies from Gate 1. The fixtures use Patch vs Cinder.
- I B G3-AC12 note "(unchanged for the default)": now reads "(unchanged for r 7: Patch, Cinder)".
- Binding G1-AC4 (75 WU/s, displacement 75 ±0.01 over 60 ticks): per character, displacement over 60 ticks = 60 × walk ±0.01 (Kip 87, Flick 81, Sage/Patch/Cinder 75, Brutus 69, Tuck 66, Boulder 63). Normalized diagonals unchanged. Proof: fixture/test id (all 8).
- Binding G1-AC11 (one placeholder monkey) and its G1-AC11 Art amendment in A: the monkey clauses are replaced by G1-AC29 (8 roster sprites). The tile, edge and rim clauses are unchanged.
- Binding G2-AC1 (LocalTest auto-spawns 2 monkeys): a fixture assigns Patch (P1) and Cinder (P2) for LocalTest; P3-P4 get random untaken monkeys (Q-K4). The select screen must still work in Gate 2 (G2-AC47).
- A G1-AC7 (water, dist 161 safe / 161.01 in water at r 7): fixture rebased on Patch; per-r cases move into G1-AC28.
- A G1-AC13 (moving test monkey): the moving monkey is one of the 8 (fixtures use Cinder), with that monkey's stats. The scripted path is unchanged.
- A G1-AC15 (100 HP for all): max HP per character from Gate 1 (G1-AC27); no regen in Gate 1 for anyone.
- A G1-AC16 (health bar): unchanged (absolute 60 / 30), shown for 85-115 max HP.
- D G1-AC17 to G1-AC21 (obstacle fixtures at r 7): rebased on Patch and Cinder; the values are unchanged (rock contact 17, tree 13). Per-r contact cases are in G1-AC28.
- H G1-AC24 (min pair distance 14) and G1-AC25 (equal-mass walk push): rebased on Patch vs Cinder; the values are unchanged.
- G G1-AC23 (4-8 player camera fixture): spawns need distinct characters (the 8-player fixture uses all 8), and sprites are the roster sprites.
- A G1-AC10 as amended by J2 (end tick 5073): J is approved first, then K updates it (Q-K3). NEW: the worst-case end tick for 2 idle monkeys at R 168 over all unique pairs is 5312 (88.5 s): Kip + Flick (11.5) or Kip + Sage (12.0) both fit dry at radius 12, enter water at radius 0 (tick 4746), and both 85 HP monkeys reach 0 HP on their 567th water tick, tick 5312, a same-tick draw. Every other pair ends by 5173 at most (a 115 HP monkey wet from tick 4407). Patch vs Cinder ends at 5073 and is the fixture example. Owner playtest sign-off still required. Proof: fixture id plus server log (Kip + Flick → 5312; Patch + Cinder → 5073) plus the owner's playtest sign-off.
- A G2-AC19 (termination, Gate 2, R 156, 2 monkeys, interval 339): the earlier 5073 is corrected (Q-K3). With solid bodies, Patch vs Cinder can't both stay dry at radius 12 (tick 4068). One goes wet there and reaches 0 HP at tick 4734 (78.9 s); this was measured and is the fixture value. The all-pairs worst case is 4973 (82.9 s): Kip + Flick or Kip + Sage stay dry at radius 12, enter water at radius 0 (tick 4407), and both reach 0 HP at tick 4973, a same-tick draw. Every other pair ends by 4834 at most (a 115 HP monkey wet from 4068). Proof: fixture/test id plus log (Patch + Cinder → 4734; Kip + Flick → 4973).

## New and moved ACs (Gate 1)
- G1-AC26 (character data, moved from I G2-AC39): All 8 characters load from character data, not code, with HP, walk, mass and r exactly as in I's roster. Perk fields load but have no effect in Gate 1. Mass outside 0.85-1.5 is rejected. There is no default-monkey record. Proof: fixture/test id (8 records; walk displacement over 60 ticks = 60 × walk ±0.01 for each; 0.84 rejected; no record named default or generic).
- G1-AC27 (HP tiers and water death, moved from I G2-AC40): Each monkey starts each round at its max HP (115 / 100 / 85) and dies on water tick 767 / 667 / 567 from full. There is no regen in Gate 1. Proof: fixture/test id (Boulder 767, Patch 667, Kip 567; Patch and Tuck HP unchanged over 600 idle ticks after damage in Gate 1).
- G1-AC28 (per-character body in Gate 1, from I G2-AC45 and G2-AC38): Water entry at dist + r, rock contact 10 + r, tree 6 + r, monkey contact r1 + r2. Overlap is split by inverse mass. Walk push = 0.5 × w_walker along the normal × min(1, m_walker / m_target), and head-on drift = (m1·w1 − m2·w2)/(m1 + m2). Proof: fixture/test id (Boulder safe at dist 159 and in water at 159.01 at R 168; Kip 162.5 / 162.51; Boulder–rock contact 19, Kip–tree 11.5; Boulder–Kip contact 14.5 with a 2 WU overlap split 1.244 Kip / 0.756 Boulder [inverse mass 1/0.85 vs 1/1.40]; Kip onto a still Boulder → 0.440 WU/tick; Kip head-on with Boulder → 0.106 toward Kip's side; Patch vs Cinder stall).
- G1-AC29 (roster art, moved from I G2-AC46): 8 placeholder roster sprites wired in game, with a ground footprint matching r and idle and run frames (front, back and side views, side mirrored; Q-K7). The full frame set (splash/elimination and the rest) comes in Gate 2 under G2-AC17's art scope. 1px outline, shadow and identity marker, distinguishable in grayscale at 1080p and at 720x405. Proof: screenshot (all 8 in game, color and grayscale) plus commit SHA with asset register entries retagged to G1-AC29.
- G1-AC30 (character select, new): The select screen shows the 8 cards (text exactly as in "Card texts", no labels). Picks are unique, and the Gate 1 server holds the pick list. Picks are two-step: highlight, then lock. A locked monkey is greyed out for everyone else and can't be chosen. The timer is 1200 ticks (20 s) and ends early when every human has locked. At timeout, a still-untaken highlight is kept; otherwise the player gets a random untaken monkey. The Gate 1 moving test monkey gets a random untaken pick right after the human locks. There is no default monkey and no way to skip select. Proof: screenshot (all 8 cards, one greyed out) plus fixture/test id (duplicate lock rejected by the server; highlight doesn't grey out, lock does; timeout at tick 1200 keeps an untaken highlight and otherwise assigns an untaken monkey; test monkey assigned on the human's lock; early end when all humans have locked) plus video/recording.

- G1-AC31 (select load screen): Character select is a load screen shown before the arena appears, with all 8 monkeys and their cards. The arena scene loads behind it, and the arena is never shown before the screen closes. Proof: video/recording (launch → select screen → arena, no arena frame before close) plus a log of arena load-complete time vs screen-close time.
- G1-AC32 (lock and start rule): The match starts when every player has locked a pick, or when the 1200-tick timer ends (unlocked players get a random untaken monkey). It never starts earlier, and never later than the first tick after both conditions are checked. Proof: fixture/test id (both locked at tick 300 → start at 300; one never locks → start at 1200 with a random untaken pick) plus log.
- G1-AC33 (3 s countdown): After the start, a 180-tick (3 s) countdown runs on the visible arena. Monkeys are placed at spawns and can't move or cast, and the shrink, water drain and HP don't change. Round tick 0 is the first tick after the countdown (Q-K9), so the first shrink step is at round tick 339 (2p) and the G1-AC10 end ticks (5312 / 5073) are round ticks. The countdown runs at every round start; the select screen is shown only before the match (Q-K11). Proof: fixture/test id (countdown ticks 0-179 show no movement and no radius change; first step at round tick 339 = 519 ticks after the start) plus video/recording of the countdown.

## New AC (Gate 2)
- G2-AC47 (select screen in Gate 2): the Gate 2 build still shows the select load screen with the same rules as G1-AC30 to G1-AC32 when launched without the LocalTest fixture. The LocalTest fixture assigns Patch and Cinder and skips it. Proof: video/recording (Gate 2 build, select → countdown → arena) plus fixture/test id (LocalTest assigns Patch and Cinder).

## AC counts if approved (based on I/J: 25 / 40 / 25)
- Gate 1: 33 (25 + G1-AC26 to G1-AC33; AC26, AC27 and AC29 are moved, AC28 is split or moved, AC30 to AC33 are new).
- Gate 2: 38 (40 − 3: G2-AC39, G2-AC40 and G2-AC46 moved to Gate 1; + G2-AC47; G2-AC45 and G2-AC38 keep their ids with reduced scope).
- Gate 3: 24 (25 − 1: G3-AC25 removed; G3-AC26 extended).
- Total 95 (was 90; net +5: G1-AC30 to G1-AC33 and G2-AC47).

## QA and Art notes
- QA: Gate 1 fixtures must be re-run on Patch vs Cinder. G1-AC26 to G1-AC33 need first-time QA. G1-AC4 and G1-AC11 change.
- Art: ASSET_REGISTER.md lists 8 roster turnaround sheets (d0592d7) tagged G2-AC46. Kip and Sage are first pass; the other six are on pass 2. They are committed but not wired in the game, and they are turnaround sheets only (no idle, run or splash frames). G1-AC29 needs idle and run frames for all 8, the wiring, and a retag to G1-AC29 (Q-K7); the full frame set comes in Gate 2.

## Open questions: all resolved (Warlock Sage sign-off, 2026-10-16 1:11 AM PT)
- Q-K1: Resolved. The Gate 1 server is authoritative for the pick list and greying out; reconnect and latency wait for Gate 3. → G1-AC30, YAML.
- Q-K2: Resolved (yes to both). The test monkey gets a random untaken pick right after the human picks, and the timer ends early when all humans have locked. → G1-AC30, G1-AC32.
- Q-K3: Resolved. G1-AC10 states the all-pairs worst case 5312, with Patch vs Cinder 5073 as the fixture example (J approved first, K then updates J2). G2-AC19 corrected to 4734 for Patch vs Cinder, with an all-pairs worst case of 4973 (PM-computed). → supersede lines.
- Q-K4: Resolved. A fixture assigns Patch and Cinder for LocalTest; the select screen still works in Gate 2. → binding G2-AC1 supersede, G2-AC47.
- Q-K5: Resolved. Perk text is shown as written, no labels. → Card texts, G1-AC30.
- Q-K6: Resolved. PM's reading of "I items 9-10" is correct.
- Q-K7: Resolved. Gate 1 accepts idle and run frames for all 8; the full frame set comes in Gate 2. → G1-AC29, Art notes.
- Q-K8: Resolved as proposed. No Gate 1 knockback fixture uses other masses; unequal cases are in G1-AC28.
- Q-K9: Resolved as proposed. Round tick 0 is the first tick after the 180-tick countdown; everything is frozen during it. → G1-AC33.
- Q-K10: Resolved as proposed. Two-step highlight then lock; grey out on lock; an untaken highlight stands at timeout. → G1-AC30.
- Q-K11: Resolved as proposed. Select only before the match; countdown at every round start. → G1-AC33.
