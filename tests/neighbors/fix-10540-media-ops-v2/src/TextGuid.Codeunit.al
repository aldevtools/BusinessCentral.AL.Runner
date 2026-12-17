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
    procedure ZeroTextOverImportedStoredMedia_ReleasesLikeTheZeroGuid()
    var
        Row: Record "NM Row";
        TM: Record "Tenant Media";
        RecRef: RecordRef;
        FR: FieldRef;
        OldId: Guid;
    begin
        Row.DeleteAll();
        Row.Init();
        Row.Id := 1;
        Row.Insert();
        ImportMedia(Row);
        Row.Modify();
        OldId := Row.Pic.MediaId();
        Field(Row, RecRef, FR, 2);
        FR.Value := ZeroBraced();
        RecRef.Modify();
        if TM.Get(OldId) then
            Error('the Tenant Media row of the cleared media is still there');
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

    [Test]
    procedure VariantHoldingZeroTextIntoMedia()
    var
        Row: Record "NM Row" temporary;
        RecRef: RecordRef;
        FR: FieldRef;
        V: Variant;
    begin
        Row.Init();
        Row.Id := 1;
        Row.Insert();
        Field(Row, RecRef, FR, 2);
        V := ZeroBraced();
        FR.Value := V;
        RecRef.SetTable(Row);
        if not IsNullGuid(Row.Pic.MediaId()) then
            Error('the field is not empty');
    end;
}
