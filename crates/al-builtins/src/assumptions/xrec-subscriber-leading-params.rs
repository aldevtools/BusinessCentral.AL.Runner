XrecSubscriberLeadingParams => {
    id: "xrec-subscriber-leading-params",
    assumed: "A subscriber of an integration event (`[IntegrationEvent(false, false)]`) that declares only the leading parameters of the event, each with the name and the var mark of the publisher's parameter in its place, and leaves out the trailing ones, gets the record the event hands it by var as a subscriber that declares all of them does (al-vm records/running_call_xrec.rs `declared_params`): a procedure of the table or of one of its table extensions that it calls on that record, while a Validate runs on the record, shares the Validate's xRec. This holds for the subscriber that calls the procedure and for the other subscriber of an event with two subscribers (al-vm `subscribers_measured`). The subscriber is of a codeunit that is not bound manually; a manually bound subscriber that leaves out parameters, and a subscriber that leaves out a parameter that is not trailing, keep their refusal, and so does every subscriber on the oldest supported major (`al_version::xrec_leading_params_measured`): its cells :682 and :698 have no local run there. Every other fact of the chain is one that `through_subscriber` measured (xrec-sites-composed, xrec-table-proc-callers-subscribers, xrec-table-proc-routes).",
    tests: "al-runner issue 6924: the reporter's suite subscribes to OnBeforeVATRegistrationValidation of Vendor, which has three parameters (var Vendor, var IsHandled, CurrFieldNo), with a subscriber that declares the first two and calls a table extension procedure on the record. The evidence is the probe below.",
    probe: "tests/al-language/record/validate/XRecEventFromTableProcHandOn.al (corpus PR 2020, open; line numbers at d188367ad; the CI of its head d0c6de4df ran every cell green on the two newest supported majors, and one shard of the oldest was cancelled at the job time limit): :682 HandOn_SubscriberLeavesOutOneTrailingParam_CodeunitReadsTriggerXRec (the event has (var Row, var IsHandled, CallingFieldNo), the subscriber declares the first two), :698 HandOn_SubscriberLeavesOutTwoTrailingParams_CodeunitReadsTriggerXRec (the subscriber declares only the record). Both subscribers subscribe to the one event; the one the cell does not select exits before it touches the record.",
    awaiting: Awaiting {
        issues: &[6924],
        cases: &[
            r#"corpus-pr2020:"LT XHE Hand On Tests"/HandOn_SubscriberLeavesOutOneTrailingParam_CodeunitReadsTriggerXRec"#,
            r#"corpus-pr2020:"LT XHE Hand On Tests"/HandOn_SubscriberLeavesOutTwoTrailingParams_CodeunitReadsTriggerXRec"#,
        ],
        since: "2026-12-07",
    },
}
