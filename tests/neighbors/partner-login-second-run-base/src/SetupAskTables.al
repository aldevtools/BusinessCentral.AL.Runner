codeunit 60974 "PL Table Tests"
{
    Subtype = Test;

    [Test]
    procedure HolderAnAskForABaseApplicationTableFills()
    var
        Holder: Codeunit "PL Base Table Fill";
    begin
        if Holder.Get() <> 'ask' then
            Error('got <%1>, want <ask>', Holder.Get());
    end;
}
