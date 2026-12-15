// The shapes next to the corpus pins of the built-in batch of the corpus bump: FieldRef.Value of field 0 of a temporary row.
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
