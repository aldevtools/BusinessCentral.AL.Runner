table 60200 "SN Row"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; A; Text[10]) { }
        field(3; Flag; Boolean) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

page 60201 "SN ServedTwo"
{
    PageType = Card;
    SourceTable = "SN Row";

    layout
    {
        area(Content)
        {
            field(C1; Rec.A) { ApplicationArea = All; ShowMandatory = VarF; }
            field(C2; Rec.A) { ApplicationArea = All; ShowMandatory = VarT; }
            field(C3; Rec.A) { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        VarT := true;
    end;

    var
        VarT: Boolean;
        VarF: Boolean;
}

page 60202 "SN ServedThree"
{
    PageType = Card;
    SourceTable = "SN Row";

    layout
    {
        area(Content)
        {
            field(C1; Rec.A) { ApplicationArea = All; ShowMandatory = VarT; }
            field(C2; Rec.A) { ApplicationArea = All; ShowMandatory = VarF; }
            field(C3; Rec.A) { ApplicationArea = All; ShowMandatory = VarT; }
            field(C4; Rec.A) { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        VarT := true;
    end;

    var
        VarT: Boolean;
        VarF: Boolean;
}

page 60203 "SN TwoPlains"
{
    PageType = Card;
    SourceTable = "SN Row";

    layout
    {
        area(Content)
        {
            field(C1; Rec.A) { ApplicationArea = All; ShowMandatory = VarT; }
            field(C2; Rec.A) { ApplicationArea = All; ShowMandatory = VarT; }
            field(C3; Rec.A) { ApplicationArea = All; }
            field(C4; Rec.A) { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        VarT := true;
    end;

    var
        VarT: Boolean;
        VarF: Boolean;
}

page 60204 "SN ServedOne"
{
    PageType = Card;
    SourceTable = "SN Row";

    layout
    {
        area(Content)
        {
            field(C1; Rec.A) { ApplicationArea = All; ShowMandatory = VarT; }
            field(C2; Rec.A) { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        VarT := true;
    end;

    var
        VarT: Boolean;
        VarF: Boolean;
}

page 60205 "SN ServedOneView"
{
    PageType = Card;
    SourceTable = "SN Row";

    layout
    {
        area(Content)
        {
            field(C1; Rec.A) { ApplicationArea = All; ShowMandatory = VarT; }
            field(C2; Rec.A) { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        VarT := true;
    end;

    var
        VarT: Boolean;
        VarF: Boolean;
}

page 60206 "SN PlainFirst"
{
    PageType = Card;
    SourceTable = "SN Row";

    layout
    {
        area(Content)
        {
            field(C1; Rec.A) { ApplicationArea = All; }
            field(C2; Rec.A) { ApplicationArea = All; ShowMandatory = VarT; }
            field(C3; Rec.A) { ApplicationArea = All; ShowMandatory = VarT; }
        }
    }

    trigger OnOpenPage()
    begin
        VarT := true;
    end;

    var
        VarT: Boolean;
        VarF: Boolean;
}

page 60207 "SN PlainBetween"
{
    PageType = Card;
    SourceTable = "SN Row";

    layout
    {
        area(Content)
        {
            field(C1; Rec.A) { ApplicationArea = All; ShowMandatory = VarT; }
            field(C2; Rec.A) { ApplicationArea = All; }
            field(C3; Rec.A) { ApplicationArea = All; ShowMandatory = VarT; }
        }
    }

    trigger OnOpenPage()
    begin
        VarT := true;
    end;

    var
        VarT: Boolean;
        VarF: Boolean;
}

page 60208 "SN LiteralTrueBeside"
{
    PageType = Card;
    SourceTable = "SN Row";

    layout
    {
        area(Content)
        {
            field(C1; Rec.A) { ApplicationArea = All; ShowMandatory = VarT; }
            field(C2; Rec.A) { ApplicationArea = All; ShowMandatory = VarT; }
            field(C3; Rec.A) { ApplicationArea = All; ShowMandatory = true; }
            field(C4; Rec.A) { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        VarT := true;
    end;

    var
        VarT: Boolean;
        VarF: Boolean;
}

page 60209 "SN LiteralFalseBeside"
{
    PageType = Card;
    SourceTable = "SN Row";

    layout
    {
        area(Content)
        {
            field(C1; Rec.A) { ApplicationArea = All; ShowMandatory = VarT; }
            field(C2; Rec.A) { ApplicationArea = All; ShowMandatory = VarT; }
            field(C3; Rec.A) { ApplicationArea = All; ShowMandatory = false; }
            field(C4; Rec.A) { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        VarT := true;
    end;

    var
        VarT: Boolean;
        VarF: Boolean;
}

page 60210 "SN NotExpression"
{
    PageType = Card;
    SourceTable = "SN Row";

    layout
    {
        area(Content)
        {
            field(C1; Rec.A) { ApplicationArea = All; ShowMandatory = VarT; }
            field(C2; Rec.A) { ApplicationArea = All; ShowMandatory = not VarF; }
            field(C3; Rec.A) { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        VarT := true;
    end;

    var
        VarT: Boolean;
        VarF: Boolean;
}

page 60211 "SN FieldExpression"
{
    PageType = Card;
    SourceTable = "SN Row";

    layout
    {
        area(Content)
        {
            field(C1; Rec.A) { ApplicationArea = All; ShowMandatory = VarT; }
            field(C2; Rec.A) { ApplicationArea = All; ShowMandatory = Rec.Flag; }
            field(C3; Rec.A) { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        VarT := true;
    end;

    var
        VarT: Boolean;
        VarF: Boolean;
}

page 60212 "SN VisibleSibling"
{
    PageType = Card;
    SourceTable = "SN Row";

    layout
    {
        area(Content)
        {
            field(C1; Rec.A) { ApplicationArea = All; ShowMandatory = VarT; }
            field(C2; Rec.A) { ApplicationArea = All; ShowMandatory = VarT; Visible = true; }
            field(C3; Rec.A) { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        VarT := true;
    end;

    var
        VarT: Boolean;
        VarF: Boolean;
}

page 60213 "SN VisiblePlain"
{
    PageType = Card;
    SourceTable = "SN Row";

    layout
    {
        area(Content)
        {
            field(C1; Rec.A) { ApplicationArea = All; ShowMandatory = VarT; }
            field(C2; Rec.A) { ApplicationArea = All; ShowMandatory = VarT; }
            field(C3; Rec.A) { ApplicationArea = All; Visible = true; }
        }
    }

    trigger OnOpenPage()
    begin
        VarT := true;
    end;

    var
        VarT: Boolean;
        VarF: Boolean;
}

page 60214 "SN ListRepeater"
{
    PageType = List;
    SourceTable = "SN Row";

    layout
    {
        area(Content)
        {
            repeater(R)
            {
            field(C1; Rec.A) { ApplicationArea = All; ShowMandatory = VarT; }
            field(C2; Rec.A) { ApplicationArea = All; ShowMandatory = VarT; }
            field(C3; Rec.A) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        VarT := true;
    end;

    var
        VarT: Boolean;
        VarF: Boolean;
}

page 60215 "SN Document"
{
    PageType = Document;
    SourceTable = "SN Row";

    layout
    {
        area(Content)
        {
            field(C1; Rec.A) { ApplicationArea = All; ShowMandatory = VarT; }
            field(C2; Rec.A) { ApplicationArea = All; ShowMandatory = VarT; }
            field(C3; Rec.A) { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        VarT := true;
    end;

    var
        VarT: Boolean;
        VarF: Boolean;
}

page 60250 "SN GroupSibling"
{
    PageType = Card;
    SourceTable = "SN Row";

    layout
    {
        area(Content)
        {
            group(G)
            {
                Visible = false;
                field(C1; Rec.A) { ApplicationArea = All; ShowMandatory = VarT; }
            }
            field(C2; Rec.A) { ApplicationArea = All; }
        }
    }

    var
        VarT: Boolean;
}
page 60251 "SN TriggerSibling"
{
    PageType = Card;
    SourceTable = "SN Row";

    layout
    {
        area(Content)
        {
            field(C1; Rec.A)
            {
                ApplicationArea = All;
                ShowMandatory = VarT;

                trigger OnValidate()
                begin
                end;
            }
            field(C2; Rec.A) { ApplicationArea = All; }
        }
    }

    var
        VarT: Boolean;
}

page 60252 "SN MovedPlain"
{
    PageType = Card;
    SourceTable = "SN Row";

    layout
    {
        area(Content)
        {
            field(C1; Rec.A) { ApplicationArea = All; }
            field(C2; Rec.A) { ApplicationArea = All; ShowMandatory = VarT; }
        }
    }

    var
        VarT: Boolean;
}

pageextension 60253 "SN MovedPlain Ext" extends "SN MovedPlain"
{
    layout
    {
        movelast(Content; C1)
    }
}

page 60260 "SN ServedNoPlain"
{
    PageType = Card;
    SourceTable = "SN Row";

    layout
    {
        area(Content)
        {
            field(C1; Rec.A) { ApplicationArea = All; ShowMandatory = VarF; }
            field(C2; Rec.A) { ApplicationArea = All; ShowMandatory = VarT; }
        }
    }

    trigger OnOpenPage()
    begin
        VarT := true;
    end;

    var
        VarT: Boolean;
        VarF: Boolean;
}

codeunit 60298 "SN Served Tests"
{
    Subtype = Test;

    [Test]
    procedure ServedTwo()
    var
        Row: Record "SN Row";
        P: TestPage "SN ServedTwo";
        Result: Text;
    begin
        Row.DeleteAll();
        Row."No." := 'A';
        Row.Insert();
        P.OpenEdit();
        Result := Format(P.C1.ShowMandatory(), 0, 2) +
            Format(P.C2.ShowMandatory(), 0, 2) +
            Format(P.C3.ShowMandatory(), 0, 2);
        P.Close();
        if Result <> '010' then
            Error(Result);
    end;

    [Test]
    procedure ServedThree()
    var
        Row: Record "SN Row";
        P: TestPage "SN ServedThree";
        Result: Text;
    begin
        Row.DeleteAll();
        Row."No." := 'A';
        Row.Insert();
        P.OpenEdit();
        Result := Format(P.C1.ShowMandatory(), 0, 2) +
            Format(P.C2.ShowMandatory(), 0, 2) +
            Format(P.C3.ShowMandatory(), 0, 2) +
            Format(P.C4.ShowMandatory(), 0, 2);
        P.Close();
        if Result <> '1010' then
            Error(Result);
    end;

    [Test]
    procedure ServedOne()
    var
        Row: Record "SN Row";
        P: TestPage "SN ServedOne";
        Result: Text;
    begin
        Row.DeleteAll();
        Row."No." := 'A';
        Row.Insert();
        P.OpenEdit();
        Result := Format(P.C1.ShowMandatory(), 0, 2) +
            Format(P.C2.ShowMandatory(), 0, 2);
        P.Close();
        if Result <> '10' then
            Error(Result);
    end;

    [Test]
    procedure ServedOneView()
    var
        Row: Record "SN Row";
        P: TestPage "SN ServedOneView";
        Result: Text;
    begin
        Row.DeleteAll();
        Row."No." := 'A';
        Row.Insert();
        P.OpenView();
        Result := Format(P.C1.ShowMandatory(), 0, 2) +
            Format(P.C2.ShowMandatory(), 0, 2);
        P.Close();
        if Result <> '10' then
            Error(Result);
    end;

    [Test]
    procedure ServedNoPlain()
    var
        Row: Record "SN Row";
        P: TestPage "SN ServedNoPlain";
        Result: Text;
    begin
        Row.DeleteAll();
        Row."No." := 'A';
        Row.Insert();
        P.OpenEdit();
        Result := Format(P.C1.ShowMandatory(), 0, 2) +
            Format(P.C2.ShowMandatory(), 0, 2);
        P.Close();
        if Result <> '01' then
            Error(Result);
    end;
}

codeunit 60299 "SN Tests"
{
    Subtype = Test;

    [Test]
    procedure PlainFirst()
    var
        Row: Record "SN Row";
        P: TestPage "SN PlainFirst";
        Result: Text;
    begin
        Row.DeleteAll();
        Row."No." := 'A';
        Row.Insert();
        P.OpenEdit();
        Result := Format(P.C1.ShowMandatory(), 0, 2) +
            Format(P.C2.ShowMandatory(), 0, 2) +
            Format(P.C3.ShowMandatory(), 0, 2);
        P.Close();

    end;

    [Test]
    procedure PlainBetween()
    var
        Row: Record "SN Row";
        P: TestPage "SN PlainBetween";
        Result: Text;
    begin
        Row.DeleteAll();
        Row."No." := 'A';
        Row.Insert();
        P.OpenEdit();
        Result := Format(P.C1.ShowMandatory(), 0, 2) +
            Format(P.C2.ShowMandatory(), 0, 2) +
            Format(P.C3.ShowMandatory(), 0, 2);
        P.Close();

    end;

    [Test]
    procedure LiteralTrueBeside()
    var
        Row: Record "SN Row";
        P: TestPage "SN LiteralTrueBeside";
        Result: Text;
    begin
        Row.DeleteAll();
        Row."No." := 'A';
        Row.Insert();
        P.OpenEdit();
        Result := Format(P.C1.ShowMandatory(), 0, 2) +
            Format(P.C2.ShowMandatory(), 0, 2) +
            Format(P.C3.ShowMandatory(), 0, 2) +
            Format(P.C4.ShowMandatory(), 0, 2);
        P.Close();

    end;

    [Test]
    procedure LiteralFalseBeside()
    var
        Row: Record "SN Row";
        P: TestPage "SN LiteralFalseBeside";
        Result: Text;
    begin
        Row.DeleteAll();
        Row."No." := 'A';
        Row.Insert();
        P.OpenEdit();
        Result := Format(P.C1.ShowMandatory(), 0, 2) +
            Format(P.C2.ShowMandatory(), 0, 2) +
            Format(P.C3.ShowMandatory(), 0, 2) +
            Format(P.C4.ShowMandatory(), 0, 2);
        P.Close();

    end;

    [Test]
    procedure NotExpression()
    var
        Row: Record "SN Row";
        P: TestPage "SN NotExpression";
        Result: Text;
    begin
        Row.DeleteAll();
        Row."No." := 'A';
        Row.Insert();
        P.OpenEdit();
        Result := Format(P.C1.ShowMandatory(), 0, 2) +
            Format(P.C2.ShowMandatory(), 0, 2) +
            Format(P.C3.ShowMandatory(), 0, 2);
        P.Close();

    end;

    [Test]
    procedure FieldExpression()
    var
        Row: Record "SN Row";
        P: TestPage "SN FieldExpression";
        Result: Text;
    begin
        Row.DeleteAll();
        Row."No." := 'A';
        Row.Insert();
        P.OpenEdit();
        Result := Format(P.C1.ShowMandatory(), 0, 2) +
            Format(P.C2.ShowMandatory(), 0, 2) +
            Format(P.C3.ShowMandatory(), 0, 2);
        P.Close();

    end;

    [Test]
    procedure VisibleSibling()
    var
        Row: Record "SN Row";
        P: TestPage "SN VisibleSibling";
        Result: Text;
    begin
        Row.DeleteAll();
        Row."No." := 'A';
        Row.Insert();
        P.OpenEdit();
        Result := Format(P.C1.ShowMandatory(), 0, 2) +
            Format(P.C2.ShowMandatory(), 0, 2) +
            Format(P.C3.ShowMandatory(), 0, 2);
        P.Close();

    end;

    [Test]
    procedure VisiblePlain()
    var
        Row: Record "SN Row";
        P: TestPage "SN VisiblePlain";
        Result: Text;
    begin
        Row.DeleteAll();
        Row."No." := 'A';
        Row.Insert();
        P.OpenEdit();
        Result := Format(P.C1.ShowMandatory(), 0, 2) +
            Format(P.C2.ShowMandatory(), 0, 2) +
            Format(P.C3.ShowMandatory(), 0, 2);
        P.Close();

    end;

    [Test]
    procedure ListRepeater()
    var
        Row: Record "SN Row";
        P: TestPage "SN ListRepeater";
        Result: Text;
    begin
        Row.DeleteAll();
        Row."No." := 'A';
        Row.Insert();
        P.OpenEdit();
        Result := Format(P.C1.ShowMandatory(), 0, 2) +
            Format(P.C2.ShowMandatory(), 0, 2) +
            Format(P.C3.ShowMandatory(), 0, 2);
        P.Close();

    end;

    [Test]
    procedure Document()
    var
        Row: Record "SN Row";
        P: TestPage "SN Document";
        Result: Text;
    begin
        Row.DeleteAll();
        Row."No." := 'A';
        Row.Insert();
        P.OpenEdit();
        Result := Format(P.C1.ShowMandatory(), 0, 2) +
            Format(P.C2.ShowMandatory(), 0, 2) +
            Format(P.C3.ShowMandatory(), 0, 2);
        P.Close();

    end;

    [Test]
    procedure GroupSibling()
    var
        Row: Record "SN Row";
        P: TestPage "SN GroupSibling";
        Result: Boolean;
    begin
        Row.DeleteAll();
        Row."No." := 'A';
        Row.Insert();
        P.OpenEdit();
        Result := P.C2.ShowMandatory();
        P.Close();
    end;

    [Test]
    procedure TriggerSibling()
    var
        Row: Record "SN Row";
        P: TestPage "SN TriggerSibling";
        Result: Boolean;
    begin
        Row.DeleteAll();
        Row."No." := 'A';
        Row.Insert();
        P.OpenEdit();
        Result := P.C2.ShowMandatory();
        P.Close();
    end;
    [Test]
    procedure TwoPlains()
    var
        Row: Record "SN Row";
        P: TestPage "SN TwoPlains";
        Result: Text;
    begin
        Row.DeleteAll();
        Row."No." := 'A';
        Row.Insert();
        P.OpenEdit();
        Result := Format(P.C1.ShowMandatory(), 0, 2) +
            Format(P.C2.ShowMandatory(), 0, 2) +
            Format(P.C3.ShowMandatory(), 0, 2) +
            Format(P.C4.ShowMandatory(), 0, 2);
        P.Close();
    end;


    [Test]
    procedure MovedPlain()
    var
        Row: Record "SN Row";
        P: TestPage "SN MovedPlain";
        Result: Boolean;
    begin
        Row.DeleteAll();
        Row."No." := 'A';
        Row.Insert();
        P.OpenEdit();
        Result := P.C1.ShowMandatory();
        P.Close();
    end;
}
