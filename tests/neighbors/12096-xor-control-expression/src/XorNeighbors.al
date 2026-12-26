table 60100 "XN Row"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Flag; Boolean) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

page 60101 "XN Editable"
{
    PageType = Card;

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

page 60102 "XN Enabled"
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

page 60103 "XN Visible"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            field(Ctl; VarText) { ApplicationArea = All; Visible = VarA xor VarB; }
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

page 60104 "XN SourceTable"
{
    PageType = Card;
    SourceTable = "XN Row";

    layout
    {
        area(Content)
        {
            field(Ctl; VarText) { ApplicationArea = All; Editable = VarA xor VarB; }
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

page 60105 "XN TwoExpr"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            field(Ctl; VarText) { ApplicationArea = All; Editable = VarA xor VarB; Enabled = VarA or VarB; }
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

page 60106 "XN LitOperand"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            field(Ctl; VarText) { ApplicationArea = All; Editable = VarA xor true; }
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

page 60107 "XN Nested"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            field(Ctl; VarText) { ApplicationArea = All; Editable = (VarA xor VarB) and VarA; }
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

page 60108 "XN Document"
{
    PageType = Document;

    layout
    {
        area(Content)
        {
            field(Ctl; VarText) { ApplicationArea = All; Editable = VarA xor VarB; }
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

page 60109 "XN HideValue"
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

codeunit 60120 "XN Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure HideValue_OpenEdit()
    var
        P: TestPage "XN HideValue";
    begin
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure Editable_OpenView()
    var
        P: TestPage "XN Editable";
        Read: Boolean;
    begin
        P.OpenView();
        Read := P.Ctl.Editable();
        P.Close();
    end;

    [Test]
    procedure Visible_OpenView()
    var
        P: TestPage "XN Visible";
        Read: Boolean;
    begin
        P.OpenView();
        Read := P.Ctl.Visible();
        P.Close();
    end;

    [Test]
    procedure SourceTable_OpenEdit()
    var
        P: TestPage "XN SourceTable";
        Read: Boolean;
    begin
        P.OpenEdit();
        Read := P.Ctl.Editable();
        P.Close();
    end;

    [Test]
    procedure TwoExpr_OpenEdit()
    var
        P: TestPage "XN TwoExpr";
        Read: Boolean;
    begin
        P.OpenEdit();
        Read := P.Ctl.Editable();
        P.Close();
    end;

    [Test]
    procedure LitOperand_OpenEdit()
    var
        P: TestPage "XN LitOperand";
        Read: Boolean;
    begin
        P.OpenEdit();
        Read := P.Ctl.Editable();
        P.Close();
    end;

    [Test]
    procedure Nested_OpenEdit()
    var
        P: TestPage "XN Nested";
        Read: Boolean;
    begin
        P.OpenEdit();
        Read := P.Ctl.Editable();
        P.Close();
    end;

    [Test]
    procedure Document_OpenEdit()
    var
        P: TestPage "XN Document";
        Read: Boolean;
    begin
        P.OpenEdit();
        Read := P.Ctl.Editable();
        P.Close();
    end;

    [Test]
    procedure Editable_ErrorCode()
    var
        P: TestPage "XN Editable";
    begin
        asserterror P.OpenEdit();
        if GetLastErrorCode() <> 'Expression:Parse' then
            Error('code %1', GetLastErrorCode());
    end;

    [Test]
    procedure Visible_OpenEdit()
    var
        P: TestPage "XN Visible";
        Read: Boolean;
    begin
        P.OpenEdit();
        Read := P.Ctl.Visible();
        P.Close();
    end;

    [Test]
    procedure Editable_OpenEdit()
    var
        P: TestPage "XN Editable";
        Read: Boolean;
    begin
        P.OpenEdit();
        Read := P.Ctl.Editable();
        P.Close();
    end;

    [Test]
    procedure Enabled_OpenEdit()
    var
        P: TestPage "XN Enabled";
        Read: Boolean;
    begin
        P.OpenEdit();
        Read := P.Ctl.Enabled();
        P.Close();
    end;
}
