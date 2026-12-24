codeunit 70976 "NFG Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NFG Log";

    local procedure Seed()
    var
        Row: Record "NFG Row";
        Line: Record "NFG Line";
        i: Integer;
        j: Integer;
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
            for j := 1 to 3 do begin
                Line."Row Id" := i;
                Line.Id := j;
                Line.Insert();
            end;
        end;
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

    [PageHandler]
    procedure ListHandler(var P: TestPage "NFG List")
    begin
        P.Last();
        Log.Add('shown last ' + P.Id.Value());
    end;

    [PageHandler]
    procedure ViewListHandler(var P: TestPage "NFG View List")
    begin
        P.Last();
        Log.Add('shown last ' + P.Id.Value());
    end;

    [RequestPageHandler]
    procedure RequestHandler(var P: TestRequestPage "NFG Request")
    begin
        // Not the value: BC shows an option filter as its number here, main and the head as its name.
        Log.Add('request filters status ' + Format(P.Row.GetFilter(Status) <> '') + ', amt ' + Format(P.Row.GetFilter(Amt) <> ''));
        P.OK().Invoke();
    end;

    [Test]
    procedure Plain()
    var
        Rep: Report "NFG Report";
    begin
        Seed();
        Rep.SetMode('plain');
        Rep.Run();
        Verify('prereport 2={Status: Released} n=3 key=Kind,Id; row 5; row 3; row 1; ' +
            'post 2={Status: Released} n=3 key=Kind,Id; ');
    end;

    [Test]
    procedure Narrow()
    var
        Rep: Report "NFG Report";
    begin
        Seed();
        Rep.SetMode('narrow');
        Rep.Run();
        Verify('prereport 2={Status: Released} n=3 key=Kind,Id; row 4; row 2; post 2={Status: Open} n=2 key=Kind,Id; ');
    end;

    [Test]
    procedure Clear()
    var
        Rep: Report "NFG Report";
    begin
        Seed();
        Rep.SetMode('clear');
        Rep.Run();
        Verify('prereport 2={Status: Released} n=3 key=Kind,Id; row 5; row 4; row 3; row 2; row 1; post n=5 key=Kind,Id; ');
    end;

    [Test]
    procedure Other()
    var
        Rep: Report "NFG Report";
    begin
        Seed();
        Rep.SetMode('other');
        Rep.Run();
        Verify('prereport 2={Status: Released} n=3 key=Kind,Id; row 5; row 3; ' +
            'post 2={Status: Released, Amt: >20} n=2 key=Kind,Id; ');
    end;

    [Test]
    procedure Reset()
    var
        Rep: Report "NFG Report";
    begin
        Seed();
        Rep.SetMode('reset');
        Rep.Run();
        Verify('prereport 2={Status: Released} n=3 key=Kind,Id; row 1; row 2; row 3; row 4; row 5; post n=5 key=Id; ');
    end;

    [Test]
    procedure Setview()
    var
        Rep: Report "NFG Report";
    begin
        Seed();
        Rep.SetMode('setview');
        Rep.Run();
        Verify('prereport 2={Status: Released} n=3 key=Kind,Id; row 3; row 5; ' +
            'post 0={Amt: >20} 2={Status: Released} n=2 key=Id; ');
    end;

    [Test]
    procedure VarParameter()
    var
        Rep: Report "NFG Report";
    begin
        Seed();
        Rep.SetMode('var');
        Rep.Run();
        Verify('prereport 2={Status: Released} n=3 key=Kind,Id; row 5; var 2={Status: Released} n=3 key=Kind,Id; row 3; ' +
            'row 1; post 2={Status: Released} n=3 key=Kind,Id; ');
    end;

    [Test]
    procedure Copy()
    var
        Rep: Report "NFG Report";
    begin
        Seed();
        Rep.SetMode('copy');
        Rep.Run();
        Verify('prereport 2={Status: Released} n=3 key=Kind,Id; row 5; copy 2={Status: Released} n=3 key=Kind,Id; row 3; ' +
            'row 1; post 2={Status: Released} n=3 key=Kind,Id; ');
    end;

    [Test]
    procedure Copyfilters()
    var
        Rep: Report "NFG Report";
    begin
        Seed();
        Rep.SetMode('copyfilters');
        Rep.Run();
        Verify('prereport 2={Status: Released} n=3 key=Kind,Id; row 5; copyfilters 2={Status: Released} n=3 key=Id; row 3; ' +
            'row 1; post 2={Status: Released} n=3 key=Kind,Id; ');
    end;

    [Test]
    procedure Assign()
    var
        Rep: Report "NFG Report";
    begin
        Seed();
        Rep.SetMode('assign');
        Rep.Run();
        Verify('prereport 2={Status: Released} n=3 key=Kind,Id; row 5; assign n=5 key=Id; row 3; row 1; ' +
            'post 2={Status: Released} n=3 key=Kind,Id; ');
    end;

    [Test]
    procedure Ref()
    var
        Rep: Report "NFG Report";
    begin
        Seed();
        Rep.SetMode('ref');
        Rep.Run();
        Verify('prereport 2={Status: Released} n=3 key=Kind,Id; row 5; ref 2={Status: Released} n=3; row 3; row 1; ' +
            'post 2={Status: Released} n=3 key=Kind,Id; ');
    end;

    [Test]
    procedure Codeunit()
    var
        Rep: Report "NFG Report";
    begin
        Seed();
        Rep.SetMode('codeunit');
        Rep.Run();
        Verify('prereport 2={Status: Released} n=3 key=Kind,Id; row 5; codeunit 2={Status: Released} n=3 key=Kind,Id; row 3; ' +
            'row 1; post 2={Status: Released} n=3 key=Kind,Id; ');
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure Page()
    var
        Rep: Report "NFG Report";
    begin
        Seed();
        Rep.SetMode('page');
        Rep.Run();
        Verify('prereport 2={Status: Released} n=3 key=Kind,Id; row 5; page 2={Status: Released} n=3 key=Kind,Id; ' +
            'shown last 1; row 3; row 1; post 2={Status: Released} n=3 key=Kind,Id; ');
    end;

    [Test]
    [HandlerFunctions('ViewListHandler')]
    procedure Viewpage()
    var
        Rep: Report "NFG Report";
    begin
        Seed();
        Rep.SetMode('viewpage');
        Rep.Run();
        Verify('prereport 2={Status: Released} n=3 key=Kind,Id; row 5; page 2={Status: Open|Released, Amt: <40} n=3 key=Id; ' +
            'shown last 3; row 3; row 1; post 2={Status: Released} n=3 key=Kind,Id; ');
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure Pagevar()
    var
        Rep: Report "NFG Report";
    begin
        Seed();
        Rep.SetMode('pagevar');
        Rep.Run();
        Verify('prereport 2={Status: Released} n=3 key=Kind,Id; row 5; page 2={Status: Released} n=3 key=Kind,Id; ' +
            'shown last 1; row 3; row 1; post 2={Status: Released} n=3 key=Kind,Id; ');
    end;

    [Test]
    procedure Second()
    var
        Rep: Report "NFG Report";
    begin
        Seed();
        Rep.SetMode('second');
        Rep.Run();
        Verify('prereport 2={Status: Released} n=3 key=Kind,Id; row 5; second 2={Status: Open|Released, Amt: <40} n=' +
            '3 key=Id; second row 1; second row 2; second row 3; row 3; row 1; post 2={Status: Released} n=3 key=' +
            'Kind,Id; ');
    end;

    [Test]
    procedure Xmlport()
    var
        Rep: Report "NFG Report";
    begin
        Seed();
        Rep.SetMode('xmlport');
        Rep.Run();
        Verify('prereport 2={Status: Released} n=3 key=Kind,Id; row 5; xml <Id>5</Id><Id>3</Id><Id>1</Id>; row 3; row 1; ' +
            'post 2={Status: Released} n=3 key=Kind,Id; ');
    end;

    [Test]
    procedure Nested()
    var
        Rep: Report "NFG Report";
    begin
        Seed();
        Rep.SetMode('nested');
        Rep.Run();
        Verify('prereport 2={Status: Released} n=3 key=Kind,Id; row 5; ' +
            'xml <LineId>1</LineId><Id>1</Id><Id>3</Id><LineId>2</LineId><Id>1</Id><Id>3</Id><LineId>3</LineId><Id>1</Id><Id>3</Id><LineId>1</LineId><Id>1</Id><Id>3</Id><LineId>2</LineId><Id>1</Id><Id>3</Id><LineId>3</LineId><Id>1</Id><Id>3</Id><LineId>1</LineId><Id>1</Id><Id>3</Id><LineId>2</LineId><Id>1</Id><Id>3</Id><LineId>3</LineId><Id>1</Id><Id>3</Id><LineId>1</LineId><Id>1</Id><Id>3</Id><LineId>2</LineId><Id>1</Id><Id>3</Id><LineId>3</LineId><Id>1</Id><Id>3</Id><LineId>1</LineId><Id>1</Id><Id>3</Id><LineId>2</LineId><Id>1</Id><Id>3</Id><LineId>3</LineId><Id>1</Id><Id>3</Id>; ' +
            'row 3; row 1; post 2={Status: Released} n=3 key=Kind,Id; ');
    end;

    [Test]
    procedure NestedCopy()
    var
        Rep: Report "NFG Report";
    begin
        Seed();
        Rep.SetMode('nested-copy');
        Rep.Run();
        Verify('prereport 2={Status: Released} n=3 key=Kind,Id; row 5; ' +
            'xml <LineId>1</LineId><Id>1</Id><Id>3</Id><LineId>2</LineId><Id>1</Id><Id>3</Id><LineId>3</LineId><Id>1</Id><Id>3</Id><LineId>1</LineId><Id>1</Id><Id>3</Id><LineId>2</LineId><Id>1</Id><Id>3</Id><LineId>3</LineId><Id>1</Id><Id>3</Id><LineId>1</LineId><Id>1</Id><Id>3</Id><LineId>2</LineId><Id>1</Id><Id>3</Id><LineId>3</LineId><Id>1</Id><Id>3</Id><LineId>1</LineId><Id>1</Id><Id>3</Id><LineId>2</LineId><Id>1</Id><Id>3</Id><LineId>3</LineId><Id>1</Id><Id>3</Id><LineId>1</LineId><Id>1</Id><Id>3</Id><LineId>2</LineId><Id>1</Id><Id>3</Id><LineId>3</LineId><Id>1</Id><Id>3</Id>; ' +
            'row 3; row 1; post 2={Status: Released} n=3 key=Kind,Id; ');
    end;

    [Test]
    procedure Modify()
    var
        Rep: Report "NFG Report";
    begin
        Seed();
        Rep.SetMode('modify');
        Rep.Run();
        Verify('prereport 2={Status: Released} n=3 key=Kind,Id; row 5; ' +
            'modify rec 2={Status: Released} n=3 key=Kind,Id xrec amt=51; row 3; row 1; ' +
            'post 2={Status: Released} n=3 key=Kind,Id; ');
    end;

    [Test]
    procedure Setrecfilter()
    var
        Rep: Report "NFG Report";
    begin
        Seed();
        Rep.SetMode('setrecfilter');
        Rep.Run();
        Verify('prereport 2={Status: Released} n=3 key=Kind,Id; row 5; ' +
            'setrecfilter 0={Id: 5, Kind: 4} 2={Status: Released} n=1 key=Kind,Id; row 3; row 1; ' +
            'post 2={Status: Released} n=3 key=Kind,Id; ');
    end;

    [Test]
    procedure Modifyall()
    var
        Rep: Report "NFG Report";
    begin
        Seed();
        Rep.SetMode('modifyall');
        Rep.Run();
        Verify('prereport 2={Status: Released} n=3 key=Kind,Id; row 5; modified 3; row 3; row 1; ' +
            'post 2={Status: Released} n=3 key=Kind,Id; ');
    end;

    [Test]
    procedure Getview()
    var
        Rep: Report "NFG Report";
    begin
        Seed();
        Rep.SetMode('getview');
        Rep.Run();
        Verify('prereport 2={Status: Released} n=3 key=Kind,Id; row 5; view VERSION(1) SORTING(Field2,Field1) has=No; row 3; ' +
            'row 1; post 2={Status: Released} n=3 key=Kind,Id; ');
    end;

    [Test]
    procedure Refind()
    var
        Rep: Report "NFG Report";
    begin
        Seed();
        Rep.SetMode('refind');
        Rep.Run();
        Verify('prereport 2={Status: Released} n=3 key=Kind,Id; row 5; last Yes1; row 3; row 1; ' +
            'post 2={Status: Released} n=3 key=Kind,Id; ');
    end;

    [Test]
    procedure XmlportCopy()
    var
        Rep: Report "NFG Report";
    begin
        Seed();
        Rep.SetMode('xmlport-copy');
        Rep.Run();
        Verify('prereport 2={Status: Released} n=3 key=Kind,Id; row 5; xml <Id>5</Id><Id>3</Id><Id>1</Id>; row 3; row 1; ' +
            'post 2={Status: Released} n=3 key=Kind,Id; ');
    end;

    [Test]
    procedure SetTableViewGroup0()
    var
        Rep: Report "NFG Report";
        Row: Record "NFG Row";
    begin
        Seed();
        Row.SetFilter(Id, '>1');
        Rep.SetTableView(Row);
        Rep.Run();
        Verify('prereport 0={Id: >1} 2={Status: Released} n=2 key=Kind,Id; row 5; row 3; ' +
            'post 0={Id: >1} 2={Status: Released} n=2 key=Kind,Id; ');
    end;

    [Test]
    procedure SetTableViewGroup2OtherField()
    var
        Rep: Report "NFG Report";
        Row: Record "NFG Row";
    begin
        Seed();
        Row.FilterGroup(2);
        Row.SetFilter(Amt, '>20');
        Row.FilterGroup(0);
        Rep.SetTableView(Row);
        Rep.SetMode('');
        Rep.Run();
        Verify('prereport 2={Status: Released, Amt: >20} n=2 key=Kind,Id; row 5; row 3; ' +
            'post 2={Status: Released, Amt: >20} n=2 key=Kind,Id; ');
    end;

    [Test]
    procedure SetTableViewGroup2SameField()
    var
        Rep: Report "NFG Report";
        Row: Record "NFG Row";
    begin
        Seed();
        Row.FilterGroup(2);
        Row.SetFilter(Status, '%1|%2', Row.Status::Open, Row.Status::Released);
        Row.FilterGroup(0);
        Rep.SetTableView(Row);
        Rep.SetMode('');
        Rep.Run();
        Verify('prereport 2={Status: Released} n=3 key=Kind,Id; row 5; row 3; row 1; post 2={Status: Released} n=3 k' +
            'ey=Kind,Id; ');
    end;

    [Test]
    procedure SetTableViewGroup2SameFieldSameValue()
    var
        Rep: Report "NFG Report";
        Row: Record "NFG Row";
    begin
        Seed();
        Row.FilterGroup(2);
        Row.SetRange(Status, Row.Status::Released);
        Row.FilterGroup(0);
        Rep.SetTableView(Row);
        Rep.SetMode('');
        Rep.Run();
        Verify('prereport 2={Status: Released} n=3 key=Kind,Id; row 5; row 3; row 1; post 2={Status: Released} n=3 k' +
            'ey=Kind,Id; ');
    end;

    [Test]
    procedure RunTwicePlain()
    var
        Rep: Report "NFG Report";
    begin
        Seed();
        Rep.SetMode('plain');
        Rep.Run();
        Rep.SetMode('plain');
        Rep.Run();
        Verify('prereport 2={Status: Released} n=3 key=Kind,Id; row 5; row 3; row 1; ' +
            'post 2={Status: Released} n=3 key=Kind,Id; prereport 2={Status: Released} n=3 key=Kind,Id; row 5; row 3; ' +
            'row 1; post 2={Status: Released} n=3 key=Kind,Id; ');
    end;

    [Test]
    procedure RunTwiceNarrow()
    var
        Rep: Report "NFG Report";
    begin
        Seed();
        Rep.SetMode('narrow');
        Rep.Run();
        Rep.SetMode('plain');
        Rep.Run();
        Verify('prereport 2={Status: Released} n=3 key=Kind,Id; row 4; row 2; post 2={Status: Open} n=2 key=Kind,Id; ' +
            'prereport 2={Status: Released} n=3 key=Kind,Id; row 5; row 3; row 1; ' +
            'post 2={Status: Released} n=3 key=Kind,Id; ');
    end;

    [Test]
    procedure RunTwiceOther()
    var
        Rep: Report "NFG Report";
    begin
        Seed();
        Rep.SetMode('other');
        Rep.Run();
        Rep.SetMode('plain');
        Rep.Run();
        Verify('prereport 2={Status: Released} n=3 key=Kind,Id; row 5; row 3; ' +
            'post 2={Status: Released, Amt: >20} n=2 key=Kind,Id; prereport 2={Status: Released} n=3 key=Kind,Id; row 5; ' +
            'row 3; row 1; post 2={Status: Released} n=3 key=Kind,Id; ');
    end;

    [Test]
    procedure LinkedChildAndFlowFilter()
    begin
        Seed();
        Report.Run(Report::"NFG Linked");
        Verify('row 1 lines=2; line 2={Row Id: 1|3, Id: 2..} 4={Row Id: 1} n=2; row 2 lines=2; ' +
            'line 2={Row Id: 1|3, Id: 2..} 4={Row Id: 2} n=0; row 3 lines=2; ' +
            'line 2={Row Id: 1|3, Id: 2..} 4={Row Id: 3} n=2; row 4 lines=2; ' +
            'line 2={Row Id: 1|3, Id: 2..} 4={Row Id: 4} n=0; row 5 lines=2; ' +
            'line 2={Row Id: 1|3, Id: 2..} 4={Row Id: 5} n=0; ');
    end;

    [Test]
    procedure TemporaryItem()
    begin
        Seed();
        Report.Run(Report::"NFG Temporary");
        Verify('temp row 1 2={Status: Released} n=2 key=Id; temp row 3 2={Status: Released} n=2 key=Id; ');
    end;

    [Test]
    procedure SortOnlyGroup2()
    var
        Rep: Report "NFG Sort Only";
        Row: Record "NFG Row";
    begin
        Seed();
        Row.FilterGroup(2);
        Row.SetFilter(Amt, '>30');
        Row.FilterGroup(0);
        Rep.SetTableView(Row);
        Rep.Run();
        Verify('row 5 2={Amt: >30} n=2 key=Kind,Id callee n=5 key=Id; row 4 2={Amt: >30} n=2 key=Kind,Id callee n=5 key=Id; ');
    end;

    [Test]
    [HandlerFunctions('RequestHandler')]
    procedure RequestParameters()
    begin
        Seed();
        Log.Add(Report.RunRequestPage(Report::"NFG Request"));
        Verify('request filters status Yes, amt No; ' +
            '<?xml version="1.0" standalone="yes"?><ReportParameters name="NFG Request" id="70968"><DataItems><DataItem name="Row">VERSION(1) SORTING(Field1)</DataItem></DataItems></ReportParameters>; ');
    end;

    [Test]
    [HandlerFunctions('RequestHandler')]
    procedure RequestRun()
    begin
        Seed();
        Report.Run(Report::"NFG Request");
        Verify('request filters status Yes, amt No; pre 2={Status: Released} n=3 key=Id; ');
    end;

    [Test]
    procedure ProcedureGroup2OtherField()
    var
        Rep: Report "NFG Report";
    begin
        Seed();
        Rep.FilterItem(4, '>20');
        Rep.Run();
        Verify('prereport 2={Status: Released} n=3 key=Kind,Id; row 5; row 3; row 1; post 2={Status: Released} n=3 k' +
            'ey=Kind,Id; ');
    end;

    [Test]
    procedure ProcedureGroup2SameField()
    var
        Rep: Report "NFG Report";
    begin
        Seed();
        Rep.FilterItem(3, '0|1');
        Rep.Run();
        Verify('prereport 2={Status: Released} n=3 key=Kind,Id; row 5; row 3; row 1; post 2={Status: Released} n=3 k' +
            'ey=Kind,Id; ');
    end;

    [Test]
    [HandlerFunctions('RequestHandler')]
    procedure RequestParametersThenRun()
    var
        Rep: Report "NFG Request";
        Parameters: Text;
    begin
        Seed();
        Parameters := Rep.RunRequestPage();
        Rep.UseRequestPage(false);
        Rep.Run();
        // Main's answer, which the head keeps: BC raises "The object has been run. Use the function CLEAR(Report)." at Rep.Run()
        // (corpus PR 2708, Report_RunAfterRunRequestPage_ObjectHasBeenRun).
        Verify('request filters status Yes, amt No; pre 2={Status: Released} n=3 key=Id; ');
    end;

    [Test]
    procedure AddedItem()
    begin
        Seed();
        Report.Run(Report::"NFG Extended");
        Verify('added row 5 2={Status: Released} n=3 key=Kind,Id; added row 3 2={Status: Released} n=3 key=Kind,Id; ' +
            'added row 1 2={Status: Released} n=3 key=Kind,Id; ');
    end;

    [Test]
    procedure ModifyUnderGroup0()
    var
        Rep: Report "NFG Report";
        Row: Record "NFG Row";
    begin
        Seed();
        Row.SetRange(Id, 5);
        Rep.SetTableView(Row);
        Rep.SetMode('modify');
        Rep.Run();
        Verify('prereport 0={Id: 5} 2={Status: Released} n=1 key=Kind,Id; row 5; ' +
            'modify rec 0={Id: 5} 2={Status: Released} n=1 key=Kind,Id xrec amt=51; ' +
            'post 0={Id: 5} 2={Status: Released} n=1 key=Kind,Id; ');
    end;
}

// Hand-offs by value, and the shapes that refuse: a codeunit of its own, because a refused test flags the ones after it.
codeunit 70980 "NFG By Value Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NFG Log";

    local procedure Seed()
    var
        Row: Record "NFG Row";
        Line: Record "NFG Line";
        i: Integer;
        j: Integer;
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
            for j := 1 to 3 do begin
                Line."Row Id" := i;
                Line.Id := j;
                Line.Insert();
            end;
        end;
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

    [RequestPageHandler]
    procedure RequestHandler(var P: TestRequestPage "NFG Request")
    begin
        // Not the value: BC shows an option filter as its number here, main and the head as its name.
        Log.Add('request filters status ' + Format(P.Row.GetFilter(Status) <> '') + ', amt ' + Format(P.Row.GetFilter(Amt) <> ''));
        P.OK().Invoke();
    end;

    [Test]
    procedure Value()
    var
        Rep: Report "NFG Report";
    begin
        Seed();
        Rep.SetMode('value');
        Rep.Run();
        Verify('prereport 2={Status: Released} n=3 key=Kind,Id; row 5; callee n=5 key=Id; row 3; row 1; ' +
            'post 2={Status: Released} n=3 key=Kind,Id; ');
    end;

    [Test]
    procedure NarrowValue()
    var
        Rep: Report "NFG Report";
    begin
        Seed();
        Rep.SetMode('narrow-value');
        Rep.Run();
        Verify('prereport 2={Status: Released} n=3 key=Kind,Id; row 4; callee n=5 key=Id; row 2; ' +
            'post 2={Status: Open} n=2 key=Kind,Id; ');
    end;

    [Test]
    procedure OtherValue()
    var
        Rep: Report "NFG Report";
    begin
        Seed();
        Rep.SetMode('other-value');
        Rep.Run();
        Verify('prereport 2={Status: Released} n=3 key=Kind,Id; row 5; callee n=5 key=Id; row 3; ' +
            'post 2={Status: Released, Amt: >20} n=2 key=Kind,Id; ');
    end;

    [Test]
    procedure ClearValue()
    var
        Rep: Report "NFG Report";
    begin
        Seed();
        Rep.SetMode('clear-value');
        Rep.Run();
        Verify('prereport 2={Status: Released} n=3 key=Kind,Id; row 5; callee n=5 key=Id; row 4; row 3; row 2; row 1; ' +
            'post n=5 key=Kind,Id; ');
    end;

    [Test]
    procedure SetTableViewGroup2OtherFieldByValue()
    var
        Rep: Report "NFG Report";
        Row: Record "NFG Row";
    begin
        Seed();
        Row.FilterGroup(2);
        Row.SetFilter(Amt, '>20');
        Row.FilterGroup(0);
        Rep.SetTableView(Row);
        Rep.SetMode('value');
        Rep.Run();
        Verify('prereport 2={Status: Released, Amt: >20} n=2 key=Kind,Id; row 5; callee n=5 key=Id; row 3; ' +
            'post 2={Status: Released, Amt: >20} n=2 key=Kind,Id; ');
    end;

    [Test]
    procedure SetTableViewGroup2SameFieldByValue()
    var
        Rep: Report "NFG Report";
        Row: Record "NFG Row";
    begin
        Seed();
        Row.FilterGroup(2);
        Row.SetFilter(Status, '%1|%2', Row.Status::Open, Row.Status::Released);
        Row.FilterGroup(0);
        Rep.SetTableView(Row);
        Rep.SetMode('value');
        Rep.Run();
        Verify('prereport 2={Status: Released} n=3 key=Kind,Id; row 5; callee n=5 key=Id; row 3; row 1; post 2={Stat' +
            'us: Released} n=3 key=Kind,Id; ');
    end;

    [Test]
    procedure SetTableViewGroup2SameFieldSameValueByValue()
    var
        Rep: Report "NFG Report";
        Row: Record "NFG Row";
    begin
        Seed();
        Row.FilterGroup(2);
        Row.SetRange(Status, Row.Status::Released);
        Row.FilterGroup(0);
        Rep.SetTableView(Row);
        Rep.SetMode('value');
        Rep.Run();
        Verify('prereport 2={Status: Released} n=3 key=Kind,Id; row 5; callee n=5 key=Id; row 3; row 1; post 2={Stat' +
            'us: Released} n=3 key=Kind,Id; ');
    end;

    [Test]
    procedure CopyValue()
    var
        Rep: Report "NFG Report";
    begin
        Seed();
        Rep.SetMode('copy-value');
        Rep.Run();
        Verify('prereport 2={Status: Released} n=3 key=Kind,Id; row 5; callee n=5 key=Id; row 3; row 1; ' +
            'post 2={Status: Released} n=3 key=Kind,Id; ');
    end;

    [Test]
    procedure ValuePre()
    var
        Rep: Report "NFG Report";
    begin
        Seed();
        Rep.SetMode('value-pre');
        Rep.Run();
        // Refused: the text after the hand-off is not measured.
        Verify('');
    end;

    [Test]
    procedure ValueProc()
    var
        Rep: Report "NFG Report";
    begin
        Seed();
        Rep.SetMode('value-proc');
        Rep.Run();
        // Refused: the text after the hand-off is not measured.
        Verify('');
    end;

    [Test]
    procedure EventByValue()
    var
        Rep: Report "NFG Report";
    begin
        Seed();
        Rep.SetMode('event');
        Rep.Run();
        // Refused: the text after the hand-off is not measured.
        Verify('');
    end;

    [Test]
    [HandlerFunctions('RequestHandler')]
    procedure RequestParametersGroup2()
    var
        Rep: Report "NFG Request";
        Row: Record "NFG Row";
    begin
        Seed();
        Row.FilterGroup(2);
        Row.SetFilter(Amt, '>30');
        Row.FilterGroup(0);
        Rep.SetTableView(Row);
        Log.Add(Rep.RunRequestPage());
        // Refused: the text after the hand-off is not measured.
        Verify('');
    end;
}
