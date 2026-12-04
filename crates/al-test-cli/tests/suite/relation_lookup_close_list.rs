//! A TableRelation lookup from a field of a List the test opened with OpenEdit, whose lookup page is a List with
//! `Editable = false` and code of its own: `TestPage.Close()` in the handler comes back without an error and writes nothing,
//! as do a handler that returns and Cancel; OK writes the row (assumption relation-lookup-close-list).

use al_testrun::Outcome;

const SRC: &str = r#"
table 50450 "L Code" { LookupPageId = "L Codes"; fields { field(1; Code; Code[10]) { } } keys { key(PK; Code) { } } }
table 50451 "L Row" { fields { field(1; No; Code[10]) { } field(2; Ref; Code[10]) { TableRelation = "L Code"; } } keys { key(PK; No) { } } }
codeunit 50452 "L Cfg"
{
    SingleInstance = true;
    var M: Integer;
    procedure Set(NewM: Integer) begin M := NewM; end;
    procedure Mode(): Integer begin exit(M); end;
}
page 50453 "L Codes"
{
    PageType = List; SourceTable = "L Code"; ApplicationArea = All; UsageCategory = None; Editable = false;
    layout { area(Content) { repeater(R) { field(Code; Rec.Code) { } } } }
    actions { area(Processing) { action(Noop) { ApplicationArea = All; trigger OnAction() begin end; } } }
    trigger OnOpenPage() begin end;
}
page 50454 "L Rows"
{
    PageType = List; SourceTable = "L Row"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(R) { field(No; Rec.No) { } field(Ref; Rec.Ref) { } } } }
}
codeunit 50455 "L Tests"
{
    Subtype = Test;
    var Cfg: Codeunit "L Cfg";
    local procedure Setup(M: Integer)
    var C: Record "L Code"; R: Record "L Row";
    begin
        C.DeleteAll(); R.DeleteAll();
        C.Code := 'C1'; C.Insert(); C.Code := 'C2'; C.Insert();
        R.No := 'R1'; R.Insert();
        Cfg.Set(M);
    end;
    {TEST}

    [ModalPageHandler] procedure CodesModal(var P: TestPage "L Codes")
    begin
        case Cfg.Mode() of
            1: P.OK().Invoke();
            2: P.Cancel().Invoke();
            3: P.Close();
            4: begin P.GoToKey('C2'); P.Close(); end;
        end;
    end;
}
"#;

const TESTS: &[(&str, &str)] = &[
    ("Close", "3"),
    ("GoToKeyClose", "4"),
    ("Returns", "0"),
    ("Cancel", "2"),
    ("Ok", "1"),
];

fn outcome(name: &str, mode: &str) -> Outcome {
    let test = format!(
        "[Test] [HandlerFunctions('CodesModal')] procedure {name}() var P: TestPage \"L Rows\"; begin Setup({mode}); P.OpenEdit(); \
         P.First(); P.Ref.Lookup(); Error('OBS v=%1', P.Ref.Value()); end;"
    );
    let mut o = al_testkit::outcomes_in(&SRC.replace("{TEST}", &test), "L Tests");
    assert_eq!(o.len(), 1, "{o:?}");
    o.remove(0).1
}

#[test]
fn a_lookup_from_a_list_writes_only_on_ok() {
    for (name, mode) in TESTS {
        let want = if *name == "Ok" { "OBS v=C1" } else { "OBS v=" };
        let got = outcome(name, mode);
        assert!(matches!(&got, Outcome::Fail(m) if m == want), "{name}: {got:?}");
    }
}
