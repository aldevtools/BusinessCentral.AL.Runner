// A data item handed to a page that has a SourceTableView: the page's record keeps the item's
// DataItemTableView filter in group 2 beside the page's own view, and it stays a filter of the DataItemTableView for the readers that
// tell it from a filter of code. The page's view only sorts, filters another field, or filters the same field.
report 71000 "NFG Page Host"
{
    UseRequestPage = false;
    ProcessingOnly = true;

    dataset
    {
        dataitem(Row; "NFG Row")
        {
            DataItemTableView = sorting(Id) where(Status = const(Released));

            trigger OnAfterGetRecord()
            var
                Sorts: Page "NFG Page Sorts";
                Filters: Page "NFG Page Other Field";
                Same: Page "NFG Page Same Field";
            begin
                case true of
                    not ByVariable:
                        Page.Run(PageId, Row);
                    PageId = Page::"NFG Page Sorts":
                        begin
                            Sorts.SetTableView(Row);
                            Sorts.Run();
                        end;
                    PageId = Page::"NFG Page Other Field":
                        begin
                            Filters.SetTableView(Row);
                            Filters.Run();
                        end;
                    PageId = Page::"NFG Page Same Field":
                        begin
                            Same.SetTableView(Row);
                            Same.Run();
                        end;
                end;
                CurrReport.Break();
            end;
        }
    }

    var
        PageId: Integer;
        ByVariable: Boolean;

    procedure Show(NewPageId: Integer; NewByVariable: Boolean)
    begin
        PageId := NewPageId;
        ByVariable := NewByVariable;
    end;
}

report 71001 "NFG Page Asked"
{
    ProcessingOnly = true;

    dataset
    {
        dataitem(Row; "NFG Row")
        {
            DataItemTableView = sorting(Id);
            RequestFilterFields = Id;
        }
    }
}

codeunit 71002 "NFG Page Reader"
{
    SingleInstance = true;

    var
        Reader: Text;

    procedure Use(NewReader: Text)
    begin
        Reader := NewReader;
    end;

    procedure ReadsByValue(): Boolean
    begin
        exit(Reader = 'value');
    end;

    procedure RowsOf(R: Record "NFG Row"): Text
    begin
        exit(Format(R.Count()));
    end;

    procedure Read(var R: Record "NFG Row")
    var
        Log: Codeunit "NFG Log";
        Blob: Codeunit "NFG Blob";
        Asked: Report "NFG Page Asked";
        Export: XmlPort "NFG Export";
        Parameters: Text;
    begin
        case Reader of
            'parameters':
                begin
                    Asked.SetTableView(R);
                    Parameters := Asked.RunRequestPage();
                    Log.Add(CopyStr(Parameters, StrPos(Parameters, '<DataItems>')));
                end;
            'xmlport':
                begin
                    Export.SetTableView(R);
                    Log.Add('xml ' + Blob.Export(Export));
                end;
        end;
    end;
}

page 71003 "NFG Page Sorts"
{
    PageType = List;
    SourceTable = "NFG Row";
    SourceTableView = sorting(Id);
    ApplicationArea = All;

    layout
    {
        area(content)
        {
            repeater(R) { field(Id; Rec.Id) { ApplicationArea = All; } }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NFG Log";
        Reader: Codeunit "NFG Page Reader";
    begin
        Log.Add('page ' + Log.Groups(Rec));
        if Reader.ReadsByValue() then
            Log.Add('callee ' + Reader.RowsOf(Rec))
        else
            Reader.Read(Rec);
    end;
}

page 71004 "NFG Page Other Field"
{
    PageType = List;
    SourceTable = "NFG Row";
    SourceTableView = sorting(Id) where(Amt = filter(< 40));
    ApplicationArea = All;

    layout
    {
        area(content)
        {
            repeater(R) { field(Id; Rec.Id) { ApplicationArea = All; } }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NFG Log";
        Reader: Codeunit "NFG Page Reader";
    begin
        Log.Add('page ' + Log.Groups(Rec));
        if Reader.ReadsByValue() then
            Log.Add('callee ' + Reader.RowsOf(Rec))
        else
            Reader.Read(Rec);
    end;
}

page 71005 "NFG Page Same Field"
{
    PageType = List;
    SourceTable = "NFG Row";
    SourceTableView = sorting(Id) where(Status = filter(Open | Released));
    ApplicationArea = All;

    layout
    {
        area(content)
        {
            repeater(R) { field(Id; Rec.Id) { ApplicationArea = All; } }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NFG Log";
        Reader: Codeunit "NFG Page Reader";
    begin
        Log.Add('page ' + Log.Groups(Rec));
        if Reader.ReadsByValue() then
            Log.Add('callee ' + Reader.RowsOf(Rec))
        else
            Reader.Read(Rec);
    end;
}

// Every expected value is what BC 28.5 gives.
codeunit 71006 "NFG Page View Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NFG Log";

    local procedure Run(PageId: Integer; Reader: Text; ByVariable: Boolean)
    var
        Row: Record "NFG Row";
        Read: Codeunit "NFG Page Reader";
        Host: Report "NFG Page Host";
        i: Integer;
    begin
        Row.DeleteAll();
        for i := 1 to 5 do begin
            Row.Id := i;
            Row.Status := i mod 2;
            Row.Amt := 10 * i;
            Row.Insert();
        end;
        Commit();
        Log.Take();
        Read.Use(Reader);
        Host.Show(PageId, ByVariable);
        Host.Run();
    end;

    local procedure Verify(Expected: Text)
    var
        Actual: Text;
    begin
        Actual := Log.Take();
        if Actual <> Expected then
            Error('%1', Actual);
    end;

    [RequestPageHandler]
    procedure AskedHandler(var P: TestRequestPage "NFG Page Asked")
    begin
        P.OK().Invoke();
    end;

    [PageHandler]
    procedure SortsHandler(var P: TestPage "NFG Page Sorts")
    begin
    end;

    [PageHandler]
    procedure OtherFieldHandler(var P: TestPage "NFG Page Other Field")
    begin
    end;

    [PageHandler]
    procedure SameFieldHandler(var P: TestPage "NFG Page Same Field")
    begin
    end;

    [Test]
    [HandlerFunctions('SortsHandler,AskedHandler')]
    procedure SortsParameters()
    begin
        Run(Page::"NFG Page Sorts", 'parameters', false);
        Verify('page 2={Status: Released} n=3 key=Id; <DataItems><DataItem name="Row">VERSION(1) SORTING(Field1)</Da' +
            'taItem></DataItems></ReportParameters>; ');
    end;

    [Test]
    [HandlerFunctions('SortsHandler')]
    procedure SortsXmlPort()
    begin
        Run(Page::"NFG Page Sorts", 'xmlport', false);
        Verify('page 2={Status: Released} n=3 key=Id; xml <Id>1</Id><Id>3</Id><Id>5</Id>; ');
    end;

    [Test]
    [HandlerFunctions('OtherFieldHandler')]
    procedure OtherFieldXmlPort()
    begin
        Run(Page::"NFG Page Other Field", 'xmlport', false);
        Verify('page 2={Status: Released, Amt: <40} n=2 key=Id; xml <Id>1</Id><Id>3</Id>; ');
    end;

    [Test]
    [HandlerFunctions('SameFieldHandler')]
    procedure SameFieldByValue()
    begin
        Run(Page::"NFG Page Same Field", 'value', false);
        Verify('page 2={Status: Open|Released} n=5 key=Id; callee 5; ');
    end;

    [Test]
    [HandlerFunctions('SameFieldHandler')]
    procedure SameFieldXmlPort()
    begin
        Run(Page::"NFG Page Same Field", 'xmlport', false);
        Verify('page 2={Status: Open|Released} n=5 key=Id; xml <Id>1</Id><Id>2</Id><Id>3</Id><Id>4</Id><Id>5</Id>; ');
    end;

    [Test]
    [HandlerFunctions('SortsHandler,AskedHandler')]
    procedure SortsVariableParameters()
    begin
        Run(Page::"NFG Page Sorts", 'parameters', true);
        Verify('page 2={Status: Released} n=3 key=Id; <DataItems><DataItem name="Row">VERSION(1) SORTING(Field1)</Da' +
            'taItem></DataItems></ReportParameters>; ');
    end;

    [Test]
    [HandlerFunctions('SortsHandler')]
    procedure SortsVariableXmlPort()
    begin
        Run(Page::"NFG Page Sorts", 'xmlport', true);
        Verify('page 2={Status: Released} n=3 key=Id; xml <Id>1</Id><Id>3</Id><Id>5</Id>; ');
    end;

    [Test]
    [HandlerFunctions('OtherFieldHandler')]
    procedure OtherFieldVariableXmlPort()
    begin
        Run(Page::"NFG Page Other Field", 'xmlport', true);
        Verify('page 2={Status: Released, Amt: <40} n=2 key=Id; xml <Id>1</Id><Id>3</Id>; ');
    end;

    [Test]
    [HandlerFunctions('SameFieldHandler')]
    procedure SameFieldVariableByValue()
    begin
        Run(Page::"NFG Page Same Field", 'value', true);
        Verify('page 2={Status: Open|Released} n=5 key=Id; callee 5; ');
    end;

    [Test]
    [HandlerFunctions('SameFieldHandler')]
    procedure SameFieldVariableXmlPort()
    begin
        Run(Page::"NFG Page Same Field", 'xmlport', true);
        Verify('page 2={Status: Open|Released} n=5 key=Id; xml <Id>1</Id><Id>2</Id><Id>3</Id><Id>4</Id><Id>5</Id>; ');
    end;

    // The reads that main and the head refuse come last: a test after a refused one counts as not clean.
    [Test]
    [HandlerFunctions('SortsHandler')]
    procedure SortsByValue()
    begin
        Run(Page::"NFG Page Sorts", 'value', false);
        Verify('page 2={Status: Released} n=3 key=Id; callee 5; ');
    end;

    [Test]
    [HandlerFunctions('OtherFieldHandler,AskedHandler')]
    procedure OtherFieldParameters()
    begin
        Run(Page::"NFG Page Other Field", 'parameters', false);
        Verify('page 2={Status: Released, Amt: <40} n=2 key=Id; <DataItems><DataItem name="Row">VERSION(1) SORTING(F' +
            'ield1)</DataItem></DataItems></ReportParameters>; ');
    end;

    [Test]
    [HandlerFunctions('OtherFieldHandler')]
    procedure OtherFieldByValue()
    begin
        Run(Page::"NFG Page Other Field", 'value', false);
        Verify('page 2={Status: Released, Amt: <40} n=2 key=Id; callee 5; ');
    end;

    [Test]
    [HandlerFunctions('SameFieldHandler,AskedHandler')]
    procedure SameFieldParameters()
    begin
        Run(Page::"NFG Page Same Field", 'parameters', false);
        Verify('page 2={Status: Open|Released} n=5 key=Id; <DataItems><DataItem name="Row">VERSION(1) SORTING(Field1' +
            ')</DataItem></DataItems></ReportParameters>; ');
    end;

    [Test]
    [HandlerFunctions('SortsHandler')]
    procedure SortsVariableByValue()
    begin
        Run(Page::"NFG Page Sorts", 'value', true);
        Verify('page 2={Status: Released} n=3 key=Id; callee 5; ');
    end;

    [Test]
    [HandlerFunctions('OtherFieldHandler,AskedHandler')]
    procedure OtherFieldVariableParameters()
    begin
        Run(Page::"NFG Page Other Field", 'parameters', true);
        Verify('page 2={Status: Released, Amt: <40} n=2 key=Id; <DataItems><DataItem name="Row">VERSION(1) SORTING(F' +
            'ield1)</DataItem></DataItems></ReportParameters>; ');
    end;

    [Test]
    [HandlerFunctions('OtherFieldHandler')]
    procedure OtherFieldVariableByValue()
    begin
        Run(Page::"NFG Page Other Field", 'value', true);
        Verify('page 2={Status: Released, Amt: <40} n=2 key=Id; callee 5; ');
    end;

    [Test]
    [HandlerFunctions('SameFieldHandler,AskedHandler')]
    procedure SameFieldVariableParameters()
    begin
        Run(Page::"NFG Page Same Field", 'parameters', true);
        Verify('page 2={Status: Open|Released} n=5 key=Id; <DataItems><DataItem name="Row">VERSION(1) SORTING(Field1' +
            ')</DataItem></DataItems></ReportParameters>; ');
    end;
}
