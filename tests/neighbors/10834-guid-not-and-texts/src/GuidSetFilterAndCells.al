// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/record/record-setfilter-method
//   https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/fieldref/fieldref-setfilter-method
// Scope: in-scope
// Fixtures used: Probe Observer (codeunit 69160); own table 94015, helper codeunit 94016, test codeunits 94017 (Record) and 94018 (FieldRef)
// local object: table 94015 with a Guid field G; the rows are the readings. Id 1 holds A, Id 2 holds B, Id 3 holds C, and Id 4 (only in the
//   null Guid cells) holds the null Guid.
//   A = {3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}, B = {C84F20D6-17AB-4E39-9B5D-E2610F73A8C4}, C = {6D1A9E37-B5C0-4382-A7F4-08E3D25B6C91}
// Probe (al-runner issue 10834): SetFilter on a Guid field with the filter text '<>%1&<>%2' and two values that are text.
//   Each test is one cell: one call in a TryFunction on a fresh Record or RecordRef. It records one text, "ok: <GetFilter of G> n=<Count> ids=<Ids
//   of the rows that remain>" or "E: <GetLastErrorText> | <GetLastErrorCode>". When a test fails, its message has the whole text that BC gave, so
//   a wrong prediction in one cell hides no other reading.
// Test names: <receiver>_<kind of cell>_<source>.
//   Receiver: Rec = Record.SetFilter(G, ...), Fr = FieldRef.SetFilter(...).
//   Source of the two values: LitLit = two text literals in the call, TextText = two Text variables, CodeCode = two Code[50] variables,
//     LitText = a literal, then a Text variable, TextLit = a Text variable, then a literal, GuidGuid = two Guid variables (the control).
//   Kind: BracesUpper, NoBracesUpper, NoBracesLower = A and B in that spelling. NullFirst, NullSecond = the null Guid and A. XyFirst,
//     XySecond = the text XY, which is not a Guid, and A. SameTwice = A and A. Variables = A and B, for GuidGuid only. In the Null, Xy, SameTwice
//     and Variables cells the values have no braces, and A and B are in lower case.
//     A Code[50] variable keeps its text in upper case, so CodeCode has the same values in NoBracesUpper and NoBracesLower.
// Measured (CI run 49288540789, BC 27.5, 28.5 and 29.0, the same in all 88 cells on the three versions, and the same for Rec and Fr):
//   - Both texts are read as Guids, from every source and in every spelling. The rows with either Guid are left out.
//   - GetFilter gives '<>{A}&<>{B}': both Guids with braces and in upper case, in the order of the call. The null Guid is written out, and the
//     same Guid twice stays there twice.
//   - XY in either position raises the error of an invalid Guid (InvalidGuidFormat).
//   The issue has one more reading, the same: BC 28.4, LitLit, no braces, lower case, one row remains, the third.
// Not measured: the '|' form (pull request 1985); other operators with '&', more than two values, '&' together with '|'; a Guid variable beside
//   a text value; a Code variable beside a literal or a Text variable; a Label; the empty text and blanks at the ends of a value; braces with
//   lower case; braces in the null Guid, XY and SameTwice cells; both values the null Guid or both XY; a filter text with the Guids written
//   in it; a Text variable as the filter text; SetFilter through a page, a query or a FilterPageBuilder.
// BC versions: 27, 28, 29 by CI

table 94015 "GSA Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; G; Guid) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

codeunit 94016 "GSA Helper"
{
    procedure Seed(WithNullGuid: Boolean)
    var
        Row: Record "GSA Row";
    begin
        Row.DeleteAll();
        Add(1, '{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}');
        Add(2, '{C84F20D6-17AB-4E39-9B5D-E2610F73A8C4}');
        Add(3, '{6D1A9E37-B5C0-4382-A7F4-08E3D25B6C91}');
        if WithNullGuid then
            Add(4, '{00000000-0000-0000-0000-000000000000}');
    end;

    local procedure Add(Id: Integer; GuidText: Text)
    var
        Row: Record "GSA Row";
    begin
        Row.Id := Id;
        Evaluate(Row.G, GuidText);
        Row.Insert();
    end;

    procedure RecOutcome(Ok: Boolean; var Row: Record "GSA Row"): Text
    var
        Ids: Text;
    begin
        if not Ok then
            exit(ErrorOutcome());
        if Row.FindSet() then
            repeat
                Ids += ',' + Format(Row.Id);
            until Row.Next() = 0;
        exit(OkOutcome(Row.GetFilter(G), Row.Count(), Ids));
    end;

    procedure FrOutcome(Ok: Boolean; var RecRef: RecordRef; var GuidField: FieldRef): Text
    var
        IdField: FieldRef;
        Ids: Text;
    begin
        if not Ok then
            exit(ErrorOutcome());
        IdField := RecRef.Field(1);
        if RecRef.FindSet() then
            repeat
                Ids += ',' + Format(IdField.Value());
            until RecRef.Next() = 0;
        exit(OkOutcome(GuidField.GetFilter(), RecRef.Count(), Ids));
    end;

    local procedure OkOutcome(FilterText: Text; RowCount: Integer; Ids: Text): Text
    begin
        exit('ok: ' + FilterText + ' n=' + Format(RowCount) + ' ids=' + Ids.TrimStart(','));
    end;

    local procedure ErrorOutcome() Result: Text
    begin
        Result := 'E: ' + GetLastErrorText() + ' | ' + GetLastErrorCode();
        ClearLastError();
    end;
}

codeunit 94017 "GSA Record Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [TryFunction]
    local procedure TryRec_BracesUpper_LitLit(var Row: Record "GSA Row")
    begin
        Row.SetFilter(G, '<>%1&<>%2', '{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}', '{C84F20D6-17AB-4E39-9B5D-E2610F73A8C4}');
    end;

    [Test]
    procedure Rec_BracesUpper_LitLit()
    var
        Row: Record "GSA Row";
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(false);
        Probe.Observe('cell', Helper.RecOutcome(TryRec_BracesUpper_LitLit(Row), Row));
        Probe.Expect('cell', 'ok: <>{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}&<>{C84F20D6-17AB-4E39-9B5D-E2610F73A8C4} n=1 ids=3');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryRec_BracesUpper_TextText(var Row: Record "GSA Row")
    var
        Value1: Text;
        Value2: Text;
    begin
        Value1 := '{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}';
        Value2 := '{C84F20D6-17AB-4E39-9B5D-E2610F73A8C4}';
        Row.SetFilter(G, '<>%1&<>%2', Value1, Value2);
    end;

    [Test]
    procedure Rec_BracesUpper_TextText()
    var
        Row: Record "GSA Row";
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(false);
        Probe.Observe('cell', Helper.RecOutcome(TryRec_BracesUpper_TextText(Row), Row));
        Probe.Expect('cell', 'ok: <>{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}&<>{C84F20D6-17AB-4E39-9B5D-E2610F73A8C4} n=1 ids=3');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryRec_BracesUpper_CodeCode(var Row: Record "GSA Row")
    var
        Value1: Code[50];
        Value2: Code[50];
    begin
        Value1 := '{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}';
        Value2 := '{C84F20D6-17AB-4E39-9B5D-E2610F73A8C4}';
        Row.SetFilter(G, '<>%1&<>%2', Value1, Value2);
    end;

    [Test]
    procedure Rec_BracesUpper_CodeCode()
    var
        Row: Record "GSA Row";
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(false);
        Probe.Observe('cell', Helper.RecOutcome(TryRec_BracesUpper_CodeCode(Row), Row));
        Probe.Expect('cell', 'ok: <>{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}&<>{C84F20D6-17AB-4E39-9B5D-E2610F73A8C4} n=1 ids=3');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryRec_BracesUpper_LitText(var Row: Record "GSA Row")
    var
        Value2: Text;
    begin
        Value2 := '{C84F20D6-17AB-4E39-9B5D-E2610F73A8C4}';
        Row.SetFilter(G, '<>%1&<>%2', '{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}', Value2);
    end;

    [Test]
    procedure Rec_BracesUpper_LitText()
    var
        Row: Record "GSA Row";
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(false);
        Probe.Observe('cell', Helper.RecOutcome(TryRec_BracesUpper_LitText(Row), Row));
        Probe.Expect('cell', 'ok: <>{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}&<>{C84F20D6-17AB-4E39-9B5D-E2610F73A8C4} n=1 ids=3');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryRec_BracesUpper_TextLit(var Row: Record "GSA Row")
    var
        Value1: Text;
    begin
        Value1 := '{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}';
        Row.SetFilter(G, '<>%1&<>%2', Value1, '{C84F20D6-17AB-4E39-9B5D-E2610F73A8C4}');
    end;

    [Test]
    procedure Rec_BracesUpper_TextLit()
    var
        Row: Record "GSA Row";
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(false);
        Probe.Observe('cell', Helper.RecOutcome(TryRec_BracesUpper_TextLit(Row), Row));
        Probe.Expect('cell', 'ok: <>{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}&<>{C84F20D6-17AB-4E39-9B5D-E2610F73A8C4} n=1 ids=3');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryRec_NoBracesUpper_LitLit(var Row: Record "GSA Row")
    begin
        Row.SetFilter(G, '<>%1&<>%2', '3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1', 'C84F20D6-17AB-4E39-9B5D-E2610F73A8C4');
    end;

    [Test]
    procedure Rec_NoBracesUpper_LitLit()
    var
        Row: Record "GSA Row";
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(false);
        Probe.Observe('cell', Helper.RecOutcome(TryRec_NoBracesUpper_LitLit(Row), Row));
        Probe.Expect('cell', 'ok: <>{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}&<>{C84F20D6-17AB-4E39-9B5D-E2610F73A8C4} n=1 ids=3');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryRec_NoBracesUpper_TextText(var Row: Record "GSA Row")
    var
        Value1: Text;
        Value2: Text;
    begin
        Value1 := '3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1';
        Value2 := 'C84F20D6-17AB-4E39-9B5D-E2610F73A8C4';
        Row.SetFilter(G, '<>%1&<>%2', Value1, Value2);
    end;

    [Test]
    procedure Rec_NoBracesUpper_TextText()
    var
        Row: Record "GSA Row";
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(false);
        Probe.Observe('cell', Helper.RecOutcome(TryRec_NoBracesUpper_TextText(Row), Row));
        Probe.Expect('cell', 'ok: <>{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}&<>{C84F20D6-17AB-4E39-9B5D-E2610F73A8C4} n=1 ids=3');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryRec_NoBracesUpper_CodeCode(var Row: Record "GSA Row")
    var
        Value1: Code[50];
        Value2: Code[50];
    begin
        Value1 := '3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1';
        Value2 := 'C84F20D6-17AB-4E39-9B5D-E2610F73A8C4';
        Row.SetFilter(G, '<>%1&<>%2', Value1, Value2);
    end;

    [Test]
    procedure Rec_NoBracesUpper_CodeCode()
    var
        Row: Record "GSA Row";
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(false);
        Probe.Observe('cell', Helper.RecOutcome(TryRec_NoBracesUpper_CodeCode(Row), Row));
        Probe.Expect('cell', 'ok: <>{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}&<>{C84F20D6-17AB-4E39-9B5D-E2610F73A8C4} n=1 ids=3');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryRec_NoBracesUpper_LitText(var Row: Record "GSA Row")
    var
        Value2: Text;
    begin
        Value2 := 'C84F20D6-17AB-4E39-9B5D-E2610F73A8C4';
        Row.SetFilter(G, '<>%1&<>%2', '3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1', Value2);
    end;

    [Test]
    procedure Rec_NoBracesUpper_LitText()
    var
        Row: Record "GSA Row";
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(false);
        Probe.Observe('cell', Helper.RecOutcome(TryRec_NoBracesUpper_LitText(Row), Row));
        Probe.Expect('cell', 'ok: <>{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}&<>{C84F20D6-17AB-4E39-9B5D-E2610F73A8C4} n=1 ids=3');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryRec_NoBracesUpper_TextLit(var Row: Record "GSA Row")
    var
        Value1: Text;
    begin
        Value1 := '3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1';
        Row.SetFilter(G, '<>%1&<>%2', Value1, 'C84F20D6-17AB-4E39-9B5D-E2610F73A8C4');
    end;

    [Test]
    procedure Rec_NoBracesUpper_TextLit()
    var
        Row: Record "GSA Row";
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(false);
        Probe.Observe('cell', Helper.RecOutcome(TryRec_NoBracesUpper_TextLit(Row), Row));
        Probe.Expect('cell', 'ok: <>{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}&<>{C84F20D6-17AB-4E39-9B5D-E2610F73A8C4} n=1 ids=3');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryRec_NoBracesLower_LitLit(var Row: Record "GSA Row")
    begin
        Row.SetFilter(G, '<>%1&<>%2', '3b7e1c52-9d04-4f6a-8e21-5c0a7d94b3f1', 'c84f20d6-17ab-4e39-9b5d-e2610f73a8c4');
    end;

    [Test]
    procedure Rec_NoBracesLower_LitLit()
    var
        Row: Record "GSA Row";
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(false);
        Probe.Observe('cell', Helper.RecOutcome(TryRec_NoBracesLower_LitLit(Row), Row));
        Probe.Expect('cell', 'ok: <>{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}&<>{C84F20D6-17AB-4E39-9B5D-E2610F73A8C4} n=1 ids=3');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryRec_NoBracesLower_TextText(var Row: Record "GSA Row")
    var
        Value1: Text;
        Value2: Text;
    begin
        Value1 := '3b7e1c52-9d04-4f6a-8e21-5c0a7d94b3f1';
        Value2 := 'c84f20d6-17ab-4e39-9b5d-e2610f73a8c4';
        Row.SetFilter(G, '<>%1&<>%2', Value1, Value2);
    end;

    [Test]
    procedure Rec_NoBracesLower_TextText()
    var
        Row: Record "GSA Row";
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(false);
        Probe.Observe('cell', Helper.RecOutcome(TryRec_NoBracesLower_TextText(Row), Row));
        Probe.Expect('cell', 'ok: <>{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}&<>{C84F20D6-17AB-4E39-9B5D-E2610F73A8C4} n=1 ids=3');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryRec_NoBracesLower_CodeCode(var Row: Record "GSA Row")
    var
        Value1: Code[50];
        Value2: Code[50];
    begin
        Value1 := '3b7e1c52-9d04-4f6a-8e21-5c0a7d94b3f1';
        Value2 := 'c84f20d6-17ab-4e39-9b5d-e2610f73a8c4';
        Row.SetFilter(G, '<>%1&<>%2', Value1, Value2);
    end;

    [Test]
    procedure Rec_NoBracesLower_CodeCode()
    var
        Row: Record "GSA Row";
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(false);
        Probe.Observe('cell', Helper.RecOutcome(TryRec_NoBracesLower_CodeCode(Row), Row));
        Probe.Expect('cell', 'ok: <>{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}&<>{C84F20D6-17AB-4E39-9B5D-E2610F73A8C4} n=1 ids=3');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryRec_NoBracesLower_LitText(var Row: Record "GSA Row")
    var
        Value2: Text;
    begin
        Value2 := 'c84f20d6-17ab-4e39-9b5d-e2610f73a8c4';
        Row.SetFilter(G, '<>%1&<>%2', '3b7e1c52-9d04-4f6a-8e21-5c0a7d94b3f1', Value2);
    end;

    [Test]
    procedure Rec_NoBracesLower_LitText()
    var
        Row: Record "GSA Row";
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(false);
        Probe.Observe('cell', Helper.RecOutcome(TryRec_NoBracesLower_LitText(Row), Row));
        Probe.Expect('cell', 'ok: <>{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}&<>{C84F20D6-17AB-4E39-9B5D-E2610F73A8C4} n=1 ids=3');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryRec_NoBracesLower_TextLit(var Row: Record "GSA Row")
    var
        Value1: Text;
    begin
        Value1 := '3b7e1c52-9d04-4f6a-8e21-5c0a7d94b3f1';
        Row.SetFilter(G, '<>%1&<>%2', Value1, 'c84f20d6-17ab-4e39-9b5d-e2610f73a8c4');
    end;

    [Test]
    procedure Rec_NoBracesLower_TextLit()
    var
        Row: Record "GSA Row";
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(false);
        Probe.Observe('cell', Helper.RecOutcome(TryRec_NoBracesLower_TextLit(Row), Row));
        Probe.Expect('cell', 'ok: <>{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}&<>{C84F20D6-17AB-4E39-9B5D-E2610F73A8C4} n=1 ids=3');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryRec_NullFirst_LitLit(var Row: Record "GSA Row")
    begin
        Row.SetFilter(G, '<>%1&<>%2', '00000000-0000-0000-0000-000000000000', '3b7e1c52-9d04-4f6a-8e21-5c0a7d94b3f1');
    end;

    [Test]
    procedure Rec_NullFirst_LitLit()
    var
        Row: Record "GSA Row";
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(true);
        Probe.Observe('cell', Helper.RecOutcome(TryRec_NullFirst_LitLit(Row), Row));
        Probe.Expect('cell', 'ok: <>{00000000-0000-0000-0000-000000000000}&<>{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1} n=2 ids=2,3');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryRec_NullFirst_TextText(var Row: Record "GSA Row")
    var
        Value1: Text;
        Value2: Text;
    begin
        Value1 := '00000000-0000-0000-0000-000000000000';
        Value2 := '3b7e1c52-9d04-4f6a-8e21-5c0a7d94b3f1';
        Row.SetFilter(G, '<>%1&<>%2', Value1, Value2);
    end;

    [Test]
    procedure Rec_NullFirst_TextText()
    var
        Row: Record "GSA Row";
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(true);
        Probe.Observe('cell', Helper.RecOutcome(TryRec_NullFirst_TextText(Row), Row));
        Probe.Expect('cell', 'ok: <>{00000000-0000-0000-0000-000000000000}&<>{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1} n=2 ids=2,3');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryRec_NullFirst_CodeCode(var Row: Record "GSA Row")
    var
        Value1: Code[50];
        Value2: Code[50];
    begin
        Value1 := '00000000-0000-0000-0000-000000000000';
        Value2 := '3b7e1c52-9d04-4f6a-8e21-5c0a7d94b3f1';
        Row.SetFilter(G, '<>%1&<>%2', Value1, Value2);
    end;

    [Test]
    procedure Rec_NullFirst_CodeCode()
    var
        Row: Record "GSA Row";
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(true);
        Probe.Observe('cell', Helper.RecOutcome(TryRec_NullFirst_CodeCode(Row), Row));
        Probe.Expect('cell', 'ok: <>{00000000-0000-0000-0000-000000000000}&<>{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1} n=2 ids=2,3');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryRec_NullFirst_LitText(var Row: Record "GSA Row")
    var
        Value2: Text;
    begin
        Value2 := '3b7e1c52-9d04-4f6a-8e21-5c0a7d94b3f1';
        Row.SetFilter(G, '<>%1&<>%2', '00000000-0000-0000-0000-000000000000', Value2);
    end;

    [Test]
    procedure Rec_NullFirst_LitText()
    var
        Row: Record "GSA Row";
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(true);
        Probe.Observe('cell', Helper.RecOutcome(TryRec_NullFirst_LitText(Row), Row));
        Probe.Expect('cell', 'ok: <>{00000000-0000-0000-0000-000000000000}&<>{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1} n=2 ids=2,3');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryRec_NullFirst_TextLit(var Row: Record "GSA Row")
    var
        Value1: Text;
    begin
        Value1 := '00000000-0000-0000-0000-000000000000';
        Row.SetFilter(G, '<>%1&<>%2', Value1, '3b7e1c52-9d04-4f6a-8e21-5c0a7d94b3f1');
    end;

    [Test]
    procedure Rec_NullFirst_TextLit()
    var
        Row: Record "GSA Row";
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(true);
        Probe.Observe('cell', Helper.RecOutcome(TryRec_NullFirst_TextLit(Row), Row));
        Probe.Expect('cell', 'ok: <>{00000000-0000-0000-0000-000000000000}&<>{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1} n=2 ids=2,3');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryRec_NullSecond_LitLit(var Row: Record "GSA Row")
    begin
        Row.SetFilter(G, '<>%1&<>%2', '3b7e1c52-9d04-4f6a-8e21-5c0a7d94b3f1', '00000000-0000-0000-0000-000000000000');
    end;

    [Test]
    procedure Rec_NullSecond_LitLit()
    var
        Row: Record "GSA Row";
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(true);
        Probe.Observe('cell', Helper.RecOutcome(TryRec_NullSecond_LitLit(Row), Row));
        Probe.Expect('cell', 'ok: <>{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}&<>{00000000-0000-0000-0000-000000000000} n=2 ids=2,3');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryRec_NullSecond_TextText(var Row: Record "GSA Row")
    var
        Value1: Text;
        Value2: Text;
    begin
        Value1 := '3b7e1c52-9d04-4f6a-8e21-5c0a7d94b3f1';
        Value2 := '00000000-0000-0000-0000-000000000000';
        Row.SetFilter(G, '<>%1&<>%2', Value1, Value2);
    end;

    [Test]
    procedure Rec_NullSecond_TextText()
    var
        Row: Record "GSA Row";
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(true);
        Probe.Observe('cell', Helper.RecOutcome(TryRec_NullSecond_TextText(Row), Row));
        Probe.Expect('cell', 'ok: <>{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}&<>{00000000-0000-0000-0000-000000000000} n=2 ids=2,3');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryRec_NullSecond_CodeCode(var Row: Record "GSA Row")
    var
        Value1: Code[50];
        Value2: Code[50];
    begin
        Value1 := '3b7e1c52-9d04-4f6a-8e21-5c0a7d94b3f1';
        Value2 := '00000000-0000-0000-0000-000000000000';
        Row.SetFilter(G, '<>%1&<>%2', Value1, Value2);
    end;

    [Test]
    procedure Rec_NullSecond_CodeCode()
    var
        Row: Record "GSA Row";
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(true);
        Probe.Observe('cell', Helper.RecOutcome(TryRec_NullSecond_CodeCode(Row), Row));
        Probe.Expect('cell', 'ok: <>{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}&<>{00000000-0000-0000-0000-000000000000} n=2 ids=2,3');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryRec_NullSecond_LitText(var Row: Record "GSA Row")
    var
        Value2: Text;
    begin
        Value2 := '00000000-0000-0000-0000-000000000000';
        Row.SetFilter(G, '<>%1&<>%2', '3b7e1c52-9d04-4f6a-8e21-5c0a7d94b3f1', Value2);
    end;

    [Test]
    procedure Rec_NullSecond_LitText()
    var
        Row: Record "GSA Row";
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(true);
        Probe.Observe('cell', Helper.RecOutcome(TryRec_NullSecond_LitText(Row), Row));
        Probe.Expect('cell', 'ok: <>{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}&<>{00000000-0000-0000-0000-000000000000} n=2 ids=2,3');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryRec_NullSecond_TextLit(var Row: Record "GSA Row")
    var
        Value1: Text;
    begin
        Value1 := '3b7e1c52-9d04-4f6a-8e21-5c0a7d94b3f1';
        Row.SetFilter(G, '<>%1&<>%2', Value1, '00000000-0000-0000-0000-000000000000');
    end;

    [Test]
    procedure Rec_NullSecond_TextLit()
    var
        Row: Record "GSA Row";
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(true);
        Probe.Observe('cell', Helper.RecOutcome(TryRec_NullSecond_TextLit(Row), Row));
        Probe.Expect('cell', 'ok: <>{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}&<>{00000000-0000-0000-0000-000000000000} n=2 ids=2,3');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryRec_XyFirst_LitLit(var Row: Record "GSA Row")
    begin
        Row.SetFilter(G, '<>%1&<>%2', 'XY', '3b7e1c52-9d04-4f6a-8e21-5c0a7d94b3f1');
    end;

    [Test]
    procedure Rec_XyFirst_LitLit()
    var
        Row: Record "GSA Row";
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(false);
        Probe.Observe('cell', Helper.RecOutcome(TryRec_XyFirst_LitLit(Row), Row));
        Probe.Expect('cell', 'E: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryRec_XyFirst_TextText(var Row: Record "GSA Row")
    var
        Value1: Text;
        Value2: Text;
    begin
        Value1 := 'XY';
        Value2 := '3b7e1c52-9d04-4f6a-8e21-5c0a7d94b3f1';
        Row.SetFilter(G, '<>%1&<>%2', Value1, Value2);
    end;

    [Test]
    procedure Rec_XyFirst_TextText()
    var
        Row: Record "GSA Row";
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(false);
        Probe.Observe('cell', Helper.RecOutcome(TryRec_XyFirst_TextText(Row), Row));
        Probe.Expect('cell', 'E: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryRec_XyFirst_CodeCode(var Row: Record "GSA Row")
    var
        Value1: Code[50];
        Value2: Code[50];
    begin
        Value1 := 'XY';
        Value2 := '3b7e1c52-9d04-4f6a-8e21-5c0a7d94b3f1';
        Row.SetFilter(G, '<>%1&<>%2', Value1, Value2);
    end;

    [Test]
    procedure Rec_XyFirst_CodeCode()
    var
        Row: Record "GSA Row";
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(false);
        Probe.Observe('cell', Helper.RecOutcome(TryRec_XyFirst_CodeCode(Row), Row));
        Probe.Expect('cell', 'E: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryRec_XyFirst_LitText(var Row: Record "GSA Row")
    var
        Value2: Text;
    begin
        Value2 := '3b7e1c52-9d04-4f6a-8e21-5c0a7d94b3f1';
        Row.SetFilter(G, '<>%1&<>%2', 'XY', Value2);
    end;

    [Test]
    procedure Rec_XyFirst_LitText()
    var
        Row: Record "GSA Row";
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(false);
        Probe.Observe('cell', Helper.RecOutcome(TryRec_XyFirst_LitText(Row), Row));
        Probe.Expect('cell', 'E: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryRec_XyFirst_TextLit(var Row: Record "GSA Row")
    var
        Value1: Text;
    begin
        Value1 := 'XY';
        Row.SetFilter(G, '<>%1&<>%2', Value1, '3b7e1c52-9d04-4f6a-8e21-5c0a7d94b3f1');
    end;

    [Test]
    procedure Rec_XyFirst_TextLit()
    var
        Row: Record "GSA Row";
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(false);
        Probe.Observe('cell', Helper.RecOutcome(TryRec_XyFirst_TextLit(Row), Row));
        Probe.Expect('cell', 'E: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryRec_XySecond_LitLit(var Row: Record "GSA Row")
    begin
        Row.SetFilter(G, '<>%1&<>%2', '3b7e1c52-9d04-4f6a-8e21-5c0a7d94b3f1', 'XY');
    end;

    [Test]
    procedure Rec_XySecond_LitLit()
    var
        Row: Record "GSA Row";
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(false);
        Probe.Observe('cell', Helper.RecOutcome(TryRec_XySecond_LitLit(Row), Row));
        Probe.Expect('cell', 'E: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryRec_XySecond_TextText(var Row: Record "GSA Row")
    var
        Value1: Text;
        Value2: Text;
    begin
        Value1 := '3b7e1c52-9d04-4f6a-8e21-5c0a7d94b3f1';
        Value2 := 'XY';
        Row.SetFilter(G, '<>%1&<>%2', Value1, Value2);
    end;

    [Test]
    procedure Rec_XySecond_TextText()
    var
        Row: Record "GSA Row";
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(false);
        Probe.Observe('cell', Helper.RecOutcome(TryRec_XySecond_TextText(Row), Row));
        Probe.Expect('cell', 'E: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryRec_XySecond_CodeCode(var Row: Record "GSA Row")
    var
        Value1: Code[50];
        Value2: Code[50];
    begin
        Value1 := '3b7e1c52-9d04-4f6a-8e21-5c0a7d94b3f1';
        Value2 := 'XY';
        Row.SetFilter(G, '<>%1&<>%2', Value1, Value2);
    end;

    [Test]
    procedure Rec_XySecond_CodeCode()
    var
        Row: Record "GSA Row";
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(false);
        Probe.Observe('cell', Helper.RecOutcome(TryRec_XySecond_CodeCode(Row), Row));
        Probe.Expect('cell', 'E: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryRec_XySecond_LitText(var Row: Record "GSA Row")
    var
        Value2: Text;
    begin
        Value2 := 'XY';
        Row.SetFilter(G, '<>%1&<>%2', '3b7e1c52-9d04-4f6a-8e21-5c0a7d94b3f1', Value2);
    end;

    [Test]
    procedure Rec_XySecond_LitText()
    var
        Row: Record "GSA Row";
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(false);
        Probe.Observe('cell', Helper.RecOutcome(TryRec_XySecond_LitText(Row), Row));
        Probe.Expect('cell', 'E: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryRec_XySecond_TextLit(var Row: Record "GSA Row")
    var
        Value1: Text;
    begin
        Value1 := '3b7e1c52-9d04-4f6a-8e21-5c0a7d94b3f1';
        Row.SetFilter(G, '<>%1&<>%2', Value1, 'XY');
    end;

    [Test]
    procedure Rec_XySecond_TextLit()
    var
        Row: Record "GSA Row";
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(false);
        Probe.Observe('cell', Helper.RecOutcome(TryRec_XySecond_TextLit(Row), Row));
        Probe.Expect('cell', 'E: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryRec_SameTwice_LitLit(var Row: Record "GSA Row")
    begin
        Row.SetFilter(G, '<>%1&<>%2', '3b7e1c52-9d04-4f6a-8e21-5c0a7d94b3f1', '3b7e1c52-9d04-4f6a-8e21-5c0a7d94b3f1');
    end;

    [Test]
    procedure Rec_SameTwice_LitLit()
    var
        Row: Record "GSA Row";
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(false);
        Probe.Observe('cell', Helper.RecOutcome(TryRec_SameTwice_LitLit(Row), Row));
        Probe.Expect('cell', 'ok: <>{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}&<>{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1} n=2 ids=2,3');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryRec_SameTwice_TextText(var Row: Record "GSA Row")
    var
        Value1: Text;
        Value2: Text;
    begin
        Value1 := '3b7e1c52-9d04-4f6a-8e21-5c0a7d94b3f1';
        Value2 := '3b7e1c52-9d04-4f6a-8e21-5c0a7d94b3f1';
        Row.SetFilter(G, '<>%1&<>%2', Value1, Value2);
    end;

    [Test]
    procedure Rec_SameTwice_TextText()
    var
        Row: Record "GSA Row";
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(false);
        Probe.Observe('cell', Helper.RecOutcome(TryRec_SameTwice_TextText(Row), Row));
        Probe.Expect('cell', 'ok: <>{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}&<>{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1} n=2 ids=2,3');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryRec_SameTwice_CodeCode(var Row: Record "GSA Row")
    var
        Value1: Code[50];
        Value2: Code[50];
    begin
        Value1 := '3b7e1c52-9d04-4f6a-8e21-5c0a7d94b3f1';
        Value2 := '3b7e1c52-9d04-4f6a-8e21-5c0a7d94b3f1';
        Row.SetFilter(G, '<>%1&<>%2', Value1, Value2);
    end;

    [Test]
    procedure Rec_SameTwice_CodeCode()
    var
        Row: Record "GSA Row";
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(false);
        Probe.Observe('cell', Helper.RecOutcome(TryRec_SameTwice_CodeCode(Row), Row));
        Probe.Expect('cell', 'ok: <>{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}&<>{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1} n=2 ids=2,3');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryRec_SameTwice_LitText(var Row: Record "GSA Row")
    var
        Value2: Text;
    begin
        Value2 := '3b7e1c52-9d04-4f6a-8e21-5c0a7d94b3f1';
        Row.SetFilter(G, '<>%1&<>%2', '3b7e1c52-9d04-4f6a-8e21-5c0a7d94b3f1', Value2);
    end;

    [Test]
    procedure Rec_SameTwice_LitText()
    var
        Row: Record "GSA Row";
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(false);
        Probe.Observe('cell', Helper.RecOutcome(TryRec_SameTwice_LitText(Row), Row));
        Probe.Expect('cell', 'ok: <>{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}&<>{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1} n=2 ids=2,3');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryRec_SameTwice_TextLit(var Row: Record "GSA Row")
    var
        Value1: Text;
    begin
        Value1 := '3b7e1c52-9d04-4f6a-8e21-5c0a7d94b3f1';
        Row.SetFilter(G, '<>%1&<>%2', Value1, '3b7e1c52-9d04-4f6a-8e21-5c0a7d94b3f1');
    end;

    [Test]
    procedure Rec_SameTwice_TextLit()
    var
        Row: Record "GSA Row";
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(false);
        Probe.Observe('cell', Helper.RecOutcome(TryRec_SameTwice_TextLit(Row), Row));
        Probe.Expect('cell', 'ok: <>{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}&<>{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1} n=2 ids=2,3');
        Probe.Verify();
    end;

}

codeunit 94018 "GSA FieldRef Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [TryFunction]
    local procedure TryFr_BracesUpper_LitLit(var GuidField: FieldRef)
    begin
        GuidField.SetFilter('<>%1&<>%2', '{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}', '{C84F20D6-17AB-4E39-9B5D-E2610F73A8C4}');
    end;

    [Test]
    procedure Fr_BracesUpper_LitLit()
    var
        RecRef: RecordRef;
        GuidField: FieldRef;
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(false);
        RecRef.Open(Database::"GSA Row");
        GuidField := RecRef.Field(2);
        Probe.Observe('cell', Helper.FrOutcome(TryFr_BracesUpper_LitLit(GuidField), RecRef, GuidField));
        Probe.Expect('cell', 'ok: <>{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}&<>{C84F20D6-17AB-4E39-9B5D-E2610F73A8C4} n=1 ids=3');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryFr_BracesUpper_TextText(var GuidField: FieldRef)
    var
        Value1: Text;
        Value2: Text;
    begin
        Value1 := '{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}';
        Value2 := '{C84F20D6-17AB-4E39-9B5D-E2610F73A8C4}';
        GuidField.SetFilter('<>%1&<>%2', Value1, Value2);
    end;

    [Test]
    procedure Fr_BracesUpper_TextText()
    var
        RecRef: RecordRef;
        GuidField: FieldRef;
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(false);
        RecRef.Open(Database::"GSA Row");
        GuidField := RecRef.Field(2);
        Probe.Observe('cell', Helper.FrOutcome(TryFr_BracesUpper_TextText(GuidField), RecRef, GuidField));
        Probe.Expect('cell', 'ok: <>{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}&<>{C84F20D6-17AB-4E39-9B5D-E2610F73A8C4} n=1 ids=3');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryFr_BracesUpper_CodeCode(var GuidField: FieldRef)
    var
        Value1: Code[50];
        Value2: Code[50];
    begin
        Value1 := '{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}';
        Value2 := '{C84F20D6-17AB-4E39-9B5D-E2610F73A8C4}';
        GuidField.SetFilter('<>%1&<>%2', Value1, Value2);
    end;

    [Test]
    procedure Fr_BracesUpper_CodeCode()
    var
        RecRef: RecordRef;
        GuidField: FieldRef;
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(false);
        RecRef.Open(Database::"GSA Row");
        GuidField := RecRef.Field(2);
        Probe.Observe('cell', Helper.FrOutcome(TryFr_BracesUpper_CodeCode(GuidField), RecRef, GuidField));
        Probe.Expect('cell', 'ok: <>{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}&<>{C84F20D6-17AB-4E39-9B5D-E2610F73A8C4} n=1 ids=3');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryFr_BracesUpper_LitText(var GuidField: FieldRef)
    var
        Value2: Text;
    begin
        Value2 := '{C84F20D6-17AB-4E39-9B5D-E2610F73A8C4}';
        GuidField.SetFilter('<>%1&<>%2', '{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}', Value2);
    end;

    [Test]
    procedure Fr_BracesUpper_LitText()
    var
        RecRef: RecordRef;
        GuidField: FieldRef;
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(false);
        RecRef.Open(Database::"GSA Row");
        GuidField := RecRef.Field(2);
        Probe.Observe('cell', Helper.FrOutcome(TryFr_BracesUpper_LitText(GuidField), RecRef, GuidField));
        Probe.Expect('cell', 'ok: <>{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}&<>{C84F20D6-17AB-4E39-9B5D-E2610F73A8C4} n=1 ids=3');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryFr_BracesUpper_TextLit(var GuidField: FieldRef)
    var
        Value1: Text;
    begin
        Value1 := '{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}';
        GuidField.SetFilter('<>%1&<>%2', Value1, '{C84F20D6-17AB-4E39-9B5D-E2610F73A8C4}');
    end;

    [Test]
    procedure Fr_BracesUpper_TextLit()
    var
        RecRef: RecordRef;
        GuidField: FieldRef;
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(false);
        RecRef.Open(Database::"GSA Row");
        GuidField := RecRef.Field(2);
        Probe.Observe('cell', Helper.FrOutcome(TryFr_BracesUpper_TextLit(GuidField), RecRef, GuidField));
        Probe.Expect('cell', 'ok: <>{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}&<>{C84F20D6-17AB-4E39-9B5D-E2610F73A8C4} n=1 ids=3');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryFr_NoBracesUpper_LitLit(var GuidField: FieldRef)
    begin
        GuidField.SetFilter('<>%1&<>%2', '3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1', 'C84F20D6-17AB-4E39-9B5D-E2610F73A8C4');
    end;

    [Test]
    procedure Fr_NoBracesUpper_LitLit()
    var
        RecRef: RecordRef;
        GuidField: FieldRef;
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(false);
        RecRef.Open(Database::"GSA Row");
        GuidField := RecRef.Field(2);
        Probe.Observe('cell', Helper.FrOutcome(TryFr_NoBracesUpper_LitLit(GuidField), RecRef, GuidField));
        Probe.Expect('cell', 'ok: <>{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}&<>{C84F20D6-17AB-4E39-9B5D-E2610F73A8C4} n=1 ids=3');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryFr_NoBracesUpper_TextText(var GuidField: FieldRef)
    var
        Value1: Text;
        Value2: Text;
    begin
        Value1 := '3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1';
        Value2 := 'C84F20D6-17AB-4E39-9B5D-E2610F73A8C4';
        GuidField.SetFilter('<>%1&<>%2', Value1, Value2);
    end;

    [Test]
    procedure Fr_NoBracesUpper_TextText()
    var
        RecRef: RecordRef;
        GuidField: FieldRef;
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(false);
        RecRef.Open(Database::"GSA Row");
        GuidField := RecRef.Field(2);
        Probe.Observe('cell', Helper.FrOutcome(TryFr_NoBracesUpper_TextText(GuidField), RecRef, GuidField));
        Probe.Expect('cell', 'ok: <>{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}&<>{C84F20D6-17AB-4E39-9B5D-E2610F73A8C4} n=1 ids=3');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryFr_NoBracesUpper_CodeCode(var GuidField: FieldRef)
    var
        Value1: Code[50];
        Value2: Code[50];
    begin
        Value1 := '3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1';
        Value2 := 'C84F20D6-17AB-4E39-9B5D-E2610F73A8C4';
        GuidField.SetFilter('<>%1&<>%2', Value1, Value2);
    end;

    [Test]
    procedure Fr_NoBracesUpper_CodeCode()
    var
        RecRef: RecordRef;
        GuidField: FieldRef;
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(false);
        RecRef.Open(Database::"GSA Row");
        GuidField := RecRef.Field(2);
        Probe.Observe('cell', Helper.FrOutcome(TryFr_NoBracesUpper_CodeCode(GuidField), RecRef, GuidField));
        Probe.Expect('cell', 'ok: <>{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}&<>{C84F20D6-17AB-4E39-9B5D-E2610F73A8C4} n=1 ids=3');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryFr_NoBracesUpper_LitText(var GuidField: FieldRef)
    var
        Value2: Text;
    begin
        Value2 := 'C84F20D6-17AB-4E39-9B5D-E2610F73A8C4';
        GuidField.SetFilter('<>%1&<>%2', '3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1', Value2);
    end;

    [Test]
    procedure Fr_NoBracesUpper_LitText()
    var
        RecRef: RecordRef;
        GuidField: FieldRef;
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(false);
        RecRef.Open(Database::"GSA Row");
        GuidField := RecRef.Field(2);
        Probe.Observe('cell', Helper.FrOutcome(TryFr_NoBracesUpper_LitText(GuidField), RecRef, GuidField));
        Probe.Expect('cell', 'ok: <>{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}&<>{C84F20D6-17AB-4E39-9B5D-E2610F73A8C4} n=1 ids=3');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryFr_NoBracesUpper_TextLit(var GuidField: FieldRef)
    var
        Value1: Text;
    begin
        Value1 := '3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1';
        GuidField.SetFilter('<>%1&<>%2', Value1, 'C84F20D6-17AB-4E39-9B5D-E2610F73A8C4');
    end;

    [Test]
    procedure Fr_NoBracesUpper_TextLit()
    var
        RecRef: RecordRef;
        GuidField: FieldRef;
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(false);
        RecRef.Open(Database::"GSA Row");
        GuidField := RecRef.Field(2);
        Probe.Observe('cell', Helper.FrOutcome(TryFr_NoBracesUpper_TextLit(GuidField), RecRef, GuidField));
        Probe.Expect('cell', 'ok: <>{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}&<>{C84F20D6-17AB-4E39-9B5D-E2610F73A8C4} n=1 ids=3');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryFr_NoBracesLower_LitLit(var GuidField: FieldRef)
    begin
        GuidField.SetFilter('<>%1&<>%2', '3b7e1c52-9d04-4f6a-8e21-5c0a7d94b3f1', 'c84f20d6-17ab-4e39-9b5d-e2610f73a8c4');
    end;

    [Test]
    procedure Fr_NoBracesLower_LitLit()
    var
        RecRef: RecordRef;
        GuidField: FieldRef;
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(false);
        RecRef.Open(Database::"GSA Row");
        GuidField := RecRef.Field(2);
        Probe.Observe('cell', Helper.FrOutcome(TryFr_NoBracesLower_LitLit(GuidField), RecRef, GuidField));
        Probe.Expect('cell', 'ok: <>{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}&<>{C84F20D6-17AB-4E39-9B5D-E2610F73A8C4} n=1 ids=3');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryFr_NoBracesLower_TextText(var GuidField: FieldRef)
    var
        Value1: Text;
        Value2: Text;
    begin
        Value1 := '3b7e1c52-9d04-4f6a-8e21-5c0a7d94b3f1';
        Value2 := 'c84f20d6-17ab-4e39-9b5d-e2610f73a8c4';
        GuidField.SetFilter('<>%1&<>%2', Value1, Value2);
    end;

    [Test]
    procedure Fr_NoBracesLower_TextText()
    var
        RecRef: RecordRef;
        GuidField: FieldRef;
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(false);
        RecRef.Open(Database::"GSA Row");
        GuidField := RecRef.Field(2);
        Probe.Observe('cell', Helper.FrOutcome(TryFr_NoBracesLower_TextText(GuidField), RecRef, GuidField));
        Probe.Expect('cell', 'ok: <>{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}&<>{C84F20D6-17AB-4E39-9B5D-E2610F73A8C4} n=1 ids=3');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryFr_NoBracesLower_CodeCode(var GuidField: FieldRef)
    var
        Value1: Code[50];
        Value2: Code[50];
    begin
        Value1 := '3b7e1c52-9d04-4f6a-8e21-5c0a7d94b3f1';
        Value2 := 'c84f20d6-17ab-4e39-9b5d-e2610f73a8c4';
        GuidField.SetFilter('<>%1&<>%2', Value1, Value2);
    end;

    [Test]
    procedure Fr_NoBracesLower_CodeCode()
    var
        RecRef: RecordRef;
        GuidField: FieldRef;
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(false);
        RecRef.Open(Database::"GSA Row");
        GuidField := RecRef.Field(2);
        Probe.Observe('cell', Helper.FrOutcome(TryFr_NoBracesLower_CodeCode(GuidField), RecRef, GuidField));
        Probe.Expect('cell', 'ok: <>{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}&<>{C84F20D6-17AB-4E39-9B5D-E2610F73A8C4} n=1 ids=3');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryFr_NoBracesLower_LitText(var GuidField: FieldRef)
    var
        Value2: Text;
    begin
        Value2 := 'c84f20d6-17ab-4e39-9b5d-e2610f73a8c4';
        GuidField.SetFilter('<>%1&<>%2', '3b7e1c52-9d04-4f6a-8e21-5c0a7d94b3f1', Value2);
    end;

    [Test]
    procedure Fr_NoBracesLower_LitText()
    var
        RecRef: RecordRef;
        GuidField: FieldRef;
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(false);
        RecRef.Open(Database::"GSA Row");
        GuidField := RecRef.Field(2);
        Probe.Observe('cell', Helper.FrOutcome(TryFr_NoBracesLower_LitText(GuidField), RecRef, GuidField));
        Probe.Expect('cell', 'ok: <>{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}&<>{C84F20D6-17AB-4E39-9B5D-E2610F73A8C4} n=1 ids=3');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryFr_NoBracesLower_TextLit(var GuidField: FieldRef)
    var
        Value1: Text;
    begin
        Value1 := '3b7e1c52-9d04-4f6a-8e21-5c0a7d94b3f1';
        GuidField.SetFilter('<>%1&<>%2', Value1, 'c84f20d6-17ab-4e39-9b5d-e2610f73a8c4');
    end;

    [Test]
    procedure Fr_NoBracesLower_TextLit()
    var
        RecRef: RecordRef;
        GuidField: FieldRef;
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(false);
        RecRef.Open(Database::"GSA Row");
        GuidField := RecRef.Field(2);
        Probe.Observe('cell', Helper.FrOutcome(TryFr_NoBracesLower_TextLit(GuidField), RecRef, GuidField));
        Probe.Expect('cell', 'ok: <>{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}&<>{C84F20D6-17AB-4E39-9B5D-E2610F73A8C4} n=1 ids=3');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryFr_NullFirst_LitLit(var GuidField: FieldRef)
    begin
        GuidField.SetFilter('<>%1&<>%2', '00000000-0000-0000-0000-000000000000', '3b7e1c52-9d04-4f6a-8e21-5c0a7d94b3f1');
    end;

    [Test]
    procedure Fr_NullFirst_LitLit()
    var
        RecRef: RecordRef;
        GuidField: FieldRef;
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(true);
        RecRef.Open(Database::"GSA Row");
        GuidField := RecRef.Field(2);
        Probe.Observe('cell', Helper.FrOutcome(TryFr_NullFirst_LitLit(GuidField), RecRef, GuidField));
        Probe.Expect('cell', 'ok: <>{00000000-0000-0000-0000-000000000000}&<>{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1} n=2 ids=2,3');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryFr_NullFirst_TextText(var GuidField: FieldRef)
    var
        Value1: Text;
        Value2: Text;
    begin
        Value1 := '00000000-0000-0000-0000-000000000000';
        Value2 := '3b7e1c52-9d04-4f6a-8e21-5c0a7d94b3f1';
        GuidField.SetFilter('<>%1&<>%2', Value1, Value2);
    end;

    [Test]
    procedure Fr_NullFirst_TextText()
    var
        RecRef: RecordRef;
        GuidField: FieldRef;
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(true);
        RecRef.Open(Database::"GSA Row");
        GuidField := RecRef.Field(2);
        Probe.Observe('cell', Helper.FrOutcome(TryFr_NullFirst_TextText(GuidField), RecRef, GuidField));
        Probe.Expect('cell', 'ok: <>{00000000-0000-0000-0000-000000000000}&<>{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1} n=2 ids=2,3');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryFr_NullFirst_CodeCode(var GuidField: FieldRef)
    var
        Value1: Code[50];
        Value2: Code[50];
    begin
        Value1 := '00000000-0000-0000-0000-000000000000';
        Value2 := '3b7e1c52-9d04-4f6a-8e21-5c0a7d94b3f1';
        GuidField.SetFilter('<>%1&<>%2', Value1, Value2);
    end;

    [Test]
    procedure Fr_NullFirst_CodeCode()
    var
        RecRef: RecordRef;
        GuidField: FieldRef;
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(true);
        RecRef.Open(Database::"GSA Row");
        GuidField := RecRef.Field(2);
        Probe.Observe('cell', Helper.FrOutcome(TryFr_NullFirst_CodeCode(GuidField), RecRef, GuidField));
        Probe.Expect('cell', 'ok: <>{00000000-0000-0000-0000-000000000000}&<>{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1} n=2 ids=2,3');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryFr_NullFirst_LitText(var GuidField: FieldRef)
    var
        Value2: Text;
    begin
        Value2 := '3b7e1c52-9d04-4f6a-8e21-5c0a7d94b3f1';
        GuidField.SetFilter('<>%1&<>%2', '00000000-0000-0000-0000-000000000000', Value2);
    end;

    [Test]
    procedure Fr_NullFirst_LitText()
    var
        RecRef: RecordRef;
        GuidField: FieldRef;
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(true);
        RecRef.Open(Database::"GSA Row");
        GuidField := RecRef.Field(2);
        Probe.Observe('cell', Helper.FrOutcome(TryFr_NullFirst_LitText(GuidField), RecRef, GuidField));
        Probe.Expect('cell', 'ok: <>{00000000-0000-0000-0000-000000000000}&<>{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1} n=2 ids=2,3');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryFr_NullFirst_TextLit(var GuidField: FieldRef)
    var
        Value1: Text;
    begin
        Value1 := '00000000-0000-0000-0000-000000000000';
        GuidField.SetFilter('<>%1&<>%2', Value1, '3b7e1c52-9d04-4f6a-8e21-5c0a7d94b3f1');
    end;

    [Test]
    procedure Fr_NullFirst_TextLit()
    var
        RecRef: RecordRef;
        GuidField: FieldRef;
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(true);
        RecRef.Open(Database::"GSA Row");
        GuidField := RecRef.Field(2);
        Probe.Observe('cell', Helper.FrOutcome(TryFr_NullFirst_TextLit(GuidField), RecRef, GuidField));
        Probe.Expect('cell', 'ok: <>{00000000-0000-0000-0000-000000000000}&<>{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1} n=2 ids=2,3');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryFr_NullSecond_LitLit(var GuidField: FieldRef)
    begin
        GuidField.SetFilter('<>%1&<>%2', '3b7e1c52-9d04-4f6a-8e21-5c0a7d94b3f1', '00000000-0000-0000-0000-000000000000');
    end;

    [Test]
    procedure Fr_NullSecond_LitLit()
    var
        RecRef: RecordRef;
        GuidField: FieldRef;
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(true);
        RecRef.Open(Database::"GSA Row");
        GuidField := RecRef.Field(2);
        Probe.Observe('cell', Helper.FrOutcome(TryFr_NullSecond_LitLit(GuidField), RecRef, GuidField));
        Probe.Expect('cell', 'ok: <>{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}&<>{00000000-0000-0000-0000-000000000000} n=2 ids=2,3');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryFr_NullSecond_TextText(var GuidField: FieldRef)
    var
        Value1: Text;
        Value2: Text;
    begin
        Value1 := '3b7e1c52-9d04-4f6a-8e21-5c0a7d94b3f1';
        Value2 := '00000000-0000-0000-0000-000000000000';
        GuidField.SetFilter('<>%1&<>%2', Value1, Value2);
    end;

    [Test]
    procedure Fr_NullSecond_TextText()
    var
        RecRef: RecordRef;
        GuidField: FieldRef;
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(true);
        RecRef.Open(Database::"GSA Row");
        GuidField := RecRef.Field(2);
        Probe.Observe('cell', Helper.FrOutcome(TryFr_NullSecond_TextText(GuidField), RecRef, GuidField));
        Probe.Expect('cell', 'ok: <>{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}&<>{00000000-0000-0000-0000-000000000000} n=2 ids=2,3');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryFr_NullSecond_CodeCode(var GuidField: FieldRef)
    var
        Value1: Code[50];
        Value2: Code[50];
    begin
        Value1 := '3b7e1c52-9d04-4f6a-8e21-5c0a7d94b3f1';
        Value2 := '00000000-0000-0000-0000-000000000000';
        GuidField.SetFilter('<>%1&<>%2', Value1, Value2);
    end;

    [Test]
    procedure Fr_NullSecond_CodeCode()
    var
        RecRef: RecordRef;
        GuidField: FieldRef;
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(true);
        RecRef.Open(Database::"GSA Row");
        GuidField := RecRef.Field(2);
        Probe.Observe('cell', Helper.FrOutcome(TryFr_NullSecond_CodeCode(GuidField), RecRef, GuidField));
        Probe.Expect('cell', 'ok: <>{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}&<>{00000000-0000-0000-0000-000000000000} n=2 ids=2,3');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryFr_NullSecond_LitText(var GuidField: FieldRef)
    var
        Value2: Text;
    begin
        Value2 := '00000000-0000-0000-0000-000000000000';
        GuidField.SetFilter('<>%1&<>%2', '3b7e1c52-9d04-4f6a-8e21-5c0a7d94b3f1', Value2);
    end;

    [Test]
    procedure Fr_NullSecond_LitText()
    var
        RecRef: RecordRef;
        GuidField: FieldRef;
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(true);
        RecRef.Open(Database::"GSA Row");
        GuidField := RecRef.Field(2);
        Probe.Observe('cell', Helper.FrOutcome(TryFr_NullSecond_LitText(GuidField), RecRef, GuidField));
        Probe.Expect('cell', 'ok: <>{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}&<>{00000000-0000-0000-0000-000000000000} n=2 ids=2,3');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryFr_NullSecond_TextLit(var GuidField: FieldRef)
    var
        Value1: Text;
    begin
        Value1 := '3b7e1c52-9d04-4f6a-8e21-5c0a7d94b3f1';
        GuidField.SetFilter('<>%1&<>%2', Value1, '00000000-0000-0000-0000-000000000000');
    end;

    [Test]
    procedure Fr_NullSecond_TextLit()
    var
        RecRef: RecordRef;
        GuidField: FieldRef;
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(true);
        RecRef.Open(Database::"GSA Row");
        GuidField := RecRef.Field(2);
        Probe.Observe('cell', Helper.FrOutcome(TryFr_NullSecond_TextLit(GuidField), RecRef, GuidField));
        Probe.Expect('cell', 'ok: <>{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}&<>{00000000-0000-0000-0000-000000000000} n=2 ids=2,3');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryFr_XyFirst_LitLit(var GuidField: FieldRef)
    begin
        GuidField.SetFilter('<>%1&<>%2', 'XY', '3b7e1c52-9d04-4f6a-8e21-5c0a7d94b3f1');
    end;

    [Test]
    procedure Fr_XyFirst_LitLit()
    var
        RecRef: RecordRef;
        GuidField: FieldRef;
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(false);
        RecRef.Open(Database::"GSA Row");
        GuidField := RecRef.Field(2);
        Probe.Observe('cell', Helper.FrOutcome(TryFr_XyFirst_LitLit(GuidField), RecRef, GuidField));
        Probe.Expect('cell', 'E: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryFr_XyFirst_TextText(var GuidField: FieldRef)
    var
        Value1: Text;
        Value2: Text;
    begin
        Value1 := 'XY';
        Value2 := '3b7e1c52-9d04-4f6a-8e21-5c0a7d94b3f1';
        GuidField.SetFilter('<>%1&<>%2', Value1, Value2);
    end;

    [Test]
    procedure Fr_XyFirst_TextText()
    var
        RecRef: RecordRef;
        GuidField: FieldRef;
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(false);
        RecRef.Open(Database::"GSA Row");
        GuidField := RecRef.Field(2);
        Probe.Observe('cell', Helper.FrOutcome(TryFr_XyFirst_TextText(GuidField), RecRef, GuidField));
        Probe.Expect('cell', 'E: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryFr_XyFirst_CodeCode(var GuidField: FieldRef)
    var
        Value1: Code[50];
        Value2: Code[50];
    begin
        Value1 := 'XY';
        Value2 := '3b7e1c52-9d04-4f6a-8e21-5c0a7d94b3f1';
        GuidField.SetFilter('<>%1&<>%2', Value1, Value2);
    end;

    [Test]
    procedure Fr_XyFirst_CodeCode()
    var
        RecRef: RecordRef;
        GuidField: FieldRef;
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(false);
        RecRef.Open(Database::"GSA Row");
        GuidField := RecRef.Field(2);
        Probe.Observe('cell', Helper.FrOutcome(TryFr_XyFirst_CodeCode(GuidField), RecRef, GuidField));
        Probe.Expect('cell', 'E: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryFr_XyFirst_LitText(var GuidField: FieldRef)
    var
        Value2: Text;
    begin
        Value2 := '3b7e1c52-9d04-4f6a-8e21-5c0a7d94b3f1';
        GuidField.SetFilter('<>%1&<>%2', 'XY', Value2);
    end;

    [Test]
    procedure Fr_XyFirst_LitText()
    var
        RecRef: RecordRef;
        GuidField: FieldRef;
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(false);
        RecRef.Open(Database::"GSA Row");
        GuidField := RecRef.Field(2);
        Probe.Observe('cell', Helper.FrOutcome(TryFr_XyFirst_LitText(GuidField), RecRef, GuidField));
        Probe.Expect('cell', 'E: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryFr_XyFirst_TextLit(var GuidField: FieldRef)
    var
        Value1: Text;
    begin
        Value1 := 'XY';
        GuidField.SetFilter('<>%1&<>%2', Value1, '3b7e1c52-9d04-4f6a-8e21-5c0a7d94b3f1');
    end;

    [Test]
    procedure Fr_XyFirst_TextLit()
    var
        RecRef: RecordRef;
        GuidField: FieldRef;
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(false);
        RecRef.Open(Database::"GSA Row");
        GuidField := RecRef.Field(2);
        Probe.Observe('cell', Helper.FrOutcome(TryFr_XyFirst_TextLit(GuidField), RecRef, GuidField));
        Probe.Expect('cell', 'E: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryFr_XySecond_LitLit(var GuidField: FieldRef)
    begin
        GuidField.SetFilter('<>%1&<>%2', '3b7e1c52-9d04-4f6a-8e21-5c0a7d94b3f1', 'XY');
    end;

    [Test]
    procedure Fr_XySecond_LitLit()
    var
        RecRef: RecordRef;
        GuidField: FieldRef;
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(false);
        RecRef.Open(Database::"GSA Row");
        GuidField := RecRef.Field(2);
        Probe.Observe('cell', Helper.FrOutcome(TryFr_XySecond_LitLit(GuidField), RecRef, GuidField));
        Probe.Expect('cell', 'E: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryFr_XySecond_TextText(var GuidField: FieldRef)
    var
        Value1: Text;
        Value2: Text;
    begin
        Value1 := '3b7e1c52-9d04-4f6a-8e21-5c0a7d94b3f1';
        Value2 := 'XY';
        GuidField.SetFilter('<>%1&<>%2', Value1, Value2);
    end;

    [Test]
    procedure Fr_XySecond_TextText()
    var
        RecRef: RecordRef;
        GuidField: FieldRef;
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(false);
        RecRef.Open(Database::"GSA Row");
        GuidField := RecRef.Field(2);
        Probe.Observe('cell', Helper.FrOutcome(TryFr_XySecond_TextText(GuidField), RecRef, GuidField));
        Probe.Expect('cell', 'E: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryFr_XySecond_CodeCode(var GuidField: FieldRef)
    var
        Value1: Code[50];
        Value2: Code[50];
    begin
        Value1 := '3b7e1c52-9d04-4f6a-8e21-5c0a7d94b3f1';
        Value2 := 'XY';
        GuidField.SetFilter('<>%1&<>%2', Value1, Value2);
    end;

    [Test]
    procedure Fr_XySecond_CodeCode()
    var
        RecRef: RecordRef;
        GuidField: FieldRef;
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(false);
        RecRef.Open(Database::"GSA Row");
        GuidField := RecRef.Field(2);
        Probe.Observe('cell', Helper.FrOutcome(TryFr_XySecond_CodeCode(GuidField), RecRef, GuidField));
        Probe.Expect('cell', 'E: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryFr_XySecond_LitText(var GuidField: FieldRef)
    var
        Value2: Text;
    begin
        Value2 := 'XY';
        GuidField.SetFilter('<>%1&<>%2', '3b7e1c52-9d04-4f6a-8e21-5c0a7d94b3f1', Value2);
    end;

    [Test]
    procedure Fr_XySecond_LitText()
    var
        RecRef: RecordRef;
        GuidField: FieldRef;
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(false);
        RecRef.Open(Database::"GSA Row");
        GuidField := RecRef.Field(2);
        Probe.Observe('cell', Helper.FrOutcome(TryFr_XySecond_LitText(GuidField), RecRef, GuidField));
        Probe.Expect('cell', 'E: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryFr_XySecond_TextLit(var GuidField: FieldRef)
    var
        Value1: Text;
    begin
        Value1 := '3b7e1c52-9d04-4f6a-8e21-5c0a7d94b3f1';
        GuidField.SetFilter('<>%1&<>%2', Value1, 'XY');
    end;

    [Test]
    procedure Fr_XySecond_TextLit()
    var
        RecRef: RecordRef;
        GuidField: FieldRef;
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(false);
        RecRef.Open(Database::"GSA Row");
        GuidField := RecRef.Field(2);
        Probe.Observe('cell', Helper.FrOutcome(TryFr_XySecond_TextLit(GuidField), RecRef, GuidField));
        Probe.Expect('cell', 'E: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryFr_SameTwice_LitLit(var GuidField: FieldRef)
    begin
        GuidField.SetFilter('<>%1&<>%2', '3b7e1c52-9d04-4f6a-8e21-5c0a7d94b3f1', '3b7e1c52-9d04-4f6a-8e21-5c0a7d94b3f1');
    end;

    [Test]
    procedure Fr_SameTwice_LitLit()
    var
        RecRef: RecordRef;
        GuidField: FieldRef;
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(false);
        RecRef.Open(Database::"GSA Row");
        GuidField := RecRef.Field(2);
        Probe.Observe('cell', Helper.FrOutcome(TryFr_SameTwice_LitLit(GuidField), RecRef, GuidField));
        Probe.Expect('cell', 'ok: <>{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}&<>{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1} n=2 ids=2,3');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryFr_SameTwice_TextText(var GuidField: FieldRef)
    var
        Value1: Text;
        Value2: Text;
    begin
        Value1 := '3b7e1c52-9d04-4f6a-8e21-5c0a7d94b3f1';
        Value2 := '3b7e1c52-9d04-4f6a-8e21-5c0a7d94b3f1';
        GuidField.SetFilter('<>%1&<>%2', Value1, Value2);
    end;

    [Test]
    procedure Fr_SameTwice_TextText()
    var
        RecRef: RecordRef;
        GuidField: FieldRef;
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(false);
        RecRef.Open(Database::"GSA Row");
        GuidField := RecRef.Field(2);
        Probe.Observe('cell', Helper.FrOutcome(TryFr_SameTwice_TextText(GuidField), RecRef, GuidField));
        Probe.Expect('cell', 'ok: <>{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}&<>{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1} n=2 ids=2,3');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryFr_SameTwice_CodeCode(var GuidField: FieldRef)
    var
        Value1: Code[50];
        Value2: Code[50];
    begin
        Value1 := '3b7e1c52-9d04-4f6a-8e21-5c0a7d94b3f1';
        Value2 := '3b7e1c52-9d04-4f6a-8e21-5c0a7d94b3f1';
        GuidField.SetFilter('<>%1&<>%2', Value1, Value2);
    end;

    [Test]
    procedure Fr_SameTwice_CodeCode()
    var
        RecRef: RecordRef;
        GuidField: FieldRef;
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(false);
        RecRef.Open(Database::"GSA Row");
        GuidField := RecRef.Field(2);
        Probe.Observe('cell', Helper.FrOutcome(TryFr_SameTwice_CodeCode(GuidField), RecRef, GuidField));
        Probe.Expect('cell', 'ok: <>{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}&<>{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1} n=2 ids=2,3');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryFr_SameTwice_LitText(var GuidField: FieldRef)
    var
        Value2: Text;
    begin
        Value2 := '3b7e1c52-9d04-4f6a-8e21-5c0a7d94b3f1';
        GuidField.SetFilter('<>%1&<>%2', '3b7e1c52-9d04-4f6a-8e21-5c0a7d94b3f1', Value2);
    end;

    [Test]
    procedure Fr_SameTwice_LitText()
    var
        RecRef: RecordRef;
        GuidField: FieldRef;
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(false);
        RecRef.Open(Database::"GSA Row");
        GuidField := RecRef.Field(2);
        Probe.Observe('cell', Helper.FrOutcome(TryFr_SameTwice_LitText(GuidField), RecRef, GuidField));
        Probe.Expect('cell', 'ok: <>{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}&<>{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1} n=2 ids=2,3');
        Probe.Verify();
    end;

    [TryFunction]
    local procedure TryFr_SameTwice_TextLit(var GuidField: FieldRef)
    var
        Value1: Text;
    begin
        Value1 := '3b7e1c52-9d04-4f6a-8e21-5c0a7d94b3f1';
        GuidField.SetFilter('<>%1&<>%2', Value1, '3b7e1c52-9d04-4f6a-8e21-5c0a7d94b3f1');
    end;

    [Test]
    procedure Fr_SameTwice_TextLit()
    var
        RecRef: RecordRef;
        GuidField: FieldRef;
        Helper: Codeunit "GSA Helper";
        Probe: Codeunit "Probe Observer";
    begin
        Helper.Seed(false);
        RecRef.Open(Database::"GSA Row");
        GuidField := RecRef.Field(2);
        Probe.Observe('cell', Helper.FrOutcome(TryFr_SameTwice_TextLit(GuidField), RecRef, GuidField));
        Probe.Expect('cell', 'ok: <>{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1}&<>{3B7E1C52-9D04-4F6A-8E21-5C0A7D94B3F1} n=2 ids=2,3');
        Probe.Verify();
    end;

}
