codeunit 81400 "RV Tests"
{
    Subtype = Test;

    [Test]
    procedure MemoThatOnlyALaterLoginSetsByValidate()
    var
        Memo: Codeunit "RV Memo";
        T: Text;
    begin
        if 1 = 2 then
            IsolatedStorage.Get('x', T);
        if Memo.Take() <> '' then
            Error('memo %1', Memo.Take());
    end;
}
