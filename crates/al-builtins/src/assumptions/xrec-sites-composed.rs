XrecSitesComposed => {
    id: "xrec-sites-composed",
    assumed: "The xRec of a record composes over its transfers (al-vm records/running_call_xrec.rs `through_subscriber`): a procedure of a table or of one of its table extensions that the subscriber of an integration event (`[IntegrationEvent(false, false)]`) calls on a record the event hands it by var, while a Validate runs on that record, shares the Validate's xRec also when the field OnValidate does not raise the event itself but through calls that keep the record's handle (a procedure of its own table, a codeunit procedure with the record by var), whatever the event's other parameters; Every other fact of the pinned chains still holds (the callers, subscribers, record state and nesting of xrec-table-proc-callers-subscribers and xrec-table-proc-routes).",
    tests: "al-runner issue 6924: the reporter's suite validates VAT Registration No. on Customer, Vendor and Contact, whose OnBeforeVATRegistrationValidation subscriber calls a table extension procedure that hands Rec and xRec to a codeunit,. The evidence is the probe below, green on real BC.",
    probe: "tests/al-language/table-objects/extensions/xrec-insert-delete/XRecSites*Tests.al (corpus PR 1885 at 7983054f1, open; 152 cells green on the latest minor of each supported major): chain A, Sales Line and Purchase Line Insert(true) and Delete(true) from a test procedure, a local procedure and a dependency codeunit that runs a test-library helper's statements, the table extension trigger handing xRec on by var, by value or reading its own, one or two codeunit levels; chain B, Customer, Vendor and Contact Validate of Country/Region Code and VAT Registration No. after Get, from a dependency codeunit and from a local procedure, the subscriber calling a table extension procedure that hands Rec and xRec to a codeunit one or two levels deep, var and by value.",
    awaiting: Awaiting {
        issues: &[6924],
        cases: &[
            r#"corpus-pr1885:"XWS B Customer Tests""#,
            r#"corpus-pr1885:"XWS B Vendor Tests""#,
            r#"corpus-pr1885:"XWS B Contact Tests""#,
            r#"corpus-pr1885:"XWS C Tests""#,
        ],
        since: "2026-12-03",
    },
}
