table 50000 "NB Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; IsHist; Boolean) { }
        field(3; Kind; Enum "NB Kind") { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

enum 50000 "NB Kind"
{
    value(0; Alpha) { }
    value(1; Beta) { }
    value(2; Gamma) { }
}

page 50013 "NB New"
{
    PageType = Worksheet;
    SourceTable = "NB Line";
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
                field(HistCtl; Rec.IsHist) { ApplicationArea = All; }
                field(KindCtl; Rec.Kind) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Fill)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Filler: Codeunit "NB Fill";
                begin
                    Filler.Fill(Rec);
                    CurrPage.Update(false);
                end;
            }
        }
    }

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
    end;

    procedure Raise()
    begin
        OnRaise(Rec);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnRaise(var Line: Record "NB Line")
    begin
    end;
}

page 50014 "NB Filtered"
{
    PageType = Worksheet;
    SourceTable = "NB Line";
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
                field(HistCtl; Rec.IsHist) { ApplicationArea = All; }
                field(KindCtl; Rec.Kind) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Touch)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Update(false);
                end;
            }
        }
    }

    procedure FillAndFilter(Wanted: Boolean)
    var
        Filler: Codeunit "NB Fill";
    begin
        Filler.Fill(Rec);
        Rec.SetRange(IsHist, Wanted);
        Rec.FindFirst();
    end;

    procedure FillAndFilterKind()
    var
        Filler: Codeunit "NB Fill";
    begin
        Filler.Fill(Rec);
        Rec.SetRange(Kind, Enum::"NB Kind"::Beta);
        Rec.FindFirst();
    end;

    procedure FillAndGet(Id: Integer)
    var
        Filler: Codeunit "NB Fill";
    begin
        Filler.Fill(Rec);
        Rec.Get(Id);
    end;

    procedure Raise()
    begin
        OnRaise(Rec);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnRaise(var Line: Record "NB Line")
    begin
    end;
}

codeunit 50000 "NB Fill"
{
    procedure Fill(var Line: Record "NB Line" temporary)
    var
        I: Integer;
    begin
        Line.Reset();
        Line.DeleteAll();
        for I := 1 to 6 do begin
            Line.Init();
            Line.Id := I;
            Line.IsHist := I mod 3 = 0;
            Line.Kind := Enum::"NB Kind".FromInteger(I mod 3);
            Line.Insert(true);
        end;
        Line.FindFirst();
    end;
}

page 50001 "NB Nobody"
{
    PageType = Worksheet;
    SourceTable = "NB Line";
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
                field(HistCtl; Rec.IsHist) { ApplicationArea = All; }
                field(KindCtl; Rec.Kind) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Fill)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Filler: Codeunit "NB Fill";
                begin
                    Filler.Fill(Rec);
                    CurrPage.Update(false);
                end;
            }
        }
    }

    procedure Raise()
    begin
        OnRaise(Rec);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnRaise(var Line: Record "NB Line")
    begin
    end;
}

page 50002 "NB Test Calls"
{
    PageType = Worksheet;
    SourceTable = "NB Line";
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
                field(HistCtl; Rec.IsHist) { ApplicationArea = All; }
                field(KindCtl; Rec.Kind) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Fill)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Filler: Codeunit "NB Fill";
                begin
                    Filler.Fill(Rec);
                    CurrPage.Update(false);
                end;
            }
        }
    }

    procedure Raise()
    begin
        OnRaise(Rec);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnRaise(var Line: Record "NB Line")
    begin
    end;
}

page 50003 "NB Other Action"
{
    PageType = Worksheet;
    SourceTable = "NB Line";
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
                field(HistCtl; Rec.IsHist) { ApplicationArea = All; }
                field(KindCtl; Rec.Kind) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Fill)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Filler: Codeunit "NB Fill";
                begin
                    Filler.Fill(Rec);
                    CurrPage.Update(false);
                end;
            }
        }
    }

    procedure Raise()
    begin
        OnRaise(Rec);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnRaise(var Line: Record "NB Line")
    begin
    end;
}

page 50004 "NB Ext Nobody"
{
    PageType = Worksheet;
    SourceTable = "NB Line";
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
                field(HistCtl; Rec.IsHist) { ApplicationArea = All; }
                field(KindCtl; Rec.Kind) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Fill)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Filler: Codeunit "NB Fill";
                begin
                    Filler.Fill(Rec);
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

pageextension 50004 "NB Ext Nobody Ext" extends "NB Ext Nobody"
{
    procedure NBRaise()
    begin
        OnRaise(Rec);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnRaise(var Line: Record "NB Line")
    begin
    end;
}

page 50005 "NB Local"
{
    PageType = Worksheet;
    SourceTable = "NB Line";
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
                field(HistCtl; Rec.IsHist) { ApplicationArea = All; }
                field(KindCtl; Rec.Kind) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Fill)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Filler: Codeunit "NB Fill";
                begin
                    Filler.Fill(Rec);
                    CurrPage.Update(false);
                end;
            }
        }
    }

    local procedure Raise()
    begin
        OnRaise(Rec);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnRaise(var Line: Record "NB Line")
    begin
    end;
}

page 50006 "NB Internal"
{
    PageType = Worksheet;
    SourceTable = "NB Line";
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
                field(HistCtl; Rec.IsHist) { ApplicationArea = All; }
                field(KindCtl; Rec.Kind) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Fill)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Filler: Codeunit "NB Fill";
                begin
                    Filler.Fill(Rec);
                    CurrPage.Update(false);
                end;
            }
        }
    }

    internal procedure Raise()
    begin
        OnRaise(Rec);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnRaise(var Line: Record "NB Line")
    begin
    end;
}

page 50007 "NB Codeunit Proc"
{
    PageType = Worksheet;
    SourceTable = "NB Line";
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
                field(HistCtl; Rec.IsHist) { ApplicationArea = All; }
                field(KindCtl; Rec.Kind) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Fill)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Filler: Codeunit "NB Fill";
                begin
                    Filler.Fill(Rec);
                    CurrPage.Update(false);
                end;
            }
        }
    }

    procedure Raise()
    begin
        OnRaise(Rec);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnRaise(var Line: Record "NB Line")
    begin
    end;
}

codeunit 50007 "NB Unused Caller"
{
    procedure CallIt()
    var
        Host: Page "NB Codeunit Proc";
    begin
        Host.Raise();
    end;
}

page 50008 "NB Row Trigger"
{
    PageType = Worksheet;
    SourceTable = "NB Line";
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
                field(HistCtl; Rec.IsHist) { ApplicationArea = All; }
                field(KindCtl; Rec.Kind) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Fill)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Filler: Codeunit "NB Fill";
                begin
                    Filler.Fill(Rec);
                    CurrPage.Update(false);
                end;
            }
        }
    }

    procedure Raise()
    begin
        OnRaise(Rec);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnRaise(var Line: Record "NB Line")
    begin
    end;
}

page 50018 "NB Row Caller"
{
    PageType = List;
    SourceTable = "NB Line";
    SourceTableTemporary = true;
    UsageCategory = None;

    trigger OnAfterGetRecord()
    var
        Host: Page "NB Row Trigger";
    begin
        Host.Raise();
    end;
}

page 50009 "NB Source Expr"
{
    PageType = Worksheet;
    SourceTable = "NB Line";
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
                field(HistCtl; Rec.IsHist) { ApplicationArea = All; }
                field(KindCtl; Rec.Kind) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Fill)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Filler: Codeunit "NB Fill";
                begin
                    Filler.Fill(Rec);
                    CurrPage.Update(false);
                end;
            }
        }
    }

    procedure Raise(): Integer
    begin
        OnRaise(Rec);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnRaise(var Line: Record "NB Line")
    begin
    end;
}

page 50019 "NB Expr Caller"
{
    PageType = Card;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Shown; Host.Raise()) { ApplicationArea = All; }
        }
    }

    var
        Host: Page "NB Source Expr";
}

page 50010 "NB Attributed"
{
    PageType = Worksheet;
    SourceTable = "NB Line";
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
                field(HistCtl; Rec.IsHist) { ApplicationArea = All; }
                field(KindCtl; Rec.Kind) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Fill)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Filler: Codeunit "NB Fill";
                begin
                    Filler.Fill(Rec);
                    CurrPage.Update(false);
                end;
            }
        }
    }

    [Scope('OnPrem')]
    procedure Raise()
    begin
        OnRaise(Rec);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnRaise(var Line: Record "NB Line")
    begin
    end;
}

page 50020 "NB Launcher"
{
    PageType = Card;
    UsageCategory = None;

    actions
    {
        area(Processing)
        {
            action(Open)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Host: Page "NB Other Action";
                begin
                    Host.Raise();
                end;
            }
        }
    }
}

page 50021 "NB Launcher Base"
{
    PageType = Card;
    UsageCategory = None;
}

pageextension 50021 "NB Launcher Base Ext" extends "NB Launcher Base"
{
    actions
    {
        addlast(Processing)
        {
            action(NBOpen)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Host: Page "NB Ext Action";
                begin
                    Host.Raise();
                end;
            }
        }
    }
}

page 50011 "NB Ext Action"
{
    PageType = Worksheet;
    SourceTable = "NB Line";
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
                field(HistCtl; Rec.IsHist) { ApplicationArea = All; }
                field(KindCtl; Rec.Kind) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Fill)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Filler: Codeunit "NB Fill";
                begin
                    Filler.Fill(Rec);
                    CurrPage.Update(false);
                end;
            }
        }
    }

    procedure Raise()
    begin
        OnRaise(Rec);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnRaise(var Line: Record "NB Line")
    begin
    end;
}

page 50012 "NB Silent"
{
    PageType = Worksheet;
    SourceTable = "NB Line";
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
                field(HistCtl; Rec.IsHist) { ApplicationArea = All; }
                field(KindCtl; Rec.Kind) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Fill)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Filler: Codeunit "NB Fill";
                begin
                    Filler.Fill(Rec);
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

table 50015 "NB Stored"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; IsHist; Boolean) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
        key(Hist; IsHist) { }
    }
}

page 50017 "NB Stored Desc"
{
    PageType = Worksheet;
    SourceTable = "NB Stored";
    SourceTableView = sorting(Id) order(descending);
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
            }
        }
    }

    procedure Touch()
    begin
    end;
}

page 50022 "NB Stored Grp"
{
    PageType = Worksheet;
    SourceTable = "NB Stored";
    SourceTableView = sorting(IsHist);
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
            }
        }
    }

    procedure Assign(Id: Integer)
    begin
        Rec.Id := Id;
    end;
}

page 50015 "NB Stored"
{
    PageType = Worksheet;
    SourceTable = "NB Stored";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
                field(HistCtl; Rec.IsHist) { ApplicationArea = All; }
            }
        }
    }
}

page 50016 "NB Unraised"
{
    PageType = Worksheet;
    SourceTable = "NB Line";
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
                field(KindCtl; Rec.Kind) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Fill)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Filler: Codeunit "NB Fill";
                begin
                    Filler.Fill(Rec);
                    CurrPage.Update(false);
                end;
            }
        }
    }

    [IntegrationEvent(false, false)]
    local procedure OnRaise(var Line: Record "NB Line")
    begin
    end;
}

codeunit 50021 "NB Unraised Subscriber"
{
    [EventSubscriber(ObjectType::Page, Page::"NB Unraised", 'OnRaise', '', false, false)]
    local procedure Unraised(var Line: Record "NB Line")
    begin
    end;
}

codeunit 50031 "NB Row Tests"
{
    Subtype = Test;

    [Test]
    procedure RowBeforeTextTemporary()
    var
        P: TestPage "NB Filtered";
        Host: Page "NB Filtered";
    begin
        Host.FillAndGet(3);
        P.Trap();
        Host.Run();
        if P.IdCtl.Value() <> '3' then
            Error('row %1', P.IdCtl.Value());
    end;

    [Test]
    procedure RowBeforeTextStored()
    var
        Line: Record "NB Stored";
        P: TestPage "NB Stored";
        Host: Page "NB Stored";
    begin
        InsertStored();
        Line.Get(3);
        Host.SetRecord(Line);
        P.Trap();
        Host.Run();
        if P.IdCtl.Value() <> '3' then
            Error('row %1', P.IdCtl.Value());
    end;

    [Test]
    procedure RunAfterViewWithoutRow()
    var
        Line: Record "NB Line" temporary;
        P: TestPage "NB Filtered";
        Host: Page "NB Filtered";
    begin
        Host.FillAndGet(3);
        Line.SetRange(Id, 50, 60);
        Host.SetTableView(Line);
        P.Trap();
        Host.Run();
        Error('first %1 row %2', P.First(), P.IdCtl.Value());
    end;

    [Test]
    procedure RunAndTrappedEnumFilterKept()
    var
        P: TestPage "NB Filtered";
        Host: Page "NB Filtered";
    begin
        Host.FillAndFilterKind();
        P.Trap();
        Host.Run();
        P.Touch.Invoke();
        P.Filter.SetFilter(Kind, '=0');
        if P.Filter.GetFilter(Kind) <> '1' then
            Error('filter %1', P.Filter.GetFilter(Kind));
        if P.IdCtl.Value() <> '1' then
            Error('row %1', P.IdCtl.Value());
    end;

    [Test]
    procedure NewRecordEmptyOpenEdit()
    var
        P: TestPage "NB New";
    begin
        P.OpenEdit();
        P.Filter.SetFilter(IsHist, '=0');
        Error('first %1 row %2 filter %3', P.First(), P.IdCtl.Value(), P.Filter.GetFilter(IsHist));
    end;

    [Test]
    procedure NewRecordEmptyRunAndTrapped()
    var
        P: TestPage "NB New";
        Host: Page "NB New";
    begin
        P.Trap();
        Host.Run();
        P.Filter.SetFilter(IsHist, '=0');
        Error('first %1 row %2 filter %3', P.First(), P.IdCtl.Value(), P.Filter.GetFilter(IsHist));
    end;

    [Test]
    procedure TwoActionsOpenEdit()
    var
        P: TestPage "NB Nobody";
    begin
        P.OpenEdit();
        P.Fill.Invoke();
        P.Fill.Invoke();
        P.Filter.SetFilter(IsHist, '=0');
        Error('first %1 row %2 filter %3', P.First(), P.IdCtl.Value(), P.Filter.GetFilter(IsHist));
    end;

    [Test]
    procedure UnraisedEventEnumOpenEdit()
    var
        P: TestPage "NB Unraised";
    begin
        P.OpenEdit();
        P.Fill.Invoke();
        P.Filter.SetFilter(Kind, '=0');
        Error('first %1 row %2 filter %3', P.First(), P.IdCtl.Value(), P.Filter.GetFilter(Kind));
    end;

    [Test]
    procedure BlankRecStoredDescending()
    var
        P: TestPage "NB Stored Desc";
        Host: Page "NB Stored Desc";
    begin
        InsertStored();
        Host.Touch();
        P.Trap();
        Host.Run();
        if P.IdCtl.Value() <> '6' then
            Error('row %1', P.IdCtl.Value());
    end;

    [Test]
    procedure AssignedKeyUnderSecondKey()
    var
        P: TestPage "NB Stored Grp";
        Host: Page "NB Stored Grp";
    begin
        InsertStored();
        Host.Assign(3);
        P.Trap();
        Host.Run();
        if P.IdCtl.Value() <> '3' then
            Error('row %1', P.IdCtl.Value());
    end;

    local procedure InsertStored()
    var
        Line: Record "NB Stored";
        I: Integer;
    begin
        // A trapped Run() of an earlier test keeps its rows.
        Line.DeleteAll();
        for I := 1 to 6 do begin
            Line.Id := I;
            Line.IsHist := true;
            Line.Insert();
        end;
    end;
}

codeunit 50020 "NB Subscribers"
{
    [EventSubscriber(ObjectType::Page, Page::"NB New", 'OnRaise', '', false, false)]
    local procedure NewRecord(var Line: Record "NB Line")
    begin
        Line.IsHist := false;
    end;

    [EventSubscriber(ObjectType::Page, Page::"NB Filtered", 'OnRaise', '', false, false)]
    local procedure Filtered(var Line: Record "NB Line")
    begin
        Line.IsHist := false;
    end;

    [EventSubscriber(ObjectType::Page, Page::"NB Nobody", 'OnRaise', '', false, false)]
    local procedure Nobody(var Line: Record "NB Line")
    begin
        Line.IsHist := false;
    end;

    [EventSubscriber(ObjectType::Page, Page::"NB Test Calls", 'OnRaise', '', false, false)]
    local procedure TestCalls(var Line: Record "NB Line")
    begin
        Line.IsHist := false;
    end;

    [EventSubscriber(ObjectType::Page, Page::"NB Other Action", 'OnRaise', '', false, false)]
    local procedure OtherAction(var Line: Record "NB Line")
    begin
        Line.IsHist := false;
    end;

    [EventSubscriber(ObjectType::Page, Page::"NB Ext Nobody", 'OnRaise', '', false, false)]
    local procedure ExtNobody(var Line: Record "NB Line")
    begin
        Line.IsHist := false;
    end;

    [EventSubscriber(ObjectType::Page, Page::"NB Local", 'OnRaise', '', false, false)]
    local procedure LocalProc(var Line: Record "NB Line")
    begin
        Line.IsHist := false;
    end;

    [EventSubscriber(ObjectType::Page, Page::"NB Internal", 'OnRaise', '', false, false)]
    local procedure InternalProc(var Line: Record "NB Line")
    begin
        Line.IsHist := false;
    end;

    [EventSubscriber(ObjectType::Page, Page::"NB Codeunit Proc", 'OnRaise', '', false, false)]
    local procedure CodeunitProc(var Line: Record "NB Line")
    begin
        Line.IsHist := false;
    end;

    [EventSubscriber(ObjectType::Page, Page::"NB Row Trigger", 'OnRaise', '', false, false)]
    local procedure RowTrigger(var Line: Record "NB Line")
    begin
        Line.IsHist := false;
    end;

    [EventSubscriber(ObjectType::Page, Page::"NB Source Expr", 'OnRaise', '', false, false)]
    local procedure SourceExpr(var Line: Record "NB Line")
    begin
        Line.IsHist := false;
    end;

    [EventSubscriber(ObjectType::Page, Page::"NB Attributed", 'OnRaise', '', false, false)]
    local procedure Attributed(var Line: Record "NB Line")
    begin
        Line.IsHist := false;
    end;

    [EventSubscriber(ObjectType::Page, Page::"NB Ext Action", 'OnRaise', '', false, false)]
    local procedure ExtAction(var Line: Record "NB Line")
    begin
        Line.IsHist := false;
    end;
}

codeunit 50030 "NB Tests"
{
    Subtype = Test;

    [Test]
    procedure EnumNobodyCallsOpenView()
    var
        P: TestPage "NB Nobody";
    begin
        P.OpenView();
        P.Fill.Invoke();
        P.Filter.SetFilter(Kind, '=0');
        if (P.Filter.GetFilter(Kind) <> '') or (not P.First()) or (P.IdCtl.Value() <> '1') then
            Error('row');
    end;

    [Test]
    procedure EnumTestMethodCalls()
    var
        P: TestPage "NB Test Calls";
        Host: Page "NB Test Calls";
    begin
        Host.Raise();
        P.OpenEdit();
        P.Fill.Invoke();
        P.Filter.SetFilter(Kind, '=0');
        if (not P.First()) or (P.IdCtl.Value() <> '1') then
            Error('row');
    end;

    [Test]
    procedure EnumActionOfAnotherPage()
    var
        P: TestPage "NB Other Action";
    begin
        P.OpenEdit();
        P.Fill.Invoke();
        P.Filter.SetFilter(Kind, '=1');
        if (P.Filter.GetFilter(Kind) <> '') or (not P.First()) or (P.IdCtl.Value() <> '1') then
            Error('row');
    end;

    [Test]
    procedure EnumNobodyCalls()
    var
        P: TestPage "NB Nobody";
    begin
        P.OpenEdit();
        P.Fill.Invoke();
        P.Filter.SetFilter(Kind, '=0');
        if (not P.First()) or (P.IdCtl.Value() <> '1') then
            Error('row');
    end;

    [Test]
    procedure EnumRunAndTrapped()
    var
        P: TestPage "NB Test Calls";
        Host: Page "NB Test Calls";
    begin
        P.Trap();
        Host.Run();
        P.Fill.Invoke();
        P.Filter.SetFilter(Kind, '=0');
        if (not P.First()) or (P.IdCtl.Value() <> '1') then
            Error('row');
    end;

    [Test]
    procedure EnumRunAndTrappedOtherText()
    var
        P: TestPage "NB Test Calls";
        Host: Page "NB Test Calls";
    begin
        P.Trap();
        Host.Run();
        P.Fill.Invoke();
        P.Filter.SetFilter(Kind, '=Beta');
    end;

    [Test]
    procedure RunAndTrappedFilterOfTrueKept()
    var
        P: TestPage "NB Filtered";
        Host: Page "NB Filtered";
    begin
        Host.FillAndFilter(true);
        P.Trap();
        Host.Run();
        P.Touch.Invoke();
        P.Filter.SetFilter(IsHist, '=0');
        if P.Filter.GetFilter(IsHist) <> '1' then
            Error('filter %1', P.Filter.GetFilter(IsHist));
        if (not P.First()) or (P.IdCtl.Value() <> '3') then
            Error('row %1', P.IdCtl.Value());
    end;

    [Test]
    procedure RunAndTrappedFilterOfFalseKept()
    var
        P: TestPage "NB Filtered";
        Host: Page "NB Filtered";
    begin
        Host.FillAndFilter(false);
        P.Trap();
        Host.Run();
        P.Touch.Invoke();
        P.Filter.SetFilter(IsHist, '=1');
        if P.Filter.GetFilter(IsHist) <> '0' then
            Error('filter %1', P.Filter.GetFilter(IsHist));
    end;

    [Test]
    procedure NewRecordOpenEdit()
    var
        P: TestPage "NB New";
        Host: Page "NB New";
    begin
        Host.Raise();
        P.OpenEdit();
        P.Fill.Invoke();
        P.Filter.SetFilter(IsHist, '=0');
        if (not P.First()) or (P.IdCtl.Value() <> '1') then
            Error('row');
    end;

    [Test]
    procedure NewRecordRunAndTrapped()
    var
        P: TestPage "NB New";
        Host: Page "NB New";
    begin
        P.Trap();
        Host.Run();
        P.Fill.Invoke();
        P.Filter.SetFilter(IsHist, '=0');
    end;

    [Test]
    procedure PublicNobodyCalls()
    var
        P: TestPage "NB Nobody";
    begin
        P.OpenEdit();
        P.Fill.Invoke();
        P.Filter.SetFilter(IsHist, '=0');
        if (not P.First()) or (P.IdCtl.Value() <> '1') then
            Error('row');
    end;

    [Test]
    procedure TestMethodCalls()
    var
        P: TestPage "NB Test Calls";
        Host: Page "NB Test Calls";
    begin
        Host.Raise();
        P.OpenEdit();
        P.Fill.Invoke();
        P.Filter.SetFilter(IsHist, '=1');
        if (not P.First()) or (P.IdCtl.Value() <> '1') then
            Error('row');
    end;

    [Test]
    procedure ActionOfAnotherPage()
    var
        P: TestPage "NB Other Action";
    begin
        P.OpenEdit();
        P.Fill.Invoke();
        P.Filter.SetFilter(IsHist, '=0');
        if (not P.First()) or (P.IdCtl.Value() <> '1') then
            Error('row');
    end;

    [Test]
    procedure ExtensionActionOfAnotherPage()
    var
        P: TestPage "NB Ext Action";
    begin
        P.OpenEdit();
        P.Fill.Invoke();
        P.Filter.SetFilter(IsHist, '=0');
        if (not P.First()) or (P.IdCtl.Value() <> '1') then
            Error('row');
    end;

    [Test]
    procedure ExtensionProcedureNobodyCalls()
    var
        P: TestPage "NB Ext Nobody";
    begin
        P.OpenEdit();
        P.Fill.Invoke();
        P.Filter.SetFilter(IsHist, '=0');
        if (not P.First()) or (P.IdCtl.Value() <> '1') then
            Error('row');
    end;

    [Test]
    procedure LocalNobodyCalls()
    var
        P: TestPage "NB Local";
    begin
        P.OpenEdit();
        P.Fill.Invoke();
        P.Filter.SetFilter(IsHist, '=0');
    end;

    [Test]
    procedure InternalNobodyCalls()
    var
        P: TestPage "NB Internal";
    begin
        P.OpenEdit();
        P.Fill.Invoke();
        P.Filter.SetFilter(IsHist, '=0');
    end;

    [Test]
    procedure CodeunitProcedureNobodyCalls()
    var
        P: TestPage "NB Codeunit Proc";
    begin
        P.OpenEdit();
        P.Fill.Invoke();
        P.Filter.SetFilter(IsHist, '=0');
    end;

    [Test]
    procedure RowTriggerOfAnotherPageCalls()
    var
        P: TestPage "NB Row Trigger";
    begin
        P.OpenEdit();
        P.Fill.Invoke();
        P.Filter.SetFilter(IsHist, '=0');
    end;

    [Test]
    procedure SourceExpressionCalls()
    var
        P: TestPage "NB Source Expr";
    begin
        P.OpenEdit();
        P.Fill.Invoke();
        P.Filter.SetFilter(IsHist, '=0');
    end;

    [Test]
    procedure PageOpenedByRunAndTrapped()
    var
        P: TestPage "NB Test Calls";
        Host: Page "NB Test Calls";
    begin
        P.Trap();
        Host.Run();
        P.Fill.Invoke();
        P.Filter.SetFilter(IsHist, '=0');
    end;

    [Test]
    procedure RunAfterRaiseAndTrapped()
    var
        P: TestPage "NB Test Calls";
        Host: Page "NB Test Calls";
    begin
        P.Trap();
        Host.Raise();
        Host.Run();
        P.Fill.Invoke();
        P.Filter.SetFilter(IsHist, '=1');
        if (not P.First()) or (P.IdCtl.Value() <> '1') then
            Error('row');
    end;

    [Test]
    procedure StaticRunAndTrapped()
    var
        P: TestPage "NB Test Calls";
    begin
        P.Trap();
        Page.Run(Page::"NB Test Calls");
        P.Fill.Invoke();
        P.Filter.SetFilter(IsHist, '=0');
    end;

    [Test]
    procedure SetRecordRunAndTrapped()
    var
        P: TestPage "NB Test Calls";
        Host: Page "NB Test Calls";
        Line: Record "NB Line" temporary;
    begin
        P.Trap();
        Host.SetRecord(Line);
        Host.Run();
        P.Fill.Invoke();
        P.Filter.SetFilter(IsHist, '=0');
    end;

    [Test]
    procedure RunAndTrappedOtherBooleanWord()
    var
        P: TestPage "NB Test Calls";
        Host: Page "NB Test Calls";
    begin
        P.Trap();
        Host.Run();
        P.Fill.Invoke();
        P.Filter.SetFilter(IsHist, '=Yes');
    end;

    [Test]
    procedure RunAndTrappedNoSubscriber()
    var
        P: TestPage "NB Silent";
        Host: Page "NB Silent";
    begin
        P.Trap();
        Host.Run();
        P.Fill.Invoke();
        P.Filter.SetFilter(IsHist, '=0');
    end;

    [Test]
    [HandlerFunctions('TestCallsHandler')]
    procedure RunModalHandled()
    var
        Host: Page "NB Test Calls";
    begin
        Host.RunModal();
    end;

    [ModalPageHandler]
    procedure TestCallsHandler(var P: TestPage "NB Test Calls")
    begin
        P.Fill.Invoke();
        P.Filter.SetFilter(IsHist, '=0');
    end;

    [Test]
    procedure AttributedNobodyCalls()
    var
        P: TestPage "NB Attributed";
    begin
        P.OpenEdit();
        P.Fill.Invoke();
        P.Filter.SetFilter(IsHist, '=0');
    end;
}
