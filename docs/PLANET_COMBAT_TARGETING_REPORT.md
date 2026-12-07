# Planet Combat Targeting: Old vs Data-Driven

## Executive summary

The data-driven targeting system is not currently a behavioural equivalent of the old hardcoded system. The target orders are substantially different, several old predicates are missing, and some new targets have no matching combat-resolution branch. The largest regressions are:

1. Tau no longer attacks at all when it owns the planet. The old code had a separate owner branch; the ported caller still skips Tau when `current_owner == eFACTION.TAU`, and the new matrix has no owner-aware replacement.
2. Heretics and Chaos no longer consider Orks. Their new first target is the player, followed by the largest of Ecclesiarchy/Eldar/Tau/Imperium, then Tyranids. The old system compared Ork, Tau, Guard, PDF and Sisters strength directly and only fell back to the player. Note that the old Ork target string was `"orks"` while combat resolution compared `"ork"`, so old Heretic/Chaos attacks on Orks were dead ends anyway.
3. Orks changed from a mostly random target picker to a deterministic priority list that puts Imperium first and the player second.
4. Tyranids and Necrons now include the player in the random pool. The old system used the player only as a fallback after the random pick missed. Their Imperium default logic is also gone.
5. Several new targets cannot be resolved. Eldar, Mechanicus, and (for some attackers) Tyranids are returned by the matrices, but the combat resolution has no branch for them. The attacker effectively wastes its action.
6. PDF is not a first-class target in the data model. Only Sisters have an `attack_pdf` rule, and the rule does not reproduce the old player-owned-PDF war check.

Recommendation: do not accept the current target priorities as a low-risk replacement. Keep the data-driven design, but extend the schema with owner predicates, weighted/random ordering, strength comparisons, and a distinct PDF target before deleting the old logic. The guard and PDF attack matrices are still hardcoded in `PlanetData` and were only enum-converted, not migrated.

## Scope and method

Compared:

- Old hardcoded targeting: `scripts/scr_enemy_ai_a/scr_enemy_ai_a.gml` immediately before commit `f8e5bdfc6` (the file that was split into `PlanetCombatTurnEnd.gml`).
- New targeting: `scripts/PlanetCombatTurnEnd/PlanetCombatTurnEnd.gml`.
- Supporting data: `scripts/scr_PlanetData/scr_PlanetData.gml`, especially `update_planet_forces`, `largest_force`, `guard_attack_matrix`, and `pdf_attack_matrix`.
- Faction enum: `scripts/enums/enums.gml`.

The comparison is about target selection. Damage formulas and the individual combat rolls were not re-balanced.

## Old hardcoded system

The old code was a sequence of per-faction `if` blocks. In every block later assignments overwrite earlier ones, so the effective priority is the reverse of the textual order in many cases.

### Sisters (Ecclesiarchy)

- If the player has forces and Ecclesiarchy status is `"War"`, target the player and skip the rest of the block.
- Otherwise the effective priority was:
  `Chaos > Heretics > PDF > Necrons > Orks > Tau`.
- PDF required `p_pdf > 0` and either:
  - the planet owner was Tau, or
  - the planet owner was the player and Ecclesiarchy was at war.
- Sisters did not target Tyranids or Eldar. The `tyranids` check in the old block was dead code because nothing set `sisters_attack` to `"tyranids"`.

### Orks

- If no Heretics, Tau or Eldar were present, the default target was `"imp"`; if guardsmen were present this became Guard, otherwise the later mapping could make it PDF.
- A random roll `choose(1, 2, 3, 4, 5)` then selected:
  - 2: Tau if present
  - 3: Heretics if present
  - 4: Chaos if present
  - 5: Sisters if present
  - 1 or a roll that hit an absent faction: the default Imperium target, if any
- If nothing was selected, the player was used as a fallback.
- Orks did not target Eldar in the old system. With all four optional factions present the old target was effectively 20 percent Imperium and 20 percent each of Tau/Heretics/Chaos/Sisters.

### Heretics and Chaos

Both blocks were identical apart from the attack variable. The effective priority was:

1. Imperium if `guard_score > tau` and `guard_score > orks`.
2. Sisters if `sisters > tau`, `sisters > orks`, and `sisters > pdf`.
3. Orks if `orks > tau`, `orks > guard`, and `orks > pdf`.
4. Imperium if no Orks and no Tau were present.
5. Player if the player had forces.
6. No target.

Their `"imp"` target was later mapped to Guard or PDF by `default_imperium_attack`. They did not target Tyranids, Eldar, Necrons or each other. When they did select Orks, they assigned `"orks"`, but combat resolution compared `"ork"`, so the attack never resolved. The new matrix drops Orks entirely, so the old dead end simply disappears rather than being fixed in place.

### Tau

Tau had two complete branches.

Not owner:

1. Orks if `orks >= 4`.
2. Chaos if `chaos >= 4`.
3. Heretics if `heretics >= 4`.
4. Chaos if `chaos >= 3` and `orks <= 2`.
5. Heretics if `heretics >= 3` and `orks <= 2`.
6. Orks if any Orks were present.
7. Chaos if any Chaos was present.
8. Heretics if any Heretics were present.
9. Imperium if `guard_score > 0`.
10. Sisters if still empty.
11. Player if still empty and Tau was at war with the player.

Owner:

1. Orks if `orks >= 4`.
2. Chaos if `chaos >= 4`.
3. Heretics if `heretics >= 4`.
4. Imperium if `guard_score > 0` (base-order effect).
5. Orks if any Orks were present.
6. Heretics if any Heretics were present.
7. Sisters if still empty.
8. Player if still empty and Tau was at war with the player.

Tau did not target Tyranids, Necrons or Eldar in either branch.

### Tyranids

- The whole block only ran when `p_tyranids >= 4` or `guard_attack == "tyranids"`.
- Default `"imp"` if no Heretics, Tau, Eldar or Orks were present.
- Random `choose(1, 2, 3, 4, 5, 6)`:
  - 1: keep the default Imperium target
  - 2: Tau if present
  - 3: Heretics if present
  - 4: Orks if present
  - 5: Chaos if present
  - 6: Sisters if present
- Player only as a fallback when nothing was selected.
- The Ork branch assigned the string `"orks"`, but combat resolution compared `"ork"`, so the old Tyranid attack on Orks never resolved. The enum migration fixes this accidentally.

### Necrons

- Ran whenever `p_necrons > 0`.
- Default `"imp"` if no Heretics, Tau, Eldar, Orks or Chaos were present.
- Same random pool and fallback rules as Tyranids.
- Same `"orks"` versus `"ork"` bug.

### Guard and PDF

`guard_attack_matrix` and `pdf_attack_matrix` stayed hardcoded in `PlanetData`. The data-driven system only replaces the seven faction AI blocks, not the Guard or PDF target pickers.

## New data-driven system

The matrix is a static array indexed by `eFACTION`, populated in the `PlanetCombatTurnEndMatrix` constructor. Each faction entry has a `target_order` array. Entries can be:

- a bare `eFACTION.*` value;
- `{ faction: eFACTION.*, conditions: { ... } }`;
- `{ select: "largest" | "random", set: [eFACTION.*, ...] }`.

Supported conditions:

- `player_war`: compares `obj_controller.faction_status[current_faction]` with `"War"`.
- `planet_owned`: compares `planet_data.current_owner` with `current_faction`.

Sisters also have a special `attack_pdf` rule: after a specified order entry, if the planet owner is in the `when` list, the target becomes `eCOMBAT_TARGET.PDF`. Guard and PDF are represented by a separate enum, `eCOMBAT_TARGET`, with negative values so they cannot be confused with faction IDs.

Bare factions and conditional factions must have `planet_forces[faction] > 0`. `largest` returns the faction with the highest current `planet_forces` value. `random` shuffles the candidate set and returns the first candidate with forces.

## Faction-by-faction comparison

### Sisters

Old priority:

`Player (if at war) > Chaos > Heretics > PDF > Necrons > Orks > Tau`

New priority:

`Player (if at war and Sisters do not own the planet) > Tyranids > Chaos > Heretics > Necrons > PDF > Orks > Tau`

Differences:

- Tyranids were added above Chaos. Old Sisters never targeted Tyranids.
- PDF moved below Necrons. Old PDF outranked Necrons, Orks and Tau.
- The player condition now also requires that Sisters do not own the planet. Old Sisters targeted the player whenever the player was present and Ecclesiarchy was at war.
- PDF no longer has the player-owned war check. The new rule triggers for a player-owned planet even when Ecclesiarchy is not at war.
- The player entry now has an explicit force-presence check. This is correct but is a behaviour change from the broken data version, not from the old system.
- Sisters still gain no Eldar target. This matches the old behaviour.

Impact: moderate. Sisters will now spend their action on Tyranids instead of Chaos or PDF in some systems, and can lose the player target when they own the planet.

### Orks

Old:

- Default Imperium only when no Heretics, Tau or Eldar.
- Random choice among Tau, Heretics, Chaos and Sisters.
- Player fallback.

New deterministic order:

`Imperium > Player > Ecclesiarchy > Chaos > Heretics > Eldar > Tau`

Differences:

- The player moved from fallback to second priority. Any planet with player forces and no Imperial forces will now make Orks target the player and skip automated combat.
- Imperium is always first if it has forces. The old system only selected Imperium by default when Heretics, Tau and Eldar were absent; it could retain Imperium on a roll of 1 or when the rolled faction was absent.
- Randomness is gone. Old Chaos and Sisters had equal random weight; new Sisters outrank Chaos and Chaos outranks Heretics.
- Eldar were added. Old Orks explicitly did not target Eldar. Combat has no Ork-versus-Eldar resolution branch, so this can waste an attack.
- Tau moved from a 20 percent random option to last priority.

Impact: high. Ork behaviour changes from a mixed random raider to a deterministic Imperium-first attacker, with a strong new preference for the player.

### Heretics and Chaos

Old effective priority:

1. Imperium if Guard is stronger than Tau and Orks.
2. Sisters if Sisters are stronger than Tau, Orks and PDF.
3. Orks if Orks are stronger than Tau, Guard and PDF.
4. Imperium if no Orks and no Tau.
5. Player fallback.

New priority:

`Player > largest(Sisters, Eldar, Tau, Imperium) > Tyranids`

Differences:

- Orks are no longer considered at all. Old Heretics and Chaos did consider Orks, but their `"orks"` target string did not match the combat resolution's `"ork"` check, so those attacks were already wasted. The new system replaces that dead end with the player or another target.
- The player moved from fallback to first priority.
- Eldar and Tyranids were added. Both are new targets, and only the Tyranid branch exists for Sisters; Heretic/Chaos combat has no Tyranid or Eldar resolution branch.
- Strength comparison is now a single largest-force check over four factions. The old logic used different comparisons per faction and included PDF separately.
- `Imperium` in `largest` uses `planet_forces[eFACTION.IMPERIUM]`. That value only includes the PDF when Imperium owns the planet. Old targeting compared Guard and PDF separately regardless of owner.

Impact: high. Heretics and Chaos will frequently target the player or a non-resolvable Eldar/Tyranid target instead of fighting a resolvable enemy. Their old Ork target was also non-resolvable, so the practical damage regression is concentrated in the player priority and the new Eldar/Tyranid dead ends.

### Tau

Old: two different priority lists, one for owner and one for non-owner.

New order:

`Tyranids > Player (if at war and Tau does not own the planet) > Ecclesiarchy > Imperium > largest(Orks, Chaos, Heretics)`

Differences:

- No owner branch. The caller still has `current_owner != eFACTION.TAU` on the Tau block, so Tau never runs `calc_attack_target` when it owns the planet. The old owner branch is entirely lost.
- Tyranids are now the first target. Old Tau never targeted Tyranids. Tau combat has no Tyranid branch, so any Tyranid presence can make Tau waste its attack every turn.
- The player moved from last fallback to second priority.
- The dynamic strength thresholds (`>= 4`, `>= 3`, `<= 2`) are gone. A `largest` comparison replaces them.
- The old Tau thresholds used `chaos_score`, which was `p_chaos` without deamons. The new `largest` set uses `planet_forces[eFACTION.CHAOS]`, which includes `deamons`. Chaos strength is therefore inflated by the daemon count.
- Sisters moved above Orks, Chaos and Heretics.
- Imperium is a fixed entry instead of a Guard-score check.
- The old owner branch's special preference for Guard when `guard_score > 0` is gone with the branch.

Impact: critical. Tau is effectively disabled on planets it owns and can be disabled on other planets by any Tyranid presence.

### Tyranids

Old:

- Gate: `p_tyranids >= 4` or Guard targets Tyranids.
- Default Imperium when no Heretics, Tau, Eldar or Orks.
- Random among Imperium (keep default), Tau, Heretics, Orks, Chaos, Sisters.
- Player fallback.
- No Eldar, Necrons or Mechanicus.

New:

- Gate: `planet_forces[TYRANIDS] >= 4` or Guard targets Tyranids.
- Random among Ecclesiarchy, Eldar, Tau, Imperium, Orks, Chaos, Heretics, Player, Mechanicus.
- No Imperium default.
- Player is a normal random candidate, not a fallback.
- Mechanicus is filtered out by the force-presence check because `planet_forces[MECHANICUS]` is never populated.
- Eldar can be selected but has no Tyranid combat branch.
- Imperium can be selected, but the attack-resolution branch converts it to Guard/PDF after the branch has already been chosen, so it does not actually deal damage in that turn. This bug existed in the old code too.

Impact: high. The player becomes much more likely to be targeted, the Imperium default is gone, and Eldar selections waste attacks.

### Necrons

Old:

- Gate: `p_necrons > 0`.
- Default Imperium when no Heretics, Tau, Eldar, Orks or Chaos.
- Random pool: same as Tyranids.
- Player fallback.
- No Eldar, Tyranids or Mechanicus.

New: same random pool as Tyranids, including Player, Eldar and Mechanicus.

Differences are the same as Tyranids, except that the Necron default condition also excluded Chaos in the old code. The new system has no default at all.

Impact: high, same pattern as Tyranids.

## Cross-cutting differences

1. Owner awareness is mostly gone. Only the Tau player condition and the Sisters `planet_owned` condition use ownership. The old Tau owner branch and the old Sisters player-owned PDF rule are not represented.
2. Strength comparisons are mostly gone. The old system compared Ork, Tau, Guard, PDF, Sister and Chaos scores directly. The new system uses one `largest` comparison or a fixed order.
3. Randomness is inconsistent. Orks lost randomness. Tyranids and Necrons kept randomness but with a much larger and different candidate set.
4. The player changed from a fallback target to an early target in Orks, Heretics, Chaos and Tau. This changes how often automated combat resolves versus how often a player battle is queued or skipped.
5. Unsupported targets exist. Eldar is present in Ork, Heretic, Chaos, Tyranid and Necron matrices, but only some attackers have an Eldar branch, and most do not. Tyranids are present in Tau, Heretic and Chaos matrices, but those attackers have no Tyranid branch. Mechanicus is present in the Tyranid/Necron random sets and is filtered out by `planet_forces[MECHANICUS] == 0`.
6. PDF is not a first-class data target. Only Sisters have `attack_pdf`. The data model cannot express "target the local PDF" as a general result, so the special case is hardcoded in `pdf_attack_calc`.
7. The Imperium presence value is owner-dependent. `planet_forces[eFACTION.IMPERIUM]` includes PDF only when Imperium owns the planet. The old Guard and PDF scores were independent of ownership. This changes every matrix entry that uses Imperium presence or `largest`.
8. `largest_force` uses strict greater-than and the first list order wins ties. Old comparisons also used strict greater-than, but the list order and candidate sets were different.
9. The old `"orks"` typo meant Heretics, Chaos, Tyranids and Necrons never actually damaged Orks after selecting them. The enum migration fixes the string mismatch globally. Tyranids and Necrons now actually resolve Ork attacks; Heretics and Chaos no longer select Orks at all, so their old dead end disappears. This is a behaviour change that should be intentional.
10. `planet_forces[eFACTION.CHAOS]` includes `deamons`, while the old `chaos_score` used `p_chaos` only. Any new matrix entry that ranks or checks Chaos uses the larger value.

## Implementation defects found during the migration

These were fixed while completing the enum migration:

- Invalid enum names: `eFACTION.ORKS` and `eFACTION.SISTERS` do not exist. Replaced with `eFACTION.ORK` and `eFACTION.ECCLESIARCHY` everywhere in the repo.
- Missing commas and missing brackets in the targeting struct literals.
- `tau_targeting` was a struct literal without a `target_order` key, so `calc_attack_target` would read `undefined`.
- `planet_data = _p_data` missing a semicolon.
- `static calc_attack_target(_faction) {` and `static pdf_attack_calc(_matrix) {` were not valid GML method declarations. Converted to `static name = function(...) { ... };`.
- `function planet_end_turn_combat` was missing `()` and the opening brace.
- `new PlanetCombatTurnEndMatrix()` was not given the PlanetData instance. It is now `new PlanetCombatTurnEndMatrix(self)`.
- `planet_data.forces` was the wrong field; the field is `planet_forces`.
- `planet_Data` casing and `conditions` versus `_conditions` typos in `validate_conditions`.
- `largest` assigned `eFACTION.NONE` instead of the result of `largest_force`.
- `random` had an unconditional `break` after the first candidate, so it only ever checked one shuffled faction.
- Conditions were effectively OR-like and could return true as soon as one condition passed. They are now AND semantics, which is what the data shape implies.
- Conditional `{ faction: ... }` entries did not require the target to have forces. They now do.
- `attack_pdf` returned the planet owner faction instead of a PDF target. It now returns `eCOMBAT_TARGET.PDF`.
- The Tyranid caller gate was `planet_forces[TYRANIDS] >= 0` (always true) and the resolution gate was `tyranids_score > 4`. Both now use the old `>= 4` threshold.
- `set_guardsemen` typo, missing parenthesis in an `edit_guardsmen` call, and the sign of that edit.
- The port still used `p_*` arrays and `_run` from the old obj_star scope. It now uses PlanetData fields (`planet_forces`, `guardsmen`, `pdf`, `player_forces`, `population_influences`, `raided_this_turn`, `chaos_forces`, `planet`) and setters (`set_new_owner`, `set_pdf`, `set_guardsmen`, `edit_forces`, `alter_influence`).
- `scr_enemy_ai_a` called `get_planet_data(run)` and `with (planet_data)`, neither of which was valid. It now uses `_run` and `_planet_data`.
- Several `name` values inside strings were function references rather than calls. They are now `name()`.
- `visited` and `owner` were obj_star variables. They are now `system.visited` and `current_owner`.
- Necron attacks against Heretics decremented `after_combat_chaos` instead of `after_combat_traitor`.
- `who_cleansed == "tau"` compared against the wrong case.

## Decision options

| Option | What it means | Pros | Cons | Verdict |
| --- | --- | --- | --- | --- |
| A. Extend the data schema | Add owner-aware orders, strength predicates, weighted random priorities and a first-class PDF target, then port the matrices to the new schema | Keeps the data-driven design, can reach parity, removes hardcoded faction blocks | More schema code, needs validation that every target has a combat branch | Recommended |
| B. Keep the old hardcoded targeting for now | Restore the old per-faction blocks until the data schema is capable enough | No behaviour regression, low risk | Two targeting systems coexist, the data system cannot replace the old one yet | Acceptable temporary fallback |
| C. Accept the new priorities as a redesign | Keep the matrices as written and fix only crashes and unsupported targets | Simplest code | Tau is disabled on owned planets, several targets waste attacks, the player becomes an early target in four factions | Not recommended without design sign-off |

If option A is taken, the Tau owner branch, the unsupported Eldar/Mechanicus/Tyranid targets, and the player-priority change should be resolved first. If those changes are not ready, option B is safer than shipping the current targeting as a silent replacement.

## Remaining gaps and recommended next steps

If the goal is parity with the old targeting, the data schema needs at least:

1. Owner-aware target orders, or two target orders per faction (owner and non-owner). Tau needs this immediately.
2. A distinct PDF target type and a way to express the player-owned PDF war condition.
3. Strength predicates, for example `stronger_than` / `weakest_of` / weighted priorities, instead of only `largest`.
4. A way to express the old random fallback structure for Orks, Tyranids and Necrons.
5. A validation step that checks every faction returned by a matrix has a matching combat-resolution branch. Alternatively, remove unsupported factions from the matrices.
6. A decision on whether the player is a fallback target or an early target. The current matrices make the player early in four factions.
7. A decision on the `eFACTION.IMPERIUM` force value. If it is meant to represent Guard plus PDF, `update_planet_forces` should do that independently of ownership, or the targeting schema should use `guardsmen` and `pdf` separately.
8. A fix for the Tyranid Imperium branch so that converting `eFACTION.IMPERIUM` to Guard/PDF actually executes the Guard/PDF damage branch in the same turn. Necrons already translate Imperium before the attack chain; Tyranids still convert inside their own branch after the chain has selected it.

If the goal is acceptable regression rather than parity, the minimum blockers are:

- Restore a Tau owner branch.
- Remove or implement Eldar, Mechanicus and cross-faction Tyranid targets.
- Decide whether the new player priority is intended.
- Verify that Heretics and Chaos intentionally ignore Orks.

## Verification performed

- Repository-wide search confirms there are no remaining `eFACTION.ORKS` or `eFACTION.SISTERS` references.
- All `eFACTION.*` names used in the changed files resolve to members of the `eFACTION` enum.
- Faction target string comparisons in `PlanetCombatTurnEnd.gml` and the Guard/PDF matrices have been replaced with enum comparisons.
- Bracket, parenthesis and quote balance checks pass for the changed GML files.
- All changed files and this report are 7-bit ASCII.

A GameMaker build or runtime pass was not available in this environment, so the behavioural notes are based on source comparison rather than an in-game test.

The enum migration itself is complete. The remaining differences are design and behavioural choices, not missing enum references.
