table 60400 "XA Row"
{
    fields
    {
        field(1; "No."; Code[20]) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

page 60401 "XA Served"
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

page 60402 "XA Visible"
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
                Visible = VarA xor VarB;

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

page 60403 "XA OpenView"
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

page 60404 "XA Source"
{
    PageType = Card;
    SourceTable = "XA Row";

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

page 60405 "XA Document"
{
    PageType = Document;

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

page 60406 "XA BasicArea"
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
                ApplicationArea = Basic;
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

page 60407 "XA NoTrigger"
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

page 60408 "XA TwoActions"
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
            action(Idle) { ApplicationArea = All; trigger OnAction() begin end; }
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

page 60409 "XA NoOnOpen"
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

    var
        VarA: Boolean;
        VarB: Boolean;
        VarText: Text[30];
}

page 60410 "XA OnOpenOther"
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
        VarB := true;
    end;

    var
        VarA: Boolean;
        VarB: Boolean;
        VarText: Text[30];
}

page 60411 "XA Reversed"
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
                Enabled = VarB xor VarA;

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

page 60412 "XA Nested"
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
                Enabled = (VarA xor VarB) and VarA;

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

page 60413 "XA FieldNoArea"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            field(Ctl; VarText) { }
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

page 60414 "XA Promoted"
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
        area(Navigation)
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

page 60415 "XA Grouped"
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
            group(G)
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

page 60450 "XA FactBoxField"
{
    PageType = Card;

    layout
    {
        area(FactBoxes)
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

page 60451 "XA FactBoxProperty"
{
    PageType = Card;

    layout
    {
        area(FactBoxes)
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

codeunit 60498 "XA Served Tests"
{
    Subtype = Test;

    [Test]
    procedure Served()
    var
        P: TestPage "XA Served";
    begin
        asserterror P.OpenEdit();
        if GetLastErrorCode() <> 'Expression:Parse' then
            Error('code %1 %2', GetLastErrorCode(), GetLastErrorText());
        if StrPos(GetLastErrorText(), 'p60401p60401VarA xor p60401p60401VarB') = 0 then
            Error('text %1', GetLastErrorText());
    end;
}

codeunit 60499 "XA Tests"
{
    Subtype = Test;

    [Test]
    procedure Visible()
    var
        P: TestPage "XA Visible";
    begin
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure OpenView()
    var
        P: TestPage "XA OpenView";
    begin
        P.OpenView();
        P.Close();
    end;

    [Test]
    procedure Source()
    var
        P: TestPage "XA Source";
    begin
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure Document()
    var
        P: TestPage "XA Document";
    begin
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure BasicArea()
    var
        P: TestPage "XA BasicArea";
    begin
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure NoTrigger()
    var
        P: TestPage "XA NoTrigger";
    begin
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure TwoActions()
    var
        P: TestPage "XA TwoActions";
    begin
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure NoOnOpen()
    var
        P: TestPage "XA NoOnOpen";
    begin
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure OnOpenOther()
    var
        P: TestPage "XA OnOpenOther";
    begin
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure Reversed()
    var
        P: TestPage "XA Reversed";
    begin
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure Nested()
    var
        P: TestPage "XA Nested";
    begin
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure FieldNoArea()
    var
        P: TestPage "XA FieldNoArea";
    begin
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure Promoted()
    var
        P: TestPage "XA Promoted";
    begin
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure Grouped()
    var
        P: TestPage "XA Grouped";
    begin
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure FactBoxField()
    var
        P: TestPage "XA FactBoxField";
    begin
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure FactBoxProperty()
    var
        P: TestPage "XA FactBoxProperty";
    begin
        P.OpenEdit();
        P.Close();
    end;
}
