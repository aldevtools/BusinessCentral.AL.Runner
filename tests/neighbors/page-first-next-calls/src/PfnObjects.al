table 71000 "PFN Head"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Name; Text[30]) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 71001 "PFN Line"
{
    fields
    {
        field(1; "Head No."; Code[10]) { }
        field(2; "Line No."; Integer) { }
        field(3; Name; Text[30]) { }
    }
    keys { key(PK; "Head No.", "Line No.") { Clustered = true; } }
}

codeunit 71002 "PFN Log"
{
    SingleInstance = true;

    var
        Text: Text;

    procedure Add(T: Text)
    begin
        Text += T + ';';
    end;

    procedure Take() R: Text
    begin
        R := Text;
        Text := '';
    end;
}

page 71011 "PFN WDF"
{
    PageType = Worksheet;
    SourceTable = "PFN Line";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnFindRecord(Which: Text): Boolean
    var
        Found: Boolean;
    begin
        Found := Rec.Find(Which);
        L.Add('F' + Which + ':' + Format(Rec."Line No."));
        exit(Found);
    end;

    var
        L: Codeunit "PFN Log";
}

page 71012 "PFN WDFN"
{
    PageType = Worksheet;
    SourceTable = "PFN Line";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnFindRecord(Which: Text): Boolean
    var
        Found: Boolean;
    begin
        Found := Rec.Find(Which);
        L.Add('F' + Which + ':' + Format(Rec."Line No."));
        exit(Found);
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Done: Integer;
    begin
        Done := Rec.Next(Steps);
        L.Add('N' + Format(Steps) + '=' + Format(Done) + ':' + Format(Rec."Line No."));
        exit(Done);
    end;

    var
        L: Codeunit "PFN Log";
}

page 71013 "PFN WTFN"
{
    PageType = Worksheet;
    SourceTable = "PFN Line";
    ApplicationArea = All;
    SourceTableTemporary = true;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Db: Record "PFN Line";
    begin
        if Db.FindSet() then
            repeat
                Rec := Db;
                Rec.Insert();
            until Db.Next() = 0;
        if Rec.FindFirst() then;
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Found: Boolean;
    begin
        Found := Rec.Find(Which);
        L.Add('F' + Which + ':' + Format(Rec."Line No."));
        exit(Found);
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Done: Integer;
    begin
        Done := Rec.Next(Steps);
        L.Add('N' + Format(Steps) + '=' + Format(Done) + ':' + Format(Rec."Line No."));
        exit(Done);
    end;

    var
        L: Codeunit "PFN Log";
}

page 71014 "PFN WDFGC"
{
    PageType = Worksheet;
    SourceTable = "PFN Line";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnFindRecord(Which: Text): Boolean
    var
        Found: Boolean;
    begin
        Found := Rec.Find(Which);
        L.Add('F' + Which + ':' + Format(Rec."Line No."));
        exit(Found);
    end;

    trigger OnAfterGetRecord()
    begin
        L.Add('G:' + Format(Rec."Line No."));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        L.Add('C:' + Format(Rec."Line No."));
    end;

    var
        L: Codeunit "PFN Log";
}

page 71015 "PFN WDAll"
{
    PageType = Worksheet;
    SourceTable = "PFN Line";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnFindRecord(Which: Text): Boolean
    var
        Found: Boolean;
    begin
        Found := Rec.Find(Which);
        L.Add('F' + Which + ':' + Format(Rec."Line No."));
        exit(Found);
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Done: Integer;
    begin
        Done := Rec.Next(Steps);
        L.Add('N' + Format(Steps) + '=' + Format(Done) + ':' + Format(Rec."Line No."));
        exit(Done);
    end;

    trigger OnAfterGetRecord()
    begin
        L.Add('G:' + Format(Rec."Line No."));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        L.Add('C:' + Format(Rec."Line No."));
    end;

    trigger OnModifyRecord(): Boolean
    begin
        L.Add('M:' + Format(Rec."Line No."));
        exit(true);
    end;

    var
        L: Codeunit "PFN Log";
}

page 71016 "PFN WTAll"
{
    PageType = Worksheet;
    SourceTable = "PFN Line";
    ApplicationArea = All;
    SourceTableTemporary = true;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Db: Record "PFN Line";
    begin
        if Db.FindSet() then
            repeat
                Rec := Db;
                Rec.Insert();
            until Db.Next() = 0;
        if Rec.FindFirst() then;
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Found: Boolean;
    begin
        Found := Rec.Find(Which);
        L.Add('F' + Which + ':' + Format(Rec."Line No."));
        exit(Found);
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Done: Integer;
    begin
        Done := Rec.Next(Steps);
        L.Add('N' + Format(Steps) + '=' + Format(Done) + ':' + Format(Rec."Line No."));
        exit(Done);
    end;

    trigger OnAfterGetRecord()
    begin
        L.Add('G:' + Format(Rec."Line No."));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        L.Add('C:' + Format(Rec."Line No."));
    end;

    trigger OnModifyRecord(): Boolean
    begin
        L.Add('M:' + Format(Rec."Line No."));
        exit(true);
    end;

    var
        L: Codeunit "PFN Log";
}

page 71017 "PFN WDGC"
{
    PageType = Worksheet;
    SourceTable = "PFN Line";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        L.Add('G:' + Format(Rec."Line No."));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        L.Add('C:' + Format(Rec."Line No."));
    end;

    var
        L: Codeunit "PFN Log";
}

page 71018 "PFN WTGC"
{
    PageType = Worksheet;
    SourceTable = "PFN Line";
    ApplicationArea = All;
    SourceTableTemporary = true;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Db: Record "PFN Line";
    begin
        if Db.FindSet() then
            repeat
                Rec := Db;
                Rec.Insert();
            until Db.Next() = 0;
        if Rec.FindFirst() then;
    end;

    trigger OnAfterGetRecord()
    begin
        L.Add('G:' + Format(Rec."Line No."));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        L.Add('C:' + Format(Rec."Line No."));
    end;

    var
        L: Codeunit "PFN Log";
}

page 71019 "PFN LDF"
{
    PageType = List;
    SourceTable = "PFN Line";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnFindRecord(Which: Text): Boolean
    var
        Found: Boolean;
    begin
        Found := Rec.Find(Which);
        L.Add('F' + Which + ':' + Format(Rec."Line No."));
        exit(Found);
    end;

    var
        L: Codeunit "PFN Log";
}

page 71020 "PFN LDFN"
{
    PageType = List;
    SourceTable = "PFN Line";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnFindRecord(Which: Text): Boolean
    var
        Found: Boolean;
    begin
        Found := Rec.Find(Which);
        L.Add('F' + Which + ':' + Format(Rec."Line No."));
        exit(Found);
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Done: Integer;
    begin
        Done := Rec.Next(Steps);
        L.Add('N' + Format(Steps) + '=' + Format(Done) + ':' + Format(Rec."Line No."));
        exit(Done);
    end;

    var
        L: Codeunit "PFN Log";
}

page 71021 "PFN LDFGC"
{
    PageType = List;
    SourceTable = "PFN Line";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnFindRecord(Which: Text): Boolean
    var
        Found: Boolean;
    begin
        Found := Rec.Find(Which);
        L.Add('F' + Which + ':' + Format(Rec."Line No."));
        exit(Found);
    end;

    trigger OnAfterGetRecord()
    begin
        L.Add('G:' + Format(Rec."Line No."));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        L.Add('C:' + Format(Rec."Line No."));
    end;

    var
        L: Codeunit "PFN Log";
}

page 71022 "PFN LDAll"
{
    PageType = List;
    SourceTable = "PFN Line";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnFindRecord(Which: Text): Boolean
    var
        Found: Boolean;
    begin
        Found := Rec.Find(Which);
        L.Add('F' + Which + ':' + Format(Rec."Line No."));
        exit(Found);
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Done: Integer;
    begin
        Done := Rec.Next(Steps);
        L.Add('N' + Format(Steps) + '=' + Format(Done) + ':' + Format(Rec."Line No."));
        exit(Done);
    end;

    trigger OnAfterGetRecord()
    begin
        L.Add('G:' + Format(Rec."Line No."));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        L.Add('C:' + Format(Rec."Line No."));
    end;

    trigger OnModifyRecord(): Boolean
    begin
        L.Add('M:' + Format(Rec."Line No."));
        exit(true);
    end;

    var
        L: Codeunit "PFN Log";
}

page 71023 "PFN LTAll"
{
    PageType = List;
    SourceTable = "PFN Line";
    ApplicationArea = All;
    SourceTableTemporary = true;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Db: Record "PFN Line";
    begin
        if Db.FindSet() then
            repeat
                Rec := Db;
                Rec.Insert();
            until Db.Next() = 0;
        if Rec.FindFirst() then;
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Found: Boolean;
    begin
        Found := Rec.Find(Which);
        L.Add('F' + Which + ':' + Format(Rec."Line No."));
        exit(Found);
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Done: Integer;
    begin
        Done := Rec.Next(Steps);
        L.Add('N' + Format(Steps) + '=' + Format(Done) + ':' + Format(Rec."Line No."));
        exit(Done);
    end;

    trigger OnAfterGetRecord()
    begin
        L.Add('G:' + Format(Rec."Line No."));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        L.Add('C:' + Format(Rec."Line No."));
    end;

    trigger OnModifyRecord(): Boolean
    begin
        L.Add('M:' + Format(Rec."Line No."));
        exit(true);
    end;

    var
        L: Codeunit "PFN Log";
}

page 71024 "PFN LDGC"
{
    PageType = List;
    SourceTable = "PFN Line";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        L.Add('G:' + Format(Rec."Line No."));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        L.Add('C:' + Format(Rec."Line No."));
    end;

    var
        L: Codeunit "PFN Log";
}

page 71025 "PFN Part F"
{
    PageType = ListPart;
    SourceTable = "PFN Line";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnFindRecord(Which: Text): Boolean
    var
        Found: Boolean;
    begin
        Found := Rec.Find(Which);
        L.Add('F' + Which + ':' + Format(Rec."Line No."));
        exit(Found);
    end;

    var
        L: Codeunit "PFN Log";
}

page 71026 "PFN CPF"
{
    PageType = Card;
    SourceTable = "PFN Head";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
            part(Lines; "PFN Part F")
            {
                ApplicationArea = All;
                SubPageLink = "Head No." = field("No.");
            }
        }
    }
}

page 71027 "PFN Part FN"
{
    PageType = ListPart;
    SourceTable = "PFN Line";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnFindRecord(Which: Text): Boolean
    var
        Found: Boolean;
    begin
        Found := Rec.Find(Which);
        L.Add('F' + Which + ':' + Format(Rec."Line No."));
        exit(Found);
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Done: Integer;
    begin
        Done := Rec.Next(Steps);
        L.Add('N' + Format(Steps) + '=' + Format(Done) + ':' + Format(Rec."Line No."));
        exit(Done);
    end;

    var
        L: Codeunit "PFN Log";
}

page 71028 "PFN CPFN"
{
    PageType = Card;
    SourceTable = "PFN Head";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
            part(Lines; "PFN Part FN")
            {
                ApplicationArea = All;
                SubPageLink = "Head No." = field("No.");
            }
        }
    }
}

page 71029 "PFN Part FGC"
{
    PageType = ListPart;
    SourceTable = "PFN Line";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnFindRecord(Which: Text): Boolean
    var
        Found: Boolean;
    begin
        Found := Rec.Find(Which);
        L.Add('F' + Which + ':' + Format(Rec."Line No."));
        exit(Found);
    end;

    trigger OnAfterGetRecord()
    begin
        L.Add('G:' + Format(Rec."Line No."));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        L.Add('C:' + Format(Rec."Line No."));
    end;

    var
        L: Codeunit "PFN Log";
}

page 71030 "PFN CPFGC"
{
    PageType = Card;
    SourceTable = "PFN Head";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
            part(Lines; "PFN Part FGC")
            {
                ApplicationArea = All;
                SubPageLink = "Head No." = field("No.");
            }
        }
    }
}

page 71031 "PFN DPFGC"
{
    PageType = Document;
    SourceTable = "PFN Head";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
            part(Lines; "PFN Part FGC")
            {
                ApplicationArea = All;
                SubPageLink = "Head No." = field("No.");
            }
        }
    }
}

page 71032 "PFN Part All"
{
    PageType = ListPart;
    SourceTable = "PFN Line";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnFindRecord(Which: Text): Boolean
    var
        Found: Boolean;
    begin
        Found := Rec.Find(Which);
        L.Add('F' + Which + ':' + Format(Rec."Line No."));
        exit(Found);
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Done: Integer;
    begin
        Done := Rec.Next(Steps);
        L.Add('N' + Format(Steps) + '=' + Format(Done) + ':' + Format(Rec."Line No."));
        exit(Done);
    end;

    trigger OnAfterGetRecord()
    begin
        L.Add('G:' + Format(Rec."Line No."));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        L.Add('C:' + Format(Rec."Line No."));
    end;

    trigger OnModifyRecord(): Boolean
    begin
        L.Add('M:' + Format(Rec."Line No."));
        exit(true);
    end;

    var
        L: Codeunit "PFN Log";
}

page 71033 "PFN CPAll"
{
    PageType = Card;
    SourceTable = "PFN Head";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
            part(Lines; "PFN Part All")
            {
                ApplicationArea = All;
                SubPageLink = "Head No." = field("No.");
            }
        }
    }
}

page 71034 "PFN DPAll"
{
    PageType = Document;
    SourceTable = "PFN Head";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
            part(Lines; "PFN Part All")
            {
                ApplicationArea = All;
                SubPageLink = "Head No." = field("No.");
            }
        }
    }
}

page 71035 "PFN Part GC"
{
    PageType = ListPart;
    SourceTable = "PFN Line";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        L.Add('G:' + Format(Rec."Line No."));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        L.Add('C:' + Format(Rec."Line No."));
    end;

    var
        L: Codeunit "PFN Log";
}

page 71036 "PFN CPGC"
{
    PageType = Card;
    SourceTable = "PFN Head";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
            part(Lines; "PFN Part GC")
            {
                ApplicationArea = All;
                SubPageLink = "Head No." = field("No.");
            }
        }
    }
}

page 71037 "PFN DPGC"
{
    PageType = Document;
    SourceTable = "PFN Head";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
            part(Lines; "PFN Part GC")
            {
                ApplicationArea = All;
                SubPageLink = "Head No." = field("No.");
            }
        }
    }
}

page 71038 "PFN Detail"
{
    PageType = ListPart;
    SourceTable = "PFN Line";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnFindRecord(Which: Text): Boolean
    var
        Found: Boolean;
    begin
        Found := Rec.Find(Which);
        L.Add('dF' + Which + ':' + Format(Rec."Line No."));
        exit(Found);
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Done: Integer;
    begin
        Done := Rec.Next(Steps);
        L.Add('dN' + Format(Steps) + '=' + Format(Done) + ':' + Format(Rec."Line No."));
        exit(Done);
    end;

    trigger OnAfterGetRecord()
    begin
        L.Add('dG:' + Format(Rec."Line No."));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        L.Add('dC:' + Format(Rec."Line No."));
    end;

    trigger OnModifyRecord(): Boolean
    begin
        L.Add('dM:' + Format(Rec."Line No."));
        exit(true);
    end;

    var
        L: Codeunit "PFN Log";
}

page 71039 "PFN CV"
{
    PageType = Card;
    SourceTable = "PFN Head";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
            part(Lines; "PFN Part All")
            {
                ApplicationArea = All;
                SubPageLink = "Head No." = field("No.");
            }
            part(Details; "PFN Detail")
            {
                ApplicationArea = All;
                Provider = Lines;
                SubPageLink = "Head No." = field("Head No."), "Line No." = field("Line No.");
            }
        }
    }
}
