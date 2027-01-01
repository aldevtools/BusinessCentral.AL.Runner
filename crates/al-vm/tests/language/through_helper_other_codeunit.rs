//! A subscriber of a Validate's OnAfterValidateEvent that calls a procedure of another codeunit, which calls a table
//! procedure reading xRec (al-runner issue 9609). The read gives the xRec of the Validate running on that record,
//! whatever codeunit is between (al-runner issue 6924). Before the 9609 fix, a helper routine index past the subscriber
//! codeunit's routine count panicked.
//!
//! BC 28.5 gives 3 with 0 and with 7 helpers: a standalone app of the source below on a BC container, 2026-12-24,
//! result standalone-xr-xrec-helper-fe74dbeb8990.json, tests Helpers0 and Helpers7 of codeunit 50130.

use al_builtins::value::Value;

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

fn seen(helpers: usize) -> Value {
    al_testkit::run_in(&src(helpers), "C", "Go").unwrap_or_else(|why| panic!("{helpers} helpers: {why:?}"))
}

#[test]
fn other_codeunit_helper_reads_the_validate_xrec_whatever_its_routine_index() {
    assert!(matches!(seen(0), Value::Integer(3)));
    assert!(matches!(seen(7), Value::Integer(3)));
}
