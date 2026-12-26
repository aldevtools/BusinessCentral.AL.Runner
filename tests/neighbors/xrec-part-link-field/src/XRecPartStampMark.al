// Scope: in-scope
// The mark of an assumed xRec in OnValidate of a part's link field (al-runner pull request 11866, round 3). Nothing but the named read can flag a test: the
// table has no extension, and each trigger reads xRec only in the mode the test turns on.
// Last(): two landings that each read the row the part holds. Nest: a subscriber nests a second Validate in the first one it nests. Blank host: the first host
// row has a blank link value, so the blank line the part leaves is a blank record.

table 82702 "TBL QXP Stamp Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Doc No."; Code[10])
        {
            trigger OnValidate()
            begin
                if Stamp.Reads('STAMP') then
                    QxpLog.Step('x=' + xRec."Doc No.");
            end;
        }
        field(2; "Line No."; Integer) { }
        field(3; Descr; Text[30]) { }
        field(4; Qty; Integer)
        {
            trigger OnValidate()
            begin
                QxpLog.Step('x=' + xRec."Doc No.");
            end;
        }
    }

    keys
    {
        key(PK; "Doc No.", "Line No.") { Clustered = true; }
    }

    var
        Stamp: Codeunit "TBL QXP Stamp Mode";
        QxpLog: Codeunit "TBL QXP Log";
}

codeunit 82730 "TBL QXP Stamp Mode"
{
    SingleInstance = true;

    var
        CurrMode: Text;

    procedure Set(Mode: Text)
    begin
        CurrMode := Mode;
    end;

    procedure Reads(Mode: Text): Boolean
    begin
        exit(CurrMode = Mode);
    end;
}

codeunit 82731 "TBL QXP Stamp Sub"
{
    var
        Stamp: Codeunit "TBL QXP Stamp Mode";

    [EventSubscriber(ObjectType::Table, Database::"TBL QXP Stamp Line", 'OnAfterValidateEvent', 'Doc No.', false, false)]
    local procedure OnAfterValidateDocNo(var Rec: Record "TBL QXP Stamp Line")
    begin
        if Stamp.Reads('NEST') then
            Rec.Validate(Qty, 1);
        if Stamp.Reads('NEST TWICE') then
            Rec.Validate(Descr, 'N');
    end;

    [EventSubscriber(ObjectType::Table, Database::"TBL QXP Stamp Line", 'OnAfterValidateEvent', 'Descr', false, false)]
    local procedure OnAfterValidateDescr(var Rec: Record "TBL QXP Stamp Line")
    begin
        Rec.Validate(Qty, 1);
    end;
}

page 82731 "TBL QXP Stamp Lines"
{
    PageType = ListPart;
    SourceTable = "TBL QXP Stamp Line";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(LineF; Rec."Line No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        if Stamp.Reads('NEW') then
            QxpLog.Step('x=' + xRec."Doc No.");
    end;

    var
        Stamp: Codeunit "TBL QXP Stamp Mode";
        QxpLog: Codeunit "TBL QXP Log";
}

page 82732 "TBL QXP Stamp Card"
{
    PageType = Card;
    SourceTable = "TBL QXP Head";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(CodeF; Rec.Code) { ApplicationArea = All; }
            }
            part(Lines; "TBL QXP Stamp Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field(Code);
            }
        }
    }
}

page 82733 "TBL QXP Stamp Document"
{
    PageType = Document;
    SourceTable = "TBL QXP Head";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(CodeF; Rec.Code) { ApplicationArea = All; }
            }
            part(Lines; "TBL QXP Stamp Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field(Code);
            }
        }
    }
}

codeunit 82732 "TBL QXP Stamp Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Stamp: Codeunit "TBL QXP Stamp Mode";
        QxpLog: Codeunit "TBL QXP Log";

    [Test]
    procedure Last_NoLines_GoToKey_CardHost()
    var
        Host: TestPage "TBL QXP Stamp Card";
    begin
        Initialize('H1');
        Host.OpenEdit();
        Host.GoToKey('H3');
        Stamp.Set('STAMP');
        if Host.Lines.Last() then;
        VerifyReads('');
    end;

    [Test]
    procedure Last_NoLines_GoToKey_DocumentHost()
    var
        Host: TestPage "TBL QXP Stamp Document";
    begin
        Initialize('H1');
        Host.OpenEdit();
        Host.GoToKey('H3');
        Stamp.Set('STAMP');
        if Host.Lines.Last() then;
        VerifyReads('');
    end;

    [Test]
    procedure Last_NoLines_Next_CardHost()
    var
        Host: TestPage "TBL QXP Stamp Card";
    begin
        Initialize('H1');
        Host.OpenEdit();
        Host.Next();
        Stamp.Set('STAMP');
        if Host.Lines.Last() then;
        VerifyReads('');
    end;

    [Test]
    procedure NestTwice_NoLines_Open_DocumentHost()
    var
        Host: TestPage "TBL QXP Stamp Document";
    begin
        Initialize('H1');
        Stamp.Set('NEST TWICE');
        Host.OpenEdit();
        VerifyReads('H1');
    end;

    [Test]
    procedure NestTwice_NoLines_Open_CardHost()
    var
        Host: TestPage "TBL QXP Stamp Card";
    begin
        Initialize('H1');
        Stamp.Set('NEST TWICE');
        Host.OpenEdit();
        VerifyReads('H1');
    end;

    [Test]
    procedure BlankHost_GoToKey_OnNewRecord_CardHost()
    var
        Host: TestPage "TBL QXP Stamp Card";
    begin
        Initialize('');
        Host.OpenEdit();
        Stamp.Set('NEW');
        Host.GoToKey('H2');
        VerifyReads('');
    end;

    [Test]
    procedure BlankHost_GoToKey_OnValidate_CardHost()
    var
        Host: TestPage "TBL QXP Stamp Card";
    begin
        Initialize('');
        Host.OpenEdit();
        Stamp.Set('STAMP');
        Host.GoToKey('H2');
        VerifyReads('');
    end;

    [Test]
    procedure BlankHost_GoToKey_Nest_CardHost()
    var
        Host: TestPage "TBL QXP Stamp Card";
    begin
        Initialize('');
        Host.OpenEdit();
        Stamp.Set('NEST');
        Host.GoToKey('H2');
        VerifyReads('H2');
    end;

    [Test]
    procedure BlankHost_GoToKey_Nest_DocumentHost()
    var
        Host: TestPage "TBL QXP Stamp Document";
    begin
        Initialize('');
        Host.OpenEdit();
        Stamp.Set('NEST');
        Host.GoToKey('H2');
        VerifyReads('H2');
    end;

    local procedure Initialize(FirstHost: Code[10])
    var
        Head: Record "TBL QXP Head";
        StampLine: Record "TBL QXP Stamp Line";
    begin
        Stamp.Set('');
        StampLine.DeleteAll(false);
        Head.DeleteAll(false);
        InsertHead(FirstHost);
        InsertHead('H2');
        InsertHead('H3');
        QxpLog.Reset();
    end;

    local procedure InsertHead(HeadCode: Code[10])
    var
        Head: Record "TBL QXP Head";
    begin
        Head.Code := HeadCode;
        Head.Insert(false);
    end;

    local procedure VerifyReads(Expected: Text)
    var
        No: Integer;
    begin
        Stamp.Set('');
        if QxpLog.Count() = 0 then
            Error('Expected a read, got none.');
        for No := 1 to QxpLog.Count() do
            if QxpLog.Line(No) <> '#x=' + Expected then
                Error('Expected #x=%1, got %2 at read %3 of %4.', Expected, QxpLog.Line(No), No, QxpLog.Count());
    end;
}
