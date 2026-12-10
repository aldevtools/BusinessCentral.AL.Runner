# Known regressions

Tests that passed in an earlier release and do not pass in this one. The owner accepted these for
this release only. Each group has an issue. The list is empty when nothing is accepted this way.
The release tool writes this file; the release notes show it under "Known regressions in this
release".

- A FieldRef read of SystemRowVersion (Field 0) of a row inserted before another table was written is refused on edge 1a174b8d8; it ran on 4ebfe7913 ([#8993](https://github.com/aldevtools/BusinessCentral.AL.Runner/issues/8993)): 26 tests (NP 24, NP-AppTest 2).
- Failed-test NumberSequence rule: unmeasured shapes, probes and the Microsoft tests it refuses ([#9473](https://github.com/aldevtools/BusinessCentral.AL.Runner/issues/9473)): 19 tests (NP 15, SCM 4).
- Login flow and SingleInstance state: partner suite refusal, memo gates and the extra 130451 read ([#9699](https://github.com/aldevtools/BusinessCentral.AL.Runner/issues/9699)): 14 tests (NP 14).
- Guarded Codeunit.Run with Consistent(false): open mark and filter shapes behind refused Microsoft tests ([#9469](https://github.com/aldevtools/BusinessCentral.AL.Runner/issues/9469)): 9 tests (ERM-Purchase 7, SCM 2).
- 27 Microsoft tests refused since the by-value record view rules (PR 8294): a record handed by value whose view is not measured ([#8973](https://github.com/aldevtools/BusinessCentral.AL.Runner/issues/8973)): 8 tests (NP 6, SCM 2).
- Partner and own login: SingleInstance state, partner suite refusal and login memo gates ([#9512](https://github.com/aldevtools/BusinessCentral.AL.Runner/issues/9512)): 6 tests (NP 6).
- Posting preview of an inventory pick for production consumption shows a G/L Entry instead of an Item Ledger Entry (2 lost SCM passes) ([#9770](https://github.com/aldevtools/BusinessCentral.AL.Runner/issues/9770)): 2 tests (SCM 2).
- 4 Microsoft tests refused: Update report run without its request page, and Code to Boolean and Text to Integer conversions ([#8976](https://github.com/aldevtools/BusinessCentral.AL.Runner/issues/8976)): 1 tests (SCM 1).
- Worksheet DataCaptionExpression opened by AL code: widen the measured shapes (18 Microsoft tests refused) ([#9508](https://github.com/aldevtools/BusinessCentral.AL.Runner/issues/9508)): 1 tests (NP 1).
