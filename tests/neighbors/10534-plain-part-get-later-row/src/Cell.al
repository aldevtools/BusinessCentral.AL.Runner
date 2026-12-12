// The cell of probe PR 2071 (pages/parts/PartOpenReadsTwiceOpenPage.al:806 OpenEdit_ListPlus_PlainPartGetDay2), copied line
// for line (only the names differ), and the shapes one fact away from it: the route, the part's Update(true), a host that
// asks nothing, a Card host and two host rows. Review of runner PR 10543, round 1: the shapes next to the served cell.

table 70542 "NB534 Day Row"
{
    TableType = Temporary;

    fields
    {
        field(1; Day; Date) { }
        field(2; "Day No."; Integer) { }
    }

    keys
    {
        key(PK; Day) { Clustered = true; }
    }
}

table 70543 "NB534 Day Host"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Code; Code[10]) { }
    }

    keys
    {
        key(PK; Code) { Clustered = true; }
    }
}

codeunit 70544 "NB534 Walker"
{
    SingleInstance = true;

    var
        Entries: Text;

    procedure Add(Entry: Text)
    begin
        Entries += Entry + ';';
    end;

    procedure Take() Result: Text
    begin
        Result := Entries;
        Entries := '';
    end;

    procedure DayNo(Day: Date): Integer
    begin
        exit(Day - DMY2Date(1, 1, 2030) + 1);
    end;

    procedure DayOf(No: Integer): Date
    begin
        exit(DMY2Date(1, 1, 2030) + No - 1);
    end;
}

// Probe page 69913 "PAG OP Plain Get Part".
page 70545 "NB534 Plain Get Part"
{
    PageType = ListPart;
    SourceTable = "NB534 Day Row";
    SourceTableTemporary = true;
    Editable = false;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Day No."; Rec."Day No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        for No := 1 to 30 do begin
            Rec.Init();
            Rec.Day := Walker.DayOf(No);
            Rec."Day No." := No;
            Rec.Insert();
        end;
        Rec.Get(Walker.DayOf(2));
        Walker.Add('O' + Format(Walker.DayNo(Rec.Day)));
    end;

    trigger OnAfterGetRecord()
    begin
        Walker.Add('P' + Format(Walker.DayNo(Rec.Day)));
    end;

    var
        Walker: Codeunit "NB534 Walker";

    procedure Ask(Who: Text)
    begin
        Walker.Add('U(' + Who + ')');
        CurrPage.Update(false);
    end;
}

// Probe page 69918 "PAG OP Plain Get Host".
page 70546 "NB534 Plain Get Host"
{
    PageType = ListPlus;
    SourceTable = "NB534 Day Host";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB534 Plain Get Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Ask('G');
    end;
}

// One fact away: the part's procedure asks Update(true).
page 70547 "NB534 Plain Get True Part"
{
    PageType = ListPart;
    SourceTable = "NB534 Day Row";
    SourceTableTemporary = true;
    Editable = false;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Day No."; Rec."Day No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        for No := 1 to 30 do begin
            Rec.Init();
            Rec.Day := Walker.DayOf(No);
            Rec."Day No." := No;
            Rec.Insert();
        end;
        Rec.Get(Walker.DayOf(2));
        Walker.Add('O' + Format(Walker.DayNo(Rec.Day)));
    end;

    trigger OnAfterGetRecord()
    begin
        Walker.Add('P' + Format(Walker.DayNo(Rec.Day)));
    end;

    var
        Walker: Codeunit "NB534 Walker";

    procedure Ask(Who: Text)
    begin
        Walker.Add('U(' + Who + ')');
        CurrPage.Update(true);
    end;
}

page 70548 "NB534 Plain Get True Host"
{
    PageType = ListPlus;
    SourceTable = "NB534 Day Host";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB534 Plain Get True Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Ask('G');
    end;
}

// One fact away: the host asks nothing.
page 70549 "NB534 Plain Get Quiet Host"
{
    PageType = ListPlus;
    SourceTable = "NB534 Day Host";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB534 Plain Get Part") { ApplicationArea = All; }
        }
    }
}

// One fact away: a Card host.
page 70550 "NB534 Plain Get Card Host"
{
    PageType = Card;
    SourceTable = "NB534 Day Host";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB534 Plain Get Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Ask('G');
    end;
}

// The cell: main read the part once from day 1; the head reads as BC does, flagged.
codeunit 70567 "NB534 Cell Tests"
{
    Subtype = Test;

    local procedure Seed(Rows: Integer)
    var
        HostRow: Record "NB534 Day Host";
        Walker: Codeunit "NB534 Walker";
        i: Integer;
    begin
        HostRow.DeleteAll();
        for i := 1 to Rows do begin
            HostRow.Code := Format(i);
            HostRow.Insert();
        end;
        Walker.Take();
    end;

    local procedure Window() Result: Text
    var
        Day: Integer;
    begin
        for Day := 2 to 21 do
            Result += 'P' + Format(Day) + ';';
        Result += 'P2;P1;';
    end;

    [Test]
    procedure OpenEdit_PlainGetHost_ReadsAsBC()
    var
        Walker: Codeunit "NB534 Walker";
        Host: TestPage "NB534 Plain Get Host";
        Shown: Text;
    begin
        Seed(1);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Shown := Host.Lines."Day No.".Value() + '|' + Walker.Take();
        Host.Close();
        if Shown <> '2|O2;U(G);' + Window() + 'P2;' + Window() then
            Error('open: %1', Shown);
        Shown := Walker.Take();
        if Shown <> 'P2;' then
            Error('close: %1', Shown);
    end;
}

// The shapes one fact away from the cell, as probe PR 2119 measured them (pages/parts/PartOpenOnGetRowShapes.al, codeunit
// 71988 "LT OPF Shape Tests": OpenView_ListPlus_PlainPartGetDay2, OpenEdit_ListPlus_UpdateTrue_PlainPartGetDay2,
// OpenEdit_ListPlus_NoAsk_PlainPartGetDay2, OpenEdit_Card_PlainPartGetDay2, OpenEdit_ListPlus_TwoHostRows_PlainPartGetDay2).
// Main read each from day 1.
codeunit 70568 "NB534 Cell Flip Tests"
{
    Subtype = Test;

    local procedure Seed(Rows: Integer)
    var
        HostRow: Record "NB534 Day Host";
        Walker: Codeunit "NB534 Walker";
        i: Integer;
    begin
        HostRow.DeleteAll();
        for i := 1 to Rows do begin
            HostRow.Code := Format(i);
            HostRow.Insert();
        end;
        Walker.Take();
    end;

    local procedure Window() Result: Text
    var
        Day: Integer;
    begin
        for Day := 2 to 21 do
            Result += 'P' + Format(Day) + ';';
        Result += 'P2;P1;';
    end;

    [Test]
    procedure OpenView_PlainGetHost_ReadsAsBC()
    var
        Walker: Codeunit "NB534 Walker";
        Host: TestPage "NB534 Plain Get Host";
        Shown: Text;
    begin
        Seed(1);
        Host.OpenView();
        Host.Close();
        Walker.Take();
        Host.OpenView();
        Shown := Host.Lines."Day No.".Value() + '|' + Walker.Take();
        Host.Close();
        if Shown <> '2|O2;U(G);' + Window() + 'P2;' + Window() then
            Error('open: %1', Shown);
        Shown := Walker.Take();
        if Shown <> 'P2;' then
            Error('close: %1', Shown);
    end;

    [Test]
    procedure OpenEdit_PlainGetTrueHost_ReadsAsBC()
    var
        Walker: Codeunit "NB534 Walker";
        Host: TestPage "NB534 Plain Get True Host";
        Shown: Text;
    begin
        Seed(1);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Shown := Host.Lines."Day No.".Value() + '|' + Walker.Take();
        Host.Close();
        if Shown <> '2|O2;U(G);' + Window() + 'P2;' + Window() then
            Error('open: %1', Shown);
        Shown := Walker.Take();
        if Shown <> 'P2;' then
            Error('close: %1', Shown);
    end;

    [Test]
    procedure OpenEdit_PlainGetQuietHost_ReadsAsBC()
    var
        Walker: Codeunit "NB534 Walker";
        Host: TestPage "NB534 Plain Get Quiet Host";
        Shown: Text;
    begin
        Seed(1);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Shown := Host.Lines."Day No.".Value() + '|' + Walker.Take();
        Host.Close();
        if Shown <> '2|O2;' + Window() then
            Error('open: %1', Shown);
        Shown := Walker.Take();
        if Shown <> 'P2;' then
            Error('close: %1', Shown);
    end;

    [Test]
    procedure OpenEdit_PlainGetCardHost_ReadsAsBC()
    var
        Walker: Codeunit "NB534 Walker";
        Host: TestPage "NB534 Plain Get Card Host";
        Shown: Text;
    begin
        Seed(1);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Shown := Host.Lines."Day No.".Value() + '|' + Walker.Take();
        Host.Close();
        if Shown <> '2|O2;U(G);' + Window() + 'P2;' + Window() then
            Error('open: %1', Shown);
        Shown := Walker.Take();
        if Shown <> 'P2;' then
            Error('close: %1', Shown);
    end;

    [Test]
    procedure OpenEdit_PlainGetHost_TwoHostRows_ReadsAsBC()
    var
        Walker: Codeunit "NB534 Walker";
        Host: TestPage "NB534 Plain Get Host";
        Shown: Text;
    begin
        Seed(2);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Shown := Host.Lines."Day No.".Value() + '|' + Walker.Take();
        Host.Close();
        if Shown <> '2|O2;U(G);' + Window() + 'P2;' + Window() then
            Error('open: %1', Shown);
        Shown := Walker.Take();
        if Shown <> 'P2;' then
            Error('close: %1', Shown);
    end;
}
