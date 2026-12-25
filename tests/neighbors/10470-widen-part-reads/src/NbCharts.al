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

table 50101 "NB Normal"
{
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
            field(Status; StatusText) { ApplicationArea = All; Caption = 'Status'; Style = StrongAccent; StyleExpr = true; Visible = false; }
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
            field(Status; StatusText) { ApplicationArea = All; Caption = 'Status'; Style = StrongAccent; StyleExpr = true; Visible = false; }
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
            field(Status; StatusText) { ApplicationArea = All; Caption = 'Status'; Style = StrongAccent; StyleExpr = true; Visible = false; }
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
            field(Status; StatusText) { ApplicationArea = All; Caption = 'Status'; Style = StrongAccent; StyleExpr = true; }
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
            field(Status; StatusText) { ApplicationArea = All; Caption = 'Status'; Style = StrongAccent; StyleExpr = true; Visible = false; }
            field(Other; StatusText) { ApplicationArea = All; Style = StrongAccent; StyleExpr = true; Visible = false; }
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

page 50105 "NB RecField"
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
            field(Status; Rec."Code") { ApplicationArea = All; Caption = 'Status'; Style = StrongAccent; StyleExpr = true; Visible = false; }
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

page 50106 "NB FieldTrigger"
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
            field(Status; StatusText) { ApplicationArea = All; Caption = 'Status'; Style = StrongAccent; StyleExpr = true; Visible = false; trigger OnValidate() begin end; }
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

page 50107 "NB OtherStyle"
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
            field(Status; StatusText) { ApplicationArea = All; Caption = 'Status'; Style = Attention; StyleExpr = true; Visible = false; }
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

page 50108 "NB StyleExprFalse"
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
            field(Status; StatusText) { ApplicationArea = All; Caption = 'Status'; Style = StrongAccent; StyleExpr = false; Visible = false; }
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

page 50109 "NB EditableTrue"
{
    ApplicationArea = All;
    Editable = true;
    Extensible = true;
    PageType = CardPart;
    SourceTable = "NB Buffer";
    UsageCategory = Tasks;

    layout
    {
        area(Content)
        {
            field(Status; StatusText) { ApplicationArea = All; Caption = 'Status'; Style = StrongAccent; StyleExpr = true; Visible = false; }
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

page 50110 "NB Grouped"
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
            field(Status; StatusText) { ApplicationArea = All; Caption = 'Status'; Style = StrongAccent; StyleExpr = true; Visible = false; }
            group(Box) { }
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

page 50111 "NB RunAction"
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
            field(Status; StatusText) { ApplicationArea = All; Caption = 'Status'; Style = StrongAccent; StyleExpr = true; Visible = false; }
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

page 50112 "NB NoOnAction"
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
            field(Status; StatusText) { ApplicationArea = All; Caption = 'Status'; Style = StrongAccent; StyleExpr = true; Visible = false; }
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
            action(Idle) { ApplicationArea = All; Caption = 'Idle'; }
        }
    }

    var
        StatusText: Text[250];
}

page 50113 "NB ToolTipAction"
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
            field(Status; StatusText) { ApplicationArea = All; Caption = 'Status'; Style = StrongAccent; StyleExpr = true; Visible = false; }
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
            action(Tip) { ApplicationArea = All; Caption = 'Tip'; ToolTip = 'Tip.'; trigger OnAction() begin end; }
        }
    }

    var
        StatusText: Text[250];
}

page 50114 "NB ListChart"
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
            field(Status; StatusText) { ApplicationArea = All; Caption = 'Status'; Style = StrongAccent; StyleExpr = true; Visible = false; }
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

page 50115 "NB Extended"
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
            field(Status; StatusText) { ApplicationArea = All; Caption = 'Status'; Style = StrongAccent; StyleExpr = true; Visible = false; }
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

page 50116 "NB NoField"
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

page 50117 "NB NoStyle"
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
            field(Status; StatusText) { ApplicationArea = All; Caption = 'Status'; StyleExpr = true; Visible = false; }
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

page 50118 "NB CardProperty"
{
    ApplicationArea = All;
    Editable = false;
    Extensible = true;
    PageType = CardPart;
    SourceTable = "NB Buffer";
    UsageCategory = Tasks;
    RefreshOnActivate = true;

    layout
    {
        area(Content)
        {
            field(Status; StatusText) { ApplicationArea = All; Caption = 'Status'; Style = StrongAccent; StyleExpr = true; Visible = false; }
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

page 50119 "NB SystemPart"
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
            field(Status; StatusText) { ApplicationArea = All; Caption = 'Status'; Style = StrongAccent; StyleExpr = true; Visible = false; }
            systempart(Notes; Notes) { }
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

page 50120 "NB Grouped_Part"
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
            field(Status; StatusText) { ApplicationArea = All; Caption = 'Status'; Style = StrongAccent; StyleExpr = true; Visible = false; }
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

page 50121 "NB Linked"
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
            field(Status; StatusText) { ApplicationArea = All; Caption = 'Status'; Style = StrongAccent; StyleExpr = true; Visible = false; }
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

page 50122 "NB FactBox"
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
            field(Status; StatusText) { ApplicationArea = All; Caption = 'Status'; Style = StrongAccent; StyleExpr = true; Visible = false; }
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

page 50123 "NB NoActions"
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
            field(Status; StatusText) { ApplicationArea = All; Caption = 'Status'; Style = StrongAccent; StyleExpr = true; Visible = false; }
            usercontrol(Chart0; "NB AddIn") { ApplicationArea = All; trigger Ready() begin end; }
        }
    }

    actions
    {
        area(Processing)
        {
        }
    }

    var
        StatusText: Text[250];
}

page 50124 "NB Normal"
{
    ApplicationArea = All;
    Editable = false;
    Extensible = true;
    PageType = CardPart;
    SourceTable = "NB Normal";
    UsageCategory = Tasks;

    layout
    {
        area(Content)
        {
            field(Status; StatusText) { ApplicationArea = All; Caption = 'Status'; Style = StrongAccent; StyleExpr = true; Visible = false; }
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

page 50125 "NB Empty"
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

pageextension 50110 "NB Extended Ext" extends "NB Extended"
{
    layout
    {
    }
}
