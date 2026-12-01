// Review round 4 of al-runner PR 9787 (issue 8993). The shapes the review of head 9c2e79ec1 probed, next to the cells that
// measure the value a send gives an inserted row (assumption restamped-row-version-at-send, corpus PR 1740, merged, not pinned; corpus PR 1613
// RowVersionReReadShapes.al): the read that sends the row (FindSet, Find('-'), FindLast, a RecordRef FindSet), the read of the
// other table that sends it first (FindFirst, FindSet, Get), the row inserted after the other table's row, a table that holds a
// committed row, and a Delete with an OnDelete trigger through the Insert buffer after the row was sent and modified.
// Each test asserts the order the at-send model gives: the row sent later is above the other table's row.

table 90001 "R4 Row"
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

table 90002 "R4 Other"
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

table 90003 "R4 Trig"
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

codeunit 90004 "R4 Lib"
{

    procedure Clean()
    var
        Row: Record "R4 Row";
        Other: Record "R4 Other";
        Trig: Record "R4 Trig";
    begin
        Row.DeleteAll();
        Other.DeleteAll();
        Trig.DeleteAll();
        Commit();
    end;

    procedure InsertRow(Id: Integer)
    var
        Row: Record "R4 Row";
    begin
        Row.Id := Id;
        Row.Insert();
    end;

    procedure InsertOther(Modify: Boolean)
    var
        Other: Record "R4 Other";
    begin
        Other.Id := 1;
        Other.Insert();
        if Modify then begin
            Other.Name := 'x';
            Other.Modify();
        end;
    end;

    procedure OtherVersion(): BigInteger
    var
        Other: Record "R4 Other";
    begin
        Other.Get(1);
        exit(Other.SystemRowVersion);
    end;

    procedure ExpectAbove(Value: BigInteger)
    var
        O: BigInteger;
    begin
        O := OtherVersion();
        if Value <= O then
            Error('row %1 not above other %2', Value, O);
    end;

}

codeunit 90005 "R4 C90005"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure FindSetSends()
    var
        Lib: Codeunit "R4 Lib";
        Rd: Record "R4 Row";
    begin
        Lib.Clean();
        Lib.InsertRow(1);
        Lib.InsertOther(true);
        Rd.FindSet();
        Lib.ExpectAbove(Rd.SystemRowVersion);
    end;
}

codeunit 90006 "R4 C90006"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure FindMinusSends()
    var
        Lib: Codeunit "R4 Lib";
        Rd: Record "R4 Row";
    begin
        Lib.Clean();
        Lib.InsertRow(1);
        Lib.InsertOther(true);
        Rd.Find('-');
        Lib.ExpectAbove(Rd.SystemRowVersion);
    end;
}

codeunit 90007 "R4 C90007"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure FindLastSends()
    var
        Lib: Codeunit "R4 Lib";
        Rd: Record "R4 Row";
    begin
        Lib.Clean();
        Lib.InsertRow(1);
        Lib.InsertOther(true);
        Rd.FindLast();
        Lib.ExpectAbove(Rd.SystemRowVersion);
    end;
}

codeunit 90008 "R4 C90008"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure RecRefFindSetSends()
    var
        Lib: Codeunit "R4 Lib";
        Row: Record "R4 Row";
        RecRef: RecordRef;
        V: BigInteger;
    begin
        Lib.Clean();
        Lib.InsertRow(1);
        Lib.InsertOther(true);
        RecRef.Open(Database::"R4 Row");
        RecRef.FindSet();
        V := RecRef.Field(Row.FieldNo(SystemRowVersion)).Value;
        Lib.ExpectAbove(V);
    end;
}

codeunit 90009 "R4 C90009"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure FindFirstRaise()
    var
        Lib: Codeunit "R4 Lib";
        Other: Record "R4 Other";
        Rd: Record "R4 Row";
    begin
        Lib.Clean();
        Lib.InsertRow(1);
        Lib.InsertOther(false);
        Other.FindFirst();
        Rd.Get(1);
        Lib.ExpectAbove(Rd.SystemRowVersion);
    end;
}

codeunit 90010 "R4 C90010"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure FindSetRaise()
    var
        Lib: Codeunit "R4 Lib";
        Other: Record "R4 Other";
        Rd: Record "R4 Row";
    begin
        Lib.Clean();
        Lib.InsertRow(1);
        Lib.InsertOther(false);
        Other.FindSet();
        Rd.Get(1);
        Lib.ExpectAbove(Rd.SystemRowVersion);
    end;
}

codeunit 90011 "R4 C90011"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure GetRaiseFindFirstSends()
    var
        Lib: Codeunit "R4 Lib";
        Other: Record "R4 Other";
        Rd: Record "R4 Row";
    begin
        Lib.Clean();
        Lib.InsertRow(1);
        Lib.InsertOther(false);
        Other.Get(1);
        Rd.FindFirst();
        Lib.ExpectAbove(Rd.SystemRowVersion);
    end;
}

codeunit 90012 "R4 C90012"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure RowInsertedAfterOther()
    var
        Lib: Codeunit "R4 Lib";
        Other: Record "R4 Other";
        Rd: Record "R4 Row";
    begin
        Lib.Clean();
        Other.Id := 1;
        Other.Insert();
        Lib.InsertRow(1);
        Other.Name := 'x';
        Other.Modify();
        Rd.Get(1);
        Lib.ExpectAbove(Rd.SystemRowVersion);
    end;
}

codeunit 90013 "R4 C90013"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure RowTableHoldsCommittedRow()
    var
        Lib: Codeunit "R4 Lib";
        Rd: Record "R4 Row";
        Old: Record "R4 Row";
    begin
        Lib.Clean();
        Lib.InsertRow(9);
        Commit();
        Lib.InsertRow(1);
        Lib.InsertOther(true);
        Rd.Get(1);
        Lib.ExpectAbove(Rd.SystemRowVersion);
        Old.Get(9);
        if Old.SystemRowVersion >= Rd.SystemRowVersion then
            Error('committed row %1 not below %2', Old.SystemRowVersion, Rd.SystemRowVersion);
    end;
}

codeunit 90014 "R4 C90014"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure InsertBufferDeleteWithTriggerAfterOtherModify()
    var
        Lib: Codeunit "R4 Lib";
        Trig: Record "R4 Trig";
        Rd: Record "R4 Trig";
    begin
        Lib.Clean();
        Trig.Id := 1;
        Trig.Insert();
        Lib.InsertOther(true);
        Rd.Get(1);
        Commit();
        Rd.Name := 'changed';
        Rd.Modify();
        Trig.Delete(true);
        if Rd.Get(1) then
            Error('row still there');
    end;
}

codeunit 90015 "R4 C90015"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure FindLastAfterShownOtherValue()
    var
        Lib: Codeunit "R4 Lib";
        Row: Record "R4 Row";
        Other: Record "R4 Other";
        Rd: Record "R4 Row";
        V: BigInteger;
    begin
        Lib.Clean();
        Lib.InsertRow(1);
        Lib.InsertOther(false);
        Other.Get(1);
        V := Other.SystemRowVersion;
        Lib.InsertRow(2);
        Rd.FindLast();
        if Rd.SystemRowVersion <= V then
            Error('row %1 not above other %2', Rd.SystemRowVersion, V);
        if Lib.OtherVersion() <> V then
            Error('other %1 read again as %2', V, Lib.OtherVersion());
    end;
}

codeunit 90016 "R4 C90016"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure FindLastAfterShownRestampedRow()
    var
        Lib: Codeunit "R4 Lib";
        Other: Record "R4 Other";
        Rd: Record "R4 Row";
        V: BigInteger;
    begin
        Lib.Clean();
        Lib.InsertRow(1);
        Lib.InsertOther(false);
        Other.Get(1);
        Rd.Get(1);
        V := Rd.SystemRowVersion;
        Lib.InsertRow(2);
        Rd.FindLast();
        if Rd.SystemRowVersion <= V then
            Error('row 2 %1 not above row 1 %2', Rd.SystemRowVersion, V);
    end;
}
