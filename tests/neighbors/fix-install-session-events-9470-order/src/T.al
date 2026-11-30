// P and Q have no dependency path: whether P's subscriber runs in Q's install session depends on their install order.
codeunit 52976 "IS Order Tests"
{
    Subtype = Test;

    [Test]
    procedure OrderUnknownPartner_QInstallRow_SameInEveryOrder()
    var
        Row: Record "IS Order Q Row";
    begin
        Row.Get('Q');
    end;

    [Test]
    procedure OrderUnknownPartner_PSubscriberRows_DependOnOrder()
    var
        Log: Record "IS Order Log";
    begin
        // In BC: a row from Q's install session only when P installed first (Y79InstallUnrelated.al:6-12).
        if Log.Count() <> 1 then
            Error('rows: %1', Log.Count());
    end;
}
