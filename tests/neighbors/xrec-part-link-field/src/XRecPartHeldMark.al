// Scope: in-scope
// The mark of an assumed xRec at each step that reads it (al-runner pull request 11866). The tables have no extension, and OnNewRecord reads xRec only at
// the run the test names, so nothing but that read can flag the test.
// Held row: H1 has one line (Qty 7), H2 to H4 have none; the host moves with GoToKey (steps: corpus PR 2803, HostWalkXRec_*).
// Insert at the second control: four lines, code that no merged cell of corpus:"PG ST Insert Timing" has.

table 82704 "TBL QXP Coded Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Head Code"; Code[10]) { }
        field(2; "Line No."; Integer) { }
        field(3; Descr; Text[30]) { }
        field(4; Qty; Integer) { }
        field(5; Amount; Integer) { }
    }

    keys
    {
        key(PK; "Head Code", "Line No.") { Clustered = true; }
    }

    trigger OnInsert()
    begin
        Qty := Qty + 1;
        Amount := Qty * 2;
    end;
}

page 82724 "TBL QXP Mark Lines"
{
    PageType = ListPart;
    SourceTable = "TBL QXP Stored Line";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(LineF; Rec."Line No.") { ApplicationArea = All; }
                field(QtyF; Rec.Qty) { ApplicationArea = All; }
            }
        }
    }

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        if ReadAt.Reached() then
            QxpLog.Step('x=' + Format(xRec.Qty));
    end;

    var
        ReadAt: Codeunit "TBL QXP Read At";
        QxpLog: Codeunit "TBL QXP Log";
}

page 82725 "TBL QXP Mark Card"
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
            part(Lines; "TBL QXP Mark Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Head Code" = field(Code);
            }
        }
    }
}

page 82726 "TBL QXP Mark Document"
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
            part(Lines; "TBL QXP Mark Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Head Code" = field(Code);
            }
        }
    }
}

page 82727 "TBL QXP Body Lines"
{
    PageType = ListPart;
    SourceTable = "TBL QXP Stored Line";
    AutoSplitKey = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(DescrF; Rec.Descr) { ApplicationArea = All; }
                field(QtyF; Rec.Qty) { ApplicationArea = All; }
            }
        }
    }

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Rec.Qty := 1;
    end;

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        QxpLog.Step('x=' + Format(xRec."Line No."));
        exit(true);
    end;

    var
        QxpLog: Codeunit "TBL QXP Log";
}

page 82728 "TBL QXP Body Card"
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
            part(Lines; "TBL QXP Body Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Head Code" = field(Code);
            }
        }
    }
}

page 82729 "TBL QXP Coded Lines"
{
    PageType = ListPart;
    SourceTable = "TBL QXP Coded Line";
    AutoSplitKey = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(DescrF; Rec.Descr) { ApplicationArea = All; }
                field(QtyF; Rec.Qty) { ApplicationArea = All; }
            }
        }
    }

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        QxpLog.Step('x=' + Format(xRec."Line No."));
        exit(true);
    end;

    var
        QxpLog: Codeunit "TBL QXP Log";
}

page 82730 "TBL QXP Coded Card"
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
            part(Lines; "TBL QXP Coded Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Head Code" = field(Code);
            }
        }
    }
}

codeunit 82728 "TBL QXP Read At"
{
    SingleInstance = true;

    var
        RunsLeft: Integer;

    procedure Run(No: Integer)
    begin
        RunsLeft := No;
    end;

    procedure Reached(): Boolean
    begin
        RunsLeft -= 1;
        exit(RunsLeft = 0);
    end;
}

codeunit 82729 "TBL QXP Mark Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        ReadAt: Codeunit "TBL QXP Read At";
        QxpLog: Codeunit "TBL QXP Log";

    [Test]
    procedure HeldRow_ReadAtNew_CardHost()
    var
        Host: TestPage "TBL QXP Mark Card";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H2');
        Host.GoToKey('H3');
        ReadAt.Run(1);
        Host.Lines.New();
        VerifyRead('7');
    end;

    [Test]
    procedure HeldRow_ReadAtNew_DocumentHost()
    var
        Host: TestPage "TBL QXP Mark Document";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H2');
        Host.GoToKey('H3');
        ReadAt.Run(1);
        Host.Lines.New();
        VerifyRead('7');
    end;

    [Test]
    procedure HeldRow_ReadAtLast_CardHost()
    var
        Host: TestPage "TBL QXP Mark Card";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H2');
        Host.GoToKey('H3');
        ReadAt.Run(1);
        if Host.Lines.Last() then;
        VerifyRead('7');
    end;

    [Test]
    procedure HeldRow_ReadAtLast_DocumentHost()
    var
        Host: TestPage "TBL QXP Mark Document";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H2');
        Host.GoToKey('H3');
        ReadAt.Run(1);
        if Host.Lines.Last() then;
        VerifyRead('7');
    end;

    [Test]
    procedure HeldRow_ReadAtThirdRunOfLanding_CardHost()
    var
        Host: TestPage "TBL QXP Mark Card";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H2');
        ReadAt.Run(3);
        Host.GoToKey('H3');
        VerifyRead('7');
    end;

    [Test]
    procedure HeldRow_ReadAtThirdRunOfLanding_DocumentHost()
    var
        Host: TestPage "TBL QXP Mark Document";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H2');
        // The walk to H3 lands on the blank line of H2 first, three runs: xRec is the line of H1 there, not assumed.
        ReadAt.Run(6);
        Host.GoToKey('H3');
        VerifyRead('7');
    end;

    [Test]
    procedure HeldRow_HandedOnByNext_CardHost()
    var
        Host: TestPage "TBL QXP Mark Card";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H2');
        Host.GoToKey('H3');
        ReadAt.Run(1);
        Host.Next();
        VerifyRead('7');
    end;

    [Test]
    procedure HeldRow_OnlyNext_ReadAtNew_CardHost()
    var
        Host: TestPage "TBL QXP Mark Card";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Next();
        Host.Next();
        ReadAt.Run(1);
        Host.Lines.New();
        VerifyRead('7');
    end;

    [Test]
    procedure NewLineAfterHeldRow_ReadInOnValidate_CardHost()
    var
        Host: TestPage "TBL QXP Stored Card";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H2');
        Host.GoToKey('H3');
        Host.Lines.New();
        Host.Lines.DescrF.SetValue('read');
        VerifyRead('H3');
    end;

    [Test]
    procedure NewLineAfterHeldRow_ReadInOnValidate_DocumentHost()
    var
        Host: TestPage "TBL QXP Stored Document";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H2');
        Host.GoToKey('H3');
        Host.Lines.New();
        Host.Lines.DescrF.SetValue('read');
        VerifyRead('H3');
    end;

    [Test]
    procedure SecondControl_OnNewRecordSetsField()
    var
        Host: TestPage "TBL QXP Body Card";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H5');
        Host.Lines.Last();
        Host.Lines.New();
        Host.Lines.DescrF.SetValue('a');
        Host.Lines.QtyF.SetValue(3);
        VerifyRead('40000');
    end;

    [Test]
    procedure SecondControl_TableOnInsertWritesTwoFields()
    var
        Host: TestPage "TBL QXP Coded Card";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H5');
        Host.Lines.Last();
        Host.Lines.New();
        Host.Lines.DescrF.SetValue('a');
        Host.Lines.QtyF.SetValue(3);
        VerifyRead('40000');
    end;

    local procedure Initialize()
    var
        Head: Record "TBL QXP Head";
        StoredLine: Record "TBL QXP Stored Line";
        CodedLine: Record "TBL QXP Coded Line";
        No: Integer;
    begin
        StoredLine.DeleteAll(false);
        CodedLine.DeleteAll(false);
        Head.DeleteAll(false);
        for No := 1 to 5 do begin
            Head.Code := 'H' + Format(No);
            Head.Insert(false);
        end;
        AddLine('H1', 10000, 7);
        for No := 1 to 4 do begin
            AddLine('H5', No * 10000, No);
            CodedLine."Head Code" := 'H5';
            CodedLine."Line No." := No * 10000;
            CodedLine.Insert(false);
        end;
        ReadAt.Run(0);
        QxpLog.Reset();
    end;

    local procedure AddLine(HeadCode: Code[10]; LineNo: Integer; Qty: Integer)
    var
        StoredLine: Record "TBL QXP Stored Line";
    begin
        StoredLine."Head Code" := HeadCode;
        StoredLine."Line No." := LineNo;
        StoredLine.Qty := Qty;
        StoredLine.Insert(false);
    end;

    local procedure VerifyRead(Expected: Text)
    begin
        if QxpLog.Count() <> 1 then
            Error('Expected one read, got %1.', QxpLog.Count());
        if QxpLog.Line(1) <> '#x=' + Expected then
            Error('Expected #x=%1, got %2.', Expected, QxpLog.Line(1));
    end;
}
