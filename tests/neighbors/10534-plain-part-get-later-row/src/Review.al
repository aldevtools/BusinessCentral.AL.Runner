// The pairs review round 1 of runner PR 10543 asked for: a host that shows no row (H2), a row the host's code chose before a
// part OnOpenPage that moves nothing (H3), a real row on the blank key (H4) and a stored part whose OnOpenPage ends on its first
// row (MED 1). The parts log their row triggers to "NB534 Log".

// H2: an unlinked read-only ListPart whose OnOpenPage fills rows 1 and 2 and gets row 2.
page 70551 "NB534 Two Row Part"
{
    PageType = ListPart;
    SourceTable = "NB534 Row";
    SourceTableTemporary = true;
    Editable = false;

    layout { area(Content) { repeater(Rows) { field("No."; Rec."No.") { ApplicationArea = All; } } } }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        for No := 1 to 2 do begin
            Rec.Init();
            Rec."No." := No;
            Rec.Insert();
        end;
        Rec.Get(2);
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('P' + Format(Rec."No."));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C' + Format(Rec."No."));
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('N');
    end;

    var
        Log: Codeunit "NB534 Log";
}

page 70552 "NB534 Two Row Card Host"
{
    PageType = Card;
    SourceTable = "NB534 Host";
    UsageCategory = None;

    layout { area(Content) { field(Code; Rec.Code) { ApplicationArea = All; } part(Lines; "NB534 Two Row Part") { ApplicationArea = All; } } }
}

// H3: the part's own OnOpenPage only logs; its host's OnOpenPage fills it and gets row 2 first.
page 70553 "NB534 Host Fill Part"
{
    PageType = ListPart;
    SourceTable = "NB534 Row";
    SourceTableTemporary = true;
    Editable = false;

    layout { area(Content) { repeater(Rows) { field("No."; Rec."No.") { ApplicationArea = All; } } } }

    trigger OnOpenPage()
    begin
        Log.Add('O');
    end;

    var
        Log: Codeunit "NB534 Log";

    procedure FillAndGet()
    var
        No: Integer;
    begin
        for No := 1 to 3 do begin
            Rec.Init();
            Rec."No." := No;
            Rec.Insert();
        end;
        Rec.Get(2);
    end;
}

page 70554 "NB534 Host Fill Host"
{
    PageType = ListPlus;
    SourceTable = "NB534 Host";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout { area(Content) { field(Code; Rec.Code) { ApplicationArea = All; } part(Lines; "NB534 Host Fill Part") { ApplicationArea = All; } } }

    trigger OnOpenPage()
    begin
        CurrPage.Lines.Page.FillAndGet();
    end;
}

// H3, the extension's trigger: the part declares no OnOpenPage; its extension's only logs.
page 70555 "NB534 Host Fill Ext Part"
{
    PageType = ListPart;
    SourceTable = "NB534 Row";
    SourceTableTemporary = true;
    Editable = false;

    layout { area(Content) { repeater(Rows) { field("No."; Rec."No.") { ApplicationArea = All; } } } }

    procedure FillAndGet()
    var
        No: Integer;
    begin
        for No := 1 to 3 do begin
            Rec.Init();
            Rec."No." := No;
            Rec.Insert();
        end;
        Rec.Get(2);
    end;
}

pageextension 70556 "NB534 Host Fill Ext Log" extends "NB534 Host Fill Ext Part"
{
    trigger OnOpenPage()
    begin
        Log.Add('O');
    end;

    var
        Log: Codeunit "NB534 Log";
}

page 70557 "NB534 Host Fill Ext Host"
{
    PageType = ListPlus;
    SourceTable = "NB534 Host";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout { area(Content) { field(Code; Rec.Code) { ApplicationArea = All; } part(Lines; "NB534 Host Fill Ext Part") { ApplicationArea = All; } } }

    trigger OnOpenPage()
    begin
        CurrPage.Lines.Page.FillAndGet();
    end;
}

// H4: rows -1 and 0; the OnOpenPage gets row 0 (the blank key), a row after the first.
page 70558 "NB534 Zero Get Part"
{
    PageType = ListPart;
    SourceTable = "NB534 Row";
    SourceTableTemporary = true;
    Editable = false;

    layout { area(Content) { repeater(Rows) { field("No."; Rec."No.") { ApplicationArea = All; } } } }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        for No := -1 to 0 do begin
            Rec.Init();
            Rec."No." := No;
            Rec.Insert();
        end;
        Rec.Get(0);
    end;
}

// H4: rows -1 to 1; the OnOpenPage gets row 1.
page 70559 "NB534 One Get Part"
{
    PageType = ListPart;
    SourceTable = "NB534 Row";
    SourceTableTemporary = true;
    Editable = false;

    layout { area(Content) { repeater(Rows) { field("No."; Rec."No.") { ApplicationArea = All; } } } }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        for No := -1 to 1 do begin
            Rec.Init();
            Rec."No." := No;
            Rec.Insert();
        end;
        Rec.Get(1);
    end;
}

// H4: rows -1 and 0 inserted; Rec ends on the blank key it had, and no row is read.
page 70560 "NB534 Zero Kept Part"
{
    PageType = ListPart;
    SourceTable = "NB534 Row";
    SourceTableTemporary = true;
    Editable = false;

    layout { area(Content) { repeater(Rows) { field("No."; Rec."No.") { ApplicationArea = All; } } } }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        for No := -1 to 0 do begin
            Rec.Init();
            Rec."No." := No;
            Rec.Insert();
        end;
    end;
}

page 70561 "NB534 Zero Get Host"
{
    PageType = ListPlus;
    SourceTable = "NB534 Host";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout { area(Content) { field(Code; Rec.Code) { ApplicationArea = All; } part(Lines; "NB534 Zero Get Part") { ApplicationArea = All; } } }
}

page 70562 "NB534 One Get Host"
{
    PageType = ListPlus;
    SourceTable = "NB534 Host";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout { area(Content) { field(Code; Rec.Code) { ApplicationArea = All; } part(Lines; "NB534 One Get Part") { ApplicationArea = All; } } }
}

page 70563 "NB534 Zero Kept Host"
{
    PageType = ListPlus;
    SourceTable = "NB534 Host";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout { area(Content) { field(Code; Rec.Code) { ApplicationArea = All; } part(Lines; "NB534 Zero Kept Part") { ApplicationArea = All; } } }
}

// MED 1: a stored part, linked to its host, whose OnOpenPage ends with FindFirst.
page 70564 "NB534 Stored First Part"
{
    PageType = ListPart;
    SourceTable = "NB534 Stored Row";
    Editable = false;

    layout { area(Content) { repeater(Rows) { field("No."; Rec."No.") { ApplicationArea = All; } } } }

    trigger OnOpenPage()
    begin
        Rec.FindFirst();
    end;
}

page 70565 "NB534 Stored First Host"
{
    PageType = Document;
    SourceTable = "NB534 Host";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB534 Stored First Part") { ApplicationArea = All; SubPageLink = Code = field(Code); }
        }
    }
}
