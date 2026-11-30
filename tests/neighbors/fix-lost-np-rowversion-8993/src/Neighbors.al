// Neighbors of the read that sends a row the open transaction inserted (al-runner issue 8993): corpus PR 1613 (merged, not
// pinned), session-system/row-version-writes/RowVersionReReadShapes.al, procedure Unbuffered and its NoBuffer cells :889, :902,
// :915, :958 and :971. A row of "NB8993 Row" is inserted, then one row of "NB8993 Other" is inserted and modified (or read by
// Get), then a re-read sends row 1. The tests named after a NoBuffer cell hold its measured relations: the re-read is above 0,
// above the other table's row and below a row inserted later. Every other test is a shape next to them that no cell measures.

table 89930 "NB8993 Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[30]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

table 89931 "NB8993 Other"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[30]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

table 89932 "NB8993 Stamped"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[30]) { }
        field(3; Stamp; BigInteger) { SQLTimestamp = true; }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

table 89933 "NB8993 Third"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

codeunit 89934 "NB8993 Steps"
{
    procedure Rel(Value: BigInteger; Other: BigInteger): Text
    begin
        if Value = Other then
            exit('same');
        if Value > Other then
            exit('greater');
        exit('less');
    end;

    procedure Clean()
    var
        Row: Record "NB8993 Row";
        Other: Record "NB8993 Other";
        Stamped: Record "NB8993 Stamped";
        Third: Record "NB8993 Third";
    begin
        Row.DeleteAll();
        Other.DeleteAll();
        Stamped.DeleteAll();
        Third.DeleteAll();
        Commit();
    end;

    procedure InsertOther(var Other: Record "NB8993 Other"; Send: Text)
    begin
        Other.Id := 1;
        Other.Insert();
        case Send of
            'modify':
                begin
                    Other.Name := 'changed';
                    Other.Modify();
                end;
            'modify2':
                begin
                    Other.Name := 'changed';
                    Other.Modify();
                    Other.Name := 'again';
                    Other.Modify();
                end;
            'get':
                Other.Get(1);
        end;
    end;

    procedure ReRead(Read: Text): BigInteger
    var
        Row: Record "NB8993 Row";
        RecRef: RecordRef;
    begin
        case Read of
            'get':
                Row.Get(1);
            'getonly':
                begin
                    Row.Get(1);
                    exit(0);
                end;
            'findfirst':
                Row.FindFirst();
            'findlast':
                Row.FindLast();
            'filtered':
                begin
                    Row.SetRange(Id, 1);
                    Row.FindFirst();
                end;
            'recref':
                begin
                    RecRef.Open(Database::"NB8993 Row");
                    RecRef.FindFirst();
                    exit(RecRef.Field(0).Value);
                end;
        end;
        exit(Row.SystemRowVersion);
    end;

    // The 1613 Unbuffered steps: insert row 1, the other table's send, the re-read, then the other row and a later row.
    procedure Check(Send: Text; Read: Text)
    var
        Row: Record "NB8993 Row";
        Later: Record "NB8993 Row";
        Other: Record "NB8993 Other";
        Other2: Record "NB8993 Other";
        Value: BigInteger;
    begin
        Clean();
        Row.Id := 1;
        Row.Insert();
        InsertOther(Other, Send);
        Value := ReRead(Read);
        Other2.Get(1);
        Later.Id := 2;
        Later.Insert();
        Later.Get(2);
        Expect(Value, Other2.SystemRowVersion, Later.SystemRowVersion);
    end;

    procedure Expect(Value: BigInteger; OtherVersion: BigInteger; LaterVersion: BigInteger)
    begin
        if Rel(Value, 0) <> 'greater' then
            Error('read/0 %1', Rel(Value, 0));
        if Rel(Value, OtherVersion) <> 'greater' then
            Error('read/other %1', Rel(Value, OtherVersion));
        if Rel(Value, LaterVersion) <> 'less' then
            Error('read/later %1', Rel(Value, LaterVersion));
    end;
}
