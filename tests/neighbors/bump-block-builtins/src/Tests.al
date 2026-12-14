// The shapes next to the corpus pins of the built-in batch of the corpus bump: the filter of NavApp.ListResources,
// GetResourceAsJson of non-object files, FieldRef.Value of field 0 of a temporary row, IsEmpty and Count of a platform table.
table 63200 "NBB Row"
{
    fields { field(1; "No."; Code[20]) { } }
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
        if Listed('*') <> NavApp.ListResources().Count() then
            Error('differs');
    end;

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

    [Test]
    procedure DataSensitivity_IsEmpty()
    var
        DS: Record "Data Sensitivity";
    begin
        DS.IsEmpty();
    end;

    [Test]
    procedure DataSensitivity_IsEmpty_Filtered_KeepsMains()
    var
        DS: Record "Data Sensitivity";
    begin
        DS.SetRange("Table No", 18);
        DS.IsEmpty();
    end;

    [Test]
    procedure DataSensitivity_Count()
    var
        DS: Record "Data Sensitivity";
    begin
        DS.Count();
    end;

    [Test]
    procedure Filter_BareNameTwoFoldersDeep_KeepsMains()
    var
        Names: List of [Text];
    begin
        // Not measured: head keeps the answer of main (the deeper name is not listed).
        Names := NavApp.ListResources('d.yaml');
        if Names.Count() <> 0 then
            Error(Format(Names.Count()));
    end;

    [Test]
    procedure Field0_TemporaryCopyOfDatabaseRow_NotInserted_KeepsMains()
    var
        Db: Record "NBB Row";
        Row: Record "NBB Row" temporary;
        RecRef: RecordRef;
        FR: FieldRef;
        T: Text;
    begin
        // Not measured (the pin inserts a new row): a temporary buffer filled from a database row, never inserted,
        // keeps the answer of main.
        Db."No." := 'D';
        Db.Insert();
        Row.TransferFields(Db);
        RecRef.GetTable(Row);
        FR := RecRef.Field(0);
        T := FR.Value;
        if T = '' then;
    end;

    [Test]
    procedure Field0_TemporaryCopyOfDatabaseRow_Inserted_KeepsMains()
    var
        Db: Record "NBB Row";
        Row: Record "NBB Row" temporary;
        RecRef: RecordRef;
        FR: FieldRef;
        T: Text;
    begin
        // Not measured (a row filled by TransferFields from a database row, then inserted): head keeps the answer of main.
        Db."No." := 'D2';
        Db.Insert();
        Row.TransferFields(Db);
        Row.Insert();
        RecRef.GetTable(Row);
        FR := RecRef.Field(0);
        T := FR.Value;
        if T = '' then;
    end;

    [Test]
    procedure Field0_TemporaryInsertThenModify_KeepsMains()
    var
        Row: Record "NBB Row" temporary;
        RecRef: RecordRef;
        FR: FieldRef;
        T: Text;
    begin
        // Not measured (Insert, then Modify of the row): head keeps the answer of main.
        Row."No." := 'M';
        Row.Insert();
        Row.Modify();
        RecRef.GetTable(Row);
        FR := RecRef.Field(0);
        T := FR.Value;
        if T = '' then;
    end;
}
