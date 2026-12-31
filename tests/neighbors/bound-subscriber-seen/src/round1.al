// Review round 1 of runner PR 12573. One test per codeunit: a refused test leaves the later ones flagged.

table 50115 "N Head"
{
    fields
    {
        field(1; Id; Integer) { }
        field(4; Amount; Decimal) { Caption = 'Amount'; AutoFormatType = 1; }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

table 50116 "N Line"
{
    fields
    {
        field(1; RowId; Integer) { }
        field(2; Id; Integer) { }
        field(4; Price; Decimal) { Caption = 'Price'; DecimalPlaces = 0 : 4; }
    }
    keys { key(PK; RowId, Id) { Clustered = true; } }
}

// The parent-field column shape: `Parent.Amount` over a field with AutoFormatType 1.
report 50114 "N Parent"
{
    UsageCategory = None;
    UseRequestPage = false;
    dataset
    {
        dataitem(Head; "N Head")
        {
            column(PAmount; Head.Amount) { IncludeCaption = true; }
            dataitem(Child; "N Line")
            {
                DataItemLink = RowId = field(Id);
                column(CPrice; Child.Price) { IncludeCaption = true; }
                column(CParentAmount; Head.Amount) { IncludeCaption = true; }
            }
        }
    }
}

report 50115 "N Post Error"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = RDLC;
    RDLCLayout = 'src/l1.rdlc';
    dataset { dataitem(Row; Integer) { DataItemTableView = sorting(Number) where(Number = const(1)); column(TextC; 'v') { } } }

    trigger OnPostReport()
    begin
        Error('boom');
    end;
}

codeunit 50107 "N Plain Format Sub"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"UI Helper Triggers", AutoFormatTranslate, '', false, false)]
    local procedure Write(AutoFormatType: Integer; AutoFormatExpr: Text[80]; var Translation: Text[80])
    begin
        Translation := '<Precision,1:1><Standard Format,0>';
    end;
}

// Binds the writer without a log for a test codeunit that does not name it.
codeunit 50108 "N Plain Help"
{
    var
        Plain: Codeunit "N Plain Format Sub";

    procedure Bind() begin BindSubscription(Plain); end;
}

codeunit 50109 "N Parent Run"
{
    procedure Save()
    var
        Head: Record "N Head";
        Line: Record "N Line";
        TempBlob: Codeunit "Temp Blob";
        O: OutStream;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Head.Id := 1;
        Head.Amount := 1234.5;
        Head.Insert();
        Line.RowId := 1;
        Line.Id := 1;
        Line.Price := 2.5;
        Line.Insert();
        TempBlob.CreateOutStream(O);
        Report.SaveAs(Report::"N Parent", '', ReportFormat::Xml, O);
    end;

    procedure ShowView()
    var
        R: Record "N Row";
        L: TestPage "N List";
    begin
        R.DeleteAll();
        R.Id := 1;
        R.Amount := 1234.5;
        R.Insert();
        L.OpenView();
        if L.AmountCtl.Value() <> '1,234.50' then
            Error('got %1', L.AmountCtl.Value());
    end;
}

codeunit 50132 "N Parent Unbound Tests"
{
    Subtype = Test;

    [Test]
    procedure Parent_NeverBound()
    var
        Run: Codeunit "N Parent Run";
    begin
        Run.Save();
    end;
}

codeunit 50133 "N Parent Bound Tests"
{
    Subtype = Test;

    [Test]
    procedure Parent_Bound()
    var
        Help: Codeunit "N Help";
        Run: Codeunit "N Parent Run";
    begin
        Help.Reset();
        Help.BindFormat();
        Run.Save();
    end;
}

codeunit 50134 "N Parent Declared Tests"
{
    Subtype = Test;

    [Test]
    procedure Parent_Declared()
    var
        Fmt: Codeunit "N Format Sub";
        Run: Codeunit "N Parent Run";
    begin
        BindSubscription(Fmt);
        Run.Save();
    end;
}

codeunit 50135 "N Plain Parent Tests"
{
    Subtype = Test;

    [Test]
    procedure Parent_BoundNoLog()
    var
        Help: Codeunit "N Plain Help";
        Run: Codeunit "N Parent Run";
    begin
        Help.Bind();
        Run.Save();
    end;
}

// The measured page cell (List, OpenView, type 1) with a bound writer without a log.
codeunit 50136 "N Plain Cell Tests"
{
    Subtype = Test;

    [Test]
    procedure View_BoundNoLog()
    var
        Help: Codeunit "N Plain Help";
        Run: Codeunit "N Parent Run";
    begin
        Help.Bind();
        Run.ShowView();
    end;
}

// The same cell with a bound writer that holds a log.
codeunit 50137 "N Log Cell Tests"
{
    Subtype = Test;

    [Test]
    procedure View_BoundWithLog()
    var
        Help: Codeunit "N Help";
        Run: Codeunit "N Parent Run";
    begin
        Help.Reset();
        Help.BindFormat();
        Run.ShowView();
    end;
}

codeunit 50138 "N Post Error Tests"
{
    Subtype = Test;

    [Test]
    procedure PostError_Bound()
    var
        Help: Codeunit "N Help";
        TempBlob: Codeunit "Temp Blob";
        O: OutStream;
    begin
        Help.Reset();
        Help.BindReady();
        TempBlob.CreateOutStream(O);
        asserterror Report.SaveAs(Report::"N Post Error", '', ReportFormat::Xml, O);
        if not TempBlob.HasValue() then
            Error('the stream is empty');
    end;
}
