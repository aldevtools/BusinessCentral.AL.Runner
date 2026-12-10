//! An error of a ListPart's trigger while it reads its rows again for its host control's OnValidate ends the refill
//! (`part_refill_from_host.rs` `refill_part`, review of runner PR 10406): no later read of the part counts as the refill's.
//! Here the part's OnNextRecord raises during the refill. The host then moves to its next row, its OnAfterGetRecord asks the
//! part's Update(false) again, and the part's read with rows before the first one read refuses as on main (`rows.rs`
//! `read_rows_before_the_first`) instead of running as a read of the refill.

const SRC: &str = r#"
table 51530 "RE Row" { fields { field(1; Day; Integer) { } } keys { key(PK; Day) { } } }
table 51531 "RE Host" { fields { field(1; Code; Code[10]) { } } keys { key(PK; Code) { } } }
codeunit 51532 "RE Walker"
{
    SingleInstance = true;
    var Fail: Boolean;
    procedure SetFail(NewFail: Boolean) begin Fail := NewFail; end;
    procedure Fails(): Boolean begin exit(Fail); end;
}
page 51533 "RE Part"
{
    PageType = ListPart; SourceTable = "RE Row"; SourceTableTemporary = true;
    Editable = false; InsertAllowed = false; DeleteAllowed = false;
    layout { area(Content) { repeater(Rows) { field(Day; Rec.Day) { } } } }
    trigger OnFindRecord(Which: Text): Boolean
    begin
        if Pos = 0 then Pos := 30;
        if (Which = '=>') and (Pos mod Len() <> 1) then Pos := Pos - (Pos - 1) mod Len() + Len();
        exit(Fill());
    end;
    trigger OnNextRecord(Steps: Integer): Integer
    var W: Codeunit "RE Walker"; Target: Integer;
    begin
        if W.Fails() then Error('boom');
        Target := Rec.Day + Steps * Len();
        if (Target < 1) or (Target > 60) then exit(0);
        Pos := Target; Fill(); exit(Steps);
    end;
    trigger OnAfterGetRecord() begin Pos := Rec.Day; end;
    var Pos: Integer; Length: Integer;
    local procedure Len(): Integer begin if Length < 1 then exit(1); exit(Length); end;
    local procedure Fill(): Boolean
    begin
        if not Rec.Get(Pos) then begin Rec.Init(); Rec.Day := Pos; Rec.Insert(); end;
        exit(true);
    end;
    procedure SetLength(NewLength: Integer) begin Rec.DeleteAll(); Length := NewLength; CurrPage.Update(false); end;
}
page 51534 "RE Host"
{
    PageType = ListPlus; SourceTable = "RE Host"; InsertAllowed = false; DeleteAllowed = false;
    layout
    {
        area(Content)
        {
            group(Options)
            {
                field(Code; Rec.Code) { }
                field(Length; Length) { trigger OnValidate() begin CurrPage.Lines.Page.SetLength(Length); end; }
            }
            part(Lines; "RE Part") { }
        }
    }
    trigger OnAfterGetRecord() begin CurrPage.Lines.Page.SetLength(Length); end;
    var Length: Integer;
}
codeunit 51535 "RE Test"
{
    procedure Run(): Text
    var HostRow: Record "RE Host"; W: Codeunit "RE Walker"; Host: TestPage "RE Host"; s: Text;
    begin
        HostRow.Code := 'A'; HostRow.Insert();
        HostRow.Code := 'B'; HostRow.Insert();
        Host.OpenEdit();
        W.SetFail(true);
        if not TrySet(Host) then s := GetLastErrorText() + '|';
        W.SetFail(false);
        Host.Next();
        exit(s + Host.Lines.Day.Value());
    end;

    [TryFunction]
    local procedure TrySet(var Host: TestPage "RE Host")
    begin
        Host.Length.SetValue(10);
    end;
}
"#;

#[test]
fn a_read_after_a_refill_that_raised_keeps_mains_path() {
    let r = al_testkit::run_in(SRC, "RE Test", "Run");
    let Err(al_builtins::native::Signal::Unsupported(reason)) = &r else {
        panic!("expected main's refusal, got {r:?}");
    };
    assert!(
        reason
            .to_string()
            .starts_with("the open read of a part with OnFindRecord and OnNextRecord that has rows before"),
        "{reason}"
    );
}
