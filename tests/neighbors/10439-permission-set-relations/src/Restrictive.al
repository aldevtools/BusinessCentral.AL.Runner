// The cells of corpus PR 2029 ran under TestPermissions = Disabled. A Restrictive codeunit reaches the member too; the
// probe measured no restricted user, so the corpus measures this cell on BC (review of PR 10443, HIGH 6).
codeunit 54420 "NB39 Restrictive"
{
    Subtype = Test;
    TestPermissions = Restrictive;

    var
        Helper: DotNet NB10439Helper;

    [Test]
    procedure ServedUnderRestrictive()
    var
        Arr: DotNet NB10439Relations;
        App: Guid;
    begin
        Evaluate(App, '7c2e9a41-0b3d-4f6e-8a12-104390000001');
        Arr := Helper.GetPermissionSetRelations('NB39 ROOT', App, 0, 0);
        if Arr.Length <> 3 then
            Error('read %1 relations', Arr.Length);
    end;
}
