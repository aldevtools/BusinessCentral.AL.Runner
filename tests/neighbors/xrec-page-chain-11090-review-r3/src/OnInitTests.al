// The cells of OnInitObjects.al. Each test expects the dump of BC of the 28 series, minor 5 (one standalone run) and fails
// with the dump it read. Main differs from BC in every cell and the head keeps main's dump, so no cell has an entry.
codeunit 52348 "NB3 OI Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NB3 OI Log";

    local procedure Card(Mode: Text; BC: Text)
    var
        R: Record "NB3 OI Row";
        P: TestPage "NB3 OI Card";
    begin
        R.DeleteAll();
        R.Code := 'R1';
        R.K := 'K';
        R.Insert();
        Log.Reset(Mode);
        P.OpenEdit();
        P.Close();
        if Log.Dump() <> BC then
            Error('%1', Log.Dump());
    end;

    local procedure Request(Mode: Text; FirstUse: Boolean; BC: Text)
    var
        Rep: Report "NB3 OI Rep";
    begin
        Log.Reset(Mode);
        if FirstUse then
            Rep.Touch();
        Rep.RunModal();
        if Log.Dump() <> BC then
            Error('%1', Log.Dump());
    end;

    [RequestPageHandler]
    procedure Cancel(var RP: TestRequestPage "NB3 OI Rep")
    begin
        RP.Cancel().Invoke();
    end;

    [Test]
    procedure OnInit_ProcXRec_SetRange()
    begin
        Card('x:setrange', 'init r=[K: K#Code#No] x=[K: K#Code#No] open r=[#Code#No] x=[#Code#No]');
    end;

    [Test]
    procedure OnInit_ProcXRec_SetKey()
    begin
        Card('x:setkey', 'init r=[#K#No] x=[#K#No] open r=[#Code#No] x=[#Code#No]');
    end;

    [Test]
    procedure OnInit_ProcXRec_MarkedOnly()
    begin
        Card('x:marked', 'init r=[Marked: Yes#Code#Yes] x=[Marked: Yes#Code#Yes] open r=[Marked: Yes#Code#Yes] x=[Marked: Yes#Code#Yes]');
    end;

    [Test]
    procedure OnInit_ProcRec_SetRange()
    begin
        Card('r:setrange', 'init r=[K: K#Code#No] x=[K: K#Code#No] open r=[#Code#No] x=[#Code#No]');
    end;

    [Test]
    procedure OnInit_ProcRec_SetKey()
    begin
        Card('r:setkey', 'init r=[#K#No] x=[#K#No] open r=[#Code#No] x=[#Code#No]');
    end;

    [Test]
    procedure OnInit_ProcRec_MarkedOnly()
    begin
        Card('r:marked', 'init r=[Marked: Yes#Code#Yes] x=[Marked: Yes#Code#Yes] open r=[Marked: Yes#Code#Yes] x=[Marked: Yes#Code#Yes]');
    end;

    [Test]
    procedure OnInit_InsertTrigger_XRecSetRange()
    begin
        Card('insert:setrange', 'init r=[K: K#Code#No] x=[K: K#Code#No] open r=[#Code#No] x=[#Code#No]');
    end;

    [Test]
    procedure OnInit_ValidateTrigger_XRecSetRange()
    begin
        Card('validate:setrange', 'init r=[K: K#Code#No] x=[K: K#Code#No] open r=[#Code#No] x=[#Code#No]');
    end;

    [Test]
    procedure OnInit_VariableProcXRec_SetRange()
    begin
        Card('varx:setrange', 'var=[K: K#Code#No] init r=[#Code#No] x=[#Code#No] open r=[#Code#No] x=[#Code#No]');
    end;

    [Test]
    [HandlerFunctions('Cancel')]
    procedure RequestOnInit_FirstUse_RecSetRange()
    begin
        Request('rpr:setrange', true, 'init r=[K: K#Code#No] x=[K: K#Code#No] open r=[K: K#Code#No] x=[K: K#Code#No]');
    end;

    [Test]
    [HandlerFunctions('Cancel')]
    procedure RequestOnInit_FirstUse_XRecSetRange()
    begin
        Request('rpx:setrange', true, 'init r=[K: K#Code#No] x=[K: K#Code#No] open r=[K: K#Code#No] x=[K: K#Code#No]');
    end;

    [Test]
    [HandlerFunctions('Cancel')]
    procedure RequestOnInit_FirstUse_ProcXRecSetRange()
    begin
        Request('rpprocx:setrange', true, 'init r=[K: K#Code#No] x=[K: K#Code#No] open r=[K: K#Code#No] x=[K: K#Code#No]');
    end;

    [Test]
    [HandlerFunctions('Cancel')]
    procedure RequestOnInit_AtRun_RecSetRange()
    begin
        Request('rpr:setrange', false, 'init r=[K: K#Code#No] x=[K: K#Code#No] open r=[K: K#Code#No] x=[K: K#Code#No]');
    end;

    [Test]
    [HandlerFunctions('Cancel')]
    procedure RequestOnInit_AtRun_XRecSetRange()
    begin
        Request('rpx:setrange', false, 'init r=[K: K#Code#No] x=[K: K#Code#No] open r=[K: K#Code#No] x=[K: K#Code#No]');
    end;
}
