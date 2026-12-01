# Recurring review findings

What review raised again and again; the count is hand-backs with the finding, of 34 up to 2026-11-12. The implementer
checks its diff against this list before hand-back; the reviewer checks it first. Examples and full lists, same
numbers: `recurring-findings-examples.md`. Read an item's examples when your change touches it. A finding seen in two
or more pull requests gets an item here and there, in the change that fixes it.

1. **A new rule runs on shapes no case pins** (29). One allowlist predicate at the owner: every pinned fact by equality, each cited. Flip one fact at a time, one test each, in a neighbor app run by `tools/neighbor-diff.sh`. A rule over the write log requires the exact write sequence of each pinned cell and a read newer than its newest write.
2. **A shape main answered now refuses or answers differently** (13). Neighbors keep main's result (a neighbor app and Rust tests). A refusal is only as wide as its reason.
3. **Text that does not match the code or CI** (comments 13, PR body or ADR 9). Read comments, PR body and area table against the final diff and the real CI run.
4. **More than one owner** (10). Put a rule at the one site its pin covers. Call the owner. Match by kind or raise site, not text.
5. **New refusals without a Rust test** (10). A Rust test or a corpus case reaches every new refusal.
6. **Assumption registry and probe rows** (registry or row 7, flag lost 5). Each entry clause has a gate line. Flag every pass. Marks survive every copy.
7. **State that outlives its shape** (6). Clear a flag on every move, close, host change and exit. Key values by their run or session.
7a. **A value stamped at a measured landing outlives the landing.** Keep it off the record except while the measured read runs.
8. **Citations** (6). `file:line` in the pinned corpus, same move and kinds. An unpinned probe is an assumption entry.
9. **Caps, budgets and ratchets** (5). Never raise one. Measure a hot-path cost before and after.
10. **Checks run on one major only, or on an old binary** (4). `--baseline-diff` on BC 27, 28 and 29 with the head binary.
11. **The answer says more than the pin** (4). No exact value where only the sign is pinned. No composed error text.
12. **Unknown reach counted as safe** (3). Unknown entries in a reach analysis fail a "nothing else sees this" check.
13. **Microsoft text in fixtures.** Write stand-ins from the pinned behavior. Only signatures may match the source.
14. **A shape the checker now lets compile, followed only to the checker.** Follow it into lowering and run it.
15. **"X members are pinned" while the gate takes the whole type.** Name the measured values and gate on them.
16. **A restore applied because code stopped.** Require the set-back in the stopped routine, or refuse the readers.
17. **A gate inside a trigger, checked by the frame stack only.** Require the starting method, RunTrigger and temporary state.
18. **Session state set by a routine the runner stopped.** Give it the new rule only when the routine returns Ok.
19. **An outside report's shape differs in several facts, and the gate reads one.** Require every differing fact.
20. **Rows the runner does not know have more readers than the test.** Refuse every kind of reader, in one owner.
21. **A mark set on the first read only.** Mark the first reader and every later test. A keeping write is a read.
22. **Code moved to a session of its own.** One predicate names every `Session` field (no `..`). Probe each.
23. **A workflow or action change without the Rust tests that read workflow text.** Grep `crates/al-test-cli/tests/suite/ci_*.rs` for the changed step text; run `cargo test -p al-test-cli --test suite ci_`.
24. **A corpus bump deletes an assumption entry, and its unmeasured shapes keep running.** Every shape the entry listed as assumed beyond or still to measure refuses after the bump, unless the new pin measures it.
25. **A gate compares names, not bodies.** A trigger, procedure, subscriber, codeunit or extension name says nothing about what runs. A gate that compares names also compares the bodies line for line with the pin (`pinned_body.rs`), callees included, or it refuses.
26. **A value kind a new lowering builds reaches every reader of the old kind.** Run it through the readers main used (field, Text[n], Code[n], list, filter, FieldRef, Evaluate, StrSubstNo) against a main binary. A new mid-run refusal is a regression.
27. **A gate reads a state field as "the start of the test".** A field that only some events change also reads "at start" after other events (a commit, a rollback, a set back to the start value). Gate on the pinned moment itself, and name every event that ends it.
28. **A tooling gate that reads a command's empty output as "nothing changed".** Require that the command exits 0 (and that its path is inside the repository) before an empty output relaxes a check. Example: `neighbor-diff.sh` stale-entry note.
29. **A neighbor row picks the entry kind the checker accepts, not the one that names the cause.** A PINNED row's line must pin the shape the test runs. A clean pass that comes from a known gap is no row: drop the test and move it to the gap's issue.
30. **A shared store reader changes its contract for one caller.** Before you change what a `pub` reader of al-data returns, grep every caller (`rg <fn> crates/`). Keep the contract for each, or give the function an explicit per-caller argument. Check again after each merge of main: a merge can add a caller.
31. **A new store cell admits reference kinds at a level where the as-measured walk checks only Records and codeunits.** Check sharing and row I/O for every admitted reference kind (List, Dictionary, RecordRef, FieldRef, KeyRef, TextBuilder) at every depth. A RecordRef or FieldRef copy shares the record buffer, not the handle: count holders of the buffer.
32. **An assumption serves a probe's first observe round, and the corpus later reworked the cells because BC was not stable there.** Read the probe file at corpus master and the corpus's open and closed flake issues for that file before you serve a shape.
33. **A gate reads a shared-buffer fact as a fact of one stream or record.** A buffer that several handles share carries one fact for all of them. Take a per-stream stamp at open and compare against it. Example: the zip Blob pull request (#9316), round 1 H4 and round 2 H1 and H2.
34. **Confounded neighbor or probe cells.** For each stated rule, add a cell where the competing rule predicts a different value. Change one fact per cell. Examples: the Base64 holders probe (corpus #1643) separated end-of-stream from length; the TestPage SetValue probe (corpus #1646) changed two facts at once (Text cells typed 'MN', Code cells 'mn').
35. **A compile rule measured on one compiler, gated on every major.** Gate the rule on the compiler versions the cell ran on. Example: the compile-rejection pull request (#9345) measured AL0175 on AL 18 only.
36. **A clause written as the negation of the excluded state admits a state no cell has.** Write the clause as equality on the measured states. Example: the view-facts pull request (#9317) had `marks.is_empty() || marked_only`, which admits MarkedOnly on without marks. The fix was `marks.is_empty() != marked_only`.
37. **A measured argument place means the same object and instance.** A pin on an argument of one procedure does not cover any other call. Reuse `ArgumentOfSameObjectProcedure`. Example: pull request #9326 marked any non-Try call argument.
38. **Listing, one by one, the code that may run between two points.** Each review round finds another kind. Prefer a design that holds by construction, or measure every kind first. Example: the xRec pull request (#9328) met callers, TryFunction, table extension hooks and inner-field subscribers in four rounds.
39. **A served shape the cited probe does not measure, filed as a follow-up.** "Probably the same" and "the same exception builds it" are not evidence; rule 3 covers only measured shapes. Such a shape is HIGH. Narrow the gate to the measured shapes (main keeps the rest), or measure the shape on a local BC before landing. Examples: `recurring-findings-examples.md`.
40. **A TryFunction in the shape, gated without whether its result is used.** BC traps the error of a TryFunction (caller or callee) only when its result is used; as a statement the error goes on. Gate on that fact (`try_call` in `finish_call`, `Session::in_own_used_try()`), never on the `TryFunction` attribute alone. Example: the Decimal var-argument pull request (#9564), round 1 H1 (caller) and round 3 H1 (callee).
41. **A neighbor app deleted because its rows name a deleted id.** Rewrite the rows instead. Delete a neighbor app only when main and head give the same result for every test. Example: the install-order pull request (#9840), round 1 M3: 19 apps deleted, among them `AON PageOfAnAppInstalledLaterKeepsMainsAnswer`, which went from pass to fail unseen.
42. **A count stands for one composition: read the order too.** A gate that compares counts derived from a cell (depth, run frames, number of guards) admits every other composition with the same counts. Compare the whole shape the cell pins, in order, by equality, as an allowlist of the cells' own sequences (one letter per frame, for example), never a count or a pair derived from it. Example: the number sequence pull request (#9722), rounds 6 to 8.
43. **A counter gate compares two snapshots and does not see what a frame or handler does outside them.** A difference of two counters misses code already running at the first snapshot (read a gauge of open frames there), and a counter that exists for one context (a PageHandler) misses the same call in the next one (the failed body after the Commit()). For each counted activity list every window the gate spans and require the counter in each, as an allowlist of what the cells do there; refuse the rest. Examples: the number sequence pull request (#9722), Copilot round on train 9880 (insert inside a trigger; IsolatedStorage in a PageHandler after the Commit(); a builtin in the failed body after the Commit()).
