// A calculated column over a Code field: the cells of corpus PR 3285 measured one over a stored Text field only.
page 54633 "PFR Code Expr Part"
{
    PageType = ListPart;
    SourceTable = "PFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(CalcCtl; Rec."No." + 'y') { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "PFR Log";
    begin
        Log.InsertRows(Rec);
        Rec.FindFirst();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "PFR Log";
    begin
        exit(Log.Find(Rec, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "PFR Log";
    begin
        exit(Log.Next(Rec, Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "PFR Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 54634 "PFR Code Expr Doc Host"
{
    PageType = Document;
    SourceTable = "PFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "PFR Code Expr Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}
