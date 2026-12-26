// Generated shapes of al-runner issue 11673 (load_lines_first_read.rs): the base app of the ListPlus hosts and their lines.
table 50100 "NB Row"
{
    fields { field(1; "No."; Code[10]) { } }
    keys { key(PK; "No.") { } }
}

table 50101 "NB Line"
{
    fields
    {
        field(1; "Line No."; Integer) { }
        field(2; Capacity; Integer) { }
    }
    keys { key(PK; "Line No.") { } }

    procedure FillLines()
    var
        i: Integer;
    begin
        for i := 1 to 2 do begin
            Rec.Init();
            Rec."Line No." := i;
            Rec.Capacity := i * 8;
            Rec.Insert();
        end;
        Rec.FindFirst();
    end;
}

codeunit 50102 "NB Log"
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

page 50200 "NB Lines 0"
{
    PageType = ListPart;
    SourceTable = "NB Line";
    SourceTableTemporary = true;
    Editable = false;
    InsertAllowed = false;
    DeleteAllowed = false;
    LinksAllowed = false;
    SaveValues = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                ShowCaption = false;
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Capacity; Rec.Capacity) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Written: Record "NB Row";
    begin
        Rec.FillLines();
        
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        Log.Add('lines(' + Which + ')');
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    procedure Touch()
    begin
    end;

    var
        Log: Codeunit "NB Log";
}

page 50300 "NB Host 0"
{
    PageType = ListPlus;
    SourceTable = "NB Row";

    layout
    {
        area(Content)
        {
            group(Options)
            {
                field(ViewBy; ViewBy) { ApplicationArea = All;  }
                
            }
            part(Lines; "NB Lines 0") { ApplicationArea = All; }
        }
    }

    var
        ViewBy: Integer;
}

page 50201 "NB Lines 1"
{
    PageType = ListPart;
    SourceTable = "NB Line";
    SourceTableTemporary = true;
    Editable = false;
    InsertAllowed = false;
    DeleteAllowed = false;
    LinksAllowed = false;
    SaveValues = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                ShowCaption = false;
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Capacity; Rec.Capacity) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Written: Record "NB Row";
    begin
        Rec.FillLines();
        
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        Log.Add('lines(' + Which + ')');
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    procedure Touch()
    begin
    end;

    var
        Log: Codeunit "NB Log";
}

page 50301 "NB Host 1"
{
    PageType = ListPlus;
    SourceTable = "NB Row";

    layout
    {
        area(Content)
        {
            group(Options)
            {
                field(ViewBy; ViewBy) { ApplicationArea = All;  }
                
            }
            part(Lines; "NB Lines 1") { ApplicationArea = All; }
        }
    }

    var
        ViewBy: Integer;
}

page 50202 "NB Lines 2"
{
    PageType = ListPart;
    SourceTable = "NB Line";
    SourceTableTemporary = true;
    Editable = false;
    InsertAllowed = false;
    DeleteAllowed = false;
    LinksAllowed = false;
    SaveValues = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                ShowCaption = false;
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Capacity; Rec.Capacity) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Written: Record "NB Row";
    begin
        Rec.FillLines();
        
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        Log.Add('lines(' + Which + ')');
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    procedure Touch()
    begin
    end;

    var
        Log: Codeunit "NB Log";
}

page 50302 "NB Host 2"
{
    PageType = ListPlus;
    SourceTable = "NB Row";

    layout
    {
        area(Content)
        {
            group(Options)
            {
                field(ViewBy; ViewBy) { ApplicationArea = All;  }
                
            }
            part(Lines; "NB Lines 2") { ApplicationArea = All; }
        }
    }

    var
        ViewBy: Integer;
}

page 50203 "NB Lines 3"
{
    PageType = ListPart;
    SourceTable = "NB Line";
    SourceTableTemporary = true;
    Editable = false;
    InsertAllowed = false;
    DeleteAllowed = false;
    LinksAllowed = false;
    SaveValues = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                ShowCaption = false;
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Capacity; Rec.Capacity) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Written: Record "NB Row";
    begin
        Rec.FillLines();
        
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        Log.Add('lines(' + Which + ')');
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    procedure Touch()
    begin
    end;

    var
        Log: Codeunit "NB Log";
}

page 50303 "NB Host 3"
{
    PageType = ListPlus;
    SourceTable = "NB Row";

    layout
    {
        area(Content)
        {
            group(Options)
            {
                field(ViewBy; ViewBy) { ApplicationArea = All;  }
                
            }
            part(Lines; "NB Lines 3") { ApplicationArea = All; }
        }
    }

    var
        ViewBy: Integer;
}
