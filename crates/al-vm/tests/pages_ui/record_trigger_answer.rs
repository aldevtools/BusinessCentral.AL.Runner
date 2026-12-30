//! What the client reads from a page's Boolean OnInsertRecord or OnModifyRecord that does not end with `exit(value)`
//! (al-runner issue 7628; open corpus PR 1367, corpus:"PG6 RT Trigger Return", group G6). The pages copy the probe's
//! three cards; the neighbors flip one fact each.

use al_builtins::assumptions::{Assumption, take_hits};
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
page 75387 "RT Veto Delayed Card"
{
    PageType = Card; SourceTable = "RT Row"; DelayedInsert = true; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { group(General) { field("Code"; Rec."Code") { } field(Name; Rec.Name) { } } } }
    trigger OnInsertRecord(BelowxRec: Boolean) Ok: Boolean
    begin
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
page 75375 "RT Ext Card"
{
    PageType = Card; SourceTable = "RT Row"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { group(General) { field("Code"; Rec."Code") { } field(Name; Rec.Name) { } } } }
}
pageextension 75376 "RT Ext Card Ext" extends "RT Ext Card"
{
    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        Rec.Insert();
        if Rec.Name = 'zz' then
            exit(false);
    end;
    trigger OnModifyRecord(): Boolean
    var Log: Codeunit "RT Log";
    begin
        Log.Add('M ' + Rec."Code" + ' ' + Rec.Name);
        if Rec.Name = 'zz' then
            exit(false);
    end;
}
page 75377 "RT Ext List"
{
    PageType = List; SourceTable = "RT Row"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(Rows) { field("Code"; Rec."Code") { } field(Name; Rec.Name) { } } } }
}
pageextension 75378 "RT Ext List Ext" extends "RT Ext List"
{
    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        Rec.Insert();
        if Rec.Name = 'zz' then
            exit(false);
    end;
    trigger OnModifyRecord(): Boolean
    var Log: Codeunit "RT Log";
    begin
        Log.Add('M ' + Rec."Code" + ' ' + Rec.Name);
        if Rec.Name = 'zz' then
            exit(false);
    end;
}
page 75379 "RT Named Self Card"
{
    PageType = Card; SourceTable = "RT Row"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { group(General) { field("Code"; Rec."Code") { } field(Name; Rec.Name) { } } } }
    var Blocked: Boolean;
    trigger OnInsertRecord(BelowxRec: Boolean) Ok: Boolean
    begin
        Rec.Insert();
        if Blocked then
            Ok := false;
    end;
}
page 75380 "RT Named Self True Card"
{
    PageType = Card; SourceTable = "RT Row"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { group(General) { field("Code"; Rec."Code") { } field(Name; Rec.Name) { } } } }
    trigger OnInsertRecord(BelowxRec: Boolean) Ok: Boolean
    begin
        Rec.Insert();
        Ok := true;
    end;
}
page 75381 "RT Named Unset Card"
{
    PageType = Card; SourceTable = "RT Row"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { group(General) { field("Code"; Rec."Code") { } field(Name; Rec.Name) { } } } }
    var Blocked: Boolean;
    trigger OnModifyRecord() Ok: Boolean
    begin
        if Blocked then
            Ok := false;
    end;
}
page 75382 "RT Named Set Card"
{
    PageType = Card; SourceTable = "RT Row"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { group(General) { field("Code"; Rec."Code") { } field(Name; Rec.Name) { } } } }
    trigger OnModifyRecord() Ok: Boolean
    begin
        Ok := true;
    end;
}
page 75383 "RT Named Modes Card"
{
    PageType = Card; SourceTable = "RT Row"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { group(General) { field("Code"; Rec."Code") { } field(Name; Rec.Name) { } } } }
    trigger OnModifyRecord() Ok: Boolean
    var Log: Codeunit "RT Log"; Mode: Codeunit "RT Mode";
    begin
        case Mode.GetMode() of
            1: Log.Add(Format(Ok, 0, 9));
            2: Ok := not Ok;
            3: Ok := true;
            4: begin Ok := true; Log.Add(Format(Ok, 0, 9)); end;
        end;
    end;
}
page 75384 "RT Named Modes Base"
{
    PageType = Card; SourceTable = "RT Row"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { group(General) { field("Code"; Rec."Code") { } field(Name; Rec.Name) { } } } }
}
pageextension 75385 "RT Named Modes Ext" extends "RT Named Modes Base"
{
    trigger OnModifyRecord() Ok: Boolean
    var Log: Codeunit "RT Log"; Mode: Codeunit "RT Mode";
    begin
        if Mode.GetMode() = 1 then
            Log.Add(Format(Ok, 0, 9));
        if Mode.GetMode() = 2 then
            Ok := not Ok;
        if Mode.GetMode() = 3 then
            if Ok then
                Ok := false;
        if Mode.GetMode() = 4 then
            Ok := false;
    end;
}
page 75386 "RT Own No Card"
{
    PageType = Card; SourceTable = "RT Row"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { group(General) { field("Code"; Rec."Code") { } field(Name; Rec.Name) { } } } }
    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        if Rec."Code" = 'N1' then
            exit(false);
    end;
}
pageextension 75387 "RT Own No Card Ext" extends "RT Own No Card"
{
    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        if Rec.Name = 'zz' then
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
    local procedure NamedModes(NewMode: Integer) Result: Text
    var P: TestPage "RT Named Modes Card"; Mode: Codeunit "RT Mode";
    begin
        Setup(); Mode.SetMode(NewMode);
        P.OpenEdit(); P.GoToKey('R1'); P.Name.SetValue('edited'); P.Close(); exit(Done());
    end;
    procedure ModeNoneRuns(): Text begin exit(NamedModes(0)); end;
    procedure ModeRead(): Text begin exit(NamedModes(1)); end;
    procedure ModeNot(): Text begin exit(NamedModes(2)); end;
    procedure ModeAssign(): Text begin exit(NamedModes(3)); end;
    procedure ModeAssignThenRead(): Text begin exit(NamedModes(4)); end;
    local procedure ExtModes(NewMode: Integer) Result: Text
    var P: TestPage "RT Named Modes Base"; Mode: Codeunit "RT Mode";
    begin
        Setup(); Mode.SetMode(NewMode);
        P.OpenEdit(); P.GoToKey('R1'); P.Name.SetValue('edited'); P.Close(); exit(Done());
    end;
    procedure ExtModeNoneRuns(): Text begin exit(ExtModes(0)); end;
    procedure ExtModeRead(): Text begin exit(ExtModes(1)); end;
    procedure ExtModeNot(): Text begin exit(ExtModes(2)); end;
    procedure ExtModeReadThenFalse(): Text begin exit(ExtModes(3)); end;
    procedure ExtModeFalse(): Text begin exit(ExtModes(4)); end;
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
    procedure DelayedVetoNext(): Text
    var P: TestPage "RT Veto Delayed Card";
    begin
        Setup(); P.OpenNew(); P."Code".SetValue('N1'); P.Name.SetValue('new');
        P.Next(); exit(Done());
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
    // Same behavior as the corpus case ModModeCondCodeEdit.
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
    procedure ExtStoredRowChangedEdit(): Text
    var P: TestPage "RT Ext Card"; Row: Record "RT Row";
    begin
        Setup(); P.OpenEdit(); P.GoToKey('R1');
        Row.Get('R1'); Row.Name := 'other'; Row.Modify(false);
        P.Name.SetValue('edited'); P.Close(); exit(Done());
    end;
    procedure ExtModifyClose(): Text
    var P: TestPage "RT Ext Card";
    begin
        Setup(); P.OpenEdit(); P.GoToKey('R1'); P.Name.SetValue('edited'); P.Close(); exit(Done());
    end;
    procedure ExtInsSelfNew(): Text
    var P: TestPage "RT Ext Card";
    begin
        Setup(); P.OpenNew(); P."Code".SetValue('N1');
        P.Name.SetValue('new'); exit(Done());
    end;
    procedure OwnNoSilentExtWrite(): Text
    var P: TestPage "RT Own No Card";
    begin
        Setup(); P.OpenNew(); P."Code".SetValue('N1');
        asserterror P.Name.SetValue('new'); exit(GetLastErrorCode());
    end;
    procedure OwnNoSilentExtClose(): Text
    var P: TestPage "RT Own No Card";
    begin
        Setup(); P.OpenNew(); P."Code".SetValue('N1'); P.Close(); exit(Done());
    end;
    procedure ExtListInsSelfNew(): Text
    var P: TestPage "RT Ext List";
    begin
        Setup(); P.OpenNew(); P."Code".SetValue('N1');
        P.Name.SetValue('new'); P.Close(); exit(Done());
    end;
    procedure NamedSelfNew(): Text
    var P: TestPage "RT Named Self Card";
    begin
        Setup(); P.OpenNew(); P."Code".SetValue('N1'); P.Name.SetValue('new'); P.Close(); exit(Done());
    end;
    procedure NamedSelfTrueNew(): Text
    var P: TestPage "RT Named Self True Card";
    begin
        Setup(); P.OpenNew(); P."Code".SetValue('N1'); P.Name.SetValue('new'); P.Close(); exit(Done());
    end;
    procedure NamedUnsetRaisedEdit(): Text
    var P: TestPage "RT Named Unset Card";
    begin
        Setup(); P.OpenEdit(); P.GoToKey('R1'); asserterror P.Name.SetValue('0123456789012345678901234567890123456789');
        P.Name.SetValue('edited'); P.Close(); exit(Done());
    end;
    procedure NamedSetRaisedEdit(): Text
    var P: TestPage "RT Named Set Card";
    begin
        Setup(); P.OpenEdit(); P.GoToKey('R1'); asserterror P.Name.SetValue('0123456789012345678901234567890123456789');
        P.Name.SetValue('edited'); P.Close(); exit(Done());
    end;
    procedure NamedUnsetStoredChangedEdit(): Text
    var P: TestPage "RT Named Unset Card"; Row: Record "RT Row";
    begin
        Setup(); P.OpenEdit(); P.GoToKey('R1');
        Row.Get('R1'); Row.Name := 'other'; Row.Modify(false);
        P.Name.SetValue('edited'); P.Close(); exit(Done());
    end;
    procedure CondStoredRowChangedAfterValue(): Text
    var P: TestPage "RT Cond Card"; Row: Record "RT Row";
    begin
        Setup(); P.OpenEdit(); P.GoToKey('R1'); P.Name.SetValue('edited');
        Row.Get('R1'); Row.Name := 'other'; Row.Modify(false);
        P.Close(); exit(Done());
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
    // Same behavior as the corpus case MMFixNoBranch.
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

/// A value BC shows for the shape, served as a flagged pass (assumption `page-trigger-answer-starts-yes`).
fn served(proc: &str, want: &str) {
    take_hits();
    assert_eq!(text(run_in(SRC, "T", proc)), want, "{proc}");
    assert_eq!(take_hits(), vec![Assumption::PageTriggerAnswerStartsYes], "{proc}");
}

/// Each value is BC's, measured with a standalone app (corpus PR 3020, 28 series container): the cell has the name of the
/// procedure.
#[test]
fn measured_neighbors_are_served() {
    let edited = "R1=edited R2=second (2 rows)";
    let saved = format!("M R1 edited; T-mod R1 edited; | {edited}");
    let inserted = "I N1 ; T-ins N1 ; M N1 new; T-mod N1 new; | N1=new R1=start R2=second (3 rows)";
    for (proc, want) in [
        ("CondListModifyNext", saved.as_str()),
        ("CondModifyAction", &saved),
        ("CondModifyOpenView", &saved),
        (
            "SideCondNew",
            &inserted
                .replace("T-ins N1 ", "T-ins N1 touched")
                .replace("new; T-mod N1 new; | N1=new", "new; T-mod N1 touched; | N1=touched"),
        ),
        (
            "SideCondEdit",
            "M R1 edited; T-mod R1 touched; | R1=touched R2=second (2 rows)",
        ),
        (
            "ExitTrueInsModifyNew",
            &inserted.replace("T-ins N1 ", "T-ins N1 by insert"),
        ),
        ("ModModeCondEdit", "M R1 edited; | edited"),
        (
            "CondModifyLastNext",
            "M R2 edited; T-mod R2 edited; | R1=start R2=edited (2 rows)",
        ),
        (
            "CondModifyOnlyRowNext",
            "M R1 edited; T-mod R1 edited; | R1=edited (1 rows)",
        ),
        (
            "CondInsertLastNext",
            "I Z1 ; T-ins Z1 ; M Z1 new; T-mod Z1 new; | R1=start R2=second Z1=new (3 rows)",
        ),
        (
            "CondTouchEdit",
            "M R2 edited; T-mod R2 edited; | R1=cu R2=edited (2 rows)",
        ),
        ("MMFixNoBranch", "M mode=0 name=edited; | R1=edited R2=second"),
        ("MMTrigField", "M mode=4 name=edited; | R1=trig R2=second"),
        ("MMTrigAssign", "M mode=2 name=edited; | R1=start R2=second"),
        ("MMOneNoBranch", "M mode=0 name=edited; | R1=edited R2=second"),
        ("MMArgAssign", "M mode=2 name=Yes; | R1=edited R2=second"),
        ("CondGoToKeyMissClose", &saved),
        ("CondGoToKeyMissNext", &saved),
        ("MMFixGoToKeyMiss", "M mode=2 name=edited; | R1=start R2=second"),
        ("MMFixOtherRowChanged", "M mode=2 name=edited; | R1=start R2=other"),
    ] {
        served(proc, want);
    }
}

/// A later call after the vetoed insert of a SetValue is refused.
#[test]
fn a_call_after_the_vetoed_insert_is_refused() {
    for proc in ["FalseInsertThenAgain", "FalseInsertThenClose"] {
        refused(proc, "after its OnInsertRecord vetoed the insert");
    }
}

/// A named return value that ends false is a No on every page (corpus PR 3020), also after the body stored the row itself.
#[test]
fn a_named_no_is_served_outside_the_pinned_card() {
    served("FalseInsertKeyOnlyClose", "I N1 ; | R1=start R2=second (2 rows)");
    served("CondNamedModifyNext", "M R1 edited; | R1=start R2=second (2 rows)");
    served("InsSelfFalseNew", "I N1 ; | N1=new R1=start R2=second (3 rows)");
    served("ModSelfFalseEdit", "| R1=edited R2=second (2 rows)");
    served("NamedFalseExitEdit", "M R1 veto; | R1=start R2=second (2 rows)");
    served("FalseGoToKeyMissClose", "M R1 edited; | R1=start R2=second (2 rows)");
}

/// The body stored the row itself and answers Yes: the platform's insert meets a duplicate, which BC reports as a
/// TestValidation error (corpus PR 3020, OwnInsertThenYesAlreadyExistsOnPage and OwnInsertThenYesAlreadyExistsOnExtension; a
/// list as the standalone cells `c.I.List`).
#[test]
fn a_yes_after_the_body_stored_the_row_is_a_duplicate() {
    for proc in [
        "InsSelfCondNew",
        "ArgCallCondNew",
        "NamedSelfNew",
        "ExtListInsSelfNew",
        "ExtInsSelfNew",
    ] {
        let r = run_in(SRC, "T", proc);
        assert!(
            matches!(&r, Err(Signal::Error(e)) if e.code == "TestValidation" && e.message.contains("already exists")),
            "{proc}: {r:?}"
        );
    }
}

/// A page extension whose `exit(value)` did not run answers Yes too.
#[test]
fn an_extension_whose_exit_did_not_run_saves() {
    served(
        "ExtModifyClose",
        "M R1 edited; T-mod R1 edited; | R1=edited R2=second (2 rows)",
    );
}

/// The page's own trigger says No on a Card and the extension states nothing: the row is not stored. At the write BC
/// raises the filtered-view error, at Close nothing (corpus PR 3020; standalone cells `exitfalse+none:N k1 nb`, `N k1 C`).
#[test]
fn an_own_no_beside_a_silent_extension_raises_at_the_write() {
    assert_eq!(text(run_in(SRC, "T", "OwnNoSilentExtWrite")), "TestValidation");
    assert_eq!(
        text(run_in(SRC, "T", "OwnNoSilentExtClose")),
        "| R1=start R2=second (2 rows)"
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

/// A named return value that no `:=` reached is Yes, also after an earlier call on the page raised.
#[test]
fn a_named_value_that_stayed_preset_saves() {
    served(
        "NamedUnsetRaisedEdit",
        "T-mod R1 edited; | R1=edited R2=second (2 rows)",
    );
}

/// A named return value reads Yes on the path that runs, whatever another branch of the body does with it (corpus PR 3020,
/// cells Modify_NamedReadFirst_ReadsYes and Insert_NamedAssignmentNotRun_Saves; the body has a `not Ok` branch there too).
#[test]
fn a_named_value_reads_yes_beside_a_branch_that_negates_it() {
    let saved = "T-mod R1 edited; | R1=edited R2=second (2 rows)";
    served("ModeRead", &format!("true; {saved}"));
    served("ModeNoneRuns", saved);
    served("ExtModeRead", &format!("true; {saved}"));
}

/// Where the preset is not read, the pass stays clean, as on main.
#[test]
fn a_named_value_whose_preset_is_not_read_stays_clean() {
    let saved = "T-mod R1 edited; | R1=edited R2=second (2 rows)";
    clean("ModeAssign", saved);
    clean("ModeAssignThenRead", &format!("true; {saved}"));
    clean("ExtModeNoneRuns", saved);
}

/// `Ok := not Ok;` that runs gives No: BC vetoes (corpus PR 3020, cell Modify_NamedNegated_Vetoes), main saved the row. The
/// page refuses as for every named No outside the pinned cells, and so does a page extension whose No comes after a read
/// of the preset (cell Modify_NamedNegatedInExtension_Vetoes). An extension's No that reads nothing is not read, as on main.
#[test]
fn a_negated_preset_is_a_named_no() {
    for proc in ["ModeNot", "ExtModeNot", "ExtModeReadThenFalse", "ExtModeFalse"] {
        served(proc, "| R1=start R2=second (2 rows)");
    }
}

/// The controls of the test above: `Ok := true` ran, so the value is the trigger's own and the answer is main's.
#[test]
fn an_assigned_named_yes_is_served_in_the_same_shapes() {
    // The insert of the row the trigger stored itself: standalone cell `b.I.O.selfsave.n.settrue`, `N k1 nb C`.
    let r = run_in(SRC, "T", "NamedSelfTrueNew");
    assert!(
        matches!(&r, Err(Signal::Error(e)) if e.code == "TestValidation" && e.message.contains("already exists")),
        "{r:?}"
    );
    clean("NamedSetRaisedEdit", "T-mod R1 edited; | R1=edited R2=second (2 rows)");
}

/// Test code wrote the row after GoToKey, then the page saves with the preset Yes: BC raises the stale-write error
/// (corpus PR 3020, `CondStoredRowChangedEdit`).
#[test]
fn a_row_test_code_changed_raises_not_up_to_date() {
    take_hits();
    let r = run_in(SRC, "T", "CondStoredRowChangedEdit");
    assert!(
        matches!(&r, Err(Signal::Error(e)) if e.message.contains("information on the page is not up-to-date")),
        "{r:?}"
    );
    assert_eq!(
        take_hits(),
        vec![
            Assumption::CloseSaveErrorPageTypes,
            Assumption::PageTriggerAnswerStartsYes
        ]
    );
}

/// Another test-changed row is not measured: it keeps main's answer (a refusal, or the extension's veto).
#[test]
fn another_row_test_code_changed_keeps_mains_answer() {
    refused("CondStoredRowChangedAfterValue", "without running its exit(value)");
    refused("NamedUnsetStoredChangedEdit", "named return value set to false");
    let r = text(run_in(SRC, "T", "ExtStoredRowChangedEdit"));
    assert!(r.ends_with("| R1=other R2=second (2 rows)"), "{r}");
}

/// A No that main did not know, at a move: the page types end differently in BC, so the call is refused.
#[test]
fn a_veto_at_a_move_is_refused() {
    refused(
        "DelayedVetoNext",
        "at a call other than Close, New or a built-in action",
    );
}
