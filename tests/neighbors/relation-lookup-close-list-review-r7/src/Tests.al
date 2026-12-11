codeunit 53201 "NB7 T01"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_GoToSecondOk_Changed()
    begin
        Error('OBS %1', Help.Run('pedit', 2, 20, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53202 "NB7 T02"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_View2_GoToSecondOk_Changed()
    begin
        Error('OBS %1', Help.Run('pview', 2, 20, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53203 "NB7 T03"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_View3_GoToSecondOk_Changed()
    begin
        Error('OBS %1', Help.Run('pview', 3, 20, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53204 "NB7 T04"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_GoToSecondOk_Deleted()
    begin
        Error('OBS %1', Help.Run('pedit', 2, 21, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53205 "NB7 T05"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_View2_GoToSecondOk_Deleted()
    begin
        Error('OBS %1', Help.Run('pview', 2, 21, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53206 "NB7 T06"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_View3_GoToSecondOk_Deleted()
    begin
        Error('OBS %1', Help.Run('pview', 3, 21, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53207 "NB7 T07"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_GoToSecondOk_Inserted()
    begin
        Error('OBS %1', Help.Run('pedit', 2, 22, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53208 "NB7 T08"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_View2_GoToSecondOk_Inserted()
    begin
        Error('OBS %1', Help.Run('pview', 2, 22, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53209 "NB7 T09"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_View3_GoToSecondOk_Inserted()
    begin
        Error('OBS %1', Help.Run('pview', 3, 22, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53210 "NB7 T10"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_GoToSecondOk_FirstRowDeleted()
    begin
        Error('OBS %1', Help.Run('pedit', 2, 23, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53211 "NB7 T11"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_View2_GoToSecondOk_FirstRowDeleted()
    begin
        Error('OBS %1', Help.Run('pview', 2, 23, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53212 "NB7 T12"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_View3_GoToSecondOk_FirstRowDeleted()
    begin
        Error('OBS %1', Help.Run('pview', 3, 23, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53213 "NB7 T13"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_NewRow_Ok()
    begin
        Error('OBS %1', Help.Run('pnew', 2, 1, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53214 "NB7 T14"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_NewRow_Close()
    begin
        Error('OBS %1', Help.Run('pnew', 2, 3, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53215 "NB7 T15"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_NewRow_Returns()
    begin
        Error('OBS %1', Help.Run('pnew', 2, 0, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53216 "NB7 T16"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_NewRow_Cancel()
    begin
        Error('OBS %1', Help.Run('pnew', 2, 2, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53217 "NB7 T17"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_NewRow_OkThenError()
    begin
        Error('OBS %1', Help.Run('pnew', 2, 5, 'none', 'none', false));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53218 "NB7 T18"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_NewRow_CloseThenError()
    begin
        Error('OBS %1', Help.Run('pnew', 2, 7, 'none', 'none', false));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53219 "NB7 T19"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_NewRow_HandlerError()
    begin
        Error('OBS %1', Help.Run('pnew', 2, 4, 'none', 'none', false));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53220 "NB7 T20"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_NewRow_Ok_QueryError()
    begin
        Error('OBS %1', Help.Run('pnew', 2, 1, 'query', 'codes', false));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53221 "NB7 T21"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H,M')]
    procedure P_NewRow_Ok_QueryErrorMessageHandler()
    begin
        Error('OBS %1', Help.Run('pnew', 2, 1, 'query', 'codes', false));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;

    [MessageHandler]
    procedure M(Msg: Text[1024])
    begin
        Cfg.Add('Msg ' + Msg);
    end;
}

codeunit 53222 "NB7 T22"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_NewRow_Ok_ClosePageError()
    begin
        Error('OBS %1', Help.Run('pnew', 2, 1, 'close', 'codes', false));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53223 "NB7 T23"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_NewRow_Close_ClosePageError()
    begin
        Error('OBS %1', Help.Run('pnew', 2, 3, 'close', 'codes', false));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53224 "NB7 T24"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_NewRow_Ok_ConfirmUnhandled()
    begin
        Error('OBS %1', Help.Run('pnew', 2, 1, 'confirm', 'codes', false));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53225 "NB7 T25"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_NewRow_CancelThenError()
    begin
        Error('OBS %1', Help.Run('pnew', 2, 6, 'none', 'none', false));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53226 "NB7 T26"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H,M')]
    procedure P_NewRow_Close_QueryError()
    begin
        Error('OBS %1', Help.Run('pnew', 2, 3, 'query', 'codes', false));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;

    [MessageHandler]
    procedure M(Msg: Text[1024])
    begin
        Cfg.Add('Msg ' + Msg);
    end;
}

codeunit 53227 "NB7 T27"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_NewRow_Returns_ClosePageError()
    begin
        Error('OBS %1', Help.Run('pnew', 2, 0, 'close', 'codes', false));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53228 "NB7 T28"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_NewRow_Ok_Veto()
    begin
        Error('OBS %1', Help.Run('pnew', 2, 1, 'veto', 'codes', false));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53229 "NB7 T29"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_NewRow_Returns_Veto()
    begin
        Error('OBS %1', Help.Run('pnew', 2, 0, 'veto', 'codes', false));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53230 "NB7 T30"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_NewRow_OriginNoInsertTrigger_Ok()
    begin
        Error('OBS %1', Help.Run('pnew_noins', 2, 1, 'none', 'none', false));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53231 "NB7 T31"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_NewRow_OriginInsertDiffers_Ok()
    begin
        Error('OBS %1', Help.Run('pnew_diff', 2, 1, 'none', 'none', false));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53232 "NB7 T32"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_NewRow_Rows3_Ok()
    begin
        Error('OBS %1', Help.Run('pnew', 3, 1, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53233 "NB7 T33"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_NewRow_GoToSecondOk()
    begin
        Error('OBS %1', Help.Run('pnew', 2, 8, 'none', 'none', false));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53234 "NB7 T34"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_NewCancel_InsertTriggerError()
    begin
        Error('OBS %1', Help.Run('ynew', 3, 2, 'insrec', 'listy', false));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes N")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalN(P);
    end;
}

codeunit 53235 "NB7 T35"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_NewOk_InsertTriggerError_Close()
    begin
        Error('OBS %1', Help.Run('ynew', 3, 1, 'insrec', 'listy', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes N")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalN(P);
    end;
}

codeunit 53236 "NB7 T36"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_NewCancel_InsertSetsName()
    begin
        Error('OBS %1', Help.Run('ynew_s', 3, 2, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes N")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalN(P);
    end;
}

codeunit 53237 "NB7 T37"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_NewOk_InsertSetsName()
    begin
        Error('OBS %1', Help.Run('ynew_s', 3, 1, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes N")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalN(P);
    end;
}

codeunit 53238 "NB7 T38"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_NewEmpty_Ok()
    begin
        Error('OBS %1', Help.Run('ynew_empty', 3, 1, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes N")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalN(P);
    end;
}

codeunit 53239 "NB7 T39"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_NewEmpty_Cancel()
    begin
        Error('OBS %1', Help.Run('ynew_empty', 3, 2, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes N")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalN(P);
    end;
}

codeunit 53240 "NB7 T40"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_NewAfterNext_Ok()
    begin
        Error('OBS %1', Help.Run('ynew_next', 3, 1, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes N")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalN(P);
    end;
}

codeunit 53241 "NB7 T41"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_NewAfterNext_Cancel()
    begin
        Error('OBS %1', Help.Run('ynew_next', 3, 2, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes N")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalN(P);
    end;
}

codeunit 53242 "NB7 T42"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_OpenNew_Ok()
    begin
        Error('OBS %1', Help.Run('ynew_opennew', 3, 1, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes N")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalN(P);
    end;
}

codeunit 53243 "NB7 T43"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_OpenNew_Cancel()
    begin
        Error('OBS %1', Help.Run('ynew_opennew', 3, 2, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes N")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalN(P);
    end;
}

codeunit 53244 "NB7 T44"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_OpenNew_Returns()
    begin
        Error('OBS %1', Help.Run('ynew_opennew', 3, 0, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes N")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalN(P);
    end;
}

codeunit 53245 "NB7 T45"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_New_HandlerError()
    begin
        Error('OBS %1', Help.Run('ynew', 3, 4, 'none', 'none', false));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes N")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalN(P);
    end;
}

codeunit 53246 "NB7 T46"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_New_OkThenError()
    begin
        Error('OBS %1', Help.Run('ynew', 3, 5, 'none', 'none', false));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes N")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalN(P);
    end;
}

codeunit 53247 "NB7 T47"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_New_CancelThenError()
    begin
        Error('OBS %1', Help.Run('ynew', 3, 6, 'none', 'none', false));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes N")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalN(P);
    end;
}

codeunit 53248 "NB7 T48"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_New_GoToSecondOk()
    begin
        Error('OBS %1', Help.Run('ynew', 3, 8, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes N")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalN(P);
    end;
}

codeunit 53260 "NB7 T60"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_NewRowT_None_Returns()
    begin
        Error('OBS %1', Help.Run('tnew', 3, 0, 'none', 'listyT', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes N")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalN(P);
    end;
}

codeunit 53261 "NB7 T61"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_NewRowT_None_OkFirstRow()
    begin
        Error('OBS %1', Help.Run('tnew', 3, 1, 'none', 'listyT', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes N")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalN(P);
    end;
}

codeunit 53262 "NB7 T62"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_NewRowT_None_Cancel()
    begin
        Error('OBS %1', Help.Run('tnew', 3, 2, 'none', 'listyT', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes N")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalN(P);
    end;
}

codeunit 53263 "NB7 T63"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_NewRowT_None_Close()
    begin
        Error('OBS %1', Help.Run('tnew', 3, 3, 'none', 'listyT', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes N")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalN(P);
    end;
}

codeunit 53264 "NB7 T64"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_NewRowT_PageInsertError_Returns()
    begin
        Error('OBS %1', Help.Run('tnew', 3, 0, 'insrec', 'listyT', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes N")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalN(P);
    end;
}

codeunit 53265 "NB7 T65"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_NewRowT_PageInsertError_OkFirstRow()
    begin
        Error('OBS %1', Help.Run('tnew', 3, 1, 'insrec', 'listyT', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes N")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalN(P);
    end;
}

codeunit 53266 "NB7 T66"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_NewRowT_PageInsertError_Cancel()
    begin
        Error('OBS %1', Help.Run('tnew', 3, 2, 'insrec', 'listyT', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes N")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalN(P);
    end;
}

codeunit 53267 "NB7 T67"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_NewRowT_PageInsertError_Close()
    begin
        Error('OBS %1', Help.Run('tnew', 3, 3, 'insrec', 'listyT', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes N")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalN(P);
    end;
}

codeunit 53268 "NB7 T68"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_NewRowT_PageInsertSetsName_Returns()
    begin
        Error('OBS %1', Help.Run('tnew', 3, 0, 'lset', 'listyT', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes N")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalN(P);
    end;
}

codeunit 53269 "NB7 T69"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_NewRowT_PageInsertSetsName_OkFirstRow()
    begin
        Error('OBS %1', Help.Run('tnew', 3, 1, 'lset', 'listyT', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes N")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalN(P);
    end;
}

codeunit 53270 "NB7 T70"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_NewRowT_PageInsertSetsName_Cancel()
    begin
        Error('OBS %1', Help.Run('tnew', 3, 2, 'lset', 'listyT', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes N")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalN(P);
    end;
}

codeunit 53271 "NB7 T71"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_NewRowT_PageInsertSetsName_Close()
    begin
        Error('OBS %1', Help.Run('tnew', 3, 3, 'lset', 'listyT', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes N")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalN(P);
    end;
}

codeunit 53272 "NB7 T72"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_NewRowT_PageInsertFalse_Returns()
    begin
        Error('OBS %1', Help.Run('tnew', 3, 0, 'false', 'listyT', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes N")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalN(P);
    end;
}

codeunit 53273 "NB7 T73"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_NewRowT_PageInsertFalse_OkFirstRow()
    begin
        Error('OBS %1', Help.Run('tnew', 3, 1, 'false', 'listyT', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes N")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalN(P);
    end;
}

codeunit 53274 "NB7 T74"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_NewRowT_PageInsertFalse_Cancel()
    begin
        Error('OBS %1', Help.Run('tnew', 3, 2, 'false', 'listyT', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes N")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalN(P);
    end;
}

codeunit 53275 "NB7 T75"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_NewRowT_PageInsertFalse_Close()
    begin
        Error('OBS %1', Help.Run('tnew', 3, 3, 'false', 'listyT', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes N")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalN(P);
    end;
}

codeunit 53276 "NB7 T76"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_NewRowT_TableInsertError_Returns()
    begin
        Error('OBS %1', Help.Run('tnew', 3, 0, 'err', 'listyT', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes N")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalN(P);
    end;
}

codeunit 53277 "NB7 T77"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_NewRowT_TableInsertError_OkFirstRow()
    begin
        Error('OBS %1', Help.Run('tnew', 3, 1, 'err', 'listyT', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes N")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalN(P);
    end;
}

codeunit 53278 "NB7 T78"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_NewRowT_TableInsertError_Cancel()
    begin
        Error('OBS %1', Help.Run('tnew', 3, 2, 'err', 'listyT', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes N")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalN(P);
    end;
}

codeunit 53279 "NB7 T79"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_NewRowT_TableInsertError_Close()
    begin
        Error('OBS %1', Help.Run('tnew', 3, 3, 'err', 'listyT', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes N")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalN(P);
    end;
}

codeunit 53280 "NB7 T80"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_NewRowT_TableInsertSetsName_Returns()
    begin
        Error('OBS %1', Help.Run('tnew', 3, 0, 'set', 'listyT', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes N")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalN(P);
    end;
}

codeunit 53281 "NB7 T81"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_NewRowT_TableInsertSetsName_OkFirstRow()
    begin
        Error('OBS %1', Help.Run('tnew', 3, 1, 'set', 'listyT', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes N")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalN(P);
    end;
}

codeunit 53282 "NB7 T82"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_NewRowT_TableInsertSetsName_Cancel()
    begin
        Error('OBS %1', Help.Run('tnew', 3, 2, 'set', 'listyT', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes N")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalN(P);
    end;
}

codeunit 53283 "NB7 T83"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_NewRowT_TableInsertSetsName_Close()
    begin
        Error('OBS %1', Help.Run('tnew', 3, 3, 'set', 'listyT', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes N")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalN(P);
    end;
}
