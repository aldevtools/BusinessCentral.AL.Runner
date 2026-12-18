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

codeunit 53290 "NB7 T90"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_NewRow_Returns_QueryError()
    begin
        Error('OBS %1', Help.Run('pnew', 2, 0, 'query', 'codes', false));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53291 "NB7 T91"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_NewRow_Cancel_QueryError()
    begin
        Error('OBS %1', Help.Run('pnew', 2, 2, 'query', 'codes', false));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53292 "NB7 T92"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H,M')]
    procedure P_NewRow_Returns_QueryErrorMessageHandler()
    begin
        Error('OBS %1', Help.Run('pnew', 2, 0, 'query', 'codes', false));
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

codeunit 53293 "NB7 T93"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H,M')]
    procedure P_NewRow_Cancel_QueryErrorMessageHandler()
    begin
        Error('OBS %1', Help.Run('pnew', 2, 2, 'query', 'codes', false));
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

codeunit 53294 "NB7 T94"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_NewRow_Cancel_ClosePageError()
    begin
        Error('OBS %1', Help.Run('pnew', 2, 2, 'close', 'codes', false));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53295 "NB7 T95"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_NewRow_Returns_Confirm()
    begin
        Error('OBS %1', Help.Run('pnew', 2, 0, 'confirm', 'codes', false));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53296 "NB7 T96"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_NewRow_Cancel_Confirm()
    begin
        Error('OBS %1', Help.Run('pnew', 2, 2, 'confirm', 'codes', false));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53297 "NB7 T97"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_NewRow_Close_Confirm()
    begin
        Error('OBS %1', Help.Run('pnew', 2, 3, 'confirm', 'codes', false));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53298 "NB7 T98"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_NewRow_Returns_VetoAlways()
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

codeunit 53299 "NB7 T99"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_NewRow_Ok_VetoAlways()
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

codeunit 53300 "NB7 T100"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_NewRow_Cancel_VetoAlways()
    begin
        Error('OBS %1', Help.Run('pnew', 2, 2, 'veto', 'codes', false));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53301 "NB7 T101"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_NewRow_Close_VetoAlways()
    begin
        Error('OBS %1', Help.Run('pnew', 2, 3, 'veto', 'codes', false));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53302 "NB7 T102"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_NewRow_Returns_VetoOnce()
    begin
        Error('OBS %1', Help.Run('pnew', 2, 0, 'vetoonce', 'codes', false));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53303 "NB7 T103"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_NewRow_Ok_VetoOnce()
    begin
        Error('OBS %1', Help.Run('pnew', 2, 1, 'vetoonce', 'codes', false));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53304 "NB7 T104"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_NewRow_Cancel_VetoOnce()
    begin
        Error('OBS %1', Help.Run('pnew', 2, 2, 'vetoonce', 'codes', false));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53305 "NB7 T105"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_NewRow_Close_VetoOnce()
    begin
        Error('OBS %1', Help.Run('pnew', 2, 3, 'vetoonce', 'codes', false));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53306 "NB7 T106"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_NewRow_GoToSecondOk_Veto()
    begin
        Error('OBS %1', Help.Run('pnew', 2, 8, 'veto', 'codes', false));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53307 "NB7 T107"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_NewRow_GoToSecondReturns()
    begin
        Error('OBS %1', Help.Run('pnew', 2, 9, 'none', 'none', false));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53308 "NB7 T108"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_NewRow_Returns_InsertError()
    begin
        Error('OBS %1', Help.Run('pnew', 2, 0, 'insrec', 'list', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53309 "NB7 T109"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_NewRow_Ok_InsertError()
    begin
        Error('OBS %1', Help.Run('pnew', 2, 1, 'insrec', 'list', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53310 "NB7 T110"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_NewRow_Cancel_InsertError()
    begin
        Error('OBS %1', Help.Run('pnew', 2, 2, 'insrec', 'list', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53311 "NB7 T111"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_NewRow_Close_InsertError()
    begin
        Error('OBS %1', Help.Run('pnew', 2, 3, 'insrec', 'list', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53312 "NB7 T112"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_NewRow_Returns_TableInsertError()
    begin
        Error('OBS %1', Help.Run('pnew_failins', 2, 0, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53313 "NB7 T113"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_NewRow_Ok_TableInsertError()
    begin
        Error('OBS %1', Help.Run('pnew_failins', 2, 1, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53314 "NB7 T114"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_NewRow_Cancel_TableInsertError()
    begin
        Error('OBS %1', Help.Run('pnew_failins', 2, 2, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53315 "NB7 T115"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_NewRow_Close_TableInsertError()
    begin
        Error('OBS %1', Help.Run('pnew_failins', 2, 3, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53316 "NB7 T116"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_NewRow_CancelThenError_InsertError()
    begin
        Error('OBS %1', Help.Run('pnew', 2, 6, 'insrec', 'list', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53317 "NB7 T117"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_NewRow_CancelThenError_TableInsertError()
    begin
        Error('OBS %1', Help.Run('pnew_failins', 2, 6, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53318 "NB7 T118"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_New_CloseThenError()
    begin
        Error('OBS %1', Help.Run('ynew', 3, 7, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes N")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalN(P);
    end;
}

codeunit 53319 "NB7 T119"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_New_GoToSecondOk_ThenError()
    begin
        Error('OBS %1', Help.Run('ynew', 3, 12, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes N")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalN(P);
    end;
}

codeunit 53320 "NB7 T120"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_NewRowT_PageInsertError_CancelThenError()
    begin
        Error('OBS %1', Help.Run('tnew', 3, 6, 'insrec', 'listyT', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes N")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalN(P);
    end;
}

codeunit 53321 "NB7 T121"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_NewRowT_PageInsertFalse_CancelThenError()
    begin
        Error('OBS %1', Help.Run('tnew', 3, 6, 'false', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes N")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalN(P);
    end;
}

codeunit 53322 "NB7 T122"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_NewRowT_TableInsertError_CancelThenError()
    begin
        Error('OBS %1', Help.Run('tnew', 3, 6, 'err', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes N")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalN(P);
    end;
}

codeunit 53323 "NB7 T123"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit3_GoToSecondOk()
    begin
        Error('OBS %1', Help.Run('pedit', 3, 8, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53324 "NB7 T124"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit3_GoToSecondReturns()
    begin
        Error('OBS %1', Help.Run('pedit', 3, 9, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53325 "NB7 T125"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit3_GoToSecondClose()
    begin
        Error('OBS %1', Help.Run('pedit', 3, 10, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53326 "NB7 T126"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit3_GoToSecondCancel()
    begin
        Error('OBS %1', Help.Run('pedit', 3, 11, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53327 "NB7 T127"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_View2_GoToSecondOk()
    begin
        Error('OBS %1', Help.Run('pview', 2, 8, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53328 "NB7 T128"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_View2_GoToSecondReturns()
    begin
        Error('OBS %1', Help.Run('pview', 2, 9, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53329 "NB7 T129"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_View2_GoToSecondClose()
    begin
        Error('OBS %1', Help.Run('pview', 2, 10, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53330 "NB7 T130"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_View2_GoToSecondCancel()
    begin
        Error('OBS %1', Help.Run('pview', 2, 11, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53331 "NB7 T131"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_View3_GoToSecondOk()
    begin
        Error('OBS %1', Help.Run('pview', 3, 8, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53332 "NB7 T132"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_View3_GoToSecondReturns()
    begin
        Error('OBS %1', Help.Run('pview', 3, 9, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53333 "NB7 T133"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_View3_GoToSecondClose()
    begin
        Error('OBS %1', Help.Run('pview', 3, 10, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53334 "NB7 T134"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_View3_GoToSecondCancel()
    begin
        Error('OBS %1', Help.Run('pview', 3, 11, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53335 "NB7 T135"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_NewRow_Cancel_InsertError_Value()
    begin
        Error('OBS %1', Help.RunAfter('pnew', 2, 2, 'insrec', 'list', 'value'));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53336 "NB7 T136"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_NewRow_Cancel_InsertError_Close()
    begin
        Error('OBS %1', Help.RunAfter('pnew', 2, 2, 'insrec', 'list', 'close'));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53337 "NB7 T137"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_NewRow_Cancel_InsertError_Setvalue()
    begin
        Error('OBS %1', Help.RunAfter('pnew', 2, 2, 'insrec', 'list', 'setvalue'));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53338 "NB7 T138"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_NewRow_Cancel_InsertError_Next()
    begin
        Error('OBS %1', Help.RunAfter('pnew', 2, 2, 'insrec', 'list', 'next'));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53339 "NB7 T139"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_NewRow_Cancel_InsertError_End()
    begin
        Error('OBS %1', Help.RunAfter('pnew', 2, 2, 'insrec', 'list', 'end'));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53340 "NB7 T140"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_NewRow_HandlerError_InsertError_ListClose()
    begin
        Error('OBS %1', Help.RunAfter('pnew', 2, 4, 'insrec', 'list', 'close'));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53341 "NB7 T141"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_NewRow_OkThenError_InsertError_ListClose()
    begin
        Error('OBS %1', Help.RunAfter('pnew', 2, 5, 'insrec', 'list', 'close'));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53342 "NB7 T142"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_NewRow_CloseThenError_InsertError_ListClose()
    begin
        Error('OBS %1', Help.RunAfter('pnew', 2, 7, 'insrec', 'list', 'close'));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53343 "NB7 T143"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_NewRow_Cancel_TableInsertError_Value()
    begin
        Error('OBS %1', Help.RunAfter('pnew_failins', 2, 2, 'none', 'none', 'value'));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53344 "NB7 T144"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_NewRow_Cancel_TableInsertError_Close()
    begin
        Error('OBS %1', Help.RunAfter('pnew_failins', 2, 2, 'none', 'none', 'close'));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53345 "NB7 T145"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_NewRow_Cancel_TableInsertError_Setvalue()
    begin
        Error('OBS %1', Help.RunAfter('pnew_failins', 2, 2, 'none', 'none', 'setvalue'));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53346 "NB7 T146"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_NewRow_Cancel_TableInsertError_Next()
    begin
        Error('OBS %1', Help.RunAfter('pnew_failins', 2, 2, 'none', 'none', 'next'));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53347 "NB7 T147"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_NewRow_Cancel_TableInsertError_End()
    begin
        Error('OBS %1', Help.RunAfter('pnew_failins', 2, 2, 'none', 'none', 'end'));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53348 "NB7 T148"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_NewRow_HandlerError_TableInsertError_ListClose()
    begin
        Error('OBS %1', Help.RunAfter('pnew_failins', 2, 4, 'none', 'none', 'close'));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53349 "NB7 T149"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_NewRow_OkThenError_TableInsertError_ListClose()
    begin
        Error('OBS %1', Help.RunAfter('pnew_failins', 2, 5, 'none', 'none', 'close'));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53350 "NB7 T150"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_NewRow_CloseThenError_TableInsertError_ListClose()
    begin
        Error('OBS %1', Help.RunAfter('pnew_failins', 2, 7, 'none', 'none', 'close'));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53351 "NB7 T151"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_NewRow_Cancel_TableInsertError_VetoAlways()
    begin
        Error('OBS %1', Help.RunAfter('pnew_failins', 2, 2, 'veto', 'codes', 'end'));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53352 "NB7 T152"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_NewRow_Ok_TableInsertError_VetoAlways()
    begin
        Error('OBS %1', Help.Run('pnew_failins', 2, 1, 'veto', 'codes', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53353 "NB7 T153"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_NewRow_Cancel_TableInsertError_QueryError()
    begin
        Error('OBS %1', Help.RunAfter('pnew_failins', 2, 2, 'query', 'codes', 'end'));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53354 "NB7 T154"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_NewRow_Ok_TableInsertError_QueryError()
    begin
        Error('OBS %1', Help.RunAfter('pnew_failins', 2, 1, 'query', 'codes', 'close'));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53355 "NB7 T155"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_NewRow_Returns_TableInsertError_ClosePageError()
    begin
        Error('OBS %1', Help.Run('pnew_failins', 2, 0, 'close', 'codes', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53356 "NB7 T156"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_NewRowT_PageInsertError_Cancel_Value()
    begin
        Error('OBS %1', Help.RunAfter('tnew', 3, 2, 'insrec', 'listyT', 'value'));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes N")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalN(P);
    end;
}

codeunit 53357 "NB7 T157"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_NewRowT_PageInsertError_Cancel_Close()
    begin
        Error('OBS %1', Help.RunAfter('tnew', 3, 2, 'insrec', 'listyT', 'close'));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes N")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalN(P);
    end;
}

codeunit 53358 "NB7 T158"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_NewRowT_PageInsertError_Cancel_Setvalue()
    begin
        Error('OBS %1', Help.RunAfter('tnew', 3, 2, 'insrec', 'listyT', 'setvalue'));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes N")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalN(P);
    end;
}

codeunit 53359 "NB7 T159"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_NewRowT_TableInsertError_Cancel_Value()
    begin
        Error('OBS %1', Help.RunAfter('tnew', 3, 2, 'err', 'none', 'value'));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes N")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalN(P);
    end;
}

codeunit 53360 "NB7 T160"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_NewRowT_TableInsertError_Cancel_Close()
    begin
        Error('OBS %1', Help.RunAfter('tnew', 3, 2, 'err', 'none', 'close'));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes N")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalN(P);
    end;
}

codeunit 53361 "NB7 T161"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_NewRowT_TableInsertError_Cancel_Setvalue()
    begin
        Error('OBS %1', Help.RunAfter('tnew', 3, 2, 'err', 'none', 'setvalue'));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes N")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalN(P);
    end;
}

codeunit 53362 "NB7 T162"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_NewRowT_PageInsertFalse_Cancel_Value()
    begin
        Error('OBS %1', Help.RunAfter('tnew', 3, 2, 'false', 'none', 'value'));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes N")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalN(P);
    end;
}

codeunit 53363 "NB7 T163"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_NewRowT_PageInsertFalse_Cancel_Close()
    begin
        Error('OBS %1', Help.RunAfter('tnew', 3, 2, 'false', 'none', 'close'));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes N")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalN(P);
    end;
}

codeunit 53364 "NB7 T164"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_NewRowT_PageInsertFalse_Cancel_Setvalue()
    begin
        Error('OBS %1', Help.RunAfter('tnew', 3, 2, 'false', 'none', 'setvalue'));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes N")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalN(P);
    end;
}

codeunit 53365 "NB7 T165"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_NewRowT_PageInsertError_HandlerError_ListClose()
    begin
        Error('OBS %1', Help.RunAfter('tnew', 3, 4, 'insrec', 'listyT', 'close'));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes N")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalN(P);
    end;
}

codeunit 53366 "NB7 T166"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_NewRowT_PageInsertError_OkThenError_ListClose()
    begin
        Error('OBS %1', Help.RunAfter('tnew', 3, 5, 'insrec', 'listyT', 'close'));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes N")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalN(P);
    end;
}

codeunit 53367 "NB7 T167"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_NewRowT_PageInsertError_CloseThenError_ListClose()
    begin
        Error('OBS %1', Help.RunAfter('tnew', 3, 7, 'insrec', 'listyT', 'close'));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes N")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalN(P);
    end;
}

codeunit 53368 "NB7 T168"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_NewRowT_TableInsertError_HandlerError_ListClose()
    begin
        Error('OBS %1', Help.RunAfter('tnew', 3, 4, 'err', 'none', 'close'));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes N")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalN(P);
    end;
}

codeunit 53369 "NB7 T169"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_NewRowT_TableInsertError_OkThenError_ListClose()
    begin
        Error('OBS %1', Help.RunAfter('tnew', 3, 5, 'err', 'none', 'close'));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes N")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalN(P);
    end;
}

codeunit 53370 "NB7 T170"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_NewRowT_TableInsertError_CloseThenError_ListClose()
    begin
        Error('OBS %1', Help.RunAfter('tnew', 3, 7, 'err', 'none', 'close'));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes N")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalN(P);
    end;
}

codeunit 53371 "NB7 T171"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_GoToSecond_ReadDescription_Ok()
    begin
        Error('OBS %1', Help.Run('pedit', 2, 13, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53372 "NB7 T172"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_View3_GoToSecond_ReadDescription_Ok()
    begin
        Error('OBS %1', Help.Run('pview', 3, 13, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53373 "NB7 T173"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_View2_GoToSecond_ReadCode_Returns()
    begin
        Error('OBS %1', Help.Run('pview', 2, 14, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53374 "NB7 T174"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_ModifiedThenGoToSecondCancel()
    begin
        Error('OBS %1', Help.Run('pedit', 2, 15, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53375 "NB7 T175"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_OkThenFirstDeleted()
    begin
        Error('OBS %1', Help.Run('pedit', 2, 16, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53376 "NB7 T176"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_GoToFirst_ReadCode_Ok()
    begin
        Error('OBS %1', Help.Run('pedit', 2, 17, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53377 "NB7 T177"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_TwoDrafts_FirstLookupRaised_SecondInsertRaises()
    begin
        Error('OBS %1', Help.RunTwoDrafts());
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53378 "NB7 T178"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_GoToSecond_ReadDescriptionFilled_Ok()
    begin
        Error('OBS %1', Help.Run('pedit', 2, 25, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53379 "NB7 T179"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_View3_GoToSecond_ReadDescriptionFilled_Ok()
    begin
        Error('OBS %1', Help.Run('pview', 3, 25, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53380 "NB7 T180"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_GoToSecond_ReadDescriptionFilled_Returns()
    begin
        Error('OBS %1', Help.Run('pedit', 2, 26, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53381 "NB7 T181"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit3_GoToSecond_DeleteBetweenGoToKeyAndOk()
    begin
        Error('OBS %1', Help.RunDeleteTiming(27));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53382 "NB7 T182"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit3_GoToSecond_Ok_DeleteAfterOk()
    begin
        Error('OBS %1', Help.RunDeleteTiming(28));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53383 "NB7 T183"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure T_NewRow_TableInsertError_ReadName_Plain()
    begin
        Error('OBS %1', Help.RunNameAfter('plain'));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes N")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalN(P);
    end;
}

codeunit 53384 "NB7 T184"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure T_NewRow_TableInsertError_ReadName_ExpressionControl()
    begin
        Error('OBS %1', Help.RunNameAfter('expr'));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes N")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalN(P);
    end;
}

codeunit 53385 "NB7 T185"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure T_NewRow_TableInsertError_ReadName_OtherFieldControl()
    begin
        Error('OBS %1', Help.RunNameAfter('other'));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes N")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalN(P);
    end;
}

codeunit 53386 "NB7 T186"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_TwoDrafts_SecondByNewLine_SecondInsertRaises()
    begin
        Error('OBS %1', Help.RunTwoDraftsLanded());
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53387 "NB7 T187"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit3_DeleteBeforeGoToKey_Ok()
    begin
        Error('OBS %1', Help.RunDeleteTiming(21));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53388 "NB7 T188"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_DeleteC2_GoTo_ReadDesc_Returns()
    begin
        Error('OBS %1', Help.Run('pedit', 2, 31, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53389 "NB7 T189"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_DeleteC2_GoTo_ReadDesc_GoToAgain_Returns()
    begin
        Error('OBS %1', Help.Run('pedit', 2, 32, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53390 "NB7 T190"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_ModifyC2_GoTo_ReadDesc_Returns()
    begin
        Error('OBS %1', Help.Run('pedit', 2, 33, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53391 "NB7 T191"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_DeleteC2_GoTo_ReadDesc_Ok_ListClose()
    begin
        Error('OBS %1', Help.RunCaught('pedit', 2, 34));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53392 "NB7 T192"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_GoTo_DeleteC2_GoToAgain_Ok_ListClose()
    begin
        Error('OBS %1', Help.RunCaught('pedit', 2, 35));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53393 "NB7 T193"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_GoTo_ReadDescThenCode_Ok()
    begin
        Error('OBS %1', Help.Run('pedit', 2, 36, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53394 "NB7 T194"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_GoTo_ReadCodeThenDesc_Ok()
    begin
        Error('OBS %1', Help.Run('pedit', 2, 37, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53395 "NB7 T195"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_GoTo_Ok_HandlerError()
    begin
        Error('OBS %1', Help.RunCaught('pedit', 2, 12));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53396 "NB7 T196"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_View3_GoTo_Ok_HandlerError()
    begin
        Error('OBS %1', Help.RunCaught('pview', 3, 12));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53397 "NB7 T197"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_GoTo_Cancel_QueryCloseError()
    begin
        Error('OBS %1', Help.Run('pedit', 2, 11, 'query', 'codes', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53398 "NB7 T198"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_GoTo_Cancel_ClosePageError()
    begin
        Error('OBS %1', Help.Run('pedit', 2, 11, 'close', 'codes', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53399 "NB7 T199"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_GoTo_Cancel_ConfirmUnhandled()
    begin
        Error('OBS %1', Help.Run('pedit', 2, 11, 'confirm', 'codes', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53400 "NB7 T200"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_View3_GoTo_Ok_QueryCloseError()
    begin
        Error('OBS %1', Help.Run('pview', 3, 8, 'query', 'codes', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53401 "NB7 T201"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_View3_GoTo_Ok_ClosePageError()
    begin
        Error('OBS %1', Help.Run('pview', 3, 8, 'close', 'codes', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53402 "NB7 T202"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_View3_GoTo_Ok_ConfirmUnhandled()
    begin
        Error('OBS %1', Help.Run('pview', 3, 8, 'confirm', 'codes', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53403 "NB7 T203"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_View2_GoTo_ReadDesc_Returns()
    begin
        Error('OBS %1', Help.Run('pview', 2, 41, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53404 "NB7 T204"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_GoToSecond_ReadDescriptionUncaught_Ok()
    begin
        Error('OBS %1', Help.RunCaught('pedit', 2, 13));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53405 "NB7 T205"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_View3_GoToSecond_ReadDescriptionUncaught_Ok()
    begin
        Error('OBS %1', Help.RunCaught('pview', 3, 13));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53406 "NB7 T206"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_GoToFirst_ReadCodeUncaught_Ok()
    begin
        Error('OBS %1', Help.RunCaught('pedit', 2, 17));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53407 "NB7 T207"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_View2_GoToSecond_ReadDescriptionUncaught_Ok()
    begin
        Error('OBS %1', Help.RunCaught('pview', 2, 13));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53408 "NB7 T208"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit3_GoTo_ReadDesc_Returns()
    begin
        Error('OBS %1', Help.Run('pedit', 3, 41, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53409 "NB7 T209"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_GoToFirst_ReadDesc_Returns()
    begin
        Error('OBS %1', Help.Run('pedit', 2, 42, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53410 "NB7 T210"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_GoTo_ReadCode_Close()
    begin
        Error('OBS %1', Help.Run('pedit', 2, 43, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53411 "NB7 T211"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit3_ReadCode_NoGoTo_Ok()
    begin
        Error('OBS %1', Help.Run('pedit', 3, 44, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53412 "NB7 T212"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_ReadCode_NoGoTo_Ok()
    begin
        Error('OBS %1', Help.Run('pedit', 2, 44, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53413 "NB7 T213"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_View3_GoToFirst_ReadDescription_Cancel()
    begin
        Error('OBS %1', Help.Run('pview', 3, 45, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53414 "NB7 T214"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_View2_GoToFirst_ReadDescription_Cancel()
    begin
        Error('OBS %1', Help.Run('pview', 2, 45, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53415 "NB7 T215"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit3_GoToFirst_ReadCode_Close()
    begin
        Error('OBS %1', Help.Run('pedit', 3, 46, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53416 "NB7 T216"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_UncaughtRead_NoGoTo()
    begin
        Error('OBS %1', Help.RunCaught('pedit', 2, 47));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53417 "NB7 T217"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit3_ModifyC2_GoToSecond_Cancel()
    begin
        Error('OBS %1', Help.Run('pedit', 3, 15, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53418 "NB7 T218"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_View2_ModifyC2_GoToSecond_Cancel()
    begin
        Error('OBS %1', Help.Run('pview', 2, 15, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53419 "NB7 T219"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_View3_ModifyC2_GoToSecond_Cancel()
    begin
        Error('OBS %1', Help.Run('pview', 3, 15, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53420 "NB7 T220"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_DeleteC2_Miss_GoToSecond_Ok_ListClose()
    begin
        Error('OBS %1', Help.RunCaught('pedit', 2, 48));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53421 "NB7 T221"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_GoToSecond_LowercaseMiss_Ok()
    begin
        Error('OBS %1', Help.Run('pedit', 2, 49, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53422 "NB7 T222"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_GoToFirstTwice_Ok()
    begin
        Error('OBS %1', Help.Run('pedit', 2, 50, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53423 "NB7 T223"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_GoToSecondTwice_Close()
    begin
        Error('OBS %1', Help.Run('pedit', 2, 51, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53424 "NB7 T224"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_GoToSecondTwice_Cancel()
    begin
        Error('OBS %1', Help.Run('pedit', 2, 52, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53425 "NB7 T225"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_GoToSecondTwice_Error()
    begin
        Error('OBS %1', Help.RunCaught('pedit', 2, 53));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53426 "NB7 T226"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_GoToSecondTwice_Returns_Veto()
    begin
        Error('OBS %1', Help.Run('pedit', 2, 54, 'veto', 'codes', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53427 "NB7 T227"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit3_GoToSecondTwice_Close()
    begin
        Error('OBS %1', Help.Run('pedit', 3, 51, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53428 "NB7 T228"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_GoToMissTwice_Close()
    begin
        Error('OBS %1', Help.Run('pedit', 2, 55, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53429 "NB7 T229"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help S";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Swap_ReadAlpha_GoToSecond_Ok()
    begin
        Error('OBS %1', Help.RunSwap(60));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes S")
    var
        Handlers: Codeunit "NB7 Help S";
    begin
        Handlers.ModalS(P);
    end;
}

codeunit 53430 "NB7 T230"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help S";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Swap_ReadCode_GoToSecond_Ok()
    begin
        Error('OBS %1', Help.RunSwap(61));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes S")
    var
        Handlers: Codeunit "NB7 Help S";
    begin
        Handlers.ModalS(P);
    end;
}

codeunit 53431 "NB7 T231"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit3_GoToFirstTwice_Ok()
    begin
        Error('OBS %1', Help.Run('pedit', 3, 50, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53432 "NB7 T232"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_View2_GoToFirstTwice_Ok()
    begin
        Error('OBS %1', Help.Run('pview', 2, 50, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53433 "NB7 T233"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_View3_GoToFirstTwice_Ok()
    begin
        Error('OBS %1', Help.Run('pview', 3, 50, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53434 "NB7 T234"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit3_GoToSecondTwice_Cancel()
    begin
        Error('OBS %1', Help.Run('pedit', 3, 52, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53435 "NB7 T235"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_View2_GoToSecondTwice_Error()
    begin
        Error('OBS %1', Help.RunCaught('pview', 2, 53));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53436 "NB7 T236"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_View3_GoToSecondTwice_Returns_Veto()
    begin
        Error('OBS %1', Help.Run('pview', 3, 54, 'veto', 'codes', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53437 "NB7 T237"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit3_GoToSecondTwice_Error()
    begin
        Error('OBS %1', Help.RunCaught('pedit', 3, 53));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53438 "NB7 T238"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_GoToFirstTwice_Error()
    begin
        Error('OBS %1', Help.RunCaught('pedit', 2, 56));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53439 "NB7 T239"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_GoToFirstTwice_Returns_Veto()
    begin
        Error('OBS %1', Help.Run('pedit', 2, 57, 'veto', 'codes', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53440 "NB7 T240"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_GoToC1ThenC2_Close()
    begin
        Error('OBS %1', Help.Run('pedit', 2, 62, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53441 "NB7 T241"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_GoToC2ThenC1_Cancel()
    begin
        Error('OBS %1', Help.Run('pedit', 2, 63, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53442 "NB7 T242"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_GoToC2ThenMiss_Close()
    begin
        Error('OBS %1', Help.Run('pedit', 2, 64, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53443 "NB7 T243"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_GoToC2ThenMiss_Cancel()
    begin
        Error('OBS %1', Help.Run('pedit', 2, 65, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53444 "NB7 T244"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_GoToThree_Ok()
    begin
        Error('OBS %1', Help.Run('pedit', 2, 66, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53445 "NB7 T245"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_GoToThree_Close()
    begin
        Error('OBS %1', Help.Run('pedit', 2, 67, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53446 "NB7 T246"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_GoToC2_ModifyC2_GoToC2_Cancel()
    begin
        Error('OBS %1', Help.Run('pedit', 2, 68, 'none', 'none', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53447 "NB7 T247"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_GoToC1ThenC2_Ok_ThenError()
    begin
        Error('OBS %1', Help.RunCaught('pedit', 2, 70));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53448 "NB7 T248"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_GoToC2Twice_Ok_ThenError()
    begin
        Error('OBS %1', Help.RunCaught('pedit', 2, 71));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53449 "NB7 T249"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_GoToC2Twice_UncaughtCode()
    begin
        Error('OBS %1', Help.RunCaught('pedit', 2, 72));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53450 "NB7 T250"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_GoToC2Twice_UncaughtDescription()
    begin
        Error('OBS %1', Help.RunCaught('pedit', 2, 73));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53451 "NB7 T251"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_GoToC2_DeleteC2_GoToC2_Error()
    begin
        Error('OBS %1', Help.RunCaught('pedit', 2, 74));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53452 "NB7 T252"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_GoToC2_DeleteC2_GoToC2_Veto()
    begin
        Error('OBS %1', Help.Run('pedit', 2, 75, 'veto', 'codes', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53453 "NB7 T253"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_GoToC2_ModifyC2_GoToC2_Error()
    begin
        Error('OBS %1', Help.RunCaught('pedit', 2, 76));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53454 "NB7 T254"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_GoToC2Twice_Error_Control()
    begin
        Error('OBS %1', Help.RunCaught('pedit', 2, 77));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53455 "NB7 T255"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit3_GoToC2_Unchanged_GoToC2_Ok()
    begin
        Error('OBS %1', Help.RunCaught('pedit', 3, 78));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53456 "NB7 T256"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit3_GoToC2_ModifyC2_GoToC2_Ok()
    begin
        Error('OBS %1', Help.RunCaught('pedit', 3, 79));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53457 "NB7 T257"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit3_GoToC2_DeleteC2_GoToC2_Ok()
    begin
        Error('OBS %1', Help.RunCaught('pedit', 3, 80));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53458 "NB7 T258"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_GoToC2_ModifyC2_GoToC2_Veto()
    begin
        Error('OBS %1', Help.Run('pedit', 2, 81, 'veto', 'codes', true));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53459 "NB7 T259"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_ModifyC2_C2ThenC1_Returns()
    begin
        Error('OBS %1', Help.RunCaught('pedit', 2, 100));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53460 "NB7 T260"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_ModifyC2_C2ThenC1_Ok()
    begin
        Error('OBS %1', Help.RunCaught('pedit', 2, 101));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53461 "NB7 T261"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_ModifyC2_C2ThenC1_Close()
    begin
        Error('OBS %1', Help.RunCaught('pedit', 2, 102));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53462 "NB7 T262"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_ModifyC2_C2ThenC2_Returns()
    begin
        Error('OBS %1', Help.RunCaught('pedit', 2, 103));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53463 "NB7 T263"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_ModifyC2_C2ThenC2_Ok()
    begin
        Error('OBS %1', Help.RunCaught('pedit', 2, 104));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53464 "NB7 T264"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_ModifyC2_C2ThenC2_Close()
    begin
        Error('OBS %1', Help.RunCaught('pedit', 2, 105));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53465 "NB7 T265"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_ModifyC2_C1ThenC2_Returns()
    begin
        Error('OBS %1', Help.RunCaught('pedit', 2, 106));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53466 "NB7 T266"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_ModifyC2_C1ThenC2_Ok()
    begin
        Error('OBS %1', Help.RunCaught('pedit', 2, 107));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53467 "NB7 T267"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_ModifyC2_C1ThenC2_Close()
    begin
        Error('OBS %1', Help.RunCaught('pedit', 2, 108));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53468 "NB7 T268"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_ModifyC2_MissThenC2_Returns()
    begin
        Error('OBS %1', Help.RunCaught('pedit', 2, 109));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53469 "NB7 T269"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_ModifyC2_MissThenC2_Ok()
    begin
        Error('OBS %1', Help.RunCaught('pedit', 2, 110));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53470 "NB7 T270"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_ModifyC2_MissThenC2_Close()
    begin
        Error('OBS %1', Help.RunCaught('pedit', 2, 111));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53471 "NB7 T271"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_DeleteC2_C2ThenC1_Returns()
    begin
        Error('OBS %1', Help.RunCaught('pedit', 2, 112));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53472 "NB7 T272"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_DeleteC2_C2ThenC1_Ok()
    begin
        Error('OBS %1', Help.RunCaught('pedit', 2, 113));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53473 "NB7 T273"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_DeleteC2_C2ThenC1_Close()
    begin
        Error('OBS %1', Help.RunCaught('pedit', 2, 114));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53474 "NB7 T274"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_DeleteC2_C2ThenC2_Returns()
    begin
        Error('OBS %1', Help.RunCaught('pedit', 2, 115));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53475 "NB7 T275"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_DeleteC2_C2ThenC2_Ok()
    begin
        Error('OBS %1', Help.RunCaught('pedit', 2, 116));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53476 "NB7 T276"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_DeleteC2_C2ThenC2_Close()
    begin
        Error('OBS %1', Help.RunCaught('pedit', 2, 117));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53477 "NB7 T277"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_DeleteC2_C1ThenC2_Returns()
    begin
        Error('OBS %1', Help.RunCaught('pedit', 2, 118));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53478 "NB7 T278"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_DeleteC2_C1ThenC2_Ok()
    begin
        Error('OBS %1', Help.RunCaught('pedit', 2, 119));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53479 "NB7 T279"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_DeleteC2_C1ThenC2_Close()
    begin
        Error('OBS %1', Help.RunCaught('pedit', 2, 120));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53480 "NB7 T280"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_DeleteC2_MissThenC2_Returns()
    begin
        Error('OBS %1', Help.RunCaught('pedit', 2, 121));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53481 "NB7 T281"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_DeleteC2_MissThenC2_Ok()
    begin
        Error('OBS %1', Help.RunCaught('pedit', 2, 122));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53482 "NB7 T282"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_DeleteC2_MissThenC2_Close()
    begin
        Error('OBS %1', Help.RunCaught('pedit', 2, 123));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53483 "NB7 T283"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_C1ThenMiss_DeletePickedFirst_Ok()
    begin
        Error('OBS %1', Help.RunCaught('pedit', 2, 124));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53484 "NB7 T284"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_C2ThenMiss_DeletePickedFirst_Ok()
    begin
        Error('OBS %1', Help.RunCaught('pedit', 2, 125));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53485 "NB7 T285"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_MissThenC1_DeletePickedFirst_Ok()
    begin
        Error('OBS %1', Help.RunCaught('pedit', 2, 126));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53486 "NB7 T286"
{
    Subtype = Test;

    var
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_C2ThenC1_Ok_WriteOtherTableBefore()
    var
        Row: Record "NB7 Row";
        Rl: Record "NB7 Code";
        Ot: Record "NB7 Code N";
        L: TestPage "NB7 List";
        Result: Text;
    begin
        Ot.DeleteAll();
        Rl.DeleteAll();
        Row.DeleteAll();
        Row."Code" := 'R1';
        Row.Name := 'start';
        Row.Insert();
        Rl."Code" := 'C1';
        Rl.Description := 'first';
        Rl.Insert();
        Rl."Code" := 'C2';
        Rl.Description := 'second';
        Rl.Insert();
        Commit();
        Cfg.Take();
        L.OpenEdit();
        L.First();
        L.Ref.Lookup();
        Result := Cfg.Take() + '| value=' + L.Ref.Value() + '| ';
        L.Close();
        Result += 'close ' + Cfg.Take() + '| host rows=' + Format(Row.Count()) + ' codes=' + Format(Rl.Count()) + ' other=' + Format(Ot.Count());
        if Row.Get('R1') then
            Result += ' R1.Ref=' + Row.Ref + ' R1.Name=' + Row.Name;
        Error('OBS %1', Result);
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Rl: Record "NB7 Code";
        Ot: Record "NB7 Code N";
        Co: Record Company;
    begin
        Ot.Init();
        Ot."Code" := 'X1';
        Ot.Insert();
        if P.GoToKey('C2') then;
        if P.GoToKey('C1') then;
        P.OK().Invoke();
    end;
}

codeunit 53487 "NB7 T287"
{
    Subtype = Test;

    var
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_C2ThenC1_Ok_WriteOtherTableBetween()
    var
        Row: Record "NB7 Row";
        Rl: Record "NB7 Code";
        Ot: Record "NB7 Code N";
        L: TestPage "NB7 List";
        Result: Text;
    begin
        Ot.DeleteAll();
        Rl.DeleteAll();
        Row.DeleteAll();
        Row."Code" := 'R1';
        Row.Name := 'start';
        Row.Insert();
        Rl."Code" := 'C1';
        Rl.Description := 'first';
        Rl.Insert();
        Rl."Code" := 'C2';
        Rl.Description := 'second';
        Rl.Insert();
        Commit();
        Cfg.Take();
        L.OpenEdit();
        L.First();
        L.Ref.Lookup();
        Result := Cfg.Take() + '| value=' + L.Ref.Value() + '| ';
        L.Close();
        Result += 'close ' + Cfg.Take() + '| host rows=' + Format(Row.Count()) + ' codes=' + Format(Rl.Count()) + ' other=' + Format(Ot.Count());
        if Row.Get('R1') then
            Result += ' R1.Ref=' + Row.Ref + ' R1.Name=' + Row.Name;
        Error('OBS %1', Result);
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Rl: Record "NB7 Code";
        Ot: Record "NB7 Code N";
        Co: Record Company;
    begin
        if P.GoToKey('C2') then;
        Ot.Init();
        Ot."Code" := 'X1';
        Ot.Insert();
        if P.GoToKey('C1') then;
        P.OK().Invoke();
    end;
}

codeunit 53488 "NB7 T288"
{
    Subtype = Test;

    var
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_C2ThenC1_Ok_WriteOtherTableAfter()
    var
        Row: Record "NB7 Row";
        Rl: Record "NB7 Code";
        Ot: Record "NB7 Code N";
        L: TestPage "NB7 List";
        Result: Text;
    begin
        Ot.DeleteAll();
        Rl.DeleteAll();
        Row.DeleteAll();
        Row."Code" := 'R1';
        Row.Name := 'start';
        Row.Insert();
        Rl."Code" := 'C1';
        Rl.Description := 'first';
        Rl.Insert();
        Rl."Code" := 'C2';
        Rl.Description := 'second';
        Rl.Insert();
        Commit();
        Cfg.Take();
        L.OpenEdit();
        L.First();
        L.Ref.Lookup();
        Result := Cfg.Take() + '| value=' + L.Ref.Value() + '| ';
        L.Close();
        Result += 'close ' + Cfg.Take() + '| host rows=' + Format(Row.Count()) + ' codes=' + Format(Rl.Count()) + ' other=' + Format(Ot.Count());
        if Row.Get('R1') then
            Result += ' R1.Ref=' + Row.Ref + ' R1.Name=' + Row.Name;
        Error('OBS %1', Result);
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Rl: Record "NB7 Code";
        Ot: Record "NB7 Code N";
        Co: Record Company;
    begin
        if P.GoToKey('C2') then;
        if P.GoToKey('C1') then;
        Ot.Init();
        Ot."Code" := 'X1';
        Ot.Insert();
        P.OK().Invoke();
    end;
}

codeunit 53489 "NB7 T289"
{
    Subtype = Test;

    var
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_C2ThenC1_Ok_ThenWriteOtherTable()
    var
        Row: Record "NB7 Row";
        Rl: Record "NB7 Code";
        Ot: Record "NB7 Code N";
        L: TestPage "NB7 List";
        Result: Text;
    begin
        Ot.DeleteAll();
        Rl.DeleteAll();
        Row.DeleteAll();
        Row."Code" := 'R1';
        Row.Name := 'start';
        Row.Insert();
        Rl."Code" := 'C1';
        Rl.Description := 'first';
        Rl.Insert();
        Rl."Code" := 'C2';
        Rl.Description := 'second';
        Rl.Insert();
        Commit();
        Cfg.Take();
        L.OpenEdit();
        L.First();
        L.Ref.Lookup();
        Result := Cfg.Take() + '| value=' + L.Ref.Value() + '| ';
        L.Close();
        Result += 'close ' + Cfg.Take() + '| host rows=' + Format(Row.Count()) + ' codes=' + Format(Rl.Count()) + ' other=' + Format(Ot.Count());
        if Row.Get('R1') then
            Result += ' R1.Ref=' + Row.Ref + ' R1.Name=' + Row.Name;
        Error('OBS %1', Result);
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Rl: Record "NB7 Code";
        Ot: Record "NB7 Code N";
        Co: Record Company;
    begin
        if P.GoToKey('C2') then;
        if P.GoToKey('C1') then;
        P.OK().Invoke();
        Ot.Init();
        Ot."Code" := 'X1';
        Ot.Insert();
    end;
}

codeunit 53490 "NB7 T290"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_C1ThenC2_Ok_ThenModifyC2()
    begin
        Error('OBS %1', Help.RunCaught('pedit', 2, 131));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53491 "NB7 T291"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_C1ThenC2_Ok_ThenInsertC3()
    begin
        Error('OBS %1', Help.RunCaught('pedit', 2, 132));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53492 "NB7 T292"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_C1ThenC2_Ok_ThenDeleteC1()
    begin
        Error('OBS %1', Help.RunCaught('pedit', 2, 133));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53493 "NB7 T293"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_C1ThenC2_Ok_ThenDeleteC2()
    begin
        Error('OBS %1', Help.RunCaught('pedit', 2, 134));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53494 "NB7 T294"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_MissThenC2_Ok_ThenModifyC2()
    begin
        Error('OBS %1', Help.RunCaught('pedit', 2, 135));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53495 "NB7 T295"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_MissThenC2_Ok_ThenInsertC3()
    begin
        Error('OBS %1', Help.RunCaught('pedit', 2, 136));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53496 "NB7 T296"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_MissThenC2_Ok_ThenDeleteC1()
    begin
        Error('OBS %1', Help.RunCaught('pedit', 2, 137));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53497 "NB7 T297"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_MissThenC2_Ok_ThenDeleteC2()
    begin
        Error('OBS %1', Help.RunCaught('pedit', 2, 138));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53498 "NB7 T298"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_DeleteC2_LowercaseThenC2_Ok()
    begin
        Error('OBS %1', Help.RunCaught('pedit', 2, 139));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53499 "NB7 T299"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_DeleteC2_LowercaseThenC2_Returns()
    begin
        Error('OBS %1', Help.RunCaught('pedit', 2, 140));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53500 "NB7 T300"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_DeleteC2_WrongTypeThenC2_Ok()
    begin
        Error('OBS %1', Help.RunCaught('pedit', 2, 141));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53501 "NB7 T301"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_DeleteC2_WrongTypeThenC2_Returns()
    begin
        Error('OBS %1', Help.RunCaught('pedit', 2, 142));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53502 "NB7 T302"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_DeleteC2_MissThenC2_OkNotInvoked()
    begin
        Error('OBS %1', Help.RunCaught('pedit', 2, 143));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53503 "NB7 T303"
{
    Subtype = Test;

    var
        Help: Codeunit "NB7 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_DeleteC2_MissThenC2_CancelNotInvoked()
    begin
        Error('OBS %1', Help.RunCaught('pedit', 2, 144));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Handlers: Codeunit "NB7 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 53504 "NB7 T304"
{
    Subtype = Test;

    var
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_C1ThenC2_Ok_ModifyOriginRowBefore()
    var
        Row: Record "NB7 Row";
        Rl: Record "NB7 Code";
        L: TestPage "NB7 List";
        Result: Text;
    begin
        Rl.DeleteAll();
        Row.DeleteAll();
        Row."Code" := 'R1';
        Row.Name := 'start';
        Row.Insert();
        Commit();
        Rl."Code" := 'C1';
        Rl.Description := 'first';
        Rl.Insert();
        Rl."Code" := 'C2';
        Rl.Description := 'second';
        Rl.Insert();
        Commit();
        Cfg.Take();
        L.OpenEdit();
        L.First();
        L.Ref.Lookup();
        Result := Cfg.Take() + '| value=' + L.Ref.Value() + '| ';
        L.Close();
        Result += 'close ' + Cfg.Take() + '| host rows=' + Format(Row.Count()) + ' codes=' + Format(Rl.Count());
        if Row.Get('R1') then
            Result += ' R1.Ref=' + Row.Ref + ' R1.Name=' + Row.Name;
        Error('OBS %1', Result);
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Rl: Record "NB7 Code";
        Rw: Record "NB7 Row";
    begin
        Rw.Get('R1');
        Rw.Name := 'changed';
        Rw.Modify();
        if P.GoToKey('C1') then;
        if P.GoToKey('C2') then;
        P.OK().Invoke();
    end;
}

codeunit 53505 "NB7 T305"
{
    Subtype = Test;

    var
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_C1ThenC2_Ok_ModifyOriginRowBetween()
    var
        Row: Record "NB7 Row";
        Rl: Record "NB7 Code";
        L: TestPage "NB7 List";
        Result: Text;
    begin
        Rl.DeleteAll();
        Row.DeleteAll();
        Row."Code" := 'R1';
        Row.Name := 'start';
        Row.Insert();
        Commit();
        Rl."Code" := 'C1';
        Rl.Description := 'first';
        Rl.Insert();
        Rl."Code" := 'C2';
        Rl.Description := 'second';
        Rl.Insert();
        Commit();
        Cfg.Take();
        L.OpenEdit();
        L.First();
        L.Ref.Lookup();
        Result := Cfg.Take() + '| value=' + L.Ref.Value() + '| ';
        L.Close();
        Result += 'close ' + Cfg.Take() + '| host rows=' + Format(Row.Count()) + ' codes=' + Format(Rl.Count());
        if Row.Get('R1') then
            Result += ' R1.Ref=' + Row.Ref + ' R1.Name=' + Row.Name;
        Error('OBS %1', Result);
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Rl: Record "NB7 Code";
        Rw: Record "NB7 Row";
    begin
        if P.GoToKey('C1') then;
        Rw.Get('R1');
        Rw.Name := 'changed';
        Rw.Modify();
        if P.GoToKey('C2') then;
        P.OK().Invoke();
    end;
}

codeunit 53506 "NB7 T306"
{
    Subtype = Test;

    var
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_C1ThenC2_Ok_ModifyOriginRowAfter()
    var
        Row: Record "NB7 Row";
        Rl: Record "NB7 Code";
        L: TestPage "NB7 List";
        Result: Text;
    begin
        Rl.DeleteAll();
        Row.DeleteAll();
        Row."Code" := 'R1';
        Row.Name := 'start';
        Row.Insert();
        Commit();
        Rl."Code" := 'C1';
        Rl.Description := 'first';
        Rl.Insert();
        Rl."Code" := 'C2';
        Rl.Description := 'second';
        Rl.Insert();
        Commit();
        Cfg.Take();
        L.OpenEdit();
        L.First();
        L.Ref.Lookup();
        Result := Cfg.Take() + '| value=' + L.Ref.Value() + '| ';
        L.Close();
        Result += 'close ' + Cfg.Take() + '| host rows=' + Format(Row.Count()) + ' codes=' + Format(Rl.Count());
        if Row.Get('R1') then
            Result += ' R1.Ref=' + Row.Ref + ' R1.Name=' + Row.Name;
        Error('OBS %1', Result);
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Rl: Record "NB7 Code";
        Rw: Record "NB7 Row";
    begin
        if P.GoToKey('C1') then;
        if P.GoToKey('C2') then;
        Rw.Get('R1');
        Rw.Name := 'changed';
        Rw.Modify();
        P.OK().Invoke();
    end;
}

codeunit 53507 "NB7 T307"
{
    Subtype = Test;

    var
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_C1ThenC2_Ok_DeleteOriginRowBefore()
    var
        Row: Record "NB7 Row";
        Rl: Record "NB7 Code";
        L: TestPage "NB7 List";
        Result: Text;
    begin
        Rl.DeleteAll();
        Row.DeleteAll();
        Row."Code" := 'R1';
        Row.Name := 'start';
        Row.Insert();
        Commit();
        Rl."Code" := 'C1';
        Rl.Description := 'first';
        Rl.Insert();
        Rl."Code" := 'C2';
        Rl.Description := 'second';
        Rl.Insert();
        Commit();
        Cfg.Take();
        L.OpenEdit();
        L.First();
        L.Ref.Lookup();
        Result := Cfg.Take() + '| value=' + L.Ref.Value() + '| ';
        L.Close();
        Result += 'close ' + Cfg.Take() + '| host rows=' + Format(Row.Count()) + ' codes=' + Format(Rl.Count());
        if Row.Get('R1') then
            Result += ' R1.Ref=' + Row.Ref + ' R1.Name=' + Row.Name;
        Error('OBS %1', Result);
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Rl: Record "NB7 Code";
        Rw: Record "NB7 Row";
    begin
        Rw.Get('R1');
        Rw.Delete();
        if P.GoToKey('C1') then;
        if P.GoToKey('C2') then;
        P.OK().Invoke();
    end;
}

codeunit 53508 "NB7 T308"
{
    Subtype = Test;

    var
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_C1ThenC2_Ok_DeleteOriginRowBetween()
    var
        Row: Record "NB7 Row";
        Rl: Record "NB7 Code";
        L: TestPage "NB7 List";
        Result: Text;
    begin
        Rl.DeleteAll();
        Row.DeleteAll();
        Row."Code" := 'R1';
        Row.Name := 'start';
        Row.Insert();
        Commit();
        Rl."Code" := 'C1';
        Rl.Description := 'first';
        Rl.Insert();
        Rl."Code" := 'C2';
        Rl.Description := 'second';
        Rl.Insert();
        Commit();
        Cfg.Take();
        L.OpenEdit();
        L.First();
        L.Ref.Lookup();
        Result := Cfg.Take() + '| value=' + L.Ref.Value() + '| ';
        L.Close();
        Result += 'close ' + Cfg.Take() + '| host rows=' + Format(Row.Count()) + ' codes=' + Format(Rl.Count());
        if Row.Get('R1') then
            Result += ' R1.Ref=' + Row.Ref + ' R1.Name=' + Row.Name;
        Error('OBS %1', Result);
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Rl: Record "NB7 Code";
        Rw: Record "NB7 Row";
    begin
        if P.GoToKey('C1') then;
        Rw.Get('R1');
        Rw.Delete();
        if P.GoToKey('C2') then;
        P.OK().Invoke();
    end;
}

codeunit 53509 "NB7 T309"
{
    Subtype = Test;

    var
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_C1ThenC2_Ok_DeleteOriginRowAfter()
    var
        Row: Record "NB7 Row";
        Rl: Record "NB7 Code";
        L: TestPage "NB7 List";
        Result: Text;
    begin
        Rl.DeleteAll();
        Row.DeleteAll();
        Row."Code" := 'R1';
        Row.Name := 'start';
        Row.Insert();
        Commit();
        Rl."Code" := 'C1';
        Rl.Description := 'first';
        Rl.Insert();
        Rl."Code" := 'C2';
        Rl.Description := 'second';
        Rl.Insert();
        Commit();
        Cfg.Take();
        L.OpenEdit();
        L.First();
        L.Ref.Lookup();
        Result := Cfg.Take() + '| value=' + L.Ref.Value() + '| ';
        L.Close();
        Result += 'close ' + Cfg.Take() + '| host rows=' + Format(Row.Count()) + ' codes=' + Format(Rl.Count());
        if Row.Get('R1') then
            Result += ' R1.Ref=' + Row.Ref + ' R1.Name=' + Row.Name;
        Error('OBS %1', Result);
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Rl: Record "NB7 Code";
        Rw: Record "NB7 Row";
    begin
        if P.GoToKey('C1') then;
        if P.GoToKey('C2') then;
        Rw.Get('R1');
        Rw.Delete();
        P.OK().Invoke();
    end;
}

codeunit 53510 "NB7 T310"
{
    Subtype = Test;

    var
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_RollbackInHandler_C1ThenC2_Returns()
    var
        Row: Record "NB7 Row";
        Rl: Record "NB7 Code";
        L: TestPage "NB7 List";
        Result: Text;
    begin
        Rl.DeleteAll();
        Row.DeleteAll();
        Row."Code" := 'R1';
        Row.Name := 'start';
        Row.Insert();
        Commit();
        Rl."Code" := 'C1';
        Rl.Description := 'first';
        Rl.Insert();
        Rl."Code" := 'C2';
        Rl.Description := 'second';
        Rl.Insert();
        Cfg.Take();
        L.OpenEdit();
        L.First();
        L.Ref.Lookup();
        Result := Cfg.Take() + '| value=' + L.Ref.Value() + '| ';
        L.Close();
        Result += 'close ' + Cfg.Take() + '| host rows=' + Format(Row.Count()) + ' codes=' + Format(Rl.Count());
        if Row.Get('R1') then
            Result += ' R1.Ref=' + Row.Ref + ' R1.Name=' + Row.Name;
        Error('OBS %1', Result);
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Rl: Record "NB7 Code";
        Rw: Record "NB7 Row";
    begin
        Rl.Get('C2');
        Rl.Delete();
        Cfg.Add('deleted, rows=' + Format(Rl.Count()));
        asserterror Error('rollback');
        ClearLastError();
        Cfg.Add('rolled back, rows=' + Format(Rl.Count()));
        Cfg.Add('goto C1=' + Format(P.GoToKey('C1')));
        Cfg.Add('goto C2=' + Format(P.GoToKey('C2')));
    end;
}

codeunit 53511 "NB7 T311"
{
    Subtype = Test;

    var
        Cfg: Codeunit "NB7 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit2_RollbackInHandler_C1ThenC2_Ok()
    var
        Row: Record "NB7 Row";
        Rl: Record "NB7 Code";
        L: TestPage "NB7 List";
        Result: Text;
    begin
        Rl.DeleteAll();
        Row.DeleteAll();
        Row."Code" := 'R1';
        Row.Name := 'start';
        Row.Insert();
        Commit();
        Rl."Code" := 'C1';
        Rl.Description := 'first';
        Rl.Insert();
        Rl."Code" := 'C2';
        Rl.Description := 'second';
        Rl.Insert();
        Cfg.Take();
        L.OpenEdit();
        L.First();
        L.Ref.Lookup();
        Result := Cfg.Take() + '| value=' + L.Ref.Value() + '| ';
        L.Close();
        Result += 'close ' + Cfg.Take() + '| host rows=' + Format(Row.Count()) + ' codes=' + Format(Rl.Count());
        if Row.Get('R1') then
            Result += ' R1.Ref=' + Row.Ref + ' R1.Name=' + Row.Name;
        Error('OBS %1', Result);
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB7 Codes")
    var
        Rl: Record "NB7 Code";
        Rw: Record "NB7 Row";
    begin
        Rl.Get('C2');
        Rl.Delete();
        Cfg.Add('deleted, rows=' + Format(Rl.Count()));
        asserterror Error('rollback');
        ClearLastError();
        Cfg.Add('rolled back, rows=' + Format(Rl.Count()));
        Cfg.Add('goto C1=' + Format(P.GoToKey('C1')));
        Cfg.Add('goto C2=' + Format(P.GoToKey('C2')));
        P.OK().Invoke();
    end;
}
