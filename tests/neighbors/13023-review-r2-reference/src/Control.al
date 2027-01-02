/// Uses no isolated storage: runs on both sides beside the codeunit that is not run.
codeunit 81401 "RV Control"
{
    Subtype = Test;

    [Test]
    procedure ReadsNoStorage()
    begin
        if StrLen('abc') <> 3 then
            Error('length');
    end;
}
