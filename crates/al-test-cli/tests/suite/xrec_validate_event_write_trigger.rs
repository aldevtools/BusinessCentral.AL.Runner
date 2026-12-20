//! Two edges of the xRec a table procedure reads from a validate event (al-runner issue 6924, assumption
//! `xrec-validate-event-field-kinds`): a table-level write trigger that runs on another record variable (`write_runs_on`), and a
//! table extension validate trigger on a field of a class no cell measures (`ext_validate_trigger_xrec`).

use super::xrec_validate_event::run;
use al_builtins::assumptions::Assumption;

const APP: &str = r##"
codeunit 50600 "VW Log"
{
    SingleInstance = true;
    var Entries: Text;
    procedure Add(Entry: Text) begin Entries += Entry + ';'; end;
    procedure Take(): Text var R: Text; begin R := Entries; Entries := ''; exit(R); end;
}

table 50601 "VW Row"
{
    fields
    {
        field(1; Code; Code[20]) { }
        field(2; Name; Text[30]) { }
        field(3; Big; BigInteger) { }
        field(4; Num; Integer) { }
        field(5; Rid; RecordId) { }
    }
    keys { key(PK; Code) { Clustered = true; } }

    trigger OnModify()
    var
        Other: Record "VW Row";
    begin
        if Other.Get('B') then
            Other.Validate(Name, 'viaTrigger');
    end;

    procedure ReadX() var Log: Codeunit "VW Log"; begin Log.Add(xRec.Name + '|' + xRec.GetFilters); end;
}

tableextension 50602 "VW Row Ext" extends "VW Row"
{
    fields
    {
        modify(Big)
        {
            trigger OnBeforeValidate()
            begin
                Rec.ReadX();
            end;

            trigger OnAfterValidate()
            begin
                Rec.ReadX();
            end;
        }
        modify(Rid)
        {
            trigger OnBeforeValidate()
            begin
                Rec.ReadX();
            end;

            trigger OnAfterValidate()
            begin
                Rec.ReadX();
            end;
        }
        modify(Num)
        {
            trigger OnBeforeValidate()
            begin
                Rec.ReadX();
            end;

            trigger OnAfterValidate()
            begin
                Rec.ReadX();
            end;
        }
    }
}

codeunit 50603 "VW Subscriber"
{
    [EventSubscriber(ObjectType::Table, Database::"VW Row", 'OnAfterValidateEvent', 'Name', false, false)]
    local procedure AfterName(var Rec: Record "VW Row"; var xRec: Record "VW Row"; CurrFieldNo: Integer) begin Rec.ReadX(); end;
}

codeunit 50604 "VW Tests"
{
    Subtype = Test;
    [Test] procedure ValidateOnOtherVariableFromOwnOnModify() var R: Record "VW Row"; begin Seed(R); R.Get('A'); R.Name := 'x'; R.Modify(true); end;
    [Test] procedure ExtTriggerOnUnmeasuredClass() var R: Record "VW Row"; begin Seed(R); R.SetRange(Name, 'oldB'); R.FindFirst(); R.Validate(Rid, R.RecordId); Show(); end;
    [Test] procedure ExtTriggerOnBigInteger() var R: Record "VW Row"; begin Seed(R); R.SetRange(Name, 'oldB'); R.FindFirst(); R.Validate(Big, 5); Show(); end;

    [Test] procedure ExtTriggerOnMeasuredClass() var R: Record "VW Row"; begin Seed(R); R.SetRange(Name, 'oldB'); R.FindFirst(); R.Validate(Num, 5); Show(); end;

    local procedure Show() var Log: Codeunit "VW Log"; begin if Log.Take() <> 'oldB|Name: oldB;oldB|Name: oldB;' then Error('xRec not shared'); end;

    local procedure Seed(var R: Record "VW Row") begin R.DeleteAll(); R.Code := 'A'; R.Name := 'oldA'; R.Insert(); R.Code := 'B'; R.Name := 'oldB'; R.Insert(); end;
}
"##;

#[test]
fn a_write_trigger_on_another_record_variable_and_an_unmeasured_field_class_keep_mains_answer() {
    let o = run(APP, "VW Tests");
    assert_eq!(o.len(), 4);
    for (name, outcome, hits) in &o {
        match name.as_str() {
            // A table-level trigger of the table runs: main's answer, whatever record variable the Validate is on.
            "ValidateOnOtherVariableFromOwnOnModify" => {
                assert!(
                    outcome.starts_with("NotRun(\"xRec in a table procedure called through other code"),
                    "{name}: {outcome}"
                );
                assert!(hits.is_empty(), "{name}: {hits:?}");
            }
            // The cells' Aux_* shape on a measured class (BigInteger: cells H2T_* of XRecSharedXRec.al): served, marked.
            "ExtTriggerOnMeasuredClass" | "ExtTriggerOnBigInteger" => {
                assert_eq!(
                    (outcome.as_str(), hits.as_slice()),
                    ("Pass", &[Assumption::XrecValidateEventFieldKinds][..]),
                    "{name}"
                );
            }
            // RecordId is no class a cell measures: the blank xRec of main's plain call, not marked.
            _ => assert!(
                !hits.contains(&Assumption::XrecValidateEventFieldKinds),
                "{name}: {outcome} {hits:?}"
            ),
        }
    }
}
