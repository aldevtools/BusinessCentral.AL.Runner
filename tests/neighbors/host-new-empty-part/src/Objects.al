// A document page with linked list parts that show no row, and the shapes next to it (al-runner issue 12042).
codeunit 54700 "NHE Log"
{
    SingleInstance = true;

    var
        Trace: Text;

    procedure Reset()
    begin
        Trace := '';
    end;

    procedure Add(Step: Text)
    begin
        Trace += Step + ';';
    end;

    procedure Take(): Text
    begin
        exit(Trace);
    end;
}

table 54700 "NHE Host"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Name; Text[50]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Line: Record "NHE Line";
        Log: Codeunit "NHE Log";
        F: File;
    begin
        // A test that inserts the line ARM makes the insert of a blank key fail after a write.
        if ("No." = '') and Line.Get('ARM', 0) then begin
            Line."Host No." := 'OTHER';
            Line.Insert();
            Error('the insert fails');
        end;
        if ("No." = '') and Line.Get('SETS', 0) then begin
            Log.Add('t.Insert');
            Error('the insert fails');
        end;
        if ("No." = '') and Line.Get('REFUSED', 0) then begin
            F.Create('neighbor-host-new.txt');
            F.TextMode(true);
            F.Write('a');
            F.Seek(0);
            F.Write('b');
        end;
        if "No." in ['WRITE', 'COMMIT'] then begin
            Log.Add('t.Insert');
            Line."Host No." := 'OTHER';
            Line.Insert();
        end;
        if "No." = 'COMMIT' then
            Commit();
        if "No." in ['BAD', 'WRITE', 'COMMIT'] then
            Error('the insert fails');
    end;
}

table 54701 "NHE Line"
{
    fields
    {
        field(1; "Host No."; Code[20]) { }
        field(2; "Line No."; Integer) { }
        field(3; Description; Text[50]) { }
        field(4; Kind; Code[10]) { }
    }
    keys
    {
        key(PK; "Host No.", "Line No.") { Clustered = true; }
    }
}

page 54701 "NHE Lines"
{
    PageType = ListPart;
    SourceTable = "NHE Line";
    AutoSplitKey = true;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Description; Rec.Description) { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "NHE Log";

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('p.N:' + Rec."Host No.");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('p.C:' + Rec."Host No.");
    end;
}

page 54702 "NHE Lines Plain"
{
    PageType = ListPart;
    SourceTable = "NHE Line";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Description; Rec.Description) { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "NHE Log";

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('p.N:' + Rec."Host No.");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('p.C:' + Rec."Host No.");
    end;
}

page 54703 "NHE Lines Find"
{
    PageType = ListPart;
    SourceTable = "NHE Line";
    AutoSplitKey = true;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Description; Rec.Description) { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "NHE Log";

    trigger OnFindRecord(Which: Text): Boolean
    begin
        Log.Add('p.F');
        exit(Rec.Find(Which));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('p.C:' + Rec."Host No.");
    end;
}

page 54704 "NHE Lines Temp"
{
    PageType = ListPart;
    SourceTable = "NHE Line";
    SourceTableTemporary = true;
    AutoSplitKey = true;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Description; Rec.Description) { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "NHE Log";

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('p.C:' + Rec."Host No.");
    end;
}

page 54705 "NHE Card Part"
{
    PageType = CardPart;
    SourceTable = "NHE Line";

    layout
    {
        area(Content)
        {
            field(Description; Rec.Description) { ApplicationArea = All; }
        }
    }

    var
        Log: Codeunit "NHE Log";

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('p.C:' + Rec."Host No.");
    end;
}

page 54706 "NHE Doc"
{
    PageType = Document;
    SourceTable = "NHE Host";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Name; Rec.Name) { ApplicationArea = All; }
            part(Lines; "NHE Lines") { ApplicationArea = All; SubPageLink = "Host No." = field("No."); }
        }
    }

    var
        Log: Codeunit "NHE Log";

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('h.N');
    end;
}

page 54707 "NHE Doc Unlinked"
{
    PageType = Document;
    SourceTable = "NHE Host";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NHE Lines") { ApplicationArea = All; }
        }
    }
}

page 54708 "NHE Doc Plain"
{
    PageType = Document;
    SourceTable = "NHE Host";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NHE Lines Plain") { ApplicationArea = All; SubPageLink = "Host No." = field("No."); }
        }
    }
}

page 54709 "NHE Doc Find"
{
    PageType = Document;
    SourceTable = "NHE Host";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NHE Lines Find") { ApplicationArea = All; SubPageLink = "Host No." = field("No."); }
        }
    }
}

page 54710 "NHE Doc Temp"
{
    PageType = Document;
    SourceTable = "NHE Host";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NHE Lines Temp") { ApplicationArea = All; SubPageLink = "Host No." = field("No."); }
        }
    }
}

page 54711 "NHE Doc CardPart"
{
    PageType = Document;
    SourceTable = "NHE Host";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NHE Card Part") { ApplicationArea = All; SubPageLink = "Host No." = field("No."); }
        }
    }
}

page 54712 "NHE Doc Two Links"
{
    PageType = Document;
    SourceTable = "NHE Host";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NHE Lines") { ApplicationArea = All; SubPageLink = "Host No." = field("No."), Kind = const('A'); }
        }
    }
}

page 54713 "NHE Doc Provider"
{
    PageType = Document;
    SourceTable = "NHE Host";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NHE Lines") { ApplicationArea = All; SubPageLink = "Host No." = field("No."); }
            part(Detail; "NHE Lines Plain") { ApplicationArea = All; Provider = Lines; SubPageLink = "Host No." = field("Host No."); }
        }
    }
}
