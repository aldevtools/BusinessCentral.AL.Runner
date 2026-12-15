// The shapes next to the corpus pins of the built-in batch of the corpus bump: the filter of NavApp.ListResources,
// GetResourceAsJson of non-object files, FieldRef.Value of field 0 of a temporary row.
table 63200 "NBB Row"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Name; Text[20]) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 63201 "NBB Stamped Row"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Stamp; BigInteger) { SQLTimestamp = true; }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

codeunit 63200 "NBB Tests"
{
    Subtype = Test;

    local procedure Listed(Filter: Text): Integer
    begin
        exit(NavApp.ListResources(Filter).Count());
    end;

    [Test]
    procedure Filter_CaseSensitive()
    begin
        if Listed('*.YAML') <> 1 then
            Error('count %1', Listed('*.YAML'));
    end;

    [Test]
    procedure Filter_QuestionMarkIsNoWildcard()
    begin
        if Listed('nrs/?.yaml') <> 0 then
            Error('count %1', Listed('nrs/?.yaml'));
    end;

    [Test]
    procedure Filter_BareNameOneFolderDeep()
    begin
        if Listed('a.yaml') <> 1 then
            Error('count %1', Listed('a.yaml'));
    end;

    [Test]
    procedure Filter_Star_IsTheFullList()
    begin
        if Listed('*') <> Listed('') then
            Error('differs');
    end;

    [Test]
    procedure Field0_TemporaryRecordRef_Inserted()
    var
        RecRef: RecordRef;
        FR: FieldRef;
        T: Text;
    begin
        RecRef.Open(Database::"NBB Row", true);
        FR := RecRef.Field(1);
        FR.Value := 'A';
        RecRef.Insert();
        RecRef.FindFirst();
        FR := RecRef.Field(0);
        T := FR.Value;
        if T <> '0' then
            Error(T);
    end;

    [Test]
    procedure Field0_TemporaryRecordRef_SQLTimestampTable()
    var
        RecRef: RecordRef;
        FR: FieldRef;
        T: Text;
    begin
        RecRef.Open(Database::"NBB Stamped Row", true);
        FR := RecRef.Field(1);
        FR.Value := 'A';
        RecRef.Insert();
        RecRef.FindFirst();
        FR := RecRef.Field(0);
        T := FR.Value;
        if T <> '0' then
            Error(T);
    end;

    [Test]
    procedure Field0_PersistentRecordRef()
    var
        RecRef: RecordRef;
        FR: FieldRef;
        T: Text;
    begin
        RecRef.Open(Database::"NBB Row");
        FR := RecRef.Field(1);
        FR.Value := 'P';
        RecRef.Insert();
        RecRef.FindFirst();
        FR := RecRef.Field(0);
        T := FR.Value;
        if T = '0' then
            Error('zero');
    end;

    [Test]
    procedure Field0_TemporaryRecord_Read()
    var
        Row: Record "NBB Row" temporary;
        RecRef: RecordRef;
        FR: FieldRef;
        T: Text;
    begin
        Row."No." := 'T';
        Row.Insert();
        RecRef.GetTable(Row);
        FR := RecRef.Field(0);
        T := FR.Value;
        if T <> '0' then
            Error(T);
    end;

    // Pinned, not assumed: corpus tests/al-language/record/temporary/TempRowVersionCopies.al:23-44 (ModifyAll, Copy to a database record).
    [Test]
    procedure Field0_TemporaryRecord_ModifyAll()
    var
        Row: Record "NBB Row" temporary;
        T: Text;
    begin
        Row."No." := 'T';
        Row.Insert();
        Row.ModifyAll(Name, 'x');
        T := Format(Row.SystemRowVersion);
        if T <> '0' then
            Error(T);
    end;

    [Test]
    procedure Field0_TemporaryAssignedToDatabaseRecord()
    var
        Temp: Record "NBB Row" temporary;
        Normal: Record "NBB Row";
        T: Text;
    begin
        Temp."No." := 'T';
        Temp.Insert();
        Normal := Temp;
        T := Format(Normal.SystemRowVersion);
        if T <> '0' then
            Error(T);
    end;
}

codeunit 63201 "NBB Json Tests"
{
    Subtype = Test;

    [Test]
    procedure Json_Array()
    var
        J: JsonObject;
    begin
        asserterror J := NavApp.GetResourceAsJson('nrs/arr.json');
        if GetLastErrorText() <> 'The data does not represent a valid JSON token.' then
            Error(GetLastErrorText());
    end;

    [Test]
    procedure Json_Scalar()
    var
        J: JsonObject;
    begin
        asserterror J := NavApp.GetResourceAsJson('nrs/scalar.json');
        if GetLastErrorText() <> 'The data does not represent a valid JSON token.' then
            Error(GetLastErrorText());
    end;

    [Test]
    procedure Json_Object_KeepsMains()
    var
        J: JsonObject;
    begin
        J := NavApp.GetResourceAsJson('nrs/obj.json');
    end;

    // Not measured (corpus PR 2271 does not cover it): keeps main's answer, a refusal.
    [Test]
    procedure Json_Array_TextAfter_KeepsMains()
    var
        J: JsonObject;
    begin
        asserterror J := NavApp.GetResourceAsJson('nrs/arr-trailing.json');
        if GetLastErrorText() <> 'The data does not represent a valid JSON token.' then
            Error(GetLastErrorText());
    end;

    // Not measured (corpus PR 2271 does not cover it): keeps main's answer, a refusal.
    [Test]
    procedure Json_Scalar_TextAfter_KeepsMains()
    var
        J: JsonObject;
    begin
        asserterror J := NavApp.GetResourceAsJson('nrs/scalar-trailing.json');
        if GetLastErrorText() <> 'The data does not represent a valid JSON token.' then
            Error(GetLastErrorText());
    end;

    // Not measured (corpus PR 2271 does not cover it): keeps main's answer, a refusal.
    [Test]
    procedure Json_Bom_Array_KeepsMains()
    var
        J: JsonObject;
    begin
        asserterror J := NavApp.GetResourceAsJson('nrs/bom-array.json');
        if GetLastErrorText() <> 'The data does not represent a valid JSON token.' then
            Error(GetLastErrorText());
    end;

    // Not measured (corpus PR 2271 does not cover it): keeps main's answer, a refusal.
    [Test]
    procedure Json_Bom_ObjectTextAfter_KeepsMains()
    var
        J: JsonObject;
    begin
        asserterror J := NavApp.GetResourceAsJson('nrs/bom-object-trailing.json');
        if GetLastErrorText() <> 'The data does not represent a valid JSON token.' then
            Error(GetLastErrorText());
    end;

    // Not measured (corpus PR 2271 does not cover it): keeps main's answer, a refusal.
    [Test]
    procedure Json_Bom_NotJson_KeepsMains()
    var
        J: JsonObject;
    begin
        asserterror J := NavApp.GetResourceAsJson('nrs/bom-text.json');
        if GetLastErrorText() <> 'The data does not represent a valid JSON token.' then
            Error(GetLastErrorText());
    end;

    // Not measured: the array, number and byte order mark forms are pinned for GetResourceAsJson(Name) and (Name, UTF8) only.
    // Main's answer for another encoding is a refusal.
    [Test]
    procedure Json_Array_Windows_KeepsMains()
    var
        J: JsonObject;
    begin
        asserterror J := NavApp.GetResourceAsJson('nrs/arr.json', TextEncoding::Windows);
    end;

    [Test]
    procedure Json_Number_MSDos_KeepsMains()
    var
        J: JsonObject;
    begin
        asserterror J := NavApp.GetResourceAsJson('nrs/scalar.json', TextEncoding::MSDos);
    end;

    // Not measured: a repeated key behind a byte order mark. Main's answer is a refusal.
    [Test]
    procedure Json_BomDupKey_KeepsMains()
    var
        J: JsonObject;
    begin
        asserterror J := NavApp.GetResourceAsJson('nrs/bom-dup.json');
    end;
}

// The two pinned calls with the encoding argument, apart from the refused shapes above (a refusal flags the tests after it).
codeunit 63203 "NBB Json Utf8 Tests"
{
    Subtype = Test;

    [Test]
    procedure Json_Array_Utf8_IsPinned()
    var
        J: JsonObject;
    begin
        asserterror J := NavApp.GetResourceAsJson('nrs/arr.json', TextEncoding::UTF8);
        if GetLastErrorText() <> 'The data does not represent a valid JSON token.' then
            Error(GetLastErrorText());
    end;
}

// Blanks and block comments around a whole value: BC raises the same error as for the bare value (corpus PR 2271 cells, BC 28.5), for both calls.
codeunit 63204 "NBB Json Blanks Tests"
{
    Subtype = Test;

    local procedure Check(Name: Text; Utf8: Boolean)
    var
        J: JsonObject;
    begin
        if Utf8 then
            asserterror J := NavApp.GetResourceAsJson(Name, TextEncoding::UTF8)
        else
            asserterror J := NavApp.GetResourceAsJson(Name);
        if GetLastErrorText() <> 'The data does not represent a valid JSON token.' then
            Error(GetLastErrorText());
    end;

    [Test]
    procedure Json_Scalar_BlockComment_Omitted()
    begin
        Check('nrs/scalar-comment.json', false);
    end;

    [Test]
    procedure Json_Scalar_BlockComment_Utf8()
    begin
        Check('nrs/scalar-comment.json', true);
    end;

    [Test]
    procedure Json_Scalar_BlankAfter_Omitted()
    begin
        Check('nrs/scalar-blank-after.json', false);
    end;

    [Test]
    procedure Json_Scalar_BlankAfter_Utf8()
    begin
        Check('nrs/scalar-blank-after.json', true);
    end;

    [Test]
    procedure Json_Array_CommentInside_Omitted()
    begin
        Check('nrs/arr-comment-inside.json', false);
    end;

    [Test]
    procedure Json_Array_CommentInside_Utf8()
    begin
        Check('nrs/arr-comment-inside.json', true);
    end;

    [Test]
    procedure Json_BomObject_CommentAfter_Omitted()
    begin
        Check('nrs/bom-object-comment.json', false);
    end;

    [Test]
    procedure Json_BomObject_CommentAfter_Utf8()
    begin
        Check('nrs/bom-object-comment.json', true);
    end;

    [Test]
    procedure Json_BomObject_BlankAfter_Omitted()
    begin
        Check('nrs/bom-object-blank-after.json', false);
    end;

    [Test]
    procedure Json_BomObject_BlankAfter_Utf8()
    begin
        Check('nrs/bom-object-blank-after.json', true);
    end;

    [Test]
    procedure Json_Object_CommentAfter_Reads()
    var
        J: JsonObject;
    begin
        J := NavApp.GetResourceAsJson('nrs/obj-comment-after.json');
        if J.Keys.Count() <> 1 then
            Error('keys');
    end;
}
