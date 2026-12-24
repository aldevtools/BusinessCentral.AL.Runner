// Who a filter in group 2 belongs to once code put another one in the place of the view's: it is a filter of
// code, also when it says the same.
report 70988 "NFG Origin"
{
    UseRequestPage = false;
    ProcessingOnly = true;

    dataset
    {
        dataitem(Item; "NFG Gate Row")
        {
            DataItemTableView = where(Id = const(1));

            trigger OnAfterGetRecord()
            var
                Callee: Codeunit "NFG Gate Callee";
                Asked: Report "NFG Origin Request";
                Export: XmlPort "NFG Origin Export";
                ViewPage: Page "NFG Origin List";
            begin
                Item.FilterGroup(2);
                case Write of
                    'view-same':
                        Item.SetView('where(Id=const(1))');
                    'view-other':
                        Item.SetView('where(Id=filter(1..2))');
                    'rec-same':
                        Item.SetRecFilter();
                    'rec-other':
                        begin
                            Item.Id := 2;
                            Item.SetRecFilter();
                        end;
                end;
                Item.FilterGroup(0);
                case Reader of
                    'value':
                        Log.Add('callee ' + Callee.Describe(Item));
                    'request':
                        begin
                            Asked.SetTableView(Item);
                            Log.Add(Asked.RunRequestPage());
                        end;
                    'xmlport':
                        begin
                            Export.SetTableView(Item);
                            Log.Add('exported ' + Format(Export.Rows()));
                        end;
                    'page':
                        begin
                            ViewPage.SetTableView(Item);
                            ViewPage.Run();
                        end;
                end;
                CurrReport.Break();
            end;
        }
    }

    var
        Log: Codeunit "NFG Log";
        Write: Text;
        Reader: Text;

    procedure Set(NewWrite: Text; NewReader: Text)
    begin
        Write := NewWrite;
        Reader := NewReader;
    end;
}

report 70989 "NFG Origin Request"
{
    ProcessingOnly = true;

    dataset
    {
        dataitem(Item; "NFG Gate Row")
        {
            DataItemTableView = sorting(Id);
            RequestFilterFields = Id;
        }
    }
}

report 70992 "NFG Matrix Request"
{
    ProcessingOnly = true;

    dataset
    {
        dataitem(Row; "NFG Row")
        {
            DataItemTableView = sorting(Id) where(Status = const(Released));
            RequestFilterFields = Amt, Status;
        }
    }

    procedure ClearItem()
    begin
        Row.Reset();
    end;

    procedure Put(StatusFilter: Text)
    begin
        Row.FilterGroup(2);
        Row.SetFilter(Status, StatusFilter);
        Row.FilterGroup(0);
    end;
}

xmlport 70995 "NFG Origin Export"
{
    Direction = Export;
    Format = Xml;

    schema
    {
        textelement(Root)
        {
            tableelement(Item; "NFG Gate Row")
            {
                fieldelement(Id; Item.Id) { }

                trigger OnAfterGetRecord()
                begin
                    Count += 1;
                end;
            }
        }
    }

    var
        Count: Integer;

    procedure Rows(): Integer
    var
        TempBlob: Record "NFG Blob" temporary;
        Out: OutStream;
    begin
        TempBlob.Data.CreateOutStream(Out);
        CurrXmlPort.SetDestination(Out);
        CurrXmlPort.Export();
        exit(Count);
    end;
}

page 70996 "NFG Origin List"
{
    PageType = List;
    SourceTable = "NFG Gate Row";
    SourceTableView = where(Id = const(1));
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
        Callee: Codeunit "NFG Gate Callee";
        Export: XmlPort "NFG Origin Export";
    begin
        Log.Add('page callee ' + Callee.Describe(Rec));
        Export.SetTableView(Rec);
        Log.Add('page exported ' + Format(Export.Rows()));
    end;
}

codeunit 70997 "NFG Origin Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NFG Log";

    local procedure Seed()
    var
        Item: Record "NFG Gate Row";
        Row: Record "NFG Row";
        i: Integer;
    begin
        if Item.FindSet() then
            repeat
                Item.Delete();
            until Item.Next() = 0;
        Row.DeleteAll();
        for i := 1 to 3 do begin
            Item.Id := i;
            Item.Insert();
            Row.Id := i;
            Row.Status := i mod 2;
            Row.Insert();
        end;
        Commit();
        Log.Take();
    end;

    local procedure Run(Write: Text; Reader: Text)
    var
        Rep: Report "NFG Origin";
    begin
        Seed();
        Rep.Set(Write, Reader);
        Rep.Run();
    end;

    local procedure Verify(Expected: Text)
    var
        Actual: Text;
    begin
        Actual := Log.Take();
        if Actual <> Expected then
            Error('%1', Actual);
    end;

    [Test]
    procedure SetViewSameByValue()
    begin
        Run('view-same', 'value');
        Verify('callee 3; ');
    end;

    [Test]
    procedure SetViewSameXmlPort()
    begin
        Run('view-same', 'xmlport');
        Verify('exported 1; ');
    end;

    [Test]
    procedure SetViewOtherByValue()
    begin
        Run('view-other', 'value');
        Verify('callee 3; ');
    end;

    [Test]
    procedure SetViewOtherXmlPort()
    begin
        Run('view-other', 'xmlport');
        Verify('exported 2; ');
    end;

    [Test]
    procedure SetRecFilterSameByValue()
    begin
        Run('rec-same', 'value');
        Verify('callee 3; ');
    end;

    [Test]
    procedure SetRecFilterSameXmlPort()
    begin
        Run('rec-same', 'xmlport');
        Verify('exported 1; ');
    end;

    [Test]
    procedure SetRecFilterOtherByValue()
    begin
        Run('rec-other', 'value');
        Verify('callee 3; ');
    end;

    [Test]
    procedure SetRecFilterOtherXmlPort()
    begin
        Run('rec-other', 'xmlport');
        Verify('exported 1; ');
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure PageSourceTableViewSame()
    begin
        Run('', 'page');
        Verify('page callee 3; page exported 1; ');
    end;

    [PageHandler]
    procedure ListHandler(var P: TestPage "NFG Origin List")
    begin
    end;
}

codeunit 70998 "NFG Origin Request Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NFG Log";
        CancelNext: Boolean;

    local procedure Seed()
    var
        Item: Record "NFG Gate Row";
        Row: Record "NFG Row";
        i: Integer;
    begin
        if Item.FindSet() then
            repeat
                Item.Delete();
            until Item.Next() = 0;
        Row.DeleteAll();
        for i := 1 to 3 do begin
            Item.Id := i;
            Item.Insert();
            Row.Id := i;
            Row.Status := i mod 2;
            Row.Insert();
        end;
        Commit();
        Log.Take();
    end;

    local procedure Run(Write: Text; Reader: Text)
    var
        Rep: Report "NFG Origin";
    begin
        Seed();
        Rep.Set(Write, Reader);
        Rep.Run();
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
    procedure ItemHandler(var P: TestRequestPage "NFG Origin Request")
    begin
        P.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure RowHandler(var P: TestRequestPage "NFG Matrix Request")
    begin
        if CancelNext then begin
            CancelNext := false;
            P.Cancel().Invoke();
            exit;
        end;
        // Not the value: BC shows an option filter as its number here, main and the head as its name.
        Log.Add('page filters status ' + Format(P.Row.GetFilter(Status) <> ''));
        P.OK().Invoke();
    end;

    [Test]
    [HandlerFunctions('RowHandler')]
    procedure RequestPageTwiceNothing()
    begin
        AskTwice('');
    end;

    [Test]
    [HandlerFunctions('ItemHandler')]
    procedure SetViewSameRequestParameters()
    begin
        Run('view-same', 'request');
        // Refused on main too: a filter of code in group 2.
        Verify('');
    end;

    [Test]
    [HandlerFunctions('ItemHandler')]
    procedure SetViewOtherRequestParameters()
    begin
        Run('view-other', 'request');
        // Refused on main too: a filter of code in group 2.
        Verify('');
    end;

    [Test]
    [HandlerFunctions('ItemHandler')]
    procedure SetRecFilterSameRequestParameters()
    begin
        Run('rec-same', 'request');
        // Refused on main too: a filter of code in group 2.
        Verify('');
    end;

    [Test]
    [HandlerFunctions('ItemHandler')]
    procedure SetRecFilterOtherRequestParameters()
    begin
        Run('rec-other', 'request');
        // Refused on main too: a filter of code in group 2.
        Verify('');
    end;

    local procedure AskTwice(How: Text)
    var
        Row: Record "NFG Row";
        Rep: Report "NFG Matrix Request";
    begin
        Seed();
        Log.Add(Format(StrLen(Rep.RunRequestPage())));
        Row.FilterGroup(2);
        case How of
            'identical':
                Row.SetRange(Status, Row.Status::Released);
            'different':
                Row.SetRange(Status, Row.Status::Open);
        end;
        Row.FilterGroup(0);
        case How of
            'identical', 'different':
                Rep.SetTableView(Row);
            'procedure':
                Rep.Put('Open');
            'procedure identical':
                Rep.Put('Released');
        end;
        Log.Add(Format(StrLen(Rep.RunRequestPage())));
        // BC raises "The object has been run" at the second call (corpus PR 2708). With nothing in between main answers again, and so
        // does this branch; the others are refused, as on main.
        Verify('page filters status Yes; 193; page filters status Yes; 193; ');
    end;

    [Test]
    [HandlerFunctions('RowHandler')]
    procedure RequestPageTwiceIdenticalSetTableView()
    begin
        AskTwice('identical');
    end;

    [Test]
    [HandlerFunctions('RowHandler')]
    procedure RequestPageTwiceDifferentSetTableView()
    begin
        AskTwice('different');
    end;

    [Test]
    [HandlerFunctions('RowHandler')]
    procedure RequestPageTwiceReportProcedure()
    begin
        AskTwice('procedure');
    end;

    [Test]
    [HandlerFunctions('RowHandler')]
    procedure RequestPageTwiceReportProcedureIdentical()
    begin
        AskTwice('procedure identical');
    end;

    // A cancelled request page keeps the instance of the report, and with it what its start changed.
    // Main's answers: BC 28.5 raises "The object has been run" at the second call, after a cancelled page too (corpus PR 2708,
    // Report_SecondCallAfterCancelledRunRequestPage_ObjectHasBeenRun).
    local procedure AskCancelled(var Rep: Report "NFG Matrix Request"; Write: Text)
    begin
        Seed();
        if Write <> '' then
            Rep.Put(Write);
        CancelNext := true;
        Log.Add('cancelled ' + Format(StrLen(Rep.RunRequestPage())));
    end;

    [Test]
    [HandlerFunctions('RowHandler')]
    procedure CancelledPageThenParameters()
    var
        Rep: Report "NFG Matrix Request";
    begin
        AskCancelled(Rep, '');
        Log.Add(Format(StrLen(Rep.RunRequestPage())));
        Verify('cancelled 0; page filters status Yes; 193; ');
    end;

    [Test]
    [HandlerFunctions('RowHandler')]
    procedure ReportProcedureCancelledPageThenParameters()
    var
        Rep: Report "NFG Matrix Request";
    begin
        AskCancelled(Rep, 'Open');
        Log.Add(Format(StrLen(Rep.RunRequestPage())));
        Verify('cancelled 0; page filters status Yes; 193; ');
    end;

    [Test]
    [HandlerFunctions('RowHandler')]
    procedure CancelledPageThenResetThenParameters()
    var
        Rep: Report "NFG Matrix Request";
    begin
        AskCancelled(Rep, 'Open');
        Rep.ClearItem();
        Log.Add(Format(StrLen(Rep.RunRequestPage())));
        Verify('cancelled 0; page filters status Yes; 193; ');
    end;

    [Test]
    [HandlerFunctions('RowHandler')]
    procedure CancelledPageThenSetTableViewThenParameters()
    var
        Row: Record "NFG Row";
        Rep: Report "NFG Matrix Request";
    begin
        AskCancelled(Rep, 'Open');
        Rep.SetTableView(Row);
        Log.Add(Format(StrLen(Rep.RunRequestPage())));
        Verify('cancelled 0; page filters status Yes; 193; ');
    end;

    [Test]
    [HandlerFunctions('RowHandler')]
    procedure ReportProcedureCancelledPageThenRun()
    var
        Rep: Report "NFG Matrix Request";
    begin
        AskCancelled(Rep, 'Open');
        Rep.UseRequestPage(false);
        Rep.Run();
        Verify('cancelled 0; ');
    end;
}
