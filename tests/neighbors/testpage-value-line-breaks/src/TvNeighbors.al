// Neighbors of TestPage Value() of a control whose text holds a line break (assumption testpage-value-line-breaks, corpus PR 2116).
// The measured shapes: a plain Text field or Text variable, and a MultiLine Text variable, on a Card or a List page. Each test
// changes one fact of those shapes. A test states the value BC gave for the shape it is next to, or the unchanged text; it is
// not a pin.

table 79700 "NB TV Rec"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { DataClassification = SystemMetadata; }
        field(2; Short; Text[100]) { DataClassification = SystemMetadata; }
        field(3; CodeF; Code[100]) { DataClassification = SystemMetadata; }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

codeunit 79701 "NB TV Cfg"
{
    SingleInstance = true;
    var
        Txt: Text;

    procedure SetTxt(NewTxt: Text)
    begin
        Txt := NewTxt;
    end;

    procedure GetTxt(): Text
    begin
        exit(Txt);
    end;
}

page 79702 "NB TV Card"
{
    PageType = Card;
    SourceTable = "NB TV Rec";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(ShortF; Rec.Short) { ApplicationArea = All; }
            field(CodeFld; Rec.CodeF) { ApplicationArea = All; }
            field(VarF; VarTxt) { ApplicationArea = All; }
            field(MultiF; VarTxt)
            {
                ApplicationArea = All;
                MultiLine = true;
            }
            field(RichF; VarTxt)
            {
                ApplicationArea = All;
                MultiLine = true;
                ExtendedDatatype = RichContent;
            }
            field(RichOnlyF; VarTxt)
            {
                ApplicationArea = All;
                ExtendedDatatype = RichContent;
            }
            field(MultiFalseF; VarTxt)
            {
                ApplicationArea = All;
                MultiLine = false;
            }
            field(MultiRecF; Rec.Short)
            {
                ApplicationArea = All;
                MultiLine = true;
            }
            field(CodeVarF; VarCode) { ApplicationArea = All; }
            field(ExprF; GetTxt()) { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        VarTxt := Cfg.GetTxt();
        VarCode := CopyStr(Cfg.GetTxt(), 1, 100);
    end;

    local procedure GetTxt(): Text
    begin
        exit(Cfg.GetTxt());
    end;

    var
        Cfg: Codeunit "NB TV Cfg";
        VarTxt: Text;
        VarCode: Code[100];
}

page 79703 "NB TV List"
{
    PageType = List;
    SourceTable = "NB TV Rec";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rep)
            {
                field(ShortF; Rec.Short) { ApplicationArea = All; }
                field(VarF; VarTxt) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        VarTxt := Cfg.GetTxt();
    end;

    var
        Cfg: Codeunit "NB TV Cfg";
        VarTxt: Text;
}

page 79704 "NB TV Document"
{
    PageType = Document;
    SourceTable = "NB TV Rec";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(ShortF; Rec.Short) { ApplicationArea = All; }
            field(VarF; VarTxt) { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        VarTxt := Cfg.GetTxt();
    end;

    var
        Cfg: Codeunit "NB TV Cfg";
        VarTxt: Text;
}

page 79705 "NB TV Worksheet"
{
    PageType = Worksheet;
    SourceTable = "NB TV Rec";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rep)
            {
                field(ShortF; Rec.Short) { ApplicationArea = All; }
                field(VarF; VarTxt) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        VarTxt := Cfg.GetTxt();
    end;

    var
        Cfg: Codeunit "NB TV Cfg";
        VarTxt: Text;
}

codeunit 79706 "NB TV Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Cfg: Codeunit "NB TV Cfg";

    local procedure Raw(): Text
    var
        Cr: Text[1];
        Lf: Text[1];
    begin
        Cr[1] := 13;
        Lf[1] := 10;
        exit('a' + Cr + Lf + 'b');
    end;

    local procedure Seed(Value: Text)
    var
        Row: Record "NB TV Rec";
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Short := CopyStr(Value, 1, MaxStrLen(Row.Short));
        Row.CodeF := CopyStr(Value, 1, MaxStrLen(Row.CodeF));
        Row.Insert();
        Cfg.SetTxt(Value);
    end;

    local procedure Expect(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got a length of %1, wanted %2', StrLen(Got), StrLen(Want));
    end;

    // Measured shapes (served, flagged).

    [Test]
    procedure Card_PlainVar_Crlf()
    var
        Card: TestPage "NB TV Card";
    begin
        Seed(Raw());
        Card.OpenView();
        Expect(Card.VarF.Value(), 'a b');
    end;

    [Test]
    procedure Card_PlainRecField_Crlf()
    var
        Card: TestPage "NB TV Card";
    begin
        Seed(Raw());
        Card.OpenView();
        Expect(Card.ShortF.Value(), 'a b');
    end;

    [Test]
    procedure List_PlainRecField_Crlf()
    var
        List: TestPage "NB TV List";
    begin
        Seed(Raw());
        List.OpenView();
        Expect(List.ShortF.Value(), 'a b');
    end;

    [Test]
    procedure List_PlainVar_Crlf()
    var
        List: TestPage "NB TV List";
    begin
        Seed(Raw());
        List.OpenView();
        Expect(List.VarF.Value(), 'a b');
    end;

    [Test]
    procedure Card_MultiLineVar_Unchanged()
    var
        Card: TestPage "NB TV Card";
    begin
        Seed(Raw());
        Card.OpenView();
        Expect(Card.MultiF.Value(), Raw());
    end;

    [Test]
    procedure Card_RichContentVar_Unchanged()
    var
        Card: TestPage "NB TV Card";
    begin
        Seed(Raw());
        Card.OpenView();
        Expect(Card.RichF.Value(), Raw());
    end;

    [Test]
    procedure Card_SetValue_ValueAfterIsCollapsed()
    var
        Card: TestPage "NB TV Card";
    begin
        Seed('x');
        Card.OpenEdit();
        Card.ShortF.SetValue(Raw());
        Expect(Card.ShortF.Value(), 'a b');
    end;

    // The stored value is never touched: the same on main and head.

    [Test]
    procedure Card_SetValue_StoredStaysRaw()
    var
        Card: TestPage "NB TV Card";
        Row: Record "NB TV Rec";
    begin
        Seed('x');
        Card.OpenEdit();
        Card.ShortF.SetValue(Raw());
        Card.Close();
        Row.Get(1);
        Expect(Row.Short, Raw());
    end;

    // A text without a line break: main's result.

    [Test]
    procedure Card_PlainVar_NoBreak()
    var
        Card: TestPage "NB TV Card";
    begin
        Seed('a b');
        Card.OpenView();
        Expect(Card.VarF.Value(), 'a b');
    end;

    // AssertEquals is not changed.

    [Test]
    procedure Card_AssertEquals_PlainVar_Crlf()
    var
        Card: TestPage "NB TV Card";
    begin
        Seed(Raw());
        Card.OpenView();
        Card.VarF.AssertEquals(Raw());
    end;

    // Refused shapes.

    [Test]
    procedure Card_MultiLineRecField()
    var
        Card: TestPage "NB TV Card";
    begin
        Seed(Raw());
        Card.OpenView();
        Expect(Card.MultiRecF.Value(), Raw());
    end;

    [Test]
    procedure Card_RichContentWithoutMultiLine()
    var
        Card: TestPage "NB TV Card";
    begin
        Seed(Raw());
        Card.OpenView();
        Expect(Card.RichOnlyF.Value(), Raw());
    end;

    [Test]
    procedure Card_MultiLineFalse()
    var
        Card: TestPage "NB TV Card";
    begin
        Seed(Raw());
        Card.OpenView();
        Expect(Card.MultiFalseF.Value(), 'a b');
    end;

    [Test]
    procedure Card_CodeField()
    var
        Card: TestPage "NB TV Card";
    begin
        Seed(Raw());
        Card.OpenView();
        Expect(Card.CodeFld.Value(), 'A B');
    end;

    [Test]
    procedure Card_CodeVar()
    var
        Card: TestPage "NB TV Card";
    begin
        Seed(Raw());
        Card.OpenView();
        Expect(Card.CodeVarF.Value(), 'a b');
    end;

    [Test]
    procedure Card_ExpressionSource()
    var
        Card: TestPage "NB TV Card";
    begin
        Seed(Raw());
        Card.OpenView();
        Expect(Card.ExprF.Value(), 'a b');
    end;

    [Test]
    procedure Document_PlainVar()
    var
        Doc: TestPage "NB TV Document";
    begin
        Seed(Raw());
        Doc.OpenView();
        Expect(Doc.VarF.Value(), 'a b');
    end;

    [Test]
    procedure Worksheet_PlainVar()
    var
        Sheet: TestPage "NB TV Worksheet";
    begin
        Seed(Raw());
        Sheet.OpenView();
        Expect(Sheet.VarF.Value(), 'a b');
    end;
}
