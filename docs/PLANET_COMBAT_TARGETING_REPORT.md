# Planet Combat Targeting: Old vs Data-Driven

## Executive summary

The targeting matrices have been updated with the requested priorities. The data system now supports an `owner` selector and a shared "player hides behind friendly PDF" rule. The remaining differences from the old hardcoded system are mostly deliberate priority changes, plus a few unresolved resolution gaps.

The current notable behaviour:

1. Sisters target Chaos before Tyranids, and only target the player when Sisters own the planet. Friendly PDF still takes the hit instead of the player.
2. Orks pick randomly from every non-player faction and use the player only as the final fallback. Friendly PDF takes the hit instead of the player.
3. Heretics put Imperium first outside the largest set, include Orks in the largest set, and put the player last. Chaos keeps the player first and ignores PDF cover.
4. Tau no longer has the `current_owner != eFACTION.TAU` gate. The old Guard-score check is represented by the `IMPERIUM` presence entry, with PDF only contributing to Imperium forces when Imperium owns the planet.
5. Tyranids now act from force level 3 instead of 4.
6. `{ select: "owner" }` can now be placed anywhere in a `target_order` and resolves to the current planet owner when that faction has forces.

Remaining gaps are listed later. The most important are targets with no combat-resolution branch (Eldar, Mechanicus, and Tyranids for some attackers), the Tyranid Imperium branch that converts to Guard/PDF after the attack chain has already selected the branch, and the fact that Tau still does not target the player on a Tau-owned planet because its player condition requires `planet_owned: false`.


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

Their `"imp"` target was later mapped to Guard or PDF by `default_imperium_attack`. They did not target Tyranids, Eldar, Necrons or each other. When they did select Orks, they assigned `"orks"`, but combat resolution compared `"ork"`, so the attack never resolved. The new matrix includes Orks in the largest set and the enum fix means those attacks now resolve.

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
- The Ork branch assigned the string `"orks"`, but combat resolution compared `"ork"`, so the old Tyranid attack on Orks never resolved. The enum migration fixes this.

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
- `{ select: "largest" | "random" | "owner", set: [eFACTION.*, ...] }`.

Supported conditions:

- `player_war`: compares `obj_controller.faction_status[_faction]` with `"War"` for the attacking faction.
- `planet_owned`: compares `planet_data.current_owner` with the attacking faction.

`select: "owner"` resolves to `planet_data.current_owner` when that owner has forces. It can be placed anywhere in a `target_order`, for example before a largest-force selector or after a random selector.

Sisters also have a special `attack_pdf` rule: after a specified order entry, if the planet owner is in the `when` list, the target becomes `eCOMBAT_TARGET.PDF`. Guard and PDF are represented by a separate enum, `eCOMBAT_TARGET`, with negative values so they cannot be confused with faction IDs.

Bare factions and conditional factions must have `planet_forces[faction] > 0`. `largest` returns the faction with the highest current `planet_forces` value. `random` shuffles the candidate set and returns the first candidate with forces.

After the ordered selection completes, a player target is replaced with `eCOMBAT_TARGET.PDF` when the player has a friendly PDF, as reported by `pdf_will_support_player()`. Chaos is exempt and always keeps the player target. This cover rule applies to every attacker, including targets produced by `owner`, `random` and the final player fallback.

## Faction-by-faction comparison

### Sisters

Old priority:

`Player (if at war) > Chaos > Heretics > PDF > Necrons > Orks > Tau`

New priority:

`Player (if at war and Sisters own the planet, no friendly PDF) > Chaos > Tyranids > Heretics > Necrons > PDF > Orks > Tau`

Differences:

- Chaos is now above Tyranids. The old order had Chaos above Heretics and no Tyranid target at all.
- The player condition is inverted: Sisters now target the player only when Sisters own the planet. Old Sisters targeted the player whenever the player was present and Ecclesiarchy was at war.
- A friendly PDF now takes the player's place. The player is targeted only if `pdf_will_support_player()` is false.
- Tyranids remain a target and now sit below Chaos. Old Sisters never targeted Tyranids.
- PDF still sits below Necrons. Old PDF outranked Necrons, Orks and Tau.
- PDF no longer has the player-owned war check. The rule triggers for a player-owned or Tau-owned planet when the PDF exists.
- The player entry still has an explicit force-presence check.
- Sisters still gain no Eldar target. This matches the old behaviour.

Impact: moderate. The player is now safer from Sisters unless Sisters own the planet or the PDF cannot support the player. Sisters will still choose Chaos before Tyranids.

### Orks

Old:

- Default Imperium only when no Heretics, Tau or Eldar.
- Random choice among Tau, Heretics, Chaos and Sisters.
- Player fallback.

New order:

`random(Imperium, Ecclesiarchy, Chaos, Heretics, Eldar, Tau) > Player (no friendly PDF)`


Differences:

- The player moved from fallback to last priority. Orks only target the player when no other listed faction has forces.
- Every non-player choice is now random. The old system used a default Imperium target plus a random choice over four factions.
- Imperium is no longer an automatic first pick; it is one of the random candidates.
- Eldar are included in the random set. Old Orks explicitly did not target Eldar. Combat has no Ork-versus-Eldar resolution branch, so this can waste an attack.
- Tau is now a normal random candidate instead of a 20 percent random option.
- If the player is the only candidate and a friendly PDF exists, the player is replaced by PDF cover.

Impact: medium to high. Orks are again a random raider, but the candidate pool now includes Imperium and Eldar and no longer has a deterministic Imperium default. The player is safer than in the previous data version because the player is last.

### Heretics and Chaos

Old effective priority:

1. Imperium if Guard is stronger than Tau and Orks.
2. Sisters if Sisters are stronger than Tau, Orks and PDF.
3. Orks if Orks are stronger than Tau, Guard and PDF.
4. Imperium if no Orks and no Tau.
5. Player fallback.

New priority:

Heretics: `Imperium > largest(Sisters, Eldar, Tau, Orks) > Tyranids > Player (no friendly PDF)`

Chaos: `Player > Imperium > largest(Sisters, Eldar, Tau, Orks) > Tyranids`

Differences:

- Imperium is now a fixed entry outside the largest set. For Heretics it is first; for Chaos it is second after the player.
- Orks are back in the priority through the largest set. Old Heretics and Chaos did consider Orks, but their `"orks"` target string did not match the combat resolution's `"ork"` check. The enum fix means a new Ork target now resolves correctly.
- The player is last for Heretics and first for Chaos. Old behaviour used the player as a fallback for both.
- Chaos ignores PDF cover and always keeps the player target. Heretics replace a player target with PDF cover when a friendly PDF supports the player.
- Eldar and Tyranids remain new targets. Heretic/Chaos combat has no Tyranid or Eldar resolution branch.
- Strength comparison is still a single largest-force check, now over Sisters, Eldar, Tau and Orks. The old logic used different comparisons per faction and included PDF separately.

Impact: moderate to high. The Imperium-first/Imperium-second structure is deliberate and more predictable. Heretics can now target Orks ahead of Tyranids and the player when Orks are the largest of the set; Chaos is the only faction that reliably hunts the player through PDF cover.

### Tau

Old: two different priority lists, one for owner and one for non-owner.

New order:

`Tyranids > Player (if at war and Tau does not own the planet) > Ecclesiarchy > Imperium > largest(Orks, Chaos, Heretics)`

Differences:

- The `current_owner != eFACTION.TAU` caller gate is gone. Tau now runs `calc_attack_target` on planets it owns.
- The player condition still requires `planet_owned: false`, so Tau does not target the player on a Tau-owned planet. The old owner branch could use the player as a final fallback when Tau was at war.
- Tyranids are still the first target. Old Tau never targeted Tyranids. Tau combat has no Tyranid branch, so any Tyranid presence can make Tau waste its attack.
- The player is second on non-owned planets. A friendly PDF replaces the player there.
- The dynamic strength thresholds (`>= 4`, `>= 3`, `<= 2`) are gone. A `largest` comparison replaces them.
- The old Tau thresholds used `chaos_score`, which was `p_chaos` without deamons. The new `largest` set uses `planet_forces[eFACTION.CHAOS]`, which includes `deamons`. Chaos strength is therefore inflated by the daemon count.
- Sisters moved above Orks, Chaos and Heretics.
- Imperium is a fixed presence entry instead of a Guard-score check. `planet_forces[eFACTION.IMPERIUM]` includes PDF only when Imperium owns the planet, which is the intended replacement for the old Guard-score condition.
- The old owner branch's special preference for Guard when `guard_score > 0` is no longer a separate check; it is represented by the Imperium presence entry.

Impact: high. Tau is no longer disabled on owned planets, but it still cannot target the player there, and Tyranid selections still waste attacks because Tau has no Tyranid branch.

### Tyranids

Old:

- Gate: `p_tyranids >= 4` or Guard targets Tyranids.
- Default Imperium when no Heretics, Tau, Eldar or Orks.
- Random among Imperium (keep default), Tau, Heretics, Orks, Chaos, Sisters.
- Player fallback.
- No Eldar, Necrons or Mechanicus.

New:

- Gate: `planet_forces[TYRANIDS] >= 3` or Guard targets Tyranids.
- Random among Ecclesiarchy, Eldar, Tau, Imperium, Orks, Chaos, Heretics, Player, Mechanicus.
- No Imperium default.
- Player is a normal random candidate, not a fallback. A friendly PDF replaces the player when selected.
- Mechanicus is filtered out by the force-presence check because `planet_forces[MECHANICUS]` is never populated.
- Eldar can be selected but has no Tyranid combat branch.
- Imperium can be selected, but the attack-resolution branch converts it to Guard/PDF after the branch has already been chosen, so it does not actually deal damage in that turn. This bug existed in the old code too.

Impact: high. Tyranids now start attacking one force level earlier. The player is much more likely to be targeted, though friendly PDF absorbs that target. The Imperium default is gone, and Eldar selections waste attacks.

### Necrons

Old:

- Gate: `p_necrons > 0`.
- Default Imperium when no Heretics, Tau, Eldar, Orks or Chaos.
- Random pool: same as Tyranids.
- Player fallback.
- No Eldar, Tyranids or Mechanicus.

New: same random pool as Tyranids, including Player, Eldar and Mechanicus.

Differences are the same as Tyranids, except that the Necron default condition also excluded Chaos in the old code. The new system has no default at all.

Impact: high, same pattern as Tyranids. The player is in the random pool but friendly PDF cover absorbs the player target when it is selected.

## Requested priority changes applied

- Sisters: Chaos moved above Tyranids. The player condition changed from `planet_owned: false` to `planet_owned: true`.
- Orks: every non-player target is now a `random` selector; the player is the final fallback.
- Heretics: Imperium is a fixed first entry outside the largest set, Orks joined the largest set, and the player moved to the end.
- Chaos: the player stays first, Imperium is a fixed second entry outside the largest set, and Orks joined the largest set.
- Tau: the caller gate `current_owner != eFACTION.TAU` was removed.
- Tyranids: both the target-selection gate and the attack-resolution gate changed from `>= 4` to `>= 3`.
- Data system: added `{ select: "owner" }`, which resolves to the current planet owner when that faction has forces.
- Data system: added the shared player-to-PDF cover rule. Any non-Chaos attacker that selects the player is redirected to `eCOMBAT_TARGET.PDF` when `pdf_will_support_player()` is true.

## Cross-cutting differences

1. Owner awareness is now available through `{ select: "owner" }`, but no matrix currently uses it. Tau's player condition still requires `planet_owned: false`, so Tau does not target the player on a Tau-owned planet even though the caller gate is gone.
2. Strength comparisons are mostly gone. The old system compared Ork, Tau, Guard, PDF, Sister and Chaos scores directly. The new system uses one `largest` comparison or a fixed order.
3. Randomness is now concentrated in Orks, Tyranids and Necrons. Orks randomize every non-player target; Tyranids and Necrons randomize a much larger candidate pool than the old code.
4. Player priority is now faction-specific: last for Orks and Heretics, first for Chaos, second for Tau on non-owned planets, and conditional on Sisters owning the planet. The PDF cover rule adds another layer: the player is replaced by PDF for every attacker except Chaos.
5. Unsupported targets exist. Eldar is present in Ork, Heretic, Chaos, Tyranid and Necron matrices, but only some attackers have an Eldar branch, and most do not. Tyranids are present in Tau, Heretic and Chaos matrices, but those attackers have no Tyranid branch. Mechanicus is present in the Tyranid/Necron random sets and is filtered out by `planet_forces[MECHANICUS] == 0`.
6. PDF is represented by `eCOMBAT_TARGET`, but the data schema only has one explicit PDF rule (`attack_pdf` for Sisters). The general player-to-PDF cover rule is implemented once in `calc_attack_target` rather than through the data.
7. The Imperium presence value is owner-dependent. `planet_forces[eFACTION.IMPERIUM]` includes PDF only when Imperium owns the planet. The old Guard and PDF scores were independent of ownership. This changes every matrix entry that uses Imperium presence or `largest`.
8. `largest_force` uses strict greater-than and the first list order wins ties. Old comparisons also used strict greater-than, but the list order and candidate sets were different.
9. The old `"orks"` typo meant Heretics, Chaos, Tyranids and Necrons never actually damaged Orks after selecting them. The enum migration fixes the string mismatch globally. Tyranids and Necrons now resolve Ork attacks, and Heretics and Chaos now intentionally include Orks in their largest set.
10. `planet_forces[eFACTION.CHAOS]` includes `deamons`, while the old `chaos_score` used `p_chaos` only. The Tau largest set and any future Chaos ranking use the larger value.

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
- The Tyranid caller gate was `planet_forces[TYRANIDS] >= 0` (always true) and the resolution gate was `tyranids_score > 4`. Both are now `>= 3`, as requested.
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
| A. Continue the data-driven design | Use the new `owner` selector, strengthen predicates and fill in the missing combat branches | Keeps one targeting system, now that the requested priorities are encoded | Still needs schema work and target validation | Recommended |
| B. Keep the old hardcoded targeting for now | Restore the old per-faction blocks until the remaining gaps are closed | No behaviour regression, low risk | Two targeting systems coexist, the new priorities would be discarded | Acceptable temporary fallback |
| C. Accept the current matrices as final | Keep the requested priorities and fix only crashes and unsupported targets | Simplest code, matches the latest design requests | Unsupported Eldar/Mechanicus/Tyranid targets waste attacks, Tau cannot target the player on its own planet, Tyranid Imperium attacks do not resolve | Not recommended without accepting those gaps |

If option A is taken, the unsupported targets and the Tyranid Imperium branch should be resolved first. The Tau player condition on owned planets also needs an explicit decision: the caller gate is gone, but the matrix still says `planet_owned: false`.

## Remaining gaps and recommended next steps

If the goal is parity with the old targeting, the data schema and matrices still need:

1. An owner-specific Tau order, or a change to the Tau player condition. `{ select: "owner" }` now exists, but no matrix uses it, and Tau still refuses to target the player when Tau owns the planet.
2. A way to express the old player-owned PDF war condition. `eCOMBAT_TARGET.PDF` exists, but the Sisters `attack_pdf` rule is the only data-level PDF rule.
3. Strength predicates, for example `stronger_than` / `weakest_of` / weighted priorities, instead of only `largest`.
4. A richer random/fallback model for Tyranids and Necrons. Orks now match the requested random structure, but Tyranids and Necrons still have no old-style Imperium default.
5. A validation step that checks every faction returned by a matrix has a matching combat-resolution branch. Alternatively, remove unsupported factions from the matrices.
6. A fix for the Tyranid Imperium branch so that converting `eFACTION.IMPERIUM` to Guard/PDF actually executes the Guard/PDF damage branch in the same turn. Necrons already translate Imperium before the attack chain; Tyranids still convert inside their own branch after the chain has selected it.
7. A decision on the `eFACTION.IMPERIUM` force value. If it is meant to represent Guard plus PDF, `update_planet_forces` should do that independently of ownership, or the targeting schema should use `guardsmen` and `pdf` separately.
8. Confirmation that the PDF cover rule is the intended long-term design. It is currently implemented once in `calc_attack_target` rather than encoded in the matrices, with Chaos as a hardcoded exception.

If the goal is acceptable regression rather than parity, the minimum blockers are:

- Remove or implement Eldar, Mechanicus and cross-faction Tyranid targets.
- Fix the Tyranid Imperium branch.
- Decide whether Tau should ever target the player on a Tau-owned planet.
- Confirm that the player-to-PDF cover rule and the Chaos exception are intended.

## Verification performed

- Repository-wide search confirms there are no remaining `eFACTION.ORKS` or `eFACTION.SISTERS` references.
- All `eFACTION.*` names used in the changed files resolve to members of the `eFACTION` enum.
- Faction target string comparisons in `PlanetCombatTurnEnd.gml` and the Guard/PDF matrices have been replaced with enum comparisons.
- The matrices use only bare `eFACTION.*` values, `{ faction: ... }`, `{ select: "largest" | "random" | "owner" }`, and condition structs.
- The player-to-PDF cover rule is centralized in `calc_attack_target` and explicitly exempts Chaos.
- Bracket, parenthesis and quote balance checks pass for the changed GML files.
- All changed files and this report are 7-bit ASCII.

A GameMaker build or runtime pass was not available in this environment, so the behavioural notes are based on source comparison rather than an in-game test.

The enum migration and the requested priority changes are complete. The remaining differences are design and behavioural choices, not missing enum references.
