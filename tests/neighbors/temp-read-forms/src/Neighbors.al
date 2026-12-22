// Neighbors of issue 9286 (follow-up of the review of pull request 9301): the Rename form of a temporary record after the
// reads corpus pull request 1676 (BlobInsertUnloadedTempReads.al) measures; its second round measures the three
// reads the tests named Unmeasured_* cover (T1_FindEqualsKeyNotSet, T1_FindSetNoNext, T1_RecordRefFindSet). This
// change cites the cells and changes no answer, so every test gives the same answer on main and head. One test per
// codeunit. Invented names only.
table 50120 "TRF Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Body; Blob) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

codeunit 50121 "TRF Lib"
{
    procedure Seed(var T: Record "TRF Row" temporary)
    begin
        Add(T, 'A0', 'zero');
        Add(T, 'A1', 'mem');
        Add(T, 'A5', 'five');
    end;

    procedure Add(var T: Record "TRF Row" temporary; No: Code[20]; Txt: Text)
    var
        OutS: OutStream;
    begin
        T.Init();
        T."No." := No;
        T.Body.CreateOutStream(OutS);
        OutS.WriteText(Txt);
        T.Insert();
    end;

    procedure Show(var R: Record "TRF Row"): Text
    var
        InS: InStream;
        Txt: Text;
    begin
        R.Body.CreateInStream(InS);
        if R.Body.HasValue() then
            InS.ReadText(Txt);
        exit(StrSubstNo('%1 [%2]', R.Body.HasValue(), Txt));
    end;

    // The stored temporary row: HasValue before CalcFields, then HasValue and the text after it.
    procedure Stored(var T: Record "TRF Row" temporary; No: Code[20]): Text
    var
        Before: Boolean;
    begin
        if not T.Get(No) then
            exit('<no row>');
        Before := T.Body.HasValue();
        T.CalcFields(Body);
        exit(StrSubstNo('%1 %2', Before, Show(T)));
    end;

    // The T1 form: Rename, a new key, Insert; then the new row.
    procedure RenameInsert(var T: Record "TRF Row" temporary): Text
    begin
        Check(T);
        T.Rename('A2');
        T."No." := 'A3';
        T.Insert();
        exit(Stored(T, 'A3'));
    end;

    // R1d: Rename; then the renamed row.
    procedure RenameStored(var T: Record "TRF Row" temporary): Text
    begin
        Check(T);
        T.Rename('A2');
        exit(Stored(T, 'A2'));
    end;

    procedure Check(var T: Record "TRF Row" temporary)
    begin
        if T."No." <> 'A1' then
            Error('read %1', T."No.");
    end;

    procedure Expect(Seen: Text; Want: Text)
    begin
        if Seen <> Want then
            Error('seen %1, want %2', Seen, Want);
    end;
}

codeunit 50130 "TRF Case 01"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        L: Codeunit "TRF Lib";

    // the T1 form after Find('<') from A5 (BlobInsertUnloadedTempReads.al T1_FindLess).
    [Test]
    procedure T1_FindLess()
    var
        T: Record "TRF Row" temporary;
        RR: RecordRef;
        FR: FieldRef;
        Id: RecordId;
    begin
        L.Seed(T);
        T.Get('A5');
        T.Find('<');
        L.Expect(L.RenameInsert(T), 'Yes No []');
    end;
}

codeunit 50131 "TRF Case 02"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        L: Codeunit "TRF Lib";

    // the T1 form after Find('>') from A0 (T1_FindGreater).
    [Test]
    procedure T1_FindGreater()
    var
        T: Record "TRF Row" temporary;
        RR: RecordRef;
        FR: FieldRef;
        Id: RecordId;
    begin
        L.Seed(T);
        T.Get('A0');
        T.Find('>');
        L.Expect(L.RenameInsert(T), 'Yes No []');
    end;
}

codeunit 50132 "TRF Case 03"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        L: Codeunit "TRF Lib";

    // the T1 form after Get('A0') and Next without FindSet (T1_NextWithoutFindSet).
    [Test]
    procedure T1_NextWithoutFindSet()
    var
        T: Record "TRF Row" temporary;
        RR: RecordRef;
        FR: FieldRef;
        Id: RecordId;
    begin
        L.Seed(T);
        T.Get('A0');
        T.Next();
        L.Expect(L.RenameInsert(T), 'Yes No []');
    end;
}

codeunit 50133 "TRF Case 04"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        L: Codeunit "TRF Lib";

    // the T1 form after a RecordRef FindFirst on a field filter and SetTable (T1_RecordRefFindFirst).
    [Test]
    procedure T1_RecordRefFindFirst()
    var
        T: Record "TRF Row" temporary;
        RR: RecordRef;
        FR: FieldRef;
        Id: RecordId;
    begin
        L.Seed(T);
        RR.GetTable(T);
        FR := RR.Field(1);
        FR.SetRange('A1');
        RR.FindFirst();
        RR.SetTable(T);
        T.Reset();
        L.Expect(L.RenameInsert(T), 'Yes No []');
    end;
}

codeunit 50134 "TRF Case 05"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        L: Codeunit "TRF Lib";

    // the T1 form after a RecordRef Get of the row's RecordId and SetTable (T1_RecordRefGet).
    [Test]
    procedure T1_RecordRefGet()
    var
        T: Record "TRF Row" temporary;
        RR: RecordRef;
        FR: FieldRef;
        Id: RecordId;
    begin
        L.Seed(T);
        T.Get('A1');
        Id := T.RecordId();
        RR.GetTable(T);
        RR.Get(Id);
        RR.SetTable(T);
        L.Expect(L.RenameInsert(T), 'Yes No []');
    end;
}

codeunit 50135 "TRF Case 06"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        L: Codeunit "TRF Lib";

    // the renamed row after FindFirst (R1d_FindFirst).
    [Test]
    procedure R1d_FindFirst()
    var
        T: Record "TRF Row" temporary;
        RR: RecordRef;
        FR: FieldRef;
        Id: RecordId;
    begin
        L.Seed(T);
        T.SetRange("No.", 'A1');
        T.FindFirst();
        T.SetRange("No.");
        L.Expect(L.RenameStored(T), 'Yes No []');
    end;
}

codeunit 50136 "TRF Case 07"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        L: Codeunit "TRF Lib";

    // the renamed row after FindSet and Next (R1d_FindSetNext).
    [Test]
    procedure R1d_FindSetNext()
    var
        T: Record "TRF Row" temporary;
        RR: RecordRef;
        FR: FieldRef;
        Id: RecordId;
    begin
        L.Seed(T);
        T.FindSet();
        T.Next();
        L.Expect(L.RenameStored(T), 'Yes No []');
    end;
}

codeunit 50137 "TRF Case 08"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        L: Codeunit "TRF Lib";

    // the renamed row after FindLast on a filter (R1d_FindLast).
    [Test]
    procedure R1d_FindLast()
    var
        T: Record "TRF Row" temporary;
        RR: RecordRef;
        FR: FieldRef;
        Id: RecordId;
    begin
        L.Seed(T);
        T.SetRange("No.", 'A1');
        T.FindLast();
        T.SetRange("No.");
        L.Expect(L.RenameStored(T), 'Yes No []');
    end;
}

codeunit 50138 "TRF Case 09"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        L: Codeunit "TRF Lib";

    // Find('=') with the key not set (A1 read before), the T1 form (T1_FindEqualsKeyNotSet of round 2).
    [Test]
    procedure Unmeasured_FindEqualsWithoutKey()
    var
        T: Record "TRF Row" temporary;
        RR: RecordRef;
        FR: FieldRef;
        Id: RecordId;
    begin
        L.Seed(T);
        T.Get('A1');
        T.Find('=');
        L.Expect(L.RenameInsert(T), 'Yes No []');
    end;
}

codeunit 50139 "TRF Case 10"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        L: Codeunit "TRF Lib";

    // FindSet without Next on a filter, the T1 form (T1_FindSetNoNext of round 2).
    [Test]
    procedure Unmeasured_FindSetWithoutNext()
    var
        T: Record "TRF Row" temporary;
        RR: RecordRef;
        FR: FieldRef;
        Id: RecordId;
    begin
        L.Seed(T);
        T.SetRange("No.", 'A1');
        T.FindSet();
        T.SetRange("No.");
        L.Expect(L.RenameInsert(T), 'Yes No []');
    end;
}

codeunit 50140 "TRF Case 11"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        L: Codeunit "TRF Lib";

    // A RecordRef FindSet on a field filter and SetTable, the T1 form (T1_RecordRefFindSet of round 2).
    [Test]
    procedure Unmeasured_RecordRefFindSet()
    var
        T: Record "TRF Row" temporary;
        RR: RecordRef;
        FR: FieldRef;
        Id: RecordId;
    begin
        L.Seed(T);
        RR.GetTable(T);
        FR := RR.Field(1);
        FR.SetRange('A1');
        RR.FindSet();
        RR.SetTable(T);
        T.Reset();
        L.Expect(L.RenameInsert(T), 'Yes No []');
    end;
}
