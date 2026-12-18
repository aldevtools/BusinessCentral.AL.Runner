codeunit 52201 "NB3 T01"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit_Ok()
    begin
        Error('OBS %1', Help.Look('edit', 'P', 1, 'none', '', 2));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes P")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 52202 "NB3 T02"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit_Returns()
    begin
        Error('OBS %1', Help.Look('edit', 'P', 0, 'none', '', 2));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes P")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 52203 "NB3 T03"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure K_Edit_Ok()
    begin
        Error('OBS %1', Help.Look('edit', 'K', 1, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes K")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalK(P);
    end;
}

codeunit 52204 "NB3 T04"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_Edit_Ok()
    begin
        Error('OBS %1', Help.Look('edit', 'Bare', 1, 'none', '', 2));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes Bare")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalBare(P);
    end;
}

codeunit 52205 "NB3 T05"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_Edit_Ok_ThreeRows()
    begin
        Error('OBS %1', Help.Look('edit', 'Bare', 1, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes Bare")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalBare(P);
    end;
}

codeunit 52206 "NB3 T06"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_Edit_Returns()
    begin
        Error('OBS %1', Help.Look('edit', 'Bare', 0, 'none', '', 2));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes Bare")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalBare(P);
    end;
}

codeunit 52207 "NB3 T07"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_Edit_Cancel()
    begin
        Error('OBS %1', Help.Look('edit', 'Bare', 2, 'none', '', 2));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes Bare")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalBare(P);
    end;
}

codeunit 52208 "NB3 T08"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_Edit_Close()
    begin
        Error('OBS %1', Help.Look('edit', 'Bare', 3, 'none', '', 2));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes Bare")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalBare(P);
    end;
}

codeunit 52209 "NB3 T09"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_Edit_GoToSecondClose()
    begin
        Error('OBS %1', Help.Look('edit', 'Bare', 11, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes Bare")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalBare(P);
    end;
}

codeunit 52210 "NB3 T10"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_Edit_GoToSecondOk()
    begin
        Error('OBS %1', Help.Look('edit', 'Bare', 8, 'none', '', 2));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes Bare")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalBare(P);
    end;
}

codeunit 52211 "NB3 T11"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_Edit_Ok_FourRows()
    begin
        Error('OBS %1', Help.Look('edit', 'Bare', 1, 'none', '', 4));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes Bare")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalBare(P);
    end;
}

codeunit 52212 "NB3 T12"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure A_Edit_Ok()
    begin
        Error('OBS %1', Help.Look('edit', 'A', 1, 'none', '', 2));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes A")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalA(P);
    end;
}

codeunit 52213 "NB3 T13"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure D_Edit_Ok()
    begin
        Error('OBS %1', Help.Look('edit', 'D', 1, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes D")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalD(P);
    end;
}

codeunit 52214 "NB3 T14"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_View_GoToSecondOk()
    begin
        Error('OBS %1', Help.Look('view', 'P', 8, 'none', '', 2));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes P")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 52215 "NB3 T15"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_View_Cancel_VetoAlways()
    begin
        Error('OBS %1', Help.Look('view', 'P', 2, 'veto', '', 2));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes P")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 52216 "NB3 T16"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_View_Close_VetoOnce()
    begin
        Error('OBS %1', Help.Look('view', 'P', 3, 'vetoonce', '', 2));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes P")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 52217 "NB3 T17"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_View_Ok_VetoOnce()
    begin
        Error('OBS %1', Help.Look('view', 'P', 1, 'vetoonce', '', 2));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes P")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 52218 "NB3 T18"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure A_Edit_Cancel_VetoAlways()
    begin
        Error('OBS %1', Help.Look('edit', 'A', 2, 'veto', '', 2));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes A")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalA(P);
    end;
}

codeunit 52219 "NB3 T19"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure A_Edit_Close_VetoOnce()
    begin
        Error('OBS %1', Help.Look('edit', 'A', 3, 'vetoonce', '', 2));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes A")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalA(P);
    end;
}

codeunit 52220 "NB3 T20"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure D_Edit_Returns_VetoAlways()
    begin
        Error('OBS %1', Help.Look('edit', 'D', 0, 'veto', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes D")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalD(P);
    end;
}

codeunit 52221 "NB3 T21"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure D_Edit_Ok_VetoOnce()
    begin
        Error('OBS %1', Help.Look('edit', 'D', 1, 'vetoonce', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes D")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalD(P);
    end;
}

codeunit 52222 "NB3 T22"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure G_Edit_Returns_VetoAlways()
    begin
        Error('OBS %1', Help.Look('edit', 'G', 0, 'veto', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes G")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalG(P);
    end;
}

codeunit 52223 "NB3 T23"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit_Held_Ok_VetoOnce()
    begin
        Error('OBS %1', Help.Look('edit', 'P', 1, 'vetoonce', 'C2', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes P")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 52224 "NB3 T24"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit_GoToSecondOk_VetoOnce()
    begin
        Error('OBS %1', Help.Look('edit', 'P', 8, 'vetoonce', '', 2));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes P")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 52225 "NB3 T25"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure G_Edit_Cancel()
    begin
        Error('OBS %1', Help.Look('edit', 'G', 2, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes G")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalG(P);
    end;
}

codeunit 52226 "NB3 T26"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure G_Edit_Close()
    begin
        Error('OBS %1', Help.Look('edit', 'G', 3, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes G")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalG(P);
    end;
}

codeunit 52227 "NB3 T27"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure G_Edit_GoToSecond()
    begin
        Error('OBS %1', Help.Look('edit', 'G', 9, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes G")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalG(P);
    end;
}

codeunit 52228 "NB3 T28"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure D_Edit_Held_GoToSecondOk()
    begin
        Error('OBS %1', Help.Look('edit', 'D', 8, 'none', 'C2', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes D")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalD(P);
    end;
}

codeunit 52229 "NB3 T29"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure D_Edit_Held_Cancel()
    begin
        Error('OBS %1', Help.Look('edit', 'D', 2, 'none', 'C2', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes D")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalD(P);
    end;
}

codeunit 52230 "NB3 T30"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure E_Edit_Ok()
    begin
        Error('OBS %1', Help.Look('edit', 'E', 1, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes E")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalE(P);
    end;
}

codeunit 52231 "NB3 T31"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure E_Edit_Cancel()
    begin
        Error('OBS %1', Help.Look('edit', 'E', 2, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes E")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalE(P);
    end;
}

codeunit 52232 "NB3 T32"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure E_Edit_Close()
    begin
        Error('OBS %1', Help.Look('edit', 'E', 3, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes E")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalE(P);
    end;
}

codeunit 52233 "NB3 T33"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure A_Card_Close()
    begin
        Error('OBS %1', Help.Look('card', 'A', 3, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes A")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalA(P);
    end;
}

codeunit 52234 "NB3 T34"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure D_Card_GoToSecondOk()
    begin
        Error('OBS %1', Help.Look('card', 'D', 8, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes D")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalD(P);
    end;
}

codeunit 52235 "NB3 T35"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure K_Edit_Cancel()
    begin
        Error('OBS %1', Help.Look('edit', 'K', 2, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes K")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalK(P);
    end;
}

codeunit 52236 "NB3 T36"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure D_Edit_Returns_QueryError()
    begin
        Error('OBS %1', Help.Look('edit', 'D', 0, 'query', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes D")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalD(P);
    end;
}

codeunit 52237 "NB3 T37"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure D_Edit_Ok_ClosePageError()
    begin
        Error('OBS %1', Help.Look('edit', 'D', 1, 'close', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes D")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalD(P);
    end;
}

codeunit 52238 "NB3 T38"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure G_Edit_Ok_ClosePageError()
    begin
        Error('OBS %1', Help.Look('edit', 'G', 1, 'close', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes G")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalG(P);
    end;
}

codeunit 52239 "NB3 T39"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure A_Edit_Cancel_ClosePageError()
    begin
        Error('OBS %1', Help.Look('edit', 'A', 2, 'close', '', 2));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes A")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalA(P);
    end;
}

codeunit 52240 "NB3 T40"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure A_Edit_Returns_ClosePageError()
    begin
        Error('OBS %1', Help.Look('edit', 'A', 0, 'close', '', 2));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes A")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalA(P);
    end;
}

codeunit 52241 "NB3 T41"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure D_Card_Ok_ClosePageError()
    begin
        Error('OBS %1', Help.Look('card', 'D', 1, 'close', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes D")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalD(P);
    end;
}

codeunit 52242 "NB3 T42"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit_Cancel_ClosePageError()
    begin
        Error('OBS %1', Help.Look('edit', 'P', 2, 'close', '', 2));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes P")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 52243 "NB3 T43"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit_Returns_ClosePageError()
    begin
        Error('OBS %1', Help.Look('edit', 'P', 0, 'close', '', 2));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes P")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 52244 "NB3 T44"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure Dmod_Edit_Ok()
    begin
        Error('OBS %1', Help.Look('edit', 'Dmod', 1, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes Dmod")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalDmod(P);
    end;
}

codeunit 52245 "NB3 T45"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure Pother_Edit_Ok()
    begin
        Error('OBS %1', Help.Look('edit', 'Pother', 1, 'none', '', 2));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes Pother")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalPother(P);
    end;
}

codeunit 52246 "NB3 T46"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure Eother_Edit_Ok()
    begin
        Error('OBS %1', Help.Look('edit', 'Eother', 1, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes Eother")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalEother(P);
    end;
}

codeunit 52247 "NB3 T47"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure Pvar_Edit_Ok()
    begin
        Error('OBS %1', Help.Look('edit', 'Pvar', 1, 'none', '', 2));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes Pvar")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalPvar(P);
    end;
}

codeunit 52248 "NB3 T48"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure Nolog_Edit_Ok()
    begin
        Error('OBS %1', Help.Look('edit', 'Nolog', 1, 'none', '', 2));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes Nolog")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalNolog(P);
    end;
}

codeunit 52249 "NB3 T49"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_RecOrigin_Ok()
    begin
        Error('OBS %1', Help.Look('rec', 'P', 1, 'none', '', 2));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes P")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 52250 "NB3 T50"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure A_Edit_HandlerError()
    begin
        Error('OBS %1', Help.Look('edit', 'A', 4, 'none', '', 2));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes A")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalA(P);
    end;
}

codeunit 52251 "NB3 T51"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_Edit_HandlerError()
    begin
        Error('OBS %1', Help.Look('edit', 'Bare', 4, 'none', '', 2));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes Bare")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalBare(P);
    end;
}

codeunit 52252 "NB3 T52"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure B_Edit_HandlerError()
    begin
        Error('OBS %1', Help.Look('edit', 'B', 4, 'none', '', 2));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes B")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalB(P);
    end;
}

codeunit 52253 "NB3 T53"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit_HandlerError()
    begin
        Error('OBS %1', Help.Look('edit', 'P', 4, 'none', '', 2));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes P")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 52254 "NB3 T54"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure D_Edit_HandlerError()
    begin
        Error('OBS %1', Help.Look('edit', 'D', 4, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes D")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalD(P);
    end;
}

codeunit 52255 "NB3 T55"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure A_Edit_OkThenError_Veto()
    begin
        Error('OBS %1', Help.Look('edit', 'A', 5, 'veto', '', 2));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes A")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalA(P);
    end;
}

codeunit 52256 "NB3 T56"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit_OkThenError_VetoOnce()
    begin
        Error('OBS %1', Help.Look('edit', 'P', 5, 'vetoonce', '', 2));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes P")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 52257 "NB3 T57"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit_Ok_OneRow()
    begin
        Error('OBS %1', Help.Look('edit', 'P', 1, 'none', '', 1));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes P")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 52258 "NB3 T58"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit_Ok_ThreeRows()
    begin
        Error('OBS %1', Help.Look('edit', 'P', 1, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes P")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 52259 "NB3 T59"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit_Ok_FourRows()
    begin
        Error('OBS %1', Help.Look('edit', 'P', 1, 'none', '', 4));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes P")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 52260 "NB3 T60"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit_Ok_ZeroRows()
    begin
        Error('OBS %1', Help.Look('edit', 'P', 1, 'none', '', 0));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes P")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 52261 "NB3 T61"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure A_Edit_Ok_ThreeRows()
    begin
        Error('OBS %1', Help.Look('edit', 'A', 1, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes A")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalA(P);
    end;
}

codeunit 52262 "NB3 T62"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure D_Edit_Ok_TwoRows()
    begin
        Error('OBS %1', Help.Look('edit', 'D', 1, 'none', '', 2));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes D")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalD(P);
    end;
}

codeunit 52263 "NB3 T63"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_View_Returns_QueryMessage()
    begin
        Error('OBS %1', Help.Look('view', 'P', 0, 'query', '', 2));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes P")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 52264 "NB3 T64"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H,M')]
    procedure P_View_Returns_QueryMessageHandled()
    begin
        Error('OBS %1', Help.Look('view', 'P', 0, 'query', '', 2));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes P")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalP(P);
    end;

    [MessageHandler]
    procedure M(Msg: Text[1024])
    begin
        Cfg.Add('M:' + Msg);
    end;
}

codeunit 52265 "NB3 T65"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_View_Ok_QueryMessage()
    begin
        Error('OBS %1', Help.Look('view', 'P', 1, 'query', '', 2));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes P")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 52266 "NB3 T66"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H,M')]
    procedure P_View_Ok_QueryMessageHandled()
    begin
        Error('OBS %1', Help.Look('view', 'P', 1, 'query', '', 2));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes P")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalP(P);
    end;

    [MessageHandler]
    procedure M(Msg: Text[1024])
    begin
        Cfg.Add('M:' + Msg);
    end;
}

codeunit 52267 "NB3 T67"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_NewRow_Ok()
    begin
        Error('OBS %1', Help.Look('new', 'P', 1, 'none', '', 2));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes P")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 52268 "NB3 T68"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_NewRow_Cancel()
    begin
        Error('OBS %1', Help.Look('new', 'P', 2, 'none', '', 2));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes P")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 52269 "NB3 T69"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_NewRow_Returns()
    begin
        Error('OBS %1', Help.Look('new', 'P', 0, 'none', '', 2));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes P")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 52270 "NB3 T70"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure D_Edit_GoToSecondOk_Changed()
    begin
        Error('OBS %1', Help.Look('edit', 'D', 12, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes D")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalD(P);
    end;
}

codeunit 52271 "NB3 T71"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure D_Edit_GoToSecondOk_Deleted()
    begin
        Error('OBS %1', Help.Look('edit', 'D', 13, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes D")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalD(P);
    end;
}

codeunit 52272 "NB3 T72"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit_GoToSecondOk_Changed()
    begin
        Error('OBS %1', Help.Look('edit', 'P', 12, 'none', '', 2));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes P")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 52273 "NB3 T73"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit_GoToSecondOk_Deleted()
    begin
        Error('OBS %1', Help.Look('edit', 'P', 13, 'none', '', 2));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes P")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 52274 "NB3 T74"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure Pext_Edit_Ok()
    begin
        Error('OBS %1', Help.Look('edit', 'Pext', 1, 'none', '', 2));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes Pext")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalPext(P);
    end;
}

codeunit 52275 "NB3 T75"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure Pext_Edit_Returns()
    begin
        Error('OBS %1', Help.Look('edit', 'Pext', 0, 'none', '', 2));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes Pext")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalPext(P);
    end;
}

codeunit 52276 "NB3 T76"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure Dhelp_Edit_Ok()
    begin
        Error('OBS %1', Help.Look('edit', 'Dhelp', 1, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes Dhelp")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalDhelp(P);
    end;
}

codeunit 52277 "NB3 T77"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure Dhelp_Edit_Returns()
    begin
        Error('OBS %1', Help.Look('edit', 'Dhelp', 0, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes Dhelp")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalDhelp(P);
    end;
}

codeunit 52278 "NB3 T78"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure Dprop_Edit_Ok()
    begin
        Error('OBS %1', Help.Look('edit', 'Dprop', 1, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes Dprop")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalDprop(P);
    end;
}

codeunit 52279 "NB3 T79"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure Dprop_Edit_Returns()
    begin
        Error('OBS %1', Help.Look('edit', 'Dprop', 0, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes Dprop")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalDprop(P);
    end;
}

codeunit 52280 "NB3 T80"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure Bareprop_Edit_Ok()
    begin
        Error('OBS %1', Help.Look('edit', 'Bareprop', 1, 'none', '', 2));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes Bareprop")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalBareprop(P);
    end;
}

codeunit 52281 "NB3 T81"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure Bareprop_Edit_Close()
    begin
        Error('OBS %1', Help.Look('edit', 'Bareprop', 3, 'none', '', 2));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes Bareprop")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalBareprop(P);
    end;
}

codeunit 52282 "NB3 T82"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure Kval_Edit_Ok()
    begin
        Error('OBS %1', Help.Look('edit', 'Kval', 1, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes Kval")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalKval(P);
    end;
}

codeunit 52283 "NB3 T83"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure Kval_Edit_Close()
    begin
        Error('OBS %1', Help.Look('edit', 'Kval', 3, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes Kval")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalKval(P);
    end;
}

codeunit 52284 "NB3 T84"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure D_Edit_GoToKeyMissing()
    begin
        Error('OBS %1', Help.Look('edit', 'D', 14, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes D")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalD(P);
    end;
}

codeunit 52285 "NB3 T85"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure A_Card_Ok_VetoOnce()
    begin
        Error('OBS %1', Help.Look('card', 'A', 1, 'vetoonce', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes A")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalA(P);
    end;
}

codeunit 52286 "NB3 T86"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";
        Cfg: Codeunit "NB3 Cfg";

    [Test]
    [HandlerFunctions('H')]
    procedure D_Card_Returns_VetoAlways()
    begin
        Error('OBS %1', Help.Look('card', 'D', 0, 'veto', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes D")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalD(P);
    end;
}

codeunit 52287 "NB3 T87"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_Edit_Close_FiveRows()
    begin
        Error('OBS %1', Help.Look('edit', 'Bare', 3, 'none', '', 5));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes Bare")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalBare(P);
    end;
}

codeunit 52288 "NB3 T88"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_Edit_Close_HeldFirst()
    begin
        Error('OBS %1', Help.Look('edit', 'Bare', 3, 'none', 'C1', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes Bare")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalBare(P);
    end;
}

codeunit 52289 "NB3 T89"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_Edit_HandlerError_HeldNoRow()
    begin
        Error('OBS %1', Help.Look('edit', 'Bare', 4, 'none', 'C9', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes Bare")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalBare(P);
    end;
}

codeunit 52290 "NB3 T90"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_Edit_OkThenError()
    begin
        Error('OBS %1', Help.Look('edit', 'Bare', 5, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes Bare")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalBare(P);
    end;
}

codeunit 52291 "NB3 T91"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_Edit_Close_ThreeRows()
    begin
        Error('OBS %1', Help.Look('edit', 'Bare', 3, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes Bare")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalBare(P);
    end;
}

codeunit 52292 "NB3 T92"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_Edit_Close_ZeroRows()
    begin
        Error('OBS %1', Help.Look('edit', 'Bare', 3, 'none', '', 0));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes Bare")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalBare(P);
    end;
}

codeunit 52293 "NB3 T93"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure B_Edit_Returns_QueryCloseError()
    begin
        Error('OBS %1', Help.Look('edit', 'B', 0, 'query', '', 2));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes B")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalB(P);
    end;
}

codeunit 52294 "NB3 T94"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure D_Edit_Returns_ClosePageError()
    begin
        Error('OBS %1', Help.Look('edit', 'D', 0, 'close', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes D")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalD(P);
    end;
}

codeunit 52295 "NB3 T95"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure D_Edit_Returns_QueryCloseError()
    begin
        Error('OBS %1', Help.Look('edit', 'D', 0, 'query', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes D")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalD(P);
    end;
}

codeunit 52296 "NB3 T96"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure D_Edit_Ok_QueryCloseError()
    begin
        Error('OBS %1', Help.Look('edit', 'D', 1, 'query', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes D")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalD(P);
    end;
}

codeunit 52297 "NB3 T97"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit_GoToSecondOk_Changed_ThreeRows()
    begin
        Error('OBS %1', Help.Look('edit', 'P', 12, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes P")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 52298 "NB3 T98"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit_GoToSecondOk_Deleted_ThreeRows()
    begin
        Error('OBS %1', Help.Look('edit', 'P', 13, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes P")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 52299 "NB3 T99"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit_Held_GoToSecondOk_Deleted()
    begin
        Error('OBS %1', Help.Look('edit', 'P', 13, 'none', 'C2', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes P")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 52300 "NB3 T100"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_Edit_Held_GoToSecondOk_Changed()
    begin
        Error('OBS %1', Help.Look('edit', 'P', 12, 'none', 'C2', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes P")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 52301 "NB3 T101"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure A_Edit_GoToSecondOk_Changed()
    begin
        Error('OBS %1', Help.Look('edit', 'A', 12, 'none', '', 2));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes A")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalA(P);
    end;
}

codeunit 52302 "NB3 T102"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure A_Edit_GoToKeyMissing()
    begin
        Error('OBS %1', Help.Look('edit', 'A', 14, 'none', '', 2));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes A")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalA(P);
    end;
}

codeunit 52303 "NB3 T103"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure A_Card_TwoRows_Ok_VetoOnce()
    begin
        Error('OBS %1', Help.Look('card', 'A', 1, 'vetoonce', '', 2));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes A")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalA(P);
    end;
}

codeunit 52304 "NB3 T104"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure A_Card_TwoRows_Cancel_VetoAlways()
    begin
        Error('OBS %1', Help.Look('card', 'A', 2, 'veto', '', 2));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes A")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalA(P);
    end;
}

codeunit 52305 "NB3 T105"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure D_Card_Close_VetoOnce()
    begin
        Error('OBS %1', Help.Look('card', 'D', 3, 'vetoonce', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes D")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalD(P);
    end;
}

codeunit 52306 "NB3 T106"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_View_Returns_QueryCloseError_ThreeRows()
    begin
        Error('OBS %1', Help.Look('view', 'P', 0, 'query', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes P")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 52307 "NB3 T107"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_View_Ok_ClosePageError_ThreeRows()
    begin
        Error('OBS %1', Help.Look('view', 'P', 1, 'close', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes P")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 52308 "NB3 T108"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure E_Edit_HandlerError()
    begin
        Error('OBS %1', Help.Look('edit', 'E', 4, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes E")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalE(P);
    end;
}

codeunit 52309 "NB3 T109"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure K_Edit_HandlerError()
    begin
        Error('OBS %1', Help.Look('edit', 'K', 4, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes K")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalK(P);
    end;
}

codeunit 52312 "NB3 T112"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure D_Edit_GoToFirstClose_Held()
    begin
        Error('OBS %1', Help.Look('edit', 'D', 3, 'none', 'C2', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes D")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalD(P);
    end;
}

codeunit 52313 "NB3 T113"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_New_Ok()
    begin
        Error('OBS %1', Help.Look('new', 'Bare', 1, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes Bare")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalBare(P);
    end;
}

codeunit 52314 "NB3 T114"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_New_Cancel()
    begin
        Error('OBS %1', Help.Look('new', 'Bare', 2, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes Bare")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalBare(P);
    end;
}

codeunit 52315 "NB3 T115"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure D_Edit_GoToSecondOk_Unchanged()
    begin
        Error('OBS %1', Help.Look('edit', 'D', 8, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes D")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalD(P);
    end;
}

codeunit 52316 "NB3 T116"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure D_Edit_GoToFirstOk_Unchanged()
    begin
        Error('OBS %1', Help.Look('edit', 'D', 10, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes D")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalD(P);
    end;
}

codeunit 52317 "NB3 T117"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure D_Edit_GoToSecond_Delete()
    begin
        Error('OBS %1', Help.Look('edit', 'D', 15, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes D")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalD(P);
    end;
}

codeunit 52318 "NB3 T118"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure D_Edit_GoToSecond_Modify()
    begin
        Error('OBS %1', Help.Look('edit', 'D', 16, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes D")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalD(P);
    end;
}

codeunit 52319 "NB3 T119"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure D_Edit_ModifyFirst_GoToFirstOk()
    begin
        Error('OBS %1', Help.Look('edit', 'D', 17, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes D")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalD(P);
    end;
}

codeunit 52320 "NB3 T120"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure D_Edit_DeleteFirst_GoToFirstOk()
    begin
        Error('OBS %1', Help.Look('edit', 'D', 18, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes D")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalD(P);
    end;
}

codeunit 52321 "NB3 T121"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure D_Edit_ModifyFirst_Ok()
    begin
        Error('OBS %1', Help.Look('edit', 'D', 19, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes D")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalD(P);
    end;
}

codeunit 52322 "NB3 T122"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure D_Edit_DeleteFirst_Ok()
    begin
        Error('OBS %1', Help.Look('edit', 'D', 20, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes D")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalD(P);
    end;
}

codeunit 52323 "NB3 T123"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure D_Edit_ModifySecond_Cancel()
    begin
        Error('OBS %1', Help.Look('edit', 'D', 21, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes D")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalD(P);
    end;
}

codeunit 52324 "NB3 T124"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure D_Edit_GoToSecond_DeleteThird()
    begin
        Error('OBS %1', Help.Look('edit', 'D', 22, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes D")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalD(P);
    end;
}

codeunit 52325 "NB3 T125"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure D_Edit_Held_ModifyFirst_Ok()
    begin
        Error('OBS %1', Help.Look('edit', 'D', 19, 'none', 'C2', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes D")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalD(P);
    end;
}

codeunit 52326 "NB3 T126"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_New_Returns()
    begin
        Error('OBS %1', Help.Look('new', 'Bare', 0, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes Bare")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalBare(P);
    end;
}

codeunit 52327 "NB3 T127"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_New_Close()
    begin
        Error('OBS %1', Help.Look('new', 'Bare', 3, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes Bare")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalBare(P);
    end;
}

codeunit 52328 "NB3 T128"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_New_GoToSecondOk()
    begin
        Error('OBS %1', Help.Look('new', 'Bare', 8, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes Bare")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalBare(P);
    end;
}

codeunit 52329 "NB3 T129"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_NewClose_Ok()
    begin
        Error('OBS %1', Help.Look('newclose', 'Bare', 1, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes Bare")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalBare(P);
    end;
}

codeunit 52330 "NB3 T130"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_NewClose_Cancel()
    begin
        Error('OBS %1', Help.Look('newclose', 'Bare', 2, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes Bare")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalBare(P);
    end;
}

codeunit 52331 "NB3 T131"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_NewClose_Returns()
    begin
        Error('OBS %1', Help.Look('newclose', 'Bare', 0, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes Bare")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalBare(P);
    end;
}

codeunit 52332 "NB3 T132"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_NewRow_Close()
    begin
        Error('OBS %1', Help.Look('new', 'P', 3, 'none', '', 2));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes P")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 52333 "NB3 T133"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_NewClose_Ok()
    begin
        Error('OBS %1', Help.Look('newclose', 'P', 1, 'none', '', 2));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes P")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 52334 "NB3 T134"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_New_ZeroRows_Ok()
    begin
        Error('OBS %1', Help.Look('new', 'Bare', 1, 'none', '', 0));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes Bare")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalBare(P);
    end;
}

codeunit 52335 "NB3 T135"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_New_ZeroRows_Cancel()
    begin
        Error('OBS %1', Help.Look('new', 'Bare', 2, 'none', '', 0));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes Bare")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalBare(P);
    end;
}

codeunit 52336 "NB3 T136"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_NewBlank_Ok()
    begin
        Error('OBS %1', Help.Look('newblank', 'Bare', 1, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes Bare")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalBare(P);
    end;
}

codeunit 52337 "NB3 T137"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_NewBlank_Cancel()
    begin
        Error('OBS %1', Help.Look('newblank', 'Bare', 2, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes Bare")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalBare(P);
    end;
}

codeunit 52338 "NB3 T138"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_New_FourRows_Ok()
    begin
        Error('OBS %1', Help.Look('new', 'Bare', 1, 'none', '', 4));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes Bare")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalBare(P);
    end;
}

codeunit 52339 "NB3 T139"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_New_HandlerError()
    begin
        Error('OBS %1', Help.Look('new', 'Bare', 4, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes Bare")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalBare(P);
    end;
}

codeunit 52340 "NB3 T140"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_New_OkThenError()
    begin
        Error('OBS %1', Help.Look('new', 'Bare', 5, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes Bare")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalBare(P);
    end;
}

codeunit 52341 "NB3 T141"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure D_NewRow_Ok()
    begin
        Error('OBS %1', Help.Look('new', 'D', 1, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes D")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalD(P);
    end;
}

codeunit 52342 "NB3 T142"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_NewRow_ThreeRows_Ok()
    begin
        Error('OBS %1', Help.Look('new', 'P', 1, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes P")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 52343 "NB3 T143"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure P_NewRow_Veto_Ok()
    begin
        Error('OBS %1', Help.Look('new', 'P', 1, 'vetoonce', '', 2));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes P")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalP(P);
    end;
}

codeunit 52344 "NB3 T144"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_NewDup_Ok()
    begin
        Error('OBS %1', Help.Look('newdup', 'Bare', 1, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes Bare")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalBare(P);
    end;
}

codeunit 52345 "NB3 T145"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_NewDup_Cancel()
    begin
        Error('OBS %1', Help.Look('newdup', 'Bare', 2, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes Bare")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalBare(P);
    end;
}

codeunit 52346 "NB3 T146"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure Bare_NewOther_Ok()
    begin
        Error('OBS %1', Help.Look('newother', 'Bare', 1, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes Bare")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalBare(P);
    end;
}

codeunit 52360 "NB3 T150"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure D_Edit_GoToFirstCancel()
    begin
        Error('OBS %1', Help.Look('edit', 'D', 30, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes D")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalD(P);
    end;
}

codeunit 52361 "NB3 T151"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure G_Edit_GoToFirstCancel()
    begin
        Error('OBS %1', Help.Look('edit', 'G', 30, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes G")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalG(P);
    end;
}

codeunit 52362 "NB3 T152"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure A_Edit_GoToFirstCancel()
    begin
        Error('OBS %1', Help.Look('edit', 'A', 30, 'none', '', 2));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes A")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalA(P);
    end;
}

codeunit 52363 "NB3 T153"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure B_Edit_GoToFirstClose()
    begin
        Error('OBS %1', Help.Look('edit', 'B', 31, 'none', '', 2));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes B")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalB(P);
    end;
}

codeunit 52364 "NB3 T154"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure K_Edit_GoToFirstClose()
    begin
        Error('OBS %1', Help.Look('edit', 'K', 31, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes K")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalK(P);
    end;
}

codeunit 52365 "NB3 T155"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure E_Edit_GoToFirstClose()
    begin
        Error('OBS %1', Help.Look('edit', 'E', 31, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes E")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalE(P);
    end;
}

codeunit 52366 "NB3 T156"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure E_Edit_GoToSecondCancel()
    begin
        Error('OBS %1', Help.Look('edit', 'E', 34, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes E")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalE(P);
    end;
}

codeunit 52367 "NB3 T157"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure G_Edit_GoToSecondCancel()
    begin
        Error('OBS %1', Help.Look('edit', 'G', 34, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes G")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalG(P);
    end;
}

codeunit 52368 "NB3 T158"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure D_Edit_GoToSecondOk_ThenError()
    begin
        Error('OBS %1', Help.Look('edit', 'D', 32, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes D")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalD(P);
    end;
}

codeunit 52369 "NB3 T159"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure G_Edit_Veto_Returns()
    begin
        Error('OBS %1', Help.Look('edit', 'G', 0, 'veto', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes G")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalG(P);
    end;
}

codeunit 52370 "NB3 T160"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure G_Edit_HandlerError()
    begin
        Error('OBS %1', Help.Look('edit', 'G', 4, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes G")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalG(P);
    end;
}

codeunit 52371 "NB3 T161"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure E_Edit_CancelThenError()
    begin
        Error('OBS %1', Help.Look('edit', 'E', 6, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes E")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalE(P);
    end;
}

codeunit 52372 "NB3 T162"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure K_Edit_Returns_ClosePageError()
    begin
        Error('OBS %1', Help.Look('edit', 'K', 0, 'close', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes K")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalK(P);
    end;
}

codeunit 52373 "NB3 T163"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure A_Edit_Ok_QueryCloseError()
    begin
        Error('OBS %1', Help.Look('edit', 'A', 1, 'query', '', 2));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes A")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalA(P);
    end;
}

codeunit 52374 "NB3 T164"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure G_Edit_Held_Returns()
    begin
        Error('OBS %1', Help.Look('edit', 'G', 0, 'none', 'C2', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes G")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalG(P);
    end;
}

codeunit 52375 "NB3 T165"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure G_View_Returns()
    begin
        Error('OBS %1', Help.Look('view', 'G', 0, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes G")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalG(P);
    end;
}

codeunit 52376 "NB3 T166"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure G_Card_Returns()
    begin
        Error('OBS %1', Help.Look('card', 'G', 0, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes G")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalG(P);
    end;
}

codeunit 52400 "NB3 T170"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure C_Edit_GoToFirstCancel()
    begin
        Error('OBS %1', Help.Look('edit', 'C', 30, 'none', '', 2));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes C")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalC(P);
    end;
}

codeunit 52401 "NB3 T171"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure C_Edit_HandlerError()
    begin
        Error('OBS %1', Help.Look('edit', 'C', 4, 'none', '', 2));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes C")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalC(P);
    end;
}

codeunit 52402 "NB3 T172"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure C_Edit_GoToSecondOk_ThenError()
    begin
        Error('OBS %1', Help.Look('edit', 'C', 32, 'none', '', 2));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes C")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalC(P);
    end;
}

codeunit 52403 "NB3 T173"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure C_Edit_Veto_Returns()
    begin
        Error('OBS %1', Help.Look('edit', 'C', 0, 'veto', '', 2));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes C")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalC(P);
    end;
}

codeunit 52404 "NB3 T174"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure C_Edit_Held_Returns()
    begin
        Error('OBS %1', Help.Look('edit', 'C', 0, 'none', 'C2', 2));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes C")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalC(P);
    end;
}

codeunit 52405 "NB3 T175"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure C_View_Returns()
    begin
        Error('OBS %1', Help.Look('view', 'C', 0, 'none', '', 2));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes C")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalC(P);
    end;
}

codeunit 52406 "NB3 T176"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure C_Card_Returns()
    begin
        Error('OBS %1', Help.Look('card', 'C', 0, 'none', '', 2));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes C")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalC(P);
    end;
}

codeunit 52407 "NB3 T177"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure F_Edit_GoToFirstCancel()
    begin
        Error('OBS %1', Help.Look('edit', 'F', 30, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes F")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalF(P);
    end;
}

codeunit 52408 "NB3 T178"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure F_Edit_HandlerError()
    begin
        Error('OBS %1', Help.Look('edit', 'F', 4, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes F")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalF(P);
    end;
}

codeunit 52409 "NB3 T179"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure F_Edit_GoToSecondOk_ThenError()
    begin
        Error('OBS %1', Help.Look('edit', 'F', 32, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes F")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalF(P);
    end;
}

codeunit 52410 "NB3 T180"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure F_Edit_Veto_Returns()
    begin
        Error('OBS %1', Help.Look('edit', 'F', 0, 'veto', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes F")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalF(P);
    end;
}

codeunit 52411 "NB3 T181"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure F_Edit_Held_Returns()
    begin
        Error('OBS %1', Help.Look('edit', 'F', 0, 'none', 'C2', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes F")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalF(P);
    end;
}

codeunit 52412 "NB3 T182"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure F_View_Returns()
    begin
        Error('OBS %1', Help.Look('view', 'F', 0, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes F")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalF(P);
    end;
}

codeunit 52413 "NB3 T183"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure F_Card_Returns()
    begin
        Error('OBS %1', Help.Look('card', 'F', 0, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes F")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalF(P);
    end;
}

codeunit 52414 "NB3 T184"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure H_Edit_GoToFirstCancel()
    begin
        Error('OBS %1', Help.Look('edit', 'H', 30, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes H")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalH(P);
    end;
}

codeunit 52415 "NB3 T185"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure H_Edit_HandlerError()
    begin
        Error('OBS %1', Help.Look('edit', 'H', 4, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes H")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalH(P);
    end;
}

codeunit 52416 "NB3 T186"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure H_Edit_GoToSecondOk_ThenError()
    begin
        Error('OBS %1', Help.Look('edit', 'H', 32, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes H")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalH(P);
    end;
}

codeunit 52417 "NB3 T187"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure H_Edit_Veto_Returns()
    begin
        Error('OBS %1', Help.Look('edit', 'H', 0, 'veto', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes H")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalH(P);
    end;
}

codeunit 52418 "NB3 T188"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure H_Edit_Held_Returns()
    begin
        Error('OBS %1', Help.Look('edit', 'H', 0, 'none', 'C2', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes H")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalH(P);
    end;
}

codeunit 52419 "NB3 T189"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure H_View_Returns()
    begin
        Error('OBS %1', Help.Look('view', 'H', 0, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes H")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalH(P);
    end;
}

codeunit 52420 "NB3 T190"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure H_Card_Returns()
    begin
        Error('OBS %1', Help.Look('card', 'H', 0, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes H")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalH(P);
    end;
}

codeunit 52421 "NB3 T191"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure I_Edit_GoToFirstCancel()
    begin
        Error('OBS %1', Help.Look('edit', 'I', 30, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes I")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalI(P);
    end;
}

codeunit 52422 "NB3 T192"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure I_Edit_HandlerError()
    begin
        Error('OBS %1', Help.Look('edit', 'I', 4, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes I")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalI(P);
    end;
}

codeunit 52423 "NB3 T193"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure I_Edit_GoToSecondOk_ThenError()
    begin
        Error('OBS %1', Help.Look('edit', 'I', 32, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes I")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalI(P);
    end;
}

codeunit 52424 "NB3 T194"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure I_Edit_Veto_Returns()
    begin
        Error('OBS %1', Help.Look('edit', 'I', 0, 'veto', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes I")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalI(P);
    end;
}

codeunit 52425 "NB3 T195"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure I_Edit_Held_Returns()
    begin
        Error('OBS %1', Help.Look('edit', 'I', 0, 'none', 'C2', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes I")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalI(P);
    end;
}

codeunit 52426 "NB3 T196"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure I_View_Returns()
    begin
        Error('OBS %1', Help.Look('view', 'I', 0, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes I")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalI(P);
    end;
}

codeunit 52427 "NB3 T197"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure I_Card_Returns()
    begin
        Error('OBS %1', Help.Look('card', 'I', 0, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes I")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalI(P);
    end;
}

codeunit 52430 "NB3 T198"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure D_Edit_GoToSecondOk_BothDeleted()
    begin
        Error('OBS %1', Help.Look('edit', 'D', 35, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes D")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalD(P);
    end;
}

codeunit 52431 "NB3 T199"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure D_Edit_GoToSecondOk_FirstDeletedSecondModified()
    begin
        Error('OBS %1', Help.Look('edit', 'D', 36, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes D")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalD(P);
    end;
}

codeunit 52432 "NB3 T200"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure D_Edit_GoToSecondOk_BothModified()
    begin
        Error('OBS %1', Help.Look('edit', 'D', 37, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes D")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalD(P);
    end;
}

codeunit 52433 "NB3 T201"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure D_Edit_GoToSecondOk_ModifiedAfterOk()
    begin
        Error('OBS %1', Help.Look('edit', 'D', 38, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes D")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalD(P);
    end;
}

codeunit 52434 "NB3 T202"
{
    Subtype = Test;

    var
        Help: Codeunit "NB3 Help";

    [Test]
    [HandlerFunctions('H')]
    procedure D_Edit_GoToSecondOk_DeletedAfterOk()
    begin
        Error('OBS %1', Help.Look('edit', 'D', 39, 'none', '', 3));
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "NB3 Codes D")
    var
        Handlers: Codeunit "NB3 Help";
    begin
        Handlers.ModalD(P);
    end;
}
