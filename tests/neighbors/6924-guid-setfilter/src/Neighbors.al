table 69240 "N6924 Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; "Agent UID"; Guid) { }
        field(3; C; Code[20]) { }
        field(4; D; Date) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 69241 "N6924 Tests"
{
    Subtype = Test;

    local procedure Seed(var R: Record "N6924 Row")
    begin
        R.DeleteAll();
        R.Init();
        R.Id := 1;
        R.Insert();
        R.Init();
        R.Id := 2;
        Evaluate(R."Agent UID", '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}');
        R.D := 20240101D;
        R.Insert();
    end;

    local procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('expected %1, got %2', Expected, Actual);
    end;

    local procedure Shape(var R: Record "N6924 Row"): Text
    begin
        exit(R.GetFilter("Agent UID") + ' n=' + Format(R.Count()));
    end;

    // Other value types lowered to the typed Record.SetFilter id: main's answer stays. They run first: a refused step flags every test after it.
    [Test]
    procedure RecSetFilter_Typed_GuidValue()
    var
        R: Record "N6924 Row";
        G: Guid;
    begin
        Seed(R);
        Evaluate(G, '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}');
        R.SetFilter("Agent UID", '<>%1', G);
        Check(Format(R.Count()), '1');
    end;

    [Test]
    procedure RecSetFilter_Typed_DateValue()
    var
        R: Record "N6924 Row";
    begin
        Seed(R);
        R.SetFilter(D, '%1', 20240101D);
        Check(Format(R.Count()), '1');
    end;

    // The reporter's shape (al-runner issue 6924): the null Guid as a text literal, '<>%1'.
    [Test]
    procedure RecSetFilter_NotEqual_NullGuidLiteral()
    var
        R: Record "N6924 Row";
    begin
        Seed(R);
        R.SetFilter("Agent UID", '<>%1', '{00000000-0000-0000-0000-000000000000}');
        Check(Shape(R), '<>{00000000-0000-0000-0000-000000000000} n=1');
    end;

    [Test]
    procedure RecSetFilter_Pct1_TextGuid()
    var
        R: Record "N6924 Row";
        X: Text;
    begin
        Seed(R);
        X := '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}';
        R.SetFilter("Agent UID", '%1', X);
        Check(Shape(R), '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9} n=1');
    end;

    [Test]
    procedure RecSetFilter_NotEqual_CodeGuid()
    var
        R: Record "N6924 Row";
        X: Code[50];
    begin
        Seed(R);
        X := '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}';
        R.SetFilter("Agent UID", '<>%1', X);
        Check(Shape(R), '<>{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9} n=1');
    end;

    [Test]
    procedure RecSetFilter_Or_TwoTextGuids()
    var
        R: Record "N6924 Row";
    begin
        Seed(R);
        R.SetFilter("Agent UID", '%1|%2', '{00000000-0000-0000-0000-000000000000}', '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}');
        Check(Shape(R), '{00000000-0000-0000-0000-000000000000}|{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9} n=2');
    end;

    [Test]
    procedure RecSetFilter_NotEqual_TextLetters()
    var
        R: Record "N6924 Row";
    begin
        Seed(R);
        asserterror R.SetFilter("Agent UID", '<>%1', 'XY');
        Check(GetLastErrorCode(), 'InvalidGuidFormat');
    end;

    [Test]
    procedure FrSetFilter_NotEqual_TextNullGuid()
    var
        RecRef: RecordRef;
        R: Record "N6924 Row";
        F: FieldRef;
    begin
        Seed(R);
        RecRef.Open(Database::"N6924 Row");
        F := RecRef.Field(2);
        F.SetFilter('<>%1', '{00000000-0000-0000-0000-000000000000}');
        Check(F.GetFilter() + ' n=' + Format(RecRef.Count()), '<>{00000000-0000-0000-0000-000000000000} n=1');
    end;


    [Test]
    procedure RecSetFilter_NotEqual_EmptyText()
    var
        R: Record "N6924 Row";
    begin
        Seed(R);
        asserterror R.SetFilter("Agent UID", '<>%1', '');
        Check(GetLastErrorCode(), 'InvalidGuidFormat');
    end;

    [Test]
    procedure RecSetFilter_Pct1_CodeLetters()
    var
        R: Record "N6924 Row";
        X: Code[50];
    begin
        Seed(R);
        X := 'XY';
        asserterror R.SetFilter("Agent UID", '%1', X);
        Check(GetLastErrorCode(), 'InvalidGuidFormat');
    end;

    [Test]
    procedure RecSetFilter_Or_CodeGuids()
    var
        R: Record "N6924 Row";
        X1: Code[50];
        X2: Code[50];
    begin
        Seed(R);
        X1 := '{00000000-0000-0000-0000-000000000000}';
        X2 := '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}';
        R.SetFilter("Agent UID", '%1|%2', X1, X2);
        Check(Shape(R), '{00000000-0000-0000-0000-000000000000}|{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9} n=2');
    end;

    [Test]
    procedure FrSetFilter_NotEqual_CodeGuid()
    var
        RecRef: RecordRef;
        R: Record "N6924 Row";
        F: FieldRef;
        X: Code[50];
    begin
        Seed(R);
        RecRef.Open(Database::"N6924 Row");
        F := RecRef.Field(2);
        X := '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}';
        F.SetFilter('<>%1', X);
        Check(F.GetFilter() + ' n=' + Format(RecRef.Count()), '<>{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9} n=1');
    end;

    [Test]
    procedure FrSetFilter_Or_TextGuids()
    var
        RecRef: RecordRef;
        R: Record "N6924 Row";
        F: FieldRef;
    begin
        Seed(R);
        RecRef.Open(Database::"N6924 Row");
        F := RecRef.Field(2);
        F.SetFilter('%1|%2', '{00000000-0000-0000-0000-000000000000}', '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}');
        Check(F.GetFilter() + ' n=' + Format(RecRef.Count()), '{00000000-0000-0000-0000-000000000000}|{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9} n=2');
    end;



    [Test]
    procedure RecSetFilter_Pct1_CodeGuid()
    var
        R: Record "N6924 Row";
        X: Code[50];
    begin
        Seed(R);
        X := '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}';
        R.SetFilter("Agent UID", '%1', X);
        Check(Shape(R), '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9} n=1');
    end;

    [Test]
    procedure RecSetFilter_Pct1_CodeNoBraces()
    var
        R: Record "N6924 Row";
        X: Code[50];
    begin
        Seed(R);
        X := '1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9';
        R.SetFilter("Agent UID", '%1', X);
        Check(Shape(R), '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9} n=1');
    end;

    [Test]
    procedure RecSetFilter_NotEqual_TextNoBraces()
    var
        R: Record "N6924 Row";
        X: Text;
    begin
        Seed(R);
        X := '1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9';
        R.SetFilter("Agent UID", '<>%1', X);
        Check(Shape(R), '<>{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9} n=1');
    end;

    [Test]
    procedure RecSetFilter_Pct1_TextLower()
    var
        R: Record "N6924 Row";
        X: Text;
    begin
        Seed(R);
        X := '{1f2e3d4c-5b6a-4978-8695-a4b3c2d1e0f9}';
        R.SetFilter("Agent UID", '%1', X);
        Check(Shape(R), '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9} n=1');
    end;

    [Test]
    procedure RecSetFilter_Pct1_TextPadded()
    var
        R: Record "N6924 Row";
        X: Text;
    begin
        Seed(R);
        X := ' {1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9} ';
        R.SetFilter("Agent UID", '%1', X);
        Check(Shape(R), '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9} n=1');
    end;

    [Test]
    procedure RecSetFilter_Pct1_LiteralNoBraces()
    var
        R: Record "N6924 Row";
    begin
        Seed(R);
        R.SetFilter("Agent UID", '%1', '1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9');
        Check(Shape(R), '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9} n=1');
    end;

    [Test]
    procedure RecSetFilter_Or_TwoTextGuidsVariable()
    var
        R: Record "N6924 Row";
        X1: Text;
        X2: Text;
    begin
        Seed(R);
        X1 := '{00000000-0000-0000-0000-000000000000}';
        X2 := '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}';
        R.SetFilter("Agent UID", '%1|%2', X1, X2);
        Check(Shape(R), '{00000000-0000-0000-0000-000000000000}|{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9} n=2');
    end;

    [Test]
    procedure RecSetFilter_NotEqual_TextLettersVariable()
    var
        R: Record "N6924 Row";
        X: Text;
    begin
        Seed(R);
        X := 'XY';
        asserterror R.SetFilter("Agent UID", '<>%1', X);
        Check(GetLastErrorCode(), 'InvalidGuidFormat');
    end;

    [Test]
    procedure RecSetFilter_Pct1_EmptyVariable()
    var
        R: Record "N6924 Row";
        X: Text;
    begin
        Seed(R);
        asserterror R.SetFilter("Agent UID", '%1', X);
        Check(GetLastErrorCode(), 'InvalidGuidFormat');
    end;

    [Test]
    procedure FrSetFilter_NotEqual_TextNullGuidVariable()
    var
        RecRef: RecordRef;
        R: Record "N6924 Row";
        F: FieldRef;
        X: Text;
    begin
        Seed(R);
        RecRef.Open(Database::"N6924 Row");
        F := RecRef.Field(2);
        X := '{00000000-0000-0000-0000-000000000000}';
        F.SetFilter('<>%1', X);
        Check(F.GetFilter() + ' n=' + Format(RecRef.Count()), '<>{00000000-0000-0000-0000-000000000000} n=1');
    end;

    [Test]
    procedure FrSetFilter_NotEqual_TextLetters()
    var
        RecRef: RecordRef;
        F: FieldRef;
    begin
        RecRef.Open(Database::"N6924 Row");
        F := RecRef.Field(2);
        asserterror F.SetFilter('<>%1', 'XY');
        Check(GetLastErrorCode(), 'InvalidGuidFormat');
    end;

    [Test]
    procedure FrSetFilter_NotEqual_EmptyText()
    var
        RecRef: RecordRef;
        F: FieldRef;
    begin
        RecRef.Open(Database::"N6924 Row");
        F := RecRef.Field(2);
        asserterror F.SetFilter('<>%1', '');
        Check(GetLastErrorCode(), 'InvalidGuidFormat');
    end;

    [Test]
    procedure FrSetFilter_Pct1_EmptyText()
    var
        RecRef: RecordRef;
        F: FieldRef;
    begin
        RecRef.Open(Database::"N6924 Row");
        F := RecRef.Field(2);
        asserterror F.SetFilter('%1', '');
        Check(GetLastErrorCode(), 'InvalidGuidFormat');
    end;

    // Corpus PR 1985 GuidSetFilterMixedCells.al: every pair of a Guid variable, a Text variable, a Code variable and a text literal,
    // in both orders, on Record and FieldRef (Rec_Mix_*, Fr_Mix_*).
    [Test]
    procedure RecSetFilter_Or_GuidVarTextLit()
    var
        R: Record "N6924 Row";
        GV: Guid;
    begin
        Seed(R);
        R.SetFilter("Agent UID", '%1|%2', GV, '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}');
        Check(Shape(R), '{00000000-0000-0000-0000-000000000000}|{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9} n=2');
    end;

    [Test]
    procedure RecSetFilter_Or_TextLitGuidVar()
    var
        R: Record "N6924 Row";
        GV: Guid;
    begin
        Seed(R);
        Evaluate(GV, '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}');
        R.SetFilter("Agent UID", '%1|%2', '{00000000-0000-0000-0000-000000000000}', GV);
        Check(Shape(R), '{00000000-0000-0000-0000-000000000000}|{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9} n=2');
    end;

    [Test]
    procedure RecSetFilter_Or_TextVarTextLit()
    var
        R: Record "N6924 Row";
        X: Text;
    begin
        Seed(R);
        X := '{00000000-0000-0000-0000-000000000000}';
        R.SetFilter("Agent UID", '%1|%2', X, '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}');
        Check(Shape(R), '{00000000-0000-0000-0000-000000000000}|{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9} n=2');
    end;

    [Test]
    procedure RecSetFilter_Or_CodeVarTextLit()
    var
        R: Record "N6924 Row";
        X: Code[50];
    begin
        Seed(R);
        X := '{00000000-0000-0000-0000-000000000000}';
        R.SetFilter("Agent UID", '%1|%2', X, '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}');
        Check(Shape(R), '{00000000-0000-0000-0000-000000000000}|{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9} n=2');
    end;

    [Test]
    procedure RecSetFilter_Or_CodeVarTextVar()
    var
        R: Record "N6924 Row";
        X1: Code[50];
        X2: Text;
    begin
        Seed(R);
        X1 := '{00000000-0000-0000-0000-000000000000}';
        X2 := '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}';
        R.SetFilter("Agent UID", '%1|%2', X1, X2);
        Check(Shape(R), '{00000000-0000-0000-0000-000000000000}|{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9} n=2');
    end;

    [Test]
    procedure RecSetFilter_Or_TextVarCodeVar()
    var
        R: Record "N6924 Row";
        X1: Text;
        X2: Code[50];
    begin
        Seed(R);
        X1 := '{00000000-0000-0000-0000-000000000000}';
        X2 := '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}';
        R.SetFilter("Agent UID", '%1|%2', X1, X2);
        Check(Shape(R), '{00000000-0000-0000-0000-000000000000}|{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9} n=2');
    end;

    [Test]
    procedure FrSetFilter_Or_GuidVarTextLit()
    var
        RecRef: RecordRef;
        R: Record "N6924 Row";
        F: FieldRef;
        GV: Guid;
    begin
        Seed(R);
        RecRef.Open(Database::"N6924 Row");
        F := RecRef.Field(2);
        F.SetFilter('%1|%2', GV, '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}');
        Check(F.GetFilter() + ' n=' + Format(RecRef.Count()), '{00000000-0000-0000-0000-000000000000}|{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9} n=2');
    end;

    [Test]
    procedure FrSetFilter_Or_CodeVarTextVar()
    var
        RecRef: RecordRef;
        R: Record "N6924 Row";
        F: FieldRef;
        X1: Code[50];
        X2: Text;
    begin
        Seed(R);
        RecRef.Open(Database::"N6924 Row");
        F := RecRef.Field(2);
        X1 := '{00000000-0000-0000-0000-000000000000}';
        X2 := '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}';
        F.SetFilter('%1|%2', X1, X2);
        Check(F.GetFilter() + ' n=' + Format(RecRef.Count()), '{00000000-0000-0000-0000-000000000000}|{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9} n=2');
    end;

    // The letters 'XY' in either position raise InvalidGuidFormat, next to any source (Rec_Mix_*_XyLit, Rec_Mix_XyLit_*, Fr_Mix_*).
    [Test]
    procedure RecSetFilter_Or_GuidVarXyLit()
    var
        R: Record "N6924 Row";
        GV: Guid;
    begin
        Seed(R);
        asserterror R.SetFilter("Agent UID", '%1|%2', GV, 'XY');
        Check(GetLastErrorCode(), 'InvalidGuidFormat');
    end;

    [Test]
    procedure RecSetFilter_Or_XyLitGuidVar()
    var
        R: Record "N6924 Row";
        GV: Guid;
    begin
        Seed(R);
        Evaluate(GV, '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}');
        asserterror R.SetFilter("Agent UID", '%1|%2', 'XY', GV);
        Check(GetLastErrorCode(), 'InvalidGuidFormat');
    end;

    [Test]
    procedure RecSetFilter_Or_TextLitXyLit()
    var
        R: Record "N6924 Row";
    begin
        Seed(R);
        asserterror R.SetFilter("Agent UID", '%1|%2', '{00000000-0000-0000-0000-000000000000}', 'XY');
        Check(GetLastErrorCode(), 'InvalidGuidFormat');
    end;

    [Test]
    procedure RecSetFilter_Or_XyLitCodeVar()
    var
        R: Record "N6924 Row";
        X: Code[50];
    begin
        Seed(R);
        X := '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}';
        asserterror R.SetFilter("Agent UID", '%1|%2', 'XY', X);
        Check(GetLastErrorCode(), 'InvalidGuidFormat');
    end;

    [Test]
    procedure FrSetFilter_Or_XyLitGuidVar()
    var
        RecRef: RecordRef;
        F: FieldRef;
        GV: Guid;
    begin
        RecRef.Open(Database::"N6924 Row");
        F := RecRef.Field(2);
        Evaluate(GV, '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}');
        asserterror F.SetFilter('%1|%2', 'XY', GV);
        Check(GetLastErrorCode(), 'InvalidGuidFormat');
    end;

    [Test]
    procedure FrSetFilter_Or_TextVarXyLit()
    var
        RecRef: RecordRef;
        F: FieldRef;
        X: Text;
    begin
        RecRef.Open(Database::"N6924 Row");
        F := RecRef.Field(2);
        X := '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}';
        asserterror F.SetFilter('%1|%2', X, 'XY');
        Check(GetLastErrorCode(), 'InvalidGuidFormat');
    end;

    // Blanks are dropped at any count and side (Rec_B22_*, Rec_B20_*, Rec_B02_*, Fr_B10_*, Fr_B01_*).
    [Test]
    procedure RecSetFilter_Pct1_TwoBlanksBothEnds()
    var
        R: Record "N6924 Row";
        X: Text;
    begin
        Seed(R);
        X := '  {1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}  ';
        R.SetFilter("Agent UID", '%1', X);
        Check(Shape(R), '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9} n=1');
    end;

    [Test]
    procedure RecSetFilter_Pct1_TwoBlanksAtStartLiteral()
    var
        R: Record "N6924 Row";
    begin
        Seed(R);
        R.SetFilter("Agent UID", '%1', '  {1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}');
        Check(Shape(R), '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9} n=1');
    end;

    [Test]
    procedure RecSetFilter_NotEqual_TwoBlanksAtEndCode()
    var
        R: Record "N6924 Row";
        X: Code[60];
    begin
        Seed(R);
        X := '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}  ';
        R.SetFilter("Agent UID", '<>%1', X);
        Check(Shape(R), '<>{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9} n=1');
    end;

    [Test]
    procedure FrSetFilter_NotEqual_OneBlankAtStart()
    var
        RecRef: RecordRef;
        R: Record "N6924 Row";
        F: FieldRef;
        X: Text;
    begin
        Seed(R);
        RecRef.Open(Database::"N6924 Row");
        F := RecRef.Field(2);
        X := ' {1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}';
        F.SetFilter('<>%1', X);
        Check(F.GetFilter() + ' n=' + Format(RecRef.Count()), '<>{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9} n=1');
    end;

    // 32 hexadecimal characters without hyphens or braces, digits or letters, are read as a Guid (Rec_Hex32_*, Rec_Hex32Letters_*,
    // Fr_Hex32_*, Fr_Hex32Letters_*).
    [Test]
    procedure RecSetFilter_Pct1_Hex32()
    var
        R: Record "N6924 Row";
    begin
        Seed(R);
        R.SetFilter("Agent UID", '%1', '1F2E3D4C5B6A49788695A4B3C2D1E0F9');
        Check(Shape(R), '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9} n=1');
    end;

    [Test]
    procedure RecSetFilter_NotEqual_Hex32Text()
    var
        R: Record "N6924 Row";
        X: Text;
    begin
        Seed(R);
        X := '1F2E3D4C5B6A49788695A4B3C2D1E0F9';
        R.SetFilter("Agent UID", '<>%1', X);
        Check(Shape(R), '<>{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9} n=1');
    end;

    [Test]
    procedure RecSetFilter_Pct1_Hex32LettersLiteral()
    var
        R: Record "N6924 Row";
    begin
        Seed(R);
        R.SetFilter("Agent UID", '%1', 'ABCDEFABCDEFABCDEFABCDEFABCDEFAB');
        Check(Shape(R), '{ABCDEFAB-CDEF-ABCD-EFAB-CDEFABCDEFAB} n=0');
    end;

    [Test]
    procedure RecSetFilter_NotEqual_Hex32LettersCode()
    var
        R: Record "N6924 Row";
        X: Code[50];
    begin
        Seed(R);
        X := 'ABCDEFABCDEFABCDEFABCDEFABCDEFAB';
        R.SetFilter("Agent UID", '<>%1', X);
        Check(Shape(R), '<>{ABCDEFAB-CDEF-ABCD-EFAB-CDEFABCDEFAB} n=2');
    end;

    [Test]
    procedure FrSetFilter_Pct1_Hex32Text()
    var
        RecRef: RecordRef;
        R: Record "N6924 Row";
        F: FieldRef;
        X: Text;
    begin
        Seed(R);
        RecRef.Open(Database::"N6924 Row");
        F := RecRef.Field(2);
        X := '1F2E3D4C5B6A49788695A4B3C2D1E0F9';
        F.SetFilter('%1', X);
        Check(F.GetFilter() + ' n=' + Format(RecRef.Count()), '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9} n=1');
    end;

    [Test]
    procedure FrSetFilter_Pct1_Hex32LettersCode()
    var
        RecRef: RecordRef;
        R: Record "N6924 Row";
        F: FieldRef;
        X: Code[50];
    begin
        Seed(R);
        RecRef.Open(Database::"N6924 Row");
        F := RecRef.Field(2);
        X := 'ABCDEFABCDEFABCDEFABCDEFABCDEFAB';
        F.SetFilter('%1', X);
        Check(F.GetFilter() + ' n=' + Format(RecRef.Count()), '{ABCDEFAB-CDEF-ABCD-EFAB-CDEFABCDEFAB} n=0');
    end;

    [Test]
    procedure FrSetFilter_NotEqual_Hex32LettersLiteral()
    var
        RecRef: RecordRef;
        R: Record "N6924 Row";
        F: FieldRef;
    begin
        Seed(R);
        RecRef.Open(Database::"N6924 Row");
        F := RecRef.Field(2);
        F.SetFilter('<>%1', 'ABCDEFABCDEFABCDEFABCDEFABCDEFAB');
        Check(F.GetFilter() + ' n=' + Format(RecRef.Count()), '<>{ABCDEFAB-CDEF-ABCD-EFAB-CDEFABCDEFAB} n=2');
    end;

    // Not measured: each refuses. Refused rows are last: a refused step flags every test after it.
    [Test]
    procedure RecSetFilter_Pct1_Hex32Padded()
    var
        R: Record "N6924 Row";
    begin
        Seed(R);
        R.SetFilter("Agent UID", '%1', ' 1F2E3D4C5B6A49788695A4B3C2D1E0F9 ');
    end;

    [Test]
    procedure RecSetFilter_Or_ThreeValues()
    var
        R: Record "N6924 Row";
    begin
        Seed(R);
        R.SetFilter("Agent UID", '%1|%2|%3', '{00000000-0000-0000-0000-000000000000}', '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}', '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}');
    end;

    [Test]
    procedure RecSetFilter_Or_XyLitXyLit()
    var
        R: Record "N6924 Row";
    begin
        Seed(R);
        asserterror R.SetFilter("Agent UID", '%1|%2', 'XY', 'XY');
        Check(GetLastErrorCode(), 'InvalidGuidFormat');
    end;

    [Test]
    procedure RecSetFilter_Or_Hex32AndGuid()
    var
        R: Record "N6924 Row";
    begin
        Seed(R);
        R.SetFilter("Agent UID", '%1|%2', '1F2E3D4C5B6A49788695A4B3C2D1E0F9', '{00000000-0000-0000-0000-000000000000}');
    end;

    [Test]
    procedure RecSetFilter_Or_EmptyAndGuid()
    var
        R: Record "N6924 Row";
        X: Text;
    begin
        Seed(R);
        R.SetFilter("Agent UID", '%1|%2', X, '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}');
    end;

    [Test]
    procedure RecSetFilter_Or_IntegerAndText()
    var
        R: Record "N6924 Row";
        N: Integer;
    begin
        Seed(R);
        R.SetFilter("Agent UID", '%1|%2', '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}', N);
    end;

    [Test]
    procedure FrSetFilter_Pct1_Hex32Padded()
    var
        RecRef: RecordRef;
        F: FieldRef;
    begin
        RecRef.Open(Database::"N6924 Row");
        F := RecRef.Field(2);
        F.SetFilter('%1', ' 1F2E3D4C5B6A49788695A4B3C2D1E0F9 ');
    end;

    [Test]
    procedure FrSetFilter_Or_Hex32AndGuid()
    var
        RecRef: RecordRef;
        F: FieldRef;
    begin
        RecRef.Open(Database::"N6924 Row");
        F := RecRef.Field(2);
        F.SetFilter('%1|%2', '1F2E3D4C5B6A49788695A4B3C2D1E0F9', '{00000000-0000-0000-0000-000000000000}');
    end;

    [Test]
    procedure RecSetFilter_Pct1_Digits()
    var
        R: Record "N6924 Row";
    begin
        Seed(R);
        asserterror R.SetFilter("Agent UID", '%1', '123');
        Check(GetLastErrorCode(), 'InvalidGuidFormat');
    end;

    [Test]
    procedure RecSetFilter_Or_TextLetters()
    var
        R: Record "N6924 Row";
    begin
        Seed(R);
        R.SetFilter("Agent UID", '%1|%2', 'XY', 'AB');
    end;

    [Test]
    procedure RecSetFilter_OtherFilterText()
    var
        R: Record "N6924 Row";
    begin
        Seed(R);
        R.SetFilter("Agent UID", '<>%1&<>%2', '{00000000-0000-0000-0000-000000000000}', '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}');
    end;

    [Test]
    procedure RecSetFilter_NotEqual_TemporaryRecord()
    var
        R: Record "N6924 Row" temporary;
    begin
        R.SetFilter("Agent UID", '<>%1', '{00000000-0000-0000-0000-000000000000}');
    end;

    [Test]
    procedure RecSetFilter_NotEqual_FilterGroup1()
    var
        R: Record "N6924 Row";
    begin
        R.FilterGroup(1);
        R.SetFilter("Agent UID", '<>%1', '{00000000-0000-0000-0000-000000000000}');
    end;

    [Test]
    procedure RecSetFilter_Pct1_LabelGuid()
    var
        R: Record "N6924 Row";
        GuidLbl: Label '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}', Locked = true;
    begin
        Seed(R);
        R.SetFilter("Agent UID", '%1', GuidLbl);
    end;

    [Test]
    procedure RecSetFilter_Typed_IntegerIntoCode()
    var
        R: Record "N6924 Row";
        N: Integer;
    begin
        Seed(R);
        N := 5;
        R.SetFilter(C, '%1', N);
        Check(Format(R.Count()), '0');
    end;

    [Test]
    procedure RecSetFilter_Typed_TextIntoCode()
    var
        R: Record "N6924 Row";
    begin
        Seed(R);
        R.SetFilter(C, '<>%1', 'abc');
        Check(Format(R.Count()), '2');
    end;

    [Test]
    procedure RecSetFilter_Variant_TextGuid()
    var
        R: Record "N6924 Row";
        V: Variant;
    begin
        Seed(R);
        V := '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}';
        asserterror R.SetFilter("Agent UID", '<>%1', V);
        Check(GetLastErrorCode(), 'Evaluate:Argument');
    end;

    [Test]
    procedure RecSetFilter_Or_Hex32LettersAndGuid()
    var
        R: Record "N6924 Row";
    begin
        Seed(R);
        R.SetFilter("Agent UID", '%1|%2', 'ABCDEFABCDEFABCDEFABCDEFABCDEFAB', '{00000000-0000-0000-0000-000000000000}');
    end;

    [Test]
    procedure FrSetFilter_Or_Hex32LettersAndGuid()
    var
        RecRef: RecordRef;
        F: FieldRef;
    begin
        RecRef.Open(Database::"N6924 Row");
        F := RecRef.Field(2);
        F.SetFilter('%1|%2', 'ABCDEFABCDEFABCDEFABCDEFABCDEFAB', '{00000000-0000-0000-0000-000000000000}');
    end;

    [Test]
    procedure RecSetFilter_Or_GuidAndHex32Letters()
    var
        R: Record "N6924 Row";
    begin
        Seed(R);
        R.SetFilter("Agent UID", '%1|%2', '{00000000-0000-0000-0000-000000000000}', 'ABCDEFABCDEFABCDEFABCDEFABCDEFAB');
    end;

    [Test]
    procedure FrSetFilter_Or_GuidAndHex32Letters()
    var
        RecRef: RecordRef;
        F: FieldRef;
    begin
        RecRef.Open(Database::"N6924 Row");
        F := RecRef.Field(2);
        F.SetFilter('%1|%2', '{00000000-0000-0000-0000-000000000000}', 'ABCDEFABCDEFABCDEFABCDEFABCDEFAB');
    end;

    // Review round 4 (PR 10374): shapes no cell of corpus PR 1985 measures. Each refuses, as main does, except the two controls.
    // A Label (GuidFieldTextFilter.al, corpus PR 2022, serves the unpadded one on main); the padded Label is not measured.
    [Test]
    procedure RecSetFilter_NotEqual_LabelUnpaddedControl()
    var
        R: Record "N6924 Row";
        L: Label '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}', Locked = true;
    begin
        Seed(R);
        R.SetFilter("Agent UID", '<>%1', L);
        Check(Shape(R), '<>{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9} n=1');
    end;

    [Test]
    procedure RecSetFilter_NotEqual_LabelPadded()
    var
        R: Record "N6924 Row";
        L: Label ' {1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}', Locked = true;
    begin
        Seed(R);
        R.SetFilter("Agent UID", '<>%1', L);
    end;

    [Test]
    procedure RecSetFilter_Pct1_LabelPadded()
    var
        R: Record "N6924 Row";
        L: Label '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9} ', Locked = true;
    begin
        Seed(R);
        R.SetFilter("Agent UID", '%1', L);
    end;

    [Test]
    procedure RecSetFilter_Pct1_TextPaddedControl()
    var
        R: Record "N6924 Row";
        X: Text;
    begin
        Seed(R);
        X := ' {1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9} ';
        R.SetFilter("Agent UID", '%1', X);
        Check(Shape(R), '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9} n=1');
    end;

    // '%1|%2' next to a Guid: the cells write the Guid text with braces, in upper case, without a blank.
    [Test]
    procedure RecSetFilter_Or_PaddedTextAndGuid()
    var
        R: Record "N6924 Row";
        X: Text;
        GV: Guid;
    begin
        Seed(R);
        X := ' {1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}';
        Evaluate(GV, '{00000000-0000-0000-0000-000000000000}');
        R.SetFilter("Agent UID", '%1|%2', X, GV);
    end;

    [Test]
    procedure RecSetFilter_Or_GuidAndPaddedCode()
    var
        R: Record "N6924 Row";
        X: Code[50];
        GV: Guid;
    begin
        Seed(R);
        X := '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9} ';
        Evaluate(GV, '{00000000-0000-0000-0000-000000000000}');
        R.SetFilter("Agent UID", '%1|%2', GV, X);
    end;

    [Test]
    procedure RecSetFilter_Or_PaddedLiteralAndGuid()
    var
        R: Record "N6924 Row";
        GV: Guid;
    begin
        Seed(R);
        Evaluate(GV, '{00000000-0000-0000-0000-000000000000}');
        R.SetFilter("Agent UID", '%1|%2', ' {1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}', GV);
    end;

    [Test]
    procedure RecSetFilter_Or_BothTextsPadded()
    var
        R: Record "N6924 Row";
        X: Text;
    begin
        Seed(R);
        X := ' {1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}';
        R.SetFilter("Agent UID", '%1|%2', X, X);
    end;

    [Test]
    procedure RecSetFilter_Or_NoBracesTextAndGuid()
    var
        R: Record "N6924 Row";
        X: Text;
        GV: Guid;
    begin
        Seed(R);
        X := '1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9';
        Evaluate(GV, '{00000000-0000-0000-0000-000000000000}');
        R.SetFilter("Agent UID", '%1|%2', X, GV);
    end;

    [Test]
    procedure RecSetFilter_Or_LowerTextAndGuid()
    var
        R: Record "N6924 Row";
        X: Text;
        GV: Guid;
    begin
        Seed(R);
        X := '{1f2e3d4c-5b6a-4978-8695-a4b3c2d1e0f9}';
        Evaluate(GV, '{00000000-0000-0000-0000-000000000000}');
        R.SetFilter("Agent UID", '%1|%2', X, GV);
    end;

    // 'XY' in '%1|%2' is measured as a literal only (Rec_Mix_*_XyLit): a Text or Code variable of it is not.
    [Test]
    procedure RecSetFilter_Or_GuidVarXyCodeVar()
    var
        R: Record "N6924 Row";
        X: Code[50];
        GV: Guid;
    begin
        Seed(R);
        X := 'XY';
        Evaluate(GV, '{00000000-0000-0000-0000-000000000000}');
        asserterror R.SetFilter("Agent UID", '%1|%2', GV, X);
        Check(GetLastErrorCode(), 'InvalidGuidFormat');
    end;

    [Test]
    procedure RecSetFilter_Or_XyTextVarGuidVar()
    var
        R: Record "N6924 Row";
        X: Text;
        GV: Guid;
    begin
        Seed(R);
        X := 'XY';
        Evaluate(GV, '{00000000-0000-0000-0000-000000000000}');
        asserterror R.SetFilter("Agent UID", '%1|%2', X, GV);
        Check(GetLastErrorCode(), 'InvalidGuidFormat');
    end;

    [Test]
    procedure FrSetFilter_Or_PaddedTextAndGuid()
    var
        RecRef: RecordRef;
        F: FieldRef;
        X: Text;
        GV: Guid;
    begin
        RecRef.Open(Database::"N6924 Row");
        F := RecRef.Field(2);
        X := ' {1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}';
        Evaluate(GV, '{00000000-0000-0000-0000-000000000000}');
        F.SetFilter('%1|%2', GV, X);
    end;

    [Test]
    procedure FrSetFilter_Or_XyCodeVarAndGuid()
    var
        RecRef: RecordRef;
        F: FieldRef;
        X: Code[50];
        GV: Guid;
    begin
        RecRef.Open(Database::"N6924 Row");
        F := RecRef.Field(2);
        X := 'XY';
        Evaluate(GV, '{00000000-0000-0000-0000-000000000000}');
        asserterror F.SetFilter('%1|%2', X, GV);
        Check(GetLastErrorCode(), 'InvalidGuidFormat');
    end;

    [Test]
    procedure FrSetFilter_Or_LowerLiteralAndGuid()
    var
        RecRef: RecordRef;
        F: FieldRef;
        GV: Guid;
    begin
        RecRef.Open(Database::"N6924 Row");
        F := RecRef.Field(2);
        Evaluate(GV, '{00000000-0000-0000-0000-000000000000}');
        F.SetFilter('%1|%2', '{1f2e3d4c-5b6a-4978-8695-a4b3c2d1e0f9}', GV);
    end;

    // A text of letters other than 'XY' (Rec_*_Letters measure XY only; 'ABC' is a cell of corpus PR 2022 on main).
    [Test]
    procedure RecSetFilter_Pct1_FourLetters()
    var
        R: Record "N6924 Row";
        X: Text;
    begin
        Seed(R);
        X := 'ABCD';
        asserterror R.SetFilter("Agent UID", '%1', X);
        Check(GetLastErrorCode(), 'InvalidGuidFormat');
    end;

    [Test]
    procedure RecSetFilter_Pct1_ThirtyOneLetters()
    var
        R: Record "N6924 Row";
        X: Text;
    begin
        Seed(R);
        X := 'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA';
        asserterror R.SetFilter("Agent UID", '%1', X);
        Check(GetLastErrorCode(), 'InvalidGuidFormat');
    end;

    [Test]
    procedure RecSetFilter_Pct1_ThirtyTwoNonHexLetters()
    var
        R: Record "N6924 Row";
        X: Text;
    begin
        Seed(R);
        X := 'ZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZ';
        asserterror R.SetFilter("Agent UID", '%1', X);
        Check(GetLastErrorCode(), 'InvalidGuidFormat');
    end;

    [Test]
    procedure RecSetFilter_Pct1_ThirtyThreeLetters()
    var
        R: Record "N6924 Row";
        X: Text;
    begin
        Seed(R);
        X := 'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA';
        asserterror R.SetFilter("Agent UID", '%1', X);
        Check(GetLastErrorCode(), 'InvalidGuidFormat');
    end;

    [Test]
    procedure RecSetFilter_Pct1_FortyLetters()
    var
        R: Record "N6924 Row";
        X: Text;
    begin
        Seed(R);
        X := 'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA';
        asserterror R.SetFilter("Agent UID", '%1', X);
        Check(GetLastErrorCode(), 'InvalidGuidFormat');
    end;

    [Test]
    procedure RecSetFilter_NotEqual_FourLettersLiteral()
    var
        R: Record "N6924 Row";
    begin
        Seed(R);
        asserterror R.SetFilter("Agent UID", '<>%1', 'ABCD');
        Check(GetLastErrorCode(), 'InvalidGuidFormat');
    end;

    // 32 hexadecimal characters in lower case in FieldRef.SetFilter('%1'): the cells write them in upper case.
    [Test]
    procedure FrSetFilter_Pct1_Hex32Lower()
    var
        RecRef: RecordRef;
        F: FieldRef;
        X: Text;
    begin
        RecRef.Open(Database::"N6924 Row");
        F := RecRef.Field(2);
        X := '1f2e3d4c5b6a49788695a4b3c2d1e0f9';
        F.SetFilter('%1', X);
    end;

    // Corpus PR 1985 Fr_S4_LblGuidB11: a padded Label is read as the Guid.
    [Test]
    procedure FrSetFilter_Pct1_LabelPadded()
    var
        RecRef: RecordRef;
        F: FieldRef;
        L: Label ' {1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9} ', Locked = true;
    begin
        RecRef.Open(Database::"N6924 Row");
        F := RecRef.Field(2);
        F.SetFilter('%1', L);
    end;

    // Corpus PR 1985 Fr_S4_LblGuidB11 (<>%1).
    [Test]
    procedure FrSetFilter_NotEqual_LabelPadded()
    var
        RecRef: RecordRef;
        F: FieldRef;
        L: Label '  {1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}', Locked = true;
    begin
        RecRef.Open(Database::"N6924 Row");
        F := RecRef.Field(2);
        F.SetFilter('<>%1', L);
    end;

    // Corpus PR 1985 Fr_S4_LblXy.
    [Test]
    procedure FrSetFilter_Pct1_LabelXy()
    var
        RecRef: RecordRef;
        F: FieldRef;
        L: Label 'XY', Locked = true;
    begin
        RecRef.Open(Database::"N6924 Row");
        F := RecRef.Field(2);
        asserterror F.SetFilter('%1', L);
        Check(GetLastErrorCode(), 'InvalidGuidFormat');
    end;

    // Corpus PR 1985 Fr_S6_MixHex.
    [Test]
    procedure FrSetFilter_Pct1_Hex32Mixed()
    var
        RecRef: RecordRef;
        F: FieldRef;
        X: Text;
    begin
        RecRef.Open(Database::"N6924 Row");
        F := RecRef.Field(2);
        X := '1F2E3D4C5B6A49788695a4b3c2d1e0f9';
        F.SetFilter('%1', X);
    end;

    // Corpus PR 1985 Fr_S5_A.
    [Test]
    procedure FrSetFilter_Pct1_SingleLetter()
    var
        RecRef: RecordRef;
        F: FieldRef;
        X: Text;
    begin
        RecRef.Open(Database::"N6924 Row");
        F := RecRef.Field(2);
        X := 'A';
        asserterror F.SetFilter('%1', X);
        Check(GetLastErrorCode(), 'InvalidGuidFormat');
    end;

    // Corpus PR 1985 Rec_S5_D31: 31 hexadecimal digits.
    [Test]
    procedure RecSetFilter_Pct1_ThirtyOneHexDigits()
    var
        R: Record "N6924 Row";
        X: Text;
    begin
        Seed(R);
        X := '1F2E3D4C5B6A49788695A4B3C2D1E0F';
        asserterror R.SetFilter("Agent UID", '%1', X);
        Check(GetLastErrorCode(), 'InvalidGuidFormat');
    end;

    // Not measured: a Label that holds no Guid and is not XY.
    [Test]
    procedure RecSetFilter_Pct1_LabelLetters()
    var
        R: Record "N6924 Row";
        L: Label 'ABCD', Locked = true;
    begin
        Seed(R);
        R.SetFilter("Agent UID", '%1', L);
    end;

    // Not measured: letters in lower case.
    [Test]
    procedure RecSetFilter_Pct1_LowerLetters()
    var
        R: Record "N6924 Row";
        X: Text;
    begin
        Seed(R);
        X := 'abcd';
        R.SetFilter("Agent UID", '%1', X);
    end;

    // Not measured: a padded text next to XY.
    [Test]
    procedure RecSetFilter_Or_PaddedTextAndXy()
    var
        R: Record "N6924 Row";
        X: Text;
        Y: Text;
    begin
        Seed(R);
        X := ' {1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9} ';
        Y := 'XY';
        R.SetFilter("Agent UID", '%1|%2', X, Y);
    end;

    // A Label padded at its start only, next to a Guid: Rec_P4_GuidVar_LblB11 pads both ends, so this stays refused.
    [Test]
    procedure RecSetFilter_Or_PaddedLabelAndGuid()
    var
        R: Record "N6924 Row";
        L: Label ' {1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}', Locked = true;
        GV: Guid;
    begin
        Seed(R);
        Evaluate(GV, '{00000000-0000-0000-0000-000000000000}');
        R.SetFilter("Agent UID", '%1|%2', GV, L);
    end;

    // Corpus PR 1985 Rec_P4_LblB11_LblB11: two padded Labels in a pair are read as the Guids.
    [Test]
    procedure RecSetFilter_Or_TwoPaddedLabels()
    var
        R: Record "N6924 Row";
        L1: Label ' {00000000-0000-0000-0000-000000000000} ', Locked = true;
        L2: Label ' {1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9} ', Locked = true;
    begin
        Seed(R);
        R.SetFilter("Agent UID", '%1|%2', L1, L2);
    end;

    // Corpus PR 1985 Rec_P4_LblB22_LblB22.
    [Test]
    procedure RecSetFilter_Or_TwoPaddedLabelsB22()
    var
        R: Record "N6924 Row";
        L1: Label '  {00000000-0000-0000-0000-000000000000}  ', Locked = true;
        L2: Label '  {1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}  ', Locked = true;
    begin
        Seed(R);
        R.SetFilter("Agent UID", '%1|%2', L1, L2);
    end;

    // Corpus PR 1985 Rec_P4_GuidVar_LblB11.
    [Test]
    procedure RecSetFilter_Or_GuidAndPaddedLabel()
    var
        R: Record "N6924 Row";
        L: Label ' {1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9} ', Locked = true;
        GV: Guid;
    begin
        Seed(R);
        Evaluate(GV, '{00000000-0000-0000-0000-000000000000}');
        R.SetFilter("Agent UID", '%1|%2', GV, L);
    end;

    // Corpus PR 1985 Rec_P4_LblB11_GuidVar.
    [Test]
    procedure RecSetFilter_Or_PaddedLabelAndGuidBoth()
    var
        R: Record "N6924 Row";
        L: Label ' {00000000-0000-0000-0000-000000000000} ', Locked = true;
        GV: Guid;
    begin
        Seed(R);
        Evaluate(GV, '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}');
        R.SetFilter("Agent UID", '%1|%2', L, GV);
    end;

    // Corpus PR 1985 Rec_P4_Txt_LblB11.
    [Test]
    procedure RecSetFilter_Or_TextAndPaddedLabel()
    var
        R: Record "N6924 Row";
        L: Label ' {1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9} ', Locked = true;
        X: Text;
    begin
        Seed(R);
        X := '{00000000-0000-0000-0000-000000000000}';
        R.SetFilter("Agent UID", '%1|%2', X, L);
    end;

    // Corpus PR 1985 Fr_P4_LblB11_LblB11.
    [Test]
    procedure FrSetFilter_Or_TwoPaddedLabels()
    var
        RecRef: RecordRef;
        F: FieldRef;
        L1: Label ' {00000000-0000-0000-0000-000000000000} ', Locked = true;
        L2: Label ' {1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9} ', Locked = true;
    begin
        RecRef.Open(Database::"N6924 Row");
        F := RecRef.Field(2);
        F.SetFilter('%1|%2', L1, L2);
    end;

    // Corpus PR 1985 Fr_P4_Txt_LblB11.
    [Test]
    procedure FrSetFilter_Or_TextAndPaddedLabel()
    var
        RecRef: RecordRef;
        F: FieldRef;
        L: Label ' {1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9} ', Locked = true;
        X: Text;
    begin
        RecRef.Open(Database::"N6924 Row");
        F := RecRef.Field(2);
        X := '{00000000-0000-0000-0000-000000000000}';
        F.SetFilter('%1|%2', X, L);
    end;

    // Refused, not measured: a Label pair with one unpadded Label, the Label XY in a pair, a Label then a Text, and a Label pair in another filter text.

    // Two unpadded Labels.
    [Test]
    procedure RecSetFilter_Or_UnpaddedLabels()
    var
        R: Record "N6924 Row";
        L1: Label '{00000000-0000-0000-0000-000000000000}', Locked = true;
        L2: Label '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}', Locked = true;
    begin
        Seed(R);
        R.SetFilter("Agent UID", '%1|%2', L1, L2);
    end;

    // The Label XY next to a padded Label.
    [Test]
    procedure RecSetFilter_Or_LabelXyAndPaddedLabel()
    var
        R: Record "N6924 Row";
        L1: Label 'XY', Locked = true;
        L2: Label ' {1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9} ', Locked = true;
    begin
        Seed(R);
        R.SetFilter("Agent UID", '%1|%2', L1, L2);
    end;

    // A Label then a Text.
    [Test]
    procedure RecSetFilter_Or_PaddedLabelAndText()
    var
        R: Record "N6924 Row";
        L: Label ' {1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9} ', Locked = true;
        X: Text;
    begin
        Seed(R);
        X := '{00000000-0000-0000-0000-000000000000}';
        R.SetFilter("Agent UID", '%1|%2', L, X);
    end;

    // Two padded Labels in a range filter.
    [Test]
    procedure RecSetFilter_Range_TwoPaddedLabels()
    var
        R: Record "N6924 Row";
        L1: Label ' {00000000-0000-0000-0000-000000000000} ', Locked = true;
        L2: Label ' {1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9} ', Locked = true;
    begin
        Seed(R);
        R.SetFilter("Agent UID", '%1..%2', L1, L2);
    end;

    // The Label XY next to a padded Label, FieldRef.
    [Test]
    procedure FrSetFilter_Or_LabelXyAndPaddedLabel()
    var
        RecRef: RecordRef;
        F: FieldRef;
        L1: Label 'XY', Locked = true;
        L2: Label ' {1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9} ', Locked = true;
    begin
        RecRef.Open(Database::"N6924 Row");
        F := RecRef.Field(2);
        F.SetFilter('%1|%2', L1, L2);
    end;

    // Refused, not measured: a padded Text next to a padded Label (Rec_P4_Txt_LblB11 measures a plain Text).
    [Test]
    procedure RecSetFilter_Or_PaddedTextAndPaddedLabel()
    var
        R: Record "N6924 Row";
        L: Label ' {1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9} ', Locked = true;
        X: Text;
    begin
        Seed(R);
        X := ' {1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9} ';
        R.SetFilter("Agent UID", '%1|%2', X, L);
    end;

    [Test]
    procedure FrSetFilter_Or_PaddedTextAndPaddedLabel()
    var
        RecRef: RecordRef;
        F: FieldRef;
        L: Label ' {1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9} ', Locked = true;
        X: Text;
    begin
        RecRef.Open(Database::"N6924 Row");
        F := RecRef.Field(2);
        X := ' {1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9} ';
        F.SetFilter('%1|%2', X, L);
    end;

    // Redesign (review of PR 10374, HIGH 1 to 5): shapes no cell of corpus PR 1985 measures keep main's answer.
    var
        GlobalText: Text;

    local procedure GuidText(): Text
    begin
        exit('{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}');
    end;

    local procedure ViaVarParameter(var X: Text)
    var
        R: Record "N6924 Row";
    begin
        Seed(R);
        R.SetFilter("Agent UID", '%1', X);
    end;

    // HIGH 1: the source is a global variable, a procedure result, a var parameter or a record field.
    [Test]
    procedure RecSetFilter_Source_GlobalText()
    var
        R: Record "N6924 Row";
    begin
        Seed(R);
        GlobalText := '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}';
        R.SetFilter("Agent UID", '%1', GlobalText);
    end;

    [Test]
    procedure RecSetFilter_Source_ProcedureResult()
    var
        R: Record "N6924 Row";
    begin
        Seed(R);
        R.SetFilter("Agent UID", '%1', GuidText());
    end;

    [Test]
    procedure RecSetFilter_Source_VarParameter()
    var
        X: Text;
    begin
        X := '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}';
        ViaVarParameter(X);
    end;

    [Test]
    procedure FrSetFilter_Source_GlobalText()
    var
        RecRef: RecordRef;
        F: FieldRef;
    begin
        RecRef.Open(Database::"N6924 Row");
        F := RecRef.Field(2);
        GlobalText := '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}';
        F.SetFilter('%1', GlobalText);
    end;

    // HIGH 2: two equal literals, XY twice as literals.
    [Test]
    procedure RecSetFilter_Or_EqualLiterals()
    var
        R: Record "N6924 Row";
    begin
        Seed(R);
        R.SetFilter("Agent UID", '%1|%2', '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}', '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}');
    end;

    [Test]
    procedure RecSetFilter_Or_EqualTextVariables()
    var
        R: Record "N6924 Row";
        X: Text;
    begin
        Seed(R);
        X := '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}';
        R.SetFilter("Agent UID", '%1|%2', X, X);
    end;

    [Test]
    procedure RecSetFilter_Or_XyLiteralsTwice()
    var
        R: Record "N6924 Row";
    begin
        Seed(R);
        R.SetFilter("Agent UID", '%1|%2', 'XY', 'XY');
    end;

    // HIGH 3: no-Guid texts of lengths no cell measures.
    [Test]
    procedure RecSetFilter_Pct1_FortyLettersVar()
    var
        R: Record "N6924 Row";
        X: Text;
    begin
        Seed(R);
        X := 'ABCDEFGHIJABCDEFGHIJABCDEFGHIJABCDEFGHIJ';
        R.SetFilter("Agent UID", '%1', X);
    end;

    [Test]
    procedure RecSetFilter_Pct1_TenLettersLiteral()
    var
        R: Record "N6924 Row";
    begin
        Seed(R);
        R.SetFilter("Agent UID", '%1', 'ABCDEFGHIJ');
    end;

    [Test]
    procedure RecSetFilter_Pct1_LowerAbcVar()
    var
        R: Record "N6924 Row";
        X: Text;
    begin
        Seed(R);
        X := 'abc';
        R.SetFilter("Agent UID", '%1', X);
    end;

    // HIGH 4: padding times spelling.
    [Test]
    procedure RecSetFilter_Pct1_PaddedOneAndTwo()
    var
        R: Record "N6924 Row";
        X: Text;
    begin
        Seed(R);
        X := ' {1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}  ';
        R.SetFilter("Agent UID", '%1', X);
    end;

    [Test]
    procedure RecSetFilter_Pct1_PaddedThree()
    var
        R: Record "N6924 Row";
        X: Text;
    begin
        Seed(R);
        X := '   {1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}   ';
        R.SetFilter("Agent UID", '%1', X);
    end;

    [Test]
    procedure RecSetFilter_Pct1_PaddedNoBraces()
    var
        R: Record "N6924 Row";
        X: Text;
    begin
        Seed(R);
        X := ' 1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9 ';
        R.SetFilter("Agent UID", '%1', X);
    end;

    [Test]
    procedure RecSetFilter_Or_PaddedBesideNoBraces()
    var
        R: Record "N6924 Row";
        X: Text;
        Y: Text;
    begin
        Seed(R);
        X := '  {00000000-0000-0000-0000-000000000000}  ';
        Y := '1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9';
        R.SetFilter("Agent UID", '%1|%2', X, Y);
    end;

    [Test]
    procedure RecSetFilter_Or_NoBracesTextBesideCode()
    var
        R: Record "N6924 Row";
        X: Text;
        Y: Code[50];
    begin
        Seed(R);
        X := '00000000-0000-0000-0000-000000000000';
        Y := '1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9';
        R.SetFilter("Agent UID", '%1|%2', X, Y);
    end;

    // HIGH 5: a Label with blanks no cell measures.
    [Test]
    procedure RecSetFilter_Pct1_LabelThreeBlanks()
    var
        R: Record "N6924 Row";
        L: Label '   {1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}   ', Locked = true;
    begin
        Seed(R);
        R.SetFilter("Agent UID", '%1', L);
    end;

    [Test]
    procedure RecSetFilter_Pct1_LabelNoBraces()
    var
        R: Record "N6924 Row";
        L: Label '1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9', Locked = true;
    begin
        Seed(R);
        R.SetFilter("Agent UID", '%1', L);
    end;
}
