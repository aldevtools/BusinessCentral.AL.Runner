// The middle app: the test app reaches XApp A's log only through it.
codeunit 54985 "NWI Mode"
{
    procedure Start(NewMode: Text)
    var
        Log: Codeunit "NWI Log";
    begin
        Log.Reset();
        Log.SetMode(NewMode);
    end;

    procedure Stop(): Integer
    var
        Log: Codeunit "NWI Log";
    begin
        Log.SetMode('');
        exit(Log.Count());
    end;
}
