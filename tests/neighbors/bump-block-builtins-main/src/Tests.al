// Shapes the built-in batch of the corpus bump does not measure: head answers as main does (no difference, no entry). Cells: corpus issue 2230.
table 63210 "NBM Row"
{
    fields { field(1; "No."; Code[20]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}

codeunit 63210 "NBM Tests"
{
    Subtype = Test;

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
        Db: Record "NBM Row";
        Row: Record "NBM Row" temporary;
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
        Db: Record "NBM Row";
        Row: Record "NBM Row" temporary;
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
        Row: Record "NBM Row" temporary;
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
