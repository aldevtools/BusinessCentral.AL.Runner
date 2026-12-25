table 50160 "PN F One"
{
    fields { field(1; "No"; Code[10]) { } field(2; Grp; Code[10]) { } }
    keys { key(PK; "No") { Clustered = true; } }
}

table 50161 "PN F Two"
{
    fields { field(1; "No"; Code[10]) { } field(2; Grp; Code[10]) { } field(3; "Line"; Integer) { } }
    keys { key(PK; "No", "Line") { Clustered = true; } }
}

page 50160 "PN F PL"
{
    PageType = List;
    SourceTable = "PN F One";

    layout { area(Content) { repeater(R) { field(No; Rec."No") { ApplicationArea = All; } field(Grp; Rec.Grp) { ApplicationArea = All; } } } }

    procedure Sel(var Line: Record "PN F One")
    begin
        CurrPage.SetSelectionFilter(Line);
    end;
}

page 50161 "PN F K2"
{
    PageType = List;
    SourceTable = "PN F Two";

    layout { area(Content) { repeater(R) { field(No; Rec."No") { ApplicationArea = All; } field(Grp; Rec.Grp) { ApplicationArea = All; } } } }

    procedure Sel(var Line: Record "PN F Two")
    begin
        CurrPage.SetSelectionFilter(Line);
    end;
}

page 50162 "PN F VG"
{
    PageType = List;
    SourceTable = "PN F One";
    SourceTableView = where(Grp = const('V'));

    layout { area(Content) { repeater(R) { field(No; Rec."No") { ApplicationArea = All; } field(Grp; Rec.Grp) { ApplicationArea = All; } } } }

    procedure Sel(var Line: Record "PN F One")
    begin
        CurrPage.SetSelectionFilter(Line);
    end;
}

page 50163 "PN F VK"
{
    PageType = List;
    SourceTable = "PN F One";
    SourceTableView = where("No" = const('V'));

    layout { area(Content) { repeater(R) { field(No; Rec."No") { ApplicationArea = All; } field(Grp; Rec.Grp) { ApplicationArea = All; } } } }

    procedure Sel(var Line: Record "PN F One")
    begin
        CurrPage.SetSelectionFilter(Line);
    end;
}

page 50164 "PN F K2V"
{
    PageType = List;
    SourceTable = "PN F Two";
    SourceTableView = where("Line" = const(5));

    layout { area(Content) { repeater(R) { field(No; Rec."No") { ApplicationArea = All; } field(Grp; Rec.Grp) { ApplicationArea = All; } } } }

    procedure Sel(var Line: Record "PN F Two")
    begin
        CurrPage.SetSelectionFilter(Line);
    end;
}

page 50165 "PN F OO"
{
    PageType = List;
    SourceTable = "PN F One";

    layout { area(Content) { repeater(R) { field(No; Rec."No") { ApplicationArea = All; } field(Grp; Rec.Grp) { ApplicationArea = All; } } } }

    trigger OnOpenPage()
    begin
        Rec.SetRange("No", 'V');
    end;

    procedure Sel(var Line: Record "PN F One")
    begin
        CurrPage.SetSelectionFilter(Line);
    end;
}

codeunit 50166 "PN Filtered Tests"
{
    Subtype = Test;

    [ModalPageHandler]
    procedure HPL(var P: TestPage "PN F PL")
    begin
        P.First();
        P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure HK2(var P: TestPage "PN F K2")
    begin
        P.First();
        P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure HVG(var P: TestPage "PN F VG")
    begin
        P.First();
        P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure HVK(var P: TestPage "PN F VK")
    begin
        P.First();
        P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure HK2V(var P: TestPage "PN F K2V")
    begin
        P.First();
        P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure HOO(var P: TestPage "PN F OO")
    begin
        P.First();
        P.Cancel().Invoke();
    end;

    [Test]
    [HandlerFunctions('HK2')]
    procedure F_TwoKeyFields()
    var
        SelLine: Record "PN F Two";
        SetLine: Record "PN F Two";
        Pg: Page "PN F K2";
    begin
        Pg.LookupMode(true);
        Pg.RunModal();
        Pg.Sel(SelLine);
        if SelLine.GetFilters() <> 'No: '''', Line: 0' then
            Error('filters %1', SelLine.GetFilters());
    end;

    [Test]
    [HandlerFunctions('HK2')]
    procedure F_TwoKeyFields_SetRecord()
    var
        SelLine: Record "PN F Two";
        SetLine: Record "PN F Two";
        Pg: Page "PN F K2";
    begin
        Pg.LookupMode(true);
        Pg.RunModal();
        SetLine."No" := 'S';
        SetLine."Line" := 7;
        Pg.SetRecord(SetLine);
        Pg.Sel(SelLine);
        if SelLine.GetFilters() <> 'No: S, Line: 7' then
            Error('filters %1', SelLine.GetFilters());
    end;

    [Test]
    [HandlerFunctions('HVG')]
    procedure F_ViewOnOtherField()
    var
        SelLine: Record "PN F One";
        SetLine: Record "PN F One";
        Pg: Page "PN F VG";
    begin
        Pg.LookupMode(true);
        Pg.RunModal();
        Pg.Sel(SelLine);
        if SelLine.GetFilters() <> 'No: ''''' then
            Error('filters %1', SelLine.GetFilters());
    end;

    [Test]
    [HandlerFunctions('HPL')]
    procedure F_SetTableViewOnOtherField()
    var
        SelLine: Record "PN F One";
        SetLine: Record "PN F One";
        Pg: Page "PN F PL";
    begin
        SetLine.SetRange(Grp, 'V');
        Pg.SetTableView(SetLine);
        Pg.LookupMode(true);
        Pg.RunModal();
        Pg.Sel(SelLine);
        if SelLine.GetFilters() <> 'No: ''''' then
            Error('filters %1', SelLine.GetFilters());
    end;

    [Test]
    [HandlerFunctions('HVK')]
    procedure Ref_ViewConstOnKeyField()
    var
        SelLine: Record "PN F One";
        SetLine: Record "PN F One";
        Pg: Page "PN F VK";
    begin
        Pg.LookupMode(true);
        Pg.RunModal();
        Pg.Sel(SelLine);
        if SelLine.GetFilters() <> 'No: V' then
            Error('filters %1', SelLine.GetFilters());
    end;

    [Test]
    [HandlerFunctions('HK2V')]
    procedure Ref_ViewConstOnSecondKeyField()
    var
        SelLine: Record "PN F Two";
        SetLine: Record "PN F Two";
        Pg: Page "PN F K2V";
    begin
        Pg.LookupMode(true);
        Pg.RunModal();
        Pg.Sel(SelLine);
        if SelLine.GetFilters() <> 'No: '''', Line: 5' then
            Error('filters %1', SelLine.GetFilters());
    end;

    [Test]
    [HandlerFunctions('HPL')]
    procedure Ref_SetTableViewConstOnKeyField()
    var
        SelLine: Record "PN F One";
        SetLine: Record "PN F One";
        Pg: Page "PN F PL";
    begin
        SetLine.SetRange("No", 'V');
        Pg.SetTableView(SetLine);
        Pg.LookupMode(true);
        Pg.RunModal();
        Pg.Sel(SelLine);
        if SelLine.GetFilters() <> 'No: V' then
            Error('filters %1', SelLine.GetFilters());
    end;

    [Test]
    [HandlerFunctions('HPL')]
    procedure Ref_SetTableViewWildcardOnKeyField()
    var
        SelLine: Record "PN F One";
        SetLine: Record "PN F One";
        Pg: Page "PN F PL";
    begin
        SetLine.SetFilter("No", 'V*');
        Pg.SetTableView(SetLine);
        Pg.LookupMode(true);
        Pg.RunModal();
        Pg.Sel(SelLine);
        if SelLine.GetFilters() <> 'No: ''''' then
            Error('filters %1', SelLine.GetFilters());
    end;

    [Test]
    [HandlerFunctions('HOO')]
    procedure Ref_OnOpenPageFilterOnKeyField()
    var
        SelLine: Record "PN F One";
        SetLine: Record "PN F One";
        Pg: Page "PN F OO";
    begin
        Pg.LookupMode(true);
        Pg.RunModal();
        Pg.Sel(SelLine);
        if SelLine.GetFilters() <> 'No: V' then
            Error('filters %1', SelLine.GetFilters());
    end;
}
