// Stand-in with the id of Microsoft's Permissions Mock app, written from the runner's behavior (Test Runner - Mgt runs
// codeunit 131006 around each test when it exists), not from Microsoft's source.
codeunit 131006 "Permissions Mock"
{
    SingleInstance = true;

    trigger OnRun()
    begin
        Started := not Started;
    end;

    var
        Started: Boolean;
}
