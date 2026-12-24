controladdin "NB AddIn"
{
    MaximumHeight = 500;
    Scripts = 'script.js';
    event Ready();
}

table 50100 "NB Buffer"
{
    TableType = Temporary;
    fields { field(1; "Code"; Code[10]) { } }
    keys { key(PK; "Code") { } }
}

page 50100 "NB Served"
{
    ApplicationArea = All;
    Editable = false;
    Extensible = true;
    PageType = CardPart;
    SourceTable = "NB Buffer";
    UsageCategory = Tasks;

    layout
    {
        area(Content)
        {
            field(Status; StatusText) { ApplicationArea = All; Caption = 'Status'; Visible = false; }
            usercontrol(Chart0; "NB AddIn") { ApplicationArea = All; trigger Ready() begin end; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(PreviousPeriod) { ApplicationArea = All; Caption = 'PreviousPeriod'; Image = PreviousRecord; trigger OnAction() begin end; }
            separator(Sep) { }
            action(Refresh) { ApplicationArea = All; Caption = 'Refresh'; Image = Refresh; trigger OnAction() begin end; }
        }
    }

    var
        StatusText: Text[250];
}

page 50101 "NB TwoAddIns"
{
    ApplicationArea = All;
    Editable = false;
    Extensible = true;
    PageType = CardPart;
    SourceTable = "NB Buffer";
    UsageCategory = Tasks;

    layout
    {
        area(Content)
        {
            field(Status; StatusText) { ApplicationArea = All; Caption = 'Status'; Visible = false; }
            usercontrol(Chart0; "NB AddIn") { ApplicationArea = All; trigger Ready() begin end; }
            usercontrol(Chart1; "NB AddIn") { ApplicationArea = All; trigger Ready() begin end; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(PreviousPeriod) { ApplicationArea = All; Caption = 'PreviousPeriod'; Image = PreviousRecord; trigger OnAction() begin end; }
            separator(Sep) { }
            action(Refresh) { ApplicationArea = All; Caption = 'Refresh'; Image = Refresh; trigger OnAction() begin end; }
        }
    }

    var
        StatusText: Text[250];
}

page 50102 "NB PageTrigger"
{
    ApplicationArea = All;
    Editable = false;
    Extensible = true;
    PageType = CardPart;
    SourceTable = "NB Buffer";
    UsageCategory = Tasks;

    layout
    {
        area(Content)
        {
            field(Status; StatusText) { ApplicationArea = All; Caption = 'Status'; Visible = false; }
            usercontrol(Chart0; "NB AddIn") { ApplicationArea = All; trigger Ready() begin end; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(PreviousPeriod) { ApplicationArea = All; Caption = 'PreviousPeriod'; Image = PreviousRecord; trigger OnAction() begin end; }
            separator(Sep) { }
            action(Refresh) { ApplicationArea = All; Caption = 'Refresh'; Image = Refresh; trigger OnAction() begin end; }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    var
        StatusText: Text[250];
}

page 50103 "NB ShownField"
{
    ApplicationArea = All;
    Editable = false;
    Extensible = true;
    PageType = CardPart;
    SourceTable = "NB Buffer";
    UsageCategory = Tasks;

    layout
    {
        area(Content)
        {
            field(Status; StatusText) { ApplicationArea = All; Caption = 'Status'; }
            usercontrol(Chart0; "NB AddIn") { ApplicationArea = All; trigger Ready() begin end; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(PreviousPeriod) { ApplicationArea = All; Caption = 'PreviousPeriod'; Image = PreviousRecord; trigger OnAction() begin end; }
            separator(Sep) { }
            action(Refresh) { ApplicationArea = All; Caption = 'Refresh'; Image = Refresh; trigger OnAction() begin end; }
        }
    }

    var
        StatusText: Text[250];
}

page 50104 "NB TwoFields"
{
    ApplicationArea = All;
    Editable = false;
    Extensible = true;
    PageType = CardPart;
    SourceTable = "NB Buffer";
    UsageCategory = Tasks;

    layout
    {
        area(Content)
        {
            field(Status; StatusText) { ApplicationArea = All; Visible = false; }
            field(Other; StatusText) { ApplicationArea = All; Visible = false; }
            usercontrol(Chart0; "NB AddIn") { ApplicationArea = All; trigger Ready() begin end; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(PreviousPeriod) { ApplicationArea = All; Caption = 'PreviousPeriod'; Image = PreviousRecord; trigger OnAction() begin end; }
            separator(Sep) { }
            action(Refresh) { ApplicationArea = All; Caption = 'Refresh'; Image = Refresh; trigger OnAction() begin end; }
        }
    }

    var
        StatusText: Text[250];
}

page 50105 "NB RunAction"
{
    ApplicationArea = All;
    Editable = false;
    Extensible = true;
    PageType = CardPart;
    SourceTable = "NB Buffer";
    UsageCategory = Tasks;

    layout
    {
        area(Content)
        {
            field(Status; StatusText) { ApplicationArea = All; Caption = 'Status'; Visible = false; }
            usercontrol(Chart0; "NB AddIn") { ApplicationArea = All; trigger Ready() begin end; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(PreviousPeriod) { ApplicationArea = All; Caption = 'PreviousPeriod'; Image = PreviousRecord; trigger OnAction() begin end; }
            separator(Sep) { }
            action(Refresh) { ApplicationArea = All; Caption = 'Refresh'; Image = Refresh; trigger OnAction() begin end; }
            action(Open) { ApplicationArea = All; RunObject = page "NB Served"; }
        }
    }

    var
        StatusText: Text[250];
}

page 50106 "NB ListChart"
{
    ApplicationArea = All;
    Editable = false;
    Extensible = true;
    PageType = ListPart;
    SourceTable = "NB Buffer";
    UsageCategory = Tasks;

    layout
    {
        area(Content)
        {
            field(Status; StatusText) { ApplicationArea = All; Caption = 'Status'; Visible = false; }
            usercontrol(Chart0; "NB AddIn") { ApplicationArea = All; trigger Ready() begin end; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(PreviousPeriod) { ApplicationArea = All; Caption = 'PreviousPeriod'; Image = PreviousRecord; trigger OnAction() begin end; }
            separator(Sep) { }
            action(Refresh) { ApplicationArea = All; Caption = 'Refresh'; Image = Refresh; trigger OnAction() begin end; }
        }
    }

    var
        StatusText: Text[250];
}
