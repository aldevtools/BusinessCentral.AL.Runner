codeunit 81400 "RV Tests"
{
    Subtype = Test;

    [Test]
    procedure CounterAndListThatOnlyALaterLoginChanges()
    var
        Memo: Codeunit "RV Memo";
        Counter: Codeunit "RV Counter";
        T: Text;
    begin
        if 1 = 2 then
            IsolatedStorage.Get('x', T);
        Counter := Memo.GetCounter();
        if (Counter.Value() <> 0) or (Memo.GetItems().Count() <> 0) then
            Error('counter %1, items %2', Counter.Value(), Memo.GetItems().Count());
    end;
}
