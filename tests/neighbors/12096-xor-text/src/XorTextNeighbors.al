table 60100 "XT Row"
{
    fields
    {
        field(1; "No."; Code[20]) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 60101 "XT Temp"
{
    TableType = Temporary;

    fields
    {
        field(1; "No."; Code[20]) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

page 60101 "XT ServedEditable"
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
        VarC: Boolean;
        Var_A: Boolean;
        "Var Q": Boolean;
        "Var.D": Boolean;
        VarText: Text[30];
}

page 60102 "XT ServedDocument"
{
    PageType = Document;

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
        VarC: Boolean;
        Var_A: Boolean;
        "Var Q": Boolean;
        "Var.D": Boolean;
        VarText: Text[30];
}

page 60103 "XT ServedRepeater"
{
    PageType = List;
    SourceTable = "XT Row";

    layout
    {
        area(Content)
        {
            repeater(W)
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
        VarC: Boolean;
        Var_A: Boolean;
        "Var Q": Boolean;
        "Var.D": Boolean;
        VarText: Text[30];
}

page 60104 "XT ServedSourceNew"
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
        VarC: Boolean;
        Var_A: Boolean;
        "Var Q": Boolean;
        "Var.D": Boolean;
        VarText: Text[30];
}

page 60105 "XT EnabledDocument"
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
        VarC: Boolean;
        Var_A: Boolean;
        "Var Q": Boolean;
        "Var.D": Boolean;
        VarText: Text[30];
}

page 60106 "XT EnabledView"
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
        VarC: Boolean;
        Var_A: Boolean;
        "Var Q": Boolean;
        "Var.D": Boolean;
        VarText: Text[30];
}

page 60107 "XT VisibleGroup"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            group(W)
            {
            field(Ctl; VarText) { ApplicationArea = All; Visible = VarA xor VarB; }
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
        VarC: Boolean;
        Var_A: Boolean;
        "Var Q": Boolean;
        "Var.D": Boolean;
        VarText: Text[30];
}

page 60108 "XT NoArea"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            field(Ctl; VarText) { Editable = VarA xor VarB; }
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
        VarC: Boolean;
        Var_A: Boolean;
        "Var Q": Boolean;
        "Var.D": Boolean;
        VarText: Text[30];
}

page 60109 "XT TwoFields"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            field(Ctl; VarText) { ApplicationArea = All; Editable = VarA xor VarB; }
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
        VarC: Boolean;
        Var_A: Boolean;
        "Var Q": Boolean;
        "Var.D": Boolean;
        VarText: Text[30];
}

page 60110 "XT DocumentGroup"
{
    PageType = Document;

    layout
    {
        area(Content)
        {
            group(W)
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
        VarC: Boolean;
        Var_A: Boolean;
        "Var Q": Boolean;
        "Var.D": Boolean;
        VarText: Text[30];
}

page 60111 "XT DocumentSource"
{
    PageType = Document;
    SourceTable = "XT Row";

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
        VarC: Boolean;
        Var_A: Boolean;
        "Var Q": Boolean;
        "Var.D": Boolean;
        VarText: Text[30];
}

page 60112 "XT ServedSourceEmpty"
{
    PageType = Card;
    SourceTable = "XT Row";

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
        VarC: Boolean;
        Var_A: Boolean;
        "Var Q": Boolean;
        "Var.D": Boolean;
        VarText: Text[30];
}

page 60113 "XT SourceView"
{
    PageType = Card;
    SourceTable = "XT Row";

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
        VarC: Boolean;
        Var_A: Boolean;
        "Var Q": Boolean;
        "Var.D": Boolean;
        VarText: Text[30];
}

page 60114 "XT ServedRepeaterEmpty"
{
    PageType = List;
    SourceTable = "XT Row";

    layout
    {
        area(Content)
        {
            repeater(W)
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
        VarC: Boolean;
        Var_A: Boolean;
        "Var Q": Boolean;
        "Var.D": Boolean;
        VarText: Text[30];
}

page 60115 "XT Parens"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            field(Ctl; VarText) { ApplicationArea = All; Editable = (VarA xor VarB); }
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
        VarC: Boolean;
        Var_A: Boolean;
        "Var Q": Boolean;
        "Var.D": Boolean;
        VarText: Text[30];
}

page 60116 "XT OtherCase"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            field(Ctl; VarText) { ApplicationArea = All; Editable = vara xor VarB; }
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
        VarC: Boolean;
        Var_A: Boolean;
        "Var Q": Boolean;
        "Var.D": Boolean;
        VarText: Text[30];
}

page 60117 "XT XorFalse"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            field(Ctl; VarText) { ApplicationArea = All; Editable = VarA xor false; }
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
        VarC: Boolean;
        Var_A: Boolean;
        "Var Q": Boolean;
        "Var.D": Boolean;
        VarText: Text[30];
}

page 60118 "XT XorSelf"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            field(Ctl; VarText) { ApplicationArea = All; Editable = VarA xor VarA; }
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
        VarC: Boolean;
        Var_A: Boolean;
        "Var Q": Boolean;
        "Var.D": Boolean;
        VarText: Text[30];
}

page 60119 "XT NestedOther"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            field(Ctl; VarText) { ApplicationArea = All; Editable = (VarA xor VarB) and VarB; }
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
        VarC: Boolean;
        Var_A: Boolean;
        "Var Q": Boolean;
        "Var.D": Boolean;
        VarText: Text[30];
}

page 60120 "XT OnOpenFalse"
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
        VarA := false;
    end;

    var
        VarA: Boolean;
        VarB: Boolean;
        VarC: Boolean;
        Var_A: Boolean;
        "Var Q": Boolean;
        "Var.D": Boolean;
        VarText: Text[30];
}

page 60121 "XT SecondVisible"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            field(Ctl; VarText) { ApplicationArea = All; Editable = VarA xor VarB; Visible = VarA or VarB; }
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
        VarC: Boolean;
        Var_A: Boolean;
        "Var Q": Boolean;
        "Var.D": Boolean;
        VarText: Text[30];
}

page 60122 "XT SecondAnd"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            field(Ctl; VarText) { ApplicationArea = All; Editable = VarA xor VarB; Enabled = VarA and VarB; }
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
        VarC: Boolean;
        Var_A: Boolean;
        "Var Q": Boolean;
        "Var.D": Boolean;
        VarText: Text[30];
}

page 60123 "XT ActionEnabled"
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
        VarC: Boolean;
        Var_A: Boolean;
        "Var Q": Boolean;
        "Var.D": Boolean;
        VarText: Text[30];
}

page 60124 "XT ActionNoTrigger"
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
            action(Idle)
            {
                ApplicationArea = All;
            }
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
        VarC: Boolean;
        Var_A: Boolean;
        "Var Q": Boolean;
        "Var.D": Boolean;
        VarText: Text[30];
}

page 60125 "XT Dialog"
{
    PageType = StandardDialog;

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
        VarC: Boolean;
        Var_A: Boolean;
        "Var Q": Boolean;
        "Var.D": Boolean;
        VarText: Text[30];
}

page 60126 "XT ServedUnderscore"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            field(Ctl; VarText) { ApplicationArea = All; Editable = Var_A xor VarB; }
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
        VarB := true;
    end;

    var
        VarA: Boolean;
        VarB: Boolean;
        VarC: Boolean;
        Var_A: Boolean;
        "Var Q": Boolean;
        "Var.D": Boolean;
        VarText: Text[30];
}

page 60127 "XT ServedQuoted"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            field(Ctl; VarText) { ApplicationArea = All; Editable = "Var Q" xor VarB; }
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
        VarB := true;
    end;

    var
        VarA: Boolean;
        VarB: Boolean;
        VarC: Boolean;
        Var_A: Boolean;
        "Var Q": Boolean;
        "Var.D": Boolean;
        VarText: Text[30];
}

page 60128 "XT QuotedDot"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            field(Ctl; VarText) { ApplicationArea = All; Editable = "Var.D" xor VarB; }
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
        VarC: Boolean;
        Var_A: Boolean;
        "Var Q": Boolean;
        "Var.D": Boolean;
        VarText: Text[30];
}

page 60129 "XT QuotedNoSpace"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            field(Ctl; VarText) { ApplicationArea = Basic; Editable = "VarA" xor VarB; }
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
        VarC: Boolean;
        Var_A: Boolean;
        "Var Q": Boolean;
        "Var.D": Boolean;
        VarText: Text[30];
}

page 60130 "XT SecondReversed"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            field(Ctl; VarText) { ApplicationArea = All; Editable = VarA xor VarB; Enabled = VarB or VarA; }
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
        VarC: Boolean;
        Var_A: Boolean;
        "Var Q": Boolean;
        "Var.D": Boolean;
        VarText: Text[30];
}

page 100001 "XT LongPageId"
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
        VarC: Boolean;
        Var_A: Boolean;
        "Var Q": Boolean;
        "Var.D": Boolean;
        VarText: Text[30];
}

page 60131 "XT AndOnly"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            field(Ctl; VarText) { ApplicationArea = All; Editable = VarA and VarB; }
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
        VarC: Boolean;
        Var_A: Boolean;
        "Var Q": Boolean;
        "Var.D": Boolean;
        VarText: Text[30];
}

page 60132 "XT OnOpenOtherVar"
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
        VarB := true;
    end;

    var
        VarA: Boolean;
        VarB: Boolean;
        VarC: Boolean;
        Var_A: Boolean;
        "Var Q": Boolean;
        "Var.D": Boolean;
        VarText: Text[30];
}

page 60133 "XT OnOpenTwice"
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
        VarA := true; VarA := true;
    end;

    var
        VarA: Boolean;
        VarB: Boolean;
        VarC: Boolean;
        Var_A: Boolean;
        "Var Q": Boolean;
        "Var.D": Boolean;
        VarText: Text[30];
}

page 60134 "XT OnOpenEmpty"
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
        ;
    end;

    var
        VarA: Boolean;
        VarB: Boolean;
        VarC: Boolean;
        Var_A: Boolean;
        "Var Q": Boolean;
        "Var.D": Boolean;
        VarText: Text[30];
}

page 60135 "XT NestedEnabled"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            field(Ctl; VarText) { ApplicationArea = All; Enabled = (VarA xor VarB) and VarA; }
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
        VarC: Boolean;
        Var_A: Boolean;
        "Var Q": Boolean;
        "Var.D": Boolean;
        VarText: Text[30];
}

page 60136 "XT NestedVisible"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            field(Ctl; VarText) { ApplicationArea = All; Visible = (VarA xor VarB) and VarA; }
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
        VarC: Boolean;
        Var_A: Boolean;
        "Var Q": Boolean;
        "Var.D": Boolean;
        VarText: Text[30];
}

page 60137 "XT XorNot"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            field(Ctl; VarText) { ApplicationArea = All; Editable = VarA xor not VarB; }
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
        VarC: Boolean;
        Var_A: Boolean;
        "Var Q": Boolean;
        "Var.D": Boolean;
        VarText: Text[30];
}

page 60138 "XT XorCompare"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            field(Ctl; VarText) { ApplicationArea = All; Editable = VarA xor (VarB = true); }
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
        VarC: Boolean;
        Var_A: Boolean;
        "Var Q": Boolean;
        "Var.D": Boolean;
        VarText: Text[30];
}

page 60139 "XT SecondXorInside"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            field(Ctl; VarText) { ApplicationArea = All; Editable = VarA xor VarB; Enabled = (VarA xor VarB) or VarA; }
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
        VarC: Boolean;
        Var_A: Boolean;
        "Var Q": Boolean;
        "Var.D": Boolean;
        VarText: Text[30];
}

page 60140 "XT SecondOtherVar"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            field(Ctl; VarText) { ApplicationArea = All; Editable = VarA xor VarB; Enabled = VarA or VarC; }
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
        VarC: Boolean;
        Var_A: Boolean;
        "Var Q": Boolean;
        "Var.D": Boolean;
        VarText: Text[30];
}

page 60141 "XT Grid"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            grid(W)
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
        VarC: Boolean;
        Var_A: Boolean;
        "Var Q": Boolean;
        "Var.D": Boolean;
        VarText: Text[30];
}

page 60142 "XT Fixed"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            fixed(W)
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
        VarC: Boolean;
        Var_A: Boolean;
        "Var Q": Boolean;
        "Var.D": Boolean;
        VarText: Text[30];
}

page 60143 "XT ServedTwoRows"
{
    PageType = Card;
    SourceTable = "XT Row";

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
        VarC: Boolean;
        Var_A: Boolean;
        "Var Q": Boolean;
        "Var.D": Boolean;
        VarText: Text[30];
}

page 60144 "XT TempCard"
{
    PageType = Card;
    SourceTable = "XT Temp";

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
        VarC: Boolean;
        Var_A: Boolean;
        "Var Q": Boolean;
        "Var.D": Boolean;
        VarText: Text[30];
}

page 60145 "XT TempRepeater"
{
    PageType = List;
    SourceTable = "XT Temp";

    layout
    {
        area(Content)
        {
            repeater(W)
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
        VarC: Boolean;
        Var_A: Boolean;
        "Var Q": Boolean;
        "Var.D": Boolean;
        VarText: Text[30];
}

page 60146 "XT DocumentView"
{
    PageType = Document;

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
        VarC: Boolean;
        Var_A: Boolean;
        "Var Q": Boolean;
        "Var.D": Boolean;
        VarText: Text[30];
}

page 60147 "XT ServedEnabled"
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
        VarC: Boolean;
        Var_A: Boolean;
        "Var Q": Boolean;
        "Var.D": Boolean;
        VarText: Text[30];
}

codeunit 60198 "XT Served Tests"
{
    Subtype = Test;

    [Test]
    procedure ServedEditable()
    var
        Row: Record "XT Row";
        P: TestPage "XT ServedEditable";
    begin
        Row.DeleteAll();
        asserterror P.OpenEdit();
        if GetLastErrorCode() <> 'Expression:Parse' then
            Error('code %1 %2', GetLastErrorCode(), GetLastErrorText());
        if StrPos(GetLastErrorText(), 'xor') = 0 then
            Error('text %1', GetLastErrorText());
    end;

    [Test]
    procedure ServedDocument()
    var
        Row: Record "XT Row";
        P: TestPage "XT ServedDocument";
    begin
        Row.DeleteAll();
        asserterror P.OpenEdit();
        if GetLastErrorCode() <> 'Expression:Parse' then
            Error('code %1 %2', GetLastErrorCode(), GetLastErrorText());
        if StrPos(GetLastErrorText(), 'xor') = 0 then
            Error('text %1', GetLastErrorText());
    end;

    [Test]
    procedure ServedRepeater()
    var
        Row: Record "XT Row";
        P: TestPage "XT ServedRepeater";
    begin
        Row.DeleteAll();
        Row."No." := 'A';
        Row.Insert();
        asserterror P.OpenEdit();
        if GetLastErrorCode() <> 'Expression:Parse' then
            Error('code %1 %2', GetLastErrorCode(), GetLastErrorText());
        if StrPos(GetLastErrorText(), 'xor') = 0 then
            Error('text %1', GetLastErrorText());
    end;

    [Test]
    procedure ServedSourceNew()
    var
        Row: Record "XT Row";
        P: TestPage "XT ServedSourceNew";
    begin
        Row.DeleteAll();
        asserterror P.OpenNew();
        if GetLastErrorCode() <> 'Expression:Parse' then
            Error('code %1 %2', GetLastErrorCode(), GetLastErrorText());
        if StrPos(GetLastErrorText(), 'xor') = 0 then
            Error('text %1', GetLastErrorText());
    end;

    [Test]
    procedure ServedSourceEmpty()
    var
        Row: Record "XT Row";
        P: TestPage "XT ServedSourceEmpty";
    begin
        Row.DeleteAll();
        asserterror P.OpenEdit();
        if GetLastErrorCode() <> 'Expression:Parse' then
            Error('code %1 %2', GetLastErrorCode(), GetLastErrorText());
        if StrPos(GetLastErrorText(), 'xor') = 0 then
            Error('text %1', GetLastErrorText());
    end;

    [Test]
    procedure ServedRepeaterEmpty()
    var
        Row: Record "XT Row";
        P: TestPage "XT ServedRepeaterEmpty";
    begin
        Row.DeleteAll();
        asserterror P.OpenEdit();
        if GetLastErrorCode() <> 'Expression:Parse' then
            Error('code %1 %2', GetLastErrorCode(), GetLastErrorText());
        if StrPos(GetLastErrorText(), 'xor') = 0 then
            Error('text %1', GetLastErrorText());
    end;

    [Test]
    procedure ServedUnderscore()
    var
        Row: Record "XT Row";
        P: TestPage "XT ServedUnderscore";
    begin
        Row.DeleteAll();
        asserterror P.OpenEdit();
        if GetLastErrorCode() <> 'Expression:Parse' then
            Error('code %1 %2', GetLastErrorCode(), GetLastErrorText());
        if StrPos(GetLastErrorText(), 'xor') = 0 then
            Error('text %1', GetLastErrorText());
    end;

    [Test]
    procedure ServedQuoted()
    var
        Row: Record "XT Row";
        P: TestPage "XT ServedQuoted";
    begin
        Row.DeleteAll();
        asserterror P.OpenEdit();
        if GetLastErrorCode() <> 'Expression:Parse' then
            Error('code %1 %2', GetLastErrorCode(), GetLastErrorText());
        if StrPos(GetLastErrorText(), 'xor') = 0 then
            Error('text %1', GetLastErrorText());
    end;

    [Test]
    procedure ServedTwoRows()
    var
        Row: Record "XT Row";
        P: TestPage "XT ServedTwoRows";
    begin
        Row.DeleteAll();
        Row."No." := 'A';
        Row.Insert();
        Row."No." := 'B';
        Row.Insert();
        asserterror P.OpenEdit();
        if GetLastErrorCode() <> 'Expression:Parse' then
            Error('code %1 %2', GetLastErrorCode(), GetLastErrorText());
        if StrPos(GetLastErrorText(), 'xor') = 0 then
            Error('text %1', GetLastErrorText());
    end;

    [Test]
    procedure ServedEnabled()
    var
        Row: Record "XT Row";
        P: TestPage "XT ServedEnabled";
    begin
        Row.DeleteAll();
        asserterror P.OpenEdit();
        if GetLastErrorCode() <> 'Expression:Parse' then
            Error('code %1 %2', GetLastErrorCode(), GetLastErrorText());
        if StrPos(GetLastErrorText(), 'xor') = 0 then
            Error('text %1', GetLastErrorText());
    end;
}

codeunit 60199 "XT Tests"
{
    Subtype = Test;

    [Test]
    procedure EnabledDocument()
    var
        Row: Record "XT Row";
        P: TestPage "XT EnabledDocument";
    begin
        Row.DeleteAll();
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure EnabledView()
    var
        Row: Record "XT Row";
        P: TestPage "XT EnabledView";
    begin
        Row.DeleteAll();
        P.OpenView();
        P.Close();
    end;

    [Test]
    procedure VisibleGroup()
    var
        Row: Record "XT Row";
        P: TestPage "XT VisibleGroup";
    begin
        Row.DeleteAll();
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure NoArea()
    var
        Row: Record "XT Row";
        P: TestPage "XT NoArea";
    begin
        Row.DeleteAll();
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure TwoFields()
    var
        Row: Record "XT Row";
        P: TestPage "XT TwoFields";
    begin
        Row.DeleteAll();
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure DocumentGroup()
    var
        Row: Record "XT Row";
        P: TestPage "XT DocumentGroup";
    begin
        Row.DeleteAll();
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure DocumentSource()
    var
        Row: Record "XT Row";
        P: TestPage "XT DocumentSource";
    begin
        Row.DeleteAll();
        Row."No." := 'A';
        Row.Insert();
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure SourceView()
    var
        Row: Record "XT Row";
        P: TestPage "XT SourceView";
    begin
        Row.DeleteAll();
        Row."No." := 'A';
        Row.Insert();
        P.OpenView();
        P.Close();
    end;

    [Test]
    procedure Parens()
    var
        Row: Record "XT Row";
        P: TestPage "XT Parens";
    begin
        Row.DeleteAll();
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure OtherCase()
    var
        Row: Record "XT Row";
        P: TestPage "XT OtherCase";
    begin
        Row.DeleteAll();
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure XorFalse()
    var
        Row: Record "XT Row";
        P: TestPage "XT XorFalse";
    begin
        Row.DeleteAll();
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure XorSelf()
    var
        Row: Record "XT Row";
        P: TestPage "XT XorSelf";
    begin
        Row.DeleteAll();
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure NestedOther()
    var
        Row: Record "XT Row";
        P: TestPage "XT NestedOther";
    begin
        Row.DeleteAll();
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure OnOpenFalse()
    var
        Row: Record "XT Row";
        P: TestPage "XT OnOpenFalse";
    begin
        Row.DeleteAll();
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure SecondVisible()
    var
        Row: Record "XT Row";
        P: TestPage "XT SecondVisible";
    begin
        Row.DeleteAll();
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure SecondAnd()
    var
        Row: Record "XT Row";
        P: TestPage "XT SecondAnd";
    begin
        Row.DeleteAll();
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure ActionEnabled()
    var
        Row: Record "XT Row";
        P: TestPage "XT ActionEnabled";
    begin
        Row.DeleteAll();
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure ActionNoTrigger()
    var
        Row: Record "XT Row";
        P: TestPage "XT ActionNoTrigger";
    begin
        Row.DeleteAll();
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure Dialog()
    var
        Row: Record "XT Row";
        P: TestPage "XT Dialog";
    begin
        Row.DeleteAll();
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure QuotedDot()
    var
        Row: Record "XT Row";
        P: TestPage "XT QuotedDot";
    begin
        Row.DeleteAll();
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure QuotedNoSpace()
    var
        Row: Record "XT Row";
        P: TestPage "XT QuotedNoSpace";
    begin
        Row.DeleteAll();
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure SecondReversed()
    var
        Row: Record "XT Row";
        P: TestPage "XT SecondReversed";
    begin
        Row.DeleteAll();
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure LongPageId()
    var
        Row: Record "XT Row";
        P: TestPage "XT LongPageId";
    begin
        Row.DeleteAll();
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure AndOnly()
    var
        Row: Record "XT Row";
        P: TestPage "XT AndOnly";
    begin
        Row.DeleteAll();
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure OnOpenOtherVar()
    var
        Row: Record "XT Row";
        P: TestPage "XT OnOpenOtherVar";
    begin
        Row.DeleteAll();
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure OnOpenTwice()
    var
        Row: Record "XT Row";
        P: TestPage "XT OnOpenTwice";
    begin
        Row.DeleteAll();
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure OnOpenEmpty()
    var
        Row: Record "XT Row";
        P: TestPage "XT OnOpenEmpty";
    begin
        Row.DeleteAll();
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure NestedEnabled()
    var
        Row: Record "XT Row";
        P: TestPage "XT NestedEnabled";
    begin
        Row.DeleteAll();
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure NestedVisible()
    var
        Row: Record "XT Row";
        P: TestPage "XT NestedVisible";
    begin
        Row.DeleteAll();
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure XorNot()
    var
        Row: Record "XT Row";
        P: TestPage "XT XorNot";
    begin
        Row.DeleteAll();
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure XorCompare()
    var
        Row: Record "XT Row";
        P: TestPage "XT XorCompare";
    begin
        Row.DeleteAll();
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure SecondXorInside()
    var
        Row: Record "XT Row";
        P: TestPage "XT SecondXorInside";
    begin
        Row.DeleteAll();
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure SecondOtherVar()
    var
        Row: Record "XT Row";
        P: TestPage "XT SecondOtherVar";
    begin
        Row.DeleteAll();
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure Grid()
    var
        Row: Record "XT Row";
        P: TestPage "XT Grid";
    begin
        Row.DeleteAll();
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure Fixed()
    var
        Row: Record "XT Row";
        P: TestPage "XT Fixed";
    begin
        Row.DeleteAll();
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure TempCard()
    var
        Row: Record "XT Row";
        P: TestPage "XT TempCard";
    begin
        Row.DeleteAll();
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure TempRepeater()
    var
        Row: Record "XT Row";
        P: TestPage "XT TempRepeater";
    begin
        Row.DeleteAll();
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure DocumentView()
    var
        Row: Record "XT Row";
        P: TestPage "XT DocumentView";
    begin
        Row.DeleteAll();
        P.OpenView();
        P.Close();
    end;
}
