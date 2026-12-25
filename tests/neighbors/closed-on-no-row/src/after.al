// What CurrPage.SetSelectionFilter leaves after a page variable's modal page closed on no row, when the variable is handed a
// view (SetTableView) or a record (SetRecord) after the close (al-runner issue 10579).
table 50170 "PN A One"
{
    fields { field(1; "No"; Code[10]) { } field(2; Grp; Code[10]) { } }
    keys { key(PK; "No") { Clustered = true; } }
}
table 50171 "PN A Two"
{
    fields { field(1; "No"; Code[10]) { } field(2; Grp; Code[10]) { } field(3; "Line"; Integer) { } }
    keys { key(PK; "No", "Line") { Clustered = true; } }
}
page 50170 "PN A One"
{
    PageType = List;
    SourceTable = "PN A One";

    layout { area(Content) { repeater(R) { field(No; Rec."No") { ApplicationArea = All; } field(Grp; Rec.Grp) { ApplicationArea = All; } } } }

    procedure Sel(var Line: Record "PN A One")
    begin
        CurrPage.SetSelectionFilter(Line);
    end;
}
page 50171 "PN A Two"
{
    PageType = List;
    SourceTable = "PN A Two";

    layout { area(Content) { repeater(R) { field(No; Rec."No") { ApplicationArea = All; } field(Grp; Rec.Grp) { ApplicationArea = All; } } } }

    procedure Sel(var Line: Record "PN A Two")
    begin
        CurrPage.SetSelectionFilter(Line);
    end;
}
codeunit 50172 "PN A Tests"
{
    Subtype = Test;

    var
        Obs: Text;

    [ModalPageHandler]
    procedure HOne(var P: TestPage "PN A One")
    begin
        Obs += 'first=' + Format(P.First()) + ';';
        P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure HTwo(var P: TestPage "PN A Two")
    begin
        Obs += 'first=' + Format(P.First()) + ';';
        P.Cancel().Invoke();
    end;

    [Test]
    [HandlerFunctions('HOne')]
    procedure K1_C()
    var
        Line: Record "PN A One";
        SelLine: Record "PN A One";
        SetLine: Record "PN A One";
        Pg: Page "PN A One";
        Result: Action;
    begin
        Line.DeleteAll();
        Obs := '';
        Pg.LookupMode(true);
        Result := Pg.RunModal();
        Obs += 'result=' + Format(Result) + ';';
        SetLine.SetRange("No", 'V');
        Pg.SetTableView(SetLine);
        Pg.Sel(SelLine);
        Obs += 'filters={' + SelLine.GetFilters() + '};m=' + Format(SelLine.MarkedOnly()) + ';';
        Obs += 'key=' + SelLine."No" + ';';
        Obs += 'count=' + Format(SelLine.Count()) + ';';
        if Obs <> 'first=No;result=LookupCancel;filters={No: ''''};m=No;key=;count=0;' then
            Error(Obs);
    end;

    [Test]
    [HandlerFunctions('HOne')]
    procedure K1_W()
    var
        Line: Record "PN A One";
        SelLine: Record "PN A One";
        SetLine: Record "PN A One";
        Pg: Page "PN A One";
        Result: Action;
    begin
        Line.DeleteAll();
        Obs := '';
        Pg.LookupMode(true);
        Result := Pg.RunModal();
        Obs += 'result=' + Format(Result) + ';';
        SetLine.SetFilter("No", 'V*');
        Pg.SetTableView(SetLine);
        Pg.Sel(SelLine);
        Obs += 'filters={' + SelLine.GetFilters() + '};m=' + Format(SelLine.MarkedOnly()) + ';';
        Obs += 'key=' + SelLine."No" + ';';
        Obs += 'count=' + Format(SelLine.Count()) + ';';
        if Obs <> 'first=No;result=LookupCancel;filters={No: ''''};m=No;key=;count=0;' then
            Error(Obs);
    end;

    [Test]
    [HandlerFunctions('HOne')]
    procedure K1_R()
    var
        Line: Record "PN A One";
        SelLine: Record "PN A One";
        SetLine: Record "PN A One";
        Pg: Page "PN A One";
        Result: Action;
    begin
        Line.DeleteAll();
        Obs := '';
        Pg.LookupMode(true);
        Result := Pg.RunModal();
        Obs += 'result=' + Format(Result) + ';';
        SetLine.SetRange("No", 'A', 'V');
        Pg.SetTableView(SetLine);
        Pg.Sel(SelLine);
        Obs += 'filters={' + SelLine.GetFilters() + '};m=' + Format(SelLine.MarkedOnly()) + ';';
        Obs += 'key=' + SelLine."No" + ';';
        Obs += 'count=' + Format(SelLine.Count()) + ';';
        if Obs <> 'first=No;result=LookupCancel;filters={No: ''''};m=No;key=;count=0;' then
            Error(Obs);
    end;

    [Test]
    [HandlerFunctions('HOne')]
    procedure K1_CG()
    var
        Line: Record "PN A One";
        SelLine: Record "PN A One";
        SetLine: Record "PN A One";
        Pg: Page "PN A One";
        Result: Action;
    begin
        Line.DeleteAll();
        Obs := '';
        Pg.LookupMode(true);
        Result := Pg.RunModal();
        Obs += 'result=' + Format(Result) + ';';
        SetLine.SetRange("No", 'V');
        SetLine.SetRange(Grp, 'G');
        Pg.SetTableView(SetLine);
        Pg.Sel(SelLine);
        Obs += 'filters={' + SelLine.GetFilters() + '};m=' + Format(SelLine.MarkedOnly()) + ';';
        Obs += 'key=' + SelLine."No" + ';';
        Obs += 'count=' + Format(SelLine.Count()) + ';';
        if Obs <> 'first=No;result=LookupCancel;filters={No: ''''};m=No;key=;count=0;' then
            Error(Obs);
    end;

    [Test]
    [HandlerFunctions('HOne')]
    procedure K1_C_STVthenSR()
    var
        Line: Record "PN A One";
        SelLine: Record "PN A One";
        SetLine: Record "PN A One";
        Pg: Page "PN A One";
        Result: Action;
    begin
        Line.DeleteAll();
        Obs := '';
        Pg.LookupMode(true);
        Result := Pg.RunModal();
        Obs += 'result=' + Format(Result) + ';';
        SetLine.SetRange("No", 'V');
        Pg.SetTableView(SetLine);
        Line."No" := 'K';
        Pg.SetRecord(Line);
        Pg.Sel(SelLine);
        Obs += 'filters={' + SelLine.GetFilters() + '};m=' + Format(SelLine.MarkedOnly()) + ';';
        Obs += 'key=' + SelLine."No" + ';';
        Obs += 'count=' + Format(SelLine.Count()) + ';';
        if Obs <> 'first=No;result=LookupCancel;filters={No: K};m=No;key=;count=0;' then
            Error(Obs);
    end;

    [Test]
    [HandlerFunctions('HOne')]
    procedure K1_WG_STVthenSR()
    var
        Line: Record "PN A One";
        SelLine: Record "PN A One";
        SetLine: Record "PN A One";
        Pg: Page "PN A One";
        Result: Action;
    begin
        Line.DeleteAll();
        Obs := '';
        Pg.LookupMode(true);
        Result := Pg.RunModal();
        Obs += 'result=' + Format(Result) + ';';
        SetLine.SetFilter("No", 'V*');
        SetLine.SetRange(Grp, 'G');
        Pg.SetTableView(SetLine);
        Line."No" := 'K';
        Pg.SetRecord(Line);
        Pg.Sel(SelLine);
        Obs += 'filters={' + SelLine.GetFilters() + '};m=' + Format(SelLine.MarkedOnly()) + ';';
        Obs += 'key=' + SelLine."No" + ';';
        Obs += 'count=' + Format(SelLine.Count()) + ';';
        if Obs <> 'first=No;result=LookupCancel;filters={No: K};m=No;key=;count=0;' then
            Error(Obs);
    end;

    [Test]
    [HandlerFunctions('HOne')]
    procedure K1_C_SRthenSTV()
    var
        Line: Record "PN A One";
        SelLine: Record "PN A One";
        SetLine: Record "PN A One";
        Pg: Page "PN A One";
        Result: Action;
    begin
        Line.DeleteAll();
        Obs := '';
        Pg.LookupMode(true);
        Result := Pg.RunModal();
        Obs += 'result=' + Format(Result) + ';';
        SetLine.SetRange("No", 'V');
        Line."No" := 'K';
        Pg.SetRecord(Line);
        Pg.SetTableView(SetLine);
        Pg.Sel(SelLine);
        Obs += 'filters={' + SelLine.GetFilters() + '};m=' + Format(SelLine.MarkedOnly()) + ';';
        Obs += 'key=' + SelLine."No" + ';';
        Obs += 'count=' + Format(SelLine.Count()) + ';';
        if Obs <> 'first=No;result=LookupCancel;filters={No: K};m=No;key=;count=0;' then
            Error(Obs);
    end;

    [Test]
    [HandlerFunctions('HOne')]
    procedure K1_W_SRthenSTV()
    var
        Line: Record "PN A One";
        SelLine: Record "PN A One";
        SetLine: Record "PN A One";
        Pg: Page "PN A One";
        Result: Action;
    begin
        Line.DeleteAll();
        Obs := '';
        Pg.LookupMode(true);
        Result := Pg.RunModal();
        Obs += 'result=' + Format(Result) + ';';
        SetLine.SetFilter("No", 'V*');
        Line."No" := 'K';
        Pg.SetRecord(Line);
        Pg.SetTableView(SetLine);
        Pg.Sel(SelLine);
        Obs += 'filters={' + SelLine.GetFilters() + '};m=' + Format(SelLine.MarkedOnly()) + ';';
        Obs += 'key=' + SelLine."No" + ';';
        Obs += 'count=' + Format(SelLine.Count()) + ';';
        if Obs <> 'first=No;result=LookupCancel;filters={No: K};m=No;key=;count=0;' then
            Error(Obs);
    end;

    [Test]
    [HandlerFunctions('HOne')]
    procedure K1_C_rowV()
    var
        Line: Record "PN A One";
        SelLine: Record "PN A One";
        SetLine: Record "PN A One";
        Pg: Page "PN A One";
        Result: Action;
    begin
        Line.DeleteAll();
        Obs := '';
        Pg.LookupMode(true);
        Result := Pg.RunModal();
        Obs += 'result=' + Format(Result) + ';';
        Line."No" := 'V';
        Line.Insert();
        SetLine.SetRange("No", 'V');
        Pg.SetTableView(SetLine);
        Pg.Sel(SelLine);
        Obs += 'filters={' + SelLine.GetFilters() + '};m=' + Format(SelLine.MarkedOnly()) + ';';
        Obs += 'key=' + SelLine."No" + ';';
        Obs += 'count=' + Format(SelLine.Count()) + ';';
        if Obs <> 'first=No;result=LookupCancel;filters={No: ''''};m=No;key=;count=0;' then
            Error(Obs);
    end;

    [Test]
    [HandlerFunctions('HOne')]
    procedure K1_AftC_AftW()
    var
        Line: Record "PN A One";
        SelLine: Record "PN A One";
        SetLine: Record "PN A One";
        SetLine2: Record "PN A One";
        Pg: Page "PN A One";
        Result: Action;
    begin
        Line.DeleteAll();
        Obs := '';
        Pg.LookupMode(true);
        Result := Pg.RunModal();
        Obs += 'result=' + Format(Result) + ';';
        SetLine.SetRange("No", 'V');
        Pg.SetTableView(SetLine);
        SetLine2.SetRange("No", 'W');
        Pg.SetTableView(SetLine2);
        Pg.Sel(SelLine);
        Obs += 'filters={' + SelLine.GetFilters() + '};m=' + Format(SelLine.MarkedOnly()) + ';';
        Obs += 'key=' + SelLine."No" + ';';
        Obs += 'count=' + Format(SelLine.Count()) + ';';
        if Obs <> 'first=No;result=LookupCancel;filters={No: ''''};m=No;key=;count=0;' then
            Error(Obs);
    end;

    [Test]
    [HandlerFunctions('HOne')]
    procedure K1_BefG_AftC()
    var
        Line: Record "PN A One";
        SelLine: Record "PN A One";
        SetLine: Record "PN A One";
        Pg: Page "PN A One";
        Result: Action;
    begin
        Line.DeleteAll();
        Obs := '';
        SetLine.SetRange(Grp, 'G');
        Pg.SetTableView(SetLine);
        Pg.LookupMode(true);
        Result := Pg.RunModal();
        Obs += 'result=' + Format(Result) + ';';
        SetLine.SetRange("No", 'V');
        Pg.SetTableView(SetLine);
        Pg.Sel(SelLine);
        Obs += 'filters={' + SelLine.GetFilters() + '};m=' + Format(SelLine.MarkedOnly()) + ';';
        Obs += 'key=' + SelLine."No" + ';';
        Obs += 'count=' + Format(SelLine.Count()) + ';';
        if Obs <> 'first=No;result=LookupCancel;filters={No: ''''};m=No;key=;count=0;' then
            Error(Obs);
    end;

    [Test]
    [HandlerFunctions('HTwo')]
    procedure K2_C()
    var
        Line: Record "PN A Two";
        SelLine: Record "PN A Two";
        SetLine: Record "PN A Two";
        Pg: Page "PN A Two";
        Result: Action;
    begin
        Line.DeleteAll();
        Obs := '';
        Pg.LookupMode(true);
        Result := Pg.RunModal();
        Obs += 'result=' + Format(Result) + ';';
        SetLine.SetRange("No", 'V');
        Pg.SetTableView(SetLine);
        Pg.Sel(SelLine);
        Obs += 'filters={' + SelLine.GetFilters() + '};m=' + Format(SelLine.MarkedOnly()) + ';';
        Obs += 'key=' + StrSubstNo('%1,%2', SelLine."No", SelLine."Line") + ';';
        Obs += 'count=' + Format(SelLine.Count()) + ';';
        if Obs <> 'first=No;result=LookupCancel;filters={No: '''', Line: 0};m=No;key=,0;count=0;' then
            Error(Obs);
    end;

    [Test]
    [HandlerFunctions('HTwo')]
    procedure K2_W()
    var
        Line: Record "PN A Two";
        SelLine: Record "PN A Two";
        SetLine: Record "PN A Two";
        Pg: Page "PN A Two";
        Result: Action;
    begin
        Line.DeleteAll();
        Obs := '';
        Pg.LookupMode(true);
        Result := Pg.RunModal();
        Obs += 'result=' + Format(Result) + ';';
        SetLine.SetFilter("No", 'V*');
        Pg.SetTableView(SetLine);
        Pg.Sel(SelLine);
        Obs += 'filters={' + SelLine.GetFilters() + '};m=' + Format(SelLine.MarkedOnly()) + ';';
        Obs += 'key=' + StrSubstNo('%1,%2', SelLine."No", SelLine."Line") + ';';
        Obs += 'count=' + Format(SelLine.Count()) + ';';
        if Obs <> 'first=No;result=LookupCancel;filters={No: '''', Line: 0};m=No;key=,0;count=0;' then
            Error(Obs);
    end;

    [Test]
    [HandlerFunctions('HTwo')]
    procedure K2_R()
    var
        Line: Record "PN A Two";
        SelLine: Record "PN A Two";
        SetLine: Record "PN A Two";
        Pg: Page "PN A Two";
        Result: Action;
    begin
        Line.DeleteAll();
        Obs := '';
        Pg.LookupMode(true);
        Result := Pg.RunModal();
        Obs += 'result=' + Format(Result) + ';';
        SetLine.SetRange("No", 'A', 'V');
        Pg.SetTableView(SetLine);
        Pg.Sel(SelLine);
        Obs += 'filters={' + SelLine.GetFilters() + '};m=' + Format(SelLine.MarkedOnly()) + ';';
        Obs += 'key=' + StrSubstNo('%1,%2', SelLine."No", SelLine."Line") + ';';
        Obs += 'count=' + Format(SelLine.Count()) + ';';
        if Obs <> 'first=No;result=LookupCancel;filters={No: '''', Line: 0};m=No;key=,0;count=0;' then
            Error(Obs);
    end;

    [Test]
    [HandlerFunctions('HTwo')]
    procedure K2_CG()
    var
        Line: Record "PN A Two";
        SelLine: Record "PN A Two";
        SetLine: Record "PN A Two";
        Pg: Page "PN A Two";
        Result: Action;
    begin
        Line.DeleteAll();
        Obs := '';
        Pg.LookupMode(true);
        Result := Pg.RunModal();
        Obs += 'result=' + Format(Result) + ';';
        SetLine.SetRange("No", 'V');
        SetLine.SetRange(Grp, 'G');
        Pg.SetTableView(SetLine);
        Pg.Sel(SelLine);
        Obs += 'filters={' + SelLine.GetFilters() + '};m=' + Format(SelLine.MarkedOnly()) + ';';
        Obs += 'key=' + StrSubstNo('%1,%2', SelLine."No", SelLine."Line") + ';';
        Obs += 'count=' + Format(SelLine.Count()) + ';';
        if Obs <> 'first=No;result=LookupCancel;filters={No: '''', Line: 0};m=No;key=,0;count=0;' then
            Error(Obs);
    end;

    [Test]
    [HandlerFunctions('HTwo')]
    procedure K2_Line()
    var
        Line: Record "PN A Two";
        SelLine: Record "PN A Two";
        SetLine: Record "PN A Two";
        Pg: Page "PN A Two";
        Result: Action;
    begin
        Line.DeleteAll();
        Obs := '';
        Pg.LookupMode(true);
        Result := Pg.RunModal();
        Obs += 'result=' + Format(Result) + ';';
        SetLine.SetRange("Line", 5);
        Pg.SetTableView(SetLine);
        Pg.Sel(SelLine);
        Obs += 'filters={' + SelLine.GetFilters() + '};m=' + Format(SelLine.MarkedOnly()) + ';';
        Obs += 'key=' + StrSubstNo('%1,%2', SelLine."No", SelLine."Line") + ';';
        Obs += 'count=' + Format(SelLine.Count()) + ';';
        if Obs <> 'first=No;result=LookupCancel;filters={No: '''', Line: 0};m=No;key=,0;count=0;' then
            Error(Obs);
    end;

    [Test]
    [HandlerFunctions('HTwo')]
    procedure K2_Both()
    var
        Line: Record "PN A Two";
        SelLine: Record "PN A Two";
        SetLine: Record "PN A Two";
        Pg: Page "PN A Two";
        Result: Action;
    begin
        Line.DeleteAll();
        Obs := '';
        Pg.LookupMode(true);
        Result := Pg.RunModal();
        Obs += 'result=' + Format(Result) + ';';
        SetLine.SetRange("No", 'V');
        SetLine.SetRange("Line", 5);
        Pg.SetTableView(SetLine);
        Pg.Sel(SelLine);
        Obs += 'filters={' + SelLine.GetFilters() + '};m=' + Format(SelLine.MarkedOnly()) + ';';
        Obs += 'key=' + StrSubstNo('%1,%2', SelLine."No", SelLine."Line") + ';';
        Obs += 'count=' + Format(SelLine.Count()) + ';';
        if Obs <> 'first=No;result=LookupCancel;filters={No: '''', Line: 0};m=No;key=,0;count=0;' then
            Error(Obs);
    end;

    [Test]
    [HandlerFunctions('HTwo')]
    procedure K2_BothG()
    var
        Line: Record "PN A Two";
        SelLine: Record "PN A Two";
        SetLine: Record "PN A Two";
        Pg: Page "PN A Two";
        Result: Action;
    begin
        Line.DeleteAll();
        Obs := '';
        Pg.LookupMode(true);
        Result := Pg.RunModal();
        Obs += 'result=' + Format(Result) + ';';
        SetLine.SetRange("No", 'V');
        SetLine.SetRange("Line", 5);
        SetLine.SetRange(Grp, 'G');
        Pg.SetTableView(SetLine);
        Pg.Sel(SelLine);
        Obs += 'filters={' + SelLine.GetFilters() + '};m=' + Format(SelLine.MarkedOnly()) + ';';
        Obs += 'key=' + StrSubstNo('%1,%2', SelLine."No", SelLine."Line") + ';';
        Obs += 'count=' + Format(SelLine.Count()) + ';';
        if Obs <> 'first=No;result=LookupCancel;filters={No: '''', Line: 0};m=No;key=,0;count=0;' then
            Error(Obs);
    end;

    [Test]
    [HandlerFunctions('HTwo')]
    procedure K2_C_STVthenSR()
    var
        Line: Record "PN A Two";
        SelLine: Record "PN A Two";
        SetLine: Record "PN A Two";
        Pg: Page "PN A Two";
        Result: Action;
    begin
        Line.DeleteAll();
        Obs := '';
        Pg.LookupMode(true);
        Result := Pg.RunModal();
        Obs += 'result=' + Format(Result) + ';';
        SetLine.SetRange("No", 'V');
        Pg.SetTableView(SetLine);
        Line."No" := 'K';
        Line."Line" := 9;
        Pg.SetRecord(Line);
        Pg.Sel(SelLine);
        Obs += 'filters={' + SelLine.GetFilters() + '};m=' + Format(SelLine.MarkedOnly()) + ';';
        Obs += 'key=' + StrSubstNo('%1,%2', SelLine."No", SelLine."Line") + ';';
        Obs += 'count=' + Format(SelLine.Count()) + ';';
        if Obs <> 'first=No;result=LookupCancel;filters={No: K, Line: 9};m=No;key=,0;count=0;' then
            Error(Obs);
    end;

    [Test]
    [HandlerFunctions('HTwo')]
    procedure K2_W_SRthenSTV()
    var
        Line: Record "PN A Two";
        SelLine: Record "PN A Two";
        SetLine: Record "PN A Two";
        Pg: Page "PN A Two";
        Result: Action;
    begin
        Line.DeleteAll();
        Obs := '';
        Pg.LookupMode(true);
        Result := Pg.RunModal();
        Obs += 'result=' + Format(Result) + ';';
        SetLine.SetFilter("No", 'V*');
        Line."No" := 'K';
        Line."Line" := 9;
        Pg.SetRecord(Line);
        Pg.SetTableView(SetLine);
        Pg.Sel(SelLine);
        Obs += 'filters={' + SelLine.GetFilters() + '};m=' + Format(SelLine.MarkedOnly()) + ';';
        Obs += 'key=' + StrSubstNo('%1,%2', SelLine."No", SelLine."Line") + ';';
        Obs += 'count=' + Format(SelLine.Count()) + ';';
        if Obs <> 'first=No;result=LookupCancel;filters={No: K, Line: 9};m=No;key=,0;count=0;' then
            Error(Obs);
    end;

    [Test]
    [HandlerFunctions('HTwo')]
    procedure K2_BothG_STVthenSR()
    var
        Line: Record "PN A Two";
        SelLine: Record "PN A Two";
        SetLine: Record "PN A Two";
        Pg: Page "PN A Two";
        Result: Action;
    begin
        Line.DeleteAll();
        Obs := '';
        Pg.LookupMode(true);
        Result := Pg.RunModal();
        Obs += 'result=' + Format(Result) + ';';
        SetLine.SetRange("No", 'V');
        SetLine.SetRange("Line", 5);
        SetLine.SetRange(Grp, 'G');
        Pg.SetTableView(SetLine);
        Line."No" := 'K';
        Line."Line" := 9;
        Pg.SetRecord(Line);
        Pg.Sel(SelLine);
        Obs += 'filters={' + SelLine.GetFilters() + '};m=' + Format(SelLine.MarkedOnly()) + ';';
        Obs += 'key=' + StrSubstNo('%1,%2', SelLine."No", SelLine."Line") + ';';
        Obs += 'count=' + Format(SelLine.Count()) + ';';
        if Obs <> 'first=No;result=LookupCancel;filters={No: K, Line: 9};m=No;key=,0;count=0;' then
            Error(Obs);
    end;

    [Test]
    [HandlerFunctions('HOne')]
    procedure K1_BefC_AftW()
    var
        Line: Record "PN A One";
        SelLine: Record "PN A One";
        SetLine: Record "PN A One";
        SetLine2: Record "PN A One";
        Pg: Page "PN A One";
        Result: Action;
    begin
        Line.DeleteAll();
        Obs := '';
        SetLine.SetRange("No", 'V');
        Pg.SetTableView(SetLine);
        Pg.LookupMode(true);
        Result := Pg.RunModal();
        Obs += 'result=' + Format(Result) + ';';
        SetLine2.SetRange("No", 'W');
        Pg.SetTableView(SetLine2);
        Pg.Sel(SelLine);
        Obs += 'filters={' + SelLine.GetFilters() + '};m=' + Format(SelLine.MarkedOnly()) + ';';
        Obs += 'key=' + SelLine."No" + ';';
        Obs += 'count=' + Format(SelLine.Count()) + ';';
        if Obs <> 'first=No;result=LookupCancel;filters={No: V};m=No;key=;count=0;' then
            Error(Obs);
    end;

    [Test]
    [HandlerFunctions('HOne')]
    procedure K1_BefW_AftC()
    var
        Line: Record "PN A One";
        SelLine: Record "PN A One";
        SetLine: Record "PN A One";
        Pg: Page "PN A One";
        Result: Action;
    begin
        Line.DeleteAll();
        Obs := '';
        SetLine.SetFilter("No", 'V*');
        Pg.SetTableView(SetLine);
        Pg.LookupMode(true);
        Result := Pg.RunModal();
        Obs += 'result=' + Format(Result) + ';';
        SetLine.SetRange("No", 'V');
        Pg.SetTableView(SetLine);
        Pg.Sel(SelLine);
        Obs += 'filters={' + SelLine.GetFilters() + '};m=' + Format(SelLine.MarkedOnly()) + ';';
        Obs += 'key=' + SelLine."No" + ';';
        Obs += 'count=' + Format(SelLine.Count()) + ';';
        if Obs <> 'first=No;result=LookupCancel;filters={No: ''''};m=No;key=;count=0;' then
            Error(Obs);
    end;

    [Test]
    [HandlerFunctions('HOne')]
    procedure K1_BefC_AftSR()
    var
        Line: Record "PN A One";
        SelLine: Record "PN A One";
        SetLine: Record "PN A One";
        Pg: Page "PN A One";
        Result: Action;
    begin
        Line.DeleteAll();
        Obs := '';
        SetLine.SetRange("No", 'V');
        Pg.SetTableView(SetLine);
        Pg.LookupMode(true);
        Result := Pg.RunModal();
        Obs += 'result=' + Format(Result) + ';';
        Line."No" := 'K';
        Pg.SetRecord(Line);
        Pg.Sel(SelLine);
        Obs += 'filters={' + SelLine.GetFilters() + '};m=' + Format(SelLine.MarkedOnly()) + ';';
        Obs += 'key=' + SelLine."No" + ';';
        Obs += 'count=' + Format(SelLine.Count()) + ';';
        if Obs <> 'first=No;result=LookupCancel;filters={No: K};m=No;key=;count=0;' then
            Error(Obs);
    end;
}
