table 50300 "NWN Row"
{
    fields { field(1; "Key"; Integer) { } }
    keys { key(PK; "Key") { Clustered = true; } }
}

table 50301 "NWN Stored Row"
{
    fields { field(1; "Key"; Integer) { } }
    keys { key(PK; "Key") { Clustered = true; } }
}

codeunit 50300 "NWN Cfg"
{
    SingleInstance = true;

    var
        Entries: Text;
        NewRows: Integer;
        OnLast: Boolean;
        Base: Integer;
        WithFilter: Boolean;

    procedure Setup(NewCount: Integer)
    begin
        ClearAll();
        NewRows := NewCount;
    end;

    procedure SetLast() begin OnLast := true; end;
    procedure SetFiltered() begin WithFilter := true; end;
    procedure SetBase(Value: Integer) begin Base := Value; end;
    procedure BaseKey(): Integer begin exit(Base); end;
    procedure After(): Integer begin exit(NewRows); end;
    procedure Last(): Boolean begin exit(OnLast); end;
    procedure Filtered(): Boolean begin exit(WithFilter); end;
    procedure Log(Entry: Text) begin Entries += Entry + ';'; end;
    procedure Take() Result: Text begin Result := Entries; Entries := ''; end;
}

page 50301 "NWN Sheet"
{
    PageType = Worksheet;
    SourceTable = "NWN Row";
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
                end;
            }
            repeater(Lines)
            {
                Editable = false;
                field(RowKey; Rec."Key") { }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Cfg.Log('R' + Format(Rec."Key"));
    end;

    var
        Cfg: Codeunit "NWN Cfg";
        Zone: Code[10];

    local procedure Refill()
    var
        I: Integer;
    begin
        Cfg.Log('T');
        Rec.Reset();
        Rec.DeleteAll();
        for I := 1 to Cfg.After() do begin
            Rec."Key" := 100 + Cfg.BaseKey() + I;
            Rec.Insert();
        end;
        if Rec.FindFirst() then;
        if Cfg.Last() then
            if Rec.FindLast() then;
        if Cfg.Filtered() then
            Rec.SetFilter("Key", '>0');
    end;
}
page 50302 "NWN List"
{
    PageType = List;
    SourceTable = "NWN Row";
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
                end;
            }
            repeater(Lines)
            {
                Editable = false;
                field(RowKey; Rec."Key") { }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Cfg.Log('R' + Format(Rec."Key"));
    end;

    var
        Cfg: Codeunit "NWN Cfg";
        Zone: Code[10];

    local procedure Refill()
    var
        I: Integer;
    begin
        Cfg.Log('T');
        Rec.Reset();
        Rec.DeleteAll();
        for I := 1 to Cfg.After() do begin
            Rec."Key" := 100 + Cfg.BaseKey() + I;
            Rec.Insert();
        end;
        if Rec.FindFirst() then;
        if Cfg.Last() then
            if Rec.FindLast() then;
        if Cfg.Filtered() then
            Rec.SetFilter("Key", '>0');
    end;
}
page 50303 "NWN Stored"
{
    PageType = Worksheet;
    SourceTable = "NWN Stored Row";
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
                end;
            }
            repeater(Lines)
            {
                Editable = false;
                field(RowKey; Rec."Key") { }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Cfg.Log('R' + Format(Rec."Key"));
    end;

    var
        Cfg: Codeunit "NWN Cfg";
        Zone: Code[10];

    local procedure Refill()
    var
        I: Integer;
    begin
        Cfg.Log('T');
        Rec.Reset();
        Rec.DeleteAll();
        for I := 1 to Cfg.After() do begin
            Rec."Key" := 100 + Cfg.BaseKey() + I;
            Rec.Insert();
        end;
        if Rec.FindFirst() then;
        if Cfg.Last() then
            if Rec.FindLast() then;
        if Cfg.Filtered() then
            Rec.SetFilter("Key", '>0');
    end;
}
page 50304 "NWN Insertable"
{
    PageType = Worksheet;
    SourceTable = "NWN Row";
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
                end;
            }
            repeater(Lines)
            {
                Editable = false;
                field(RowKey; Rec."Key") { }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Cfg.Log('R' + Format(Rec."Key"));
    end;

    var
        Cfg: Codeunit "NWN Cfg";
        Zone: Code[10];

    local procedure Refill()
    var
        I: Integer;
    begin
        Cfg.Log('T');
        Rec.Reset();
        Rec.DeleteAll();
        for I := 1 to Cfg.After() do begin
            Rec."Key" := 100 + Cfg.BaseKey() + I;
            Rec.Insert();
        end;
        if Rec.FindFirst() then;
        if Cfg.Last() then
            if Rec.FindLast() then;
        if Cfg.Filtered() then
            Rec.SetFilter("Key", '>0');
    end;
}
page 50305 "NWN CurrTrigger"
{
    PageType = Worksheet;
    SourceTable = "NWN Row";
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
                end;
            }
            repeater(Lines)
            {
                Editable = false;
                field(RowKey; Rec."Key") { }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Cfg.Log('R' + Format(Rec."Key"));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Cfg.Log('C' + Format(Rec."Key"));
    end;

    var
        Cfg: Codeunit "NWN Cfg";
        Zone: Code[10];

    local procedure Refill()
    var
        I: Integer;
    begin
        Cfg.Log('T');
        Rec.Reset();
        Rec.DeleteAll();
        for I := 1 to Cfg.After() do begin
            Rec."Key" := 100 + Cfg.BaseKey() + I;
            Rec.Insert();
        end;
        if Rec.FindFirst() then;
        if Cfg.Last() then
            if Rec.FindLast() then;
        if Cfg.Filtered() then
            Rec.SetFilter("Key", '>0');
    end;
}

page 50306 "NWN Saving"
{
    PageType = Worksheet;
    SourceTable = "NWN Row";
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
                    CurrPage.SaveRecord();
                end;
            }
            repeater(Lines)
            {
                Editable = false;
                field(RowKey; Rec."Key") { }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Cfg.Log('R' + Format(Rec."Key"));
    end;

    var
        Cfg: Codeunit "NWN Cfg";
        Zone: Code[10];

    local procedure Refill()
    var
        I: Integer;
    begin
        Cfg.Log('T');
        Rec.Reset();
        Rec.DeleteAll();
        for I := 1 to Cfg.After() do begin
            Rec."Key" := 100 + Cfg.BaseKey() + I;
            Rec.Insert();
        end;
        if Rec.FindFirst() then;
        if Cfg.Last() then
            if Rec.FindLast() then;
        if Cfg.Filtered() then
            Rec.SetFilter("Key", '>0');
    end;
}
codeunit 50310 "NWN Tests"
{
    Subtype = Test;

    var
        Cfg: Codeunit "NWN Cfg";

    local procedure Expect(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('log was %1', Got);
    end;

    [Test]
    procedure Served_TwoRows()
    var
        Ws: TestPage "NWN Sheet";
    begin
        Cfg.Setup(2);
        Ws.OpenEdit();
        Cfg.Take();
        Ws.Zone.SetValue('X');
        Expect(Cfg.Take(), 'T;R101;R102;R101;');
        Ws.RowKey.AssertEquals(101);
        Ws.Close();
    end;

    [Test]
    procedure Served_OneRow()
    var
        Ws: TestPage "NWN Sheet";
    begin
        Cfg.Setup(1);
        Ws.OpenEdit();
        Cfg.Take();
        Ws.Zone.SetValue('X');
        Cfg.Take();
        Ws.RowKey.AssertEquals(101);
        Ws.Close();
    end;

    [Test]
    procedure Served_TwentyRows()
    var
        Ws: TestPage "NWN Sheet";
    begin
        Cfg.Setup(20);
        Ws.OpenEdit();
        Cfg.Take();
        Ws.Zone.SetValue('X');
        Cfg.Take();
        Ws.RowKey.AssertEquals(101);
        Ws.Close();
    end;

    [Test]
    procedure Served_RecOnLast()
    var
        Ws: TestPage "NWN Sheet";
    begin
        Cfg.Setup(2);
        Cfg.SetLast();
        Ws.OpenEdit();
        Cfg.Take();
        Ws.Zone.SetValue('X');
        Cfg.Take();
        Ws.RowKey.AssertEquals(102);
        Ws.Close();
    end;

    [Test]
    procedure Served_View()
    var
        Ws: TestPage "NWN Sheet";
    begin
        Cfg.Setup(2);
        Ws.OpenView();
        Cfg.Take();
        Ws.Zone.SetValue('X');
        Cfg.Take();
        Ws.RowKey.AssertEquals(101);
        Ws.Close();
    end;

    [Test]
    procedure Served_CurrTrigger()
    var
        Ws: TestPage "NWN CurrTrigger";
    begin
        Cfg.Setup(2);
        Ws.OpenEdit();
        Cfg.Take();
        Ws.Zone.SetValue('X');
        Cfg.Take();
        Ws.RowKey.AssertEquals(101);
        Ws.Close();
    end;

    [Test]
    procedure Kept_TwentyOneRows()
    var
        Ws: TestPage "NWN Sheet";
    begin
        Cfg.Setup(21);
        Ws.OpenEdit();
        Cfg.Take();
        Ws.Zone.SetValue('X');
        Cfg.Take();
        Ws.RowKey.AssertEquals(101);
        Ws.Close();
    end;

    [Test]
    procedure Kept_NoRows()
    var
        Ws: TestPage "NWN Sheet";
    begin
        Cfg.Setup(0);
        Ws.OpenEdit();
        Cfg.Take();
        Ws.Zone.SetValue('X');
        Cfg.Take();
        Ws.RowKey.AssertEquals(101);
        Ws.Close();
    end;

    [Test]
    procedure Kept_FilterLeft()
    var
        Ws: TestPage "NWN Sheet";
    begin
        Cfg.Setup(2);
        Cfg.SetFiltered();
        Ws.OpenEdit();
        Cfg.Take();
        Ws.Zone.SetValue('X');
        Cfg.Take();
        Ws.RowKey.AssertEquals(101);
        Ws.Close();
    end;

    [Test]
    procedure Kept_SaveRecord()
    var
        Ws: TestPage "NWN Saving";
    begin
        Cfg.Setup(2);
        Ws.OpenEdit();
        Cfg.Take();
        Ws.Zone.SetValue('X');
        Cfg.Take();
        Ws.RowKey.AssertEquals(101);
        Ws.Close();
    end;

    [Test]
    procedure Kept_ListPage()
    var
        Ws: TestPage "NWN List";
    begin
        Cfg.Setup(2);
        Ws.OpenEdit();
        Cfg.Take();
        Ws.Zone.SetValue('X');
        Cfg.Take();
        Ws.RowKey.AssertEquals(101);
        Ws.Close();
    end;

    [Test]
    procedure Kept_StoredTable()
    var
        Ws: TestPage "NWN Stored";
    begin
        Cfg.Setup(2);
        Ws.OpenEdit();
        Cfg.Take();
        Ws.Zone.SetValue('X');
        Cfg.Take();
        Ws.RowKey.AssertEquals(101);
        Ws.Close();
    end;

    [Test]
    procedure Kept_InsertAllowed()
    var
        Ws: TestPage "NWN Insertable";
    begin
        Cfg.Setup(2);
        Ws.OpenEdit();
        Cfg.Take();
        Ws.Zone.SetValue('X');
        Cfg.Take();
        Ws.RowKey.AssertEquals(101);
        Ws.Close();
    end;

    [Test]
    procedure Kept_AfterFirst()
    var
        Ws: TestPage "NWN Sheet";
    begin
        Cfg.Setup(2);
        Ws.OpenEdit();
        Ws.First();
        Cfg.Take();
        Ws.Zone.SetValue('X');
        Cfg.Take();
        Ws.RowKey.AssertEquals(101);
        Ws.Close();
    end;

    [Test]
    procedure Served_SecondSet()
    var
        Ws: TestPage "NWN Sheet";
    begin
        Cfg.Setup(2);
        Ws.OpenEdit();
        Cfg.Take();
        Ws.Zone.SetValue('X');
        Ws.Zone.SetValue('Y');
        Cfg.Take();
        Ws.RowKey.AssertEquals(101);
        Ws.Close();
    end;

    [Test]
    procedure Served_ThenFirst()
    var
        Ws: TestPage "NWN Sheet";
    begin
        Cfg.Setup(2);
        Ws.OpenEdit();
        Ws.Zone.SetValue('X');
        Ws.First();
        Ws.RowKey.AssertEquals(101);
        Ws.Next();
        Ws.RowKey.AssertEquals(102);
        Ws.Close();
    end;

    [Test]
    procedure Served_SecondSetNewKeys()
    var
        Ws: TestPage "NWN Sheet";
    begin
        Cfg.Setup(2);
        Ws.OpenEdit();
        Ws.Zone.SetValue('X');
        Cfg.SetBase(10);
        Ws.Zone.SetValue('Y');
        Ws.First();
        Ws.RowKey.AssertEquals(111);
        Ws.Close();
    end;
}
