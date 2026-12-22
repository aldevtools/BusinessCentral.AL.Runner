XRecExtTriggerChainPageCaller => {
    id: "xrec-ext-trigger-chain-page-caller",
    assumed: "The xRec chain from the OnAfterInsert trigger of a table extension of Location when the insert is the one a top-level Card page makes (the shape of `xrec-ext-triggers-page-caller`; al-vm `records/write_call_xrec/ext_trigger_chain.rs`): a procedure of that extension, called on Rec by a codeunit procedure that got Rec as a var parameter, reads the xRec of the running trigger, the page's xRec. Any number of codeunit procedures may pass the var on between the trigger (or a procedure it called unqualified) and that call, a local procedure and an interface call among them. What the trigger or a codeunit did to Rec before the step (Modify, Get, Init, SetRange, a field assignment) does not change that xRec. A Validate(Field, Value) statement on a field of that extension, in the trigger or in a procedure it called unqualified, hands the field's OnValidate and the field's OnBeforeValidate and OnAfterValidate subscribers that same xRec, the object itself (not Rec before the Validate, and not a copy): a field read, a copy from it, a field write, Init, a whole assignment, GetFilters, GetPosition and Find('=') run on it, a write shows in the trigger after the Validate, and the same codeunit call from that OnValidate reads it too. The assumption is recorded when that xRec is read, not when it is handed out.",
    tests: "No Microsoft test. al-runner issue 11090: the nightly strict-order run of the corpus codeunits \"LT XSM Tests\" and \"TP SourceTable Dep Tests\", where a card inserts a Location row while the chain mode of the extension is on.",
    probe: "Corpus PR 2459 (aldevtools/BusinessCentral.AL.Language.Tests, branch probe-xrec-page-chain-11090), the XPH_ tests in codeunit \"LT XSM Tests\" with their page objects, measured on a local BC with one Location extension: a card insert after a typed key (with a Name typed after it, and with Close right after it) and a card whose OnNewRecord sets Name, each in the modes chain1, chain2 and chain3; on the OnNewRecord card also each use of the OnValidate's xRec, the validate subscribers, each act on Rec before the step, and one, two and three codeunit procedures, a local procedure and an interface call. Not measured there: the chain in OnBeforeInsert and OnInsert, Modify, Rename, a part, the built-in page delete, and a write to xRec in the trigger's own code. Measured but not served: xRec.SetRange in the OnValidate also filters Rec on BC; the runner's records share no filters, so that use gives main's result.",
    awaiting: Awaiting {
        issues: &[11090],
        cases: &[
            r#"corpus-pr2459:"LT XSM Tests"/XPH_Card_OpenNew_KeyName_Chain1"#,
            r#"corpus-pr2459:"LT XSM Tests"/XPH_Card_OpenNew_KeyName_Chain2"#,
            r#"corpus-pr2459:"LT XSM Tests"/XPH_Card_OpenNew_KeyName_Chain3"#,
            r#"corpus-pr2459:"LT XSM Tests"/XPH_Card_OpenNew_KeyClose_Chain1"#,
            r#"corpus-pr2459:"LT XSM Tests"/XPH_Card_OpenNew_KeyClose_Chain2"#,
            r#"corpus-pr2459:"LT XSM Tests"/XPH_Card_OpenNew_KeyClose_Chain3"#,
            r#"corpus-pr2459:"LT XSM Tests"/XPH_CardDef_OpenNew_OnNewRecord_Chain1"#,
            r#"corpus-pr2459:"LT XSM Tests"/XPH_CardDef_OpenNew_OnNewRecord_Chain2"#,
            r#"corpus-pr2459:"LT XSM Tests"/XPH_CardDef_OpenNew_OnNewRecord_Chain3"#,
        ],
        since: "2026-12-22",
    },
}
