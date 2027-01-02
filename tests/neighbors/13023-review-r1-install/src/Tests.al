codeunit 81400 "RV Tests"
{
    Subtype = Test;

    [Test]
    procedure RowThatInstallCodeMadeFromStorage()
    var
        C: Record "RV Copy";
    begin
        C.Get('A');
        if C.V = '' then
            Error('empty');
    end;

    [Test]
    procedure ReadsKey()
    var
        Api: Codeunit "RV Api";
    begin
        Error(Api.Parity());
    end;
}
