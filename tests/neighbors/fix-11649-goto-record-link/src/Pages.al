table 79880 "NGL Host"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Integer) { }
        field(2; "Code"; Code[20]) { }
        field(3; Flag; Boolean) { }
        field(4; Name; Text[30]) { }
        field(5; Num; Integer) { }
        field(6; Kind; Option) { OptionMembers = " ",Draft,Closed; }
        field(7; Ratio; Decimal) { }
        field(8; Big; BigInteger) { }
        field(9; Id; Guid) { }
        field(10; Shape; Enum "NGL Shape") { }
        field(11; Day; Date) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 79881 "NGL Line"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Integer) { }
        field(2; "Code"; Code[20]) { }
        field(3; Flag; Boolean) { }
        field(4; Name; Text[30]) { }
        field(5; Num; Integer) { }
        field(6; Kind; Option) { OptionMembers = " ",Draft,Closed; }
        field(7; Ratio; Decimal) { }
        field(8; Big; BigInteger) { }
        field(9; Id; Guid) { }
        field(10; Shape; Enum "NGL Shape") { }
        field(11; Day; Date) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

enum 79880 "NGL Shape"
{
    value(0; " ") { }
    value(1; Square) { }
    value(2; Round) { }
}

codeunit 79882 "NGL Log"
{
    SingleInstance = true;
    var
        Entries: Text;

    procedure Add()
    begin
        Entries += 'x';
    end;

    procedure Take() Result: Text
    begin
        Result := Entries;
        Entries := '';
    end;
}

page 79883 "NGL Lines"
{
    PageType = ListPart;
    SourceTable = "NGL Line";
    Editable = false;
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
        }
    }
    trigger OnAfterGetRecord()
    begin
        Log.Add();
    end;

    var
        Log: Codeunit "NGL Log";
}

page 79887 "NGL Box"
{
    PageType = ListPart;
    SourceTable = "NGL Line";
    Editable = false;
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
        }
    }
    trigger OnAfterGetCurrRecord()
    begin
        Log.Add();
    end;

    var
        Log: Codeunit "NGL Log";
}
page 79888 "NGL Editable Lines"
{
    PageType = ListPart;
    SourceTable = "NGL Line";
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
        }
    }
    trigger OnAfterGetRecord()
    begin
        Log.Add();
    end;

    var
        Log: Codeunit "NGL Log";
}

page 79884 "NGL Doc Code"
{
    PageType = Document;
    SourceTable = "NGL Host";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Name; Rec.Name) { ApplicationArea = All; }
            part(Lines; "NGL Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Code" = field("Code");
            }
        }
        area(FactBoxes)
        {
            part(Box; "NGL Box")
            {
                ApplicationArea = All;
                SubPageLink = "Code" = field("Code");
            }
        }
    }
}

page 79889 "NGL Doc Editable"
{
    PageType = Document;
    SourceTable = "NGL Host";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NGL Editable Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Code" = field("Code");
            }
        }
    }
}


table 79895 "NGL Flow Line"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Integer) { }
        field(2; "Code"; Code[20]) { }
        field(3; Total; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = count("NGL Line");
        }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

page 79891 "NGL Filter Lines"
{
    PageType = ListPart;
    SourceTable = "NGL Line";
    Editable = false;
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
        }
    }
    trigger OnAfterGetRecord()
    begin
        Log.Add();
    end;

    procedure SetNo(No: Integer)
    begin
        Rec.SetRange("No.", No);
    end;

    var
        Log: Codeunit "NGL Log";
}

page 79892 "NGL Flow Lines"
{
    PageType = ListPart;
    SourceTable = "NGL Flow Line";
    Editable = false;
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
        }
    }
    trigger OnAfterGetRecord()
    begin
        Log.Add();
    end;

    var
        Log: Codeunit "NGL Log";
}

page 79893 "NGL Doc Filter"
{
    PageType = Document;
    SourceTable = "NGL Host";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NGL Filter Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Code" = field("Code");
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.SetNo(Rec."No.");
    end;
}

page 79894 "NGL Doc Flow"
{
    PageType = Document;
    SourceTable = "NGL Host";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NGL Flow Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Code" = field("Code");
            }
        }
    }
}

page 79896 "NGL Doc Upd AGR"
{
    PageType = Document;
    SourceTable = "NGL Host";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NGL Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Code" = field("Code");
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Update(false);
    end;
}

page 79897 "NGL Doc Upd AGCR"
{
    PageType = Document;
    SourceTable = "NGL Host";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NGL Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Code" = field("Code");
            }
        }
    }

    trigger OnAfterGetCurrRecord()
    begin
        CurrPage.Lines.Page.Update(false);
    end;
}

page 79898 "NGL Doc Own Upd AGR"
{
    PageType = Document;
    SourceTable = "NGL Host";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NGL Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Code" = field("Code");
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Update(false);
    end;
}

page 79899 "NGL Doc Own Upd AGCR"
{
    PageType = Document;
    SourceTable = "NGL Host";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NGL Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Code" = field("Code");
            }
        }
    }

    trigger OnAfterGetCurrRecord()
    begin
        CurrPage.Update();
    end;
}

page 79900 "NGL Doc Save AGR"
{
    PageType = Document;
    SourceTable = "NGL Host";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NGL Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Code" = field("Code");
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.SaveRecord();
    end;
}


page 79901 "NGL Temp Lines"
{
    PageType = ListPart;
    SourceTable = "NGL Line";
    Editable = false;
    SourceTableTemporary = true;
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
        }
    }
    trigger OnOpenPage()
    begin
        Rec."No." := 1;
        Rec."Code" := 'A';
        Rec.Insert();
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add();
    end;

    var
        Log: Codeunit "NGL Log";
}


page 79902 "NGL Doc Temp Part"
{
    PageType = Document;
    SourceTable = "NGL Host";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NGL Temp Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Code" = field("Code");
            }
        }
    }
}

page 79903 "NGL Doc Propagation"
{
    PageType = Document;
    SourceTable = "NGL Host";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NGL Lines")
            {
                ApplicationArea = All;
                UpdatePropagation = Both;
                SubPageLink = "Code" = field("Code");
            }
        }
    }
}

page 79904 "NGL Doc Refreshing"
{
    PageType = Document;
    SourceTable = "NGL Host";
    ApplicationArea = All;
    RefreshOnActivate = true;
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NGL Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Code" = field("Code");
            }
        }
    }
}

page 79905 "NGL Doc Visible"
{
    PageType = Document;
    SourceTable = "NGL Host";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NGL Lines")
            {
                ApplicationArea = All;
                Visible = true;
                SubPageLink = "Code" = field("Code");
            }
        }
    }
}


page 79906 "NGL Doc Group"
{
    PageType = Document;
    SourceTable = "NGL Host";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            group(Around)
            {
            part(Lines; "NGL Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Code" = field("Code");
            }
            }
        }
    }
}


table 79907 "NGL Calc Host"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Integer) { }
        field(2; "Code"; Code[20]) { }
        field(3; Flag; Boolean) { }
        field(4; Name; Text[30]) { }
        field(5; "Calc Code"; Code[20])
        {
            FieldClass = FlowField;
            CalcFormula = lookup("NGL Line"."Code" where("No." = field("No.")));
        }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

page 79908 "NGL Doc Calc"
{
    PageType = Document;
    SourceTable = "NGL Calc Host";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field("Calc Code"; Rec."Calc Code") { ApplicationArea = All; }
            part(Lines; "NGL Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Code" = field("Calc Code");
            }
        }
    }
}

page 79909 "NGL Doc Int"
{
    PageType = Document;
    SourceTable = "NGL Host";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NGL Lines")
            {
                ApplicationArea = All;
                SubPageLink = Num = field(Num);
            }
        }
        area(FactBoxes)
        {
            part(Box; "NGL Box")
            {
                ApplicationArea = All;
                SubPageLink = Num = field(Num);
            }
        }
    }
}

page 79910 "NGL Doc Text"
{
    PageType = Document;
    SourceTable = "NGL Host";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NGL Lines")
            {
                ApplicationArea = All;
                SubPageLink = Name = field(Name);
            }
        }
        area(FactBoxes)
        {
            part(Box; "NGL Box")
            {
                ApplicationArea = All;
                SubPageLink = Name = field(Name);
            }
        }
    }
}

page 79911 "NGL Doc Option"
{
    PageType = Document;
    SourceTable = "NGL Host";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NGL Lines")
            {
                ApplicationArea = All;
                SubPageLink = Kind = field(Kind);
            }
        }
        area(FactBoxes)
        {
            part(Box; "NGL Box")
            {
                ApplicationArea = All;
                SubPageLink = Kind = field(Kind);
            }
        }
    }
}

page 79912 "NGL Doc Code Name"
{
    PageType = Document;
    SourceTable = "NGL Host";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NGL Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Code" = field(Name);
            }
        }
        area(FactBoxes)
        {
            part(Box; "NGL Box")
            {
                ApplicationArea = All;
                SubPageLink = "Code" = field(Name);
            }
        }
    }
}

page 79913 "NGL Doc Name Code"
{
    PageType = Document;
    SourceTable = "NGL Host";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NGL Lines")
            {
                ApplicationArea = All;
                SubPageLink = Name = field("Code");
            }
        }
        area(FactBoxes)
        {
            part(Box; "NGL Box")
            {
                ApplicationArea = All;
                SubPageLink = Name = field("Code");
            }
        }
    }
}

page 79914 "NGL Doc Writes"
{
    PageType = Document;
    SourceTable = "NGL Host";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(HostCode; Rec."Code") { ApplicationArea = All; }
            field(HostName; Rec.Name) { ApplicationArea = All; }
            part(Lines; "NGL Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Code" = field("Code");
            }
        }
        area(FactBoxes)
        {
            part(Box; "NGL Box")
            {
                ApplicationArea = All;
                SubPageLink = "Code" = field("Code");
            }
        }
    }
}

page 79915 "NGL Doc Saved"
{
    PageType = Document;
    SourceTable = "NGL Host";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(HostCode; Rec."Code") { ApplicationArea = All; }
            field(HostName; Rec.Name) { ApplicationArea = All; }
            part(Lines; "NGL Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Code" = field("Code");
            }
        }
        area(FactBoxes)
        {
            part(Box; "NGL Box")
            {
                ApplicationArea = All;
                SubPageLink = "Code" = field("Code");
            }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.SaveRecord();
    end;
}

page 79885 "NGL Doc Dec"
{
    PageType = Document;
    SourceTable = "NGL Host";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NGL Lines")
            {
                ApplicationArea = All;
                SubPageLink = Ratio = field(Ratio);
            }
        }
        area(FactBoxes)
        {
            part(Box; "NGL Box")
            {
                ApplicationArea = All;
                SubPageLink = Ratio = field(Ratio);
            }
        }
    }
}

page 79886 "NGL Doc Big"
{
    PageType = Document;
    SourceTable = "NGL Host";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NGL Lines")
            {
                ApplicationArea = All;
                SubPageLink = Big = field(Big);
            }
        }
        area(FactBoxes)
        {
            part(Box; "NGL Box")
            {
                ApplicationArea = All;
                SubPageLink = Big = field(Big);
            }
        }
    }
}

page 79916 "NGL Doc Guid"
{
    PageType = Document;
    SourceTable = "NGL Host";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NGL Lines")
            {
                ApplicationArea = All;
                SubPageLink = Id = field(Id);
            }
        }
        area(FactBoxes)
        {
            part(Box; "NGL Box")
            {
                ApplicationArea = All;
                SubPageLink = Id = field(Id);
            }
        }
    }
}

page 79917 "NGL Doc Enum"
{
    PageType = Document;
    SourceTable = "NGL Host";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NGL Lines")
            {
                ApplicationArea = All;
                SubPageLink = Shape = field(Shape);
            }
        }
        area(FactBoxes)
        {
            part(Box; "NGL Box")
            {
                ApplicationArea = All;
                SubPageLink = Shape = field(Shape);
            }
        }
    }
}

page 79918 "NGL Doc Date"
{
    PageType = Document;
    SourceTable = "NGL Host";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NGL Lines")
            {
                ApplicationArea = All;
                SubPageLink = Day = field(Day);
            }
        }
        area(FactBoxes)
        {
            part(Box; "NGL Box")
            {
                ApplicationArea = All;
                SubPageLink = Day = field(Day);
            }
        }
    }
}

page 79919 "NGL Doc Capt"
{
    PageType = Document;
    SourceTable = "NGL Host";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NGL Lines")
            {
                ApplicationArea = All;
                Caption = 'Titled';
                SubPageLink = "Code" = field("Code");
            }
        }
        area(FactBoxes)
        {
            part(Box; "NGL Box")
            {
                ApplicationArea = All;
                SubPageLink = "Code" = field("Code");
            }
        }
    }
}

page 79920 "NGL Doc Box Capt"
{
    PageType = Document;
    SourceTable = "NGL Host";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NGL Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Code" = field("Code");
            }
        }
        area(FactBoxes)
        {
            part(Box; "NGL Box")
            {
                ApplicationArea = All;
                Caption = 'Titled';
                SubPageLink = "Code" = field("Code");
            }
        }
    }
}

page 79921 "NGL Doc Box Group"
{
    PageType = Document;
    SourceTable = "NGL Host";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NGL Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Code" = field("Code");
            }
        }
        area(FactBoxes)
        {
            group(Side)
            {
            part(Box; "NGL Box")
            {
                ApplicationArea = All;
                SubPageLink = "Code" = field("Code");
            }
            }
        }
    }
}

page 79922 "NGL Made Editable Lines"
{
    PageType = ListPart;
    SourceTable = "NGL Line";
    Editable = false;
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
        }
    }
    trigger OnAfterGetRecord()
    begin
        Log.Add();
        CurrPage.Editable(true);
    end;

    var
        Log: Codeunit "NGL Log";
}

page 79923 "NGL Doc Made Editable"
{
    PageType = Document;
    SourceTable = "NGL Host";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NGL Made Editable Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Code" = field("Code");
            }
        }
    }
}

page 79924 "NGL Doc Host ReadOnly"
{
    PageType = Document;
    SourceTable = "NGL Host";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NGL Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Code" = field("Code");
            }
        }
        area(FactBoxes)
        {
            part(Box; "NGL Box")
            {
                ApplicationArea = All;
                SubPageLink = "Code" = field("Code");
            }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.Editable(false);
    end;
}

page 79925 "NGL Doc Sets Part"
{
    PageType = Document;
    SourceTable = "NGL Host";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NGL Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Code" = field("Code");
            }
        }
        area(FactBoxes)
        {
            part(Box; "NGL Box")
            {
                ApplicationArea = All;
                SubPageLink = "Code" = field("Code");
            }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.Lines.Page.Editable(true);
    end;
}

page 79926 "NGL Doc Host Init Editable"
{
    PageType = Document;
    SourceTable = "NGL Host";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NGL Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Code" = field("Code");
            }
        }
        area(FactBoxes)
        {
            part(Box; "NGL Box")
            {
                ApplicationArea = All;
                SubPageLink = "Code" = field("Code");
            }
        }
    }

    trigger OnInit()
    begin
        CurrPage.Editable(true);
    end;
}
