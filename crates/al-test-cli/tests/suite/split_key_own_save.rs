//! An AutoSplitKey page with OnInsertRecord saves the line it leaves (al-vm `pages/split_lines/changes.rs`,
//! `split_insert_trigger`): the client keeps its list over the save. Each expected text is the answer of BC for the cell of the
//! same name on a list (group OI of corpus pull request 2824): the values the page shows, then the stored rows.

use al_builtins::assumptions::Assumption;
use al_testrun::Outcome;

const SRC: &str = r#"
table 69970 "OI Row"
{
    fields { field(1; "Head Code"; Code[10]) { } field(2; "Line No."; Integer) { } field(3; Tag; Code[10]) { } }
    keys { key(PK; "Head Code", "Line No.") { } }
}
page 69971 "OI List"
{
    PageType = List; SourceTable = "OI Row"; AutoSplitKey = true; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(R) { field("Line No."; Rec."Line No.") { } field(Tag; Rec.Tag) { } } } }
    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    var
        Hook: Codeunit "OI Hook";
    begin
        exit(Hook.OnInsert(Rec));
    end;
}
codeunit 69972 "OI Hook"
{
    SingleInstance = true;
    var
        Mode: Text;

    procedure Seed(RowCount: Integer; NewMode: Text)
    var
        Row: Record "OI Row";
        I: Integer;
    begin
        Row.DeleteAll();
        Mode := NewMode;
        for I := 1 to RowCount do
            Put(I * 10000, 'R' + Format(I));
    end;

    procedure Put(No: Integer; Tag: Code[10])
    var
        Row: Record "OI Row";
    begin
        Row."Line No." := No;
        Row.Tag := Tag;
        Row.Insert();
    end;

    procedure OnInsert(var Rec: Record "OI Row"): Boolean
    begin
        if Rec.Tag <> 'N1' then
            exit(Mode <> 'F');
        case Mode of
            'F':
                exit(false);
            'K17':
                Rec."Line No." := 17000;
            'K25':
                Rec."Line No." := 25000;
            'FK17':
                begin
                    Rec."Line No." := 17000;
                    Rec.Insert();
                    exit(false);
                end;
            'SecA':
                Put(Rec."Line No." - 1000, 'S');
            'FSec':
                begin
                    Put(Rec."Line No." + 1000, 'S');
                    exit(false);
                end;
        end;
        exit(true);
    end;
}
codeunit 69973 C
{
    Subtype = Test;
    var
        P: TestPage "OI List";
        Hook: Codeunit "OI Hook";

    local procedure Start(RowCount: Integer; Mode: Text; AtEnd: Boolean)
    begin
        Hook.Seed(RowCount, Mode);
        P.OpenEdit();
        if RowCount > 0 then
            if AtEnd then P.Last() else P.First();
        P.New();
        P.Tag.SetValue('N1');
    end;

    local procedure Walk() Seen: Text
    begin
        if not P.First() then
            exit(P.Tag.Value() + '.');
        repeat
            Seen += P.Tag.Value() + ' ';
        until not P.Next() or (StrLen(Seen) > 40);
    end;

    local procedure NewLine()
    begin
        P.New();
        P.Tag.SetValue('N2');
    end;

    local procedure Stored(Want: Text)
    var
        Row: Record "OI Row";
        Got: Text;
    begin
        P.Close();
        if Row.FindSet() then
            repeat
                Got += Row.Tag + ':' + Format(Row."Line No.", 0, 9) + ' ';
            until Row.Next() = 0;
        Is(Got, Want);
    end;

    local procedure Is(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got [%1] want [%2]', Got, Want);
    end;

    [Test] procedure T_Btw_New() begin Start(3, 'T', false); NewLine(); Stored('R1:10000 N1:15000 N2:17500 R2:20000 R3:30000 '); end;
    [Test] procedure T_Btw_Walk() begin Start(3, 'T', false); Is(Walk(), 'R1 N1 R2 R3  '); P.Close(); end;
    [Test] procedure T_Empty_Walk() begin Start(0, 'T', false); Is(Walk(), '.'); P.Close(); end;
    [Test] procedure T_Empty_PrevNew() begin Start(0, 'T', false); P.Previous(); NewLine(); Stored('N2:13332 N1:20000 '); end;
    [Test] procedure F_Btw_Walk() begin Start(3, 'F', false); Is(Walk(), 'R1 N1 R2 R3  '); P.Close(); end;
    [Test] procedure F_Empty_PrevNew() begin Start(0, 'F', false); P.Previous(); P.New(); Stored(''); end;
    [Test] procedure K25_Btw_New() begin Start(3, 'K25', false); asserterror P.New(); if StrPos(GetLastErrorText(), 'split') = 0 then Error(GetLastErrorText()); P.Close(); end;
    [Test] procedure K17_End_Walk() begin Start(3, 'K17', true); Is(Walk(), 'R1 R2 R3 N1  '); P.Close(); end;
    [Test] procedure K17_End_New() begin Start(3, 'K17', true); NewLine(); Stored('R1:10000 N1:17000 R2:20000 N2:27000 R3:30000 '); end;
    [Test] procedure K25_Btw_PrevNew() begin Start(3, 'K25', false); P.Previous(); NewLine(); Stored('R1:10000 N2:17500 R2:20000 N1:25000 R3:30000 '); end;
    [Test] procedure FK17_End_Walk() begin Start(3, 'FK17', true); Is(Walk(), 'R1 R2 R3 N1  '); P.Close(); end;
    [Test] procedure SecA_Btw_Walk() begin Start(3, 'SecA', false); Is(Walk(), 'R1 N1 R2 R3 S  '); P.Close(); end;
    [Test] procedure FSec_Btw_PrevNew() begin Start(3, 'FSec', false); P.Previous(); NewLine(); Stored('R1:10000 N2:12500 S:16000 R2:20000 R3:30000 '); end;
    [Test] procedure FSec_Btw_Walk() begin Start(3, 'FSec', false); Is(Walk(), 'R1 N1 R2 R3 S  '); P.Close(); end;
}
"#;

/// The cells whose answer the view's order gives too stay clean; every other one passes under the assumption.
#[test]
fn the_client_keeps_its_list_over_the_save() {
    for (name, outcome, marks) in al_testkit::outcomes_and_marks_in(SRC, "C") {
        assert_eq!(outcome, Outcome::Pass, "{name}");
        let clean = name.starts_with("T_Btw_") || name == "F_Empty_PrevNew";
        let want: &[Assumption] = if clean {
            &[]
        } else {
            &[Assumption::AutoSplitKeyListedLines]
        };
        assert_eq!(marks, want, "{name}");
    }
}
