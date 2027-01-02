codeunit 81400 "RV Held Tests"
{
    Subtype = Test;

    [Test]
    procedure ReadsNothing()
    begin
        if StrLen('abc') <> 3 then
            Error('length');
    end;

    [Test]
    procedure SetThenGet_OwnKey()
    var
        T: Text;
    begin
        IsolatedStorage.Set('Own', 'mine');
        IsolatedStorage.Get('Own', T);
        if T <> 'mine' then
            Error('own key %1', T);
    end;

    [Test]
    procedure Get_LoginKey()
    var
        T: Text;
    begin
        if IsolatedStorage.Get('Count', T) then;
    end;
}
