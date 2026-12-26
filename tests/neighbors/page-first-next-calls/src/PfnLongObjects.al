page 71070 "PFN Own Filter Part"
{
    PageType = ListPart;
    SourceTable = "PFN Line";
    SourceTableTemporary = true;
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

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."Head No." := 'A';
        Rec."Line No." := 1;
        Rec.Name := 'T1';
        Rec.Insert();
        Rec.SetRange("Line No.", 1);
    end;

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

page 71071 "PFN Own Filter Card"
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
            part(Lines; "PFN Own Filter Part")
            {
                ApplicationArea = All;
                SubPageLink = "Head No." = field("No.");
            }
        }
    }
}
