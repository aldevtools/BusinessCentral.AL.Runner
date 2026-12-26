// Scope: in-scope
// The mark of an assumed xRec ends when the line is stored (al-runner pull request 11866): a part whose control reads one field of xRec. The table
// has no extension, so nothing but that read can flag the test. These tests have no entry in differences.tsv: main and head give the same clean pass.

table 82703 "TBL QXP Stored Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Head Code"; Code[10]) { }
        field(2; "Line No."; Integer) { }
        field(3; Descr; Text[30]) { }
        field(4; Qty; Integer) { }
    }

    keys
    {
        key(PK; "Head Code", "Line No.") { Clustered = true; }
    }
}

page 82721 "TBL QXP Stored Lines"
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
                field(DescrF; Rec.Descr)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        if Rec.Descr = 'read' then
                            QxpLog.Step('x=' + xRec."Head Code");
                    end;
                }
                field(QtyF; Rec.Qty) { ApplicationArea = All; }
            }
        }
    }

    var
        QxpLog: Codeunit "TBL QXP Log";
}

page 82722 "TBL QXP Stored Card"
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
            part(Lines; "TBL QXP Stored Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Head Code" = field(Code);
            }
        }
    }
}

page 82723 "TBL QXP Stored Document"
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
            part(Lines; "TBL QXP Stored Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Head Code" = field(Code);
            }
        }
    }
}

codeunit 82727 "TBL QXP Stored Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        QxpLog: Codeunit "TBL QXP Log";

    [Test]
    procedure StoredLine_ThenReadLinkField_CardHost()
    var
        Host: TestPage "TBL QXP Stored Card";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H2');
        Host.Lines.New();
        Host.Lines.LineF.SetValue(10000);
        Host.Lines.DescrF.SetValue('a');
        Host.Lines.QtyF.SetValue(1);
        Host.Lines.DescrF.SetValue('read');
        VerifyRead();
    end;

    [Test]
    procedure StoredLine_ThenReadLinkField_DocumentHost()
    var
        Host: TestPage "TBL QXP Stored Document";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('H2');
        Host.Lines.New();
        Host.Lines.LineF.SetValue(10000);
        Host.Lines.DescrF.SetValue('a');
        Host.Lines.QtyF.SetValue(1);
        Host.Lines.DescrF.SetValue('read');
        VerifyRead();
    end;

    local procedure Initialize()
    var
        Head: Record "TBL QXP Head";
        StoredLine: Record "TBL QXP Stored Line";
    begin
        StoredLine.DeleteAll(false);
        Head.DeleteAll(false);
        Head.Code := 'H1';
        Head.Insert(false);
        Head.Code := 'H2';
        Head.Insert(false);
        QxpLog.Reset();
    end;

    local procedure VerifyRead()
    begin
        if QxpLog.Count() <> 1 then
            Error('Expected one read, got %1.', QxpLog.Count());
        if QxpLog.Line(1) <> '#x=H2' then
            Error('Expected #x=H2, got %1.', QxpLog.Line(1));
    end;
}
