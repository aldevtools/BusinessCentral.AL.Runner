table 79800 "NB HV Row"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Flag; Boolean) { }
        field(3; Quantity; Integer) { }
        field(4; Name; Text[20]) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

page 79805 "NB HV Plain List"
{
    PageType = List;
    SourceTable = "NB HV Row";
    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(NoCtl; Rec."No.") { }
                field(Quantity; Rec.Quantity) { HideValue = Rec.Flag; }
            }
        }
    }
}

page 79806 "NB HV Literal Sibling"
{
    PageType = List;
    SourceTable = "NB HV Row";
    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(Quantity; Rec.Quantity) { HideValue = Rec.Flag; }
                field(Other; Rec.Name) { HideValue = true; }
            }
        }
    }
}

page 79807 "NB HV Arithmetic Sibling"
{
    PageType = List;
    SourceTable = "NB HV Row";
    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(Quantity; Rec.Quantity) { HideValue = Rec.Flag; }
                field(Other; Rec.Name) { HideValue = (10 div Rec.Quantity) > 1; }
            }
        }
    }
}

page 79808 "NB HV Xor Sibling"
{
    PageType = List;
    SourceTable = "NB HV Row";
    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(Quantity; Rec.Quantity) { HideValue = Rec.Flag; }
                field(Other; Rec.Name) { HideValue = Rec.Flag xor Rec.Flag; }
            }
        }
    }
}

page 79809 "NB HV Forms List"
{
    PageType = List;
    SourceTable = "NB HV Row";
    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(NotCtl; Rec.Quantity) { HideValue = not Rec.Flag; }
                field(CmpCtl; Rec.Quantity) { HideValue = Rec.Quantity = 0; }
                field(VarCtl; Rec.Quantity) { HideValue = HideVar; }
            }
        }
    }
    var
        HideVar: Boolean;
        HideCurr: Boolean;
        HideOpen: Boolean;

    trigger OnAfterGetRecord()
    begin
        HideVar := Rec.Flag;
    end;

    trigger OnAfterGetCurrRecord()
    begin
        HideCurr := Rec.Flag;
    end;

    trigger OnOpenPage()
    begin
        HideOpen := true;
    end;
}

page 79812 "NB HV Forms Card"
{
    PageType = Card;
    SourceTable = "NB HV Row";
    layout
    {
        area(Content)
        {
            field(NotCtl; Rec.Quantity) { HideValue = not Rec.Flag; }
                field(CmpCtl; Rec.Quantity) { HideValue = Rec.Quantity = 0; }
                field(VarCtl; Rec.Quantity) { HideValue = HideVar; }
        }
    }
    var
        HideVar: Boolean;
        HideCurr: Boolean;
        HideOpen: Boolean;

    trigger OnAfterGetRecord()
    begin
        HideVar := Rec.Flag;
    end;

    trigger OnAfterGetCurrRecord()
    begin
        HideCurr := Rec.Flag;
    end;

    trigger OnOpenPage()
    begin
        HideOpen := true;
    end;
}

page 79813 "NB HV One Trigger List"
{
    PageType = List;
    SourceTable = "NB HV Row";
    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(VarCtl; Rec.Quantity) { HideValue = HideVar; }
            }
        }
    }
    var
        HideVar: Boolean;

    trigger OnAfterGetRecord()
    begin
        HideVar := Rec.Flag;
    end;
}

page 79814 "NB HV Plain Card"
{
    PageType = Card;
    SourceTable = "NB HV Row";
    layout
    {
        area(Content)
        {
            field(Quantity; Rec.Quantity) { HideValue = Rec.Flag; }
        }
    }
}

page 79801 "NB HV List"
{
    PageType = List;
    SourceTable = "NB HV Row";
    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(NoCtl; Rec."No.") { }
                field(FlagCtl; Rec.Flag) { }
                field(Quantity; Rec.Quantity) { HideValue = Rec.Flag; }
                field(NotCtl; Rec.Quantity) { HideValue = not Rec.Flag; }
                field(CmpCtl; Rec.Quantity) { HideValue = Rec.Quantity = 0; }
                field(VarCtl; Rec.Quantity) { HideValue = HideVar; }
                field(NotVarCtl; Rec.Quantity) { HideValue = not HideVar; }
                field(GreaterCtl; Rec.Quantity) { HideValue = Rec.Quantity > 0; }
                field(TextCtl; Rec.Quantity) { HideValue = Rec.Name = 'x'; }
                field(NameCtl; Rec.Name) { }
            }
        }
    }
    var
        HideVar: Boolean;

    trigger OnAfterGetRecord()
    begin
        HideVar := Rec.Flag;
    end;
}

page 79802 "NB HV Card"
{
    PageType = Card;
    SourceTable = "NB HV Row";
    layout
    {
        area(Content)
        {
            field(NoCtl; Rec."No.") { }
            field(Quantity; Rec.Quantity) { HideValue = Rec.Flag; }
            group(G)
            {
                field(Grouped; Rec.Quantity) { HideValue = Rec.Flag; }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Act) { trigger OnAction() begin end; }
        }
    }
}

page 79803 "NB HV Document"
{
    PageType = Document;
    SourceTable = "NB HV Row";
    layout { area(Content) { field(Quantity; Rec.Quantity) { HideValue = Rec.Flag; } } }
}

page 79804 "NB HV Temp List"
{
    PageType = List;
    SourceTable = "NB HV Row";
    SourceTableTemporary = true;
    layout { area(Content) { repeater(Lines) { field(Quantity; Rec.Quantity) { HideValue = Rec.Flag; } } } }
}
