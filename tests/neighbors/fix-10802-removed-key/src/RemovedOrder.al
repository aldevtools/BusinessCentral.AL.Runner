// A `Removed` key takes its place in the path order too (assumption table-extension-key-order).
codeunit 71399 "Chk RK Removed Order"
{
    Subtype = Test;

    [Test]
    procedure LiveAndRemovedOnly_RemovedRowComesInPathOrder()
    begin
        Check(Database::"Chk RK O LiveRem", '1=Id;2=B;3=A;4=$systemId;');
    end;

    [Test]
    procedure TwoRemovedOnly_RowsComeInPathOrder()
    begin
        Check(Database::"Chk RK O TwoRem", '1=Id;2=B;3=A;4=$systemId;');
    end;

    [Test]
    procedure DisabledKeyAfterARemovedOne_IsNamedByItsPathOrderNumber()
    var
        Ref: RecordRef;
    begin
        Ref.Open(Database::"Chk RK O DisRem");
        asserterror Ref.CurrentKeyIndex(2);
        if GetLastErrorText() <> 'The Chk RK O DisRem table does not have an active key at index 3.' then
            Error('error %1', GetLastErrorText());
    end;

    [Test]
    procedure LiveAndRemovedOnly_KeyIndexHasTheLiveKeyOnly()
    var
        Ref: RecordRef;
    begin
        Ref.Open(Database::"Chk RK O LiveRem");
        if (Ref.KeyCount() <> 2) or (Ref.KeyIndex(2).FieldIndex(1).Name() <> 'A') then
            Error('keys %1', Ref.KeyCount());
    end;

    local procedure Check(TableNo: Integer; Expected: Text)
    var
        KeyRow: Record "Key";
        Found: Text;
    begin
        KeyRow.SetRange(TableNo, TableNo);
        if KeyRow.FindSet() then
            repeat
                Found += Format(KeyRow."No.") + '=' + KeyRow."Key" + ';';
            until KeyRow.Next() = 0;
        if Found <> Expected then
            Error('keys %1', Found);
    end;
}
