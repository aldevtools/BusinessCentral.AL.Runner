// The matrix of maintainer review round 1: which filters a data item starts with when a SetTableView, a procedure of the report or
// another report's view met its DataItemTableView in group 2, with and without a write in group 2 afterwards, and after an
// earlier run. The expected texts are Business Central's (corpus PR 2708).
report 70990 "NFG Matrix"
{
    UseRequestPage = false;
    ProcessingOnly = true;
    dataset
    {
        dataitem(Row; "NFG Row")
        {
            DataItemTableView = sorting(Id) where(Status = const(Released), Amt = filter(< 40), Id = filter(1 .. 4));
            trigger OnPreDataItem()
            begin
                if Rows then
                    Log.Add('pre ' + Log.Groups(Row));
                if Write <> '' then begin
                    Row.FilterGroup(2);
                    Row.SetFilter(Amt, Write);
                    Row.FilterGroup(0);
                    Log.Add('written ' + Log.Groups(Row));
                end;
            end;

            trigger OnAfterGetRecord()
            begin
                Log.Add('row ' + Format(Id));
            end;
        }
    }
    trigger OnInitReport()
    begin
        Rows := true;
    end;

    var
        Log: Codeunit "NFG Log";
        Write: Text;
        Rows: Boolean;

    procedure SetWrite(V: Text)
    begin
        Write := V;
    end;

    procedure Put(G: Integer; FieldNo: Integer; V: Text)
    begin
        Row.FilterGroup(G);
        case FieldNo of
            1: Row.SetFilter(Id, V);
            3: Row.SetFilter(Status, V);
            4: Row.SetFilter(Amt, V);
            2: Row.SetFilter(Kind, V);
        end;
        Row.FilterGroup(0);
    end;
}

report 70991 "NFG Matrix Temp"
{
    UseRequestPage = false;
    ProcessingOnly = true;
    dataset
    {
        dataitem(Row; "NFG Row")
        {
            UseTemporary = true;
            DataItemTableView = sorting(Id) where(Status = const(Released));
            trigger OnAfterGetRecord()
            begin
                Log.Add('temp row ' + Format(Id) + ' ' + Log.Groups(Row));
            end;
        }
    }
    trigger OnPreReport()
    var
        i: Integer;
    begin
        for i := 1 to 5 do begin
            Row.Id := i;
            Row.Status := i mod 2;
            Row.Amt := 10 * i;
            Row.Insert();
        end;
    end;

    var
        Log: Codeunit "NFG Log";

    procedure Put()
    begin
        Row.FilterGroup(2);
        Row.SetFilter(Amt, '>20');
        Row.FilterGroup(0);
    end;
}

report 70996 "NFG Temp Unread"
{
    UseRequestPage = false;
    ProcessingOnly = true;
    dataset
    {
        dataitem(Row; "NFG Row")
        {
            UseTemporary = true;
            DataItemTableView = sorting(Id) where(Status = const(Released));
            trigger OnAfterGetRecord()
            begin
                Log.Add('unread ' + Format(Id));
            end;
        }
    }
    trigger OnPreReport()
    var
        i: Integer;
    begin
        for i := 1 to 5 do begin
            Row.Id := i;
            Row.Status := i mod 2;
            Row.Insert();
        end;
    end;

    var
        Log: Codeunit "NFG Log";
}

report 70993 "NFG Matrix From"
{
    UseRequestPage = false;
    ProcessingOnly = true;
    dataset
    {
        dataitem(Row; "NFG Row")
        {
            DataItemTableView = sorting(Id) where(Status = const(Released), Amt = filter(< 40));
            trigger OnPreDataItem()
            var
                M: Report "NFG Matrix";
            begin
                Log.Add('from ' + Log.Groups(Row));
                M.SetTableView(Row);
                M.Run();
                CurrReport.Break();
            end;
        }
    }
    var
        Log: Codeunit "NFG Log";
}

codeunit 70994 "NFG Matrix Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NFG Log";

    local procedure Seed()
    var
        Row: Record "NFG Row";
        Line: Record "NFG Line";
        i: Integer;
    begin
        Row.DeleteAll();
        Line.DeleteAll();
        for i := 1 to 5 do begin
            Row.Init();
            Row.Id := i;
            Row.Kind := Format(9 - i);
            Row.Status := i mod 2;
            Row.Amt := 10 * i;
            Row.Insert();
        end;
        Line."Row Id" := 1;
        Line.Id := 1;
        Line.Insert();
        Commit();
        Log.Take();
    end;

    local procedure Verify(Expected: Text)
    var
        Actual: Text;
    begin
        Actual := Log.Take();
        if Actual <> Expected then
            Error('%1', Actual);
    end;

    local procedure Caller(Group: Integer; StatusFilter: Text; AmtFilter: Text; KindFilter: Text; IdFilter: Text; Write: Text)
    var
        Row: Record "NFG Row";
        Rep: Report "NFG Matrix";
    begin
        Seed();
        Row.FilterGroup(Group);
        if StatusFilter <> '' then
            Row.SetFilter(Status, StatusFilter);
        if AmtFilter <> '' then
            Row.SetFilter(Amt, AmtFilter);
        if KindFilter <> '' then
            Row.SetFilter(Kind, KindFilter);
        if IdFilter <> '' then
            Row.SetFilter(Id, IdFilter);
        Row.FilterGroup(0);
        Rep.SetTableView(Row);
        Rep.SetWrite(Write);
        Rep.Run();
    end;

    local procedure ReportProcedure(Group: Integer; StatusFilter: Text; AmtFilter: Text; KindFilter: Text; IdFilter: Text; Write: Text)
    var
        Rep: Report "NFG Matrix";
    begin
        Seed();
        if StatusFilter <> '' then
            Rep.Put(Group, 3, StatusFilter);
        if AmtFilter <> '' then
            Rep.Put(Group, 4, AmtFilter);
        if KindFilter <> '' then
            Rep.Put(Group, 2, KindFilter);
        if IdFilter <> '' then
            Rep.Put(Group, 1, IdFilter);
        Rep.SetWrite(Write);
        Rep.Run();
    end;

    [Test]
    procedure SetTableViewNoOverlap()
    begin
        Caller(2, '', '', '', '', '');
        Verify('pre 2={Id: 1..4, Status: Released, Amt: <40} n=2 key=Id; row 1; row 3; ');
    end;

    [Test]
    procedure SetTableViewNoOverlapThenWrite()
    begin
        Caller(2, '', '', '', '', '>20');
        Verify('pre 2={Id: 1..4, Status: Released, Amt: <40} n=2 key=Id; written 2={Id: 1..4, Status: Released, Amt: >20} n=1 key=Id; row 3; ');
    end;

    [Test]
    procedure SetTableViewOtherField()
    begin
        Caller(2, '', '', '<>8', '', '');
        Verify('pre 2={Id: 1..4, Kind: <>8, Status: Released, Amt: <40} n=1 key=Id; row 3; ');
    end;

    [Test]
    procedure SetTableViewOtherFieldThenWrite()
    begin
        Caller(2, '', '', '<>8', '', '>20');
        Verify('pre 2={Id: 1..4, Kind: <>8, Status: Released, Amt: <40} n=1 key=Id; written 2={Id: 1..4, Kind: <>8, Status: Released, Amt: >20} n=1 key=Id; row 3; ');
    end;

    [Test]
    procedure SetTableViewIdenticalFilter()
    begin
        Caller(2, 'Released', '', '', '', '');
        Verify('pre 2={Id: 1..4, Status: Released, Amt: <40} n=2 key=Id; row 1; row 3; ');
    end;

    [Test]
    procedure SetTableViewDifferentFilter()
    begin
        Caller(2, 'Open|Released', '', '', '', '');
        Verify('pre 2={Id: 1..4, Status: Released, Amt: <40} n=2 key=Id; row 1; row 3; ');
    end;

    [Test]
    procedure SetTableViewNarrowerFilterThenWrite()
    begin
        Caller(2, '', '>10', '', '', '>20');
        Verify('pre 2={Id: 1..4, Status: Released, Amt: <40} n=2 key=Id; written 2={Id: 1..4, Status: Released, Amt: >20} n=1 key=Id; row 3; ');
    end;

    [Test]
    procedure SetTableViewTwoOverlapsAndOtherField()
    begin
        Caller(2, 'Open', '>10', '<>8', '', '');
        Verify('pre 2={Id: 1..4, Kind: <>8, Status: Released, Amt: <40} n=1 key=Id; row 3; ');
    end;

    [Test]
    procedure SetTableViewEveryFieldOverlaps()
    begin
        Caller(2, 'Open', '>10', '', '3..5', '');
        Verify('pre 2={Id: 1..4, Status: Released, Amt: <40} n=2 key=Id; row 1; row 3; ');
    end;

    [Test]
    procedure SetTableViewSameFieldGroup0()
    begin
        Caller(0, 'Open', '>10', '', '', '');
        Verify('pre 0={Status: Open, Amt: >10} 2={Id: 1..4, Status: Released, Amt: <40} n=0 key=Id; ');
    end;

    [Test]
    procedure SetTableViewSameFieldGroup5()
    begin
        Caller(5, '', '>10', '', '', '');
        Verify('pre 2={Id: 1..4, Status: Released, Amt: <40} 5={Amt: >10} n=1 key=Id; row 3; ');
    end;

    [Test]
    procedure ReportProcedureOtherField()
    begin
        ReportProcedure(2, '', '', '<>8', '', '');
        Verify('pre 2={Id: 1..4, Status: Released, Amt: <40} n=2 key=Id; row 1; row 3; ');
    end;

    [Test]
    procedure ReportProcedureOtherFieldThenWrite()
    begin
        ReportProcedure(2, '', '', '<>8', '', '>20');
        Verify('pre 2={Id: 1..4, Status: Released, Amt: <40} n=2 key=Id; written 2={Id: 1..4, Status: Released, Amt: >20} n=1 key=Id; row 3; ');
    end;

    [Test]
    procedure ReportProcedureIdenticalFilter()
    begin
        ReportProcedure(2, 'Released', '', '', '', '');
        Verify('pre 2={Id: 1..4, Status: Released, Amt: <40} n=2 key=Id; row 1; row 3; ');
    end;

    [Test]
    procedure ReportProcedureDifferentFilter()
    begin
        ReportProcedure(2, 'Open|Released', '', '', '', '');
        Verify('pre 2={Id: 1..4, Status: Released, Amt: <40} n=2 key=Id; row 1; row 3; ');
    end;

    [Test]
    procedure ReportProcedureNarrowerFilterThenWrite()
    begin
        ReportProcedure(2, '', '>10', '', '', '>20');
        Verify('pre 2={Id: 1..4, Status: Released, Amt: <40} n=2 key=Id; written 2={Id: 1..4, Status: Released, Amt: >20} n=1 key=Id; row 3; ');
    end;

    [Test]
    procedure ReportProcedureTwoOverlapsAndOtherField()
    begin
        ReportProcedure(2, 'Open', '>10', '<>8', '', '');
        Verify('pre 2={Id: 1..4, Status: Released, Amt: <40} n=2 key=Id; row 1; row 3; ');
    end;

    [Test]
    procedure ReportProcedureEveryFieldOverlaps()
    begin
        ReportProcedure(2, 'Open', '>10', '', '3..5', '');
        Verify('pre 2={Id: 1..4, Status: Released, Amt: <40} n=2 key=Id; row 1; row 3; ');
    end;

    [Test]
    procedure ReportProcedureSameFieldGroup0()
    begin
        ReportProcedure(0, 'Open', '>10', '', '', '');
        Verify('pre 2={Id: 1..4, Status: Released, Amt: <40} n=2 key=Id; row 1; row 3; ');
    end;

    [Test]
    procedure ViewHandedFromAnotherReport()
    begin
        Seed();
        Report.Run(Report::"NFG Matrix From");
        Verify('from 2={Status: Released, Amt: <40} n=2 key=Id; pre 2={Id: 1..4, Status: Released, Amt: <40} n=2 key=Id; row 1; row 3; ');
    end;

    [Test]
    procedure SetTableViewThenReportProcedure()
    var
        Row: Record "NFG Row";
        Rep: Report "NFG Matrix";
    begin
        Seed();
        Row.FilterGroup(2);
        Row.SetFilter(Kind, '<>8');
        Row.FilterGroup(0);
        Rep.SetTableView(Row);
        Rep.Put(2, 2, '<>6');
        Rep.Run();
        Verify('pre 2={Id: 1..4, Kind: <>8, Status: Released, Amt: <40} n=1 key=Id; row 3; ');
    end;

    local procedure Twice(How: Text)
    var
        Row: Record "NFG Row";
        Rep: Report "NFG Matrix";
    begin
        Seed();
        Rep.Run();
        Row.FilterGroup(2);
        case How of
            'identical':
                Row.SetFilter(Amt, '<40');
            'different':
                Row.SetFilter(Amt, '>10');
        end;
        Row.FilterGroup(0);
        if How = 'procedure' then
            Rep.Put(2, 4, '>10')
        else
            Rep.SetTableView(Row);
        Rep.Run();
        Verify('pre 2={Id: 1..4, Status: Released, Amt: <40} n=2 key=Id; row 1; row 3; ' +
            'pre 2={Id: 1..4, Status: Released, Amt: <40} n=2 key=Id; row 1; row 3; ');
    end;

    [Test]
    procedure RunTwiceIdenticalSetTableView()
    begin
        Twice('identical');
    end;

    [Test]
    procedure RunTwiceDifferentSetTableView()
    begin
        Twice('different');
    end;

    [Test]
    procedure RunTwiceReportProcedure()
    begin
        Twice('procedure');
    end;

    [Test]
    procedure TemporaryItemSetTableView()
    var
        Row: Record "NFG Row";
        Rep: Report "NFG Matrix Temp";
    begin
        Seed();
        Row.FilterGroup(2);
        Row.SetFilter(Amt, '>20');
        Row.FilterGroup(0);
        Rep.SetTableView(Row);
        Rep.Run();
        Verify('temp row 3 2={Status: Released, Amt: >20} n=2 key=Id; temp row 5 2={Status: Released, Amt: >20} n=2 key=Id; ');
    end;

    [Test]
    procedure TemporaryItemReportProcedure()
    var
        Rep: Report "NFG Matrix Temp";
    begin
        Seed();
        Rep.Put();
        Rep.Run();
        Verify('temp row 1 2={Status: Released} n=3 key=Id; temp row 3 2={Status: Released} n=3 key=Id; ' +
            'temp row 5 2={Status: Released} n=3 key=Id; ');
    end;

    [Test]
    procedure AddedItemSetTableView()
    var
        Row: Record "NFG Row";
        Rep: Report "NFG Extended";
    begin
        Seed();
        Row.FilterGroup(2);
        Row.SetFilter(Amt, '>20');
        Row.FilterGroup(0);
        Rep.SetTableView(Row);
        Rep.Run();
        Verify('added row 5 2={Status: Released, Amt: >20} n=2 key=Kind,Id; added row 3 2={Status: Released, Amt: >20} n=2 key=Kind,Id; ');
    end;

    // No method reads filter group 2 of the temporary item: the rows do not depend on the group, so the pass stays clean.
    [Test]
    procedure TemporaryItemNotRead()
    begin
        Seed();
        Report.Run(Report::"NFG Temp Unread");
        Verify('unread 1; unread 3; unread 5; ');
    end;
}
