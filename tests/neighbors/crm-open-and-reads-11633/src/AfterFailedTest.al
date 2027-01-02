// The rows after a rollback that no asserterror catches: refused. A codeunit of its own, because its first test has to fail.
codeunit 50920 "NCO Rollback Tests"
{
    Subtype = Test;

    var
        Lib: Codeunit "NCO Lib";
        Held: RecordRef;
        HeldRow: Record "NCO Row";

    // Fails on purpose, on main too: its end is a rollback that no asserterror catches. Whether BC then takes back the rows, which the
    // next four tests read, is not measured.
    [Test] procedure AfterFailedTest_0_Fails()
    begin
        Lib.Seed();
        HeldRow.FindFirst();
        Held.GetTable(HeldRow);
        Lib.Disconnect('A');
        Error('the next four tests need this error');
    end;

    [Test] procedure AfterFailedTest_CalcFieldsBlob()
    begin
        HeldRow.CalcFields(Picture);
    end;

    [Test] procedure AfterFailedTest_RefCalcFieldBlob()
    begin
        Held.Field(6).CalcField();
    end;

    [Test] procedure AfterFailedTest_RefCalcSum()
    begin
        Held.Field(3).CalcSum();
    end;

    [Test] procedure AfterFailedTest_RefGetBySystemId()
    begin
        if Held.GetBySystemId(Lib.IdOf(9)) then;
    end;
}
