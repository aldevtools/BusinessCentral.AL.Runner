table 60200 "SN Row"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Needs; Boolean) { }
        field(3; Qty; Integer) { }
        field(4; A; Text[30]) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

page 60201 "SN CardBoundBool"
{
    PageType = Card;
    SourceTable = "SN Row";

    layout
    {
        area(Content)
        {
            field(NeedsFld; Rec.Needs) { ApplicationArea = All; }
            field(QtyFld; Rec.Qty) { ApplicationArea = All; }
            field(Ctl; Rec.A) { ApplicationArea = All; ShowMandatory = Rec.Needs; }
        }
    }

    var
        VarA: Boolean;
        VarText: Text[30];
}

page 60202 "SN CardBoundInt"
{
    PageType = Card;
    SourceTable = "SN Row";

    layout
    {
        area(Content)
        {
            field(NeedsFld; Rec.Needs) { ApplicationArea = All; }
            field(QtyFld; Rec.Qty) { ApplicationArea = All; }
            field(Ctl; Rec.A) { ApplicationArea = All; ShowMandatory = Rec.Qty > 0; }
        }
    }

    var
        VarA: Boolean;
        VarText: Text[30];
}

page 60203 "SN CardBoundText"
{
    PageType = Card;
    SourceTable = "SN Row";

    layout
    {
        area(Content)
        {
            field(NeedsFld; Rec.Needs) { ApplicationArea = All; }
            field(QtyFld; Rec.Qty) { ApplicationArea = All; }
            field(Ctl; Rec.A) { ApplicationArea = All; ShowMandatory = Rec.A <> ''; }
        }
    }

    var
        VarA: Boolean;
        VarText: Text[30];
}

page 60204 "SN CardVarRecord"
{
    PageType = Card;
    SourceTable = "SN Row";

    layout
    {
        area(Content)
        {
            field(NeedsFld; Rec.Needs) { ApplicationArea = All; }
            field(QtyFld; Rec.Qty) { ApplicationArea = All; }
            field(Ctl; VarText) { ApplicationArea = All; ShowMandatory = Rec.Needs; }
        }
    }

    var
        VarA: Boolean;
        VarText: Text[30];
}

page 60205 "SN CardVarOnly"
{
    PageType = Card;
    SourceTable = "SN Row";

    layout
    {
        area(Content)
        {
            field(NeedsFld; Rec.Needs) { ApplicationArea = All; }
            field(QtyFld; Rec.Qty) { ApplicationArea = All; }
            field(Ctl; VarText) { ApplicationArea = All; ShowMandatory = not VarA; }
        }
    }

    var
        VarA: Boolean;
        VarText: Text[30];
}

page 60206 "SN ListBoundInt"
{
    PageType = List;
    SourceTable = "SN Row";

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
            field(NeedsFld; Rec.Needs) { ApplicationArea = All; }
            field(QtyFld; Rec.Qty) { ApplicationArea = All; }
            field(Ctl; Rec.A) { ApplicationArea = All; ShowMandatory = Rec.Qty > 0; }
            }
        }
    }

    var
        VarA: Boolean;
        VarText: Text[30];
}

page 60207 "SN ListVarRecord"
{
    PageType = List;
    SourceTable = "SN Row";

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
            field(NeedsFld; Rec.Needs) { ApplicationArea = All; }
            field(QtyFld; Rec.Qty) { ApplicationArea = All; }
            field(Ctl; VarText) { ApplicationArea = All; ShowMandatory = Rec.Needs; }
            }
        }
    }

    var
        VarA: Boolean;
        VarText: Text[30];
}

page 60208 "SN SheetVarText"
{
    PageType = Worksheet;
    SourceTable = "SN Row";

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
            field(NeedsFld; Rec.Needs) { ApplicationArea = All; }
            field(QtyFld; Rec.Qty) { ApplicationArea = All; }
            field(AFld; Rec.A) { ApplicationArea = All; }
            field(Ctl; VarText) { ApplicationArea = All; ShowMandatory = Rec.A <> 'x'; }
            }
        }
    }

    var
        VarA: Boolean;
        VarText: Text[30];
}

page 60209 "SN SheetBoundBool"
{
    PageType = Worksheet;
    SourceTable = "SN Row";

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
            field(NeedsFld; Rec.Needs) { ApplicationArea = All; }
            field(QtyFld; Rec.Qty) { ApplicationArea = All; }
            field(Ctl; Rec.A) { ApplicationArea = All; ShowMandatory = Rec.Needs; }
            }
        }
    }

    var
        VarA: Boolean;
        VarText: Text[30];
}

page 60210 "SN DocumentVarOnly"
{
    PageType = Document;
    SourceTable = "SN Row";

    layout
    {
        area(Content)
        {
            field(NeedsFld; Rec.Needs) { ApplicationArea = All; }
            field(QtyFld; Rec.Qty) { ApplicationArea = All; }
            field(Ctl; VarText) { ApplicationArea = All; ShowMandatory = not VarA; }
        }
    }

    var
        VarA: Boolean;
        VarText: Text[30];
}

page 60211 "SN CardHasLinks"
{
    PageType = Card;
    SourceTable = "SN Row";

    layout
    {
        area(Content)
        {
            field(Ctl; Rec.A) { ApplicationArea = All; ShowMandatory = Rec.HasLinks; }
        }
    }
}

page 60212 "SN CardCalls"
{
    PageType = Card;
    SourceTable = "SN Row";

    layout
    {
        area(Content)
        {
            field(NoFld; Rec."No.") { ApplicationArea = All; }
            field(Ctl; Rec.A) { ApplicationArea = All; ShowMandatory = Required; }
        }
    }

    local procedure Required(): Boolean
    var
        Values: array[2] of Integer;
        Dimension: Integer;
    begin
        Dimension := 1;
        exit(ArrayLen(Values, Dimension) > 0);
    end;
}

page 60213 "SN CardSibling"
{
    PageType = Card;
    SourceTable = "SN Row";

    layout
    {
        area(Content)
        {
            field(Ctl; Rec.A) { ApplicationArea = All; ShowMandatory = VarA; }
            field(Plain; Rec.A) { ApplicationArea = All; }
        }
    }

    var
        VarA: Boolean;
}

codeunit 60220 "SN Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure CardBoundBool()
    var
        Row: Record "SN Row";
        P: TestPage "SN CardBoundBool";
    begin
        Row.DeleteAll();
        Row."No." := 'A';
        Row.Needs := true;
        Row.Qty := 1;
        Row.Insert();
        P.OpenView();
        if not P.Ctl.ShowMandatory() then
            Error('No');
        P.Close();
    end;

    [Test]
    procedure CardBoundInt()
    var
        Row: Record "SN Row";
        P: TestPage "SN CardBoundInt";
    begin
        Row.DeleteAll();
        Row."No." := 'A';
        Row.Needs := true;
        Row.Qty := 1;
        Row.Insert();
        P.OpenView();
        if not P.Ctl.ShowMandatory() then
            Error('No');
        P.Close();
    end;

    [Test]
    procedure CardVarOnly()
    var
        Row: Record "SN Row";
        P: TestPage "SN CardVarOnly";
    begin
        Row.DeleteAll();
        Row."No." := 'A';
        Row.Needs := true;
        Row.Qty := 1;
        Row.Insert();
        P.OpenView();
        if not P.Ctl.ShowMandatory() then
            Error('No');
        P.Close();
    end;

    [Test]
    procedure SheetVarText()
    var
        Row: Record "SN Row";
        P: TestPage "SN SheetVarText";
    begin
        Row.DeleteAll();
        Row."No." := 'A';
        Row.Needs := true;
        Row.Qty := 1;
        Row.Insert();
        P.OpenView();
        if not P.Ctl.ShowMandatory() then
            Error('No');
        P.Close();
    end;

    [Test]
    procedure CardBoundText()
    var
        Row: Record "SN Row";
        P: TestPage "SN CardBoundText";
    begin
        Row.DeleteAll();
        Row."No." := 'A';
        Row.Needs := true;
        Row.Qty := 1;
        Row.Insert();
        P.OpenView();
        if not P.Ctl.ShowMandatory() then
            Error('No');
        P.Close();
    end;

    [Test]
    procedure CardVarRecord()
    var
        Row: Record "SN Row";
        P: TestPage "SN CardVarRecord";
    begin
        Row.DeleteAll();
        Row."No." := 'A';
        Row.Needs := true;
        Row.Qty := 1;
        Row.Insert();
        P.OpenView();
        if not P.Ctl.ShowMandatory() then
            Error('No');
        P.Close();
    end;

    [Test]
    procedure ListBoundInt()
    var
        Row: Record "SN Row";
        P: TestPage "SN ListBoundInt";
    begin
        Row.DeleteAll();
        Row."No." := 'A';
        Row.Needs := true;
        Row.Qty := 1;
        Row.Insert();
        P.OpenView();
        if not P.Ctl.ShowMandatory() then
            Error('No');
        P.Close();
    end;

    [Test]
    procedure ListVarRecord()
    var
        Row: Record "SN Row";
        P: TestPage "SN ListVarRecord";
    begin
        Row.DeleteAll();
        Row."No." := 'A';
        Row.Needs := true;
        Row.Qty := 1;
        Row.Insert();
        P.OpenView();
        if not P.Ctl.ShowMandatory() then
            Error('No');
        P.Close();
    end;

    [Test]
    procedure SheetBoundBool()
    var
        Row: Record "SN Row";
        P: TestPage "SN SheetBoundBool";
    begin
        Row.DeleteAll();
        Row."No." := 'A';
        Row.Needs := true;
        Row.Qty := 1;
        Row.Insert();
        P.OpenView();
        if not P.Ctl.ShowMandatory() then
            Error('No');
        P.Close();
    end;

    [Test]
    procedure DocumentVarOnly()
    var
        Row: Record "SN Row";
        P: TestPage "SN DocumentVarOnly";
    begin
        Row.DeleteAll();
        Row."No." := 'A';
        Row.Needs := true;
        Row.Qty := 1;
        Row.Insert();
        P.OpenView();
        if not P.Ctl.ShowMandatory() then
            Error('No');
        P.Close();
    end;

    [Test]
    procedure CardHasLinks_OtherRead()
    var
        P: TestPage "SN CardHasLinks";
    begin
        P.OpenView();
        P.Ctl.AssertEquals('');
        P.Close();
    end;

    // The page's ShowMandatory calls a procedure the runner cannot lower; a test that never reads it runs.
    [Test]
    procedure CardCalls_OtherRead()
    var
        Row: Record "SN Row";
        P: TestPage "SN CardCalls";
    begin
        Row.DeleteAll();
        Row."No." := 'A';
        Row.Insert();
        P.OpenView();
        P.NoFld.AssertEquals('A');
        P.Close();
    end;

    // A control without the property next to a computed one stays refused, as on main.
    [Test]
    procedure CardSibling_Refused()
    var
        P: TestPage "SN CardSibling";
    begin
        P.OpenView();
        if P.Plain.ShowMandatory() then
            Error('Yes');
        P.Close();
    end;
}
