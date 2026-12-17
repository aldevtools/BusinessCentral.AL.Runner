// The one test that main refuses runs in a codeunit of its own that sorts last: a refused test taints the tests after it on main
// ("ran after refused step"), which would show every later row as a difference.
codeunit 51790 "NXV Tests Z"
{
    Subtype = Test;

    var
        Log: Codeunit "NXV Log";

    [Test]
    procedure Delete_SameAppExtProcRead()
    var
        R: Record "NXV Five";
    begin
        R.DeleteAll();
        R.K := 'OLD';
        R.V := 'sto';
        R.Insert();
        Log.Reset('');
        R.V := 'buf';
        R.Delete(true);
        if Log.Dump() <> 'e x=buf ; b' then
            Error('log: %1', Log.Dump());
    end;
}
