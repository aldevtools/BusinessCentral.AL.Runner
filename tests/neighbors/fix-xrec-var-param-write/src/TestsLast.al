// The tests that a run refuses (main's one, and the head's shapes no cell measures) run in a codeunit of its own that sorts last: a refused test taints the tests after it on main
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

    [Test]
    procedure Modify_CopyOutRead_Temp()
    var
        R: Record "NXV Row" temporary;
    begin
        Seed(R);
        Log.Reset('cuvalread');
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'c x=xch ; T! x=xch' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    [HandlerFunctions('CardHandler')]
    procedure Modify_PageRunModalOut()
    var
        R: Record "NXV Row";
        B: Record "NXV Row";
    begin
        Seed(R);
        B.K := 'B';
        B.V := 'bee';
        B.Insert();
        Log.Reset('runmodal');
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'T! x=buf ; mh=bee' then
            Error('log: %1', Log.Dump());
    end;

    [ModalPageHandler]
    procedure CardHandler(var P: TestPage "NXV Card")
    begin
        Log.Add('mh=' + P.V.Value);
    end;

    [Test]
    procedure Modify_ExtOwnTriggerCopyOut()
    var
        R: Record "NXV Ext Row";
    begin
        R.DeleteAll();
        R.K := 'OLD';
        R.V := 'sto';
        R.Insert();
        Log.Reset('ext');
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'c x=xch' then
            Error('log: %1', Log.Dump());
    end;

    local procedure Seed(var R: Record "NXV Row")
    begin
        R.DeleteAll();
        R.K := 'OLD';
        R.V := 'sto';
        R.Insert();
    end;
}
