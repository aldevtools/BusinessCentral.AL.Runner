// Neighbors of al-runner issue 10534: a part without OnFindRecord whose OnOpenPage leaves Rec on a row other than the first
// of its view. Corpus probe PR 2071 (pages/parts/PartOpenReadsTwiceOpenPage.al) measures one shape: the plain ListPart of a
// ListPlus host opened by OpenEdit, whose OnAfterGetRecord asks the part's CurrPage.Update(false); BC opens the part on the
// row its OnOpenPage got. Every other shape here is not measured.

table 70520 "NB534 Row"
{
    DataClassification = SystemMetadata;
    fields { field(1; "No."; Integer) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 70521 "NB534 Host"
{
    DataClassification = SystemMetadata;
    fields { field(1; Code; Code[10]) { } }
    keys { key(PK; Code) { Clustered = true; } }
}

table 70522 "NB534 Stored Row"
{
    DataClassification = SystemMetadata;
    fields { field(1; Code; Code[10]) { } field(2; "No."; Integer) { } }
    keys { key(PK; Code, "No.") { Clustered = true; } }
}

codeunit 70523 "NB534 Log"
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
}

// The probe's plain part: OnOpenPage fills rows 1 to 30 and ends with Get on row 2.
page 70524 "NB534 Get Part"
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
        for No := 1 to 30 do begin
            Rec.Init();
            Rec."No." := No;
            Rec.Insert();
        end;
        Rec.Get(2);
        Log.Add('O' + Format(Rec."No."));
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('P' + Format(Rec."No."));
    end;

    var
        Log: Codeunit "NB534 Log";

    procedure Ask(Save: Boolean)
    begin
        Log.Add('U');
        CurrPage.Update(Save);
    end;
}

// The same part, its OnOpenPage ending with FindFirst: Rec on the first row.
page 70525 "NB534 First Part"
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
        for No := 1 to 30 do begin
            Rec.Init();
            Rec."No." := No;
            Rec.Insert();
        end;
        Rec.FindFirst();
        Log.Add('O' + Format(Rec."No."));
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('P' + Format(Rec."No."));
    end;

    var
        Log: Codeunit "NB534 Log";

    procedure Ask(Save: Boolean)
    begin
        Log.Add('U');
        CurrPage.Update(Save);
    end;
}

// A find part whose OnOpenPage ends with Get on row 2: its rows come from OnFindRecord.
page 70526 "NB534 Find Part"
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
        for No := 1 to 30 do begin
            Rec.Init();
            Rec."No." := No;
            Rec.Insert();
        end;
        Rec.Get(2);
        Log.Add('O' + Format(Rec."No."));
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('P' + Format(Rec."No."));
    end;

    var
        Log: Codeunit "NB534 Log";
}

// A CardPart whose OnOpenPage fills rows 1 to 3 and ends with Get on row 2.
page 70527 "NB534 Card Part"
{
    PageType = CardPart;
    SourceTable = "NB534 Row";
    SourceTableTemporary = true;
    Editable = false;

    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } } }

    trigger OnOpenPage()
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

// A ListPart without an OnOpenPage of its own; the extension below adds one that ends with Get on row 2.
page 70528 "NB534 Ext Part"
{
    PageType = ListPart;
    SourceTable = "NB534 Row";
    SourceTableTemporary = true;
    Editable = false;

    layout { area(Content) { repeater(Rows) { field("No."; Rec."No.") { ApplicationArea = All; } } } }
}

pageextension 70529 "NB534 Ext Part Fill" extends "NB534 Ext Part"
{
    trigger OnOpenPage()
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

// A ListPart over a stored table, linked to its host, whose OnOpenPage gets the host's second row.
page 70530 "NB534 Stored Part"
{
    PageType = ListPart;
    SourceTable = "NB534 Stored Row";
    Editable = false;

    layout { area(Content) { repeater(Rows) { field("No."; Rec."No.") { ApplicationArea = All; } } } }

    trigger OnOpenPage()
    begin
        Rec.Get('A', 2);
    end;
}

// The probe's host: ListPlus, its OnAfterGetRecord asks the part's Update(false).
page 70531 "NB534 Ask Host"
{
    PageType = ListPlus;
    SourceTable = "NB534 Host";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout { area(Content) { field(Code; Rec.Code) { ApplicationArea = All; } part(Lines; "NB534 Get Part") { ApplicationArea = All; } } }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Ask(false);
    end;
}

// The same host asking Update(true).
page 70532 "NB534 Ask True Host"
{
    PageType = ListPlus;
    SourceTable = "NB534 Host";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout { area(Content) { field(Code; Rec.Code) { ApplicationArea = All; } part(Lines; "NB534 Get Part") { ApplicationArea = All; } } }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Ask(true);
    end;
}

// A ListPlus host that asks nothing.
page 70533 "NB534 Quiet Host"
{
    PageType = ListPlus;
    SourceTable = "NB534 Host";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout { area(Content) { field(Code; Rec.Code) { ApplicationArea = All; } part(Lines; "NB534 Get Part") { ApplicationArea = All; } } }
}

// A Card host that asks the part's Update(false).
page 70534 "NB534 Card Ask Host"
{
    PageType = Card;
    SourceTable = "NB534 Host";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout { area(Content) { field(Code; Rec.Code) { ApplicationArea = All; } part(Lines; "NB534 Get Part") { ApplicationArea = All; } } }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Ask(false);
    end;
}

// The ListPlus host of the FindFirst part, asking its Update(false).
page 70535 "NB534 First Host"
{
    PageType = ListPlus;
    SourceTable = "NB534 Host";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout { area(Content) { field(Code; Rec.Code) { ApplicationArea = All; } part(Lines; "NB534 First Part") { ApplicationArea = All; } } }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Ask(false);
    end;
}

// A ListPlus host of the find part.
page 70536 "NB534 Find Host"
{
    PageType = ListPlus;
    SourceTable = "NB534 Host";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout { area(Content) { field(Code; Rec.Code) { ApplicationArea = All; } part(Lines; "NB534 Find Part") { ApplicationArea = All; } } }
}

// A ListPlus host of the CardPart.
page 70537 "NB534 Card Part Host"
{
    PageType = ListPlus;
    SourceTable = "NB534 Host";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout { area(Content) { field(Code; Rec.Code) { ApplicationArea = All; } part(Lines; "NB534 Card Part") { ApplicationArea = All; } } }
}

// A ListPlus host of the part whose OnOpenPage comes from an extension.
page 70538 "NB534 Ext Host"
{
    PageType = ListPlus;
    SourceTable = "NB534 Host";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout { area(Content) { field(Code; Rec.Code) { ApplicationArea = All; } part(Lines; "NB534 Ext Part") { ApplicationArea = All; } } }
}

// A Document host of the stored part, linked by Code.
page 70539 "NB534 Stored Host"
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
            part(Lines; "NB534 Stored Part") { ApplicationArea = All; SubPageLink = Code = field(Code); }
        }
    }
}
