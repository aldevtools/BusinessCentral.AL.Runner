// With writes inside a TryFunction allowed, corpus PR 1858 measures nothing: head keeps main's answer.
table 50630 "NLWW Row"
{
    DataClassification = SystemMetadata;
    fields { field(1; K; Integer) { } }
    keys { key(PK; K) { Clustered = true; } }
}

codeunit 50631 "NLWW Neighbors"
{
    Subtype = Test;

    [Test]
    procedure NoArgument_InUsedTry_WritesAllowed_KeepsMain()
    begin
        if not TryLock(1) then
            Error('try false: %1', GetLastErrorCode());
    end;

    [Test]
    procedure TrueTrue_InUsedTry_WritesAllowed_KeepsMain()
    begin
        ClearLastError();
        if TryLock(4) then
            Error('no error');
        if GetLastErrorCode() <> 'AL:LockTableBadParm' then
            Error('code %1', GetLastErrorCode());
    end;

    [TryFunction]
    local procedure TryLock(Arm: Integer)
    var
        Row: Record "NLWW Row";
    begin
        case Arm of
            1: Row.LockTable();
            4: Row.LockTable(true, true);
        end;
    end;
}
