// al-runner issue 12042: New() on a Document host with a linked list part that shows no row.
table 50830 "HNO Head"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Name; Text[20]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 50831 "HNO Line"
{
    fields
    {
        field(1; "Head No."; Code[20]) { }
        field(2; "Line No."; Integer) { }
        field(3; Description; Text[20]) { }
    }
    keys
    {
        key(PK; "Head No.", "Line No.") { Clustered = true; }
    }
}

codeunit 50832 "HNO Log"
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

page 50833 "HNO Lines"
{
    PageType = ListPart;
    SourceTable = "HNO Line";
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
        Log: Codeunit "HNO Log";

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('N[' + xRec."Head No." + ']');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C[' + xRec."Head No." + ']');
    end;
}

page 50834 "HNO Doc"
{
    PageType = Document;
    SourceTable = "HNO Head";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Name; Rec.Name) { ApplicationArea = All; }
            part(Lines; "HNO Lines") { ApplicationArea = All; SubPageLink = "Head No." = field("No."); }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Look) { ApplicationArea = All; trigger OnAction() begin end; }
        }
    }
}

codeunit 50835 T
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "HNO Log";

    local procedure Init()
    var
        Head: Record "HNO Head";
        Line: Record "HNO Line";
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Head."No." := 'H1';
        Head.Insert();
        Log.Reset();
    end;

    local procedure Expect(Rounds: Integer)
    var
        Wanted: Text;
        Index: Integer;
    begin
        for Index := 1 to Rounds do
            Wanted += 'N[];C[];';
        if Log.Take() <> Wanted then
            Error('wanted %1 got %2', Wanted, Log.Take());
    end;

    // corpus PR 2952, HostNew_Document_EditRow_Key_KeyRunsPart6Times: the part shows no row, so xRec is blank in every round.
    [Test]
    procedure EditRowNewKeyHasBlankXRec()
    var
        P: TestPage "HNO Doc";
    begin
        Init();
        P.OpenEdit();
        P.New();
        Log.Reset();
        P."No.".SetValue('N1');
        Expect(6);
    end;

    // A non-key field typed on a view Document: two rounds, and Close runs none.
    [Test]
    procedure ViewNewNameRunsTwiceAndCloseIsQuiet()
    var
        P: TestPage "HNO Doc";
    begin
        Init();
        P.OpenView();
        P.New();
        Log.Reset();
        P.Name.SetValue('X');
        Expect(2);
        Log.Reset();
        P.Close();
        Expect(0);
    end;
}
