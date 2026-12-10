//! A subscriber of a Validate's OnAfterValidateEvent that calls a procedure of another codeunit, which calls a table
//! procedure reading xRec (al-runner issue 9609). That frame is no helper of the subscriber's codeunit (`through_helper` in
//! `validate_event_xrec.rs`): the read refuses, as it does when the helper's routine index happens to be one of the
//! subscriber codeunit's. Before the fix, an index past the subscriber codeunit's routine count panicked.

use al_builtins::native::Signal;

/// `helpers` empty procedures put the helper's `Run` at that routine index of its codeunit; the subscriber's codeunit has one.
fn src(helpers: usize) -> String {
    let pads: String = (0..helpers).map(|i| format!("procedure P{i}() begin end;\n")).collect();
    format!(
        r#"
table 91710 "PZV Row"
{{
    fields
    {{
        field(1; Id; Integer) {{ }}
        field(2; Amount; Integer) {{ trigger OnValidate() begin end; }}
        field(3; Seen; Integer) {{ }}
    }}
    keys {{ key(PK; Id) {{ Clustered = true; }} }}
    procedure Touch() begin Seen := xRec.Amount; end;
}}
codeunit 91711 "PZV Subscriber"
{{
    [EventSubscriber(ObjectType::Table, Database::"PZV Row", OnAfterValidateEvent, Amount, false, false)]
    local procedure OnAfterValidateAmount(var Rec: Record "PZV Row"; var xRec: Record "PZV Row"; CurrFieldNo: Integer)
    var Helper: Codeunit "PZV Helper";
    begin Helper.Run(Rec, xRec); end;
}}
codeunit 91712 "PZV Helper"
{{
{pads}
    procedure Run(var Line: Record "PZV Row"; var xLine: Record "PZV Row") begin Line.Touch(); end;
}}
codeunit 91713 C
{{
    procedure Go(): Integer
    var R: Record "PZV Row";
    begin
        R.Id := 1; R.Amount := 3; R.Insert();
        R.Validate(Amount, 5);
        exit(R.Seen);
    end;
}}
"#
    )
}

fn refusal(helpers: usize) -> String {
    match al_testkit::run_in(&src(helpers), "C", "Go") {
        Err(Signal::Unsupported(why)) => why.to_string(),
        other => panic!("{helpers} helpers: expected a refusal, got {other:?}"),
    }
}

#[test]
fn other_codeunit_helper_refuses_whatever_its_routine_index() {
    let within = refusal(0);
    assert!(
        within.starts_with("xRec in a table procedure called through other code"),
        "{within}"
    );
    assert_eq!(refusal(7), within);
}
