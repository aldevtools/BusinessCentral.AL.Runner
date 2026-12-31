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

page 50836 "HNO Find Lines"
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
    actions
    {
        area(Processing)
        {
            action(Act) { ApplicationArea = All; trigger OnAction() begin Log.Add('act'); end; }
        }
    }

    var
        Log: Codeunit "HNO Log";

    trigger OnFindRecord(Which: Text): Boolean
    begin
        Log.Add('F' + Which);
        exit(Rec.Find(Which));
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('N[' + xRec."Head No." + ']');
    end;
}

page 50837 "HNO Find Doc"
{
    PageType = Document;
    SourceTable = "HNO Head";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "HNO Find Lines") { ApplicationArea = All; SubPageLink = "Head No." = field("No."); }
        }
    }
}

page 50838 "HNO OnlyFind Lines"
{
    PageType = ListPart;
    SourceTable = "HNO Line";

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

    trigger OnFindRecord(Which: Text): Boolean
    begin
        Log.Add('F' + Which);
        exit(Rec.Find(Which));
    end;
}

page 50839 "HNO OnlyFind Doc"
{
    PageType = Document;
    SourceTable = "HNO Head";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "HNO OnlyFind Lines") { ApplicationArea = All; SubPageLink = "Head No." = field("No."); }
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

    // Cell A_FN_E_PA (BC 28.5): a part with OnFindRecord and OnNewRecord that showed a line. New() runs nothing. At the part's
    // action BC stores the host and runs a pass before and after the body. That is not served beside a part whose New() the
    // runner did not refuse (runner issue 12803): the part is refilled before the action, as the runner did at New() before.
    [Test]
    procedure FindPartRunsNothingAtNewAndIsRefilledBeforeItsAction()
    var
        Line: Record "HNO Line";
        P: TestPage "HNO Find Doc";
        Wanted: Text;
    begin
        Init();
        Line."Head No." := 'H1';
        Line."Line No." := 10000;
        Line.Insert();
        P.OpenEdit();
        Log.Reset();
        P.New();
        Expect(0);
        P.Lines.Act.Invoke();
        Wanted := 'F=><;act;';
        if Log.Take() <> Wanted then
            Error('wanted %1 got %2', Wanted, Log.Take());
    end;

    // A part with only OnFindRecord is not of this module's shape (no assumption): New() refills it as before and it runs.
    [Test]
    procedure OnlyFindPartRunsAtNew()
    var
        P: TestPage "HNO OnlyFind Doc";
        Seen: Text;
    begin
        Init();
        P.OpenEdit();
        Log.Reset();
        P.New();
        Seen := Log.Take();
        if StrPos(Seen, 'F=') = 0 then
            Error('OnFindRecord did not run at New(): %1', Seen);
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
