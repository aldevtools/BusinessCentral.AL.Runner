// Review round 1 of the xRec model (orchestrator, 2026-12-03).
// (a) The table's own OnInsert/OnDelete reading xRec of an Insert(true)/Delete(true): main flagged it (xrec-insert-delete-call,
//     part (2), corpus PR 1611 not pinned) on a table with exactly one table extension that declares OnBeforeInsert/OnBeforeDelete
//     and a caller's record with the view facts that probe holds. Head keeps that flag (xrec-one-per-operation) for exactly those
//     shapes; every other placement and view keeps main's unflagged answer.
// (b) RecordRef.Delete and the rows of RecordRef.DeleteAll keep main's refusing xRec in a table extension's delete triggers.
table 55960 "XRR One"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Value; Integer) { }
    }
    keys { key(PK; "No.") { Clustered = true; } key(ByValue; Value) { } }

    trigger OnInsert()
    var
        Log: Codeunit "XRR Log";
    begin
        if Log.Mode() = 'own' then
            Log.Add('T.I x=' + Format(xRec.Value));
    end;

    trigger OnDelete()
    var
        Log: Codeunit "XRR Log";
    begin
        if Log.Mode() = 'own' then
            Log.Add('T.D x=' + Format(xRec.Value));
    end;
}

tableextension 55961 "XRR One Ext" extends "XRR One"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "XRR Log";
    begin
        Log.Add('E.BI');
    end;

    trigger OnBeforeDelete()
    var
        Log: Codeunit "XRR Log";
    begin
        Log.Add('E.BD');
        if Log.Mode() = 'ext' then
            Log.Add('E.BD x=' + Format(xRec.Value));
    end;
}

// One extension that declares no OnBeforeInsert or OnBeforeDelete.
table 55962 "XRR After"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Value; Integer) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }

    trigger OnInsert()
    var
        Log: Codeunit "XRR Log";
    begin
        Log.Add('T.I x=' + Format(xRec.Value));
    end;

    trigger OnDelete()
    var
        Log: Codeunit "XRR Log";
    begin
        Log.Add('T.D x=' + Format(xRec.Value));
    end;
}

tableextension 55963 "XRR After Ext" extends "XRR After"
{
    trigger OnAfterInsert()
    var
        Log: Codeunit "XRR Log";
    begin
        Log.Add('E.AI');
    end;

    trigger OnAfterDelete()
    var
        Log: Codeunit "XRR Log";
    begin
        Log.Add('E.AD');
    end;
}

// Two extensions, each declaring OnBeforeInsert and OnBeforeDelete.
table 55964 "XRR Two"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Value; Integer) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }

    trigger OnInsert()
    var
        Log: Codeunit "XRR Log";
    begin
        Log.Add('T.I x=' + Format(xRec.Value));
    end;

    trigger OnDelete()
    var
        Log: Codeunit "XRR Log";
    begin
        Log.Add('T.D x=' + Format(xRec.Value));
    end;
}

tableextension 55965 "XRR Two Ext A" extends "XRR Two"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "XRR Log";
    begin
        Log.Add('A.BI');
    end;

    trigger OnBeforeDelete()
    var
        Log: Codeunit "XRR Log";
    begin
        Log.Add('A.BD');
    end;
}

tableextension 55966 "XRR Two Ext B" extends "XRR Two"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "XRR Log";
    begin
        Log.Add('B.BI');
    end;

    trigger OnBeforeDelete()
    var
        Log: Codeunit "XRR Log";
    begin
        Log.Add('B.BD');
    end;
}

codeunit 55967 "XRR Log"
{
    SingleInstance = true;

    var
        Lines: Text;
        CurMode: Text;

    procedure Reset(NewMode: Text)
    begin
        Lines := '';
        CurMode := NewMode;
    end;

    procedure Mode(): Text
    begin
        exit(CurMode);
    end;

    procedure Add(Line: Text)
    begin
        Lines += Line + ';';
    end;

    procedure Get(): Text
    begin
        exit(Lines);
    end;
}

// Each test ends in an error that carries the log, so the outcome compares the values each site read.
codeunit 55968 "XRR Tests"
{
    Subtype = Test;

    local procedure SeedOne(var R: Record "XRR One")
    var
        Log: Codeunit "XRR Log";
    begin
        Log.Reset('');
        R.DeleteAll(false);
        R."No." := 'A';
        R.Value := 10;
        R.Insert(false);
        R."No." := 'B';
        R.Value := 20;
        R.Insert(false);
        R.Get('A');
    end;

    [Test]
    procedure OneExt_OwnOnInsert_ReadsXRec()
    var
        R: Record "XRR One";
        Log: Codeunit "XRR Log";
    begin
        SeedOne(R);
        Log.Reset('own');
        R."No." := 'C';
        R.Value := 30;
        R.Insert(true);
        Error('log %1', Log.Get());
    end;

    [Test]
    procedure OneExt_OwnOnDelete_ReadsXRec()
    var
        R: Record "XRR One";
        Log: Codeunit "XRR Log";
    begin
        SeedOne(R);
        Log.Reset('own');
        R.Value := 11;
        R.Delete(true);
        Error('log %1', Log.Get());
    end;

    [Test]
    procedure OneExt_OwnOnInsert_Filtered_KeepsMain()
    var
        R: Record "XRR One";
        Log: Codeunit "XRR Log";
    begin
        SeedOne(R);
        R.SetRange(Value, 0, 100);
        Log.Reset('own');
        R."No." := 'C';
        R.Value := 30;
        R.Insert(true);
        Error('log %1', Log.Get());
    end;

    [Test]
    procedure OneExt_OwnOnInsert_OtherKey_KeepsMain()
    var
        R: Record "XRR One";
        Log: Codeunit "XRR Log";
    begin
        SeedOne(R);
        R.SetCurrentKey(Value);
        Log.Reset('own');
        R."No." := 'C';
        R.Value := 30;
        R.Insert(true);
        Error('log %1', Log.Get());
    end;

    [Test]
    procedure OneExt_OwnOnInsert_Temporary_KeepsMain()
    var
        R: Record "XRR One" temporary;
        Log: Codeunit "XRR Log";
    begin
        Log.Reset('own');
        R."No." := 'C';
        R.Value := 30;
        R.Insert(true);
        Error('log %1', Log.Get());
    end;

    [Test]
    procedure OneExt_OwnOnDelete_NotOnRow_KeepsMain()
    var
        R: Record "XRR One";
        Log: Codeunit "XRR Log";
    begin
        SeedOne(R);
        Clear(R);
        R."No." := 'B';
        Log.Reset('own');
        R.Delete(true);
        Error('log %1', Log.Get());
    end;

    [Test]
    procedure OneExt_OwnOnInsert_InsertFalse_KeepsMain()
    var
        R: Record "XRR One";
        Log: Codeunit "XRR Log";
    begin
        SeedOne(R);
        Log.Reset('own');
        R."No." := 'C';
        R.Insert(false);
        Error('log %1', Log.Get());
    end;

    [Test]
    procedure AfterExtOnly_OwnOnInsert_KeepsMain()
    var
        R: Record "XRR After";
        Log: Codeunit "XRR Log";
    begin
        Log.Reset('');
        R.DeleteAll(false);
        R."No." := 'C';
        R.Value := 30;
        R.Insert(true);
        Error('log %1', Log.Get());
    end;

    [Test]
    procedure AfterExtOnly_OwnOnDelete_KeepsMain()
    var
        R: Record "XRR After";
        Log: Codeunit "XRR Log";
    begin
        Log.Reset('');
        R.DeleteAll(false);
        R."No." := 'C';
        R.Value := 30;
        R.Insert(false);
        R.Value := 31;
        R.Delete(true);
        Error('log %1', Log.Get());
    end;

    [Test]
    procedure TwoExts_OwnOnInsert_KeepsMain()
    var
        R: Record "XRR Two";
        Log: Codeunit "XRR Log";
    begin
        Log.Reset('');
        R.DeleteAll(false);
        R."No." := 'C';
        R.Value := 30;
        R.Insert(true);
        Error('log %1', Log.Get());
    end;

    [Test]
    procedure TwoExts_OwnOnDelete_KeepsMain()
    var
        R: Record "XRR Two";
        Log: Codeunit "XRR Log";
    begin
        Log.Reset('');
        R.DeleteAll(false);
        R."No." := 'C';
        R.Value := 30;
        R.Insert(false);
        R.Value := 31;
        R.Delete(true);
        Error('log %1', Log.Get());
    end;

    [Test]
    procedure RecordDelete_ExtBeforeDelete_ReadsXRec()
    var
        R: Record "XRR One";
        Log: Codeunit "XRR Log";
    begin
        SeedOne(R);
        Log.Reset('ext');
        R.Delete(true);
        Error('log %1', Log.Get());
    end;

    [Test]
    procedure RecordDeleteAll_ExtBeforeDelete_ReadsXRec()
    var
        R: Record "XRR One";
        Log: Codeunit "XRR Log";
    begin
        SeedOne(R);
        Log.Reset('ext');
        R.DeleteAll(true);
        Error('log %1', Log.Get());
    end;

    [Test]
    procedure RecRefDelete_ExtBeforeDelete_ReadsXRec_KeepsMain()
    var
        R: Record "XRR One";
        RR: RecordRef;
        Log: Codeunit "XRR Log";
    begin
        SeedOne(R);
        RR.GetTable(R);
        Log.Reset('ext');
        RR.Delete(true);
        Error('log %1', Log.Get());
    end;

    [Test]
    procedure RecRefDeleteAll_ExtBeforeDelete_ReadsXRec_KeepsMain()
    var
        R: Record "XRR One";
        RR: RecordRef;
        Log: Codeunit "XRR Log";
    begin
        SeedOne(R);
        RR.Open(Database::"XRR One");
        Log.Reset('ext');
        RR.DeleteAll(true);
        Error('log %1', Log.Get());
    end;
}
