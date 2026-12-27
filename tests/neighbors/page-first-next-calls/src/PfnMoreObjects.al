page 71040 "PFN More List"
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

page 71041 "PFN More Find List"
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
        Moved: Integer;
    begin
        Moved := Rec.Next(Steps);
        L.Add('N' + Format(Steps) + ':' + Format(Rec."Line No."));
        exit(Moved);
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

page 71042 "PFN More Part"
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

page 71043 "PFN More Card"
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
            part(Lines; "PFN More Part")
            {
                ApplicationArea = All;
                SubPageLink = "Head No." = field("No.");
            }
        }
    }
}

page 71044 "PFN More Not Editable"
{
    PageType = Worksheet;
    SourceTable = "PFN Line";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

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

page 71045 "PFN More Temp"
{
    PageType = Worksheet;
    SourceTable = "PFN Line";
    ApplicationArea = All;
    UsageCategory = None;
    SourceTableTemporary = true;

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

    trigger OnOpenPage()
    var
        Line: Record "PFN Line";
    begin
        if Line.FindSet() then
            repeat
                Rec := Line;
                Rec.Insert();
            until Line.Next() = 0;
        Rec.FindFirst();
    end;

    var
        L: Codeunit "PFN Log";
}

page 71046 "PFN More Find Next"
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
        Moved: Integer;
    begin
        Moved := Rec.Next(Steps);
        L.Add('N' + Format(Steps) + ':' + Format(Rec."Line No."));
        exit(Moved);
    end;

    var
        L: Codeunit "PFN Log";
}

page 71048 "PFN More Host Trigger"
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
            part(Lines; "PFN More Part")
            {
                ApplicationArea = All;
                SubPageLink = "Head No." = field("No.");
            }
        }
    }

    trigger OnAfterGetCurrRecord()
    begin
        L.Add('host:' + Rec."No.");
    end;

    var
        L: Codeunit "PFN Log";
}

page 71050 "PFN More No Source"
{
    PageType = CardPart;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(Info; 'x') { ApplicationArea = All; Caption = 'Info'; }
        }
    }
}

page 71049 "PFN More Two Parts"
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
            part(Lines; "PFN More Part")
            {
                ApplicationArea = All;
                SubPageLink = "Head No." = field("No.");
            }
            part(More; "PFN More No Source")
            {
                ApplicationArea = All;
            }
        }
    }
}

page 71051 "PFN More All"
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
                field(Name; Rec.Name)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        if Rec.Name = 'BAD' then
                            Error('bad name');
                    end;
                }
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
        Moved: Integer;
    begin
        Moved := Rec.Next(Steps);
        L.Add('N' + Format(Steps) + ':' + Format(Rec."Line No."));
        exit(Moved);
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
    end;

    var
        L: Codeunit "PFN Log";
}

page 71052 "PFN More Modify"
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

    trigger OnModifyRecord(): Boolean
    begin
        L.Add('M:' + Format(Rec."Line No."));
    end;

    var
        L: Codeunit "PFN Log";
}

page 71053 "PFN More Find Part"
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
        Moved: Integer;
    begin
        Moved := Rec.Next(Steps);
        L.Add('N' + Format(Steps) + ':' + Format(Moved));
        exit(Moved);
    end;

    var
        L: Codeunit "PFN Log";
}

page 71054 "PFN More Find Card"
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
            part(Lines; "PFN More Find Part")
            {
                ApplicationArea = All;
                SubPageLink = "Head No." = field("No.");
            }
        }
    }
}
