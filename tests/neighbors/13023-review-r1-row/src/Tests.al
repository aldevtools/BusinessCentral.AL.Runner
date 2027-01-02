codeunit 81400 "RV Tests"
{
    Subtype = Test;

    [Test]
    procedure MemoMadeFromACountedRow()
    var
        RowMemo: Codeunit "RV Row Memo";
        T: Text;
    begin
        if 1 = 2 then
            IsolatedStorage.Get('x', T);
        if RowMemo.Take() <> 'few' then
            Error('memo %1', RowMemo.Take());
    end;

    [Test]
    procedure TheCountedRow()
    var
        Cnt: Record "RV Count";
    begin
        Error('%1', Cnt.Count());
    end;
}
