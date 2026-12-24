//! What the client reads from a page's Boolean OnInsertRecord or OnModifyRecord that does not end with `exit(value)`
//! (al-runner issue 7628; open corpus PR 1367, corpus:"PG6 RT Trigger Return", group G6). The pages copy the probe's
//! three cards; the neighbors flip one fact each.

use al_builtins::assumptions::take_hits;
use al_builtins::native::Signal;
use al_testkit::{run_in, text};

const SRC: &str = r#"
table 75350 "RT Row"
{
    fields { field(1; "Code"; Code[10]) { } field(2; Name; Text[30]) { } }
    keys { key(PK; "Code") { Clustered = true; } }
    trigger OnInsert() var Log: Codeunit "RT Log"; begin Log.Add('T-ins ' + Rec."Code" + ' ' + Rec.Name); end;
    trigger OnModify() var Log: Codeunit "RT Log"; begin Log.Add('T-mod ' + Rec."Code" + ' ' + Rec.Name); end;
}
page 75351 "RT Cond Card"
{
    PageType = Card; SourceTable = "RT Row"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { group(General) { field("Code"; Rec."Code") { } field(Name; Rec.Name) { } } } }
    var Log: Codeunit "RT Log"; Blocked: Boolean;
    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        Log.Add('I ' + Rec."Code" + ' ' + Rec.Name);
        if Blocked then
            exit(false);
    end;
    trigger OnModifyRecord(): Boolean
    begin
        Log.Add('M ' + Rec."Code" + ' ' + Rec.Name);
        if Blocked then
            exit(false);
    end;
    trigger OnDeleteRecord(): Boolean
    begin
        Log.Add('D ' + Rec."Code");
        if Blocked then
            exit(false);
    end;
}
page 75352 "RT False Card"
{
    PageType = Card; SourceTable = "RT Row"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { group(General) { field("Code"; Rec."Code") { } field(Name; Rec.Name) { } } } }
    var Log: Codeunit "RT Log"; Blocked: Boolean;
    trigger OnInsertRecord(BelowxRec: Boolean) Ok: Boolean
    begin
        Log.Add('I ' + Rec."Code" + ' ' + Rec.Name);
        Ok := false;
    end;
    trigger OnModifyRecord() Ok: Boolean
    begin
        Log.Add('M ' + Rec."Code" + ' ' + Rec.Name);
        Ok := false;
    end;
    trigger OnDeleteRecord() Ok: Boolean
    begin
        Log.Add('D ' + Rec."Code");
        Ok := false;
    end;
}
page 75353 "RT True Card"
{
    PageType = Card; SourceTable = "RT Row"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { group(General) { field("Code"; Rec."Code") { } field(Name; Rec.Name) { } } } }
    var Log: Codeunit "RT Log"; Blocked: Boolean;
    trigger OnInsertRecord(BelowxRec: Boolean) Ok: Boolean
    begin
        Log.Add('I ' + Rec."Code" + ' ' + Rec.Name);
        Ok := true;
    end;
    trigger OnModifyRecord() Ok: Boolean
    begin
        Log.Add('M ' + Rec."Code" + ' ' + Rec.Name);
        Ok := true;
    end;
}
page 75356 "RT Cond List"
{
    PageType = List; SourceTable = "RT Row"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(Rows) { field("Code"; Rec."Code") { } field(Name; Rec.Name) { } } } }
    var Log: Codeunit "RT Log"; Blocked: Boolean;
    trigger OnModifyRecord(): Boolean
    begin
        Log.Add('M ' + Rec."Code" + ' ' + Rec.Name);
        if Blocked then
            exit(false);
    end;
}
page 75357 "RT Cond Named Card"
{
    PageType = Card; SourceTable = "RT Row"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { group(General) { field("Code"; Rec."Code") { } field(Name; Rec.Name) { } } } }
    var Log: Codeunit "RT Log"; Blocked: Boolean;
    trigger OnModifyRecord() Ok: Boolean
    begin
        Log.Add('M ' + Rec."Code" + ' ' + Rec.Name);
        if not Blocked then
            Ok := false;
    end;
}
page 75358 "RT Cond Act Card"
{
    PageType = Card; SourceTable = "RT Row"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { group(General) { field("Code"; Rec."Code") { } field(Name; Rec.Name) { } } } }
    actions { area(Processing) { action(Act) { trigger OnAction() begin end; } } }
    var Log: Codeunit "RT Log"; Blocked: Boolean;
    trigger OnModifyRecord(): Boolean
    begin
        Log.Add('M ' + Rec."Code" + ' ' + Rec.Name);
        if Blocked then
            exit(false);
    end;
}
page 75359 "RT Unassigned Card"
{
    PageType = Card; SourceTable = "RT Row"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { group(General) { field("Code"; Rec."Code") { } field(Name; Rec.Name) { } } } }
    var Log: Codeunit "RT Log";
    trigger OnModifyRecord() Ok: Boolean
    begin
        Log.Add('M ' + Rec."Code" + ' ' + Rec.Name);
    end;
}
table 75369 "RT Plain Row"
{
    fields { field(1; "Code"; Code[10]) { } field(2; Name; Text[30]) { } }
    keys { key(PK; "Code") { Clustered = true; } }
}
page 75360 "RT InsSelf Cond Card"
{
    PageType = Card; SourceTable = "RT Row"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { group(General) { field("Code"; Rec."Code") { } field(Name; Rec.Name) { } } } }
    var Log: Codeunit "RT Log"; Blocked: Boolean;
    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        Log.Add('I ' + Rec."Code" + ' ' + Rec.Name);
        Rec.Insert();
        if Blocked then
            exit(false);
    end;
    trigger OnModifyRecord(): Boolean
    begin
        Log.Add('M ' + Rec."Code" + ' ' + Rec.Name);
        if Blocked then
            exit(false);
    end;
    trigger OnDeleteRecord(): Boolean
    begin
        Log.Add('D ' + Rec."Code");
        if Blocked then
            exit(false);
    end;
}
page 75361 "RT SideCond Card"
{
    PageType = Card; SourceTable = "RT Row"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { group(General) { field("Code"; Rec."Code") { } field(Name; Rec.Name) { } } } }
    var Log: Codeunit "RT Log"; Blocked: Boolean;
    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        Log.Add('I ' + Rec."Code" + ' ' + Rec.Name);
        if Touch() then
            exit(false);
    end;
    trigger OnModifyRecord(): Boolean
    begin
        Log.Add('M ' + Rec."Code" + ' ' + Rec.Name);
        if Touch() then
            exit(false);
    end;
    trigger OnDeleteRecord(): Boolean
    begin
        Log.Add('D ' + Rec."Code");
        if Blocked then
            exit(false);
    end;
    local procedure Touch(): Boolean
    begin
        Rec.Name := 'touched';
        exit(Blocked);
    end;
}
page 75362 "RT InsSelf False Card"
{
    PageType = Card; SourceTable = "RT Row"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { group(General) { field("Code"; Rec."Code") { } field(Name; Rec.Name) { } } } }
    var Log: Codeunit "RT Log"; Blocked: Boolean;
    trigger OnInsertRecord(BelowxRec: Boolean) Ok: Boolean
    begin
        Log.Add('I ' + Rec."Code" + ' ' + Rec.Name);
        Rec.Insert();
        Ok := false;
    end;
    trigger OnModifyRecord() Ok: Boolean
    begin
        Rec.Modify();
        Ok := false;
    end;
    trigger OnDeleteRecord() Ok: Boolean
    begin
        Log.Add('D ' + Rec."Code");
        Ok := false;
    end;
}
page 75363 "RT ModMode Cond"
{
    PageType = Card; SourceTable = "RT Plain Row"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { field("Code"; Rec."Code") { } field(Name; Rec.Name) { } } }
    var Log: Codeunit "RT Log"; Blocked: Boolean;
    trigger OnModifyRecord(): Boolean
    begin
        Log.Add('M ' + Rec."Code" + ' ' + Rec.Name);
        if Blocked then
            exit(false);
    end;
}
page 75364 "RT NamedTrue Exit Card"
{
    PageType = Card; SourceTable = "RT Row"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { group(General) { field("Code"; Rec."Code") { } field(Name; Rec.Name) { } } } }
    var Log: Codeunit "RT Log"; Blocked: Boolean;
    trigger OnModifyRecord() Ok: Boolean
    begin
        Log.Add('M ' + Rec."Code" + ' ' + Rec.Name);
        Ok := Rec.Name <> 'veto';
        if Blocked then
            exit(false);
    end;
}
page 75365 "RT ArgCall Cond Card"
{
    PageType = Card; SourceTable = "RT Row"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { group(General) { field("Code"; Rec."Code") { } field(Name; Rec.Name) { } } } }
    var Log: Codeunit "RT Log"; Blocked: Boolean;
    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        Log.Add(Format(Rec.Insert()));
        if Blocked then
            exit(false);
    end;
    trigger OnModifyRecord(): Boolean
    begin
        Log.Add('M ' + Rec."Code" + ' ' + Rec.Name);
        if Blocked then
            exit(false);
    end;
    trigger OnDeleteRecord(): Boolean
    begin
        Log.Add('D ' + Rec."Code");
        if Blocked then
            exit(false);
    end;
}
page 75366 "RT ExitTrueIns Cond Card"
{
    PageType = Card; SourceTable = "RT Row"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { group(General) { field("Code"; Rec."Code") { } field(Name; Rec.Name) { } } } }
    var Log: Codeunit "RT Log"; Blocked: Boolean;
    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        Log.Add('I ' + Rec."Code" + ' ' + Rec.Name);
        Rec.Name := 'by insert';
        exit(true);
    end;
    trigger OnModifyRecord(): Boolean
    begin
        Log.Add('M ' + Rec."Code" + ' ' + Rec.Name);
        if Blocked then
            exit(false);
    end;
    trigger OnDeleteRecord(): Boolean
    begin
        Log.Add('D ' + Rec."Code");
        if Blocked then
            exit(false);
    end;
}
page 75367 "RT MM Fix"
{
    PageType = Card; SourceTable = "RT Plain Row"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { field("Code"; Rec."Code") { ApplicationArea = All; } field(Name; Rec.Name) { ApplicationArea = All; } } }
    trigger OnModifyRecord(): Boolean
    var
        Log: Codeunit "RT Mode";
        Other: Record "RT Plain Row";
    begin
        Log.Add('M mode=' + Format(Log.GetMode()) + ' name=' + Rec.Name);
        case Log.GetMode() of
            1:
                exit(false);
            2:
                begin
                    Other.Get('R2');
                    Rec := Other;
                end;
            3:
                exit(true);
        end;
    end;
}
page 75368 "RT MM Trig"
{
    PageType = Card; SourceTable = "RT Plain Row"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { field("Code"; Rec."Code") { ApplicationArea = All; } field(Name; Rec.Name) { ApplicationArea = All; } } }
    trigger OnModifyRecord(): Boolean
    var
        Log: Codeunit "RT Mode";
        Other: Record "RT Plain Row";
    begin
        Log.Add('M mode=' + Format(Log.GetMode()) + ' name=' + Rec.Name);
        case Log.GetMode() of
            1:
                exit(false);
            2:
                begin
                    Other.Get('R2');
                    Rec := Other;
                end;
            3:
                exit(true);
            4:
                Rec.Name := 'trig';
        end;
    end;
}
page 75371 "RT MM One"
{
    PageType = Card; SourceTable = "RT Plain Row"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { field("Code"; Rec."Code") { ApplicationArea = All; } field(Name; Rec.Name) { ApplicationArea = All; } } }
    trigger OnModifyRecord(): Boolean
    var
        Log: Codeunit "RT Mode";
        Other: Record "RT Plain Row";
    begin
        Log.Add('M mode=' + Format(Log.GetMode()) + ' name=' + Rec.Name);
        case Log.GetMode() of
            1:
                exit(false);
        end;
    end;
}
page 75372 "RT MM Arg"
{
    PageType = Card; SourceTable = "RT Plain Row"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { field("Code"; Rec."Code") { ApplicationArea = All; } field(Name; Rec.Name) { ApplicationArea = All; } } }
    trigger OnModifyRecord(): Boolean
    var
        Log: Codeunit "RT Mode";
        Other: Record "RT Plain Row";
    begin
        Log.Add('M mode=' + Format(Log.GetMode()) + ' name=' + Format(Rec.Modify()));
        case Log.GetMode() of
            1:
                exit(false);
            2:
                begin
                    Other.Get('R2');
                    Rec := Other;
                end;
            3:
                exit(true);
        end;
    end;
}
page 75373 "RT CondTouch Card"
{
    PageType = Card; SourceTable = "RT Row"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { group(General) { field("Code"; Rec."Code") { } field(Name; Rec.Name) { } } } }
    var Log: Codeunit "RT Log"; Blocked: Boolean;
    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        Log.Add('I ' + Rec."Code" + ' ' + Rec.Name);
        if Blocked then
            exit(false);
    end;
    trigger OnModifyRecord(): Boolean
    begin
        Log.Touch('M ' + Rec."Code" + ' ' + Rec.Name);
        if Blocked then
            exit(false);
    end;
    trigger OnDeleteRecord(): Boolean
    begin
        Log.Add('D ' + Rec."Code");
        if Blocked then
            exit(false);
    end;
}
codeunit 75374 "RT Mode"
{
    SingleInstance = true;
    var Buffer: Text; Mode: Integer;
    procedure Add(Entry: Text) begin Buffer += Entry + ';'; end;
    procedure Take(): Text var Result: Text; begin Result := Buffer; Buffer := ''; exit(Result); end;
    procedure SetMode(NewMode: Integer) begin Mode := NewMode; end;
    procedure GetMode(): Integer begin exit(Mode); end;
}
codeunit 75354 "RT Log"
{
    SingleInstance = true;
    var Lines: Text;
    procedure Reset() begin Lines := ''; end;
    procedure Add(Line: Text) begin Lines += Line + '; '; end;
    procedure Take() Result: Text begin Result := Lines; Lines := ''; end;
    procedure Touch(Line: Text)
    var Row: Record "RT Row";
    begin
        Lines += Line + '; ';
        Row.Get('R1'); Row.Name := 'cu'; Row.Modify();
    end;
}
codeunit 75355 T
{
    var Log: Codeunit "RT Log";
    local procedure Setup()
    var Row: Record "RT Row";
    begin
        Row.DeleteAll();
        Row."Code" := 'R1'; Row.Name := 'start'; Row.Insert();
        Row."Code" := 'R2'; Row.Name := 'second'; Row.Insert();
        Commit();
        Log.Reset();
    end;
    local procedure Names() Result: Text
    var Row: Record "RT Row";
    begin
        if Row.FindSet() then
            repeat
                Result += Row."Code" + '=' + Row.Name + ' ';
            until Row.Next() = 0;
        Result += '(' + Format(Row.Count()) + ' rows)';
    end;
    local procedure Done(): Text begin exit(Log.Take() + '| ' + Names()); end;
    procedure CondInsertClose(): Text
    var P: TestPage "RT Cond Card";
    begin
        Setup(); P.OpenNew(); P."Code".SetValue('N1'); P.Name.SetValue('new'); P.Close(); exit(Done());
    end;
    procedure CondInsertNext(): Text
    var P: TestPage "RT Cond Card";
    begin
        Setup(); P.OpenNew(); P."Code".SetValue('N1'); P.Name.SetValue('new'); P.Next(); P.Close(); exit(Done());
    end;
    procedure CondModifyNext(): Text
    var P: TestPage "RT Cond Card";
    begin
        Setup(); P.OpenEdit(); P.GoToKey('R1'); P.Name.SetValue('edited'); P.Next(); P.Close(); exit(Done());
    end;
    procedure CondModifyClose(): Text
    var P: TestPage "RT Cond Card";
    begin
        Setup(); P.OpenEdit(); P.GoToKey('R1'); P.Name.SetValue('edited'); P.Close(); exit(Done());
    end;
    procedure FalseInsertClose(): Text
    var P: TestPage "RT False Card";
    begin
        Setup();
        P.OpenNew(); P."Code".SetValue('N1');
        asserterror P.Name.SetValue('new');
        exit(GetLastErrorText() + ' [' + GetLastErrorCode() + '] ' + Done());
    end;
    procedure FalseModifyNext(): Text
    var P: TestPage "RT False Card";
    begin
        Setup(); P.OpenEdit(); P.GoToKey('R1'); P.Name.SetValue('edited'); P.Next(); P.Close(); exit(Done());
    end;
    procedure FalseModifyClose(): Text
    var P: TestPage "RT False Card";
    begin
        Setup(); P.OpenEdit(); P.GoToKey('R1'); P.Name.SetValue('edited'); P.Close(); exit(Done());
    end;
    procedure TrueInsertClose(): Text
    var P: TestPage "RT True Card";
    begin
        Setup(); P.OpenNew(); P."Code".SetValue('N1'); P.Name.SetValue('new'); P.Close(); exit(Done());
    end;
    procedure TrueModifyNext(): Text
    var P: TestPage "RT True Card";
    begin
        Setup(); P.OpenEdit(); P.GoToKey('R1'); P.Name.SetValue('edited'); P.Next(); P.Close(); exit(Done());
    end;
    procedure FalseInsertKeyOnlyClose(): Text
    var P: TestPage "RT False Card";
    begin
        Setup(); P.OpenNew(); P."Code".SetValue('N1'); P.Close(); exit(Done());
    end;
    procedure FalseInsertThenAgain(): Text
    var P: TestPage "RT False Card";
    begin
        Setup();
        P.OpenNew(); P."Code".SetValue('N1');
        asserterror P.Name.SetValue('new');
        P.Name.SetValue('again');
        exit(Done());
    end;
    procedure FalseInsertThenClose(): Text
    var P: TestPage "RT False Card";
    begin
        Setup();
        P.OpenNew(); P."Code".SetValue('N1');
        asserterror P.Name.SetValue('new');
        P.Close();
        exit(Done());
    end;
    procedure UnassignedModifyNext(): Text
    var P: TestPage "RT Unassigned Card";
    begin
        Setup(); P.OpenEdit(); P.GoToKey('R1'); P.Name.SetValue('edited'); P.Next(); P.Close(); exit(Done());
    end;
    procedure CondListModifyNext(): Text
    var P: TestPage "RT Cond List";
    begin
        Setup(); P.OpenEdit(); P.GoToKey('R1'); P.Name.SetValue('edited'); P.Next(); P.Close(); exit(Done());
    end;
    procedure CondNamedModifyNext(): Text
    var P: TestPage "RT Cond Named Card";
    begin
        Setup(); P.OpenEdit(); P.GoToKey('R1'); P.Name.SetValue('edited'); P.Next(); P.Close(); exit(Done());
    end;
    procedure CondModifyAction(): Text
    var P: TestPage "RT Cond Act Card";
    begin
        Setup(); P.OpenEdit(); P.GoToKey('R1'); P.Name.SetValue('edited'); P.Act.Invoke(); P.Close(); exit(Done());
    end;
    procedure CondModifyOpenView(): Text
    var P: TestPage "RT Cond Card";
    begin
        Setup(); P.OpenView(); P.GoToKey('R1'); P.Name.SetValue('edited'); P.Next(); P.Close(); exit(Done());
    end;
    procedure InsSelfCondNew(): Text
    var P: TestPage "RT InsSelf Cond Card";
    begin
        Setup(); P.OpenNew(); P."Code".SetValue('N1'); P.Name.SetValue('new'); P.Close(); exit(Done());
    end;
    procedure SideCondNew(): Text
    var P: TestPage "RT SideCond Card";
    begin
        Setup(); P.OpenNew(); P."Code".SetValue('N1'); P.Name.SetValue('new'); P.Close(); exit(Done());
    end;
    procedure SideCondEdit(): Text
    var P: TestPage "RT SideCond Card";
    begin
        Setup(); P.OpenEdit(); P.GoToKey('R1'); P.Name.SetValue('edited'); P.Close(); exit(Done());
    end;
    procedure InsSelfFalseNew(): Text
    var P: TestPage "RT InsSelf False Card";
    begin
        Setup(); P.OpenNew(); P."Code".SetValue('N1'); P.Name.SetValue('new'); P.Close(); exit(Done());
    end;
    procedure ModSelfFalseEdit(): Text
    var P: TestPage "RT InsSelf False Card";
    begin
        Setup(); P.OpenEdit(); P.GoToKey('R1'); P.Name.SetValue('edited'); P.Close(); exit(Done());
    end;
    procedure ModModeCondEdit(): Text
    var P: TestPage "RT ModMode Cond"; Row: Record "RT Plain Row";
    begin
        Setup(); Row.DeleteAll(); Row."Code" := 'R1'; Row.Name := 'start'; Row.Insert();
        P.OpenEdit(); P.GoToKey('R1'); P.Name.SetValue('edited'); P.Close();
        Row.Get('R1');
        exit(Log.Take() + '| ' + Row.Name);
    end;
    procedure NamedTrueExitEdit(): Text
    var P: TestPage "RT NamedTrue Exit Card";
    begin
        Setup(); P.OpenEdit(); P.GoToKey('R1'); P.Name.SetValue('edited'); P.Next(); P.Close(); exit(Done());
    end;
    procedure NamedFalseExitEdit(): Text
    var P: TestPage "RT NamedTrue Exit Card";
    begin
        Setup(); P.OpenEdit(); P.GoToKey('R1'); P.Name.SetValue('veto'); P.Next(); P.Close(); exit(Done());
    end;
    procedure ArgCallCondNew(): Text
    var P: TestPage "RT ArgCall Cond Card";
    begin
        Setup(); P.OpenNew(); P."Code".SetValue('N1'); P.Name.SetValue('new'); P.Close(); exit(Done());
    end;
    procedure ExitTrueInsModifyNew(): Text
    var P: TestPage "RT ExitTrueIns Cond Card";
    begin
        Setup(); P.OpenNew(); P."Code".SetValue('N1'); P.Name.SetValue('new'); P.Next(); P.Close(); exit(Done());
    end;
    procedure CondModifyLastNext(): Text
    var P: TestPage "RT Cond Card";
    begin
        Setup(); P.OpenEdit(); P.GoToKey('R2'); P.Name.SetValue('edited'); P.Next(); P.Close(); exit(Done());
    end;
    procedure CondModifyOnlyRowNext(): Text
    var P: TestPage "RT Cond Card"; Row: Record "RT Row";
    begin
        Setup(); Row.Get('R2'); Row.Delete(); Commit(); Log.Reset();
        P.OpenEdit(); P.GoToKey('R1'); P.Name.SetValue('edited'); P.Next(); P.Close(); exit(Done());
    end;
    procedure CondInsertLastNext(): Text
    var P: TestPage "RT Cond Card";
    begin
        Setup(); P.OpenNew(); P."Code".SetValue('Z1'); P.Name.SetValue('new'); P.Next(); P.Close(); exit(Done());
    end;
    procedure FalseModifyLastNext(): Text
    var P: TestPage "RT False Card";
    begin
        Setup(); P.OpenEdit(); P.GoToKey('R2'); P.Name.SetValue('edited'); P.Next(); P.Close(); exit(Done());
    end;
    procedure CondTouchEdit(): Text
    var P: TestPage "RT CondTouch Card";
    begin
        Setup(); P.OpenEdit(); P.GoToKey('R2'); P.Name.SetValue('edited'); P.Close(); exit(Done());
    end;
    procedure CondGoToKeyMissClose(): Text
    var P: TestPage "RT Cond Card";
    begin
        Setup(); P.OpenEdit(); if P.GoToKey('ZZ') then; P.Name.SetValue('edited'); P.Close(); exit(Done());
    end;
    procedure CondGoToKeyMissNext(): Text
    var P: TestPage "RT Cond Card";
    begin
        Setup(); P.OpenEdit(); if P.GoToKey('ZZ') then; P.Name.SetValue('edited'); P.Next(); P.Close(); exit(Done());
    end;
    procedure FalseGoToKeyMissClose(): Text
    var P: TestPage "RT False Card";
    begin
        Setup(); P.OpenEdit(); if P.GoToKey('ZZ') then; P.Name.SetValue('edited'); P.Close(); exit(Done());
    end;
    procedure CondKeyFailedNew(): Text
    var P: TestPage "RT Cond Card";
    begin
        Setup(); P.OpenNew(); asserterror P."Code".SetValue('TOOLONGVALUE12345');
        P.Name.SetValue('new'); P.Close(); exit(Done());
    end;
    procedure CondStoredRowChangedEdit(): Text
    var P: TestPage "RT Cond Card"; Row: Record "RT Row";
    begin
        Setup(); P.OpenEdit(); P.GoToKey('R1');
        Row.Get('R1'); Row.Name := 'other'; Row.Modify(false);
        P.Name.SetValue('edited'); P.Close(); exit(Done());
    end;
    procedure MMFixGoToKeyMiss(): Text
    var P: TestPage "RT MM Fix"; Mode: Codeunit "RT Mode";
    begin
        PlainRows(); Mode.SetMode(2);
        P.OpenEdit(); if P.GoToKey('ZZ') then; P.Name.SetValue('edited'); P.Close(); exit(PlainDone());
    end;
    procedure MMFixOtherRowChanged(): Text
    var P: TestPage "RT MM Fix"; Mode: Codeunit "RT Mode"; Row: Record "RT Plain Row";
    begin
        PlainRows(); Mode.SetMode(2);
        P.OpenEdit(); P.GoToKey('R1'); P.Name.SetValue('edited');
        Row.Get('R2'); Row.Name := 'other'; Row.Modify();
        P.Close(); exit(PlainDone());
    end;
    local procedure PlainRows()
    var Row: Record "RT Plain Row";
    begin
        Row.DeleteAll();
        Row."Code" := 'R1'; Row.Name := 'start'; Row.Insert();
        Row."Code" := 'R2'; Row.Name := 'second'; Row.Insert();
        Commit();
    end;
    local procedure PlainDone(): Text
    var Row: Record "RT Plain Row"; Mode: Codeunit "RT Mode"; Result: Text;
    begin
        Result := Mode.Take() + ' |';
        Mode.SetMode(0);
        if Row.FindSet() then
            repeat
                Result += ' ' + Row."Code" + '=' + Row.Name;
            until Row.Next() = 0;
        exit(Result);
    end;
    local procedure MMFix(NewMode: Integer): Text
    var P: TestPage "RT MM Fix"; Mode: Codeunit "RT Mode";
    begin
        PlainRows(); Mode.SetMode(NewMode);
        P.OpenEdit(); P.GoToKey('R1'); P.Name.SetValue('edited'); P.Close(); exit(PlainDone());
    end;
    procedure MMFixNoBranch(): Text begin exit(MMFix(0)); end;
    procedure MMFixExitFalse(): Text begin exit(MMFix(1)); end;
    procedure MMFixAssign(): Text begin exit(MMFix(2)); end;
    procedure MMFixExitTrue(): Text begin exit(MMFix(3)); end;
    procedure MMTrigField(): Text
    var P: TestPage "RT MM Trig"; Mode: Codeunit "RT Mode";
    begin
        PlainRows(); Mode.SetMode(4);
        P.OpenEdit(); P.GoToKey('R1'); P.Name.SetValue('edited'); P.Close(); exit(PlainDone());
    end;
    procedure MMTrigAssign(): Text
    var P: TestPage "RT MM Trig"; Mode: Codeunit "RT Mode";
    begin
        PlainRows(); Mode.SetMode(2);
        P.OpenEdit(); P.GoToKey('R1'); P.Name.SetValue('edited'); P.Close(); exit(PlainDone());
    end;
    procedure MMOneNoBranch(): Text
    var P: TestPage "RT MM One"; Mode: Codeunit "RT Mode";
    begin
        PlainRows(); Mode.SetMode(0);
        P.OpenEdit(); P.GoToKey('R1'); P.Name.SetValue('edited'); P.Close(); exit(PlainDone());
    end;
    procedure MMArgAssign(): Text
    var P: TestPage "RT MM Arg"; Mode: Codeunit "RT Mode";
    begin
        PlainRows(); Mode.SetMode(2);
        P.OpenEdit(); P.GoToKey('R1'); P.Name.SetValue('edited'); P.Close(); exit(PlainDone());
    end;
}
"#;

/// The pinned cells run without an assumption (corpus:"PG6 RT Trigger Return" G6, corpus:"LT CC Page Leads"/ModifyRecord_AssignsAnotherRecord).
fn clean(proc: &str, want: &str) {
    take_hits();
    assert_eq!(text(run_in(SRC, "T", proc)), want, "{proc}");
    assert!(take_hits().is_empty(), "{proc}: flagged");
}

fn refused(proc: &str, why: &str) {
    let r = run_in(SRC, "T", proc);
    assert!(
        matches!(&r, Err(Signal::Unsupported(w)) if w.contains(why)),
        "{proc}: {r:?}"
    );
}

/// corpus:"PG6 RT Trigger Return"/Cond_Insert_OpenNewSetValueClose Cond_Insert_OpenNewSetValueClose and corpus:"PG6 RT Trigger Return"/Cond_Insert_OpenNewSetValueNext _Next (open corpus PR 1367): an exit(false) that
/// is not taken saves the new row.
#[test]
fn an_exit_not_taken_saves_the_insert() {
    let want = "I N1 ; T-ins N1 ; M N1 new; T-mod N1 new; | N1=new R1=start R2=second (3 rows)";
    clean("CondInsertClose", want);
    clean("CondInsertNext", want);
}

/// corpus:"PG6 RT Trigger Return"/Cond_Modify_SetValueNext Cond_Modify_SetValueNext and corpus:"PG6 RT Trigger Return"/Cond_Modify_SetValueClose _Close: the modify is saved.
#[test]
fn an_exit_not_taken_saves_the_modify() {
    let want = "M R1 edited; T-mod R1 edited; | R1=edited R2=second (2 rows)";
    clean("CondModifyNext", want);
    clean("CondModifyClose", want);
}

/// corpus:"PG6 RT Trigger Return"/False_Insert_OpenNewSetValueClose False_Insert_OpenNewSetValueClose and corpus:"PG6 RT Trigger Return"/False_Insert_OpenNewSetValueNext _Next: `Ok := false` vetoes the insert with the
/// filtered-view error of the SetValue that inserts; nothing is stored.
#[test]
fn a_named_false_vetoes_the_insert_with_the_view_error() {
    clean(
        "FalseInsertClose",
        "Validation error for Field: ,  Message = 'The view is filtered, and the entry is outside the filter. Some actions may not work.' [TestValidation] I N1 ; | R1=start R2=second (2 rows)",
    );
}

/// corpus:"PG6 RT Trigger Return"/False_Modify_SetValueNext False_Modify_SetValueNext and corpus:"PG6 RT Trigger Return"/False_Modify_SetValueClose _Close: the modify is dropped without an error.
#[test]
fn a_named_false_drops_the_modify() {
    let want = "M R1 edited; | R1=start R2=second (2 rows)";
    clean("FalseModifyNext", want);
    clean("FalseModifyClose", want);
}

/// corpus:"PG6 RT Trigger Return"/True_Insert_OpenNewSetValueClose, corpus:"PG6 RT Trigger Return"/True_Modify_SetValueNext: `Ok := true` saves, as main did.
#[test]
fn a_named_true_saves_as_on_main() {
    assert_eq!(
        text(run_in(SRC, "T", "TrueInsertClose")),
        "I N1 ; T-ins N1 ; M N1 new; T-mod N1 new; | N1=new R1=start R2=second (3 rows)"
    );
    assert_eq!(
        text(run_in(SRC, "T", "TrueModifyNext")),
        "M R1 edited; T-mod R1 edited; | R1=edited R2=second (2 rows)"
    );
}

/// The neighbors the probe did not measure, where main's answer follows the rule the probe showed wrong: refused.
#[test]
fn unmeasured_neighbors_are_refused() {
    let exit = "ended without running its exit(value)";
    let named = "ended with its named return value set to false";
    for (proc, why) in [
        // the insert at Close, with only the key set
        ("FalseInsertKeyOnlyClose", named),
        // a later call after the veto of the insert
        ("FalseInsertThenAgain", "after its OnInsertRecord vetoed the insert"),
        ("FalseInsertThenClose", "after its OnInsertRecord vetoed the insert"),
        // a List page
        ("CondListModifyNext", exit),
        // the named return value assigned false in a branch
        ("CondNamedModifyNext", named),
        // the save of an action
        ("CondModifyAction", exit),
        // OpenView
        ("CondModifyOpenView", exit),
        // the review's neighbors (al-runner PR 7946, round 1): Rec.Insert() before the condition (N1), a page procedure as the
        // condition (N2, N2b), Rec.Insert() or Rec.Modify() before `Ok := false` (N6, N6b), a call in the argument of the log
        // call, and an OnInsertRecord of another form before the OnModifyRecord cell
        ("InsSelfCondNew", exit),
        ("SideCondNew", exit),
        ("SideCondEdit", exit),
        ("InsSelfFalseNew", named),
        ("ModSelfFalseEdit", named),
        ("ArgCallCondNew", exit),
        ("ExitTrueInsModifyNew", exit),
        // a Card with one OnModifyRecord of the probe's form on a table without code: not the CcFixtures.al page (N3)
        ("ModModeCondEdit", exit),
        // a named return value that ends false after an exit that did not run
        ("NamedFalseExitEdit", named),
        // round 2 of the review: a Next that does not move, from the last row (N10), the only row (K10), a new row that sorts
        // last (K9), and on the False card (K1)
        ("CondModifyLastNext", exit),
        ("CondModifyOnlyRowNext", exit),
        ("CondInsertLastNext", exit),
        ("FalseModifyLastNext", named),
        // a log procedure that also writes a stored row (L1)
        ("CondTouchEdit", exit),
        // the CcFixtures.al page with no branch run (M1), with a fourth branch, run (M3) or not, with one branch only (M5), and
        // with a method of Rec in the argument of the log call
        ("MMFixNoBranch", exit),
        ("MMTrigField", exit),
        ("MMTrigAssign", exit),
        ("MMOneNoBranch", exit),
        ("MMArgAssign", exit),
        // round 3 of the review: an earlier call that ended another way than the measured one: a GoToKey that found no row, on
        // the Cond card (B2, B3), the False card (B5) and the fixture page (A4)
        ("CondGoToKeyMissClose", exit),
        ("CondGoToKeyMissNext", exit),
        ("FalseGoToKeyMissClose", named),
        ("MMFixGoToKeyMiss", exit),
        // test code that writes a stored row between two calls (K5, A5)
        ("CondStoredRowChangedEdit", exit),
        ("MMFixOtherRowChanged", exit),
    ] {
        refused(proc, why);
    }
    // BC holds an over-long key entry until the save, so `asserterror` finds no error around the SetValue. Measured on real
    // BC 28.5 with this body in a standalone probe app: standalone-probe-11383-11439-expectations-dde1f7c43777, cell
    // CondKeyFailedNew, "An error was expected inside an ASSERTERROR statement."
    let r = run_in(SRC, "T", "CondKeyFailedNew");
    assert!(
        matches!(&r, Err(Signal::Error(e)) if e.message == "An error was expected inside an ASSERTERROR statement."),
        "{r:?}"
    );
}

/// A named return value that is never assigned keeps main's answer (no veto) and runs no assumption: not measured either way.
#[test]
fn an_unassigned_named_value_keeps_mains_save() {
    take_hits();
    assert_eq!(
        text(run_in(SRC, "T", "UnassignedModifyNext")),
        "M R1 edited; T-mod R1 edited; | R1=edited R2=second (2 rows)"
    );
    assert!(take_hits().is_empty());
}

/// A named return value that ends true after an `exit(false)` that did not run keeps main's save (al-runner PR 7946 review, N15):
/// main reads the named value, the rule the True cells pin (corpus:"PG6 RT Trigger Return"/True_Insert_OpenNewSetValueClose, corpus:"PG6 RT Trigger Return"/True_Insert_OpenNewSetValueNext, corpus:"PG6 RT Trigger Return"/True_Modify_SetValueNext, corpus:"PG6 RT Trigger Return"/True_Modify_SetValueClose).
#[test]
fn a_named_true_after_an_exit_not_taken_keeps_mains_save() {
    take_hits();
    assert_eq!(
        text(run_in(SRC, "T", "NamedTrueExitEdit")),
        "M R1 edited; T-mod R1 edited; | R1=edited R2=second (2 rows)"
    );
    assert!(take_hits().is_empty());
}

/// corpus:"LT CC Page Leads"/ModifyRecord_AssignsAnotherRecord ModifyRecord_AssignsAnotherRecord: the `case` ran the branch that sets Rec to row 2, no exit
/// ran, and both rows stay as they were. The branches with an exit that ran answer as on main (corpus:"LT CC Page Leads"/ModifyRecord_ExitFalse, corpus:"LT CC Page Leads"/ModifyRecord_ExitTrue).
#[test]
fn the_fixture_page_runs_only_with_its_assign_branch() {
    clean("MMFixAssign", "M mode=2 name=edited; | R1=start R2=second");
    take_hits();
    assert_eq!(
        text(run_in(SRC, "T", "MMFixExitFalse")),
        "M mode=1 name=edited; | R1=start R2=second"
    );
    assert_eq!(
        text(run_in(SRC, "T", "MMFixExitTrue")),
        "M mode=3 name=edited; | R1=edited R2=second"
    );
    assert!(take_hits().is_empty());
}
