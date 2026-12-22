codeunit 70650 "PF Log"
{
    SingleInstance = true;
    var
        Entries: Text;
        RowsMode: Integer;

    procedure Clear() begin Entries := ''; end;
    procedure Add(S: Text) begin Entries := Entries + S + ';'; end;
    procedure Dump(): Text begin exit(Entries); end;
    procedure SetMode(M: Integer) begin RowsMode := M; end;
    procedure Mode(): Integer begin exit(RowsMode); end;
}

table 70651 "PF Stored Host"
{
    fields
    {
        field(1; Code; Code[10]) { }
        field(2; Title; Text[30]) { }
        field(3; Note; Text[30]) { }
    }
    keys { key(PK; Code) { Clustered = true; } }
}

table 70652 "PF Part Row"
{
    fields
    {
        field(1; "Doc Code"; Code[10]) { }
        field(2; "Line No."; Integer) { }
        field(3; Label; Text[20]) { }
    }
    keys { key(PK; "Doc Code", "Line No.") { Clustered = true; } }
}

page 70653 "PF FactBox"
{
    PageType = CardPart;
    SourceTable = "PF Stored Host";
    ApplicationArea = All;
    layout { area(Content) { field(Title; Rec.Title) { ApplicationArea = All; } } }
}

page 70654 "PF Five Row Part"
{
    PageType = ListPart;
    SourceTable = "PF Part Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Label; Rec.Label) { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "PF Log";

    trigger OnOpenPage()
    var
        I: Integer;
        Count: Integer;
    begin
        if Log.Mode() = 2 then
            exit;
        if Log.Mode() = 1 then
            Count := 25
        else
            Count := 5;
        for I := 1 to Count do begin
            Rec.Init();
            Rec."Doc Code" := 'H1';
            Rec."Line No." := I * 10;
            Rec.Label := 'L' + Format(I);
            Rec.Insert();
        end;
        if Log.Mode() = 1 then begin
            Rec."Line No." := 20;
            Rec.Find('=');
        end else
            Rec.FindFirst();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Ok: Boolean;
    begin
        Ok := Rec.Find(Which);
        Log.Add('F:' + Which + '=' + Format(Ok));
        exit(Ok);
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Moved: Integer;
    begin
        Moved := Rec.Next(Steps);
        Log.Add('N:' + Format(Steps) + '=' + Format(Moved));
        exit(Moved);
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R:' + Format(Rec."Line No."));
    end;

    procedure AskOnce()
    begin
        Log.Add('U');
        CurrPage.Update(false);
    end;

    procedure AskTwice()
    begin
        Log.Add('U1');
        CurrPage.Update(false);
        Log.Add('U2');
        CurrPage.Update(false);
    end;

    procedure AskSave()
    begin
        Log.Add('US');
        CurrPage.Update(true);
    end;
}

page 70655 "PF Linked Part"
{
    PageType = ListPart;
    SourceTable = "PF Part Row";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "PF Log";

    trigger OnFindRecord(Which: Text): Boolean
    var
        Ok: Boolean;
    begin
        Ok := Rec.Find(Which);
        Log.Add('LF:' + Which + '=' + Format(Ok));
        exit(Ok);
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Moved: Integer;
    begin
        Moved := Rec.Next(Steps);
        Log.Add('LN:' + Format(Steps) + '=' + Format(Moved));
        exit(Moved);
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('LR:' + Format(Rec."Line No."));
    end;

    procedure AskOnce()
    begin
        Log.Add('LU');
        CurrPage.Update(false);
    end;
}

// Non-probe Card over a stored table with OnOpenPage code, three fields and a FactBox, whose OnAfterGetRecord asks Update(false).
page 70656 "PF Card Stored"
{
    PageType = Card;
    SourceTable = "PF Stored Host";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            field(Title; Rec.Title) { ApplicationArea = All; }
            field(Note; Rec.Note) { ApplicationArea = All; }
            part(Lines; "PF Five Row Part") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(FB; "PF FactBox")
            {
                ApplicationArea = All;
                SubPageLink = Code = field(Code);
            }
        }
    }

    trigger OnOpenPage()
    begin
        OpenRan := true;
    end;

    trigger OnAfterGetRecord()
    begin
        if OpenRan then
            CurrPage.Lines.Page.AskOnce();
    end;

    var
        OpenRan: Boolean;
}

// Non-probe Card whose content expr_call field (no Visible property) asks the part's Update(false), plus a Visible=true call field.
page 70658 "PF Card Linked"
{
    PageType = Card;
    SourceTable = "PF Stored Host";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "PF Linked Part")
            {
                ApplicationArea = All;
                SubPageLink = "Doc Code" = field(Code);
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.AskOnce();
    end;
}

page 70659 "PF List Host"
{
    PageType = List;
    SourceTable = "PF Stored Host";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            repeater(Rows) { field(Code; Rec.Code) { ApplicationArea = All; } }
            part(Lines; "PF Five Row Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.AskOnce();
    end;
}

page 70660 "PF Card Two Asks"
{
    PageType = Card;
    SourceTable = "PF Stored Host";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "PF Five Row Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.AskTwice();
    end;
}

page 70661 "PF Card Save Ask"
{
    PageType = Card;
    SourceTable = "PF Stored Host";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "PF Five Row Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.AskSave();
    end;
}

// Non-probe Card over a stored table with OnOpenPage code, three fields and a FactBox, whose OnAfterGetRecord asks Update(false).
page 70662 "PF Card Cold"
{
    PageType = Card;
    SourceTable = "PF Stored Host";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            field(Title; Rec.Title) { ApplicationArea = All; }
            field(Note; Rec.Note) { ApplicationArea = All; }
            part(Lines; "PF Five Row Part") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(FB; "PF FactBox")
            {
                ApplicationArea = All;
                SubPageLink = Code = field(Code);
            }
        }
    }

    trigger OnOpenPage()
    begin
        OpenRan := true;
    end;

    trigger OnAfterGetRecord()
    begin
        if OpenRan then
            CurrPage.Lines.Page.AskOnce();
    end;

    var
        OpenRan: Boolean;
}

page 70663 "PF Curr Part"
{
    PageType = ListPart;
    SourceTable = "PF Part Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Label; Rec.Label) { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "PF Log";

    trigger OnOpenPage()
    var
        I: Integer;
        Count: Integer;
    begin
        if Log.Mode() = 2 then
            exit;
        if Log.Mode() = 1 then
            Count := 25
        else
            Count := 5;
        for I := 1 to Count do begin
            Rec.Init();
            Rec."Doc Code" := 'H1';
            Rec."Line No." := I * 10;
            Rec.Label := 'L' + Format(I);
            Rec.Insert();
        end;
        if Log.Mode() = 1 then begin
            Rec."Line No." := 20;
            Rec.Find('=');
        end else
            Rec.FindFirst();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Ok: Boolean;
    begin
        Ok := Rec.Find(Which);
        Log.Add('F:' + Which + '=' + Format(Ok));
        exit(Ok);
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Moved: Integer;
    begin
        Moved := Rec.Next(Steps);
        Log.Add('N:' + Format(Steps) + '=' + Format(Moved));
        exit(Moved);
    end;

    trigger OnAfterGetCurrRecord()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R:' + Format(Rec."Line No."));
    end;

    procedure AskOnce()
    begin
        Log.Add('U');
        CurrPage.Update(false);
    end;

    procedure AskTwice()
    begin
        Log.Add('U1');
        CurrPage.Update(false);
        Log.Add('U2');
        CurrPage.Update(false);
    end;

    procedure AskSave()
    begin
        Log.Add('US');
        CurrPage.Update(true);
    end;
}

page 70664 "PF Many Part"
{
    PageType = ListPart;
    SourceTable = "PF Part Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Label; Rec.Label) { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "PF Log";

    trigger OnOpenPage()
    var
        I: Integer;
        Count: Integer;
    begin
        if Log.Mode() = 2 then
            exit;
        if Log.Mode() = 1 then
            Count := 25
        else
            Count := 25;
        for I := 1 to Count do begin
            Rec.Init();
            Rec."Doc Code" := 'H1';
            Rec."Line No." := I * 10;
            Rec.Label := 'L' + Format(I);
            Rec.Insert();
        end;
        if Log.Mode() = 1 then begin
            Rec."Line No." := 20;
            Rec.Find('=');
        end else
            Rec.FindFirst();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Ok: Boolean;
    begin
        Ok := Rec.Find(Which);
        Log.Add('F:' + Which + '=' + Format(Ok));
        exit(Ok);
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Moved: Integer;
    begin
        Moved := Rec.Next(Steps);
        Log.Add('N:' + Format(Steps) + '=' + Format(Moved));
        exit(Moved);
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R:' + Format(Rec."Line No."));
    end;

    procedure AskOnce()
    begin
        Log.Add('U');
        CurrPage.Update(false);
    end;

    procedure AskTwice()
    begin
        Log.Add('U1');
        CurrPage.Update(false);
        Log.Add('U2');
        CurrPage.Update(false);
    end;

    procedure AskSave()
    begin
        Log.Add('US');
        CurrPage.Update(true);
    end;
}

page 70665 "PF Find Once Part"
{
    PageType = ListPart;
    SourceTable = "PF Part Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Label; Rec.Label) { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "PF Log";

    trigger OnOpenPage()
    var
        I: Integer;
        Count: Integer;
    begin
        if Log.Mode() = 2 then
            exit;
        if Log.Mode() = 1 then
            Count := 25
        else
            Count := 5;
        for I := 1 to Count do begin
            Rec.Init();
            Rec."Doc Code" := 'H1';
            Rec."Line No." := I * 10;
            Rec.Label := 'L' + Format(I);
            Rec.Insert();
        end;
        if Log.Mode() = 1 then begin
            Rec."Line No." := 20;
            Rec.Find('=');
        end else
            Rec.FindFirst();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Ok: Boolean;
    begin
        Ok := false;
        if Which <> '=>' then
            Ok := Rec.Find(Which);
        Log.Add('F:' + Which + '=' + Format(Ok));
        exit(Ok);
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Moved: Integer;
    begin
        Moved := Rec.Next(Steps);
        Log.Add('N:' + Format(Steps) + '=' + Format(Moved));
        exit(Moved);
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R:' + Format(Rec."Line No."));
    end;

    procedure AskOnce()
    begin
        Log.Add('U');
        CurrPage.Update(false);
    end;

    procedure AskTwice()
    begin
        Log.Add('U1');
        CurrPage.Update(false);
        Log.Add('U2');
        CurrPage.Update(false);
    end;

    procedure AskSave()
    begin
        Log.Add('US');
        CurrPage.Update(true);
    end;
}

page 70666 "PF Card Curr"
{
    PageType = Card;
    SourceTable = "PF Stored Host";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "PF Curr Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.AskOnce();
    end;
}

page 70667 "PF Card Many"
{
    PageType = Card;
    SourceTable = "PF Stored Host";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "PF Many Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.AskOnce();
    end;
}

page 70668 "PF Card Find Once"
{
    PageType = Card;
    SourceTable = "PF Stored Host";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "PF Find Once Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.AskOnce();
    end;
}

page 70669 "PF Card FactBox List"
{
    PageType = Card;
    SourceTable = "PF Stored Host";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Lines; "PF Five Row Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.AskOnce();
    end;
}

page 70670 "PF Card Two Parts"
{
    PageType = Card;
    SourceTable = "PF Stored Host";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "PF Five Row Part") { ApplicationArea = All; }
            part(More; "PF Five Row Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.AskOnce();
        CurrPage.More.Page.AskOnce();
    end;
}

page 70673 "PF Ext Part"
{
    PageType = ListPart;
    SourceTable = "PF Part Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Label; Rec.Label) { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "PF Log";

    trigger OnOpenPage()
    var
        I: Integer;
        Count: Integer;
    begin
        if Log.Mode() = 2 then
            exit;
        if Log.Mode() = 1 then
            Count := 25
        else
            Count := 5;
        for I := 1 to Count do begin
            Rec.Init();
            Rec."Doc Code" := 'H1';
            Rec."Line No." := I * 10;
            Rec.Label := 'L' + Format(I);
            Rec.Insert();
        end;
        if Log.Mode() = 1 then begin
            Rec."Line No." := 20;
            Rec.Find('=');
        end else
            Rec.FindFirst();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Ok: Boolean;
    begin
        Ok := Rec.Find(Which);
        Log.Add('F:' + Which + '=' + Format(Ok));
        exit(Ok);
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Moved: Integer;
    begin
        Moved := Rec.Next(Steps);
        Log.Add('N:' + Format(Steps) + '=' + Format(Moved));
        exit(Moved);
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R:' + Format(Rec."Line No."));
    end;

    procedure AskOnce()
    begin
        Log.Add('U');
        CurrPage.Update(false);
    end;

    procedure AskTwice()
    begin
        Log.Add('U1');
        CurrPage.Update(false);
        Log.Add('U2');
        CurrPage.Update(false);
    end;

    procedure AskSave()
    begin
        Log.Add('US');
        CurrPage.Update(true);
    end;
}

pageextension 70674 "PF Ext Part Curr" extends "PF Ext Part"
{
    trigger OnAfterGetCurrRecord()
    begin
    end;
}

page 70675 "PF Card Ext"
{
    PageType = Card;
    SourceTable = "PF Stored Host";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "PF Ext Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.AskOnce();
    end;
}
