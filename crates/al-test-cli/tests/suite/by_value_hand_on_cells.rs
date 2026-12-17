//! The callers, page types, page moves and row operations that have no cell of assumption `by-value-validate-hand-on` (corpus
//! PR 2060 at c8127ce14, ByValueHandOnTableProcedure.al and ByValueHandOnView.al, open) keep main's refusal, review round 5.
//! Every refused test holds a filter the by-value copy would lose.

use crate::record_copy_reports::{PASS, VIEW_REFUSED, check, run};

const SRC: &str = r##"
table 50320 "HC Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Status; Integer) { }
        field(3; Code; Code[10])
        {
            trigger OnValidate()
            begin
                Check(Rec);
            end;
        }
    }
    keys { key(PK; Id) { Clustered = true; } }

    trigger OnDelete()
    begin
        Validate(Code, 'X');
    end;

    trigger OnRename()
    var
        H: Codeunit "HC Helper";
    begin
        H.DoValidate(Rec);
    end;

    local procedure Check(Row: Record "HC Row")
    begin
        if Row.GetFilters() <> '' then
            Error('filtered');
    end;
}

codeunit 50321 "HC Runner"
{
    TableNo = "HC Row";

    trigger OnRun()
    begin
        Rec.Validate(Code, 'X');
    end;
}

page 50322 "HC List"
{
    PageType = List;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "HC Row";
    SourceTableView = where(Status = const(0));
    layout { area(Content) { repeater(Rows) { field(Id; Rec.Id) { } } } }
    actions
    {
        area(Processing)
        {
            action(ValidateCode)
            {
                trigger OnAction()
                begin
                    Rec.Validate(Code, 'X');
                end;
            }
            action(ValidateByValue)
            {
                trigger OnAction()
                var
                    H: Codeunit "HC Helper";
                begin
                    H.ByValue(Rec);
                end;
            }
            action(ValidateCopy)
            {
                trigger OnAction()
                var
                    R: Record "HC Row";
                begin
                    R.Copy(Rec);
                    R.Validate(Code, 'X');
                end;
            }
        }
    }
}

page 50323 "HC Plain List"
{
    PageType = List;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "HC Row";
    layout { area(Content) { repeater(Rows) { field(Id; Rec.Id) { } } } }
    actions
    {
        area(Processing)
        {
            action(ValidateCode)
            {
                trigger OnAction()
                begin
                    Rec.Validate(Code, 'X');
                end;
            }
        }
    }
}

page 50324 "HC Card"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "HC Row";
    layout { area(Content) { group(General) { field(Id; Rec.Id) { } field(Status; Rec.Status) { } } } }
    actions
    {
        area(Processing)
        {
            action(ValidateCode)
            {
                trigger OnAction()
                begin
                    Rec.Validate(Code, 'X');
                end;
            }
        }
    }
    trigger OnOpenPage()
    begin
        Rec.SetRange(Status, 0);
    end;
}

page 50399 "HC ByValue Card"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "HC Row";
    layout { area(Content) { group(General) { field(Id; Rec.Id) { } field(Status; Rec.Status) { } } } }
    actions
    {
        area(Processing)
        {
            action(ValidateByValue)
            {
                trigger OnAction()
                var
                    H: Codeunit "HC Helper";
                begin
                    H.ByValue(Rec);
                end;
            }
        }
    }
    trigger OnOpenPage()
    begin
        Rec.SetRange(Status, 0);
    end;
}

page 50325 "HC Worksheet"
{
    PageType = Worksheet;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "HC Row";
    SourceTableView = where(Status = const(0));
    layout { area(Content) { repeater(Rows) { field(Id; Rec.Id) { } } } }
    actions
    {
        area(Processing)
        {
            action(ValidateCode)
            {
                trigger OnAction()
                begin
                    Rec.Validate(Code, 'X');
                end;
            }
        }
    }
}

page 50326 "HC Plain Worksheet"
{
    PageType = Worksheet;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "HC Row";
    layout { area(Content) { repeater(Rows) { field(Id; Rec.Id) { } } } }
    actions
    {
        area(Processing)
        {
            action(ValidateCode)
            {
                trigger OnAction()
                begin
                    Rec.Validate(Code, 'X');
                end;
            }
        }
    }
}

page 50327 "HC List On Get"
{
    PageType = List;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "HC Row";
    SourceTableView = where(Status = const(0));
    layout { area(Content) { repeater(Rows) { field(Id; Rec.Id) { } } } }

    trigger OnAfterGetRecord()
    begin
        Rec.Validate(Code, 'X');
    end;
}

page 50328 "HC Temp Card"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "HC Row";
    SourceTableTemporary = true;
    layout { area(Content) { group(General) { field(Id; Rec.Id) { } } } }
    actions
    {
        area(Processing)
        {
            action(ValidateCode)
            {
                trigger OnAction()
                begin
                    Rec.Validate(Code, 'X');
                end;
            }
        }
    }
    trigger OnOpenPage()
    begin
        Rec.Id := 11;
        Rec.Insert();
        Rec.SetRange(Status, 0);
    end;
}


codeunit 50331 "HC Helper"
{
    procedure DoValidate(var R: Record "HC Row")
    begin
        R.Validate(Code, 'X');
    end;

    procedure ByValue(Row: Record "HC Row")
    begin
        Row.SetRange(Status, 0);
        Row.Validate(Code, 'X');
    end;
}

codeunit 50332 "HC Runner Helper"
{
    TableNo = "HC Row";

    trigger OnRun()
    var
        H: Codeunit "HC Helper";
    begin
        H.DoValidate(Rec);
    end;
}

page 50333 "HC Filtered List"
{
    PageType = List;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "HC Row";
    layout { area(Content) { repeater(Rows) { field(Id; Rec.Id) { } } } }
    actions
    {
        area(Processing)
        {
            action(ValidateCode)
            {
                trigger OnAction()
                begin
                    Rec.Validate(Code, 'X');
                end;
            }
        }
    }
    trigger OnOpenPage()
    begin
        Rec.SetRange(Status, 0);
    end;
}

page 50334 "HC Delayed Card"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "HC Row";
    DelayedInsert = true;
    layout { area(Content) { group(General) { field(Id; Rec.Id) { } field(Status; Rec.Status) { } } } }
    actions
    {
        area(Processing)
        {
            action(ValidateCode)
            {
                trigger OnAction()
                begin
                    Rec.Validate(Code, 'X');
                end;
            }
        }
    }
    trigger OnOpenPage()
    begin
        Rec.SetRange(Status, 0);
    end;
}

page 50335 "HC New Card"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "HC Row";
    layout { area(Content) { group(General) { field(Id; Rec.Id) { } field(Status; Rec.Status) { } } } }
    actions
    {
        area(Processing)
        {
            action(ValidateCode)
            {
                trigger OnAction()
                begin
                    Rec.Validate(Code, 'X');
                end;
            }
        }
    }
    trigger OnOpenPage()
    begin
        Rec.SetRange(Status, 0);
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Rec.Status := 0;
    end;
}

page 50336 "HC Insert Card"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "HC Row";
    layout { area(Content) { group(General) { field(Id; Rec.Id) { } field(Status; Rec.Status) { } } } }
    actions
    {
        area(Processing)
        {
            action(ValidateCode)
            {
                trigger OnAction()
                begin
                    Rec.Validate(Code, 'X');
                end;
            }
        }
    }
    trigger OnOpenPage()
    begin
        Rec.SetRange(Status, 0);
    end;

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        exit(false);
    end;
}


codeunit 50337 "HC Sub Flag"
{
    SingleInstance = true;

    var
        Armed: Boolean;

    procedure Arm()
    begin
        Armed := true;
    end;

    procedure Take(): Boolean
    begin
        if not Armed then
            exit(false);
        Armed := false;
        exit(true);
    end;
}

codeunit 50338 "HC Sub"
{
    [EventSubscriber(ObjectType::Page, Page::"HC Sub List", 'OnAfterGetRecordEvent', '', false, false)]
    local procedure AfterGetRecord(var Rec: Record "HC Row")
    var
        F: Codeunit "HC Sub Flag";
    begin
        if F.Take() then
            Rec.Validate(Code, 'X');
    end;

    [EventSubscriber(ObjectType::Page, Page::"HC Sub Card", 'OnInsertRecordEvent', '', false, false)]
    local procedure InsertRecord(var Rec: Record "HC Row"; BelowxRec: Boolean; var xRec: Record "HC Row"; var AllowInsert: Boolean)
    begin
        AllowInsert := true;
    end;
}

page 50339 "HC Sub List"
{
    PageType = List;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "HC Row";
    layout { area(Content) { repeater(Rows) { field(Id; Rec.Id) { } } } }
    trigger OnAfterGetRecord()
    begin
    end;

    trigger OnAfterGetCurrRecord()
    begin
    end;

    trigger OnOpenPage()
    begin
        Rec.SetRange(Status, 0);
    end;
}

page 50340 "HC Sub Card"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "HC Row";
    layout { area(Content) { group(General) { field(Id; Rec.Id) { } field(Status; Rec.Status) { } } } }
    actions
    {
        area(Processing)
        {
            action(ValidateCode)
            {
                trigger OnAction()
                begin
                    Rec.Validate(Code, 'X');
                end;
            }
        }
    }
    trigger OnOpenPage()
    begin
        Rec.SetRange(Status, 0);
    end;
}

page 50341 "HC Proc List"
{
    PageType = List;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "HC Row";
    layout { area(Content) { repeater(Rows) { field(Id; Rec.Id) { } } } }
    actions
    {
        area(Processing)
        {
            action(ValidateViaProc)
            {
                trigger OnAction()
                begin
                    ValidateHere();
                end;
            }
        }
    }
    trigger OnOpenPage()
    begin
        Rec.SetRange(Status, 0);
    end;

    local procedure ValidateHere()
    begin
        Rec.Validate(Code, 'X');
    end;
}

codeunit 50329 "HC Test"
{
    Subtype = Test;

    local procedure Seed()
    var
        R: Record "HC Row";
    begin
        R.DeleteAll();
        R.Id := 1;
        R.Insert();
        R.Id := 2;
        R.Insert();
        R.Id := 3;
        R.Status := 1;
        R.Insert();
    end;

    local procedure Filtered(var R: Record "HC Row")
    begin
        Seed();
        R.SetRange(Status, 0);
    end;

    // ---- The statement runs in code no cell has (a table's OnDelete, a codeunit's OnRun, a page's OnAfterGetRecord).
    [Test]
    procedure Caller_TableOnDelete_Runs()
    var
        R: Record "HC Row";
    begin
        Filtered(R);
        R.FindFirst();
        R.Delete(true);
    end;

    [Test]
    procedure Caller_CodeunitOnRun_Runs()
    var
        R: Record "HC Row";
    begin
        Filtered(R);
        R.FindFirst();
        Codeunit.Run(Codeunit::"HC Runner", R);
    end;

    [Test]
    procedure Caller_PageOnAfterGetRecord_Refused()
    var
        P: TestPage "HC List On Get";
    begin
        Seed();
        P.OpenEdit();
    end;

    // ---- The statement is the one-argument Validate, with the field assigned first.
    [Test]
    procedure OneArgumentValidate_FindLast_Runs()
    var
        R: Record "HC Row";
    begin
        Filtered(R);
        R.FindLast();
        R.Code := 'X';
        R.Validate(Code);
    end;

    // ---- Row operations no cell has: a Next that moves after Get, after Find('<'); a Find without an argument.
    [Test]
    procedure GetThenNext_Refused()
    var
        R: Record "HC Row";
    begin
        Filtered(R);
        R.Get(1);
        R.Next();
        R.Validate(Code, 'X');
    end;

    [Test]
    procedure FindLessThenNext_Refused()
    var
        R: Record "HC Row";
    begin
        Filtered(R);
        R.Id := 2;
        R.Find('<');
        R.Next();
        R.Validate(Code, 'X');
    end;

    [Test]
    procedure FindWithoutArgument_Refused()
    var
        R: Record "HC Row";
    begin
        Filtered(R);
        R.Id := 1;
        R.Find();
        R.Validate(Code, 'X');
    end;

    [Test]
    procedure FindFirstThenNext_Runs()
    var
        R: Record "HC Row";
    begin
        Filtered(R);
        R.FindFirst();
        R.Next();
        R.Validate(Code, 'X');
    end;

    // ---- A copy of the page's Rec made by the page's code after a move.
    [Test]
    procedure PageCopyOfRec_Refused()
    var
        P: TestPage "HC List";
    begin
        Seed();
        P.OpenEdit();
        P.Last();
        P.ValidateCopy.Invoke();
    end;

    // A page's row passed by value to a codeunit from a card opened by OpenEdit: the action calls another object, which no cell's page does
    // (hand_on_page_shape.rs), so main answers.
    [Test]
    procedure PageRowByValue_CardOpenEdit_Refused()
    var
        P: TestPage "HC ByValue Card";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateByValue.Invoke();
    end;

    // ---- A page's row passed by value to a codeunit that validates it (the cells validate the page's own Rec).
    [Test]
    procedure PageRowByValue_Refused()
    var
        P: TestPage "HC List";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateByValue.Invoke();
    end;

    // ---- A move that did not land: a GoToKey that finds no row, a Next on the only row.
    [Test]
    procedure PageList_TrappedRun_GoToKeyNotFound_Runs()
    var
        P: TestPage "HC Plain List";
        R: Record "HC Row";
    begin
        Seed();
        R.SetRange(Status, 0);
        P.Trap();
        Page.Run(Page::"HC Plain List", R);
        if P.GoToKey(99) then;
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure PageList_OpenEdit_NextOnOnlyRow_Refused()
    var
        P: TestPage "HC Filtered List";
        R: Record "HC Row";
    begin
        R.DeleteAll();
        R.Id := 1;
        R.Insert();
        P.OpenEdit();
        if P.Next() then;
        P.ValidateCode.Invoke();
    end;

    // ---- The statement in a helper that a trigger no cell has calls (a codeunit's OnRun, a table's OnRename).
    [Test]
    procedure Caller_HelperFromOnRun_Runs()
    var
        R: Record "HC Row";
    begin
        Filtered(R);
        R.FindFirst();
        Codeunit.Run(Codeunit::"HC Runner Helper", R);
    end;

    [Test]
    procedure Caller_HelperFromTableOnRename_Runs()
    var
        R: Record "HC Row";
    begin
        Filtered(R);
        R.FindFirst();
        R.Rename(7);
    end;

    // ---- The key typed on a new card with DelayedInsert, with an OnNewRecord, with an OnInsertRecord.
    [Test]
    procedure PageCard_OpenNew_KeyTyped_DelayedInsert_Refused()
    var
        P: TestPage "HC Delayed Card";
    begin
        Seed();
        P.OpenNew();
        P.Id.SetValue(7);
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure PageCard_OpenNew_KeyTyped_OnNewRecord_Refused()
    var
        P: TestPage "HC New Card";
    begin
        Seed();
        P.OpenNew();
        P.Id.SetValue(7);
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure PageCard_OpenNew_KeyTyped_OnInsertRecord_Refused()
    var
        P: TestPage "HC Insert Card";
    begin
        Seed();
        P.OpenNew();
        P.Id.SetValue(7);
        P.ValidateCode.Invoke();
    end;

    // ---- A subscriber to the page's row-load events that validates while the page moves, and at the open.
    [Test]
    procedure Sub_NextRunsTheRowLoadEvents_Refused()
    var
        P: TestPage "HC Sub List";
        F: Codeunit "HC Sub Flag";
    begin
        Seed();
        P.OpenEdit();
        F.Arm();
        if P.Next() then;
    end;

    [Test]
    procedure Sub_GoToKeyRunsTheRowLoadEvents_Refused()
    var
        P: TestPage "HC Sub List";
        F: Codeunit "HC Sub Flag";
    begin
        Seed();
        P.OpenEdit();
        F.Arm();
        if P.GoToKey(2) then;
    end;

    [Test]
    procedure Sub_OpenRunsTheRowLoadEvents_Refused()
    var
        P: TestPage "HC Sub List";
        F: Codeunit "HC Sub Flag";
    begin
        Seed();
        F.Arm();
        P.OpenEdit();
    end;

    // ---- The typed key on a card whose OnInsertRecordEvent has a subscriber.
    [Test]
    procedure PageCard_OpenNew_KeyTyped_InsertSubscriber_Refused()
    var
        P: TestPage "HC Sub Card";
    begin
        Seed();
        P.OpenNew();
        P.Id.SetValue(7);
        P.ValidateCode.Invoke();
    end;

    // ---- Page types and routes no cell has.
    [Test]
    procedure PageWorksheet_OpenEdit_Refused()
    var
        P: TestPage "HC Worksheet";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure PageListView_OpenNew_KeyTyped_Refused()
    var
        P: TestPage "HC List";
    begin
        Seed();
        P.OpenNew();
        P.Id.SetValue(7);
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure PageTempCard_OpenView_KeepsMain()
    var
        P: TestPage "HC Temp Card";
    begin
        Seed();
        P.OpenView();
        asserterror P.ValidateCode.Invoke();
        if GetLastErrorText() <> 'filtered' then
            Error('served: %1', GetLastErrorText());
    end;

    // ---- Moves no cell has: Last on a list with a SourceTableView, a second move, Next on a list with one.
    [Test]
    procedure PageListView_Last_Refused()
    var
        P: TestPage "HC List";
    begin
        Seed();
        P.OpenEdit();
        P.Last();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure PageListView_GoToKeyThenNext_Refused()
    var
        P: TestPage "HC List";
    begin
        Seed();
        P.OpenEdit();
        P.GoToKey(1);
        P.Next();
        P.ValidateCode.Invoke();
    end;

    // ---- The key typed on a new card: an existing key, typed twice.
    [Test]
    procedure PageCard_OpenNew_KeyTypedTwice_Refused()
    var
        P: TestPage "HC Card";
    begin
        Seed();
        P.OpenNew();
        P.Id.SetValue(7);
        P.Id.SetValue(8);
        P.ValidateCode.Invoke();
    end;

    // The key typed once, but the card's OnOpenPage sets a filter no cell page has (`SetRange(Status, 0)`; the cells state
    // FilterGroup(2), SetRange(<Boolean field>, true), FilterGroup(0): ByValueHandOnView.al :5963-5965): main's answer.
    [Test]
    procedure PageCard_OpenNew_KeyTypedOnce_OnOpenPageFilterNotTheCells_Refused()
    var
        P: TestPage "HC Card";
        D: Record "HC Row";
    begin
        D.DeleteAll();
        D.Id := 1;
        D.Insert();
        P.OpenNew();
        P.Id.SetValue(7);
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure OneArgumentValidate_FindFirst_Runs()
    var
        R: Record "HC Row";
    begin
        Filtered(R);
        R.FindFirst();
        R.Code := 'X';
        R.Validate(Code);
    end;

    [Test]
    procedure OneArgumentValidate_Get_Runs()
    var
        R: Record "HC Row";
    begin
        Filtered(R);
        R.Get(1);
        R.Code := 'X';
        R.Validate(Code);
    end;

    // The action calls a procedure of its page that validates, but the OnOpenPage filter is no cell page's: main's answer.
    [Test]
    procedure PageList_ActionThroughPageProcedure_OnOpenPageFilterNotTheCells_Refused()
    var
        P: TestPage "HC Proc List";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateViaProc.Invoke();
    end;
}
"##;

#[test]
fn by_value_validate_keeps_main_where_no_cell_has_the_caller_page_or_row_operation() {
    let o = run(SRC, "HC Test");
    let want = [
        ("Caller_TableOnDelete_Runs", PASS, true),
        ("Caller_CodeunitOnRun_Runs", PASS, true),
        ("Caller_PageOnAfterGetRecord_Refused", VIEW_REFUSED, false),
        ("OneArgumentValidate_FindLast_Runs", PASS, true),
        ("GetThenNext_Refused", VIEW_REFUSED, false),
        ("FindLessThenNext_Refused", VIEW_REFUSED, false),
        ("FindWithoutArgument_Refused", VIEW_REFUSED, false),
        ("FindFirstThenNext_Runs", PASS, true),
        ("PageCopyOfRec_Refused", VIEW_REFUSED, false),
        ("PageWorksheet_OpenEdit_Refused", VIEW_REFUSED, false),
        ("PageListView_OpenNew_KeyTyped_Refused", VIEW_REFUSED, false),
        ("PageTempCard_OpenView_KeepsMain", PASS, false),
        ("PageListView_Last_Refused", VIEW_REFUSED, false),
        ("PageListView_GoToKeyThenNext_Refused", VIEW_REFUSED, false),
        ("PageCard_OpenNew_KeyTypedTwice_Refused", VIEW_REFUSED, false),
        ("PageRowByValue_Refused", VIEW_REFUSED, false),
        ("PageRowByValue_CardOpenEdit_Refused", VIEW_REFUSED, false),
        ("PageList_TrappedRun_GoToKeyNotFound_Runs", PASS, true),
        ("PageList_OpenEdit_NextOnOnlyRow_Refused", VIEW_REFUSED, false),
        ("Caller_HelperFromOnRun_Runs", PASS, true),
        ("Caller_HelperFromTableOnRename_Runs", PASS, true),
        ("PageCard_OpenNew_KeyTyped_DelayedInsert_Refused", VIEW_REFUSED, false),
        ("PageCard_OpenNew_KeyTyped_OnNewRecord_Refused", VIEW_REFUSED, false),
        ("PageCard_OpenNew_KeyTyped_OnInsertRecord_Refused", VIEW_REFUSED, false),
        (
            "PageCard_OpenNew_KeyTypedOnce_OnOpenPageFilterNotTheCells_Refused",
            VIEW_REFUSED,
            false,
        ),
        ("Sub_NextRunsTheRowLoadEvents_Refused", VIEW_REFUSED, false),
        ("Sub_GoToKeyRunsTheRowLoadEvents_Refused", VIEW_REFUSED, false),
        ("Sub_OpenRunsTheRowLoadEvents_Refused", VIEW_REFUSED, false),
        (
            "PageCard_OpenNew_KeyTyped_InsertSubscriber_Refused",
            VIEW_REFUSED,
            false,
        ),
        (
            "PageList_ActionThroughPageProcedure_OnOpenPageFilterNotTheCells_Refused",
            VIEW_REFUSED,
            false,
        ),
        ("OneArgumentValidate_FindFirst_Runs", PASS, true),
        ("OneArgumentValidate_Get_Runs", PASS, true),
    ];
    check(&o, &want);
}
