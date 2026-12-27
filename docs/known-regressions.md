# Known regressions

Tests that passed in an earlier release and do not pass in this one. The owner accepted these for
this release only. Each group has an issue. The list is empty when nothing is accepted this way.
The release tool writes this file; the release notes show it under "Known regressions in this
release".

- Failed-test NumberSequence rule: unmeasured shapes, probes and the Microsoft tests it refuses ([#9473](https://github.com/aldevtools/BusinessCentral.AL.Runner/issues/9473)): 57 tests (ERM-Purchase 2, NP 15, SCM 40).
- Login subscribers and SingleInstance state: whole-run refusals, memo gates and the one-rule work ([#10125](https://github.com/aldevtools/BusinessCentral.AL.Runner/issues/10125)): 28 tests (NP 28).
- NP-AppTest 85260: six pagination tests no longer run (company-open read of API Webhook Subscription) ([#9952](https://github.com/aldevtools/BusinessCentral.AL.Runner/issues/9952)): 12 tests (NP 6, NP-AppTest 6).
- Guarded Codeunit.Run with Consistent(false): open mark and filter shapes behind refused Microsoft tests ([#9469](https://github.com/aldevtools/BusinessCentral.AL.Runner/issues/9469)): 7 tests (ERM-Purchase 7).
- A partner suite test fails on some calendar days, and two later tests are then not run ([#11214](https://github.com/aldevtools/BusinessCentral.AL.Runner/issues/11214)): 6 tests (NP 3, NP-AppTest 3).
- xRec of a table procedure called during a Validate: refused routes, wrong results and unmeasured shapes ([#9498](https://github.com/aldevtools/BusinessCentral.AL.Runner/issues/9498)): 6 tests (SCM 6).
- 50 Microsoft tests refused since the CurrentTransactionType write rules (PR 8718): the type left by a test method that did not run to its end is not known ([#8969](https://github.com/aldevtools/BusinessCentral.AL.Runner/issues/8969)): 3 tests (SCM 3).
- Posting preview of an inventory pick for production consumption shows a G/L Entry instead of an Item Ledger Entry (2 lost SCM passes) ([#9770](https://github.com/aldevtools/BusinessCentral.AL.Runner/issues/9770)): 2 tests (SCM 2).
- By-value Record from a var publisher parameter, or Proc(Rec) from the table's own trigger, is refused since the #8248 fix ([#8814](https://github.com/aldevtools/BusinessCentral.AL.Runner/issues/8814)): 2 tests (SCM 2).
- Worksheet DataCaptionExpression opened by AL code: widen the measured shapes (18 Microsoft tests refused) ([#9508](https://github.com/aldevtools/BusinessCentral.AL.Runner/issues/9508)): 1 test (NP 1).
- 4 Microsoft tests refused: Update report run without its request page, and Code to Boolean and Text to Integer conversions ([#8976](https://github.com/aldevtools/BusinessCentral.AL.Runner/issues/8976)): 1 test (SCM 1).
- 37 tests of a partner suite still pass, but now as flagged passes: they run through an assumption that a corpus probe has not pinned yet (24 through `delete-all-live-cursor`, 7 through `xrec-copy-at-call`, 6 through `recordref-field-index-order`).
