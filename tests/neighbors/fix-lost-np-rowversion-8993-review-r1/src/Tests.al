// Review round 1 of al-runner PR 9787 (issue 8993). The renumber of an inserted row at a read send runs only in the pairs of
// corpus PR 1613 (merged, not pinned), RowVersionReReadShapes.al procedure Unbuffered, NoBuffer cells :889, :902, :915, :958,
// :971: Row inserted first into an emptied table, then one row of "R1 Other" inserted and modified (or read by Get), then the
// re-read. Each test here is a shape next to them that no cell measures, and keeps main's result: the read of the row's
// SystemRowVersion is refused, or the Insert buffer's write passes as on main.

table 89950 "R1 Row"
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

table 89951 "R1 Other"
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

table 89952 "R1 Trig"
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
    trigger OnDelete()
    begin
        Name := 'deleted';
    end;
}

table 89953 "R1 Third"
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

codeunit 89954 "R1 Tests"
{
    Subtype = Test;

    local procedure Clean()
    var
        Row: Record "R1 Row";
        Other: Record "R1 Other";
        Trig: Record "R1 Trig";
        Third: Record "R1 Third";
    begin
        Row.DeleteAll();
        Other.DeleteAll();
        Trig.DeleteAll();
        Third.DeleteAll();
        Commit();
    end;

    local procedure Raise(Send: Text)
    var
        Other: Record "R1 Other";
        RecRef: RecordRef;
    begin
        Other.Id := 1;
        Other.Insert();
        case Send of
            'modify':
                begin
                    Other.Name := 'x';
                    Other.Modify();
                end;
            'get':
                Other.Get(1);
            'findfirst':
                Other.FindFirst();
            'findset':
                Other.FindSet();
            'recref':
                begin
                    RecRef.Open(Database::"R1 Other");
                    RecRef.FindFirst();
                end;
        end;
    end;

    local procedure ReRow(Read: Text): BigInteger
    var
        Rd: Record "R1 Row";
    begin
        case Read of
            'get':
                Rd.Get(1);
            'findfirst':
                Rd.FindFirst();
            'findset':
                Rd.FindSet();
            'findminus':
                Rd.Find('-');
        end;
        exit(Rd.SystemRowVersion);
    end;

    local procedure AboveOther(V: BigInteger)
    var
        Other2: Record "R1 Other";
    begin
        Other2.Get(1);
        if V <= Other2.SystemRowVersion then
            Error('not above other');
    end;

    local procedure Shape(Send: Text; Read: Text)
    var
        Row: Record "R1 Row";
    begin
        Clean();
        Row.Id := 1;
        Row.Insert();
        Raise(Send);
        AboveOther(ReRow(Read));
    end;

    // A FindSet sends the row after the Modify raise.
    [Test]
    procedure FindSetSends()
    begin
        Shape('modify', 'findset');
    end;

    // A Find('-') sends the row after the Modify raise.
    [Test]
    procedure FindMinusSends()
    begin
        Shape('modify', 'findminus');
    end;

    // A FindFirst of the other table raises.
    [Test]
    procedure FindFirstRaise()
    begin
        Shape('findfirst', 'get');
    end;

    // A FindSet of the other table raises.
    [Test]
    procedure FindSetRaise()
    begin
        Shape('findset', 'get');
    end;

    // A RecordRef.FindFirst of the other table raises.
    [Test]
    procedure RecRefRaise()
    begin
        Shape('recref', 'get');
    end;

    // A FindFirst sends the row after the Get raise.
    [Test]
    procedure GetRaiseFindFirstSends()
    begin
        Shape('get', 'findfirst');
    end;

    // The row is inserted after the other table's row.
    [Test]
    procedure RowInsertedAfterOther()
    var
        Row: Record "R1 Row";
        Other: Record "R1 Other";
    begin
        Clean();
        Other.Id := 1;
        Other.Insert();
        Row.Id := 1;
        Row.Insert();
        Other.Name := 'x';
        Other.Modify();
        AboveOther(ReRow('get'));
    end;

    // Another Insert hands out a row version between the row's and the other row's.
    [Test]
    procedure ThirdInsertBetween()
    var
        Row: Record "R1 Row";
        Third: Record "R1 Third";
    begin
        Clean();
        Row.Id := 1;
        Row.Insert();
        Third.Id := 1;
        Third.Insert();
        Raise('modify');
        AboveOther(ReRow('get'));
    end;

    // The row's table holds a committed row.
    [Test]
    procedure RowTableHoldsCommittedRow()
    var
        Row: Record "R1 Row";
    begin
        Clean();
        Row.Id := 2;
        Row.Insert();
        Commit();
        Row.Id := 1;
        Row.Insert();
        Raise('modify');
        AboveOther(ReRow('get'));
    end;

    // The row's table held a committed row that the transaction deleted before the Insert.
    [Test]
    procedure RowTableRowDeletedBefore()
    var
        Row: Record "R1 Row";
    begin
        Clean();
        Row.Id := 2;
        Row.Insert();
        Commit();
        Row.Delete();
        Row.Id := 1;
        Row.Insert();
        Raise('modify');
        AboveOther(ReRow('get'));
    end;

    // The other table holds a committed row.
    [Test]
    procedure OtherTableHoldsCommittedRow()
    var
        Row: Record "R1 Row";
        Other: Record "R1 Other";
    begin
        Clean();
        Other.Id := 2;
        Other.Insert();
        Commit();
        Row.Id := 1;
        Row.Insert();
        Raise('modify');
        AboveOther(ReRow('get'));
    end;

    // The Insert buffer deletes with its OnDelete trigger after another buffer modified the renumbered row.
    [Test]
    procedure InsertBufferDeleteWithTriggerAfterOtherModify()
    var
        Row: Record "R1 Trig";
        Rd: Record "R1 Trig";
    begin
        Clean();
        Row.Id := 1;
        Row.Insert();
        Raise('modify');
        Rd.Get(1);
        Commit();
        Rd.Name := 'y';
        Rd.Modify();
        Row.Delete(true);
    end;

    // The Insert buffer modifies after another buffer modified the renumbered row.
    [Test]
    procedure InsertBufferModifyAfterOtherModify()
    var
        Row: Record "R1 Row";
        Rd: Record "R1 Row";
    begin
        Clean();
        Row.Id := 1;
        Row.Insert();
        Raise('modify');
        Rd.Get(1);
        Commit();
        Rd.Name := 'y';
        Rd.Modify();
        Row.Name := 'z';
        Row.Modify(true);
    end;

    // The Insert buffer deletes, no trigger, after another buffer modified the renumbered row.
    [Test]
    procedure InsertBufferDeleteAfterOtherModify()
    var
        Row: Record "R1 Row";
        Rd: Record "R1 Row";
    begin
        Clean();
        Row.Id := 1;
        Row.Insert();
        Raise('modify');
        Rd.Get(1);
        Commit();
        Rd.Name := 'y';
        Rd.Modify();
        Row.Delete();
    end;
}
