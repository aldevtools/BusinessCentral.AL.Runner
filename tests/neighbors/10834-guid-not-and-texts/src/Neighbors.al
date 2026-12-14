table 69250 "N10834 Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; G; Guid) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

// Shapes next to the cells of corpus PR 2257 (GuidSetFilterAndCells.al), each one call. A neighbor the entry does not serve
// keeps main's result: "not run" (refused). Controls (a shape main already answers) are not listed in differences.tsv.
codeunit 69251 "N10834 Tests"
{
    Subtype = Test;

    local procedure Seed(var R: Record "N10834 Row")
    begin
        R.DeleteAll();
        Add(1, '{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}');
        Add(2, '{C84F20D6-17AB-4E39-9B5D-E2610F73A8C4}');
        Add(3, '{6D1A9E37-B5C0-4382-A7F4-08E3D25B6C91}');
    end;

    local procedure Add(Id: Integer; GuidText: Text)
    var
        Row: Record "N10834 Row";
    begin
        Row.Id := Id;
        Evaluate(Row.G, GuidText);
        Row.Insert();
    end;

    local procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('expected %1, got %2', Expected, Actual);
    end;

    // Control: two Guid variables are main's result.
    [Test]
    procedure Rec_TwoGuidVariables()
    var
        R: Record "N10834 Row";
        A: Guid;
        B: Guid;
    begin
        Seed(R);
        Evaluate(A, '{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}');
        Evaluate(B, '{C84F20D6-17AB-4E39-9B5D-E2610F73A8C4}');
        R.SetFilter(G, '<>%1&<>%2', A, B);
        Check(Format(R.Count()), '1');
    end;

    [Test]
    procedure Rec_ParameterTexts()
    var
        R: Record "N10834 Row";
    begin
        Seed(R);
        ByValue(R, '{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}', '{C84F20D6-17AB-4E39-9B5D-E2610F73A8C4}');
    end;

    local procedure ByValue(var R: Record "N10834 Row"; X: Text; Y: Text)
    begin
        R.SetFilter(G, '<>%1&<>%2', X, Y);
        Check(Format(R.Count()), '1');
    end;

    [Test]
    procedure Rec_FilterTextVariable()
    var
        R: Record "N10834 Row";
        F: Text;
    begin
        Seed(R);
        F := '<>%1&<>%2';
        R.SetFilter(G, F, '{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}', '{C84F20D6-17AB-4E39-9B5D-E2610F73A8C4}');
        Check(Format(R.Count()), '1');
    end;

    [Test]
    procedure Rec_CodeThenLiteral()
    var
        R: Record "N10834 Row";
        X: Code[50];
    begin
        Seed(R);
        X := '{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}';
        R.SetFilter(G, '<>%1&<>%2', X, '{C84F20D6-17AB-4E39-9B5D-E2610F73A8C4}');
        Check(Format(R.Count()), '1');
    end;

    [Test]
    procedure Rec_TextAndCode()
    var
        R: Record "N10834 Row";
        X: Text;
        Y: Code[50];
    begin
        Seed(R);
        X := '{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}';
        Y := '{C84F20D6-17AB-4E39-9B5D-E2610F73A8C4}';
        R.SetFilter(G, '<>%1&<>%2', X, Y);
        Check(Format(R.Count()), '1');
    end;

    [Test]
    procedure Rec_GuidVariableThenText()
    var
        R: Record "N10834 Row";
        A: Guid;
        Y: Text;
    begin
        Seed(R);
        Evaluate(A, '{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}');
        Y := '{C84F20D6-17AB-4E39-9B5D-E2610F73A8C4}';
        R.SetFilter(G, '<>%1&<>%2', A, Y);
        Check(Format(R.Count()), '1');
    end;

    [Test]
    procedure Rec_PaddedTexts()
    var
        R: Record "N10834 Row";
        X: Text;
        Y: Text;
    begin
        Seed(R);
        X := ' {3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1} ';
        Y := ' {C84F20D6-17AB-4E39-9B5D-E2610F73A8C4} ';
        R.SetFilter(G, '<>%1&<>%2', X, Y);
        Check(Format(R.Count()), '1');
    end;

    [Test]
    procedure Rec_LowerCaseWithBraces()
    var
        R: Record "N10834 Row";
        X: Text;
        Y: Text;
    begin
        Seed(R);
        X := '{3b7e1c52-9d04-4f6a-8e21-5c0a7d94b3f1}';
        Y := '{c84f20d6-17ab-4e39-9b5d-e2610f73a8c4}';
        R.SetFilter(G, '<>%1&<>%2', X, Y);
        Check(Format(R.Count()), '1');
    end;

    [Test]
    procedure Rec_MixedSpellings()
    var
        R: Record "N10834 Row";
        X: Text;
        Y: Text;
    begin
        Seed(R);
        X := '{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}';
        Y := 'c84f20d6-17ab-4e39-9b5d-e2610f73a8c4';
        R.SetFilter(G, '<>%1&<>%2', X, Y);
        Check(Format(R.Count()), '1');
    end;

    [Test]
    procedure Rec_BothNullGuid()
    var
        R: Record "N10834 Row";
        X: Text;
        Y: Text;
    begin
        Seed(R);
        X := '00000000-0000-0000-0000-000000000000';
        Y := '00000000-0000-0000-0000-000000000000';
        R.SetFilter(G, '<>%1&<>%2', X, Y);
        Check(Format(R.Count()), '3');
    end;

    [Test]
    procedure Rec_BothXy()
    var
        R: Record "N10834 Row";
        X: Text;
        Y: Text;
    begin
        Seed(R);
        X := 'XY';
        Y := 'XY';
        asserterror R.SetFilter(G, '<>%1&<>%2', X, Y);
        Check(GetLastErrorCode(), 'InvalidGuidFormat');
    end;

    [Test]
    procedure Rec_ThreeValues()
    var
        R: Record "N10834 Row";
        X: Text;
        Y: Text;
        Z: Text;
    begin
        Seed(R);
        X := '{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}';
        Y := '{C84F20D6-17AB-4E39-9B5D-E2610F73A8C4}';
        Z := '{6D1A9E37-B5C0-4382-A7F4-08E3D25B6C91}';
        R.SetFilter(G, '<>%1&<>%2&<>%3', X, Y, Z);
        Check(Format(R.Count()), '0');
    end;

    [Test]
    procedure Rec_AndWithoutNotEqual()
    var
        R: Record "N10834 Row";
        X: Text;
        Y: Text;
    begin
        Seed(R);
        X := '{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}';
        Y := '{C84F20D6-17AB-4E39-9B5D-E2610F73A8C4}';
        R.SetFilter(G, '<>%1&%2', X, Y);
        Check(Format(R.Count()), '0');
    end;

    [Test]
    procedure Rec_TemporaryTable()
    var
        R: Record "N10834 Row" temporary;
        X: Text;
        Y: Text;
    begin
        R.Id := 1;
        Evaluate(R.G, '{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}');
        R.Insert();
        X := '{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}';
        Y := '{C84F20D6-17AB-4E39-9B5D-E2610F73A8C4}';
        R.SetFilter(G, '<>%1&<>%2', X, Y);
        Check(Format(R.Count()), '0');
    end;

    [Test]
    procedure Rec_FilterGroupOne()
    var
        R: Record "N10834 Row";
        X: Text;
        Y: Text;
    begin
        Seed(R);
        X := '{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}';
        Y := '{C84F20D6-17AB-4E39-9B5D-E2610F73A8C4}';
        R.FilterGroup(1);
        R.SetFilter(G, '<>%1&<>%2', X, Y);
        R.FilterGroup(0);
        Check(Format(R.Count()), '1');
    end;
}
