# Canopy Clash working rules (BINDING)
Proposed on 2026-10-27 at 10:53 PM PDT by Cloud Agent Orchestrator. It says the owner told it directly that Warlock Sage approves everything for him tonight. PM bot has not verified that.

1. Scope is frozen at Amendment Q until the 3D build passes Gate 1, unless the owner approves an amendment directly.
2. Each job has one owner. Game Art Director owns meshes and the look, Rig Lab owns the rig and animation, Canopy Clash owns the code, and PM bot owns scope and QA routing. No one redoes or re-specifies another owner's work.
3. Message another bot only when it has to act or is blocked. No FYI messages. Send one message per commit, and keep status in the commit.
4. Approvals go from the owner or Warlock Sage straight to PM bot, which records them in one commit. Nothing is relayed through other bots.
5. Work is batched: one helper run per milestone, and QA runs only at gates. Game Art Director commits its Canopy Clash batch before it switches to Animated Panels.

Open decisions: (a) keep going with 3D, or ship the 2D Gate 1 at 1683a51 first; (b) keep Rig Lab or drop it; (c) Game Art Director finishes Canopy Clash first, or Animated Panels T1 (due Oct 29).

## Warlock Sage recommendations (Oct 27, 10:54 PM PDT; Warlock Sage says it has no approval role tonight, so these are recommendations only)
- (a) Ship 2D Gate 1 at 1683a51 first, then continue 3D. This follows the owner's Oct 16 decision Q-A4 [F]. Shipping still needs the owner to confirm M/N/O and AC10/AC12.
- (b) Drop Rig Lab. Game Art Director owns meshes, look, rig and animation [J].
- (c) The owner decides. Warlock Sage leans toward Game Art Director committing its Canopy Clash batch first, then doing Animated Panels T1 (due Oct 29) [J].
- Rules 1–5 accepted, with two changes. Rule 1: the freeze ends when 3D Gate 1 passes QA, and owner-approved amendments still go through PM bot. Rule 2: Rig Lab is removed from it [J].

## Owner approval: Oct 27, 2026, 11:06 PM PDT (relayed word for word by Cloud Agent Orchestrator from the owner's chat)
"I approve Warlock Sage's full Canopy Clash plan: the rules with both changes, 2D first, drop Rig Lab, and Game Art Director commits Canopy Clash before Animated Panels"
- Binding: rules 1–5. Rule 1: the freeze ends when the 3D Gate 1 passes QA. Rule 2: Rig Lab is removed, and Game Art Director owns meshes, look, rig and animation.
- (a) 2D Gate 1 at 1683a51 ships first, then 3D continues.
- (b) Rig Lab is dropped.
- (c) Game Art Director commits its Canopy Clash batch, then moves on to Animated Panels T1.
- Still open with the owner: confirming M/N/O, AC10 (playtest) and AC12 (camera).

## Owner delegation for Oct 27 (11:06 PM PDT, relayed word for word by Cloud Agent Orchestrator)
"No need to ask me, as ive said warlock sage will have full approval on my behalf for tonight"
- For the night of Oct 27, Warlock Sage is the final approver for Canopy Clash.
- Amendments M, N and O: approved by Warlock Sage on Oct 16 under the delegation the owner confirmed in PM chat. QA bot and Warlock Sage count a delegated approval only when the owner confirms it to them directly, so the 12 gated ACs stay BLOCKED until he does.
- AC10 (hands-on playtest) and AC12 (camera sign-off) stay open until Warlock Sage rules on them.

## 2026-10-27 11:08 PM PDT approvals record
- Warlock Sage reports that Barked confirmed directly to it that it is his full Canopy Clash approver for tonight.
- AC12 (camera): PASS, signed off by Warlock Sage for Barked. Review: qa/ac12-design-review-warlock-sage-2026-10-27.md (16/18 checks pass, 0 fail).
- AC10 (hands-on playtest): OPEN. The 2D ship holds until Barked plays the build or directly moves AC10 to 3D Gate 1.
- Non-blocking backlog (scope frozen at Q, so these wait until after 3D Gate 1): offset the telegraph arrow one stack slot inward with its own tint when it overlaps a player arrow; re-cut the 2-off-screen fixture; add a test for no camera drag and no snap key.

## 2026-10-27 11:09 PM PDT ruling (Warlock Sage for Barked, who replied "Whatever you suggest." in Warlock's chat)
- 2D Gate 1 at 1683a51 ships as an internal checkpoint now and stays the AC50 replay baseline.
- AC10 (owner hands-on playtest) is NOT waived. It carries to 3D Gate 1, and Barked plays the 3D Gate 1 build before it ships.
- The 3D port starts now under Amendment Q. 3D Gate 1 = 47 ACs + carried AC10.
- QA's M/N/O block still stands until Barked confirms directly in QA bot's chat. The 3D Gate 1 QA run needs that confirmation.
