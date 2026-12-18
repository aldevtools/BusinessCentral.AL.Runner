// Neighbors of the shapes corpus PR 2360 measured with a page, a handler and the extension's OnBefore and OnAfter triggers, and of the
// shapes it did not measure (a filter page builder's AddRecordRef and AddField, the extension's own OnModify, an event subscriber).
codeunit 51793 "NXV Tests Y"
{
    Subtype = Test;

    var
        Log: Codeunit "NXV Log";

    [Test]
    [HandlerFunctions('CardModalHandler')]
    procedure Modify_PageRunModalNonKey()
    var
        R: Record "NXV Row";
    begin
        Seed(R);
        Log.Reset('modalnonkey');
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'mh=sto ; T! x=xch' then
            Error('log: %1', Log.Dump());
    end;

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
    [HandlerFunctions('CardHandler')]
    procedure Modify_PageRunHandlerNonKey()
    var
        R: Record "NXV Row";
    begin
        Seed(R);
        Log.Reset('runhandler');
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'ph=sto ; T! x=xch' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    [HandlerFunctions('CardHandler')]
    procedure Modify_PageRunHandlerKey()
    var
        R: Record "NXV Row";
        B: Record "NXV Row";
    begin
        Seed(R);
        B.K := 'B';
        B.V := 'bee';
        B.Insert();
        Log.Reset('runhandlerkey');
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'ph=bee ; T! x=buf' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure Modify_SubscriberProcVar()
    var
        R: Record "NXV Row";
    begin
        Seed(R);
        Log.Reset('sub');
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'p x=xch' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure Modify_EB_WriteNamedRead()
    var
        R: Record "NXV Ext Row";
    begin
        SeedExt(R);
        Log.Reset('ebnamed');
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'r x=xch ; EB! x=xch ; EA! x=xch' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure Modify_EB_WriteParamRead()
    var
        R: Record "NXV Ext Row";
    begin
        SeedExt(R);
        Log.Reset('ebparam');
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'r x=xch ; EB! x=xch ; EA! x=xch' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure Modify_EA_WriteNamedRead()
    var
        R: Record "NXV Ext Row";
    begin
        SeedExt(R);
        Log.Reset('eanamed');
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'EB! x=buf ; r x=xch ; EA! x=xch' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure Modify_EA_WriteParamRead()
    var
        R: Record "NXV Ext Row";
    begin
        SeedExt(R);
        Log.Reset('eaparam');
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'EB! x=buf ; r x=xch ; EA! x=xch' then
            Error('log: %1', Log.Dump());
    end;

    [ModalPageHandler]
    procedure CardModalHandler(var P: TestPage "NXV Card")
    begin
        Log.Add('mh=' + P.V.Value);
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

    local procedure SeedExt(var R: Record "NXV Ext Row")
    begin
        R.DeleteAll();
        R.K := 'OLD';
        R.V := 'sto';
        R.Insert();
    end;
}
