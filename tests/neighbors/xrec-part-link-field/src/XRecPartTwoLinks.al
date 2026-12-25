// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-table-object
// Scope: in-scope
// Fixtures used: Probe Observer (69160).
// Probe (al-runner issue 6924): the xRec that OnValidate of a part's link fields reads when the part lands on its blank line, for a part linked by one field
// and by two fields.
// Area (one test per cell): link fields: One, Two; rows: no line at all (NoLines), one line on the first host row (LineOnFirst); host move, twice:
// GoToKey, Next; then New() on the part; host page: Card, Document.
// Log: VT and VN = OnValidate of "Doc Type" and "Doc No.", NR = OnNewRecord, AG = OnAfterGetCurrRecord, each with Rec and xRec as type|no|line no.
// Measured on BC 28.5 (local container): both OnValidate triggers read the same xRec as the OnNewRecord that follows them: the last row the part stood on,
// or a blank record when it never stood on a row. Card and Document hosts log the same.
// local object: the triggers of the table and the link of the part are the thing under test.

codeunit 79737 "TBL QXT Log"
{
    SingleInstance = true;

    var
        Lines: List of [Text];

    procedure Reset()
    begin
        Clear(Lines);
    end;

    procedure Step(Name: Text)
    begin
        Lines.Add('#' + Name);
    end;

    procedure Add(Tag: Text; Now: Record "TBL QXT Line"; Before: Record "TBL QXT Line")
    begin
        Lines.Add(Tag + ' r=' + Row(Now) + ' x=' + Row(Before));
    end;

    procedure Count(): Integer
    begin
        exit(Lines.Count());
    end;

    procedure Line(Index: Integer): Text
    begin
        exit(Lines.Get(Index));
    end;

    local procedure Row(QxtLine: Record "TBL QXT Line"): Text
    begin
        exit(QxtLine."Doc Type" + '|' + QxtLine."Doc No." + '|' + Format(QxtLine."Line No.", 0, 9));
    end;
}

table 79737 "TBL QXT Head"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Code; Code[10]) { }
        field(2; Type; Code[10]) { }
    }

    keys
    {
        key(PK; Code) { Clustered = true; }
    }
}

table 79738 "TBL QXT Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Doc Type"; Code[10])
        {
            trigger OnValidate()
            begin
                QxtLog.Add('VT', Rec, xRec);
            end;
        }
        field(2; "Doc No."; Code[10])
        {
            trigger OnValidate()
            begin
                QxtLog.Add('VN', Rec, xRec);
            end;
        }
        field(3; "Line No."; Integer) { }
        field(4; Descr; Text[30]) { }
    }

    keys
    {
        key(PK; "Doc Type", "Doc No.", "Line No.") { Clustered = true; }
    }

    var
        QxtLog: Codeunit "TBL QXT Log";
}

page 79737 "TBL QXT Lines"
{
    PageType = ListPart;
    SourceTable = "TBL QXT Line";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(DescrF; Rec.Descr) { ApplicationArea = All; }
            }
        }
    }

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        QxtLog.Add('NR', Rec, xRec);
    end;

    trigger OnAfterGetCurrRecord()
    begin
        QxtLog.Add('AG', Rec, xRec);
    end;

    var
        QxtLog: Codeunit "TBL QXT Log";
}

page 79738 "TBL QXT Two Card"
{
    PageType = Card;
    SourceTable = "TBL QXT Head";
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
            part(Lines; "TBL QXT Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Doc Type" = field(Type), "Doc No." = field(Code);
            }
        }
    }
}

page 79739 "TBL QXT Two Doc"
{
    PageType = Document;
    SourceTable = "TBL QXT Head";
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
            part(Lines; "TBL QXT Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Doc Type" = field(Type), "Doc No." = field(Code);
            }
        }
    }
}

page 79740 "TBL QXT One Card"
{
    PageType = Card;
    SourceTable = "TBL QXT Head";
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
            part(Lines; "TBL QXT Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field(Code);
            }
        }
    }
}

page 79741 "TBL QXT One Doc"
{
    PageType = Document;
    SourceTable = "TBL QXT Head";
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
            part(Lines; "TBL QXT Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field(Code);
            }
        }
    }
}

codeunit 79738 "TBL QXT Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        QxtLog: Codeunit "TBL QXT Log";
        Observer: Codeunit "Probe Observer";

    [Test]
    procedure TwoLinks_NoLines_GoToKey_Card()
    var
        Host: TestPage "TBL QXT Two Card";
    begin
        Initialize(false);
        Host.OpenEdit();
        QxtLog.Step('H2');
        Host.GoToKey('H2');
        QxtLog.Step('H3');
        Host.GoToKey('H3');
        QxtLog.Step('new');
        Host.Lines.New();
        ObserveLog();
        Observer.Expect('l1', 'VT r=T1|H1|0 x=||0');
        Observer.Expect('l2', 'VN r=T1|H1|0 x=||0');
        Observer.Expect('l3', 'NR r=T1|H1|0 x=||0');
        Observer.Expect('l4', 'AG r=T1|H1|0 x=T1|H1|0');
        Observer.Expect('l5', 'NR r=T1|H1|0 x=||0');
        Observer.Expect('l6', 'AG r=T1|H1|0 x=T1|H1|0');
        Observer.Expect('l7', 'VT r=T1|H1|0 x=||0');
        Observer.Expect('l8', 'VN r=T1|H1|0 x=||0');
        Observer.Expect('l9', 'NR r=T1|H1|0 x=||0');
        Observer.Expect('l10', 'AG r=T1|H1|0 x=T1|H1|0');
        Observer.Expect('l11', '#H2');
        Observer.Expect('l12', 'VT r=T2|H2|0 x=||0');
        Observer.Expect('l13', 'VN r=T2|H2|0 x=||0');
        Observer.Expect('l14', 'NR r=T2|H2|0 x=||0');
        Observer.Expect('l15', 'AG r=T2|H2|0 x=T2|H2|0');
        Observer.Expect('l16', 'NR r=T2|H2|0 x=||0');
        Observer.Expect('l17', 'AG r=T2|H2|0 x=T2|H2|0');
        Observer.Expect('l18', 'VT r=T2|H2|0 x=||0');
        Observer.Expect('l19', 'VN r=T2|H2|0 x=||0');
        Observer.Expect('l20', 'NR r=T2|H2|0 x=||0');
        Observer.Expect('l21', 'AG r=T2|H2|0 x=T2|H2|0');
        Observer.Expect('l22', '#H3');
        Observer.Expect('l23', 'VT r=T1|H1|0 x=||0');
        Observer.Expect('l24', 'VN r=T1|H1|0 x=||0');
        Observer.Expect('l25', 'NR r=T1|H1|0 x=||0');
        Observer.Expect('l26', 'AG r=T1|H1|0 x=T1|H1|0');
        Observer.Expect('l27', 'NR r=T1|H1|0 x=||0');
        Observer.Expect('l28', 'AG r=T1|H1|0 x=T1|H1|0');
        Observer.Expect('l29', 'VT r=T1|H1|0 x=||0');
        Observer.Expect('l30', 'VN r=T1|H1|0 x=||0');
        Observer.Expect('l31', 'NR r=T1|H1|0 x=||0');
        Observer.Expect('l32', 'AG r=T1|H1|0 x=T1|H1|0');
        Observer.Expect('l33', 'VT r=T2|H2|0 x=||0');
        Observer.Expect('l34', 'VN r=T2|H2|0 x=||0');
        Observer.Expect('l35', 'NR r=T2|H2|0 x=||0');
        Observer.Expect('l36', 'AG r=T2|H2|0 x=T2|H2|0');
        Observer.Expect('l37', 'NR r=T2|H2|0 x=||0');
        Observer.Expect('l38', 'AG r=T2|H2|0 x=T2|H2|0');
        Observer.Expect('l39', 'VT r=T2|H2|0 x=||0');
        Observer.Expect('l40', 'VN r=T2|H2|0 x=||0');
        Observer.Expect('l41', 'NR r=T2|H2|0 x=||0');
        Observer.Expect('l42', 'AG r=T2|H2|0 x=T2|H2|0');
        Observer.Expect('l43', 'VT r=T3|H3|0 x=||0');
        Observer.Expect('l44', 'VN r=T3|H3|0 x=||0');
        Observer.Expect('l45', 'NR r=T3|H3|0 x=||0');
        Observer.Expect('l46', 'AG r=T3|H3|0 x=T3|H3|0');
        Observer.Expect('l47', 'NR r=T3|H3|0 x=||0');
        Observer.Expect('l48', 'AG r=T3|H3|0 x=T3|H3|0');
        Observer.Expect('l49', 'VT r=T3|H3|0 x=||0');
        Observer.Expect('l50', 'VN r=T3|H3|0 x=||0');
        Observer.Expect('l51', 'NR r=T3|H3|0 x=||0');
        Observer.Expect('l52', 'AG r=T3|H3|0 x=T3|H3|0');
        Observer.Expect('l53', '#new');
        Observer.Expect('l54', 'VT r=T3|H3|0 x=||0');
        Observer.Expect('l55', 'VN r=T3|H3|0 x=||0');
        Observer.Expect('l56', 'NR r=T3|H3|0 x=||0');
        Observer.Expect('l57', 'AG r=T3|H3|0 x=T3|H3|0');
        Observer.Verify();
    end;

    [Test]
    procedure TwoLinks_NoLines_GoToKey_Doc()
    var
        Host: TestPage "TBL QXT Two Doc";
    begin
        Initialize(false);
        Host.OpenEdit();
        QxtLog.Step('H2');
        Host.GoToKey('H2');
        QxtLog.Step('H3');
        Host.GoToKey('H3');
        QxtLog.Step('new');
        Host.Lines.New();
        ObserveLog();
        Observer.Expect('l1', 'VT r=T1|H1|0 x=||0');
        Observer.Expect('l2', 'VN r=T1|H1|0 x=||0');
        Observer.Expect('l3', 'NR r=T1|H1|0 x=||0');
        Observer.Expect('l4', 'AG r=T1|H1|0 x=T1|H1|0');
        Observer.Expect('l5', 'NR r=T1|H1|0 x=||0');
        Observer.Expect('l6', 'AG r=T1|H1|0 x=T1|H1|0');
        Observer.Expect('l7', 'VT r=T1|H1|0 x=||0');
        Observer.Expect('l8', 'VN r=T1|H1|0 x=||0');
        Observer.Expect('l9', 'NR r=T1|H1|0 x=||0');
        Observer.Expect('l10', 'AG r=T1|H1|0 x=T1|H1|0');
        Observer.Expect('l11', '#H2');
        Observer.Expect('l12', 'VT r=T2|H2|0 x=||0');
        Observer.Expect('l13', 'VN r=T2|H2|0 x=||0');
        Observer.Expect('l14', 'NR r=T2|H2|0 x=||0');
        Observer.Expect('l15', 'AG r=T2|H2|0 x=T2|H2|0');
        Observer.Expect('l16', 'NR r=T2|H2|0 x=||0');
        Observer.Expect('l17', 'AG r=T2|H2|0 x=T2|H2|0');
        Observer.Expect('l18', 'VT r=T2|H2|0 x=||0');
        Observer.Expect('l19', 'VN r=T2|H2|0 x=||0');
        Observer.Expect('l20', 'NR r=T2|H2|0 x=||0');
        Observer.Expect('l21', 'AG r=T2|H2|0 x=T2|H2|0');
        Observer.Expect('l22', '#H3');
        Observer.Expect('l23', 'VT r=T1|H1|0 x=||0');
        Observer.Expect('l24', 'VN r=T1|H1|0 x=||0');
        Observer.Expect('l25', 'NR r=T1|H1|0 x=||0');
        Observer.Expect('l26', 'AG r=T1|H1|0 x=T1|H1|0');
        Observer.Expect('l27', 'NR r=T1|H1|0 x=||0');
        Observer.Expect('l28', 'AG r=T1|H1|0 x=T1|H1|0');
        Observer.Expect('l29', 'VT r=T1|H1|0 x=||0');
        Observer.Expect('l30', 'VN r=T1|H1|0 x=||0');
        Observer.Expect('l31', 'NR r=T1|H1|0 x=||0');
        Observer.Expect('l32', 'AG r=T1|H1|0 x=T1|H1|0');
        Observer.Expect('l33', 'VT r=T2|H2|0 x=||0');
        Observer.Expect('l34', 'VN r=T2|H2|0 x=||0');
        Observer.Expect('l35', 'NR r=T2|H2|0 x=||0');
        Observer.Expect('l36', 'AG r=T2|H2|0 x=T2|H2|0');
        Observer.Expect('l37', 'NR r=T2|H2|0 x=||0');
        Observer.Expect('l38', 'AG r=T2|H2|0 x=T2|H2|0');
        Observer.Expect('l39', 'VT r=T2|H2|0 x=||0');
        Observer.Expect('l40', 'VN r=T2|H2|0 x=||0');
        Observer.Expect('l41', 'NR r=T2|H2|0 x=||0');
        Observer.Expect('l42', 'AG r=T2|H2|0 x=T2|H2|0');
        Observer.Expect('l43', 'VT r=T3|H3|0 x=||0');
        Observer.Expect('l44', 'VN r=T3|H3|0 x=||0');
        Observer.Expect('l45', 'NR r=T3|H3|0 x=||0');
        Observer.Expect('l46', 'AG r=T3|H3|0 x=T3|H3|0');
        Observer.Expect('l47', 'NR r=T3|H3|0 x=||0');
        Observer.Expect('l48', 'AG r=T3|H3|0 x=T3|H3|0');
        Observer.Expect('l49', 'VT r=T3|H3|0 x=||0');
        Observer.Expect('l50', 'VN r=T3|H3|0 x=||0');
        Observer.Expect('l51', 'NR r=T3|H3|0 x=||0');
        Observer.Expect('l52', 'AG r=T3|H3|0 x=T3|H3|0');
        Observer.Expect('l53', '#new');
        Observer.Expect('l54', 'VT r=T3|H3|0 x=||0');
        Observer.Expect('l55', 'VN r=T3|H3|0 x=||0');
        Observer.Expect('l56', 'NR r=T3|H3|0 x=||0');
        Observer.Expect('l57', 'AG r=T3|H3|0 x=T3|H3|0');
        Observer.Verify();
    end;

    [Test]
    procedure TwoLinks_NoLines_Next_Card()
    var
        Host: TestPage "TBL QXT Two Card";
    begin
        Initialize(false);
        Host.OpenEdit();
        QxtLog.Step('H2');
        Host.Next();
        QxtLog.Step('H3');
        Host.Next();
        QxtLog.Step('new');
        Host.Lines.New();
        ObserveLog();
        Observer.Expect('l1', 'VT r=T1|H1|0 x=||0');
        Observer.Expect('l2', 'VN r=T1|H1|0 x=||0');
        Observer.Expect('l3', 'NR r=T1|H1|0 x=||0');
        Observer.Expect('l4', 'AG r=T1|H1|0 x=T1|H1|0');
        Observer.Expect('l5', 'NR r=T1|H1|0 x=||0');
        Observer.Expect('l6', 'AG r=T1|H1|0 x=T1|H1|0');
        Observer.Expect('l7', 'VT r=T1|H1|0 x=||0');
        Observer.Expect('l8', 'VN r=T1|H1|0 x=||0');
        Observer.Expect('l9', 'NR r=T1|H1|0 x=||0');
        Observer.Expect('l10', 'AG r=T1|H1|0 x=T1|H1|0');
        Observer.Expect('l11', '#H2');
        Observer.Expect('l12', 'VT r=T2|H2|0 x=||0');
        Observer.Expect('l13', 'VN r=T2|H2|0 x=||0');
        Observer.Expect('l14', 'NR r=T2|H2|0 x=||0');
        Observer.Expect('l15', 'AG r=T2|H2|0 x=T2|H2|0');
        Observer.Expect('l16', 'NR r=T2|H2|0 x=||0');
        Observer.Expect('l17', 'AG r=T2|H2|0 x=T2|H2|0');
        Observer.Expect('l18', 'VT r=T2|H2|0 x=||0');
        Observer.Expect('l19', 'VN r=T2|H2|0 x=||0');
        Observer.Expect('l20', 'NR r=T2|H2|0 x=||0');
        Observer.Expect('l21', 'AG r=T2|H2|0 x=T2|H2|0');
        Observer.Expect('l22', '#H3');
        Observer.Expect('l23', 'VT r=T3|H3|0 x=||0');
        Observer.Expect('l24', 'VN r=T3|H3|0 x=||0');
        Observer.Expect('l25', 'NR r=T3|H3|0 x=||0');
        Observer.Expect('l26', 'AG r=T3|H3|0 x=T3|H3|0');
        Observer.Expect('l27', 'NR r=T3|H3|0 x=||0');
        Observer.Expect('l28', 'AG r=T3|H3|0 x=T3|H3|0');
        Observer.Expect('l29', 'VT r=T3|H3|0 x=||0');
        Observer.Expect('l30', 'VN r=T3|H3|0 x=||0');
        Observer.Expect('l31', 'NR r=T3|H3|0 x=||0');
        Observer.Expect('l32', 'AG r=T3|H3|0 x=T3|H3|0');
        Observer.Expect('l33', '#new');
        Observer.Expect('l34', 'VT r=T3|H3|0 x=||0');
        Observer.Expect('l35', 'VN r=T3|H3|0 x=||0');
        Observer.Expect('l36', 'NR r=T3|H3|0 x=||0');
        Observer.Expect('l37', 'AG r=T3|H3|0 x=T3|H3|0');
        Observer.Verify();
    end;

    [Test]
    procedure TwoLinks_NoLines_Next_Doc()
    var
        Host: TestPage "TBL QXT Two Doc";
    begin
        Initialize(false);
        Host.OpenEdit();
        QxtLog.Step('H2');
        Host.Next();
        QxtLog.Step('H3');
        Host.Next();
        QxtLog.Step('new');
        Host.Lines.New();
        ObserveLog();
        Observer.Expect('l1', 'VT r=T1|H1|0 x=||0');
        Observer.Expect('l2', 'VN r=T1|H1|0 x=||0');
        Observer.Expect('l3', 'NR r=T1|H1|0 x=||0');
        Observer.Expect('l4', 'AG r=T1|H1|0 x=T1|H1|0');
        Observer.Expect('l5', 'NR r=T1|H1|0 x=||0');
        Observer.Expect('l6', 'AG r=T1|H1|0 x=T1|H1|0');
        Observer.Expect('l7', 'VT r=T1|H1|0 x=||0');
        Observer.Expect('l8', 'VN r=T1|H1|0 x=||0');
        Observer.Expect('l9', 'NR r=T1|H1|0 x=||0');
        Observer.Expect('l10', 'AG r=T1|H1|0 x=T1|H1|0');
        Observer.Expect('l11', '#H2');
        Observer.Expect('l12', 'VT r=T2|H2|0 x=||0');
        Observer.Expect('l13', 'VN r=T2|H2|0 x=||0');
        Observer.Expect('l14', 'NR r=T2|H2|0 x=||0');
        Observer.Expect('l15', 'AG r=T2|H2|0 x=T2|H2|0');
        Observer.Expect('l16', 'NR r=T2|H2|0 x=||0');
        Observer.Expect('l17', 'AG r=T2|H2|0 x=T2|H2|0');
        Observer.Expect('l18', 'VT r=T2|H2|0 x=||0');
        Observer.Expect('l19', 'VN r=T2|H2|0 x=||0');
        Observer.Expect('l20', 'NR r=T2|H2|0 x=||0');
        Observer.Expect('l21', 'AG r=T2|H2|0 x=T2|H2|0');
        Observer.Expect('l22', '#H3');
        Observer.Expect('l23', 'VT r=T3|H3|0 x=||0');
        Observer.Expect('l24', 'VN r=T3|H3|0 x=||0');
        Observer.Expect('l25', 'NR r=T3|H3|0 x=||0');
        Observer.Expect('l26', 'AG r=T3|H3|0 x=T3|H3|0');
        Observer.Expect('l27', 'NR r=T3|H3|0 x=||0');
        Observer.Expect('l28', 'AG r=T3|H3|0 x=T3|H3|0');
        Observer.Expect('l29', 'VT r=T3|H3|0 x=||0');
        Observer.Expect('l30', 'VN r=T3|H3|0 x=||0');
        Observer.Expect('l31', 'NR r=T3|H3|0 x=||0');
        Observer.Expect('l32', 'AG r=T3|H3|0 x=T3|H3|0');
        Observer.Expect('l33', '#new');
        Observer.Expect('l34', 'VT r=T3|H3|0 x=||0');
        Observer.Expect('l35', 'VN r=T3|H3|0 x=||0');
        Observer.Expect('l36', 'NR r=T3|H3|0 x=||0');
        Observer.Expect('l37', 'AG r=T3|H3|0 x=T3|H3|0');
        Observer.Verify();
    end;

    [Test]
    procedure TwoLinks_LineOnFirst_GoToKey_Card()
    var
        Host: TestPage "TBL QXT Two Card";
    begin
        Initialize(true);
        Host.OpenEdit();
        QxtLog.Step('H2');
        Host.GoToKey('H2');
        QxtLog.Step('H3');
        Host.GoToKey('H3');
        QxtLog.Step('new');
        Host.Lines.New();
        ObserveLog();
        Observer.Expect('l1', 'AG r=T1|H1|10000 x=T1|H1|0');
        Observer.Expect('l2', '#H2');
        Observer.Expect('l3', 'VT r=T2|H2|0 x=T1|H1|10000');
        Observer.Expect('l4', 'VN r=T2|H2|0 x=T1|H1|10000');
        Observer.Expect('l5', 'NR r=T2|H2|0 x=T1|H1|10000');
        Observer.Expect('l6', 'AG r=T2|H2|0 x=T2|H2|0');
        Observer.Expect('l7', 'NR r=T2|H2|0 x=||0');
        Observer.Expect('l8', 'AG r=T2|H2|0 x=T2|H2|0');
        Observer.Expect('l9', 'VT r=T2|H2|0 x=T1|H1|10000');
        Observer.Expect('l10', 'VN r=T2|H2|0 x=T1|H1|10000');
        Observer.Expect('l11', 'NR r=T2|H2|0 x=T1|H1|10000');
        Observer.Expect('l12', 'AG r=T2|H2|0 x=T2|H2|0');
        Observer.Expect('l13', '#H3');
        Observer.Expect('l14', 'AG r=T1|H1|10000 x=T1|H1|10000');
        Observer.Expect('l15', 'VT r=T2|H2|0 x=T1|H1|10000');
        Observer.Expect('l16', 'VN r=T2|H2|0 x=T1|H1|10000');
        Observer.Expect('l17', 'NR r=T2|H2|0 x=T1|H1|10000');
        Observer.Expect('l18', 'AG r=T2|H2|0 x=T2|H2|0');
        Observer.Expect('l19', 'NR r=T2|H2|0 x=||0');
        Observer.Expect('l20', 'AG r=T2|H2|0 x=T2|H2|0');
        Observer.Expect('l21', 'VT r=T2|H2|0 x=T1|H1|10000');
        Observer.Expect('l22', 'VN r=T2|H2|0 x=T1|H1|10000');
        Observer.Expect('l23', 'NR r=T2|H2|0 x=T1|H1|10000');
        Observer.Expect('l24', 'AG r=T2|H2|0 x=T2|H2|0');
        Observer.Expect('l25', 'VT r=T3|H3|0 x=T1|H1|10000');
        Observer.Expect('l26', 'VN r=T3|H3|0 x=T1|H1|10000');
        Observer.Expect('l27', 'NR r=T3|H3|0 x=T1|H1|10000');
        Observer.Expect('l28', 'AG r=T3|H3|0 x=T3|H3|0');
        Observer.Expect('l29', 'NR r=T3|H3|0 x=||0');
        Observer.Expect('l30', 'AG r=T3|H3|0 x=T3|H3|0');
        Observer.Expect('l31', 'VT r=T3|H3|0 x=T1|H1|10000');
        Observer.Expect('l32', 'VN r=T3|H3|0 x=T1|H1|10000');
        Observer.Expect('l33', 'NR r=T3|H3|0 x=T1|H1|10000');
        Observer.Expect('l34', 'AG r=T3|H3|0 x=T3|H3|0');
        Observer.Expect('l35', '#new');
        Observer.Expect('l36', 'VT r=T3|H3|0 x=T1|H1|10000');
        Observer.Expect('l37', 'VN r=T3|H3|0 x=T1|H1|10000');
        Observer.Expect('l38', 'NR r=T3|H3|0 x=T1|H1|10000');
        Observer.Expect('l39', 'AG r=T3|H3|0 x=T3|H3|0');
        Observer.Verify();
    end;

    [Test]
    procedure TwoLinks_LineOnFirst_GoToKey_Doc()
    var
        Host: TestPage "TBL QXT Two Doc";
    begin
        Initialize(true);
        Host.OpenEdit();
        QxtLog.Step('H2');
        Host.GoToKey('H2');
        QxtLog.Step('H3');
        Host.GoToKey('H3');
        QxtLog.Step('new');
        Host.Lines.New();
        ObserveLog();
        Observer.Expect('l1', 'AG r=T1|H1|10000 x=T1|H1|0');
        Observer.Expect('l2', '#H2');
        Observer.Expect('l3', 'VT r=T2|H2|0 x=T1|H1|10000');
        Observer.Expect('l4', 'VN r=T2|H2|0 x=T1|H1|10000');
        Observer.Expect('l5', 'NR r=T2|H2|0 x=T1|H1|10000');
        Observer.Expect('l6', 'AG r=T2|H2|0 x=T2|H2|0');
        Observer.Expect('l7', 'NR r=T2|H2|0 x=||0');
        Observer.Expect('l8', 'AG r=T2|H2|0 x=T2|H2|0');
        Observer.Expect('l9', 'VT r=T2|H2|0 x=T1|H1|10000');
        Observer.Expect('l10', 'VN r=T2|H2|0 x=T1|H1|10000');
        Observer.Expect('l11', 'NR r=T2|H2|0 x=T1|H1|10000');
        Observer.Expect('l12', 'AG r=T2|H2|0 x=T2|H2|0');
        Observer.Expect('l13', '#H3');
        Observer.Expect('l14', 'AG r=T1|H1|10000 x=T1|H1|10000');
        Observer.Expect('l15', 'VT r=T2|H2|0 x=T1|H1|10000');
        Observer.Expect('l16', 'VN r=T2|H2|0 x=T1|H1|10000');
        Observer.Expect('l17', 'NR r=T2|H2|0 x=T1|H1|10000');
        Observer.Expect('l18', 'AG r=T2|H2|0 x=T2|H2|0');
        Observer.Expect('l19', 'NR r=T2|H2|0 x=||0');
        Observer.Expect('l20', 'AG r=T2|H2|0 x=T2|H2|0');
        Observer.Expect('l21', 'VT r=T2|H2|0 x=T1|H1|10000');
        Observer.Expect('l22', 'VN r=T2|H2|0 x=T1|H1|10000');
        Observer.Expect('l23', 'NR r=T2|H2|0 x=T1|H1|10000');
        Observer.Expect('l24', 'AG r=T2|H2|0 x=T2|H2|0');
        Observer.Expect('l25', 'VT r=T3|H3|0 x=T1|H1|10000');
        Observer.Expect('l26', 'VN r=T3|H3|0 x=T1|H1|10000');
        Observer.Expect('l27', 'NR r=T3|H3|0 x=T1|H1|10000');
        Observer.Expect('l28', 'AG r=T3|H3|0 x=T3|H3|0');
        Observer.Expect('l29', 'NR r=T3|H3|0 x=||0');
        Observer.Expect('l30', 'AG r=T3|H3|0 x=T3|H3|0');
        Observer.Expect('l31', 'VT r=T3|H3|0 x=T1|H1|10000');
        Observer.Expect('l32', 'VN r=T3|H3|0 x=T1|H1|10000');
        Observer.Expect('l33', 'NR r=T3|H3|0 x=T1|H1|10000');
        Observer.Expect('l34', 'AG r=T3|H3|0 x=T3|H3|0');
        Observer.Expect('l35', '#new');
        Observer.Expect('l36', 'VT r=T3|H3|0 x=T1|H1|10000');
        Observer.Expect('l37', 'VN r=T3|H3|0 x=T1|H1|10000');
        Observer.Expect('l38', 'NR r=T3|H3|0 x=T1|H1|10000');
        Observer.Expect('l39', 'AG r=T3|H3|0 x=T3|H3|0');
        Observer.Verify();
    end;

    [Test]
    procedure TwoLinks_LineOnFirst_Next_Card()
    var
        Host: TestPage "TBL QXT Two Card";
    begin
        Initialize(true);
        Host.OpenEdit();
        QxtLog.Step('H2');
        Host.Next();
        QxtLog.Step('H3');
        Host.Next();
        QxtLog.Step('new');
        Host.Lines.New();
        ObserveLog();
        Observer.Expect('l1', 'AG r=T1|H1|10000 x=T1|H1|0');
        Observer.Expect('l2', '#H2');
        Observer.Expect('l3', 'VT r=T2|H2|0 x=T1|H1|10000');
        Observer.Expect('l4', 'VN r=T2|H2|0 x=T1|H1|10000');
        Observer.Expect('l5', 'NR r=T2|H2|0 x=T1|H1|10000');
        Observer.Expect('l6', 'AG r=T2|H2|0 x=T2|H2|0');
        Observer.Expect('l7', 'NR r=T2|H2|0 x=||0');
        Observer.Expect('l8', 'AG r=T2|H2|0 x=T2|H2|0');
        Observer.Expect('l9', 'VT r=T2|H2|0 x=T1|H1|10000');
        Observer.Expect('l10', 'VN r=T2|H2|0 x=T1|H1|10000');
        Observer.Expect('l11', 'NR r=T2|H2|0 x=T1|H1|10000');
        Observer.Expect('l12', 'AG r=T2|H2|0 x=T2|H2|0');
        Observer.Expect('l13', '#H3');
        Observer.Expect('l14', 'VT r=T3|H3|0 x=T1|H1|10000');
        Observer.Expect('l15', 'VN r=T3|H3|0 x=T1|H1|10000');
        Observer.Expect('l16', 'NR r=T3|H3|0 x=T1|H1|10000');
        Observer.Expect('l17', 'AG r=T3|H3|0 x=T3|H3|0');
        Observer.Expect('l18', 'NR r=T3|H3|0 x=||0');
        Observer.Expect('l19', 'AG r=T3|H3|0 x=T3|H3|0');
        Observer.Expect('l20', 'VT r=T3|H3|0 x=T1|H1|10000');
        Observer.Expect('l21', 'VN r=T3|H3|0 x=T1|H1|10000');
        Observer.Expect('l22', 'NR r=T3|H3|0 x=T1|H1|10000');
        Observer.Expect('l23', 'AG r=T3|H3|0 x=T3|H3|0');
        Observer.Expect('l24', '#new');
        Observer.Expect('l25', 'VT r=T3|H3|0 x=T1|H1|10000');
        Observer.Expect('l26', 'VN r=T3|H3|0 x=T1|H1|10000');
        Observer.Expect('l27', 'NR r=T3|H3|0 x=T1|H1|10000');
        Observer.Expect('l28', 'AG r=T3|H3|0 x=T3|H3|0');
        Observer.Verify();
    end;

    [Test]
    procedure TwoLinks_LineOnFirst_Next_Doc()
    var
        Host: TestPage "TBL QXT Two Doc";
    begin
        Initialize(true);
        Host.OpenEdit();
        QxtLog.Step('H2');
        Host.Next();
        QxtLog.Step('H3');
        Host.Next();
        QxtLog.Step('new');
        Host.Lines.New();
        ObserveLog();
        Observer.Expect('l1', 'AG r=T1|H1|10000 x=T1|H1|0');
        Observer.Expect('l2', '#H2');
        Observer.Expect('l3', 'VT r=T2|H2|0 x=T1|H1|10000');
        Observer.Expect('l4', 'VN r=T2|H2|0 x=T1|H1|10000');
        Observer.Expect('l5', 'NR r=T2|H2|0 x=T1|H1|10000');
        Observer.Expect('l6', 'AG r=T2|H2|0 x=T2|H2|0');
        Observer.Expect('l7', 'NR r=T2|H2|0 x=||0');
        Observer.Expect('l8', 'AG r=T2|H2|0 x=T2|H2|0');
        Observer.Expect('l9', 'VT r=T2|H2|0 x=T1|H1|10000');
        Observer.Expect('l10', 'VN r=T2|H2|0 x=T1|H1|10000');
        Observer.Expect('l11', 'NR r=T2|H2|0 x=T1|H1|10000');
        Observer.Expect('l12', 'AG r=T2|H2|0 x=T2|H2|0');
        Observer.Expect('l13', '#H3');
        Observer.Expect('l14', 'VT r=T3|H3|0 x=T1|H1|10000');
        Observer.Expect('l15', 'VN r=T3|H3|0 x=T1|H1|10000');
        Observer.Expect('l16', 'NR r=T3|H3|0 x=T1|H1|10000');
        Observer.Expect('l17', 'AG r=T3|H3|0 x=T3|H3|0');
        Observer.Expect('l18', 'NR r=T3|H3|0 x=||0');
        Observer.Expect('l19', 'AG r=T3|H3|0 x=T3|H3|0');
        Observer.Expect('l20', 'VT r=T3|H3|0 x=T1|H1|10000');
        Observer.Expect('l21', 'VN r=T3|H3|0 x=T1|H1|10000');
        Observer.Expect('l22', 'NR r=T3|H3|0 x=T1|H1|10000');
        Observer.Expect('l23', 'AG r=T3|H3|0 x=T3|H3|0');
        Observer.Expect('l24', '#new');
        Observer.Expect('l25', 'VT r=T3|H3|0 x=T1|H1|10000');
        Observer.Expect('l26', 'VN r=T3|H3|0 x=T1|H1|10000');
        Observer.Expect('l27', 'NR r=T3|H3|0 x=T1|H1|10000');
        Observer.Expect('l28', 'AG r=T3|H3|0 x=T3|H3|0');
        Observer.Verify();
    end;

    [Test]
    procedure OneLink_NoLines_GoToKey_Card()
    var
        Host: TestPage "TBL QXT One Card";
    begin
        Initialize(false);
        Host.OpenEdit();
        QxtLog.Step('H2');
        Host.GoToKey('H2');
        QxtLog.Step('H3');
        Host.GoToKey('H3');
        QxtLog.Step('new');
        Host.Lines.New();
        ObserveLog();
        Observer.Expect('l1', 'VN r=|H1|0 x=||0');
        Observer.Expect('l2', 'NR r=|H1|0 x=||0');
        Observer.Expect('l3', 'AG r=|H1|0 x=|H1|0');
        Observer.Expect('l4', 'NR r=|H1|0 x=||0');
        Observer.Expect('l5', 'AG r=|H1|0 x=|H1|0');
        Observer.Expect('l6', 'VN r=|H1|0 x=||0');
        Observer.Expect('l7', 'NR r=|H1|0 x=||0');
        Observer.Expect('l8', 'AG r=|H1|0 x=|H1|0');
        Observer.Expect('l9', '#H2');
        Observer.Expect('l10', 'VN r=|H2|0 x=||0');
        Observer.Expect('l11', 'NR r=|H2|0 x=||0');
        Observer.Expect('l12', 'AG r=|H2|0 x=|H2|0');
        Observer.Expect('l13', 'NR r=|H2|0 x=||0');
        Observer.Expect('l14', 'AG r=|H2|0 x=|H2|0');
        Observer.Expect('l15', 'VN r=|H2|0 x=||0');
        Observer.Expect('l16', 'NR r=|H2|0 x=||0');
        Observer.Expect('l17', 'AG r=|H2|0 x=|H2|0');
        Observer.Expect('l18', '#H3');
        Observer.Expect('l19', 'VN r=|H1|0 x=||0');
        Observer.Expect('l20', 'NR r=|H1|0 x=||0');
        Observer.Expect('l21', 'AG r=|H1|0 x=|H1|0');
        Observer.Expect('l22', 'NR r=|H1|0 x=||0');
        Observer.Expect('l23', 'AG r=|H1|0 x=|H1|0');
        Observer.Expect('l24', 'VN r=|H1|0 x=||0');
        Observer.Expect('l25', 'NR r=|H1|0 x=||0');
        Observer.Expect('l26', 'AG r=|H1|0 x=|H1|0');
        Observer.Expect('l27', 'VN r=|H2|0 x=||0');
        Observer.Expect('l28', 'NR r=|H2|0 x=||0');
        Observer.Expect('l29', 'AG r=|H2|0 x=|H2|0');
        Observer.Expect('l30', 'NR r=|H2|0 x=||0');
        Observer.Expect('l31', 'AG r=|H2|0 x=|H2|0');
        Observer.Expect('l32', 'VN r=|H2|0 x=||0');
        Observer.Expect('l33', 'NR r=|H2|0 x=||0');
        Observer.Expect('l34', 'AG r=|H2|0 x=|H2|0');
        Observer.Expect('l35', 'VN r=|H3|0 x=||0');
        Observer.Expect('l36', 'NR r=|H3|0 x=||0');
        Observer.Expect('l37', 'AG r=|H3|0 x=|H3|0');
        Observer.Expect('l38', 'NR r=|H3|0 x=||0');
        Observer.Expect('l39', 'AG r=|H3|0 x=|H3|0');
        Observer.Expect('l40', 'VN r=|H3|0 x=||0');
        Observer.Expect('l41', 'NR r=|H3|0 x=||0');
        Observer.Expect('l42', 'AG r=|H3|0 x=|H3|0');
        Observer.Expect('l43', '#new');
        Observer.Expect('l44', 'VN r=|H3|0 x=||0');
        Observer.Expect('l45', 'NR r=|H3|0 x=||0');
        Observer.Expect('l46', 'AG r=|H3|0 x=|H3|0');
        Observer.Verify();
    end;

    [Test]
    procedure OneLink_NoLines_GoToKey_Doc()
    var
        Host: TestPage "TBL QXT One Doc";
    begin
        Initialize(false);
        Host.OpenEdit();
        QxtLog.Step('H2');
        Host.GoToKey('H2');
        QxtLog.Step('H3');
        Host.GoToKey('H3');
        QxtLog.Step('new');
        Host.Lines.New();
        ObserveLog();
        Observer.Expect('l1', 'VN r=|H1|0 x=||0');
        Observer.Expect('l2', 'NR r=|H1|0 x=||0');
        Observer.Expect('l3', 'AG r=|H1|0 x=|H1|0');
        Observer.Expect('l4', 'NR r=|H1|0 x=||0');
        Observer.Expect('l5', 'AG r=|H1|0 x=|H1|0');
        Observer.Expect('l6', 'VN r=|H1|0 x=||0');
        Observer.Expect('l7', 'NR r=|H1|0 x=||0');
        Observer.Expect('l8', 'AG r=|H1|0 x=|H1|0');
        Observer.Expect('l9', '#H2');
        Observer.Expect('l10', 'VN r=|H2|0 x=||0');
        Observer.Expect('l11', 'NR r=|H2|0 x=||0');
        Observer.Expect('l12', 'AG r=|H2|0 x=|H2|0');
        Observer.Expect('l13', 'NR r=|H2|0 x=||0');
        Observer.Expect('l14', 'AG r=|H2|0 x=|H2|0');
        Observer.Expect('l15', 'VN r=|H2|0 x=||0');
        Observer.Expect('l16', 'NR r=|H2|0 x=||0');
        Observer.Expect('l17', 'AG r=|H2|0 x=|H2|0');
        Observer.Expect('l18', '#H3');
        Observer.Expect('l19', 'VN r=|H1|0 x=||0');
        Observer.Expect('l20', 'NR r=|H1|0 x=||0');
        Observer.Expect('l21', 'AG r=|H1|0 x=|H1|0');
        Observer.Expect('l22', 'NR r=|H1|0 x=||0');
        Observer.Expect('l23', 'AG r=|H1|0 x=|H1|0');
        Observer.Expect('l24', 'VN r=|H1|0 x=||0');
        Observer.Expect('l25', 'NR r=|H1|0 x=||0');
        Observer.Expect('l26', 'AG r=|H1|0 x=|H1|0');
        Observer.Expect('l27', 'VN r=|H2|0 x=||0');
        Observer.Expect('l28', 'NR r=|H2|0 x=||0');
        Observer.Expect('l29', 'AG r=|H2|0 x=|H2|0');
        Observer.Expect('l30', 'NR r=|H2|0 x=||0');
        Observer.Expect('l31', 'AG r=|H2|0 x=|H2|0');
        Observer.Expect('l32', 'VN r=|H2|0 x=||0');
        Observer.Expect('l33', 'NR r=|H2|0 x=||0');
        Observer.Expect('l34', 'AG r=|H2|0 x=|H2|0');
        Observer.Expect('l35', 'VN r=|H3|0 x=||0');
        Observer.Expect('l36', 'NR r=|H3|0 x=||0');
        Observer.Expect('l37', 'AG r=|H3|0 x=|H3|0');
        Observer.Expect('l38', 'NR r=|H3|0 x=||0');
        Observer.Expect('l39', 'AG r=|H3|0 x=|H3|0');
        Observer.Expect('l40', 'VN r=|H3|0 x=||0');
        Observer.Expect('l41', 'NR r=|H3|0 x=||0');
        Observer.Expect('l42', 'AG r=|H3|0 x=|H3|0');
        Observer.Expect('l43', '#new');
        Observer.Expect('l44', 'VN r=|H3|0 x=||0');
        Observer.Expect('l45', 'NR r=|H3|0 x=||0');
        Observer.Expect('l46', 'AG r=|H3|0 x=|H3|0');
        Observer.Verify();
    end;

    [Test]
    procedure OneLink_NoLines_Next_Card()
    var
        Host: TestPage "TBL QXT One Card";
    begin
        Initialize(false);
        Host.OpenEdit();
        QxtLog.Step('H2');
        Host.Next();
        QxtLog.Step('H3');
        Host.Next();
        QxtLog.Step('new');
        Host.Lines.New();
        ObserveLog();
        Observer.Expect('l1', 'VN r=|H1|0 x=||0');
        Observer.Expect('l2', 'NR r=|H1|0 x=||0');
        Observer.Expect('l3', 'AG r=|H1|0 x=|H1|0');
        Observer.Expect('l4', 'NR r=|H1|0 x=||0');
        Observer.Expect('l5', 'AG r=|H1|0 x=|H1|0');
        Observer.Expect('l6', 'VN r=|H1|0 x=||0');
        Observer.Expect('l7', 'NR r=|H1|0 x=||0');
        Observer.Expect('l8', 'AG r=|H1|0 x=|H1|0');
        Observer.Expect('l9', '#H2');
        Observer.Expect('l10', 'VN r=|H2|0 x=||0');
        Observer.Expect('l11', 'NR r=|H2|0 x=||0');
        Observer.Expect('l12', 'AG r=|H2|0 x=|H2|0');
        Observer.Expect('l13', 'NR r=|H2|0 x=||0');
        Observer.Expect('l14', 'AG r=|H2|0 x=|H2|0');
        Observer.Expect('l15', 'VN r=|H2|0 x=||0');
        Observer.Expect('l16', 'NR r=|H2|0 x=||0');
        Observer.Expect('l17', 'AG r=|H2|0 x=|H2|0');
        Observer.Expect('l18', '#H3');
        Observer.Expect('l19', 'VN r=|H3|0 x=||0');
        Observer.Expect('l20', 'NR r=|H3|0 x=||0');
        Observer.Expect('l21', 'AG r=|H3|0 x=|H3|0');
        Observer.Expect('l22', 'NR r=|H3|0 x=||0');
        Observer.Expect('l23', 'AG r=|H3|0 x=|H3|0');
        Observer.Expect('l24', 'VN r=|H3|0 x=||0');
        Observer.Expect('l25', 'NR r=|H3|0 x=||0');
        Observer.Expect('l26', 'AG r=|H3|0 x=|H3|0');
        Observer.Expect('l27', '#new');
        Observer.Expect('l28', 'VN r=|H3|0 x=||0');
        Observer.Expect('l29', 'NR r=|H3|0 x=||0');
        Observer.Expect('l30', 'AG r=|H3|0 x=|H3|0');
        Observer.Verify();
    end;

    [Test]
    procedure OneLink_NoLines_Next_Doc()
    var
        Host: TestPage "TBL QXT One Doc";
    begin
        Initialize(false);
        Host.OpenEdit();
        QxtLog.Step('H2');
        Host.Next();
        QxtLog.Step('H3');
        Host.Next();
        QxtLog.Step('new');
        Host.Lines.New();
        ObserveLog();
        Observer.Expect('l1', 'VN r=|H1|0 x=||0');
        Observer.Expect('l2', 'NR r=|H1|0 x=||0');
        Observer.Expect('l3', 'AG r=|H1|0 x=|H1|0');
        Observer.Expect('l4', 'NR r=|H1|0 x=||0');
        Observer.Expect('l5', 'AG r=|H1|0 x=|H1|0');
        Observer.Expect('l6', 'VN r=|H1|0 x=||0');
        Observer.Expect('l7', 'NR r=|H1|0 x=||0');
        Observer.Expect('l8', 'AG r=|H1|0 x=|H1|0');
        Observer.Expect('l9', '#H2');
        Observer.Expect('l10', 'VN r=|H2|0 x=||0');
        Observer.Expect('l11', 'NR r=|H2|0 x=||0');
        Observer.Expect('l12', 'AG r=|H2|0 x=|H2|0');
        Observer.Expect('l13', 'NR r=|H2|0 x=||0');
        Observer.Expect('l14', 'AG r=|H2|0 x=|H2|0');
        Observer.Expect('l15', 'VN r=|H2|0 x=||0');
        Observer.Expect('l16', 'NR r=|H2|0 x=||0');
        Observer.Expect('l17', 'AG r=|H2|0 x=|H2|0');
        Observer.Expect('l18', '#H3');
        Observer.Expect('l19', 'VN r=|H3|0 x=||0');
        Observer.Expect('l20', 'NR r=|H3|0 x=||0');
        Observer.Expect('l21', 'AG r=|H3|0 x=|H3|0');
        Observer.Expect('l22', 'NR r=|H3|0 x=||0');
        Observer.Expect('l23', 'AG r=|H3|0 x=|H3|0');
        Observer.Expect('l24', 'VN r=|H3|0 x=||0');
        Observer.Expect('l25', 'NR r=|H3|0 x=||0');
        Observer.Expect('l26', 'AG r=|H3|0 x=|H3|0');
        Observer.Expect('l27', '#new');
        Observer.Expect('l28', 'VN r=|H3|0 x=||0');
        Observer.Expect('l29', 'NR r=|H3|0 x=||0');
        Observer.Expect('l30', 'AG r=|H3|0 x=|H3|0');
        Observer.Verify();
    end;

    [Test]
    procedure OneLink_LineOnFirst_GoToKey_Card()
    var
        Host: TestPage "TBL QXT One Card";
    begin
        Initialize(true);
        Host.OpenEdit();
        QxtLog.Step('H2');
        Host.GoToKey('H2');
        QxtLog.Step('H3');
        Host.GoToKey('H3');
        QxtLog.Step('new');
        Host.Lines.New();
        ObserveLog();
        Observer.Expect('l1', 'AG r=T1|H1|10000 x=|H1|0');
        Observer.Expect('l2', '#H2');
        Observer.Expect('l3', 'VN r=|H2|0 x=T1|H1|10000');
        Observer.Expect('l4', 'NR r=|H2|0 x=T1|H1|10000');
        Observer.Expect('l5', 'AG r=|H2|0 x=|H2|0');
        Observer.Expect('l6', 'NR r=|H2|0 x=||0');
        Observer.Expect('l7', 'AG r=|H2|0 x=|H2|0');
        Observer.Expect('l8', 'VN r=|H2|0 x=T1|H1|10000');
        Observer.Expect('l9', 'NR r=|H2|0 x=T1|H1|10000');
        Observer.Expect('l10', 'AG r=|H2|0 x=|H2|0');
        Observer.Expect('l11', '#H3');
        Observer.Expect('l12', 'AG r=T1|H1|10000 x=T1|H1|10000');
        Observer.Expect('l13', 'VN r=|H2|0 x=T1|H1|10000');
        Observer.Expect('l14', 'NR r=|H2|0 x=T1|H1|10000');
        Observer.Expect('l15', 'AG r=|H2|0 x=|H2|0');
        Observer.Expect('l16', 'NR r=|H2|0 x=||0');
        Observer.Expect('l17', 'AG r=|H2|0 x=|H2|0');
        Observer.Expect('l18', 'VN r=|H2|0 x=T1|H1|10000');
        Observer.Expect('l19', 'NR r=|H2|0 x=T1|H1|10000');
        Observer.Expect('l20', 'AG r=|H2|0 x=|H2|0');
        Observer.Expect('l21', 'VN r=|H3|0 x=T1|H1|10000');
        Observer.Expect('l22', 'NR r=|H3|0 x=T1|H1|10000');
        Observer.Expect('l23', 'AG r=|H3|0 x=|H3|0');
        Observer.Expect('l24', 'NR r=|H3|0 x=||0');
        Observer.Expect('l25', 'AG r=|H3|0 x=|H3|0');
        Observer.Expect('l26', 'VN r=|H3|0 x=T1|H1|10000');
        Observer.Expect('l27', 'NR r=|H3|0 x=T1|H1|10000');
        Observer.Expect('l28', 'AG r=|H3|0 x=|H3|0');
        Observer.Expect('l29', '#new');
        Observer.Expect('l30', 'VN r=|H3|0 x=T1|H1|10000');
        Observer.Expect('l31', 'NR r=|H3|0 x=T1|H1|10000');
        Observer.Expect('l32', 'AG r=|H3|0 x=|H3|0');
        Observer.Verify();
    end;

    [Test]
    procedure OneLink_LineOnFirst_GoToKey_Doc()
    var
        Host: TestPage "TBL QXT One Doc";
    begin
        Initialize(true);
        Host.OpenEdit();
        QxtLog.Step('H2');
        Host.GoToKey('H2');
        QxtLog.Step('H3');
        Host.GoToKey('H3');
        QxtLog.Step('new');
        Host.Lines.New();
        ObserveLog();
        Observer.Expect('l1', 'AG r=T1|H1|10000 x=|H1|0');
        Observer.Expect('l2', '#H2');
        Observer.Expect('l3', 'VN r=|H2|0 x=T1|H1|10000');
        Observer.Expect('l4', 'NR r=|H2|0 x=T1|H1|10000');
        Observer.Expect('l5', 'AG r=|H2|0 x=|H2|0');
        Observer.Expect('l6', 'NR r=|H2|0 x=||0');
        Observer.Expect('l7', 'AG r=|H2|0 x=|H2|0');
        Observer.Expect('l8', 'VN r=|H2|0 x=T1|H1|10000');
        Observer.Expect('l9', 'NR r=|H2|0 x=T1|H1|10000');
        Observer.Expect('l10', 'AG r=|H2|0 x=|H2|0');
        Observer.Expect('l11', '#H3');
        Observer.Expect('l12', 'AG r=T1|H1|10000 x=T1|H1|10000');
        Observer.Expect('l13', 'VN r=|H2|0 x=T1|H1|10000');
        Observer.Expect('l14', 'NR r=|H2|0 x=T1|H1|10000');
        Observer.Expect('l15', 'AG r=|H2|0 x=|H2|0');
        Observer.Expect('l16', 'NR r=|H2|0 x=||0');
        Observer.Expect('l17', 'AG r=|H2|0 x=|H2|0');
        Observer.Expect('l18', 'VN r=|H2|0 x=T1|H1|10000');
        Observer.Expect('l19', 'NR r=|H2|0 x=T1|H1|10000');
        Observer.Expect('l20', 'AG r=|H2|0 x=|H2|0');
        Observer.Expect('l21', 'VN r=|H3|0 x=T1|H1|10000');
        Observer.Expect('l22', 'NR r=|H3|0 x=T1|H1|10000');
        Observer.Expect('l23', 'AG r=|H3|0 x=|H3|0');
        Observer.Expect('l24', 'NR r=|H3|0 x=||0');
        Observer.Expect('l25', 'AG r=|H3|0 x=|H3|0');
        Observer.Expect('l26', 'VN r=|H3|0 x=T1|H1|10000');
        Observer.Expect('l27', 'NR r=|H3|0 x=T1|H1|10000');
        Observer.Expect('l28', 'AG r=|H3|0 x=|H3|0');
        Observer.Expect('l29', '#new');
        Observer.Expect('l30', 'VN r=|H3|0 x=T1|H1|10000');
        Observer.Expect('l31', 'NR r=|H3|0 x=T1|H1|10000');
        Observer.Expect('l32', 'AG r=|H3|0 x=|H3|0');
        Observer.Verify();
    end;

    [Test]
    procedure OneLink_LineOnFirst_Next_Card()
    var
        Host: TestPage "TBL QXT One Card";
    begin
        Initialize(true);
        Host.OpenEdit();
        QxtLog.Step('H2');
        Host.Next();
        QxtLog.Step('H3');
        Host.Next();
        QxtLog.Step('new');
        Host.Lines.New();
        ObserveLog();
        Observer.Expect('l1', 'AG r=T1|H1|10000 x=|H1|0');
        Observer.Expect('l2', '#H2');
        Observer.Expect('l3', 'VN r=|H2|0 x=T1|H1|10000');
        Observer.Expect('l4', 'NR r=|H2|0 x=T1|H1|10000');
        Observer.Expect('l5', 'AG r=|H2|0 x=|H2|0');
        Observer.Expect('l6', 'NR r=|H2|0 x=||0');
        Observer.Expect('l7', 'AG r=|H2|0 x=|H2|0');
        Observer.Expect('l8', 'VN r=|H2|0 x=T1|H1|10000');
        Observer.Expect('l9', 'NR r=|H2|0 x=T1|H1|10000');
        Observer.Expect('l10', 'AG r=|H2|0 x=|H2|0');
        Observer.Expect('l11', '#H3');
        Observer.Expect('l12', 'VN r=|H3|0 x=T1|H1|10000');
        Observer.Expect('l13', 'NR r=|H3|0 x=T1|H1|10000');
        Observer.Expect('l14', 'AG r=|H3|0 x=|H3|0');
        Observer.Expect('l15', 'NR r=|H3|0 x=||0');
        Observer.Expect('l16', 'AG r=|H3|0 x=|H3|0');
        Observer.Expect('l17', 'VN r=|H3|0 x=T1|H1|10000');
        Observer.Expect('l18', 'NR r=|H3|0 x=T1|H1|10000');
        Observer.Expect('l19', 'AG r=|H3|0 x=|H3|0');
        Observer.Expect('l20', '#new');
        Observer.Expect('l21', 'VN r=|H3|0 x=T1|H1|10000');
        Observer.Expect('l22', 'NR r=|H3|0 x=T1|H1|10000');
        Observer.Expect('l23', 'AG r=|H3|0 x=|H3|0');
        Observer.Verify();
    end;

    [Test]
    procedure OneLink_LineOnFirst_Next_Doc()
    var
        Host: TestPage "TBL QXT One Doc";
    begin
        Initialize(true);
        Host.OpenEdit();
        QxtLog.Step('H2');
        Host.Next();
        QxtLog.Step('H3');
        Host.Next();
        QxtLog.Step('new');
        Host.Lines.New();
        ObserveLog();
        Observer.Expect('l1', 'AG r=T1|H1|10000 x=|H1|0');
        Observer.Expect('l2', '#H2');
        Observer.Expect('l3', 'VN r=|H2|0 x=T1|H1|10000');
        Observer.Expect('l4', 'NR r=|H2|0 x=T1|H1|10000');
        Observer.Expect('l5', 'AG r=|H2|0 x=|H2|0');
        Observer.Expect('l6', 'NR r=|H2|0 x=||0');
        Observer.Expect('l7', 'AG r=|H2|0 x=|H2|0');
        Observer.Expect('l8', 'VN r=|H2|0 x=T1|H1|10000');
        Observer.Expect('l9', 'NR r=|H2|0 x=T1|H1|10000');
        Observer.Expect('l10', 'AG r=|H2|0 x=|H2|0');
        Observer.Expect('l11', '#H3');
        Observer.Expect('l12', 'VN r=|H3|0 x=T1|H1|10000');
        Observer.Expect('l13', 'NR r=|H3|0 x=T1|H1|10000');
        Observer.Expect('l14', 'AG r=|H3|0 x=|H3|0');
        Observer.Expect('l15', 'NR r=|H3|0 x=||0');
        Observer.Expect('l16', 'AG r=|H3|0 x=|H3|0');
        Observer.Expect('l17', 'VN r=|H3|0 x=T1|H1|10000');
        Observer.Expect('l18', 'NR r=|H3|0 x=T1|H1|10000');
        Observer.Expect('l19', 'AG r=|H3|0 x=|H3|0');
        Observer.Expect('l20', '#new');
        Observer.Expect('l21', 'VN r=|H3|0 x=T1|H1|10000');
        Observer.Expect('l22', 'NR r=|H3|0 x=T1|H1|10000');
        Observer.Expect('l23', 'AG r=|H3|0 x=|H3|0');
        Observer.Verify();
    end;

    local procedure Initialize(LineOnFirst: Boolean)
    var
        Head: Record "TBL QXT Head";
        QxtLine: Record "TBL QXT Line";
        No: Integer;
    begin
        Clear(Observer);
        QxtLine.DeleteAll(false);
        Head.DeleteAll(false);
        for No := 1 to 3 do begin
            Head.Code := 'H' + Format(No);
            Head.Type := 'T' + Format(No);
            Head.Insert(false);
        end;
        if LineOnFirst then begin
            QxtLine."Doc No." := 'H1';
            QxtLine."Doc Type" := 'T1';
            QxtLine."Line No." := 10000;
            QxtLine.Descr := 'A';
            QxtLine.Insert(false);
        end;
        QxtLog.Reset();
    end;

    local procedure ObserveLog()
    var
        No: Integer;
    begin
        for No := 1 to QxtLog.Count() do
            Observer.Observe('l' + Format(No), QxtLog.Line(No));
    end;
}
