// A part whose OnOpenPage saves: no cell measured it, so the runner keeps main's answer.
page 80907 "LT PHS Doc UpdTrue"
{
    PageType = Document;
    SourceTable = "LT PHS Row";
    SourceTableTemporary = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "LT PHS UpdTrue Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

page 80908 "LT PHS Doc Saves"
{
    PageType = Document;
    SourceTable = "LT PHS Row";
    SourceTableTemporary = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "LT PHS Saves Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

page 80928 "LT PHS UpdTrue Part"
{
    PageType = ListPart;
    SourceTable = "LT PHS Row";
    SourceTableTemporary = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NameCtl; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Log.InsertRows(Rec);
        Rec.FindFirst();
        CurrPage.Update(true);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Log.Find(Rec, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Log.Next(Rec, Steps));
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R:' + Rec."No.");
    end;

    var
        Log: Codeunit "LT PHS Log";
}

page 80929 "LT PHS Saves Part"
{
    PageType = ListPart;
    SourceTable = "LT PHS Row";
    SourceTableTemporary = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NameCtl; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Log.InsertRows(Rec);
        Rec.FindFirst();
        CurrPage.SaveRecord();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Log.Find(Rec, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Log.Next(Rec, Steps));
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R:' + Rec."No.");
    end;

    var
        Log: Codeunit "LT PHS Log";
}
