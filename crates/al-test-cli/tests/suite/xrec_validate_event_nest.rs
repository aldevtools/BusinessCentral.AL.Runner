//! A field OnValidate trigger that nests Validates: the xRec a table procedure reads from the outer field's
//! OnAfterValidateEvent does not depend on how many Validates the trigger nests (corpus branch p1218-xrec-view,
//! record/validate/XRecViewOfValidateEvent.al cells Nest_* and NestAux_*, assumption `xrec-table-proc-routes`). The run flag
//! `ValidateRun::only_own_trigger_validates` holds, not a count of touches.

use super::xrec_validate_event::run;
use al_builtins::assumptions::Assumption;

const NEST: &str = r##"
codeunit 50500 "VN Log"
{
    SingleInstance = true;
    var Entries: Text;
    procedure Add(Entry: Text) begin Entries += Entry + ';'; end;
    procedure Take(): Text var R: Text; begin R := Entries; Entries := ''; exit(R); end;
}

table 50501 "VN Row"
{
    fields
    {
        field(1; Code; Code[20]) { }
        field(2; Name; Text[30]) { }
        field(3; One; Text[30]) { trigger OnValidate() begin Validate(Name, 'a'); end; }
        field(4; Five; Text[30])
        {
            trigger OnValidate()
            begin
                Validate(Name, 'a');
                Validate(Name, 'b');
                Validate(Name, 'c');
                Validate(Name, 'd');
                Validate(Name, 'e');
            end;
        }
    }
    keys { key(PK; Code) { Clustered = true; } }

    procedure ReadX() var Log: Codeunit "VN Log"; begin Log.Add(xRec.Name); end;
}

codeunit 50502 "VN Subscriber"
{
    [EventSubscriber(ObjectType::Table, Database::"VN Row", 'OnAfterValidateEvent', 'One', false, false)]
    local procedure AfterOne(var Rec: Record "VN Row"; var xRec: Record "VN Row"; CurrFieldNo: Integer) begin Rec.ReadX(); end;

    [EventSubscriber(ObjectType::Table, Database::"VN Row", 'OnAfterValidateEvent', 'Five', false, false)]
    local procedure AfterFive(var Rec: Record "VN Row"; var xRec: Record "VN Row"; CurrFieldNo: Integer) begin Rec.ReadX(); end;
}

codeunit 50503 "VN Tests"
{
    Subtype = Test;
    [Test] procedure Nest_One() var R: Record "VN Row"; begin Seed(R); R.Validate(One, 'x'); Check(); end;
    [Test] procedure Nest_Five() var R: Record "VN Row"; begin Seed(R); R.Validate(Five, 'x'); Check(); end;

    local procedure Seed(var R: Record "VN Row") begin R.DeleteAll(); R.Code := 'A'; R.Name := 'old'; R.Insert(); R.Get('A'); end;
    local procedure Check() var Log: Codeunit "VN Log"; begin if Log.Take() <> 'old;' then Error('xRec of the outer Validate not read'); end;
}
"##;

#[test]
fn the_xrec_a_table_procedure_reads_after_nested_validates_does_not_depend_on_their_number() {
    let o = run(NEST, "VN Tests");
    assert_eq!(o.len(), 2);
    for (name, outcome, hits) in &o {
        assert_eq!(outcome, "Pass", "{name}");
        // The after event of an outer Validate in a nest of own OnValidate triggers reads the outer xRec, as the cells NestS4 to
        // NestS6 of corpus branch p1219-probe-train (corpus PR 2401) show. The nest changes nothing in xRec, so the measured
        // nest carries no assumption of its own: only the table procedure route.
        assert_eq!(hits, &[Assumption::XrecTableProcRoutes], "{name}");
    }
}
