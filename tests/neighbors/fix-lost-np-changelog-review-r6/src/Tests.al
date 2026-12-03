// The shapes of review round 6 of al-runner PR 9797 (al-runner issue 9699): the gate of the appended key ran after an early
// return, so a user-name FieldRef (and the RecordRef methods Open, Close, GetTable, Copy, Get(RecordId)) on the buffer that holds
// the mark never reached it. The gate now runs first. One codeunit each (a refusal while a test runs marks the later tests of
// its codeunit).
table 61931 "NC R6 Own"
{
    fields { field(1; K; Code[20]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

codeunit 61920 "NC R6 UserName CalcField"
{
    Subtype = Test;

    [Test]
    procedure MarkedBuffer_UserNameCalcField()
    var
        L: Record "NC Log";
        R: RecordRef;
        F: FieldRef;
    begin
        L.Insert();
        R.GetTable(L);
        F := R.Field(2000000006);
        F.CalcField();
        if Format(F.Value()) = '' then
            Error('blank');
    end;
}

codeunit 61921 "NC R6 UserName Unmarked"
{
    Subtype = Test;

    [Test]
    procedure UnmarkedBuffer_UserNameCalcField()
    var
        K: Record "NC R6 Own";
        R: RecordRef;
        F: FieldRef;
    begin
        K.K := 'A';
        K.Insert();
        R.GetTable(K);
        F := R.Field(2000000006);
        F.CalcField();
        if Format(F.Value()) = '' then
            Error('blank');
    end;
}

codeunit 61922 "NC R6 UserName Members"
{
    Subtype = Test;

    [Test]
    procedure MarkedBuffer_UserNameMembersThatReadNoField()
    var
        L: Record "NC Log";
        R: RecordRef;
        F: FieldRef;
    begin
        L.Insert();
        R.GetTable(L);
        F := R.Field(2000000006);
        if F.Number() <> 2000000006 then
            Error('number');
        if F.Name() = '' then
            Error('name');
        if F.Length() <> 80 then
            Error('length');
    end;
}

codeunit 61923 "NC R6 UserName GetFilter"
{
    Subtype = Test;

    [Test]
    procedure MarkedBuffer_UserNameGetFilter()
    var
        L: Record "NC Log";
        R: RecordRef;
        F: FieldRef;
    begin
        L.Insert();
        R.GetTable(L);
        F := R.Field(2000000006);
        if F.GetFilter() <> '' then
            Error('filter');
    end;
}

codeunit 61924 "NC R6 RecordRef Close"
{
    Subtype = Test;

    [Test]
    procedure MarkedBuffer_RecordRefClose()
    var
        L: Record "NC Log";
        R: RecordRef;
    begin
        L.Insert();
        R.GetTable(L);
        R.Close();
    end;
}

codeunit 61925 "NC R6 RecordRef Open"
{
    Subtype = Test;

    [Test]
    procedure MarkedBuffer_RecordRefOpenOnAnOpenRef()
    var
        L: Record "NC Log";
        R: RecordRef;
    begin
        L.Insert();
        R.GetTable(L);
        asserterror R.Open(Database::"NC Keyed");
        if StrPos(GetLastErrorText(), 'already open') = 0 then
            Error('text');
    end;
}

codeunit 61926 "NC R6 RecordRef GetTable"
{
    Subtype = Test;

    [Test]
    procedure MarkedBuffer_RecordRefGetTableOver()
    var
        L: Record "NC Log";
        K: Record "NC Keyed";
        R: RecordRef;
    begin
        L.Insert();
        R.GetTable(L);
        R.GetTable(K);
        if R.Number() <> Database::"NC Keyed" then
            Error('number');
    end;
}

codeunit 61927 "NC R6 RecordRef Copy"
{
    Subtype = Test;

    [Test]
    procedure MarkedBuffer_RecordRefCopyOver()
    var
        L: Record "NC Log";
        R: RecordRef;
        S: RecordRef;
    begin
        L.Insert();
        R.GetTable(L);
        S.Open(Database::"NC Log");
        R.Copy(S);
    end;
}

codeunit 61928 "NC R6 RecordRef Get RecordId"
{
    Subtype = Test;

    [Test]
    procedure MarkedBuffer_RecordRefGetByRecordId()
    var
        L: Record "NC Log";
        K: Record "NC R6 Own";
        R: RecordRef;
        Id: RecordId;
    begin
        // The id is of a row of "NC R6 Own", a table no login wrote: only the gate of R.Get on the marked ref refuses.
        K.K := 'G';
        K.Insert();
        Id := K.RecordId();
        L.Insert();
        R.GetTable(L);
        if not R.Get(Id) then
            Error('get');
    end;
}

codeunit 61929 "NC R6 KeyRef"
{
    Subtype = Test;

    [Test]
    procedure MarkedBuffer_KeyRefMembersThatReadNoField()
    var
        L: Record "NC Log";
        R: RecordRef;
        K: KeyRef;
        F: FieldRef;
    begin
        L.Insert();
        R.GetTable(L);
        K := R.KeyIndex(1);
        if K.FieldCount() <> 1 then
            Error('count');
        F := K.FieldIndex(1);
        if F.Number() <> 1 then
            Error('number');
        if K.Record().Number() <> Database::"NC Log" then
            Error('record');
    end;
}

codeunit 61930 "NC R6 KeyFieldRef Value"
{
    Subtype = Test;

    [Test]
    procedure MarkedBuffer_KeyFieldRefValue()
    var
        L: Record "NC Log";
        R: RecordRef;
        K: KeyRef;
        F: FieldRef;
    begin
        L.Insert();
        R.GetTable(L);
        K := R.KeyIndex(1);
        F := K.FieldIndex(1);
        if Format(F.Value()) = '' then
            Error('blank');
    end;
}
