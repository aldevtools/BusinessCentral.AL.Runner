// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/currpage/currpage-update-method
// Scope: in-scope
// Fixtures used: Probe Observer (69160)
// Probe: which rows a TestPage list holds after a header control's OnValidate saves, filters and calls CurrPage.Update(false) (al-runner issue 6924).
// Object ids 50970 to 50976 (tables 50970 to 50972, pages 50970 and 50971, codeunits 50971 to 50976).
// BC versions: 27, 28, 29
// Measured (BC 27.5, 28.5 and 29.0 standalone, equal on all three; the CI run of this file's pull request is the evidence): 238 cells over
//   (a) the TestPage calls before the measured SetValue (Last, Next, Previous, First, GoToKey, other header writes, DeleteAll of another table),
//   (b) who set a filter that stood before it (OnInit, OnOpenPage, subscriber, row trigger, SourceTableView, TestPage filter),
//   (c) what an earlier header OnValidate did. The measured OnValidate is always SaveRecord, SetFilter in filter group 0, Update(false).
//   Rows 1 to 6 with Tag A to F. Calls in a test name and CLAIM: L Last, N Next, P Previous, F First, G GoToKey(3), R a value read,
//   W another header SetValue, X DeleteAll of the log table, K... an earlier header control. Log: M = the measured OnValidate, C = OnAfterGetCurrRecord.
// Not measured: other page types; a measured OnValidate other than the one above; OpenNew; page parts; page extensions;
//   OpenView crossed, for most cells, with earlier controls and log gaps; a case that tells whether an OnValidate that
//   leaves the filters as they were makes the page read its rows again.

// local object: probe shape of its own (row triggers, header controls and source filters vary per cell)
table 50970 "NB SQO Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Integer) { }
        field(2; Tag; Code[10]) { }
        field(3; Grp; Code[10]) { }
        field(4; Other; Code[10]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

// local object: probe shape of its own (row triggers, header controls and source filters vary per cell)
table 50971 "NB SQO Log"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { AutoIncrement = true; }
        field(2; Line; Text[250]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

// local object: probe shape of its own (row triggers, header controls and source filters vary per cell)
table 50972 "NB SQO Cfg"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; PK; Code[10]) { }
        field(2; Src; Integer) { }
        field(3; FGroup; Integer) { }
    }
    keys
    {
        key(PK; PK) { Clustered = true; }
    }
}

// Src: 1 = OnOpenPage, 2 = OnInit, 3 = OnOpenPage subscriber, 4 = OnAfterGetCurrRecord.
// local object: probe shape of its own (row triggers, header controls and source filters vary per cell)
codeunit 50971 "NB SQO Log Mgt"
{
    procedure Add(Value: Text)
    var
        Log: Record "NB SQO Log";
    begin
        Log.Line := CopyStr(Value, 1, 250);
        Log.Insert();
    end;

    procedure Take() Result: Text
    var
        Log: Record "NB SQO Log";
    begin
        if Log.FindSet() then
            repeat
                if Result <> '' then
                    Result += ';';
                Result += Log.Line;
            until Log.Next() = 0;
        Log.DeleteAll();
    end;

    procedure Clear()
    var
        Log: Record "NB SQO Log";
    begin
        Log.DeleteAll();
    end;

    // Six rows 1..6 with Tag A..F. HideA: row A has Grp H, every other row Grp S.
    procedure Seed(Src: Integer; FGroup: Integer; HideA: Boolean)
    var
        Row: Record "NB SQO Row";
        Cfg: Record "NB SQO Cfg";
        I: Integer;
    begin
        Row.DeleteAll();
        for I := 1 to 6 do begin
            Row."No." := I;
            Row.Tag := CopyStr(CopyStr('ABCDEF', I, 1), 1, 10);
            Row.Grp := 'S';
            if HideA and (I = 1) then
                Row.Grp := 'H';
            Row.Other := 'O';
            Row.Insert();
        end;
        Cfg.DeleteAll();
        Cfg.PK := '';
        Cfg.Src := Src;
        Cfg.FGroup := FGroup;
        Cfg.Insert();
    end;

    procedure SourceFilter(var Row: Record "NB SQO Row"; Src: Integer)
    var
        Cfg: Record "NB SQO Cfg";
    begin
        if not Cfg.Get('') then
            exit;
        if (Cfg.Src = 5) and (Src = 1) then begin
            Row.SetRange(Grp);
            exit;
        end;
        if (Cfg.Src <> Src) and not ((Cfg.Src = 5) and (Src = 2)) then
            exit;
        Row.FilterGroup(Cfg.FGroup);
        Row.SetRange(Grp, 'S');
        Row.FilterGroup(0);
    end;
}

// local object: probe shape of its own (row triggers, header controls and source filters vary per cell)
codeunit 50972 "NB SQO Sub"
{
    [EventSubscriber(ObjectType::Page, Page::"NB SQO List", 'OnOpenPageEvent', '', false, false)]
    local procedure OnOpen(var Rec: Record "NB SQO Row")
    var
        Log: Codeunit "NB SQO Log Mgt";
    begin
        Log.SourceFilter(Rec, 3);
    end;
}

// local object: probe shape of its own (row triggers, header controls and source filters vary per cell)
page 50970 "NB SQO List"
{
    Caption = 'SQ List';
    DelayedInsert = true;
    PageType = List;
    SourceTable = "NB SQO Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                Caption = 'General';
                field(WBase; WBase)
                {
                    ApplicationArea = All;
                    Caption = 'WBase';

                    trigger OnValidate()
                    var
                        Log: Codeunit "NB SQO Log Mgt";
                    begin
                        CurrPage.SaveRecord();
                        Rec.SetFilter(Other, '<>%1', WBase);
                        CurrPage.Update(false);
                    end;
                }
                field(KStore; KStore)
                {
                    ApplicationArea = All;
                    Caption = 'KStore';

                    trigger OnValidate()
                    var
                        Log: Codeunit "NB SQO Log Mgt";
                    begin
                        Log.Add('K:' + Rec.Tag);
                    end;
                }
                field(KNoTrig; KNoTrig)
                {
                    ApplicationArea = All;
                    Caption = 'KNoTrig';
                }
                field(KSave; KSave)
                {
                    ApplicationArea = All;
                    Caption = 'KSave';

                    trigger OnValidate()
                    var
                        Log: Codeunit "NB SQO Log Mgt";
                    begin
                        CurrPage.SaveRecord();
                    end;
                }
                field(KUpdTrue; KUpdTrue)
                {
                    ApplicationArea = All;
                    Caption = 'KUpdTrue';

                    trigger OnValidate()
                    var
                        Log: Codeunit "NB SQO Log Mgt";
                    begin
                        CurrPage.Update(true);
                    end;
                }
                field(KUpdFalse; KUpdFalse)
                {
                    ApplicationArea = All;
                    Caption = 'KUpdFalse';

                    trigger OnValidate()
                    var
                        Log: Codeunit "NB SQO Log Mgt";
                    begin
                        CurrPage.Update(false);
                    end;
                }
                field(KFindLast; KFindLast)
                {
                    ApplicationArea = All;
                    Caption = 'KFindLast';

                    trigger OnValidate()
                    var
                        Log: Codeunit "NB SQO Log Mgt";
                    begin
                        Rec.FindLast();
                    end;
                }
                field(KGet; KGet)
                {
                    ApplicationArea = All;
                    Caption = 'KGet';

                    trigger OnValidate()
                    var
                        Log: Codeunit "NB SQO Log Mgt";
                    begin
                        Rec.Get(3);
                    end;
                }
                field(KFilt; KFilt)
                {
                    ApplicationArea = All;
                    Caption = 'KFilt';

                    trigger OnValidate()
                    var
                        Log: Codeunit "NB SQO Log Mgt";
                    begin
                        Rec.SetFilter(Other, '<>%1', KFilt);
                    end;
                }
                field(KSaveUpd; KSaveUpd)
                {
                    ApplicationArea = All;
                    Caption = 'KSaveUpd';

                    trigger OnValidate()
                    var
                        Log: Codeunit "NB SQO Log Mgt";
                    begin
                        CurrPage.SaveRecord();
                        CurrPage.Update(false);
                    end;
                }
                field(Measured; Measured)
                {
                    ApplicationArea = All;
                    Caption = 'Measured';

                    trigger OnValidate()
                    var
                        Log: Codeunit "NB SQO Log Mgt";
                    begin
                        Log.Add('M:start ' + Rec.Tag);
                        CurrPage.SaveRecord();
                        Rec.SetFilter(Tag, Measured);
                        CurrPage.Update(false);
                        Log.Add('M:done ' + Rec.Tag);
                    end;
                }
            }
            repeater(Control1)
            {
                ShowCaption = false;
                field(Tag; Rec.Tag) { ApplicationArea = All; }
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Grp; Rec.Grp) { ApplicationArea = All; }
            }
        }
    }

    trigger OnInit()
    var
        Log: Codeunit "NB SQO Log Mgt";
    begin
        Log.SourceFilter(Rec, 2);
    end;

    trigger OnOpenPage()
    var
        Log: Codeunit "NB SQO Log Mgt";
    begin
        Log.SourceFilter(Rec, 1);
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NB SQO Log Mgt";
    begin
        Log.SourceFilter(Rec, 4);
        Log.Add('C:' + Rec.Tag);
    end;

    var
        WBase: Code[50];
        KStore: Code[50];
        KNoTrig: Code[50];
        KSave: Code[50];
        KUpdTrue: Code[50];
        KUpdFalse: Code[50];
        KFindLast: Code[50];
        KGet: Code[50];
        KFilt: Code[50];
        KSaveUpd: Code[50];
        Measured: Code[50];
}

// local object: probe shape of its own (row triggers, header controls and source filters vary per cell)
page 50971 "NB SQO List View"
{
    Caption = 'SQ List View';
    DelayedInsert = true;
    PageType = List;
    SourceTable = "NB SQO Row";
    SourceTableView = where(Grp = const('S'));
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                Caption = 'General';
                field(WBase; WBase)
                {
                    ApplicationArea = All;
                    Caption = 'WBase';

                    trigger OnValidate()
                    var
                        Log: Codeunit "NB SQO Log Mgt";
                    begin
                        CurrPage.SaveRecord();
                        Rec.SetFilter(Other, '<>%1', WBase);
                        CurrPage.Update(false);
                    end;
                }
                field(KStore; KStore)
                {
                    ApplicationArea = All;
                    Caption = 'KStore';

                    trigger OnValidate()
                    var
                        Log: Codeunit "NB SQO Log Mgt";
                    begin
                        Log.Add('K:' + Rec.Tag);
                    end;
                }
                field(KNoTrig; KNoTrig)
                {
                    ApplicationArea = All;
                    Caption = 'KNoTrig';
                }
                field(KSave; KSave)
                {
                    ApplicationArea = All;
                    Caption = 'KSave';

                    trigger OnValidate()
                    var
                        Log: Codeunit "NB SQO Log Mgt";
                    begin
                        CurrPage.SaveRecord();
                    end;
                }
                field(KUpdTrue; KUpdTrue)
                {
                    ApplicationArea = All;
                    Caption = 'KUpdTrue';

                    trigger OnValidate()
                    var
                        Log: Codeunit "NB SQO Log Mgt";
                    begin
                        CurrPage.Update(true);
                    end;
                }
                field(KUpdFalse; KUpdFalse)
                {
                    ApplicationArea = All;
                    Caption = 'KUpdFalse';

                    trigger OnValidate()
                    var
                        Log: Codeunit "NB SQO Log Mgt";
                    begin
                        CurrPage.Update(false);
                    end;
                }
                field(KFindLast; KFindLast)
                {
                    ApplicationArea = All;
                    Caption = 'KFindLast';

                    trigger OnValidate()
                    var
                        Log: Codeunit "NB SQO Log Mgt";
                    begin
                        Rec.FindLast();
                    end;
                }
                field(KGet; KGet)
                {
                    ApplicationArea = All;
                    Caption = 'KGet';

                    trigger OnValidate()
                    var
                        Log: Codeunit "NB SQO Log Mgt";
                    begin
                        Rec.Get(3);
                    end;
                }
                field(KFilt; KFilt)
                {
                    ApplicationArea = All;
                    Caption = 'KFilt';

                    trigger OnValidate()
                    var
                        Log: Codeunit "NB SQO Log Mgt";
                    begin
                        Rec.SetFilter(Other, '<>%1', KFilt);
                    end;
                }
                field(KSaveUpd; KSaveUpd)
                {
                    ApplicationArea = All;
                    Caption = 'KSaveUpd';

                    trigger OnValidate()
                    var
                        Log: Codeunit "NB SQO Log Mgt";
                    begin
                        CurrPage.SaveRecord();
                        CurrPage.Update(false);
                    end;
                }
                field(Measured; Measured)
                {
                    ApplicationArea = All;
                    Caption = 'Measured';

                    trigger OnValidate()
                    var
                        Log: Codeunit "NB SQO Log Mgt";
                    begin
                        Log.Add('M:start ' + Rec.Tag);
                        CurrPage.SaveRecord();
                        Rec.SetFilter(Tag, Measured);
                        CurrPage.Update(false);
                        Log.Add('M:done ' + Rec.Tag);
                    end;
                }
            }
            repeater(Control1)
            {
                ShowCaption = false;
                field(Tag; Rec.Tag) { ApplicationArea = All; }
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Grp; Rec.Grp) { ApplicationArea = All; }
            }
        }
    }

    trigger OnInit()
    var
        Log: Codeunit "NB SQO Log Mgt";
    begin
        Log.SourceFilter(Rec, 2);
    end;

    trigger OnOpenPage()
    var
        Log: Codeunit "NB SQO Log Mgt";
    begin
        Log.SourceFilter(Rec, 1);
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NB SQO Log Mgt";
    begin
        Log.SourceFilter(Rec, 4);
        Log.Add('C:' + Rec.Tag);
    end;

    var
        WBase: Code[50];
        KStore: Code[50];
        KNoTrig: Code[50];
        KSave: Code[50];
        KUpdTrue: Code[50];
        KUpdFalse: Code[50];
        KFindLast: Code[50];
        KGet: Code[50];
        KFilt: Code[50];
        KSaveUpd: Code[50];
        Measured: Code[50];
}

// local object: probe shape of its own (row triggers, header controls and source filters vary per cell)
codeunit 50974 "NB SQO Source Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "NP Observer";
        Log: Codeunit "NB SQO Log Mgt";






    // CLAIM: TestPage opened with OpenEdit, calls before the measured header SetValue 'N', row A hidden by a filter of OnOpenPage in filter group 0, filter outcome 'leaves': the log, the rows the page stands on, First(), the rows and Next() twice are as the Expect line states.
    [Test]
    procedure SQ_B_OnOpen0_N_leaves_Edit()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(false, 1, 0, true, false, 'N', 'leaves'));
        Observer.Expect('cell', 'at=C|v=<>C|log=M:start C;M:done C;C:D|cur=D|first=true:B:C:B|rows=BDEF|next=true:E:C:E|next2=true:F:C:F');
        Observer.Verify();
    end;








    // CLAIM: TestPage opened with OpenEdit, calls before the measured header SetValue 'N', row A hidden by a filter of OnOpenPage in filter group 2, filter outcome 'leaves': the log, the rows the page stands on, First(), the rows and Next() twice are as the Expect line states.
    [Test]
    procedure SQ_B_OnOpen2_N_leaves_Edit()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(false, 1, 2, true, false, 'N', 'leaves'));
        Observer.Expect('cell', 'at=C|v=<>C|log=M:start C;M:done C;C:D|cur=D|first=true:B:C:B|rows=BDEF|next=true:E:C:E|next2=true:F:C:F');
        Observer.Verify();
    end;















    // CLAIM: TestPage opened with OpenEdit, calls before the measured header SetValue 'N', row A hidden by a filter of OnInit in filter group 2, filter outcome 'leaves': the log, the rows the page stands on, First(), the rows and Next() twice are as the Expect line states.
    [Test]
    procedure SQ_B_OnInit2_N_leaves_Edit()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(false, 2, 2, true, false, 'N', 'leaves'));
        Observer.Expect('cell', 'at=C|v=<>C|log=M:start C;M:done C;C:D|cur=D|first=true:B:C:B|rows=BDEF|next=true:E:C:E|next2=true:F:C:F');
        Observer.Verify();
    end;








    // CLAIM: TestPage opened with OpenEdit, calls before the measured header SetValue 'N', row A hidden by a filter of an OnOpenPage subscriber in filter group 0, filter outcome 'leaves': the log, the rows the page stands on, First(), the rows and Next() twice are as the Expect line states.
    [Test]
    procedure SQ_B_Sub0_N_leaves_Edit()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(false, 3, 0, true, false, 'N', 'leaves'));
        Observer.Expect('cell', 'at=C|v=<>C|log=M:start C;M:done C;C:D|cur=D|first=true:B:C:B|rows=BDEF|next=true:E:C:E|next2=true:F:C:F');
        Observer.Verify();
    end;








    // CLAIM: TestPage opened with OpenEdit, calls before the measured header SetValue 'N', row A hidden by a filter of an OnOpenPage subscriber in filter group 2, filter outcome 'leaves': the log, the rows the page stands on, First(), the rows and Next() twice are as the Expect line states.
    [Test]
    procedure SQ_B_Sub2_N_leaves_Edit()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(false, 3, 2, true, false, 'N', 'leaves'));
        Observer.Expect('cell', 'at=C|v=<>C|log=M:start C;M:done C;C:D|cur=D|first=true:B:C:B|rows=BDEF|next=true:E:C:E|next2=true:F:C:F');
        Observer.Verify();
    end;








    // CLAIM: TestPage opened with OpenEdit, calls before the measured header SetValue 'N', row A hidden by a filter of OnAfterGetCurrRecord in filter group 0, filter outcome 'leaves': the log, the rows the page stands on, First(), the rows and Next() twice are as the Expect line states.
    [Test]
    procedure SQ_B_RowTrig0_N_leaves_Edit()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(false, 4, 0, true, false, 'N', 'leaves'));
        Observer.Expect('cell', 'at=B|v=<>B|log=M:start B;M:done B;C:C|cur=C|first=true:C:|rows=CDEF|next=true:D:C:D|next2=true:E:C:E');
        Observer.Verify();
    end;








    // CLAIM: TestPage opened with OpenEdit, calls before the measured header SetValue 'N', row A hidden by a filter of OnAfterGetCurrRecord in filter group 2, filter outcome 'leaves': the log, the rows the page stands on, First(), the rows and Next() twice are as the Expect line states.
    [Test]
    procedure SQ_B_RowTrig2_N_leaves_Edit()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(false, 4, 2, true, false, 'N', 'leaves'));
        Observer.Expect('cell', 'at=B|v=<>B|log=M:start B;M:done B;C:C|cur=C|first=true:C:|rows=CDEF|next=true:D:C:D|next2=true:E:C:E');
        Observer.Verify();
    end;








    // CLAIM: TestPage opened with OpenEdit, calls before the measured header SetValue 'N', row A hidden by a filter the test sets on the TestPage, filter outcome 'leaves': the log, the rows the page stands on, First(), the rows and Next() twice are as the Expect line states.
    [Test]
    procedure SQ_B_TestFilter0_N_leaves_Edit()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(false, 0, 0, true, true, 'N', 'leaves'));
        Observer.Expect('cell', 'at=C|v=<>C|log=M:start C;M:done C;C:D|cur=D|first=true:B:C:B|rows=BDEF|next=true:E:C:E|next2=true:F:C:F');
        Observer.Verify();
    end;

    // Neighbor (review of runner PR 11255, HIGH 4): the same twin in the pinned call order (no earlier call) with a single-value
    // filter, which main serves. Expected: as with no source filter (SqoTests.al SQ_A_none_empty_Edit).
    [Test]
    procedure OnInit0_OnOpenRemoves_none_empty_Edit()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(false, 5, 0, false, false, '', 'empty'));
        Observer.Expect('cell', 'at=A|v=Q|log=M:start A;M:done A;C:;C:|cur=|first=false::|rows=|next=false::|next2=false::');
        Observer.Verify();
    end;

    // Neighbor (review of runner PR 11255, HIGH 4): OnInit sets a group 0 filter, OnOpenPage removes it. No filter stands.
    [Test]
    procedure OnInit0_OnOpenRemoves_N_leaves_Edit()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(false, 5, 0, true, false, 'N', 'leaves'));
        Observer.Expect('cell', 'at=B|v=<>B|log=M:start B;M:done B;C:C|cur=C|first=true:A:C:A|rows=ACDEF|next=true:D:C:D|next2=true:E:C:E');
        Observer.Verify();
    end;

    // CLAIM: TestPage opened with OpenEdit, calls before the measured header SetValue 'N', row A hidden by a filter of OnInit in filter group 0, filter outcome 'leaves': the log, the rows the page stands on, First(), the rows and Next() twice are as the Expect line states.
    [Test]
    procedure SQ_B_OnInit0_N_leaves_Edit()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(false, 2, 0, true, false, 'N', 'leaves'));
        Observer.Expect('cell', 'at=B|v=<>B|log=M:start B;M:done B;C:C|cur=C|first=true:A:C:A|rows=ACDEF|next=true:D:C:D|next2=true:E:C:E');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_B_OnOpen0_N_leaves_View()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(true, 1, 0, true, false, 'N', 'leaves'));
        Observer.Expect('cell', 'at=C|v=<>C|log=M:start C;M:done C;C:D|cur=D|first=true:B:C:B|rows=BDEF|next=true:E:C:E|next2=true:F:C:F');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_B_OnOpen2_N_leaves_View()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(true, 1, 2, true, false, 'N', 'leaves'));
        Observer.Expect('cell', 'at=C|v=<>C|log=M:start C;M:done C;C:D|cur=D|first=true:B:C:B|rows=BDEF|next=true:E:C:E|next2=true:F:C:F');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_B_OnInit2_N_leaves_View()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(true, 2, 2, true, false, 'N', 'leaves'));
        Observer.Expect('cell', 'at=C|v=<>C|log=M:start C;M:done C;C:D|cur=D|first=true:B:C:B|rows=BDEF|next=true:E:C:E|next2=true:F:C:F');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_B_Sub0_N_leaves_View()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(true, 3, 0, true, false, 'N', 'leaves'));
        Observer.Expect('cell', 'at=C|v=<>C|log=M:start C;M:done C;C:D|cur=D|first=true:B:C:B|rows=BDEF|next=true:E:C:E|next2=true:F:C:F');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_B_Sub2_N_leaves_View()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(true, 3, 2, true, false, 'N', 'leaves'));
        Observer.Expect('cell', 'at=C|v=<>C|log=M:start C;M:done C;C:D|cur=D|first=true:B:C:B|rows=BDEF|next=true:E:C:E|next2=true:F:C:F');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_B_RowTrig0_N_leaves_View()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(true, 4, 0, true, false, 'N', 'leaves'));
        Observer.Expect('cell', 'at=B|v=<>B|log=M:start B;M:done B;C:C|cur=C|first=true:C:|rows=CDEF|next=true:D:C:D|next2=true:E:C:E');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_B_RowTrig2_N_leaves_View()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(true, 4, 2, true, false, 'N', 'leaves'));
        Observer.Expect('cell', 'at=B|v=<>B|log=M:start B;M:done B;C:C|cur=C|first=true:C:|rows=CDEF|next=true:D:C:D|next2=true:E:C:E');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_B_TestFilter0_N_leaves_View()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(true, 0, 0, true, true, 'N', 'leaves'));
        Observer.Expect('cell', 'at=C|v=<>C|log=M:start C;M:done C;C:D|cur=D|first=true:B:C:B|rows=BDEF|next=true:E:C:E|next2=true:F:C:F');
        Observer.Verify();
    end;

    [Test]
    procedure OnInit0_OnOpenRemoves_none_empty_View()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(true, 5, 0, false, false, '', 'empty'));
        Observer.Expect('cell', 'at=A|v=Q|log=M:start A;M:done A|cur=|first=false::|rows=|next=false::|next2=false::');
        Observer.Verify();
    end;

    [Test]
    procedure OnInit0_OnOpenRemoves_N_leaves_View()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(true, 5, 0, true, false, 'N', 'leaves'));
        Observer.Expect('cell', 'at=B|v=<>B|log=M:start B;M:done B;C:C|cur=C|first=true:A:C:A|rows=ACDEF|next=true:D:C:D|next2=true:E:C:E');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_B_OnInit0_N_leaves_View()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(true, 2, 0, true, false, 'N', 'leaves'));
        Observer.Expect('cell', 'at=B|v=<>B|log=M:start B;M:done B;C:C|cur=C|first=true:A:C:A|rows=ACDEF|next=true:D:C:D|next2=true:E:C:E');
        Observer.Verify();
    end;

    local procedure Steps(var P: TestPage "NB SQO List"; Ops: Text)
    var
        Op: Text;
        Dummy: Text;
    begin
        foreach Op in Ops.Split(',') do
            case Op of
                '':
                    ;
                'L':
                    P.Last();
                'N':
                    P.Next();
                'P':
                    P.Previous();
                'F':
                    P.First();
                'G':
                    P.GoToKey(3);
                'R':
                    Dummy := P.Tag.Value();
                'X':
                    Log.Clear();
                'W':
                    P.WBase.SetValue('V');
                'KStore':
                P.KStore.SetValue('V');
            'KNoTrig':
                P.KNoTrig.SetValue('V');
            'KSave':
                P.KSave.SetValue('V');
            'KUpdTrue':
                P.KUpdTrue.SetValue('V');
            'KUpdFalse':
                P.KUpdFalse.SetValue('V');
            'KFindLast':
                P.KFindLast.SetValue('V');
            'KGet':
                P.KGet.SetValue('V');
            'KFilt':
                P.KFilt.SetValue('V');
            'KSaveUpd':
                P.KSaveUpd.SetValue('V');
            else
                    Error('APP unknown op %1', Op);
            end;
    end;

    local procedure MeasuredText(Outcome: Text; Current: Text): Text
    var
        Pos: Integer;
    begin
        if Current = '' then
            Current := 'A';
        case Outcome of
            'first':
                exit(Current + '..');
            'later':
                begin
                    Pos := StrPos('ABCDEF', Current);
                    if Pos > 1 then
                        Pos -= 1;
                    exit(CopyStr('ABCDEF', Pos, 1) + '..');
                end;
            'leaves':
                exit('<>' + Current);
            'empty':
                exit('Q');
            'same':
                exit('');
        end;
        Error('APP unknown outcome %1', Outcome);
    end;

    local procedure Cut(Full: Text): Text
    var
        Pos: Integer;
    begin
        Pos := StrPos(Full, 'M:start');
        if Pos = 0 then
            exit('noM ' + Full);
        exit(CopyStr(Full, Pos));
    end;

    local procedure Prep(var P: TestPage "NB SQO List"; ViewMode: Boolean; Src: Integer; FGroup: Integer; HideA: Boolean; TestFilter: Boolean; Ops: Text; Outcome: Text) Result: Text
    var
        Current: Text;
        Value: Text;
    begin
        Log.Seed(Src, FGroup, HideA);
        Log.Clear();
        if ViewMode then
            P.OpenView()
        else
            P.OpenEdit();
        if TestFilter then
            P.Filter.SetFilter(Grp, 'S');
        Steps(P, Ops);
        Current := P.Tag.Value();
        Value := MeasuredText(Outcome, Current);
        Result := 'at=' + Current + '|v=' + Value;
        P.Measured.SetValue(Value);
        Result += '|log=' + Cut(Log.Take()) + '|cur=' + P.Tag.Value();
    end;

    // One cell: two runs of the same steps. Run 1 reads First() with its log and every row; run 2 reads Next twice.
    local procedure Cell(ViewMode: Boolean; Src: Integer; FGroup: Integer; HideA: Boolean; TestFilter: Boolean; Ops: Text; Outcome: Text) Result: Text
    var
        P: TestPage "NB SQO List";
        P2: TestPage "NB SQO List";
        Rows: Text;
        Moved: Boolean;
    begin
        Result := Prep(P, ViewMode, Src, FGroup, HideA, TestFilter, Ops, Outcome);
        Moved := P.First();
        Result += '|first=' + Format(Moved, 0, 9) + ':' + P.Tag.Value() + ':' + Log.Take();
        if P.First() then
            repeat
                Rows += P.Tag.Value();
            until not P.Next();
        Result += '|rows=' + Rows;
        P.Close();
        Log.Clear();

        Prep(P2, ViewMode, Src, FGroup, HideA, TestFilter, Ops, Outcome);
        Log.Clear();
        Moved := P2.Next();
        Result += '|next=' + Format(Moved, 0, 9) + ':' + P2.Tag.Value() + ':' + Log.Take();
        Moved := P2.Next();
        Result += '|next2=' + Format(Moved, 0, 9) + ':' + P2.Tag.Value() + ':' + Log.Take();
        P2.Close();
    end;
}

// local object: probe shape of its own (row triggers, header controls and source filters vary per cell)
codeunit 50975 "NB SQO Table View Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "NP Observer";
        Log: Codeunit "NB SQO Log Mgt";






    // CLAIM: TestPage opened with OpenEdit, calls before the measured header SetValue 'N', row A hidden by the SourceTableView, filter outcome 'leaves': the log, the rows the page stands on, First(), the rows and Next() twice are as the Expect line states.
    [Test]
    procedure SQ_B_TableView0_N_leaves_Edit()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(false, 0, 0, true, false, 'N', 'leaves'));
        Observer.Expect('cell', 'at=C|v=<>C|log=M:start C;M:done C;C:D|cur=D|first=true:B:C:B|rows=BDEF|next=true:E:C:E|next2=true:F:C:F');
        Observer.Verify();
    end;



    [Test]
    procedure SQ_B_TableView0_N_leaves_View()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(true, 0, 0, true, false, 'N', 'leaves'));
        Observer.Expect('cell', 'at=C|v=<>C|log=M:start C;M:done C;C:D|cur=D|first=true:B:C:B|rows=BDEF|next=true:E:C:E|next2=true:F:C:F');
        Observer.Verify();
    end;

    local procedure Steps(var P: TestPage "NB SQO List View"; Ops: Text)
    var
        Op: Text;
        Dummy: Text;
    begin
        foreach Op in Ops.Split(',') do
            case Op of
                '':
                    ;
                'L':
                    P.Last();
                'N':
                    P.Next();
                'P':
                    P.Previous();
                'F':
                    P.First();
                'G':
                    P.GoToKey(3);
                'R':
                    Dummy := P.Tag.Value();
                'X':
                    Log.Clear();
                'W':
                    P.WBase.SetValue('V');
                'KStore':
                P.KStore.SetValue('V');
            'KNoTrig':
                P.KNoTrig.SetValue('V');
            'KSave':
                P.KSave.SetValue('V');
            'KUpdTrue':
                P.KUpdTrue.SetValue('V');
            'KUpdFalse':
                P.KUpdFalse.SetValue('V');
            'KFindLast':
                P.KFindLast.SetValue('V');
            'KGet':
                P.KGet.SetValue('V');
            'KFilt':
                P.KFilt.SetValue('V');
            'KSaveUpd':
                P.KSaveUpd.SetValue('V');
            else
                    Error('APP unknown op %1', Op);
            end;
    end;

    local procedure MeasuredText(Outcome: Text; Current: Text): Text
    var
        Pos: Integer;
    begin
        if Current = '' then
            Current := 'A';
        case Outcome of
            'first':
                exit(Current + '..');
            'later':
                begin
                    Pos := StrPos('ABCDEF', Current);
                    if Pos > 1 then
                        Pos -= 1;
                    exit(CopyStr('ABCDEF', Pos, 1) + '..');
                end;
            'leaves':
                exit('<>' + Current);
            'empty':
                exit('Q');
            'same':
                exit('');
        end;
        Error('APP unknown outcome %1', Outcome);
    end;

    local procedure Cut(Full: Text): Text
    var
        Pos: Integer;
    begin
        Pos := StrPos(Full, 'M:start');
        if Pos = 0 then
            exit('noM ' + Full);
        exit(CopyStr(Full, Pos));
    end;

    local procedure Prep(var P: TestPage "NB SQO List View"; ViewMode: Boolean; Src: Integer; FGroup: Integer; HideA: Boolean; TestFilter: Boolean; Ops: Text; Outcome: Text) Result: Text
    var
        Current: Text;
        Value: Text;
    begin
        Log.Seed(Src, FGroup, HideA);
        Log.Clear();
        if ViewMode then
            P.OpenView()
        else
            P.OpenEdit();
        if TestFilter then
            P.Filter.SetFilter(Grp, 'S');
        Steps(P, Ops);
        Current := P.Tag.Value();
        Value := MeasuredText(Outcome, Current);
        Result := 'at=' + Current + '|v=' + Value;
        P.Measured.SetValue(Value);
        Result += '|log=' + Cut(Log.Take()) + '|cur=' + P.Tag.Value();
    end;

    // One cell: two runs of the same steps. Run 1 reads First() with its log and every row; run 2 reads Next twice.
    local procedure Cell(ViewMode: Boolean; Src: Integer; FGroup: Integer; HideA: Boolean; TestFilter: Boolean; Ops: Text; Outcome: Text) Result: Text
    var
        P: TestPage "NB SQO List View";
        P2: TestPage "NB SQO List View";
        Rows: Text;
        Moved: Boolean;
    begin
        Result := Prep(P, ViewMode, Src, FGroup, HideA, TestFilter, Ops, Outcome);
        Moved := P.First();
        Result += '|first=' + Format(Moved, 0, 9) + ':' + P.Tag.Value() + ':' + Log.Take();
        if P.First() then
            repeat
                Rows += P.Tag.Value();
            until not P.Next();
        Result += '|rows=' + Rows;
        P.Close();
        Log.Clear();

        Prep(P2, ViewMode, Src, FGroup, HideA, TestFilter, Ops, Outcome);
        Log.Clear();
        Moved := P2.Next();
        Result += '|next=' + Format(Moved, 0, 9) + ':' + P2.Tag.Value() + ':' + Log.Take();
        Moved := P2.Next();
        Result += '|next2=' + Format(Moved, 0, 9) + ':' + P2.Tag.Value() + ':' + Log.Take();
        P2.Close();
    end;
}

// local object: probe shape of its own (row triggers, header controls and source filters vary per cell)
