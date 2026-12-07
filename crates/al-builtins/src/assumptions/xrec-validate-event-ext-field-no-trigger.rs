XrecValidateEventExtFieldNoTrigger => {
    id: "xrec-validate-event-ext-field-no-trigger",
    assumed: "A procedure of a table or of one of its table extensions that a subscriber of the OnAfterValidateEvent or the OnBeforeValidateEvent of a Validate calls on its Rec reads the xRec the Validate hands the event (al-vm records/validate_event_xrec.rs, pinned by record/validate/XRecTableProcThroughSubscriber.al for a field of the base table with its own OnValidate trigger) also for a field that a table extension of the table declares without an OnValidate trigger and without an OnBeforeValidate or OnAfterValidate of a table extension (`FieldKind::ExtUntriggered`). The subscriber is of a codeunit that is not SingleInstance and declares (var Rec; var xRec; CurrFieldNo), as every cell does, or only (var Rec), the pinned step of XRecTableProcThroughSubscriber.al:997 (`SubscriberForm::Pinned`). It calls the procedure itself, not through a helper procedure, on a record untouched since the Validate started (`direct_call_shape`, `untouched && !helper`). The caller of the Validate, the state of the record and every other fact are those of the pinned cells (`measured_validate_caller`, `validate_event_xrec`). The test method that runs the code carries `[Test]`, and may also carry `[HandlerFunctions]` and `[Scope('OnPrem')]`, no other attribute (`Session::xrec_test_method`): a handler registration is no AL frame. Refused as before: a SingleInstance or manually bound subscriber, a helper procedure, a changed record.",
    tests: "al-runner issue 6924: the reporter's suite subscribes to the validate events of fields its table extension adds to a Microsoft table and calls a procedure of that table on the record. The evidence is the probe below.",
    probe: "tests/al-language/record/validate/XRecEventFromTableProcHandOn.al (corpus PR 2020 at d188367ad, open): OnAfterValidateEvent :568 AfterValidateEvent_ExtFieldNoTrigger_AfterInsert, :584 _AfterGet, :602 _FreshRecord, :617 _ThroughLocalTableProcedure (the table procedure reads xRec in a local procedure it calls), :633 _AfterEarlierValidateOfBaseField; OnBeforeValidateEvent :650 BeforeValidateEvent_ExtFieldNoTrigger_AfterInsert. The subscribers call a table procedure and a table extension procedure.",
    awaiting: Awaiting {
        issues: &[6924],
        cases: &[
            r#"corpus-pr2020:"LT XHE Hand On Tests"/AfterValidateEvent_ExtFieldNoTrigger_AfterInsert"#,
            r#"corpus-pr2020:"LT XHE Hand On Tests"/AfterValidateEvent_ExtFieldNoTrigger_AfterGet"#,
            r#"corpus-pr2020:"LT XHE Hand On Tests"/AfterValidateEvent_ExtFieldNoTrigger_FreshRecord"#,
            r#"corpus-pr2020:"LT XHE Hand On Tests"/AfterValidateEvent_ExtFieldNoTrigger_ThroughLocalTableProcedure"#,
            r#"corpus-pr2020:"LT XHE Hand On Tests"/AfterValidateEvent_ExtFieldNoTrigger_AfterEarlierValidateOfBaseField"#,
            r#"corpus-pr2020:"LT XHE Hand On Tests"/BeforeValidateEvent_ExtFieldNoTrigger_AfterInsert"#,
        ],
        since: "2026-12-07",
    },
}
