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

    // Neighbors the cells do not measure: each refuses, as on main.
    [Test]
    procedure RecSetFilter_NotEqual_EmptyText()
    var
        R: Record "N6924 Row";
    begin
        Seed(R);
        R.SetFilter("Agent UID", '<>%1', '');
    end;

    [Test]
    procedure RecSetFilter_Pct1_Hex32()
    var
        R: Record "N6924 Row";
    begin
        Seed(R);
        R.SetFilter("Agent UID", '%1', '1F2E3D4C5B6A49788695A4B3C2D1E0F9');
    end;

    [Test]
    procedure RecSetFilter_Pct1_Digits()
    var
        R: Record "N6924 Row";
    begin
        Seed(R);
        R.SetFilter("Agent UID", '%1', '123');
    end;

    [Test]
    procedure RecSetFilter_Pct1_CodeLetters()
    var
        R: Record "N6924 Row";
        X: Code[50];
    begin
        Seed(R);
        X := 'XY';
        R.SetFilter("Agent UID", '%1', X);
    end;

    [Test]
    procedure RecSetFilter_Or_CodeGuids()
    var
        R: Record "N6924 Row";
        X: Code[50];
    begin
        Seed(R);
        X := '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}';
        R.SetFilter("Agent UID", '%1|%2', X, X);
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
    procedure FrSetFilter_NotEqual_CodeGuid()
    var
        RecRef: RecordRef;
        F: FieldRef;
        X: Code[50];
    begin
        RecRef.Open(Database::"N6924 Row");
        F := RecRef.Field(2);
        X := '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}';
        F.SetFilter('<>%1', X);
    end;

    [Test]
    procedure FrSetFilter_Or_TextGuids()
    var
        RecRef: RecordRef;
        F: FieldRef;
    begin
        RecRef.Open(Database::"N6924 Row");
        F := RecRef.Field(2);
        F.SetFilter('%1|%2', '{00000000-0000-0000-0000-000000000000}', '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}');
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

    // Other field and value types now lowered to the typed Record.SetFilter id: main's answer stays.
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
}
