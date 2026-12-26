// The cells of corpus PR 2803, codeunit "TBL QXL Tests" (issue 6924), that the change answers like BC, objects and expected values unchanged.
// Land_*: First(), Next() or Last() on a part that shows no row (or one line on the first host row), right after OpenEdit, after GoToKey or after Next on
// the host, Card and Document hosts, one link field. Three_*: three link fields. Probe Observer is the corpus support app's.
// Not copied (they differ from BC): 6 *_GoToKey_Card and 12 Blank_* (issue 11850), 12 Nest_* (issue 11928), 4 Land_{Last,Next}_LineOnFirst_Open_*.

codeunit 79757 "TBL QXL Log"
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

    procedure Add(Tag: Text; Now: Record "TBL QXL Line"; Before: Record "TBL QXL Line")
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

    local procedure Row(QxlLine: Record "TBL QXL Line"): Text
    begin
        exit(QxlLine."Doc Type" + '|' + QxlLine."Sub No." + '|' + QxlLine."Doc No." + '|' + Format(QxlLine."Line No.", 0, 9) + '|' + QxlLine.Descr);
    end;
}

table 79751 "TBL QXL Head"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Code; Code[10]) { }
        field(2; Type; Code[10]) { }
        field(3; "Sub Code"; Code[10]) { }
    }

    keys
    {
        key(PK; Code) { Clustered = true; }
    }
}

table 79752 "TBL QXL Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Doc Type"; Code[10])
        {
            trigger OnValidate()
            begin
                QxlLog.Add('VT', Rec, xRec);
            end;
        }
        field(2; "Sub No."; Code[10])
        {
            trigger OnValidate()
            begin
                QxlLog.Add('VS', Rec, xRec);
            end;
        }
        field(3; "Doc No."; Code[10])
        {
            trigger OnValidate()
            begin
                QxlLog.Add('VN', Rec, xRec);
            end;
        }
        field(4; "Line No."; Integer) { }
        field(5; Descr; Text[30])
        {
            trigger OnValidate()
            begin
                QxlLog.Add('VD', Rec, xRec);
            end;
        }
    }

    keys
    {
        key(PK; "Doc Type", "Sub No.", "Doc No.", "Line No.") { Clustered = true; }
    }

    var
        QxlLog: Codeunit "TBL QXL Log";
}

page 79750 "TBL QXL Lines"
{
    PageType = ListPart;
    SourceTable = "TBL QXL Line";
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
        QxlLog.Add('NR', Rec, xRec);
    end;

    trigger OnAfterGetCurrRecord()
    begin
        QxlLog.Add('AG', Rec, xRec);
    end;

    var
        QxlLog: Codeunit "TBL QXL Log";
}

page 79751 "TBL QXL One Card"
{
    PageType = Card;
    SourceTable = "TBL QXL Head";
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
            part(Lines; "TBL QXL Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field(Code);
            }
        }
    }
}

page 79752 "TBL QXL One Doc"
{
    PageType = Document;
    SourceTable = "TBL QXL Head";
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
            part(Lines; "TBL QXL Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field(Code);
            }
        }
    }
}

page 79755 "TBL QXL Three Card"
{
    PageType = Card;
    SourceTable = "TBL QXL Head";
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
            part(Lines; "TBL QXL Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Doc Type" = field(Type), "Sub No." = field("Sub Code"), "Doc No." = field(Code);
            }
        }
    }
}

page 79756 "TBL QXL Three Doc"
{
    PageType = Document;
    SourceTable = "TBL QXL Head";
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
            part(Lines; "TBL QXL Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Doc Type" = field(Type), "Sub No." = field("Sub Code"), "Doc No." = field(Code);
            }
        }
    }
}

codeunit 79758 "TBL QXL Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        QxlLog: Codeunit "TBL QXL Log";
        Observer: Codeunit "Probe Observer";

    [Test]
    procedure Land_Last_NoLines_Open_Card()
    var
        Host: TestPage "TBL QXL One Card";
    begin
        Initialize(false);
        Host.OpenEdit();
        QxlLog.Step('last');
        QxlLog.Step('ret=' + Format(Host.Lines.Last(), 0, 9));
        ObserveLog();
        Observer.Expect('l1', 'VN r=||H1|0| x=|||0|');
        Observer.Expect('l2', 'NR r=||H1|0| x=|||0|');
        Observer.Expect('l3', 'AG r=||H1|0| x=||H1|0|');
        Observer.Expect('l4', 'NR r=||H1|0| x=|||0|');
        Observer.Expect('l5', 'AG r=||H1|0| x=||H1|0|');
        Observer.Expect('l6', 'VN r=||H1|0| x=|||0|');
        Observer.Expect('l7', 'NR r=||H1|0| x=|||0|');
        Observer.Expect('l8', 'AG r=||H1|0| x=||H1|0|');
        Observer.Expect('l9', '#last');
        Observer.Expect('l10', 'VN r=||H1|0| x=|||0|');
        Observer.Expect('l11', 'NR r=||H1|0| x=|||0|');
        Observer.Expect('l12', 'AG r=||H1|0| x=||H1|0|');
        Observer.Expect('l13', 'VN r=||H1|0| x=|||0|');
        Observer.Expect('l14', 'NR r=||H1|0| x=|||0|');
        Observer.Expect('l15', 'AG r=||H1|0| x=||H1|0|');
        Observer.Expect('l16', '#ret=false');
        Observer.Verify();
    end;

    [Test]
    procedure Land_Last_NoLines_Open_Doc()
    var
        Host: TestPage "TBL QXL One Doc";
    begin
        Initialize(false);
        Host.OpenEdit();
        QxlLog.Step('last');
        QxlLog.Step('ret=' + Format(Host.Lines.Last(), 0, 9));
        ObserveLog();
        Observer.Expect('l1', 'VN r=||H1|0| x=|||0|');
        Observer.Expect('l2', 'NR r=||H1|0| x=|||0|');
        Observer.Expect('l3', 'AG r=||H1|0| x=||H1|0|');
        Observer.Expect('l4', 'NR r=||H1|0| x=|||0|');
        Observer.Expect('l5', 'AG r=||H1|0| x=||H1|0|');
        Observer.Expect('l6', 'VN r=||H1|0| x=|||0|');
        Observer.Expect('l7', 'NR r=||H1|0| x=|||0|');
        Observer.Expect('l8', 'AG r=||H1|0| x=||H1|0|');
        Observer.Expect('l9', '#last');
        Observer.Expect('l10', 'VN r=||H1|0| x=|||0|');
        Observer.Expect('l11', 'NR r=||H1|0| x=|||0|');
        Observer.Expect('l12', 'AG r=||H1|0| x=||H1|0|');
        Observer.Expect('l13', 'VN r=||H1|0| x=|||0|');
        Observer.Expect('l14', 'NR r=||H1|0| x=|||0|');
        Observer.Expect('l15', 'AG r=||H1|0| x=||H1|0|');
        Observer.Expect('l16', '#ret=false');
        Observer.Verify();
    end;

    [Test]
    procedure Land_Last_NoLines_GoToKey_Doc()
    var
        Host: TestPage "TBL QXL One Doc";
    begin
        Initialize(false);
        Host.OpenEdit();
        QxlLog.Step('H2');
        Host.GoToKey('H2');
        QxlLog.Step('H3');
        Host.GoToKey('H3');
        QxlLog.Step('last');
        QxlLog.Step('ret=' + Format(Host.Lines.Last(), 0, 9));
        ObserveLog();
        Observer.Expect('l1', 'VN r=||H1|0| x=|||0|');
        Observer.Expect('l2', 'NR r=||H1|0| x=|||0|');
        Observer.Expect('l3', 'AG r=||H1|0| x=||H1|0|');
        Observer.Expect('l4', 'NR r=||H1|0| x=|||0|');
        Observer.Expect('l5', 'AG r=||H1|0| x=||H1|0|');
        Observer.Expect('l6', 'VN r=||H1|0| x=|||0|');
        Observer.Expect('l7', 'NR r=||H1|0| x=|||0|');
        Observer.Expect('l8', 'AG r=||H1|0| x=||H1|0|');
        Observer.Expect('l9', '#H2');
        Observer.Expect('l10', 'VN r=||H2|0| x=|||0|');
        Observer.Expect('l11', 'NR r=||H2|0| x=|||0|');
        Observer.Expect('l12', 'AG r=||H2|0| x=||H2|0|');
        Observer.Expect('l13', 'NR r=||H2|0| x=|||0|');
        Observer.Expect('l14', 'AG r=||H2|0| x=||H2|0|');
        Observer.Expect('l15', 'VN r=||H2|0| x=|||0|');
        Observer.Expect('l16', 'NR r=||H2|0| x=|||0|');
        Observer.Expect('l17', 'AG r=||H2|0| x=||H2|0|');
        Observer.Expect('l18', '#H3');
        Observer.Expect('l19', 'VN r=||H1|0| x=|||0|');
        Observer.Expect('l20', 'NR r=||H1|0| x=|||0|');
        Observer.Expect('l21', 'AG r=||H1|0| x=||H1|0|');
        Observer.Expect('l22', 'NR r=||H1|0| x=|||0|');
        Observer.Expect('l23', 'AG r=||H1|0| x=||H1|0|');
        Observer.Expect('l24', 'VN r=||H1|0| x=|||0|');
        Observer.Expect('l25', 'NR r=||H1|0| x=|||0|');
        Observer.Expect('l26', 'AG r=||H1|0| x=||H1|0|');
        Observer.Expect('l27', 'VN r=||H2|0| x=|||0|');
        Observer.Expect('l28', 'NR r=||H2|0| x=|||0|');
        Observer.Expect('l29', 'AG r=||H2|0| x=||H2|0|');
        Observer.Expect('l30', 'NR r=||H2|0| x=|||0|');
        Observer.Expect('l31', 'AG r=||H2|0| x=||H2|0|');
        Observer.Expect('l32', 'VN r=||H2|0| x=|||0|');
        Observer.Expect('l33', 'NR r=||H2|0| x=|||0|');
        Observer.Expect('l34', 'AG r=||H2|0| x=||H2|0|');
        Observer.Expect('l35', 'VN r=||H3|0| x=|||0|');
        Observer.Expect('l36', 'NR r=||H3|0| x=|||0|');
        Observer.Expect('l37', 'AG r=||H3|0| x=||H3|0|');
        Observer.Expect('l38', 'NR r=||H3|0| x=|||0|');
        Observer.Expect('l39', 'AG r=||H3|0| x=||H3|0|');
        Observer.Expect('l40', 'VN r=||H3|0| x=|||0|');
        Observer.Expect('l41', 'NR r=||H3|0| x=|||0|');
        Observer.Expect('l42', 'AG r=||H3|0| x=||H3|0|');
        Observer.Expect('l43', '#last');
        Observer.Expect('l44', 'VN r=||H3|0| x=|||0|');
        Observer.Expect('l45', 'NR r=||H3|0| x=|||0|');
        Observer.Expect('l46', 'AG r=||H3|0| x=||H3|0|');
        Observer.Expect('l47', 'VN r=||H3|0| x=|||0|');
        Observer.Expect('l48', 'NR r=||H3|0| x=|||0|');
        Observer.Expect('l49', 'AG r=||H3|0| x=||H3|0|');
        Observer.Expect('l50', '#ret=false');
        Observer.Verify();
    end;

    [Test]
    procedure Land_Last_NoLines_Next_Card()
    var
        Host: TestPage "TBL QXL One Card";
    begin
        Initialize(false);
        Host.OpenEdit();
        QxlLog.Step('H2');
        Host.Next();
        QxlLog.Step('H3');
        Host.Next();
        QxlLog.Step('last');
        QxlLog.Step('ret=' + Format(Host.Lines.Last(), 0, 9));
        ObserveLog();
        Observer.Expect('l1', 'VN r=||H1|0| x=|||0|');
        Observer.Expect('l2', 'NR r=||H1|0| x=|||0|');
        Observer.Expect('l3', 'AG r=||H1|0| x=||H1|0|');
        Observer.Expect('l4', 'NR r=||H1|0| x=|||0|');
        Observer.Expect('l5', 'AG r=||H1|0| x=||H1|0|');
        Observer.Expect('l6', 'VN r=||H1|0| x=|||0|');
        Observer.Expect('l7', 'NR r=||H1|0| x=|||0|');
        Observer.Expect('l8', 'AG r=||H1|0| x=||H1|0|');
        Observer.Expect('l9', '#H2');
        Observer.Expect('l10', 'VN r=||H2|0| x=|||0|');
        Observer.Expect('l11', 'NR r=||H2|0| x=|||0|');
        Observer.Expect('l12', 'AG r=||H2|0| x=||H2|0|');
        Observer.Expect('l13', 'NR r=||H2|0| x=|||0|');
        Observer.Expect('l14', 'AG r=||H2|0| x=||H2|0|');
        Observer.Expect('l15', 'VN r=||H2|0| x=|||0|');
        Observer.Expect('l16', 'NR r=||H2|0| x=|||0|');
        Observer.Expect('l17', 'AG r=||H2|0| x=||H2|0|');
        Observer.Expect('l18', '#H3');
        Observer.Expect('l19', 'VN r=||H3|0| x=|||0|');
        Observer.Expect('l20', 'NR r=||H3|0| x=|||0|');
        Observer.Expect('l21', 'AG r=||H3|0| x=||H3|0|');
        Observer.Expect('l22', 'NR r=||H3|0| x=|||0|');
        Observer.Expect('l23', 'AG r=||H3|0| x=||H3|0|');
        Observer.Expect('l24', 'VN r=||H3|0| x=|||0|');
        Observer.Expect('l25', 'NR r=||H3|0| x=|||0|');
        Observer.Expect('l26', 'AG r=||H3|0| x=||H3|0|');
        Observer.Expect('l27', '#last');
        Observer.Expect('l28', 'VN r=||H3|0| x=|||0|');
        Observer.Expect('l29', 'NR r=||H3|0| x=|||0|');
        Observer.Expect('l30', 'AG r=||H3|0| x=||H3|0|');
        Observer.Expect('l31', 'VN r=||H3|0| x=|||0|');
        Observer.Expect('l32', 'NR r=||H3|0| x=|||0|');
        Observer.Expect('l33', 'AG r=||H3|0| x=||H3|0|');
        Observer.Expect('l34', '#ret=false');
        Observer.Verify();
    end;

    [Test]
    procedure Land_Last_NoLines_Next_Doc()
    var
        Host: TestPage "TBL QXL One Doc";
    begin
        Initialize(false);
        Host.OpenEdit();
        QxlLog.Step('H2');
        Host.Next();
        QxlLog.Step('H3');
        Host.Next();
        QxlLog.Step('last');
        QxlLog.Step('ret=' + Format(Host.Lines.Last(), 0, 9));
        ObserveLog();
        Observer.Expect('l1', 'VN r=||H1|0| x=|||0|');
        Observer.Expect('l2', 'NR r=||H1|0| x=|||0|');
        Observer.Expect('l3', 'AG r=||H1|0| x=||H1|0|');
        Observer.Expect('l4', 'NR r=||H1|0| x=|||0|');
        Observer.Expect('l5', 'AG r=||H1|0| x=||H1|0|');
        Observer.Expect('l6', 'VN r=||H1|0| x=|||0|');
        Observer.Expect('l7', 'NR r=||H1|0| x=|||0|');
        Observer.Expect('l8', 'AG r=||H1|0| x=||H1|0|');
        Observer.Expect('l9', '#H2');
        Observer.Expect('l10', 'VN r=||H2|0| x=|||0|');
        Observer.Expect('l11', 'NR r=||H2|0| x=|||0|');
        Observer.Expect('l12', 'AG r=||H2|0| x=||H2|0|');
        Observer.Expect('l13', 'NR r=||H2|0| x=|||0|');
        Observer.Expect('l14', 'AG r=||H2|0| x=||H2|0|');
        Observer.Expect('l15', 'VN r=||H2|0| x=|||0|');
        Observer.Expect('l16', 'NR r=||H2|0| x=|||0|');
        Observer.Expect('l17', 'AG r=||H2|0| x=||H2|0|');
        Observer.Expect('l18', '#H3');
        Observer.Expect('l19', 'VN r=||H3|0| x=|||0|');
        Observer.Expect('l20', 'NR r=||H3|0| x=|||0|');
        Observer.Expect('l21', 'AG r=||H3|0| x=||H3|0|');
        Observer.Expect('l22', 'NR r=||H3|0| x=|||0|');
        Observer.Expect('l23', 'AG r=||H3|0| x=||H3|0|');
        Observer.Expect('l24', 'VN r=||H3|0| x=|||0|');
        Observer.Expect('l25', 'NR r=||H3|0| x=|||0|');
        Observer.Expect('l26', 'AG r=||H3|0| x=||H3|0|');
        Observer.Expect('l27', '#last');
        Observer.Expect('l28', 'VN r=||H3|0| x=|||0|');
        Observer.Expect('l29', 'NR r=||H3|0| x=|||0|');
        Observer.Expect('l30', 'AG r=||H3|0| x=||H3|0|');
        Observer.Expect('l31', 'VN r=||H3|0| x=|||0|');
        Observer.Expect('l32', 'NR r=||H3|0| x=|||0|');
        Observer.Expect('l33', 'AG r=||H3|0| x=||H3|0|');
        Observer.Expect('l34', '#ret=false');
        Observer.Verify();
    end;

    [Test]
    procedure Land_Last_LineOnFirst_GoToKey_Doc()
    var
        Host: TestPage "TBL QXL One Doc";
    begin
        Initialize(true);
        Host.OpenEdit();
        QxlLog.Step('H2');
        Host.GoToKey('H2');
        QxlLog.Step('H3');
        Host.GoToKey('H3');
        QxlLog.Step('last');
        QxlLog.Step('ret=' + Format(Host.Lines.Last(), 0, 9));
        ObserveLog();
        Observer.Expect('l1', 'AG r=T1|S1|H1|10000|A x=||H1|0|');
        Observer.Expect('l2', '#H2');
        Observer.Expect('l3', 'VN r=||H2|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l4', 'NR r=||H2|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l5', 'AG r=||H2|0| x=||H2|0|');
        Observer.Expect('l6', 'NR r=||H2|0| x=|||0|');
        Observer.Expect('l7', 'AG r=||H2|0| x=||H2|0|');
        Observer.Expect('l8', 'VN r=||H2|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l9', 'NR r=||H2|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l10', 'AG r=||H2|0| x=||H2|0|');
        Observer.Expect('l11', '#H3');
        Observer.Expect('l12', 'AG r=T1|S1|H1|10000|A x=T1|S1|H1|10000|A');
        Observer.Expect('l13', 'VN r=||H2|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l14', 'NR r=||H2|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l15', 'AG r=||H2|0| x=||H2|0|');
        Observer.Expect('l16', 'NR r=||H2|0| x=|||0|');
        Observer.Expect('l17', 'AG r=||H2|0| x=||H2|0|');
        Observer.Expect('l18', 'VN r=||H2|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l19', 'NR r=||H2|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l20', 'AG r=||H2|0| x=||H2|0|');
        Observer.Expect('l21', 'VN r=||H3|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l22', 'NR r=||H3|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l23', 'AG r=||H3|0| x=||H3|0|');
        Observer.Expect('l24', 'NR r=||H3|0| x=|||0|');
        Observer.Expect('l25', 'AG r=||H3|0| x=||H3|0|');
        Observer.Expect('l26', 'VN r=||H3|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l27', 'NR r=||H3|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l28', 'AG r=||H3|0| x=||H3|0|');
        Observer.Expect('l29', '#last');
        Observer.Expect('l30', 'VN r=||H3|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l31', 'NR r=||H3|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l32', 'AG r=||H3|0| x=||H3|0|');
        Observer.Expect('l33', 'VN r=||H3|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l34', 'NR r=||H3|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l35', 'AG r=||H3|0| x=||H3|0|');
        Observer.Expect('l36', '#ret=false');
        Observer.Verify();
    end;

    [Test]
    procedure Land_Last_LineOnFirst_Next_Card()
    var
        Host: TestPage "TBL QXL One Card";
    begin
        Initialize(true);
        Host.OpenEdit();
        QxlLog.Step('H2');
        Host.Next();
        QxlLog.Step('H3');
        Host.Next();
        QxlLog.Step('last');
        QxlLog.Step('ret=' + Format(Host.Lines.Last(), 0, 9));
        ObserveLog();
        Observer.Expect('l1', 'AG r=T1|S1|H1|10000|A x=||H1|0|');
        Observer.Expect('l2', '#H2');
        Observer.Expect('l3', 'VN r=||H2|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l4', 'NR r=||H2|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l5', 'AG r=||H2|0| x=||H2|0|');
        Observer.Expect('l6', 'NR r=||H2|0| x=|||0|');
        Observer.Expect('l7', 'AG r=||H2|0| x=||H2|0|');
        Observer.Expect('l8', 'VN r=||H2|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l9', 'NR r=||H2|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l10', 'AG r=||H2|0| x=||H2|0|');
        Observer.Expect('l11', '#H3');
        Observer.Expect('l12', 'VN r=||H3|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l13', 'NR r=||H3|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l14', 'AG r=||H3|0| x=||H3|0|');
        Observer.Expect('l15', 'NR r=||H3|0| x=|||0|');
        Observer.Expect('l16', 'AG r=||H3|0| x=||H3|0|');
        Observer.Expect('l17', 'VN r=||H3|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l18', 'NR r=||H3|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l19', 'AG r=||H3|0| x=||H3|0|');
        Observer.Expect('l20', '#last');
        Observer.Expect('l21', 'VN r=||H3|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l22', 'NR r=||H3|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l23', 'AG r=||H3|0| x=||H3|0|');
        Observer.Expect('l24', 'VN r=||H3|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l25', 'NR r=||H3|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l26', 'AG r=||H3|0| x=||H3|0|');
        Observer.Expect('l27', '#ret=false');
        Observer.Verify();
    end;

    [Test]
    procedure Land_Last_LineOnFirst_Next_Doc()
    var
        Host: TestPage "TBL QXL One Doc";
    begin
        Initialize(true);
        Host.OpenEdit();
        QxlLog.Step('H2');
        Host.Next();
        QxlLog.Step('H3');
        Host.Next();
        QxlLog.Step('last');
        QxlLog.Step('ret=' + Format(Host.Lines.Last(), 0, 9));
        ObserveLog();
        Observer.Expect('l1', 'AG r=T1|S1|H1|10000|A x=||H1|0|');
        Observer.Expect('l2', '#H2');
        Observer.Expect('l3', 'VN r=||H2|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l4', 'NR r=||H2|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l5', 'AG r=||H2|0| x=||H2|0|');
        Observer.Expect('l6', 'NR r=||H2|0| x=|||0|');
        Observer.Expect('l7', 'AG r=||H2|0| x=||H2|0|');
        Observer.Expect('l8', 'VN r=||H2|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l9', 'NR r=||H2|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l10', 'AG r=||H2|0| x=||H2|0|');
        Observer.Expect('l11', '#H3');
        Observer.Expect('l12', 'VN r=||H3|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l13', 'NR r=||H3|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l14', 'AG r=||H3|0| x=||H3|0|');
        Observer.Expect('l15', 'NR r=||H3|0| x=|||0|');
        Observer.Expect('l16', 'AG r=||H3|0| x=||H3|0|');
        Observer.Expect('l17', 'VN r=||H3|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l18', 'NR r=||H3|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l19', 'AG r=||H3|0| x=||H3|0|');
        Observer.Expect('l20', '#last');
        Observer.Expect('l21', 'VN r=||H3|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l22', 'NR r=||H3|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l23', 'AG r=||H3|0| x=||H3|0|');
        Observer.Expect('l24', 'VN r=||H3|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l25', 'NR r=||H3|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l26', 'AG r=||H3|0| x=||H3|0|');
        Observer.Expect('l27', '#ret=false');
        Observer.Verify();
    end;

    [Test]
    procedure Land_First_NoLines_Open_Card()
    var
        Host: TestPage "TBL QXL One Card";
    begin
        Initialize(false);
        Host.OpenEdit();
        QxlLog.Step('first');
        QxlLog.Step('ret=' + Format(Host.Lines.First(), 0, 9));
        ObserveLog();
        Observer.Expect('l1', 'VN r=||H1|0| x=|||0|');
        Observer.Expect('l2', 'NR r=||H1|0| x=|||0|');
        Observer.Expect('l3', 'AG r=||H1|0| x=||H1|0|');
        Observer.Expect('l4', 'NR r=||H1|0| x=|||0|');
        Observer.Expect('l5', 'AG r=||H1|0| x=||H1|0|');
        Observer.Expect('l6', 'VN r=||H1|0| x=|||0|');
        Observer.Expect('l7', 'NR r=||H1|0| x=|||0|');
        Observer.Expect('l8', 'AG r=||H1|0| x=||H1|0|');
        Observer.Expect('l9', '#first');
        Observer.Expect('l10', '#ret=false');
        Observer.Verify();
    end;

    [Test]
    procedure Land_First_NoLines_Open_Doc()
    var
        Host: TestPage "TBL QXL One Doc";
    begin
        Initialize(false);
        Host.OpenEdit();
        QxlLog.Step('first');
        QxlLog.Step('ret=' + Format(Host.Lines.First(), 0, 9));
        ObserveLog();
        Observer.Expect('l1', 'VN r=||H1|0| x=|||0|');
        Observer.Expect('l2', 'NR r=||H1|0| x=|||0|');
        Observer.Expect('l3', 'AG r=||H1|0| x=||H1|0|');
        Observer.Expect('l4', 'NR r=||H1|0| x=|||0|');
        Observer.Expect('l5', 'AG r=||H1|0| x=||H1|0|');
        Observer.Expect('l6', 'VN r=||H1|0| x=|||0|');
        Observer.Expect('l7', 'NR r=||H1|0| x=|||0|');
        Observer.Expect('l8', 'AG r=||H1|0| x=||H1|0|');
        Observer.Expect('l9', '#first');
        Observer.Expect('l10', '#ret=false');
        Observer.Verify();
    end;

    [Test]
    procedure Land_First_NoLines_GoToKey_Doc()
    var
        Host: TestPage "TBL QXL One Doc";
    begin
        Initialize(false);
        Host.OpenEdit();
        QxlLog.Step('H2');
        Host.GoToKey('H2');
        QxlLog.Step('H3');
        Host.GoToKey('H3');
        QxlLog.Step('first');
        QxlLog.Step('ret=' + Format(Host.Lines.First(), 0, 9));
        ObserveLog();
        Observer.Expect('l1', 'VN r=||H1|0| x=|||0|');
        Observer.Expect('l2', 'NR r=||H1|0| x=|||0|');
        Observer.Expect('l3', 'AG r=||H1|0| x=||H1|0|');
        Observer.Expect('l4', 'NR r=||H1|0| x=|||0|');
        Observer.Expect('l5', 'AG r=||H1|0| x=||H1|0|');
        Observer.Expect('l6', 'VN r=||H1|0| x=|||0|');
        Observer.Expect('l7', 'NR r=||H1|0| x=|||0|');
        Observer.Expect('l8', 'AG r=||H1|0| x=||H1|0|');
        Observer.Expect('l9', '#H2');
        Observer.Expect('l10', 'VN r=||H2|0| x=|||0|');
        Observer.Expect('l11', 'NR r=||H2|0| x=|||0|');
        Observer.Expect('l12', 'AG r=||H2|0| x=||H2|0|');
        Observer.Expect('l13', 'NR r=||H2|0| x=|||0|');
        Observer.Expect('l14', 'AG r=||H2|0| x=||H2|0|');
        Observer.Expect('l15', 'VN r=||H2|0| x=|||0|');
        Observer.Expect('l16', 'NR r=||H2|0| x=|||0|');
        Observer.Expect('l17', 'AG r=||H2|0| x=||H2|0|');
        Observer.Expect('l18', '#H3');
        Observer.Expect('l19', 'VN r=||H1|0| x=|||0|');
        Observer.Expect('l20', 'NR r=||H1|0| x=|||0|');
        Observer.Expect('l21', 'AG r=||H1|0| x=||H1|0|');
        Observer.Expect('l22', 'NR r=||H1|0| x=|||0|');
        Observer.Expect('l23', 'AG r=||H1|0| x=||H1|0|');
        Observer.Expect('l24', 'VN r=||H1|0| x=|||0|');
        Observer.Expect('l25', 'NR r=||H1|0| x=|||0|');
        Observer.Expect('l26', 'AG r=||H1|0| x=||H1|0|');
        Observer.Expect('l27', 'VN r=||H2|0| x=|||0|');
        Observer.Expect('l28', 'NR r=||H2|0| x=|||0|');
        Observer.Expect('l29', 'AG r=||H2|0| x=||H2|0|');
        Observer.Expect('l30', 'NR r=||H2|0| x=|||0|');
        Observer.Expect('l31', 'AG r=||H2|0| x=||H2|0|');
        Observer.Expect('l32', 'VN r=||H2|0| x=|||0|');
        Observer.Expect('l33', 'NR r=||H2|0| x=|||0|');
        Observer.Expect('l34', 'AG r=||H2|0| x=||H2|0|');
        Observer.Expect('l35', 'VN r=||H3|0| x=|||0|');
        Observer.Expect('l36', 'NR r=||H3|0| x=|||0|');
        Observer.Expect('l37', 'AG r=||H3|0| x=||H3|0|');
        Observer.Expect('l38', 'NR r=||H3|0| x=|||0|');
        Observer.Expect('l39', 'AG r=||H3|0| x=||H3|0|');
        Observer.Expect('l40', 'VN r=||H3|0| x=|||0|');
        Observer.Expect('l41', 'NR r=||H3|0| x=|||0|');
        Observer.Expect('l42', 'AG r=||H3|0| x=||H3|0|');
        Observer.Expect('l43', '#first');
        Observer.Expect('l44', '#ret=false');
        Observer.Verify();
    end;

    [Test]
    procedure Land_First_NoLines_Next_Card()
    var
        Host: TestPage "TBL QXL One Card";
    begin
        Initialize(false);
        Host.OpenEdit();
        QxlLog.Step('H2');
        Host.Next();
        QxlLog.Step('H3');
        Host.Next();
        QxlLog.Step('first');
        QxlLog.Step('ret=' + Format(Host.Lines.First(), 0, 9));
        ObserveLog();
        Observer.Expect('l1', 'VN r=||H1|0| x=|||0|');
        Observer.Expect('l2', 'NR r=||H1|0| x=|||0|');
        Observer.Expect('l3', 'AG r=||H1|0| x=||H1|0|');
        Observer.Expect('l4', 'NR r=||H1|0| x=|||0|');
        Observer.Expect('l5', 'AG r=||H1|0| x=||H1|0|');
        Observer.Expect('l6', 'VN r=||H1|0| x=|||0|');
        Observer.Expect('l7', 'NR r=||H1|0| x=|||0|');
        Observer.Expect('l8', 'AG r=||H1|0| x=||H1|0|');
        Observer.Expect('l9', '#H2');
        Observer.Expect('l10', 'VN r=||H2|0| x=|||0|');
        Observer.Expect('l11', 'NR r=||H2|0| x=|||0|');
        Observer.Expect('l12', 'AG r=||H2|0| x=||H2|0|');
        Observer.Expect('l13', 'NR r=||H2|0| x=|||0|');
        Observer.Expect('l14', 'AG r=||H2|0| x=||H2|0|');
        Observer.Expect('l15', 'VN r=||H2|0| x=|||0|');
        Observer.Expect('l16', 'NR r=||H2|0| x=|||0|');
        Observer.Expect('l17', 'AG r=||H2|0| x=||H2|0|');
        Observer.Expect('l18', '#H3');
        Observer.Expect('l19', 'VN r=||H3|0| x=|||0|');
        Observer.Expect('l20', 'NR r=||H3|0| x=|||0|');
        Observer.Expect('l21', 'AG r=||H3|0| x=||H3|0|');
        Observer.Expect('l22', 'NR r=||H3|0| x=|||0|');
        Observer.Expect('l23', 'AG r=||H3|0| x=||H3|0|');
        Observer.Expect('l24', 'VN r=||H3|0| x=|||0|');
        Observer.Expect('l25', 'NR r=||H3|0| x=|||0|');
        Observer.Expect('l26', 'AG r=||H3|0| x=||H3|0|');
        Observer.Expect('l27', '#first');
        Observer.Expect('l28', '#ret=false');
        Observer.Verify();
    end;

    [Test]
    procedure Land_First_NoLines_Next_Doc()
    var
        Host: TestPage "TBL QXL One Doc";
    begin
        Initialize(false);
        Host.OpenEdit();
        QxlLog.Step('H2');
        Host.Next();
        QxlLog.Step('H3');
        Host.Next();
        QxlLog.Step('first');
        QxlLog.Step('ret=' + Format(Host.Lines.First(), 0, 9));
        ObserveLog();
        Observer.Expect('l1', 'VN r=||H1|0| x=|||0|');
        Observer.Expect('l2', 'NR r=||H1|0| x=|||0|');
        Observer.Expect('l3', 'AG r=||H1|0| x=||H1|0|');
        Observer.Expect('l4', 'NR r=||H1|0| x=|||0|');
        Observer.Expect('l5', 'AG r=||H1|0| x=||H1|0|');
        Observer.Expect('l6', 'VN r=||H1|0| x=|||0|');
        Observer.Expect('l7', 'NR r=||H1|0| x=|||0|');
        Observer.Expect('l8', 'AG r=||H1|0| x=||H1|0|');
        Observer.Expect('l9', '#H2');
        Observer.Expect('l10', 'VN r=||H2|0| x=|||0|');
        Observer.Expect('l11', 'NR r=||H2|0| x=|||0|');
        Observer.Expect('l12', 'AG r=||H2|0| x=||H2|0|');
        Observer.Expect('l13', 'NR r=||H2|0| x=|||0|');
        Observer.Expect('l14', 'AG r=||H2|0| x=||H2|0|');
        Observer.Expect('l15', 'VN r=||H2|0| x=|||0|');
        Observer.Expect('l16', 'NR r=||H2|0| x=|||0|');
        Observer.Expect('l17', 'AG r=||H2|0| x=||H2|0|');
        Observer.Expect('l18', '#H3');
        Observer.Expect('l19', 'VN r=||H3|0| x=|||0|');
        Observer.Expect('l20', 'NR r=||H3|0| x=|||0|');
        Observer.Expect('l21', 'AG r=||H3|0| x=||H3|0|');
        Observer.Expect('l22', 'NR r=||H3|0| x=|||0|');
        Observer.Expect('l23', 'AG r=||H3|0| x=||H3|0|');
        Observer.Expect('l24', 'VN r=||H3|0| x=|||0|');
        Observer.Expect('l25', 'NR r=||H3|0| x=|||0|');
        Observer.Expect('l26', 'AG r=||H3|0| x=||H3|0|');
        Observer.Expect('l27', '#first');
        Observer.Expect('l28', '#ret=false');
        Observer.Verify();
    end;

    [Test]
    procedure Land_First_LineOnFirst_Open_Card()
    var
        Host: TestPage "TBL QXL One Card";
    begin
        Initialize(true);
        Host.OpenEdit();
        QxlLog.Step('first');
        QxlLog.Step('ret=' + Format(Host.Lines.First(), 0, 9));
        ObserveLog();
        Observer.Expect('l1', 'AG r=T1|S1|H1|10000|A x=||H1|0|');
        Observer.Expect('l2', '#first');
        Observer.Expect('l3', '#ret=true');
        Observer.Verify();
    end;

    [Test]
    procedure Land_First_LineOnFirst_Open_Doc()
    var
        Host: TestPage "TBL QXL One Doc";
    begin
        Initialize(true);
        Host.OpenEdit();
        QxlLog.Step('first');
        QxlLog.Step('ret=' + Format(Host.Lines.First(), 0, 9));
        ObserveLog();
        Observer.Expect('l1', 'AG r=T1|S1|H1|10000|A x=||H1|0|');
        Observer.Expect('l2', '#first');
        Observer.Expect('l3', '#ret=true');
        Observer.Verify();
    end;

    [Test]
    procedure Land_First_LineOnFirst_GoToKey_Doc()
    var
        Host: TestPage "TBL QXL One Doc";
    begin
        Initialize(true);
        Host.OpenEdit();
        QxlLog.Step('H2');
        Host.GoToKey('H2');
        QxlLog.Step('H3');
        Host.GoToKey('H3');
        QxlLog.Step('first');
        QxlLog.Step('ret=' + Format(Host.Lines.First(), 0, 9));
        ObserveLog();
        Observer.Expect('l1', 'AG r=T1|S1|H1|10000|A x=||H1|0|');
        Observer.Expect('l2', '#H2');
        Observer.Expect('l3', 'VN r=||H2|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l4', 'NR r=||H2|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l5', 'AG r=||H2|0| x=||H2|0|');
        Observer.Expect('l6', 'NR r=||H2|0| x=|||0|');
        Observer.Expect('l7', 'AG r=||H2|0| x=||H2|0|');
        Observer.Expect('l8', 'VN r=||H2|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l9', 'NR r=||H2|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l10', 'AG r=||H2|0| x=||H2|0|');
        Observer.Expect('l11', '#H3');
        Observer.Expect('l12', 'AG r=T1|S1|H1|10000|A x=T1|S1|H1|10000|A');
        Observer.Expect('l13', 'VN r=||H2|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l14', 'NR r=||H2|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l15', 'AG r=||H2|0| x=||H2|0|');
        Observer.Expect('l16', 'NR r=||H2|0| x=|||0|');
        Observer.Expect('l17', 'AG r=||H2|0| x=||H2|0|');
        Observer.Expect('l18', 'VN r=||H2|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l19', 'NR r=||H2|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l20', 'AG r=||H2|0| x=||H2|0|');
        Observer.Expect('l21', 'VN r=||H3|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l22', 'NR r=||H3|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l23', 'AG r=||H3|0| x=||H3|0|');
        Observer.Expect('l24', 'NR r=||H3|0| x=|||0|');
        Observer.Expect('l25', 'AG r=||H3|0| x=||H3|0|');
        Observer.Expect('l26', 'VN r=||H3|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l27', 'NR r=||H3|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l28', 'AG r=||H3|0| x=||H3|0|');
        Observer.Expect('l29', '#first');
        Observer.Expect('l30', '#ret=false');
        Observer.Verify();
    end;

    [Test]
    procedure Land_First_LineOnFirst_Next_Card()
    var
        Host: TestPage "TBL QXL One Card";
    begin
        Initialize(true);
        Host.OpenEdit();
        QxlLog.Step('H2');
        Host.Next();
        QxlLog.Step('H3');
        Host.Next();
        QxlLog.Step('first');
        QxlLog.Step('ret=' + Format(Host.Lines.First(), 0, 9));
        ObserveLog();
        Observer.Expect('l1', 'AG r=T1|S1|H1|10000|A x=||H1|0|');
        Observer.Expect('l2', '#H2');
        Observer.Expect('l3', 'VN r=||H2|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l4', 'NR r=||H2|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l5', 'AG r=||H2|0| x=||H2|0|');
        Observer.Expect('l6', 'NR r=||H2|0| x=|||0|');
        Observer.Expect('l7', 'AG r=||H2|0| x=||H2|0|');
        Observer.Expect('l8', 'VN r=||H2|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l9', 'NR r=||H2|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l10', 'AG r=||H2|0| x=||H2|0|');
        Observer.Expect('l11', '#H3');
        Observer.Expect('l12', 'VN r=||H3|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l13', 'NR r=||H3|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l14', 'AG r=||H3|0| x=||H3|0|');
        Observer.Expect('l15', 'NR r=||H3|0| x=|||0|');
        Observer.Expect('l16', 'AG r=||H3|0| x=||H3|0|');
        Observer.Expect('l17', 'VN r=||H3|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l18', 'NR r=||H3|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l19', 'AG r=||H3|0| x=||H3|0|');
        Observer.Expect('l20', '#first');
        Observer.Expect('l21', '#ret=false');
        Observer.Verify();
    end;

    [Test]
    procedure Land_First_LineOnFirst_Next_Doc()
    var
        Host: TestPage "TBL QXL One Doc";
    begin
        Initialize(true);
        Host.OpenEdit();
        QxlLog.Step('H2');
        Host.Next();
        QxlLog.Step('H3');
        Host.Next();
        QxlLog.Step('first');
        QxlLog.Step('ret=' + Format(Host.Lines.First(), 0, 9));
        ObserveLog();
        Observer.Expect('l1', 'AG r=T1|S1|H1|10000|A x=||H1|0|');
        Observer.Expect('l2', '#H2');
        Observer.Expect('l3', 'VN r=||H2|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l4', 'NR r=||H2|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l5', 'AG r=||H2|0| x=||H2|0|');
        Observer.Expect('l6', 'NR r=||H2|0| x=|||0|');
        Observer.Expect('l7', 'AG r=||H2|0| x=||H2|0|');
        Observer.Expect('l8', 'VN r=||H2|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l9', 'NR r=||H2|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l10', 'AG r=||H2|0| x=||H2|0|');
        Observer.Expect('l11', '#H3');
        Observer.Expect('l12', 'VN r=||H3|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l13', 'NR r=||H3|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l14', 'AG r=||H3|0| x=||H3|0|');
        Observer.Expect('l15', 'NR r=||H3|0| x=|||0|');
        Observer.Expect('l16', 'AG r=||H3|0| x=||H3|0|');
        Observer.Expect('l17', 'VN r=||H3|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l18', 'NR r=||H3|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l19', 'AG r=||H3|0| x=||H3|0|');
        Observer.Expect('l20', '#first');
        Observer.Expect('l21', '#ret=false');
        Observer.Verify();
    end;

    [Test]
    procedure Land_Next_NoLines_Open_Card()
    var
        Host: TestPage "TBL QXL One Card";
    begin
        Initialize(false);
        Host.OpenEdit();
        QxlLog.Step('next');
        QxlLog.Step('ret=' + Format(Host.Lines.Next(), 0, 9));
        ObserveLog();
        Observer.Expect('l1', 'VN r=||H1|0| x=|||0|');
        Observer.Expect('l2', 'NR r=||H1|0| x=|||0|');
        Observer.Expect('l3', 'AG r=||H1|0| x=||H1|0|');
        Observer.Expect('l4', 'NR r=||H1|0| x=|||0|');
        Observer.Expect('l5', 'AG r=||H1|0| x=||H1|0|');
        Observer.Expect('l6', 'VN r=||H1|0| x=|||0|');
        Observer.Expect('l7', 'NR r=||H1|0| x=|||0|');
        Observer.Expect('l8', 'AG r=||H1|0| x=||H1|0|');
        Observer.Expect('l9', '#next');
        Observer.Expect('l10', '#ret=false');
        Observer.Verify();
    end;

    [Test]
    procedure Land_Next_NoLines_Open_Doc()
    var
        Host: TestPage "TBL QXL One Doc";
    begin
        Initialize(false);
        Host.OpenEdit();
        QxlLog.Step('next');
        QxlLog.Step('ret=' + Format(Host.Lines.Next(), 0, 9));
        ObserveLog();
        Observer.Expect('l1', 'VN r=||H1|0| x=|||0|');
        Observer.Expect('l2', 'NR r=||H1|0| x=|||0|');
        Observer.Expect('l3', 'AG r=||H1|0| x=||H1|0|');
        Observer.Expect('l4', 'NR r=||H1|0| x=|||0|');
        Observer.Expect('l5', 'AG r=||H1|0| x=||H1|0|');
        Observer.Expect('l6', 'VN r=||H1|0| x=|||0|');
        Observer.Expect('l7', 'NR r=||H1|0| x=|||0|');
        Observer.Expect('l8', 'AG r=||H1|0| x=||H1|0|');
        Observer.Expect('l9', '#next');
        Observer.Expect('l10', '#ret=false');
        Observer.Verify();
    end;

    [Test]
    procedure Land_Next_NoLines_GoToKey_Doc()
    var
        Host: TestPage "TBL QXL One Doc";
    begin
        Initialize(false);
        Host.OpenEdit();
        QxlLog.Step('H2');
        Host.GoToKey('H2');
        QxlLog.Step('H3');
        Host.GoToKey('H3');
        QxlLog.Step('next');
        QxlLog.Step('ret=' + Format(Host.Lines.Next(), 0, 9));
        ObserveLog();
        Observer.Expect('l1', 'VN r=||H1|0| x=|||0|');
        Observer.Expect('l2', 'NR r=||H1|0| x=|||0|');
        Observer.Expect('l3', 'AG r=||H1|0| x=||H1|0|');
        Observer.Expect('l4', 'NR r=||H1|0| x=|||0|');
        Observer.Expect('l5', 'AG r=||H1|0| x=||H1|0|');
        Observer.Expect('l6', 'VN r=||H1|0| x=|||0|');
        Observer.Expect('l7', 'NR r=||H1|0| x=|||0|');
        Observer.Expect('l8', 'AG r=||H1|0| x=||H1|0|');
        Observer.Expect('l9', '#H2');
        Observer.Expect('l10', 'VN r=||H2|0| x=|||0|');
        Observer.Expect('l11', 'NR r=||H2|0| x=|||0|');
        Observer.Expect('l12', 'AG r=||H2|0| x=||H2|0|');
        Observer.Expect('l13', 'NR r=||H2|0| x=|||0|');
        Observer.Expect('l14', 'AG r=||H2|0| x=||H2|0|');
        Observer.Expect('l15', 'VN r=||H2|0| x=|||0|');
        Observer.Expect('l16', 'NR r=||H2|0| x=|||0|');
        Observer.Expect('l17', 'AG r=||H2|0| x=||H2|0|');
        Observer.Expect('l18', '#H3');
        Observer.Expect('l19', 'VN r=||H1|0| x=|||0|');
        Observer.Expect('l20', 'NR r=||H1|0| x=|||0|');
        Observer.Expect('l21', 'AG r=||H1|0| x=||H1|0|');
        Observer.Expect('l22', 'NR r=||H1|0| x=|||0|');
        Observer.Expect('l23', 'AG r=||H1|0| x=||H1|0|');
        Observer.Expect('l24', 'VN r=||H1|0| x=|||0|');
        Observer.Expect('l25', 'NR r=||H1|0| x=|||0|');
        Observer.Expect('l26', 'AG r=||H1|0| x=||H1|0|');
        Observer.Expect('l27', 'VN r=||H2|0| x=|||0|');
        Observer.Expect('l28', 'NR r=||H2|0| x=|||0|');
        Observer.Expect('l29', 'AG r=||H2|0| x=||H2|0|');
        Observer.Expect('l30', 'NR r=||H2|0| x=|||0|');
        Observer.Expect('l31', 'AG r=||H2|0| x=||H2|0|');
        Observer.Expect('l32', 'VN r=||H2|0| x=|||0|');
        Observer.Expect('l33', 'NR r=||H2|0| x=|||0|');
        Observer.Expect('l34', 'AG r=||H2|0| x=||H2|0|');
        Observer.Expect('l35', 'VN r=||H3|0| x=|||0|');
        Observer.Expect('l36', 'NR r=||H3|0| x=|||0|');
        Observer.Expect('l37', 'AG r=||H3|0| x=||H3|0|');
        Observer.Expect('l38', 'NR r=||H3|0| x=|||0|');
        Observer.Expect('l39', 'AG r=||H3|0| x=||H3|0|');
        Observer.Expect('l40', 'VN r=||H3|0| x=|||0|');
        Observer.Expect('l41', 'NR r=||H3|0| x=|||0|');
        Observer.Expect('l42', 'AG r=||H3|0| x=||H3|0|');
        Observer.Expect('l43', '#next');
        Observer.Expect('l44', '#ret=false');
        Observer.Verify();
    end;

    [Test]
    procedure Land_Next_NoLines_Next_Card()
    var
        Host: TestPage "TBL QXL One Card";
    begin
        Initialize(false);
        Host.OpenEdit();
        QxlLog.Step('H2');
        Host.Next();
        QxlLog.Step('H3');
        Host.Next();
        QxlLog.Step('next');
        QxlLog.Step('ret=' + Format(Host.Lines.Next(), 0, 9));
        ObserveLog();
        Observer.Expect('l1', 'VN r=||H1|0| x=|||0|');
        Observer.Expect('l2', 'NR r=||H1|0| x=|||0|');
        Observer.Expect('l3', 'AG r=||H1|0| x=||H1|0|');
        Observer.Expect('l4', 'NR r=||H1|0| x=|||0|');
        Observer.Expect('l5', 'AG r=||H1|0| x=||H1|0|');
        Observer.Expect('l6', 'VN r=||H1|0| x=|||0|');
        Observer.Expect('l7', 'NR r=||H1|0| x=|||0|');
        Observer.Expect('l8', 'AG r=||H1|0| x=||H1|0|');
        Observer.Expect('l9', '#H2');
        Observer.Expect('l10', 'VN r=||H2|0| x=|||0|');
        Observer.Expect('l11', 'NR r=||H2|0| x=|||0|');
        Observer.Expect('l12', 'AG r=||H2|0| x=||H2|0|');
        Observer.Expect('l13', 'NR r=||H2|0| x=|||0|');
        Observer.Expect('l14', 'AG r=||H2|0| x=||H2|0|');
        Observer.Expect('l15', 'VN r=||H2|0| x=|||0|');
        Observer.Expect('l16', 'NR r=||H2|0| x=|||0|');
        Observer.Expect('l17', 'AG r=||H2|0| x=||H2|0|');
        Observer.Expect('l18', '#H3');
        Observer.Expect('l19', 'VN r=||H3|0| x=|||0|');
        Observer.Expect('l20', 'NR r=||H3|0| x=|||0|');
        Observer.Expect('l21', 'AG r=||H3|0| x=||H3|0|');
        Observer.Expect('l22', 'NR r=||H3|0| x=|||0|');
        Observer.Expect('l23', 'AG r=||H3|0| x=||H3|0|');
        Observer.Expect('l24', 'VN r=||H3|0| x=|||0|');
        Observer.Expect('l25', 'NR r=||H3|0| x=|||0|');
        Observer.Expect('l26', 'AG r=||H3|0| x=||H3|0|');
        Observer.Expect('l27', '#next');
        Observer.Expect('l28', '#ret=false');
        Observer.Verify();
    end;

    [Test]
    procedure Land_Next_NoLines_Next_Doc()
    var
        Host: TestPage "TBL QXL One Doc";
    begin
        Initialize(false);
        Host.OpenEdit();
        QxlLog.Step('H2');
        Host.Next();
        QxlLog.Step('H3');
        Host.Next();
        QxlLog.Step('next');
        QxlLog.Step('ret=' + Format(Host.Lines.Next(), 0, 9));
        ObserveLog();
        Observer.Expect('l1', 'VN r=||H1|0| x=|||0|');
        Observer.Expect('l2', 'NR r=||H1|0| x=|||0|');
        Observer.Expect('l3', 'AG r=||H1|0| x=||H1|0|');
        Observer.Expect('l4', 'NR r=||H1|0| x=|||0|');
        Observer.Expect('l5', 'AG r=||H1|0| x=||H1|0|');
        Observer.Expect('l6', 'VN r=||H1|0| x=|||0|');
        Observer.Expect('l7', 'NR r=||H1|0| x=|||0|');
        Observer.Expect('l8', 'AG r=||H1|0| x=||H1|0|');
        Observer.Expect('l9', '#H2');
        Observer.Expect('l10', 'VN r=||H2|0| x=|||0|');
        Observer.Expect('l11', 'NR r=||H2|0| x=|||0|');
        Observer.Expect('l12', 'AG r=||H2|0| x=||H2|0|');
        Observer.Expect('l13', 'NR r=||H2|0| x=|||0|');
        Observer.Expect('l14', 'AG r=||H2|0| x=||H2|0|');
        Observer.Expect('l15', 'VN r=||H2|0| x=|||0|');
        Observer.Expect('l16', 'NR r=||H2|0| x=|||0|');
        Observer.Expect('l17', 'AG r=||H2|0| x=||H2|0|');
        Observer.Expect('l18', '#H3');
        Observer.Expect('l19', 'VN r=||H3|0| x=|||0|');
        Observer.Expect('l20', 'NR r=||H3|0| x=|||0|');
        Observer.Expect('l21', 'AG r=||H3|0| x=||H3|0|');
        Observer.Expect('l22', 'NR r=||H3|0| x=|||0|');
        Observer.Expect('l23', 'AG r=||H3|0| x=||H3|0|');
        Observer.Expect('l24', 'VN r=||H3|0| x=|||0|');
        Observer.Expect('l25', 'NR r=||H3|0| x=|||0|');
        Observer.Expect('l26', 'AG r=||H3|0| x=||H3|0|');
        Observer.Expect('l27', '#next');
        Observer.Expect('l28', '#ret=false');
        Observer.Verify();
    end;

    [Test]
    procedure Land_Next_LineOnFirst_GoToKey_Doc()
    var
        Host: TestPage "TBL QXL One Doc";
    begin
        Initialize(true);
        Host.OpenEdit();
        QxlLog.Step('H2');
        Host.GoToKey('H2');
        QxlLog.Step('H3');
        Host.GoToKey('H3');
        QxlLog.Step('next');
        QxlLog.Step('ret=' + Format(Host.Lines.Next(), 0, 9));
        ObserveLog();
        Observer.Expect('l1', 'AG r=T1|S1|H1|10000|A x=||H1|0|');
        Observer.Expect('l2', '#H2');
        Observer.Expect('l3', 'VN r=||H2|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l4', 'NR r=||H2|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l5', 'AG r=||H2|0| x=||H2|0|');
        Observer.Expect('l6', 'NR r=||H2|0| x=|||0|');
        Observer.Expect('l7', 'AG r=||H2|0| x=||H2|0|');
        Observer.Expect('l8', 'VN r=||H2|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l9', 'NR r=||H2|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l10', 'AG r=||H2|0| x=||H2|0|');
        Observer.Expect('l11', '#H3');
        Observer.Expect('l12', 'AG r=T1|S1|H1|10000|A x=T1|S1|H1|10000|A');
        Observer.Expect('l13', 'VN r=||H2|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l14', 'NR r=||H2|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l15', 'AG r=||H2|0| x=||H2|0|');
        Observer.Expect('l16', 'NR r=||H2|0| x=|||0|');
        Observer.Expect('l17', 'AG r=||H2|0| x=||H2|0|');
        Observer.Expect('l18', 'VN r=||H2|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l19', 'NR r=||H2|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l20', 'AG r=||H2|0| x=||H2|0|');
        Observer.Expect('l21', 'VN r=||H3|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l22', 'NR r=||H3|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l23', 'AG r=||H3|0| x=||H3|0|');
        Observer.Expect('l24', 'NR r=||H3|0| x=|||0|');
        Observer.Expect('l25', 'AG r=||H3|0| x=||H3|0|');
        Observer.Expect('l26', 'VN r=||H3|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l27', 'NR r=||H3|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l28', 'AG r=||H3|0| x=||H3|0|');
        Observer.Expect('l29', '#next');
        Observer.Expect('l30', '#ret=false');
        Observer.Verify();
    end;

    [Test]
    procedure Land_Next_LineOnFirst_Next_Card()
    var
        Host: TestPage "TBL QXL One Card";
    begin
        Initialize(true);
        Host.OpenEdit();
        QxlLog.Step('H2');
        Host.Next();
        QxlLog.Step('H3');
        Host.Next();
        QxlLog.Step('next');
        QxlLog.Step('ret=' + Format(Host.Lines.Next(), 0, 9));
        ObserveLog();
        Observer.Expect('l1', 'AG r=T1|S1|H1|10000|A x=||H1|0|');
        Observer.Expect('l2', '#H2');
        Observer.Expect('l3', 'VN r=||H2|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l4', 'NR r=||H2|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l5', 'AG r=||H2|0| x=||H2|0|');
        Observer.Expect('l6', 'NR r=||H2|0| x=|||0|');
        Observer.Expect('l7', 'AG r=||H2|0| x=||H2|0|');
        Observer.Expect('l8', 'VN r=||H2|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l9', 'NR r=||H2|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l10', 'AG r=||H2|0| x=||H2|0|');
        Observer.Expect('l11', '#H3');
        Observer.Expect('l12', 'VN r=||H3|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l13', 'NR r=||H3|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l14', 'AG r=||H3|0| x=||H3|0|');
        Observer.Expect('l15', 'NR r=||H3|0| x=|||0|');
        Observer.Expect('l16', 'AG r=||H3|0| x=||H3|0|');
        Observer.Expect('l17', 'VN r=||H3|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l18', 'NR r=||H3|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l19', 'AG r=||H3|0| x=||H3|0|');
        Observer.Expect('l20', '#next');
        Observer.Expect('l21', '#ret=false');
        Observer.Verify();
    end;

    [Test]
    procedure Land_Next_LineOnFirst_Next_Doc()
    var
        Host: TestPage "TBL QXL One Doc";
    begin
        Initialize(true);
        Host.OpenEdit();
        QxlLog.Step('H2');
        Host.Next();
        QxlLog.Step('H3');
        Host.Next();
        QxlLog.Step('next');
        QxlLog.Step('ret=' + Format(Host.Lines.Next(), 0, 9));
        ObserveLog();
        Observer.Expect('l1', 'AG r=T1|S1|H1|10000|A x=||H1|0|');
        Observer.Expect('l2', '#H2');
        Observer.Expect('l3', 'VN r=||H2|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l4', 'NR r=||H2|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l5', 'AG r=||H2|0| x=||H2|0|');
        Observer.Expect('l6', 'NR r=||H2|0| x=|||0|');
        Observer.Expect('l7', 'AG r=||H2|0| x=||H2|0|');
        Observer.Expect('l8', 'VN r=||H2|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l9', 'NR r=||H2|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l10', 'AG r=||H2|0| x=||H2|0|');
        Observer.Expect('l11', '#H3');
        Observer.Expect('l12', 'VN r=||H3|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l13', 'NR r=||H3|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l14', 'AG r=||H3|0| x=||H3|0|');
        Observer.Expect('l15', 'NR r=||H3|0| x=|||0|');
        Observer.Expect('l16', 'AG r=||H3|0| x=||H3|0|');
        Observer.Expect('l17', 'VN r=||H3|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l18', 'NR r=||H3|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l19', 'AG r=||H3|0| x=||H3|0|');
        Observer.Expect('l20', '#next');
        Observer.Expect('l21', '#ret=false');
        Observer.Verify();
    end;

    [Test]
    procedure Three_NoLines_GoToKey_Card()
    var
        Host: TestPage "TBL QXL Three Card";
    begin
        Initialize(false);
        Host.OpenEdit();
        QxlLog.Step('H2');
        Host.GoToKey('H2');
        ObserveLog();
        Observer.Expect('l1', 'VT r=T1|S1|H1|0| x=|||0|');
        Observer.Expect('l2', 'VS r=T1|S1|H1|0| x=|||0|');
        Observer.Expect('l3', 'VN r=T1|S1|H1|0| x=|||0|');
        Observer.Expect('l4', 'NR r=T1|S1|H1|0| x=|||0|');
        Observer.Expect('l5', 'AG r=T1|S1|H1|0| x=T1|S1|H1|0|');
        Observer.Expect('l6', 'NR r=T1|S1|H1|0| x=|||0|');
        Observer.Expect('l7', 'AG r=T1|S1|H1|0| x=T1|S1|H1|0|');
        Observer.Expect('l8', 'VT r=T1|S1|H1|0| x=|||0|');
        Observer.Expect('l9', 'VS r=T1|S1|H1|0| x=|||0|');
        Observer.Expect('l10', 'VN r=T1|S1|H1|0| x=|||0|');
        Observer.Expect('l11', 'NR r=T1|S1|H1|0| x=|||0|');
        Observer.Expect('l12', 'AG r=T1|S1|H1|0| x=T1|S1|H1|0|');
        Observer.Expect('l13', '#H2');
        Observer.Expect('l14', 'VT r=T2|S2|H2|0| x=|||0|');
        Observer.Expect('l15', 'VS r=T2|S2|H2|0| x=|||0|');
        Observer.Expect('l16', 'VN r=T2|S2|H2|0| x=|||0|');
        Observer.Expect('l17', 'NR r=T2|S2|H2|0| x=|||0|');
        Observer.Expect('l18', 'AG r=T2|S2|H2|0| x=T2|S2|H2|0|');
        Observer.Expect('l19', 'NR r=T2|S2|H2|0| x=|||0|');
        Observer.Expect('l20', 'AG r=T2|S2|H2|0| x=T2|S2|H2|0|');
        Observer.Expect('l21', 'VT r=T2|S2|H2|0| x=|||0|');
        Observer.Expect('l22', 'VS r=T2|S2|H2|0| x=|||0|');
        Observer.Expect('l23', 'VN r=T2|S2|H2|0| x=|||0|');
        Observer.Expect('l24', 'NR r=T2|S2|H2|0| x=|||0|');
        Observer.Expect('l25', 'AG r=T2|S2|H2|0| x=T2|S2|H2|0|');
        Observer.Verify();
    end;

    [Test]
    procedure Three_NoLines_GoToKey_Doc()
    var
        Host: TestPage "TBL QXL Three Doc";
    begin
        Initialize(false);
        Host.OpenEdit();
        QxlLog.Step('H2');
        Host.GoToKey('H2');
        ObserveLog();
        Observer.Expect('l1', 'VT r=T1|S1|H1|0| x=|||0|');
        Observer.Expect('l2', 'VS r=T1|S1|H1|0| x=|||0|');
        Observer.Expect('l3', 'VN r=T1|S1|H1|0| x=|||0|');
        Observer.Expect('l4', 'NR r=T1|S1|H1|0| x=|||0|');
        Observer.Expect('l5', 'AG r=T1|S1|H1|0| x=T1|S1|H1|0|');
        Observer.Expect('l6', 'NR r=T1|S1|H1|0| x=|||0|');
        Observer.Expect('l7', 'AG r=T1|S1|H1|0| x=T1|S1|H1|0|');
        Observer.Expect('l8', 'VT r=T1|S1|H1|0| x=|||0|');
        Observer.Expect('l9', 'VS r=T1|S1|H1|0| x=|||0|');
        Observer.Expect('l10', 'VN r=T1|S1|H1|0| x=|||0|');
        Observer.Expect('l11', 'NR r=T1|S1|H1|0| x=|||0|');
        Observer.Expect('l12', 'AG r=T1|S1|H1|0| x=T1|S1|H1|0|');
        Observer.Expect('l13', '#H2');
        Observer.Expect('l14', 'VT r=T2|S2|H2|0| x=|||0|');
        Observer.Expect('l15', 'VS r=T2|S2|H2|0| x=|||0|');
        Observer.Expect('l16', 'VN r=T2|S2|H2|0| x=|||0|');
        Observer.Expect('l17', 'NR r=T2|S2|H2|0| x=|||0|');
        Observer.Expect('l18', 'AG r=T2|S2|H2|0| x=T2|S2|H2|0|');
        Observer.Expect('l19', 'NR r=T2|S2|H2|0| x=|||0|');
        Observer.Expect('l20', 'AG r=T2|S2|H2|0| x=T2|S2|H2|0|');
        Observer.Expect('l21', 'VT r=T2|S2|H2|0| x=|||0|');
        Observer.Expect('l22', 'VS r=T2|S2|H2|0| x=|||0|');
        Observer.Expect('l23', 'VN r=T2|S2|H2|0| x=|||0|');
        Observer.Expect('l24', 'NR r=T2|S2|H2|0| x=|||0|');
        Observer.Expect('l25', 'AG r=T2|S2|H2|0| x=T2|S2|H2|0|');
        Observer.Verify();
    end;

    [Test]
    procedure Three_LineOnFirst_GoToKey_Card()
    var
        Host: TestPage "TBL QXL Three Card";
    begin
        Initialize(true);
        Host.OpenEdit();
        QxlLog.Step('H2');
        Host.GoToKey('H2');
        ObserveLog();
        Observer.Expect('l1', 'AG r=T1|S1|H1|10000|A x=T1|S1|H1|0|');
        Observer.Expect('l2', '#H2');
        Observer.Expect('l3', 'VT r=T2|S2|H2|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l4', 'VS r=T2|S2|H2|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l5', 'VN r=T2|S2|H2|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l6', 'NR r=T2|S2|H2|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l7', 'AG r=T2|S2|H2|0| x=T2|S2|H2|0|');
        Observer.Expect('l8', 'NR r=T2|S2|H2|0| x=|||0|');
        Observer.Expect('l9', 'AG r=T2|S2|H2|0| x=T2|S2|H2|0|');
        Observer.Expect('l10', 'VT r=T2|S2|H2|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l11', 'VS r=T2|S2|H2|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l12', 'VN r=T2|S2|H2|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l13', 'NR r=T2|S2|H2|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l14', 'AG r=T2|S2|H2|0| x=T2|S2|H2|0|');
        Observer.Verify();
    end;

    [Test]
    procedure Three_LineOnFirst_GoToKey_Doc()
    var
        Host: TestPage "TBL QXL Three Doc";
    begin
        Initialize(true);
        Host.OpenEdit();
        QxlLog.Step('H2');
        Host.GoToKey('H2');
        ObserveLog();
        Observer.Expect('l1', 'AG r=T1|S1|H1|10000|A x=T1|S1|H1|0|');
        Observer.Expect('l2', '#H2');
        Observer.Expect('l3', 'VT r=T2|S2|H2|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l4', 'VS r=T2|S2|H2|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l5', 'VN r=T2|S2|H2|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l6', 'NR r=T2|S2|H2|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l7', 'AG r=T2|S2|H2|0| x=T2|S2|H2|0|');
        Observer.Expect('l8', 'NR r=T2|S2|H2|0| x=|||0|');
        Observer.Expect('l9', 'AG r=T2|S2|H2|0| x=T2|S2|H2|0|');
        Observer.Expect('l10', 'VT r=T2|S2|H2|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l11', 'VS r=T2|S2|H2|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l12', 'VN r=T2|S2|H2|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l13', 'NR r=T2|S2|H2|0| x=T1|S1|H1|10000|A');
        Observer.Expect('l14', 'AG r=T2|S2|H2|0| x=T2|S2|H2|0|');
        Observer.Verify();
    end;

    local procedure Initialize(LineOnFirst: Boolean)
    var
        Head: Record "TBL QXL Head";
        QxlLine: Record "TBL QXL Line";
        No: Integer;
    begin
        Clear(Observer);
        QxlLine.DeleteAll(false);
        Head.DeleteAll(false);
        for No := 1 to 3 do
            InsertHead('H' + Format(No), 'T' + Format(No), 'S' + Format(No));
        if LineOnFirst then begin
            QxlLine."Doc No." := 'H1';
            QxlLine."Line No." := 10000;
            QxlLine.Descr := 'A';
            QxlLine."Doc Type" := 'T1';
            QxlLine."Sub No." := 'S1';
            // The one-link part filters "Doc No." only, the two-link part "Doc Type" and "Doc No.": the same stored line belongs to H1 for each.
            QxlLine.Insert(false);
        end;
        QxlLog.Reset();
    end;

    local procedure InsertHead(HeadCode: Code[10]; HeadType: Code[10]; SubCode: Code[10])
    var
        Head: Record "TBL QXL Head";
    begin
        Head.Code := HeadCode;
        Head.Type := HeadType;
        Head."Sub Code" := SubCode;
        Head.Insert(false);
    end;

    local procedure ObserveLog()
    var
        No: Integer;
    begin
        for No := 1 to QxlLog.Count() do
            Observer.Observe('l' + Format(No), QxlLog.Line(No));
    end;
}
