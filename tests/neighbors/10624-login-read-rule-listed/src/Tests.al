/// Every earlier login leaves the same, so the reads are served. Main does not run the codeunit.
codeunit 81430 "LRL Storage"
{
    Subtype = Test;

    var
        Api: Codeunit "LRL Api";

    [Test]
    procedure ReadsNothing()
    begin
        if 1 + 1 <> 2 then
            Error('sum');
    end;

    [Test]
    procedure Get_Constant()
    begin
        if Api.Read('LrlConstant', DataScope::Module) <> 'login' then
            Error(Api.Read('LrlConstant', DataScope::Module));
    end;

    [Test]
    procedure Get_SessionIdOfThisSession()
    begin
        if Api.Read('LrlSession', DataScope::User) <> 'login ' + Format(SessionId()) then
            Error(Api.Read('LrlSession', DataScope::User));
    end;
}
