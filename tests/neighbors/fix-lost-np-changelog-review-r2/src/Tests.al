// The shapes of review round 2 of al-runner PR 9797 (al-runner issue 9699): after an append to a table the partner login
// wrote, the appended key is read by a key-level reader (a second Insert, RecordId, Mark, SetRecFilter). One codeunit each.
table 61840 "NC Hold"
{
    fields
    {
        field(1; K; Integer) { }
        field(2; Rid; RecordId) { }
    }
    keys { key(PK; K) { Clustered = true; } }
}

// The fields of "NC Log" under the same names, for TransferFields.
table 61841 "NC Hold Log"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Note; Text[30]) { }
    }
    keys { key(PK; "Entry No.") { Clustered = true; } }
}

codeunit 61842 "NC R2 Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    begin
    end;
}

codeunit 61843 "NC R2 Insert Again"
{
    Subtype = Test;

    [Test]
    procedure AppendsThenInsertsAgain()
    var
        L: Record "NC Log";
    begin
        L.Insert();
        L.Insert();
    end;
}

codeunit 61844 "NC R2 Init Insert Again"
{
    Subtype = Test;

    [Test]
    procedure AppendsThenInitsAndInsertsAgain()
    var
        L: Record "NC Log";
    begin
        L.Insert();
        L.Init();
        L.Note := 'second';
        L.Insert();
    end;
}

codeunit 61845 "NC R2 AssertError Insert"
{
    Subtype = Test;

    [Test]
    procedure AppendsThenAssertErrorsTheSecondInsert()
    var
        L: Record "NC Log";
    begin
        L.Insert();
        L.Init();
        asserterror L.Insert();
    end;
}

codeunit 61846 "NC R2 Insert A Copy"
{
    Subtype = Test;

    [Test]
    procedure AppendsThenInsertsACopy()
    var
        L: Record "NC Log";
        L2: Record "NC Log";
    begin
        L.Insert();
        L2 := L;
        if not L2.Insert() then
            Error('dup');
    end;
}

codeunit 61847 "NC R2 RecordId Compare"
{
    Subtype = Test;

    [Test]
    procedure AppendsTwiceThenComparesRecordIds()
    var
        L: Record "NC Log";
        R: RecordId;
    begin
        L.Insert();
        R := L.RecordId();
        L."Entry No." := 0;
        L.Insert();
        if R = L.RecordId() then
            Error('equal');
    end;
}

codeunit 61848 "NC R2 Mark"
{
    Subtype = Test;

    [Test]
    procedure AppendsTwiceThenReadsTheMark()
    var
        L: Record "NC Log";
    begin
        L.Insert();
        L.Mark(true);
        L."Entry No." := 0;
        L.Insert();
        if L.Mark() then
            Error('marked');
    end;
}

codeunit 61849 "NC R2 RecordId List"
{
    Subtype = Test;

    [Test]
    procedure AppendsTwiceThenListContainsRecordId()
    var
        L: Record "NC Log";
        Lst: List of [RecordId];
    begin
        L.Insert();
        Lst.Add(L.RecordId());
        L."Entry No." := 0;
        L.Insert();
        if Lst.Contains(L.RecordId()) then
            Error('contains');
    end;
}

codeunit 61850 "NC R2 RecordId Dictionary"
{
    Subtype = Test;

    [Test]
    procedure AppendsTwiceThenDictionaryRecordIds()
    var
        L: Record "NC Log";
        D: Dictionary of [RecordId, Integer];
    begin
        L.Insert();
        D.Add(L.RecordId(), 1);
        L."Entry No." := 0;
        L.Insert();
        D.Add(L.RecordId(), 2);
        if D.Count() <> 2 then
            Error('count %1', D.Count());
    end;
}

codeunit 61851 "NC R2 RecordId Filter"
{
    Subtype = Test;

    [Test]
    procedure AppendsThenFiltersARecordIdField()
    var
        L: Record "NC Log";
        C: Record "NC Hold";
    begin
        L.Insert();
        C.K := 1;
        C.Rid := L.RecordId();
        C.Insert();
        L."Entry No." := 0;
        L.Insert();
        C.SetRange(Rid, L.RecordId());
        if C.Count() <> 0 then
            Error('rows %1', C.Count());
    end;
}

codeunit 61852 "NC R2 Copy RecFilter"
{
    Subtype = Test;

    [Test]
    procedure AppendsThenCopiesTheRecFilter()
    var
        L: Record "NC Log";
        C: Record "NC Hold";
        I: Integer;
    begin
        for I := 1 to 10 do begin
            C.K := I;
            C.Insert();
        end;
        L.Insert();
        L.SetRecFilter();
        L.CopyFilter("Entry No.", C.K);
        Error('%1', C.Count());
    end;
}

codeunit 61853 "NC R2 RecordRef RecordId"
{
    Subtype = Test;

    [Test]
    procedure AppendsThenGetsTheRecordIdByRecordRef()
    var
        R: RecordRef;
        Rid: RecordId;
    begin
        R.Open(Database::"NC Log");
        R.Insert();
        Rid := R.RecordId();
    end;
}

codeunit 61854 "NC R2 Metadata"
{
    Subtype = Test;

    [Test]
    procedure AppendsThenReadsTheTableName()
    var
        L: Record "NC Log";
    begin
        L.Insert();
        if L.IsTemporary() or (L.TableName() = '') then
            Error('metadata');
    end;
}

codeunit 61855 "NC R2 TransferFields"
{
    Subtype = Test;

    [Test]
    procedure AppendsThenTransfersTheFields()
    var
        L: Record "NC Log";
        C: Record "NC Hold Log";
    begin
        L.Insert();
        C.TransferFields(L);
        C.Insert();
    end;
}
