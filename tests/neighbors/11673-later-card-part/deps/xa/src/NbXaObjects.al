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

page 50204 "NB Lines 4"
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

page 50304 "NB Host 4"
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
            part(Lines; "NB Lines 4") { ApplicationArea = All; }
        }
    }

    var
        ViewBy: Integer;
}

page 50205 "NB Lines 5"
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

page 50305 "NB Host 5"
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
            part(Lines; "NB Lines 5") { ApplicationArea = All; }
        }
    }

    var
        ViewBy: Integer;
}

page 50206 "NB Lines 6"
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

page 50306 "NB Host 6"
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
            part(Lines; "NB Lines 6") { ApplicationArea = All; }
        }
    }

    var
        ViewBy: Integer;
}

page 50207 "NB Lines 7"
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

page 50307 "NB Host 7"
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
            part(Lines; "NB Lines 7") { ApplicationArea = All; }
        }
    }

    var
        ViewBy: Integer;
}

page 50208 "NB Lines 8"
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

page 50308 "NB Host 8"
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
            part(Lines; "NB Lines 8") { ApplicationArea = All; }
        }
    }

    var
        ViewBy: Integer;
}

page 50209 "NB Lines 9"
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

page 50309 "NB Host 9"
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
            part(Lines; "NB Lines 9") { ApplicationArea = All; }
        }
    }

    var
        ViewBy: Integer;
}

page 50210 "NB Lines 10"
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

page 50310 "NB Host 10"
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
            part(Lines; "NB Lines 10") { ApplicationArea = All; }
        }
    }

    var
        ViewBy: Integer;
}

page 50211 "NB Lines 11"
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

page 50311 "NB Host 11"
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
            part(Lines; "NB Lines 11") { ApplicationArea = All; }
        }
    }

    var
        ViewBy: Integer;
}

page 50212 "NB Lines 12"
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

page 50312 "NB Host 12"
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
            part(Lines; "NB Lines 12") { ApplicationArea = All; }
        }
    }

    var
        ViewBy: Integer;
}

page 50213 "NB Lines 13"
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

page 50313 "NB Host 13"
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
            part(Lines; "NB Lines 13") { ApplicationArea = All; }
        }
    }

    var
        ViewBy: Integer;
}

page 50214 "NB Lines 14"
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

page 50314 "NB Host 14"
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
            part(Lines; "NB Lines 14") { ApplicationArea = All; }
        }
    }

    var
        ViewBy: Integer;
}

page 50215 "NB Lines 15"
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

page 50315 "NB Host 15"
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
            part(Lines; "NB Lines 15") { ApplicationArea = All; }
        }
    }

    var
        ViewBy: Integer;
}

page 50216 "NB Lines 16"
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

page 50316 "NB Host 16"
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
            part(Lines; "NB Lines 16") { ApplicationArea = All; }
        }
    }

    var
        ViewBy: Integer;
}

page 50217 "NB Lines 17"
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

page 50317 "NB Host 17"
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
            part(Lines; "NB Lines 17") { ApplicationArea = All; }
        }
    }

    var
        ViewBy: Integer;
}

page 50218 "NB Lines 18"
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

page 50318 "NB Host 18"
{
    PageType = Card;
    SourceTable = "NB Row";

    layout
    {
        area(Content)
        {
            group(Options)
            {
                field(ViewBy; ViewBy) { ApplicationArea = All;  }
                
            }
            part(Lines; "NB Lines 18") { ApplicationArea = All; }
        }
    }

    var
        ViewBy: Integer;
}

page 50219 "NB Lines 19"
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

page 50319 "NB Host 19"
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
            part(Lines; "NB Lines 19") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    var
        ViewBy: Integer;
}

page 50220 "NB Lines 20"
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

page 50320 "NB Host 20"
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
                field(No; Rec."No.") { ApplicationArea = All; }
            }
            part(Lines; "NB Lines 20") { ApplicationArea = All; }
        }
    }

    var
        ViewBy: Integer;
}

page 50221 "NB Lines 21"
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

page 50321 "NB Host 21"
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
            part(Lines; "NB Lines 21") { ApplicationArea = All; }
        }
    }

    var
        ViewBy: Integer;
}

page 50222 "NB Lines 22"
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

page 50322 "NB Host 22"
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
            part(Lines; "NB Lines 22") { ApplicationArea = All; }
        }
    }

    var
        ViewBy: Integer;
}

page 50223 "NB Lines 23"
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
        Rec.SetRange("Line No.", 1, 2);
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

page 50323 "NB Host 23"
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
            part(Lines; "NB Lines 23") { ApplicationArea = All; }
        }
    }

    var
        ViewBy: Integer;
}

page 50224 "NB Lines 24"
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
        exit(true);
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

page 50324 "NB Host 24"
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
            part(Lines; "NB Lines 24") { ApplicationArea = All; }
        }
    }

    var
        ViewBy: Integer;
}

page 50225 "NB Lines 25"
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

page 50325 "NB Host 25"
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
            part(Lines; "NB Lines 25") { ApplicationArea = All; }
        }
    }

    var
        ViewBy: Integer;
}

page 50226 "NB Lines 26"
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

page 50326 "NB Host 26"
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
            part(Lines; "NB Lines 26") { ApplicationArea = All; }
        }
    }

    var
        ViewBy: Integer;
}

page 50227 "NB Lines 27"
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
        Written."No." := 'W'; Written.Insert();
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

page 50327 "NB Host 27"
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
            part(Lines; "NB Lines 27") { ApplicationArea = All; }
        }
    }

    var
        ViewBy: Integer;
}

page 50228 "NB Lines 28"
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

page 50328 "NB Host 28"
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
            part(Lines; "NB Lines 28") { ApplicationArea = All; }
        }
    }

    var
        ViewBy: Integer;
}

page 50229 "NB Lines 29"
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

page 50329 "NB Host 29"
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
            part(Lines; "NB Lines 29") { ApplicationArea = All; }
        }
    }

    var
        ViewBy: Integer;
}

page 50230 "NB Lines 30"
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

page 50330 "NB Host 30"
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
            part(Lines; "NB Lines 30") { ApplicationArea = All; }
        }
    }

    var
        ViewBy: Integer;
}

page 50231 "NB Lines 31"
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

page 50331 "NB Host 31"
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
            part(Lines; "NB Lines 31") { ApplicationArea = All; }
        }
    }

    var
        ViewBy: Integer;
}

page 50232 "NB Lines 32"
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

page 50332 "NB Host 32"
{
    PageType = ListPlus;
    SourceTable = "NB Row";

    layout
    {
        area(Content)
        {
            group(Options)
            {
                field(ViewBy; ViewBy) { ApplicationArea = All; ShowCaption = false; }
                
            }
            part(Lines; "NB Lines 32") { ApplicationArea = All; }
        }
    }

    var
        ViewBy: Integer;
}

page 50233 "NB Lines 33"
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
        Rec.Ascending(false); Rec.FindFirst();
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

page 50333 "NB Host 33"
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
            part(Lines; "NB Lines 33") { ApplicationArea = All; }
        }
    }

    var
        ViewBy: Integer;
}

page 50234 "NB Lines 34"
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
        Rec.Mark(true);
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

page 50334 "NB Host 34"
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
            part(Lines; "NB Lines 34") { ApplicationArea = All; }
        }
    }

    var
        ViewBy: Integer;
}

page 50235 "NB Lines 35"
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
        Rec.Capacity := 99;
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

page 50335 "NB Host 35"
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
            part(Lines; "NB Lines 35") { ApplicationArea = All; }
        }
    }

    var
        ViewBy: Integer;
}

page 50236 "NB Lines 36"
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

page 50336 "NB Host 36"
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
            part(Lines; "NB Lines 36") { ApplicationArea = All; }
        }
    }

    var
        ViewBy: Integer;
}

page 50237 "NB Lines 37"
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

page 50337 "NB Host 37"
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
            part(Lines; "NB Lines 37") { ApplicationArea = All; }
        }
    }

    var
        ViewBy: Integer;
}

page 50238 "NB Lines 38"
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

page 50338 "NB Host 38"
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
            part(Lines; "NB Lines 38") { ApplicationArea = All; }
        }
    }

    var
        ViewBy: Integer;
}

page 50239 "NB Lines 39"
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

page 50339 "NB Host 39"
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
            part(Lines; "NB Lines 39") { ApplicationArea = All; }
        }
    }

    var
        ViewBy: Integer;
}

page 50240 "NB Lines 40"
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
        Rec.FindLast();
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

page 50340 "NB Host 40"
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
            part(Lines; "NB Lines 40") { ApplicationArea = All; }
        }
    }

    var
        ViewBy: Integer;
}

page 50241 "NB Lines 41"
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

page 50341 "NB Host 41"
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
            part(Lines; "NB Lines 41") { ApplicationArea = All; }
        }
    }

    var
        ViewBy: Integer;
}

page 50242 "NB Lines 42"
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

page 50342 "NB Host 42"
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
            part(Lines; "NB Lines 42") { ApplicationArea = All; }
        }
    }

    var
        ViewBy: Integer;
}

page 50243 "NB Lines 43"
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

page 50343 "NB Host 43"
{
    PageType = ListPlus;
    Editable = false;
    SourceTable = "NB Row";

    layout
    {
        area(Content)
        {
            group(Options)
            {
                field(ViewBy; ViewBy) { ApplicationArea = All;  }
                
            }
            part(Lines; "NB Lines 43") { ApplicationArea = All; }
        }
    }

    var
        ViewBy: Integer;
}

page 50244 "NB Lines 44"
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

page 50344 "NB Host 44"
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
            part(Lines; "NB Lines 44") { ApplicationArea = All; }
        }
    }

    var
        ViewBy: Integer;
}

page 50245 "NB Lines 45"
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

page 50345 "NB Host 45"
{
    PageType = ListPlus;
    SourceTableView = sorting("No.") order(descending);
    SourceTable = "NB Row";

    layout
    {
        area(Content)
        {
            group(Options)
            {
                field(ViewBy; ViewBy) { ApplicationArea = All;  }
                
            }
            part(Lines; "NB Lines 45") { ApplicationArea = All; }
        }
    }

    var
        ViewBy: Integer;
}

page 50246 "NB Lines 46"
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

page 50346 "NB Host 46"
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
            part(Lines; "NB Lines 46") { ApplicationArea = All; }
        }
    }

    var
        ViewBy: Integer;
}

page 50247 "NB Lines 47"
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

page 50347 "NB Host 47"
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
            systempart(Notes; Notes) { }
            part(Lines; "NB Lines 47") { ApplicationArea = All; }
        }
    }

    var
        ViewBy: Integer;
}

page 50248 "NB Lines 48"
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
        CurrPage.Update(false);
        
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

page 50348 "NB Host 48"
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
            part(Lines; "NB Lines 48") { ApplicationArea = All; }
        }
    }

    var
        ViewBy: Integer;
}

page 50249 "NB Lines 49"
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

page 50349 "NB Host 49"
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
            part(Lines; "NB Lines 49") { ApplicationArea = All; }
        }
    }

    var
        ViewBy: Integer;
}

page 50250 "NB Lines 50"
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

page 50350 "NB Host 50"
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
            part(Lines; "NB Lines 50") { ApplicationArea = All; }
        }
    }

    var
        ViewBy: Integer;
}

page 50251 "NB Lines 51"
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
        CurrPage.Editable(true);
        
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

page 50351 "NB Host 51"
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
            part(Lines; "NB Lines 51") { ApplicationArea = All; }
        }
    }

    var
        ViewBy: Integer;
}

page 50252 "NB Lines 52"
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

page 50352 "NB Host 52"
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
            part(Lines; "NB Lines 52") { ApplicationArea = All; }
        }
    }

    var
        ViewBy: Integer;
}
