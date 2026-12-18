// The two shapes whose only difference from main must stay a clean pass: a page that gets the view alone (SetTableView) and a page
// opened on a record SetRecord gave it, after a write to a field outside the key. They sit in a codeunit of their own, so no flag of
// another row can hide a flag they raise (corpus PR 2360 `XRecVarSinksTests.al` SetView :84 and Mod_T_SetView of local commit
// 4319eb5f8: K and V stay empty; RunV :128 and Mod_T_RunPRec :3639: the page shows the stored row).
codeunit 51794 "NXV Tests Q"
{
    Subtype = Test;

    var
        Log: Codeunit "NXV Log";

    [Test]
    [HandlerFunctions('CardHandler')]
    procedure Modify_PageRunOpenedPage()
    var
        R: Record "NXV Row";
    begin
        Seed(R);
        Log.Reset('runopened');
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'ph=sto ; T! x=xch' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure Modify_QuietFieldSetTableView()
    var
        R: Record "NXV Row";
        TP: TestPage "NXV Card";
    begin
        Seed(R);
        Log.Reset('qfieldstv');
        TP.Trap();
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'pt x=' then
            Error('log: %1', Log.Dump());
    end;

    [PageHandler]
    procedure CardHandler(var P: TestPage "NXV Card")
    begin
        Log.Add('ph=' + P.V.Value);
    end;

    local procedure Seed(var R: Record "NXV Row")
    begin
        R.DeleteAll();
        R.K := 'OLD';
        R.V := 'sto';
        R.Insert();
    end;
}
