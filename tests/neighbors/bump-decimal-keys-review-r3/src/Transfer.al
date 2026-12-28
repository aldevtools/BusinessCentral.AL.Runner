// DataTransfer runs in install code only, so this app has its own folder: the marks of its install code do not reach the other neighbor tests.
// The source row is written with 0.0000000000123456789199999999 (28 decimals); the column holds 0.00000000001234567891.
table 97990 "NB DKY Transfer Source"
{
    fields { field(1; Id; Integer) { } field(2; Amt; Decimal) { } field(3; Sec; Decimal) { } }
    keys { key(PK; Id) { } key(Plain; Sec) { } }
}
table 97991 "NB DKY Transfer Target"
{
    fields { field(1; Tag; Code[10]) { } field(2; Id; Integer) { } }
    keys { key(PK; Tag, Id) { } }
}
codeunit 97992 "NB DKY Transfer Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var S: Record "NB DKY Transfer Source";
    begin
        S.Id := 1; S.Amt := 0.0000000000123456789199999999; S.Insert();
        CopyFiltered('HELD', 0.00000000001234567891);
        CopyFiltered('OTHER', 0.00000000001234567892);
        CopyPlainKeyFiltered();
    end;

    local procedure CopyPlainKeyFiltered()
    var S: Record "NB DKY Transfer Source"; T: Record "NB DKY Transfer Target"; DT: DataTransfer; Amt: Decimal;
    begin
        S.Get(1); S.Sec := 0.0000000000123456789199999999; S.Modify();
        Amt := 0.0000000000123456789199999999;
        DT.SetTables(Database::"NB DKY Transfer Source", Database::"NB DKY Transfer Target");
        DT.AddFieldValue(S.FieldNo(Id), T.FieldNo(Id));
        DT.AddConstantValue('PLAIN', T.FieldNo(Tag));
        DT.AddSourceFilter(S.FieldNo(Sec), '=%1', Amt);
        DT.CopyRows();
    end;

    local procedure CopyFiltered(Tag: Code[10]; Amt: Decimal)
    var S: Record "NB DKY Transfer Source"; T: Record "NB DKY Transfer Target"; DT: DataTransfer;
    begin
        DT.SetTables(Database::"NB DKY Transfer Source", Database::"NB DKY Transfer Target");
        DT.AddFieldValue(S.FieldNo(Id), T.FieldNo(Id));
        DT.AddConstantValue(Tag, T.FieldNo(Tag));
        DT.AddSourceFilter(S.FieldNo(Amt), '=%1', Amt);
        DT.CopyRows();
    end;
}
codeunit 97993 "NB DKY Transfer Tests"
{
    Subtype = Test;

    local procedure Copied(Tag: Code[10]): Integer
    var T: Record "NB DKY Transfer Target";
    begin
        T.SetRange(Tag, Tag);
        exit(T.Count());
    end;

    // The filter names the 20 decimals the column holds: main compares them with the long value and copies no row, the head copies the row.
    // Changed by the stored value, no corpus case measures it.
    // The DataTransfer itself puts no mark on a test: it ran in install code. The test reads the source row it filtered, and that read
    // carries the assumption the copy rests on.
    [Test]
    procedure SourceFilter_TwentyDecimals_RowWrittenLong()
    var S: Record "NB DKY Transfer Source";
    begin
        S.SetRange(Amt, 0.0000000000123456789199999999);
        if S.Count() <> 1 then Error('%1 source rows', S.Count());
        if Copied('HELD') <> 1 then Error('%1 rows were copied', Copied('HELD'));
    end;

    // A field alone in a secondary key: main refused the filter of more than 20 decimals
    [Test]
    procedure SourceFilter_PlainSecondaryKey_LongValue()
    var S: Record "NB DKY Transfer Source";
    begin
        S.SetRange(Sec, 0.0000000000123456789199999999);
        if S.Count() <> 1 then Error('%1 source rows', S.Count());
        if Copied('PLAIN') <> 1 then Error('%1 rows were copied', Copied('PLAIN'));
    end;

    // A filter that differs from the stored value in the 20th decimal copies no row, as on main
    [Test]
    procedure SourceFilter_OtherTwentyDecimals_RowWrittenLong()
    var S: Record "NB DKY Transfer Source";
    begin
        S.SetRange(Amt, 0.0000000000123456789199999999);
        if S.Count() <> 1 then Error('%1 source rows', S.Count());
        if Copied('OTHER') <> 0 then Error('%1 rows were copied', Copied('OTHER'));
    end;
}
