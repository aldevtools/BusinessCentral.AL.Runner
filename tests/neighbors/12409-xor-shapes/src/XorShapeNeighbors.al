table 60500 "XS Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 60501 "XS Temp"
{
    DataClassification = SystemMetadata;
    TableType = Temporary;

    fields
    {
        field(1; "No."; Code[20]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

page 60500 "XS SourceEnabled"
{
    PageType = Card;
    SourceTable = "XS Row";

    layout
    {
        area(Content)
        {
            field(Ctl; VarText) { ApplicationArea = All; Enabled = VarA xor VarB; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Both)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    VarB := true;
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        VarA := true;
    end;

    var
        VarA: Boolean;
        VarB: Boolean;
        VarText: Text[30];
}

page 60501 "XS RepeaterEnabled"
{
    PageType = List;
    SourceTable = "XS Row";

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(Ctl; VarText) { ApplicationArea = All; Enabled = VarA xor VarB; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Both)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    VarB := true;
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        VarA := true;
    end;

    var
        VarA: Boolean;
        VarB: Boolean;
        VarText: Text[30];
}

page 60502 "XS GroupEnabled"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            group(Grp)
            {
                field(Ctl; VarText) { ApplicationArea = All; Enabled = VarA xor VarB; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Both)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    VarB := true;
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        VarA := true;
    end;

    var
        VarA: Boolean;
        VarB: Boolean;
        VarText: Text[30];
}

page 60503 "XS DocumentEnabled"
{
    PageType = Document;

    layout
    {
        area(Content)
        {
            field(Ctl; VarText) { ApplicationArea = All; Enabled = VarA xor VarB; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Both)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    VarB := true;
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        VarA := true;
    end;

    var
        VarA: Boolean;
        VarB: Boolean;
        VarText: Text[30];
}

page 60504 "XS NoActEnabled"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            field(Ctl; VarText) { ApplicationArea = All; Enabled = VarA xor VarB; }
        }
    }

    trigger OnOpenPage()
    begin
        VarA := true;
    end;

    var
        VarA: Boolean;
        VarB: Boolean;
        VarText: Text[30];
}

page 60505 "XS TempEditable"
{
    PageType = Card;
    SourceTable = "XS Temp";

    layout
    {
        area(Content)
        {
            field(Ctl; VarText) { ApplicationArea = All; Editable = VarA xor VarB; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Both)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    VarB := true;
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        VarA := true;
    end;

    var
        VarA: Boolean;
        VarB: Boolean;
        VarText: Text[30];
}

page 60506 "XS TempListEditable"
{
    PageType = List;
    SourceTable = "XS Temp";

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(Ctl; VarText) { ApplicationArea = All; Editable = VarA xor VarB; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Both)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    VarB := true;
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        VarA := true;
    end;

    var
        VarA: Boolean;
        VarB: Boolean;
        VarText: Text[30];
}

page 60507 "XS GroupOwnEditable"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            group(Grp)
            {
                Editable = VarA xor VarB;

                field(Ctl; VarText) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Both)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    VarB := true;
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        VarA := true;
    end;

    var
        VarA: Boolean;
        VarB: Boolean;
        VarText: Text[30];
}

page 60508 "XS BaseEnabled"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            field(Ctl; VarText) { ApplicationArea = All; Enabled = VarA xor VarB; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Both)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    VarB := true;
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        VarA := true;
    end;

    var
        VarA: Boolean;
        VarB: Boolean;
        VarText: Text[30];
}

page 60509 "XS Part Editable"
{
    PageType = ListPart;
    SourceTable = "XS Row";

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(Ctl; VarText) { ApplicationArea = All; Editable = VarA xor VarB; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        VarA := true;
    end;

    var
        VarA: Boolean;
        VarB: Boolean;
        VarText: Text[30];
}

page 60510 "XS Host Editable"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            part(Lines; "XS Part Editable") { ApplicationArea = All; }
        }
    }
}

page 60511 "XS Part Enabled"
{
    PageType = ListPart;
    SourceTable = "XS Row";

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(Ctl; VarText) { ApplicationArea = All; Enabled = VarA xor VarB; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        VarA := true;
    end;

    var
        VarA: Boolean;
        VarB: Boolean;
        VarText: Text[30];
}

page 60512 "XS Host Enabled"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            part(Lines; "XS Part Enabled") { ApplicationArea = All; }
        }
    }
}

page 60513 "XS SourceHide"
{
    PageType = Card;
    SourceTable = "XS Row";

    layout
    {
        area(Content)
        {
            field(Ctl; VarText) { ApplicationArea = All; HideValue = VarA xor VarB; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Both)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    VarB := true;
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        VarA := true;
    end;

    var
        VarA: Boolean;
        VarB: Boolean;
        VarText: Text[30];
}

page 60514 "XS RepeaterHide"
{
    PageType = List;
    SourceTable = "XS Row";

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(Ctl; VarText) { ApplicationArea = All; HideValue = VarA xor VarB; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Both)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    VarB := true;
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        VarA := true;
    end;

    var
        VarA: Boolean;
        VarB: Boolean;
        VarText: Text[30];
}

page 60515 "XS NoActHide"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            field(Ctl; VarText) { ApplicationArea = All; HideValue = VarA xor VarB; }
        }
    }

    trigger OnOpenPage()
    begin
        VarA := true;
    end;

    var
        VarA: Boolean;
        VarB: Boolean;
        VarText: Text[30];
}

page 60516 "XS HostLinked"
{
    PageType = Card;
    SourceTable = "XS Row";

    layout
    {
        area(Content)
        {
            part(Lines; "XS Part Enabled") { ApplicationArea = All; SubPageLink = "No." = field("No."); }
        }
    }
}

page 60517 "XS HostTwo"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            field(HostCtl; HostText) { ApplicationArea = All; }
            part(Lines; "XS Part Enabled") { ApplicationArea = All; }
        }
    }

    var
        HostText: Text[30];
}

page 60518 "XS Part Action"
{
    PageType = ListPart;
    SourceTable = "XS Row";

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(Ctl; VarText) { ApplicationArea = All; Enabled = VarA xor VarB; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Both)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    VarB := true;
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        VarA := true;
    end;

    var
        VarA: Boolean;
        VarB: Boolean;
        VarText: Text[30];
}

page 60519 "XS Host Action"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            part(Lines; "XS Part Action") { ApplicationArea = All; }
        }
    }
}

page 60520 "XS GroupOwnSource"
{
    PageType = Card;
    SourceTable = "XS Row";

    layout
    {
        area(Content)
        {
            group(Grp)
            {
                Enabled = VarA xor VarB;

                field(Ctl; VarText) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Both)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    VarB := true;
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        VarA := true;
    end;

    var
        VarA: Boolean;
        VarB: Boolean;
        VarText: Text[30];
}

page 60521 "XS GroupOwnView"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            group(Grp)
            {
                Enabled = VarA xor VarB;

                field(Ctl; VarText) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Both)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    VarB := true;
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        VarA := true;
    end;

    var
        VarA: Boolean;
        VarB: Boolean;
        VarText: Text[30];
}

page 60522 "XS ActionSource"
{
    PageType = Card;
    SourceTable = "XS Row";

    layout
    {
        area(Content)
        {
            field(Ctl; VarText) { ApplicationArea = All; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Both)
            {
                ApplicationArea = All;
                Enabled = VarA xor VarB;

                trigger OnAction()
                begin
                    VarB := true;
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        VarA := true;
    end;

    var
        VarA: Boolean;
        VarB: Boolean;
        VarText: Text[30];
}

page 60523 "XS ActionView"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            field(Ctl; VarText) { ApplicationArea = All; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Both)
            {
                ApplicationArea = All;
                Enabled = VarA xor VarB;

                trigger OnAction()
                begin
                    VarB := true;
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        VarA := true;
    end;

    var
        VarA: Boolean;
        VarB: Boolean;
        VarText: Text[30];
}

page 60524 "XS DocumentSource"
{
    PageType = Document;
    SourceTable = "XS Row";

    layout
    {
        area(Content)
        {
            field(Ctl; VarText) { ApplicationArea = All; Enabled = VarA xor VarB; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Both)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    VarB := true;
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        VarA := true;
    end;

    var
        VarA: Boolean;
        VarB: Boolean;
        VarText: Text[30];
}

page 60525 "XS FactBoxGroup"
{
    PageType = Card;

    layout
    {
        area(FactBoxes)
        {
            group(Grp)
            {
                field(Ctl; VarText) { ApplicationArea = All; Enabled = VarA xor VarB; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Both)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    VarB := true;
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        VarA := true;
    end;

    var
        VarA: Boolean;
        VarB: Boolean;
        VarText: Text[30];
}

page 60526 "XS TwoFields"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            field(Ctl; VarText) { ApplicationArea = All; Enabled = VarA xor VarB; }
                field(Other; VarText) { ApplicationArea = All; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Both)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    VarB := true;
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        VarA := true;
    end;

    var
        VarA: Boolean;
        VarB: Boolean;
        VarText: Text[30];
}

page 60527 "XS BasicEnabledSource"
{
    PageType = Card;
    SourceTable = "XS Row";

    layout
    {
        area(Content)
        {
            field(Ctl; VarText) { ApplicationArea = All; Enabled = VarA xor VarB; }
            field(Second; VarText) { ApplicationArea = All; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Both)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    VarB := true;
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        VarA := true;
    end;

    var
        VarA: Boolean;
        VarB: Boolean;
        VarText: Text[30];
}

page 60528 "XS WithOr"
{
    PageType = Card;
    SourceTable = "XS Row";

    layout
    {
        area(Content)
        {
            field(Ctl; VarText) { ApplicationArea = All; Enabled = VarA or VarB; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Both)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    VarB := true;
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        VarA := true;
    end;

    var
        VarA: Boolean;
        VarB: Boolean;
        VarText: Text[30];
}

codeunit 60598 "XS Served Tests"
{
    Subtype = Test;

    [Test]
    procedure SourceEnabled()
    var
        P: TestPage "XS SourceEnabled";
    begin
        asserterror P.OpenEdit();
    end;

    [Test]
    procedure RepeaterEnabled()
    var
        P: TestPage "XS RepeaterEnabled";
    begin
        asserterror P.OpenEdit();
    end;

    [Test]
    procedure GroupEnabled()
    var
        P: TestPage "XS GroupEnabled";
    begin
        asserterror P.OpenEdit();
    end;

    [Test]
    procedure DocumentEnabled()
    var
        P: TestPage "XS DocumentEnabled";
    begin
        asserterror P.OpenEdit();
    end;

    [Test]
    procedure NoActEnabled()
    var
        P: TestPage "XS NoActEnabled";
    begin
        asserterror P.OpenEdit();
    end;

    [Test]
    procedure TempEditable()
    var
        P: TestPage "XS TempEditable";
    begin
        asserterror P.OpenEdit();
    end;

    [Test]
    procedure TempListEditable()
    var
        P: TestPage "XS TempListEditable";
    begin
        asserterror P.OpenEdit();
    end;

    [Test]
    procedure GroupOwnEditable()
    var
        P: TestPage "XS GroupOwnEditable";
    begin
        asserterror P.OpenEdit();
    end;

    [Test]
    procedure OpenViewEnabled()
    var
        P: TestPage "XS BaseEnabled";
    begin
        asserterror P.OpenView();
    end;

    [Test]
    procedure OpenNewEnabled()
    var
        P: TestPage "XS BaseEnabled";
    begin
        asserterror P.OpenNew();
    end;

    [Test]
    procedure PartEditable()
    var
        P: TestPage "XS Host Editable";
    begin
        asserterror P.OpenEdit();
    end;

    [Test]
    procedure PartEnabled()
    var
        P: TestPage "XS Host Enabled";
    begin
        asserterror P.OpenEdit();
    end;

    [Test]
    procedure SourceHide()
    var
        P: TestPage "XS SourceHide";
    begin
        P.OpenEdit();
        asserterror if P.Ctl.HideValue() then;
    end;

    [Test]
    procedure RepeaterHide()
    var
        P: TestPage "XS RepeaterHide";
    begin
        P.OpenEdit();
        asserterror if P.Ctl.HideValue() then;
    end;

    [Test]
    procedure NoActHide()
    var
        P: TestPage "XS NoActHide";
    begin
        P.OpenEdit();
        asserterror if P.Ctl.HideValue() then;
    end;

    [Test]
    procedure SourceHideView()
    var
        P: TestPage "XS SourceHide";
    begin
        P.OpenView();
        asserterror if P.Ctl.HideValue() then;
    end;

    [Test]
    procedure SourceHideViewEdit()
    var
        P: TestPage "XS SourceHide";
    begin
        P.OpenView();
        P.Edit().Invoke();
        asserterror if P.Ctl.HideValue() then;
    end;
}

codeunit 60599 "XS Tests"
{
    Subtype = Test;

    [Test]
    procedure SourceHideEditView()
    var
        P: TestPage "XS SourceHide";
    begin
        P.OpenEdit();
        P.View().Invoke();
        if P.Ctl.HideValue() then;
    end;

    [Test]
    procedure RepeaterHideView()
    var
        P: TestPage "XS RepeaterHide";
    begin
        P.OpenView();
        if P.Ctl.HideValue() then;
    end;

    [Test]
    procedure NoActHideView()
    var
        P: TestPage "XS NoActHide";
    begin
        P.OpenView();
        if P.Ctl.HideValue() then;
    end;

    [Test]
    procedure SourceHideNew()
    var
        P: TestPage "XS SourceHide";
    begin
        P.OpenNew();
        if P.Ctl.HideValue() then;
    end;

    [Test]
    procedure SourceHideNewRow()
    var
        P: TestPage "XS SourceHide";
    begin
        P.OpenEdit();
        P.New();
        if P.Ctl.HideValue() then;
    end;

    [Test]
    procedure RepeaterHideNewRow()
    var
        P: TestPage "XS RepeaterHide";
    begin
        P.OpenEdit();
        P.New();
        if P.Ctl.HideValue() then;
    end;

    [Test]
    procedure RepeaterHideFiltered()
    var
        P: TestPage "XS RepeaterHide";
    begin
        P.OpenEdit();
        P.Filter.SetFilter("No.", 'ZZZ');
        if P.Ctl.HideValue() then;
    end;

    [Test]
    procedure RepeaterHideBlankLine()
    var
        P: TestPage "XS RepeaterHide";
    begin
        P.OpenEdit();
        P.Next();
        if P.Ctl.HideValue() then;
    end;

    [Test]
    procedure PartLinked()
    var
        P: TestPage "XS HostLinked";
    begin
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure HostWithField()
    var
        P: TestPage "XS HostTwo";
    begin
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure PartWithAction()
    var
        P: TestPage "XS Host Action";
    begin
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure GroupOwnOnSource()
    var
        P: TestPage "XS GroupOwnSource";
    begin
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure GroupOwnOpenView()
    var
        P: TestPage "XS GroupOwnView";
    begin
        P.OpenView();
        P.Close();
    end;

    [Test]
    procedure ActionOnSource()
    var
        P: TestPage "XS ActionSource";
    begin
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure ActionOpenView()
    var
        P: TestPage "XS ActionView";
    begin
        P.OpenView();
        P.Close();
    end;

    [Test]
    procedure DocumentWithSource()
    var
        P: TestPage "XS DocumentSource";
    begin
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure GroupInFactBoxes()
    var
        P: TestPage "XS FactBoxGroup";
    begin
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure TwoFields()
    var
        P: TestPage "XS TwoFields";
    begin
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure SecondFieldOnSource()
    var
        P: TestPage "XS BasicEnabledSource";
    begin
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure OrExpression()
    var
        P: TestPage "XS WithOr";
    begin
        P.OpenEdit();
        if P.Ctl.Enabled() then;
        P.Close();
    end;
}
