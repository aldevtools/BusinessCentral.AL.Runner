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

    // Pinned: corpus tests/al-language/record/temporary/TempRowVersionCopies.al:1085-1094 (TestField_Fresh), the text names `timestamp`.
    [Test]
    procedure TestField_TemporaryRowVersion_NamesTimestamp()
    var
        Row: Record "NBB Row" temporary;
    begin
        Row."No." := 'T';
        Row.Insert();
        asserterror Row.TestField(SystemRowVersion);
        if GetLastErrorText() <> 'timestamp must have a value in NBB Row: No.=T. It cannot be zero or empty.' then
            Error(GetLastErrorText());
        ClearLastError();
        asserterror Row.TestField(SystemRowVersion, 7);
        if GetLastErrorText() <> 'timestamp must be equal to ''7''  in NBB Row: No.=T. Current value is ''0''.' then
            Error(GetLastErrorText());
    end;

    // Assumed (corpus PR 2297, Persistent_ControlErrors): the same names on a persistent record.
    [Test]
    procedure TestField_PersistentRowVersion_NamesTimestamp()
    var
        Row: Record "NBB Row";
    begin
        Row."No." := 'P';
        asserterror Row.TestField(SystemRowVersion);
        if GetLastErrorText() <> 'timestamp must have a value in NBB Row: No.=P. It cannot be zero or empty.' then
            Error(GetLastErrorText());
    end;

    // Neighbor: another field of the same record keeps its own name.
    [Test]
    procedure TestField_OtherField_KeepsName()
    var
        Row: Record "NBB Row" temporary;
    begin
        Row."No." := 'T';
        Row.Insert();
        asserterror Row.TestField(Name);
        if GetLastErrorText() <> 'Name must have a value in NBB Row: No.=T. It cannot be zero or empty.' then
            Error(GetLastErrorText());
    end;

    // Neighbor: an SQLTimestamp field keeps its own name.
    [Test]
    procedure TestField_SqlTimestampField_KeepsName()
    var
        Row: Record "NBB Stamped Row" temporary;
    begin
        Row."No." := 'T';
        Row.Insert();
        asserterror Row.TestField(Stamp, 7);
        if StrPos(GetLastErrorText(), 'Stamp must be equal to') <> 1 then
            Error(GetLastErrorText());
    end;
}
