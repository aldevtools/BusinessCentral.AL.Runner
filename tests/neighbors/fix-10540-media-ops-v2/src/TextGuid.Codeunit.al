// Neighbor shapes of the Text GUID assigned to a Media or MediaSet field through FieldRef (issue 10540). Each test runs one shape.
// Served shapes pass through assumption media-text-guid-and-tenant-media; the others keep main's answer or are refused.
codeunit 69171 "NM Text Guid"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure ZeroBraced(): Text
    begin
        exit('{00000000-0000-0000-0000-000000000000}');
    end;

    local procedure Field(var Row: Record "NM Row"; var RecRef: RecordRef; var FR: FieldRef; FieldNumber: Integer)
    begin
        RecRef.GetTable(Row);
        FR := RecRef.Field(FieldNumber);
    end;

    local procedure ImportMedia(var Row: Record "NM Row")
    var
        Outs: OutStream;
        Ins: InStream;
    begin
        Row.Src.CreateOutStream(Outs);
        Outs.WriteText('nm content');
        Row.Src.CreateInStream(Ins);
        Row.Pic.ImportStream(Ins, 'd');
    end;

    local procedure ImportSet(var Row: Record "NM Row")
    var
        Outs: OutStream;
        Ins: InStream;
    begin
        Row.Src.CreateOutStream(Outs);
        Outs.WriteText('nm content');
        Row.Src.CreateInStream(Ins);
        Row.Pics.ImportStream(Ins, 'a');
    end;

    local procedure AssertInvalid(Input: Text; FieldNumber: Integer; UseValidate: Boolean)
    var
        Row: Record "NM Row" temporary;
        RecRef: RecordRef;
        FR: FieldRef;
    begin
        Row.Init();
        Row.Id := 1;
        Row.Insert();
        Field(Row, RecRef, FR, FieldNumber);
        ClearLastError();
        if UseValidate then begin
            asserterror FR.Validate(Input);
        end else begin
            asserterror FR.Value := Input;
        end;
        if GetLastErrorCode() <> 'InvalidGuidFormat' then
            Error('code: %1', GetLastErrorCode());
    end;

    // The reporter's repro: the textual zero GUID into a Media field of a temporary record through FieldRef.Value.
    [Test]
    procedure Reporter_ZeroBracedTextIntoMedia()
    var
        Row: Record "NM Row" temporary;
        RecRef: RecordRef;
        FR: FieldRef;
    begin
        Row.Init();
        Row.Id := 1;
        Row.Insert();
        Field(Row, RecRef, FR, 2);
        FR.Value := ZeroBraced();
        RecRef.SetTable(Row);
        if not IsNullGuid(Row.Pic.MediaId()) then
            Error('the field is not empty');
        if Row.Pic.HasValue() then
            Error('has a value');
    end;

    [Test]
    procedure ZeroPlainTextIntoMedia()
    var
        Row: Record "NM Row" temporary;
        RecRef: RecordRef;
        FR: FieldRef;
    begin
        Row.Init();
        Row.Id := 1;
        Row.Insert();
        Field(Row, RecRef, FR, 2);
        FR.Value := '00000000-0000-0000-0000-000000000000';
        RecRef.SetTable(Row);
        if not IsNullGuid(Row.Pic.MediaId()) then
            Error('the field is not empty');
    end;

    [Test]
    procedure ZeroTextIntoMediaSet()
    var
        Row: Record "NM Row" temporary;
        RecRef: RecordRef;
        FR: FieldRef;
    begin
        Row.Init();
        Row.Id := 1;
        Row.Insert();
        Field(Row, RecRef, FR, 3);
        FR.Value := ZeroBraced();
        RecRef.SetTable(Row);
        if not IsNullGuid(Row.Pics.MediaId()) or (Row.Pics.Count() <> 0) then
            Error('the set is not empty');
    end;

    [Test]
    procedure ZeroTextIntoMediaThroughValidate()
    var
        Row: Record "NM Row" temporary;
        RecRef: RecordRef;
        FR: FieldRef;
    begin
        Row.Init();
        Row.Id := 1;
        Row.Insert();
        Field(Row, RecRef, FR, 2);
        FR.Validate(ZeroBraced());
        RecRef.SetTable(Row);
        if not IsNullGuid(Row.Pic.MediaId()) then
            Error('the field is not empty');
    end;

    [Test]
    procedure ZeroTextIntoMediaThroughValueCall()
    var
        Row: Record "NM Row" temporary;
        RecRef: RecordRef;
        FR: FieldRef;
    begin
        Row.Init();
        Row.Id := 1;
        Row.Insert();
        Field(Row, RecRef, FR, 2);
        FR.Value(ZeroBraced());
        RecRef.SetTable(Row);
        if not IsNullGuid(Row.Pic.MediaId()) then
            Error('the field is not empty');
    end;

    [Test]
    procedure ZeroCodeIntoMedia()
    var
        Row: Record "NM Row" temporary;
        RecRef: RecordRef;
        FR: FieldRef;
        C: Code[50];
    begin
        Row.Init();
        Row.Id := 1;
        Row.Insert();
        Field(Row, RecRef, FR, 2);
        C := '00000000-0000-0000-0000-000000000000';
        FR.Value := C;
        RecRef.SetTable(Row);
        if not IsNullGuid(Row.Pic.MediaId()) then
            Error('the field is not empty');
    end;

    [Test]
    procedure ZeroFormsIntoMedia()
    var
        Row: Record "NM Row" temporary;
        RecRef: RecordRef;
        FR: FieldRef;
        Forms: List of [Text];
        Form: Text;
    begin
        Forms.Add(' ' + ZeroBraced() + ' ');
        Forms.Add('00000000000000000000000000000000');
        Forms.Add('(00000000-0000-0000-0000-000000000000)');
        Row.Init();
        Row.Id := 1;
        Row.Insert();
        foreach Form in Forms do begin
            Field(Row, RecRef, FR, 2);
            FR.Value := Form;
            RecRef.SetTable(Row);
            if not IsNullGuid(Row.Pic.MediaId()) then
                Error('not empty: %1', Form);
        end;
    end;

    [Test]
    procedure OwnIdAsTextIntoStoredMedia_KeepsTheValue()
    var
        Row: Record "NM Row";
        RecRef: RecordRef;
        FR: FieldRef;
        OwnId: Guid;
    begin
        Row.DeleteAll();
        Row.Init();
        Row.Id := 1;
        Row.Insert();
        ImportMedia(Row);
        Row.Modify();
        OwnId := Row.Pic.MediaId();
        Field(Row, RecRef, FR, 2);
        FR.Value := Format(OwnId);
        RecRef.SetTable(Row);
        if not Row.Pic.HasValue() or (Row.Pic.MediaId() <> OwnId) then
            Error('the media is gone');
    end;

    [Test]
    procedure OwnIdAsTextIntoStoredMediaSet_KeepsTheItems()
    var
        Row: Record "NM Row";
        RecRef: RecordRef;
        FR: FieldRef;
        OwnId: Guid;
    begin
        Row.DeleteAll();
        Row.Init();
        Row.Id := 1;
        Row.Insert();
        ImportSet(Row);
        Row.Modify();
        OwnId := Row.Pics.MediaId();
        Field(Row, RecRef, FR, 3);
        FR.Value := Format(OwnId);
        RecRef.SetTable(Row);
        if (Row.Pics.MediaId() <> OwnId) or (Row.Pics.Count() <> 1) then
            Error('the set changed');
    end;

    [Test]
    procedure EmptyTextIntoMedia_RaisesInvalidGuidFormat()
    begin
        AssertInvalid('', 2, false);
    end;

    [Test]
    procedure NoGuidTextIntoMedia_RaisesInvalidGuidFormat()
    begin
        AssertInvalid('not a guid', 2, false);
    end;

    [Test]
    procedure BlanksOnlyIntoMedia_RaisesInvalidGuidFormat()
    begin
        AssertInvalid('   ', 2, false);
    end;

    [Test]
    procedure ParenthesesInsideBracesIntoMedia_RaisesInvalidGuidFormat()
    begin
        AssertInvalid('{(00000000-0000-0000-0000-000000000000)}', 2, false);
    end;

    [Test]
    procedure OneBraceIntoMedia_RaisesInvalidGuidFormat()
    begin
        AssertInvalid('{00000000-0000-0000-0000-000000000000', 2, false);
    end;

    [Test]
    procedure ThirtyTwoDigitsInBracesIntoMedia_RaisesInvalidGuidFormat()
    begin
        AssertInvalid('{00000000000000000000000000000000}', 2, false);
    end;

    [Test]
    procedure NoGuidTextIntoMediaSet_RaisesInvalidGuidFormat()
    begin
        AssertInvalid('not a guid', 3, false);
    end;

    [Test]
    procedure NoGuidTextIntoMediaThroughValidate_RaisesInvalidGuidFormat()
    begin
        AssertInvalid('not a guid', 2, true);
    end;

    // A GUID no media holds: BC reads the field as holding no value; main's HasValue is not that. Refused.
    [Test]
    procedure RandomTextIntoMedia_IsRefused()
    var
        Row: Record "NM Row" temporary;
        RecRef: RecordRef;
        FR: FieldRef;
    begin
        Row.Init();
        Row.Id := 1;
        Row.Insert();
        Field(Row, RecRef, FR, 2);
        FR.Value := Format(CreateGuid());
        RecRef.SetTable(Row);
        if Row.Pic.HasValue() then
            Error('has a value');
    end;

    [Test]
    procedure RandomTextIntoMediaSet_IsRefused()
    var
        Row: Record "NM Row" temporary;
        RecRef: RecordRef;
        FR: FieldRef;
    begin
        Row.Init();
        Row.Id := 1;
        Row.Insert();
        Field(Row, RecRef, FR, 3);
        FR.Value := Format(CreateGuid());
        RecRef.SetTable(Row);
        if Row.Pics.Count() <> 0 then
            Error('count');
    end;

    // The Guid forms keep main's answer.
    [Test]
    procedure ZeroGuidIntoMedia_KeepsMain()
    var
        Row: Record "NM Row" temporary;
        RecRef: RecordRef;
        FR: FieldRef;
        NullGuid: Guid;
    begin
        Row.Init();
        Row.Id := 1;
        Row.Insert();
        Field(Row, RecRef, FR, 2);
        FR.Value := NullGuid;
        RecRef.SetTable(Row);
        if not IsNullGuid(Row.Pic.MediaId()) then
            Error('the field is not empty');
    end;

    [Test]
    procedure ValidTextIntoGuidField_KeepsMain()
    var
        Row: Record "NM Row" temporary;
        RecRef: RecordRef;
        FR: FieldRef;
    begin
        Row.Init();
        Row.Id := 1;
        Row.Insert();
        Field(Row, RecRef, FR, 6);
        FR.Value := ZeroBraced();
        RecRef.SetTable(Row);
        if not IsNullGuid(Row.G) then
            Error('not null');
    end;

    [Test]
    procedure NoGuidTextIntoGuidField_KeepsMain()
    begin
        AssertInvalid('not a guid', 6, false);
    end;

    [Test]
    procedure TextIntoTextField_KeepsMain()
    var
        Row: Record "NM Row" temporary;
        RecRef: RecordRef;
        FR: FieldRef;
    begin
        Row.Init();
        Row.Id := 1;
        Row.Insert();
        Field(Row, RecRef, FR, 5);
        FR.Value := ZeroBraced();
        RecRef.SetTable(Row);
        if Row.Txt <> ZeroBraced() then
            Error('text');
    end;

    local procedure AssertNested(OuterVariant: Boolean; InnerAssigns: Boolean)
    var
        Row: Record "NM Row" temporary;
        RecRef: RecordRef;
        FR: FieldRef;
        T: Text;
        V: Variant;
    begin
        NewRow(Row);
        Row.NestAssigns := InnerAssigns;
        Row.Modify();
        RecRef.GetTable(Row);
        FR := RecRef.Field(9);
        T := 'x';
        V := T;
        if OuterVariant then
            asserterror FR.Validate(V)
        else
            asserterror FR.Validate(T);
        AssertEvaluate(ZeroBraced(), 'Media');
    end;

    [Test]
    procedure Nested_TextOuter_ValidateCall()
    begin
        AssertNested(false, false);
    end;

    [Test]
    procedure Nested_TextOuter_ValidateAssign()
    begin
        AssertNested(false, true);
    end;

    [Test]
    procedure Nested_VariantOuter_ValidateCall()
    begin
        AssertNested(true, false);
    end;

    [Test]
    procedure Nested_VariantOuter_ValidateAssign()
    begin
        AssertNested(true, true);
    end;

    local procedure NewRow(var Row: Record "NM Row" temporary)
    begin
        Row.Init();
        Row.Id := 1;
        Row.Insert();
    end;

    // A Variant that cannot be converted raises another code and text on BC 27 (corpus PR 2531). The app has no
    // preprocessor symbol, so it reads the BC major from the installed Test Runner app.
    local procedure AssertEvaluate(Input: Text; TypeName: Text)
    var
        App: Record "NAV App Installed App";
        ExpectedCode: Text;
        ExpectedText: Text;
    begin
        ExpectedCode := 'Evaluate:Argument';
        ExpectedText := 'The value "' + Input + '" can''t be evaluated into type ' + TypeName + '.';
        App.SetRange(Name, 'Test Runner');
        App.FindFirst();
        if App."Version Major" = 27 then begin
            ExpectedCode := 'Argument';
            ExpectedText := 'Invalid Conversion. Source: NavVariant, Destination: Nav' + TypeName + '.';
        end;
        if GetLastErrorCode() <> ExpectedCode then
            Error('code: %1', GetLastErrorCode());
        if GetLastErrorText() <> ExpectedText then
            Error('text: %1', GetLastErrorText());
    end;

    [Test]
    procedure VariantHoldingZeroTextIntoMedia()
    var
        Row: Record "NM Row" temporary;
        RecRef: RecordRef;
        FR: FieldRef;
        V: Variant;
    begin
        NewRow(Row);
        Field(Row, RecRef, FR, 2);
        V := ZeroBraced();
        asserterror FR.Value := V;
        AssertEvaluate(ZeroBraced(), 'Media');
    end;

    [Test]
    procedure VariantHoldingTextIntoMediaSetThroughValueCall()
    var
        Row: Record "NM Row" temporary;
        RecRef: RecordRef;
        FR: FieldRef;
        V: Variant;
    begin
        NewRow(Row);
        Field(Row, RecRef, FR, 3);
        V := 'abc';
        asserterror FR.Value(V);
        AssertEvaluate('abc', 'MediaSet');
    end;

    [Test]
    procedure VariantHoldingEmptyTextThroughValidate()
    var
        Row: Record "NM Row" temporary;
        RecRef: RecordRef;
        FR: FieldRef;
        V: Variant;
    begin
        NewRow(Row);
        Field(Row, RecRef, FR, 2);
        V := '';
        asserterror FR.Validate(V);
        AssertEvaluate('', 'Media');
    end;

    [Test]
    procedure VariantHoldingCodeIntoMedia()
    var
        Row: Record "NM Row" temporary;
        RecRef: RecordRef;
        FR: FieldRef;
        V: Variant;
        C: Code[50];
    begin
        NewRow(Row);
        Field(Row, RecRef, FR, 2);
        C := 'abc';
        V := C;
        asserterror FR.Value := V;
        AssertEvaluate('ABC', 'Media');
    end;

    [Test]
    procedure VariantHoldingZeroGuidIntoMedia_KeepsMain()
    var
        Row: Record "NM Row" temporary;
        RecRef: RecordRef;
        FR: FieldRef;
        V: Variant;
        G: Guid;
    begin
        NewRow(Row);
        Field(Row, RecRef, FR, 2);
        V := G;
        FR.Value := V;
    end;

    [Test]
    procedure FieldRefValueOfATextIntoMedia()
    var
        Row: Record "NM Row" temporary;
        RecRef: RecordRef;
        FR: FieldRef;
        Src: FieldRef;
    begin
        NewRow(Row);
        Row.Txt := ZeroBraced();
        Row.Modify();
        Field(Row, RecRef, FR, 2);
        Src := RecRef.Field(5);
        FR.Value := Src.Value;
        RecRef.SetTable(Row);
        if not IsNullGuid(Row.Pic.MediaId()) then
            Error('the field is not empty');
    end;

    [Test]
    procedure FieldRefValueOfACodeIntoMedia_KeepsMain()
    var
        Row: Record "NM Row" temporary;
        RecRef: RecordRef;
        FR: FieldRef;
        Src: FieldRef;
    begin
        NewRow(Row);
        Row.Cd := ZeroBraced();
        Row.Modify();
        Field(Row, RecRef, FR, 2);
        Src := RecRef.Field(8);
        FR.Value := Src.Value;
    end;

    [Test]
    procedure LiteralLabelAndReturnIntoMedia()
    var
        Row: Record "NM Row" temporary;
        RecRef: RecordRef;
        FR: FieldRef;
        ZeroLbl: Label '{00000000-0000-0000-0000-000000000000}', Locked = true;
    begin
        NewRow(Row);
        Field(Row, RecRef, FR, 2);
        FR.Value := '{00000000-0000-0000-0000-000000000000}';
        FR.Validate(ZeroLbl);
        FR.Value(ZeroBraced());
        RecRef.SetTable(Row);
        if not IsNullGuid(Row.Pic.MediaId()) then
            Error('the field is not empty');
    end;

    [Test]
    procedure TextThroughValidate_RunsOnValidate()
    var
        Row: Record "NM Row" temporary;
        RecRef: RecordRef;
        FR: FieldRef;
    begin
        NewRow(Row);
        Field(Row, RecRef, FR, 7);
        FR.Validate(ZeroBraced());
        RecRef.SetTable(Row);
        if Row.Txt <> 'validated' then
            Error('OnValidate did not run');
    end;

    [Test]
    procedure NoGuidTextThroughValidate_RaisesBeforeOnValidate()
    var
        Row: Record "NM Row" temporary;
        RecRef: RecordRef;
        FR: FieldRef;
    begin
        NewRow(Row);
        Field(Row, RecRef, FR, 7);
        asserterror FR.Validate('abc');
        if GetLastErrorCode() <> 'InvalidGuidFormat' then
            Error('code: %1', GetLastErrorCode());
        RecRef.SetTable(Row);
        if Row.Txt <> '' then
            Error('OnValidate ran');
    end;
}
