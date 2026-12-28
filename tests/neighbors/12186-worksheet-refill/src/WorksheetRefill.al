table 50100 "WRN Row"
{
    fields { field(1; "Key"; Integer) { } }
    keys { key(PK; "Key") { Clustered = true; } }
}

table 50101 "WRN Stored Row"
{
    fields { field(1; "Key"; Integer) { } }
    keys { key(PK; "Key") { Clustered = true; } }
}

codeunit 50100 "WRN Cfg"
{
    SingleInstance = true;

    var
        Entries: Text;
        OpenRows: Integer;
        NewRows: Integer;
        KeepRows: Boolean;
        OnLast: Boolean;
        WithFilter: Boolean;

    procedure Setup(Open: Integer; NewCount: Integer)
    begin
        ClearAll();
        OpenRows := Open;
        NewRows := NewCount;
    end;

    procedure SetKeep() begin KeepRows := true; end;
    procedure SetLast() begin OnLast := true; end;
    procedure SetFiltered() begin WithFilter := true; end;
    procedure AtOpen(): Integer begin exit(OpenRows); end;
    procedure After(): Integer begin exit(NewRows); end;
    procedure Keep(): Boolean begin exit(KeepRows); end;
    procedure Last(): Boolean begin exit(OnLast); end;
    procedure Filtered(): Boolean begin exit(WithFilter); end;
    procedure Log(Entry: Text) begin Entries += Entry + ';'; end;
    procedure Take() Result: Text begin Result := Entries; Entries := ''; end;
}

page 50101 "WRN Sheet"
{
    PageType = Worksheet;
    SourceTable = "WRN Row";
    SourceTableTemporary = true;
    InsertAllowed = false;
    ModifyAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            field(Zone; Zone)
            {
                trigger OnValidate()
                begin
                    Refill();
                    CurrPage.Update(false);
                end;
            }
            repeater(Lines)
            {
                Editable = false;
                field(RowKey; Rec."Key") { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ToFirst)
            {
                trigger OnAction()
                begin
                    Cfg.Log('T');
                    if Rec.FindFirst() then;
                end;
            }
            action(Fill)
            {
                trigger OnAction()
                begin
                    Refill();
                    CurrPage.Update(false);
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        I: Integer;
    begin
        for I := 1 to Cfg.AtOpen() do
            Add(I * 10);
        if Rec.FindFirst() then;
    end;

    trigger OnAfterGetRecord()
    begin
        Cfg.Log('R' + Format(Rec."Key"));
    end;

    var
        Cfg: Codeunit "WRN Cfg";
        Zone: Code[10];

    local procedure Refill()
    var
        I: Integer;
    begin
        Cfg.Log('T');
        if not Cfg.Keep() then begin
            Rec.Reset();
            Rec.DeleteAll();
            for I := 1 to Cfg.After() do
                Add(100 + I);
        end;
        if Rec.FindFirst() then;
        if Cfg.Last() then
            if Rec.FindLast() then;
        if Cfg.Filtered() then
            Rec.SetFilter("Key", '>0');
    end;

    local procedure Add(NewKey: Integer)
    begin
        if Rec.Get(NewKey) then
            exit;
        Rec."Key" := NewKey;
        Rec.Insert();
    end;
}

page 50104 "WRN Extended"
{
    PageType = Worksheet;
    SourceTable = "WRN Row";
    SourceTableTemporary = true;
    InsertAllowed = false;
    ModifyAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            field(Zone; Zone)
            {
                trigger OnValidate()
                begin
                    Refill();
                    CurrPage.Update(false);
                end;
            }
            repeater(Lines)
            {
                Editable = false;
                field(RowKey; Rec."Key") { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ToFirst)
            {
                trigger OnAction()
                begin
                    Cfg.Log('T');
                    if Rec.FindFirst() then;
                end;
            }
            action(Fill)
            {
                trigger OnAction()
                begin
                    Refill();
                    CurrPage.Update(false);
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        I: Integer;
    begin
        for I := 1 to Cfg.AtOpen() do
            Add(I * 10);
        if Rec.FindFirst() then;
    end;

    trigger OnAfterGetRecord()
    begin
        Cfg.Log('R' + Format(Rec."Key"));
    end;

    var
        Cfg: Codeunit "WRN Cfg";
        Zone: Code[10];

    local procedure Refill()
    var
        I: Integer;
    begin
        Cfg.Log('T');
        if not Cfg.Keep() then begin
            Rec.Reset();
            Rec.DeleteAll();
            for I := 1 to Cfg.After() do
                Add(100 + I);
        end;
        if Rec.FindFirst() then;
        if Cfg.Last() then
            if Rec.FindLast() then;
        if Cfg.Filtered() then
            Rec.SetFilter("Key", '>0');
    end;

    local procedure Add(NewKey: Integer)
    begin
        if Rec.Get(NewKey) then
            exit;
        Rec."Key" := NewKey;
        Rec.Insert();
    end;
}

page 50102 "WRN List"
{
    PageType = List;
    SourceTable = "WRN Row";
    SourceTableTemporary = true;
    InsertAllowed = false;
    ModifyAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            field(Zone; Zone)
            {
                trigger OnValidate()
                begin
                    Refill();
                    CurrPage.Update(false);
                end;
            }
            repeater(Lines)
            {
                Editable = false;
                field(RowKey; Rec."Key") { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ToFirst)
            {
                trigger OnAction()
                begin
                    Cfg.Log('T');
                    if Rec.FindFirst() then;
                end;
            }
            action(Fill)
            {
                trigger OnAction()
                begin
                    Refill();
                    CurrPage.Update(false);
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        I: Integer;
    begin
        for I := 1 to Cfg.AtOpen() do
            Add(I * 10);
        if Rec.FindFirst() then;
    end;

    trigger OnAfterGetRecord()
    begin
        Cfg.Log('R' + Format(Rec."Key"));
    end;

    var
        Cfg: Codeunit "WRN Cfg";
        Zone: Code[10];

    local procedure Refill()
    var
        I: Integer;
    begin
        Cfg.Log('T');
        if not Cfg.Keep() then begin
            Rec.Reset();
            Rec.DeleteAll();
            for I := 1 to Cfg.After() do
                Add(100 + I);
        end;
        if Rec.FindFirst() then;
        if Cfg.Last() then
            if Rec.FindLast() then;
        if Cfg.Filtered() then
            Rec.SetFilter("Key", '>0');
    end;

    local procedure Add(NewKey: Integer)
    begin
        if Rec.Get(NewKey) then
            exit;
        Rec."Key" := NewKey;
        Rec.Insert();
    end;
}

page 50108 "WRN Temp List"
{
    PageType = List;
    SourceTable = "WRN Row";
    SourceTableTemporary = true;
    InsertAllowed = false;
    ModifyAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            field(Zone; Zone)
            {
                trigger OnValidate()
                begin
                    Refill();
                    CurrPage.Update(false);
                end;
            }
            repeater(Lines)
            {
                Editable = false;
                field(RowKey; Rec."Key") { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ToFirst)
            {
                trigger OnAction()
                begin
                    Cfg.Log('T');
                    if Rec.FindFirst() then;
                end;
            }
            action(Fill)
            {
                trigger OnAction()
                begin
                    Refill();
                    CurrPage.Update(false);
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        I: Integer;
    begin
        for I := 1 to Cfg.AtOpen() do
            Add(I * 10);
        if Rec.FindFirst() then;
    end;

    trigger OnAfterGetRecord()
    begin
        Cfg.Log('R' + Format(Rec."Key"));
    end;

    var
        Cfg: Codeunit "WRN Cfg";
        Zone: Code[10];

    local procedure Refill()
    var
        I: Integer;
    begin
        Cfg.Log('T');
        if not Cfg.Keep() then begin
            Rec.Reset();
            Rec.DeleteAll();
            for I := 1 to Cfg.After() do
                Add(100 + I);
        end;
        if Rec.FindFirst() then;
        if Cfg.Last() then
            if Rec.FindLast() then;
        if Cfg.Filtered() then
            Rec.SetFilter("Key", '>0');
    end;

    local procedure Add(NewKey: Integer)
    begin
        if Rec.Get(NewKey) then
            exit;
        Rec."Key" := NewKey;
        Rec.Insert();
    end;
}

page 50103 "WRN Stored"
{
    PageType = Worksheet;
    SourceTable = "WRN Stored Row";
    SourceTableTemporary = false;
    InsertAllowed = false;
    ModifyAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            field(Zone; Zone)
            {
                trigger OnValidate()
                begin
                    Refill();
                    CurrPage.Update(false);
                end;
            }
            repeater(Lines)
            {
                Editable = false;
                field(RowKey; Rec."Key") { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ToFirst)
            {
                trigger OnAction()
                begin
                    Cfg.Log('T');
                    if Rec.FindFirst() then;
                end;
            }
            action(Fill)
            {
                trigger OnAction()
                begin
                    Refill();
                    CurrPage.Update(false);
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        I: Integer;
    begin
        for I := 1 to Cfg.AtOpen() do
            Add(I * 10);
        if Rec.FindFirst() then;
    end;

    trigger OnAfterGetRecord()
    begin
        Cfg.Log('R' + Format(Rec."Key"));
    end;

    var
        Cfg: Codeunit "WRN Cfg";
        Zone: Code[10];

    local procedure Refill()
    var
        I: Integer;
    begin
        Cfg.Log('T');
        if not Cfg.Keep() then begin
            Rec.Reset();
            Rec.DeleteAll();
            for I := 1 to Cfg.After() do
                Add(100 + I);
        end;
        if Rec.FindFirst() then;
        if Cfg.Last() then
            if Rec.FindLast() then;
        if Cfg.Filtered() then
            Rec.SetFilter("Key", '>0');
    end;

    local procedure Add(NewKey: Integer)
    begin
        if Rec.Get(NewKey) then
            exit;
        Rec."Key" := NewKey;
        Rec.Insert();
    end;
}

page 50105 "WRN Insertable"
{
    PageType = Worksheet;
    SourceTable = "WRN Row";
    SourceTableTemporary = true;
    ModifyAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            field(Zone; Zone)
            {
                trigger OnValidate()
                begin
                    Refill();
                    CurrPage.Update(false);
                end;
            }
            repeater(Lines)
            {
                Editable = false;
                field(RowKey; Rec."Key") { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ToFirst)
            {
                trigger OnAction()
                begin
                    Cfg.Log('T');
                    if Rec.FindFirst() then;
                end;
            }
            action(Fill)
            {
                trigger OnAction()
                begin
                    Refill();
                    CurrPage.Update(false);
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        I: Integer;
    begin
        for I := 1 to Cfg.AtOpen() do
            Add(I * 10);
        if Rec.FindFirst() then;
    end;

    trigger OnAfterGetRecord()
    begin
        Cfg.Log('R' + Format(Rec."Key"));
    end;

    var
        Cfg: Codeunit "WRN Cfg";
        Zone: Code[10];

    local procedure Refill()
    var
        I: Integer;
    begin
        Cfg.Log('T');
        if not Cfg.Keep() then begin
            Rec.Reset();
            Rec.DeleteAll();
            for I := 1 to Cfg.After() do
                Add(100 + I);
        end;
        if Rec.FindFirst() then;
        if Cfg.Last() then
            if Rec.FindLast() then;
        if Cfg.Filtered() then
            Rec.SetFilter("Key", '>0');
    end;

    local procedure Add(NewKey: Integer)
    begin
        if Rec.Get(NewKey) then
            exit;
        Rec."Key" := NewKey;
        Rec.Insert();
    end;
}


page 50106 "WRN Plain"
{
    PageType = List;
    SourceTable = "WRN Stored Row";

    layout
    {
        area(Content)
        {
            repeater(Lines) { field(RowKey; Rec."Key") { } }
        }
    }
}

pageextension 50120 "WRN Ext" extends "WRN Extended"
{
    trigger OnAfterGetCurrRecord()
    begin
    end;
}

codeunit 50110 "WRN Tests"
{
    Subtype = Test;

    var
        Cfg: Codeunit "WRN Cfg";

    local procedure Expect(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('log was %1', Got);
    end;

    [Test]
    [HandlerFunctions('Delta')]
    procedure Empty_Open_StoredList_SqlCount()
    var
        Ws: TestPage "WRN Plain";
        Before: Integer;
    begin
        Cfg.Setup(0, 0);
        Ws.OpenView();
        Ws.Close();
        Commit();
        Before := SessionInformation.SqlStatementsExecuted();
        Ws.OpenView();
        Message('%1', SessionInformation.SqlStatementsExecuted() - Before);
    end;

    [MessageHandler]
    procedure Delta(Msg: Text[1024])
    begin
        Error('delta %1', Msg);
    end;

    [Test]
    procedure Gone_Action_OneRowFromFirst()
    var
        Ws: TestPage "WRN Sheet";
    begin
        Cfg.Setup(2, 1);
        Ws.OpenEdit();
        Cfg.Take();
        Ws.Fill.Invoke();
        Ws.First();
        Ws.RowKey.AssertEquals(101);
        Ws.Close();
    end;

    [Test]
    procedure Gone_Action_OneRowFromFirstList()
    var
        Ws: TestPage "WRN Temp List";
    begin
        Cfg.Setup(2, 1);
        Ws.OpenEdit();
        Cfg.Take();
        Ws.Fill.Invoke();
        Ws.First();
        Ws.RowKey.AssertEquals(101);
        Ws.Close();
    end;

    [Test]
    procedure Kept_Action_AfterLast()
    var
        Ws: TestPage "WRN Sheet";
    begin
        Cfg.Setup(2, 0);
        Cfg.SetKeep();
        Ws.OpenEdit();
        Ws.Last();
        Cfg.Take();
        Ws.Fill.Invoke();
        Expect(Cfg.Take(), 'R20;T;R10;R20;R10;');
        Ws.Close();
    end;

    [Test]
    procedure Empty_Header_SecondSet()
    var
        Ws: TestPage "WRN Sheet";
    begin
        Cfg.Setup(0, 0);
        Ws.OpenEdit();
        Cfg.Take();
        Ws.Zone.SetValue('X');
        Cfg.Take();
        Ws.Zone.SetValue('X');
        Ws.First();
        Ws.RowKey.AssertEquals(101);
        Ws.Close();
    end;

    [Test]
    procedure Empty_Header_Served()
    var
        Ws: TestPage "WRN Sheet";
    begin
        Cfg.Setup(0, 2);
        Ws.OpenEdit();
        Cfg.Take();
        Ws.Zone.SetValue('X');
        Expect(Cfg.Take(), 'T;R101;R102;R101;');
        Ws.First();
        Ws.RowKey.AssertEquals(101);
        Ws.Close();
    end;

    [Test]
    procedure Gone_Action_FromSecondRow()
    var
        Ws: TestPage "WRN Sheet";
    begin
        Cfg.Setup(2, 2);
        Ws.OpenEdit();
        Ws.First();
        Ws.Next();
        Cfg.Take();
        Ws.Fill.Invoke();
        Expect(Cfg.Take(), 'R20;R20;T;R101;R101;R102;R101;');
        Ws.First();
        Ws.RowKey.AssertEquals(101);
        Ws.Close();
    end;

    [Test]
    procedure Gone_Action_FromFirstRow()
    var
        Ws: TestPage "WRN Sheet";
    begin
        Cfg.Setup(2, 2);
        Ws.OpenEdit();
        Cfg.Take();
        Ws.Fill.Invoke();
        Expect(Cfg.Take(), 'R10;T;R101;R101;R102;R101;');
        Ws.First();
        Ws.RowKey.AssertEquals(101);
        Ws.Close();
    end;

    [Test]
    procedure Gone_Action_AfterAssertEquals()
    var
        Ws: TestPage "WRN Sheet";
    begin
        Cfg.Setup(2, 2);
        Ws.OpenEdit();
        Ws.First();
        Ws.Next();
        Ws.RowKey.AssertEquals(20);
        Cfg.Take();
        Ws.Fill.Invoke();
        Ws.First();
        Ws.RowKey.AssertEquals(101);
        Ws.Close();
    end;

    [Test]
    procedure Empty_Header_FourRows()
    var
        Ws: TestPage "WRN Sheet";
    begin
        Cfg.Setup(0, 4);
        Ws.OpenEdit();
        Cfg.Take();
        Ws.Zone.SetValue('X');
        Ws.First();
        Ws.RowKey.AssertEquals(101);
        Ws.Close();
    end;

    [Test]
    procedure Gone_Action_HeldFourRows()
    var
        Ws: TestPage "WRN Sheet";
    begin
        Cfg.Setup(4, 2);
        Ws.OpenEdit();
        Ws.First();
        Ws.Next();
        Cfg.Take();
        Ws.Fill.Invoke();
        Ws.First();
        Ws.RowKey.AssertEquals(101);
        Ws.Close();
    end;

    [Test]
    procedure Gone_Action_LongViewToTwo()
    var
        Ws: TestPage "WRN Sheet";
    begin
        Cfg.Setup(21, 2);
        Ws.OpenEdit();
        Ws.First();
        Ws.Next();
        Cfg.Take();
        Ws.Fill.Invoke();
        Ws.First();
        Ws.RowKey.AssertEquals(101);
        Ws.Close();
    end;

    [Test]
    procedure Kept_ToFirst_NoUpdate()
    var
        Ws: TestPage "WRN Sheet";
    begin
        Cfg.Setup(2, 0);
        Ws.OpenEdit();
        Ws.First();
        Ws.Next();
        Cfg.Take();
        Ws.ToFirst.Invoke();
        Expect(Cfg.Take(), 'R20;R20;T;R10;R10;R20;R10;');
        Ws.Close();
    end;

    [Test]
    procedure Kept_Action_LongView()
    var
        Ws: TestPage "WRN Sheet";
    begin
        Cfg.Setup(21, 0);
        Cfg.SetKeep();
        Ws.OpenEdit();
        Ws.First();
        Ws.Next();
        Cfg.Take();
        Ws.Fill.Invoke();
        Expect(Cfg.Take(), 'R20;R20;T;R10;R10;R20;R30;R40;R50;R60;R70;R80;R90;R100;R110;R120;R130;R140;R150;R160;R170;R180;R190;R200;R10;');
        Ws.Close();
    end;

    [Test]
    procedure Kept_Action_FromSecondRow()
    var
        Ws: TestPage "WRN Sheet";
    begin
        Cfg.Setup(2, 0);
        Cfg.SetKeep();
        Ws.OpenEdit();
        Ws.First();
        Ws.Next();
        Cfg.Take();
        Ws.Fill.Invoke();
        Expect(Cfg.Take(), 'R20;R20;T;R10;R10;R20;R10;');
        Ws.Close();
    end;

    [Test]
    procedure Empty_Header_LongerThanAWindow()
    var
        Ws: TestPage "WRN Sheet";
    begin
        Cfg.Setup(0, 45);
        Ws.OpenEdit();
        Cfg.Take();
        Ws.Zone.SetValue('X');
        Ws.First();
        Ws.RowKey.AssertEquals(101);
        Ws.Close();
    end;

    [Test]
    procedure Empty_Header_FilterLeft()
    var
        Ws: TestPage "WRN Sheet";
    begin
        Cfg.Setup(0, 2);
        Cfg.SetFiltered();
        Ws.OpenEdit();
        Cfg.Take();
        Ws.Zone.SetValue('X');
        Ws.First();
        Ws.RowKey.AssertEquals(101);
        Ws.Close();
    end;

    [Test]
    procedure Empty_Header_ListPage()
    var
        Ws: TestPage "WRN List";
    begin
        Cfg.Setup(0, 2);
        Ws.OpenEdit();
        Cfg.Take();
        Ws.Zone.SetValue('X');
        Ws.First();
        Ws.RowKey.AssertEquals(101);
        Ws.Close();
    end;

    [Test]
    procedure Empty_Header_StoredTable()
    var
        Ws: TestPage "WRN Stored";
    begin
        Cfg.Setup(0, 2);
        Ws.OpenEdit();
        Cfg.Take();
        Ws.Zone.SetValue('X');
        Ws.First();
        Ws.RowKey.AssertEquals(101);
        Ws.Close();
    end;

    [Test]
    procedure Empty_Header_AfterFirst()
    var
        Ws: TestPage "WRN Sheet";
    begin
        Cfg.Setup(0, 2);
        Ws.OpenEdit();
        Ws.First();
        Cfg.Take();
        Ws.Zone.SetValue('X');
        Ws.First();
        Ws.RowKey.AssertEquals(101);
        Ws.Close();
    end;

    [Test]
    procedure Empty_Header_AfterGoToRecord()
    var
        Ws: TestPage "WRN Sheet";
    begin
        Cfg.Setup(0, 2);
        Ws.OpenEdit();
        if Ws.GoToKey(101) then;
        Cfg.Take();
        Ws.Zone.SetValue('X');
        Ws.First();
        Ws.RowKey.AssertEquals(101);
        Ws.Close();
    end;

    [Test]
    procedure Empty_Header_InsertAllowed()
    var
        Ws: TestPage "WRN Insertable";
    begin
        Cfg.Setup(0, 2);
        Ws.OpenEdit();
        Cfg.Take();
        Ws.Zone.SetValue('X');
        Ws.First();
        Ws.RowKey.AssertEquals(101);
        Ws.Close();
    end;

    [Test]
    procedure Gone_Action_InsertAllowed()
    var
        Ws: TestPage "WRN Insertable";
    begin
        Cfg.Setup(2, 2);
        Ws.OpenEdit();
        Ws.First();
        Cfg.Take();
        Ws.Fill.Invoke();
        Ws.First();
        Ws.RowKey.AssertEquals(101);
        Ws.Close();
    end;

    [Test]
    procedure Gone_Action_ExtendedPage()
    var
        Ws: TestPage "WRN Extended";
    begin
        Cfg.Setup(2, 2);
        Ws.OpenEdit();
        Ws.First();
        Ws.Next();
        Cfg.Take();
        Ws.Fill.Invoke();
        Ws.First();
        Ws.RowKey.AssertEquals(101);
        Ws.Close();
    end;

    [Test]
    procedure Empty_Header_ExtendedPage()
    var
        Ws: TestPage "WRN Extended";
    begin
        Cfg.Setup(0, 2);
        Ws.OpenEdit();
        Cfg.Take();
        Ws.Zone.SetValue('X');
        Ws.First();
        Ws.RowKey.AssertEquals(101);
        Ws.Close();
    end;

    [Test]
    procedure Gone_Action_AfterFirst()
    var
        Ws: TestPage "WRN Sheet";
    begin
        Cfg.Setup(2, 2);
        Ws.OpenEdit();
        Ws.First();
        Cfg.Take();
        Ws.Fill.Invoke();
        Expect(Cfg.Take(), 'R10;T;R101;R101;R102;R101;');
        Ws.First();
        Ws.RowKey.AssertEquals(101);
        Ws.Close();
    end;

    [Test]
    procedure Gone_Action_ToFourRows()
    var
        Ws: TestPage "WRN Sheet";
    begin
        Cfg.Setup(2, 4);
        Ws.OpenEdit();
        Ws.First();
        Cfg.Take();
        Ws.Fill.Invoke();
        Ws.First();
        Ws.RowKey.AssertEquals(101);
        Ws.Close();
    end;

    [Test]
    procedure Gone_Action_RecOnLastRow()
    var
        Ws: TestPage "WRN Sheet";
    begin
        Cfg.Setup(2, 2);
        Cfg.SetLast();
        Ws.OpenEdit();
        Cfg.Take();
        Ws.Fill.Invoke();
        Ws.First();
        Ws.RowKey.AssertEquals(101);
        Ws.Close();
    end;

    [Test]
    procedure Gone_Action_AfterPrevious()
    var
        Ws: TestPage "WRN Sheet";
    begin
        Cfg.Setup(2, 2);
        Ws.OpenEdit();
        Ws.First();
        Ws.Next();
        Ws.Previous();
        Cfg.Take();
        Ws.Fill.Invoke();
        Ws.First();
        Ws.RowKey.AssertEquals(101);
        Ws.Close();
    end;

    [Test]
    procedure Gone_Action_AfterLast()
    var
        Ws: TestPage "WRN Sheet";
    begin
        Cfg.Setup(2, 2);
        Ws.OpenEdit();
        Ws.Last();
        Cfg.Take();
        Ws.Fill.Invoke();
        Ws.First();
        Ws.RowKey.AssertEquals(101);
        Ws.Close();
    end;

    [Test]
    procedure Gone_Action_AfterGoToKey()
    var
        Ws: TestPage "WRN Sheet";
    begin
        Cfg.Setup(2, 2);
        Ws.OpenEdit();
        Ws.GoToKey(20);
        Cfg.Take();
        Ws.Fill.Invoke();
        Ws.First();
        Ws.RowKey.AssertEquals(101);
        Ws.Close();
    end;

    [Test]
    procedure Gone_Action_AfterSetValue()
    var
        Ws: TestPage "WRN Sheet";
    begin
        Cfg.Setup(2, 2);
        Ws.OpenEdit();
        Ws.First();
        Ws.Next();
        Ws.Zone.SetValue('Y');
        Cfg.Take();
        Ws.Fill.Invoke();
        Ws.First();
        Ws.RowKey.AssertEquals(101);
        Ws.Close();
    end;

    [Test]
    procedure Gone_Action_PageRunNoMove()
    var
        Ws: TestPage "WRN Sheet";
        Sheet: Page "WRN Sheet";
    begin
        Cfg.Setup(2, 2);
        Ws.Trap();
        Sheet.Run();
        Cfg.Take();
        Ws.Fill.Invoke();
        Ws.First();
        Ws.RowKey.AssertEquals(101);
        Ws.Close();
    end;

    [Test]
    procedure Gone_Action_OneHeldRow()
    var
        Ws: TestPage "WRN Sheet";
    begin
        Cfg.Setup(1, 2);
        Ws.OpenEdit();
        Cfg.Take();
        Ws.Fill.Invoke();
        Ws.First();
        Ws.RowKey.AssertEquals(101);
        Ws.Close();
    end;

    [Test]
    procedure Gone_Action_PageRunSameCount()
    var
        Ws: TestPage "WRN Sheet";
        Sheet: Page "WRN Sheet";
    begin
        Cfg.Setup(3, 3);
        Ws.Trap();
        Sheet.Run();
        Ws.First();
        Cfg.Take();
        Ws.Fill.Invoke();
        Ws.First();
        Ws.RowKey.AssertEquals(101);
        Ws.Close();
    end;

    [Test]
    procedure Gone_Action_PageRunNewKeys()
    var
        Ws: TestPage "WRN Sheet";
        Sheet: Page "WRN Sheet";
    begin
        Cfg.Setup(3, 2);
        Ws.Trap();
        Sheet.Run();
        Ws.First();
        Cfg.Take();
        Ws.Fill.Invoke();
        Ws.First();
        Ws.RowKey.AssertEquals(101);
        Ws.Close();
    end;

    [Test]
    procedure Empty_Header_TwentyOneRows()
    var
        Ws: TestPage "WRN Sheet";
    begin
        Cfg.Setup(0, 21);
        Ws.OpenEdit();
        Cfg.Take();
        Ws.Zone.SetValue('X');
        Ws.First();
        Ws.RowKey.AssertEquals(101);
        Ws.Close();
    end;

    [Test]
    procedure Gone_Action_LongViewToThree()
    var
        Ws: TestPage "WRN Sheet";
    begin
        Cfg.Setup(21, 3);
        Ws.OpenEdit();
        Ws.First();
        Ws.Next();
        Cfg.Take();
        Ws.Fill.Invoke();
        Ws.First();
        Ws.RowKey.AssertEquals(101);
        Ws.Close();
    end;

    [Test]
    procedure Gone_Action_ToTwentyOneRows()
    var
        Ws: TestPage "WRN Sheet";
    begin
        Cfg.Setup(2, 21);
        Ws.OpenEdit();
        Ws.First();
        Ws.Next();
        Cfg.Take();
        Ws.Fill.Invoke();
        Ws.First();
        Ws.RowKey.AssertEquals(101);
        Ws.Close();
    end;

    [Test]
    procedure Gone_Action_LongViewToOne()
    var
        Ws: TestPage "WRN Sheet";
    begin
        Cfg.Setup(21, 1);
        Ws.OpenEdit();
        Ws.First();
        Ws.Next();
        Cfg.Take();
        Ws.Fill.Invoke();
        Ws.First();
        Ws.RowKey.AssertEquals(101);
        Ws.Close();
    end;
}
