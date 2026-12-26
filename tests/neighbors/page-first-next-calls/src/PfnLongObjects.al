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

page 71072 "PFN Group Filter Part"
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
    var
        i: Integer;
    begin
        for i := 1 to 3 do begin
            Rec.Init();
            Rec."Head No." := 'A';
            Rec."Line No." := i;
            Rec.Name := 'T' + Format(i);
            Rec.Insert();
        end;
        Rec.FindFirst();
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
        // Not at the open: a page filter there keeps the page out before the test filters anything.
        if Rec."Line No." = 2 then begin
            Rec.FilterGroup(2);
            Rec.SetRange("Line No.", 1, 99);
            Rec.FilterGroup(0);
        end;
        L.Add('C:' + Format(Rec."Line No."));
    end;

    var
        L: Codeunit "PFN Log";
}

page 71073 "PFN Group Filter Card"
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
            part(Lines; "PFN Group Filter Part")
            {
                ApplicationArea = All;
                SubPageLink = "Head No." = field("No.");
            }
        }
    }
}
