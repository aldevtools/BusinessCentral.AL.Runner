OnopenpageFirstRowForwardMissAsksAgain => {
    id: "onopenpage-first-row-forward-miss-asks-again",
    assumed: "When the first-row rule asks the open's first OnFindRecord `=>` (`onopenpage-first-row-find-forward`) and OnFindRecord answers false, the open asks OnFindRecord again with `=><`, and the open goes on with that answer (al-vm pages/open/first_row_which.rs `open_find`). Flagged: only behind that rule, on a List opened with OpenView over a database or a temporary source whose OnOpenPage left Rec on R1 with an assigned SystemId or a calculated or assigned count FlowField of the cells' form whose one condition targets the counted table's first key field (through a helper or in the page itself), whose OnFindRecord answers false to `=>` without a find and finds the first row for `=><`. The code is read before it runs (al-vm pages/open/first_find_body.rs): it answers false only with no find on Rec, and its `=><` path finds the row Rec stood on. Any other code, and a false `=>` on any other route or Rec state of the first-row rule, keeps main's `=><` (review rounds 17 and 18).",
    tests: "No Microsoft test. The probe's CI on every BC version the corpus CI runs: corpus PR 2249, run 49256987193 on 3aa30a7 (the two older BC versions the corpus CI runs) and run 49265556174 on 51a20f5 (all three), asserted at b82a0e0: `F:=>=No:R1;V:0/0/assigned;F:=><=Yes:R1;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;` and the page on R1 in the four SystemId cells; `F:=>=No:R1;V:1/0/other;F:=><=Yes:R1;...` (`V:7/0/...` assigned) and the page on R1 in the eight count cells with the branches swapped.",
    probe: "Corpus PR 2249 (open): tests/al-language/pages/onopenpage-moves-rec/OpenFirstRowConsumers.al, codeunit 67459 \"LT OFY Tests\": RealList_OpenView_SetSystemId, RealDirectList_OpenView_SetSystemId, List_OpenView_SetSystemId, DirectList_OpenView_SetSystemId; RealListB_, RealDirectListB_, ListB_ and DirectListB_OpenView_CalcLines and _SetLines.",
    awaiting: Awaiting {
        issues: &[10481],
        cases: &[
            r#"corpus-pr2249:"LT OFY Tests"/RealList_OpenView_SetSystemId"#,
            r#"corpus-pr2249:"LT OFY Tests"/RealDirectList_OpenView_SetSystemId"#,
            r#"corpus-pr2249:"LT OFY Tests"/List_OpenView_SetSystemId"#,
            r#"corpus-pr2249:"LT OFY Tests"/DirectList_OpenView_SetSystemId"#,
            r#"corpus-pr2249:"LT OFY Tests"/RealListB_OpenView_CalcLines"#,
            r#"corpus-pr2249:"LT OFY Tests"/RealListB_OpenView_SetLines"#,
            r#"corpus-pr2249:"LT OFY Tests"/RealDirectListB_OpenView_CalcLines"#,
            r#"corpus-pr2249:"LT OFY Tests"/RealDirectListB_OpenView_SetLines"#,
            r#"corpus-pr2249:"LT OFY Tests"/ListB_OpenView_CalcLines"#,
            r#"corpus-pr2249:"LT OFY Tests"/ListB_OpenView_SetLines"#,
            r#"corpus-pr2249:"LT OFY Tests"/DirectListB_OpenView_CalcLines"#,
            r#"corpus-pr2249:"LT OFY Tests"/DirectListB_OpenView_SetLines"#,
        ],
        since: "2026-12-14",
    },
}
