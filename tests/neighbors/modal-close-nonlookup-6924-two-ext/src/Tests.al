codeunit 70300 "MX T C0"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Cfg: Codeunit "MX Cfg";

    [Test]
    [HandlerFunctions('Hdl')]
    procedure C0_V_Herr_Allow()
    var
        Src: Record "MX Src";
        P: Page "MX C0";
        Act: Action;
    begin
        Cfg.Start('', '');
        asserterror P.RunModal();
        Cfg.Caught();
        Cfg.Finish('err=Dialog:HERR|t=hd H.q(OK) H.qx(OK) H.qy(OK) H.qe(1) H.qf(1) H.c H.cx H.cy H.ce H.cf|rows=|g=0', P.GetG());
    end;

    [Test]
    [HandlerFunctions('Hdl')]
    procedure C0_V_Herr_Hqx_F()
    var
        Src: Record "MX Src";
        P: Page "MX C0";
        Act: Action;
    begin
        Cfg.Start('H.qx=F', '');
        asserterror P.RunModal();
        Cfg.Caught();
        Cfg.Finish('err=FormCloseNotAllowed:The page cannot be closed at this time.|t=hd H.q(OK) H.qx(OK) H.qy(OK) H.qe(1) H.qf(1)|rows=|g=0', P.GetG());
    end;

    [Test]
    [HandlerFunctions('Hdl')]
    procedure C0_V_Herr_Hqy_F()
    var
        Src: Record "MX Src";
        P: Page "MX C0";
        Act: Action;
    begin
        Cfg.Start('H.qy=F', '');
        asserterror P.RunModal();
        Cfg.Caught();
        Cfg.Finish('err=FormCloseNotAllowed:The page cannot be closed at this time.|t=hd H.q(OK) H.qx(OK) H.qy(OK) H.qe(1) H.qf(1)|rows=|g=0', P.GetG());
    end;

    [Test]
    [HandlerFunctions('Hdl')]
    procedure C0_V_Herr_Hqx_F__Hqy_E()
    var
        Src: Record "MX Src";
        P: Page "MX C0";
        Act: Action;
    begin
        Cfg.Start('H.qx=F;H.qy=E', '');
        asserterror P.RunModal();
        Cfg.Caught();
        Cfg.Finish('err=MissingUIHandler:Unhandled UI: Message E:H.qy|t=hd H.q(OK) H.qx(OK) H.qy(OK)|rows=|g=0', P.GetG());
    end;

    [Test]
    [HandlerFunctions('Hdl')]
    procedure C0_V_Herr_Hqx_E__Hqy_E()
    var
        Src: Record "MX Src";
        P: Page "MX C0";
        Act: Action;
    begin
        Cfg.Start('H.qx=E;H.qy=E', '');
        asserterror P.RunModal();
        Cfg.Caught();
        Cfg.Finish('err=MissingUIHandler:Unhandled UI: Message E:H.qx|t=hd H.q(OK) H.qx(OK)|rows=|g=0', P.GetG());
    end;

    [Test]
    [HandlerFunctions('Hdl')]
    procedure C0_V_Herr_Hqy_WKE()
    var
        Src: Record "MX Src";
        P: Page "MX C0";
        Act: Action;
    begin
        Cfg.Start('H.qy=WKE', '');
        asserterror P.RunModal();
        Cfg.Caught();
        Cfg.Finish('err=MissingUIHandler:Unhandled UI: Message E:H.qy|t=hd H.q(OK) H.qx(OK) H.qy(OK)|rows=H.QY,PRE,|g=0', P.GetG());
    end;

    [Test]
    [HandlerFunctions('Hdl')]
    procedure C0_V_Herr_Hcx_E__Hcy_E()
    var
        Src: Record "MX Src";
        P: Page "MX C0";
        Act: Action;
    begin
        Cfg.Start('H.cx=E;H.cy=E', '');
        asserterror P.RunModal();
        Cfg.Caught();
        Cfg.Finish('err=TestWrapped:One or more errors occurred while closing the page.\\E:H.cx|t=hd H.q(OK) H.qx(OK) H.qy(OK) H.qe(1) H.qf(1) H.c H.cx|rows=|g=0', P.GetG());
    end;

    [Test]
    [HandlerFunctions('Hdl')]
    procedure C0_V_Herr_Hcy_WKE()
    var
        Src: Record "MX Src";
        P: Page "MX C0";
        Act: Action;
    begin
        Cfg.Start('H.cy=WKE', '');
        asserterror P.RunModal();
        Cfg.Caught();
        Cfg.Finish('err=TestWrapped:One or more errors occurred while closing the page.\\E:H.cy|t=hd H.q(OK) H.qx(OK) H.qy(OK) H.qe(1) H.qf(1) H.c H.cx H.cy|rows=H.CY,PRE,|g=0', P.GetG());
    end;

    [Test]
    [HandlerFunctions('Hdl,MH')]
    procedure C0_V_Herr_Hqx_ME()
    var
        Src: Record "MX Src";
        P: Page "MX C0";
        Act: Action;
    begin
        Cfg.Start('H.qx=ME', '');
        asserterror P.RunModal();
        Cfg.Caught();
        Cfg.Finish('err=Dialog:E:H.qx|t=m[prime] hd H.q(OK) H.qx(OK) m[M:H.qx] m[E:H.qx]|rows=|g=0', P.GetG());
    end;

    [Test]
    [HandlerFunctions('Hdl,MH')]
    procedure C0_V_Herr_Hcx_ME()
    var
        Src: Record "MX Src";
        P: Page "MX C0";
        Act: Action;
    begin
        Cfg.Start('H.cx=ME', '');
        asserterror P.RunModal();
        Cfg.Caught();
        Cfg.Finish('err=TestWrapped:One or more errors occurred while closing the page.\\E:H.cx|t=m[prime] hd H.q(OK) H.qx(OK) H.qy(OK) H.qe(1) H.qf(1) H.c H.cx m[M:H.cx]|rows=|g=0', P.GetG());
    end;

    [Test]
    [HandlerFunctions('Hdl')]
    procedure C0_SA_Herr_Allow()
    var
        Src: Record "MX Src";
        P: Page "MX C0";
        Act: Action;
    begin
        Cfg.Start('', '');
        asserterror Act := Page.RunModal(Page::"MX C0");
        Cfg.Caught();
        Cfg.Finish('err=Dialog:HERR|t=hd H.q(LookupCancel) H.qx(LookupCancel) H.qy(LookupCancel) H.qe(1) H.qf(1) H.c H.cx H.cy H.ce H.cf|rows=|g=-1', -1);
    end;

    [Test]
    [HandlerFunctions('Hdl')]
    procedure C0_SA_Herr_Hcy_E()
    var
        Src: Record "MX Src";
        P: Page "MX C0";
        Act: Action;
    begin
        Cfg.Start('H.cy=E', '');
        asserterror Act := Page.RunModal(Page::"MX C0");
        Cfg.Caught();
        Cfg.Finish('err=TestWrapped:One or more errors occurred while closing the page.\\E:H.cy|t=hd H.q(LookupCancel) H.qx(LookupCancel) H.qy(LookupCancel) H.qe(1) H.qf(1) H.c H.cx H.cy|rows=|g=-1', -1);
    end;

    [ModalPageHandler]
    procedure Hdl(var TP: TestPage "MX C0")
    begin
        Cfg.Note('hd');
        if Cfg.InActionMode() then
            TP.Fail.Invoke()
        else
            Error('HERR');
    end;

    [MessageHandler]
    procedure MH(Msg: Text[1024])
    begin
        Cfg.Note('m[' + Msg + ']');
    end;
}

codeunit 70301 "MX T C2"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Cfg: Codeunit "MX Cfg";

    [Test]
    [HandlerFunctions('Hdl')]
    procedure C2_V_Herr_Allow()
    var
        Src: Record "MX Src";
        P: Page "MX C2";
        Act: Action;
    begin
        Cfg.Start('', '');
        asserterror P.RunModal();
        Cfg.Caught();
        Cfg.Finish('err=Dialog:HERR|t=hd B.q(None) B.qx(None) B.qy(None) B.qe(1) B.qf(1) A.q(None) A.qx(None) A.qy(None) A.qe(1) A.qf(1) H.q(OK) H.qx(OK) H.qy(OK) H.qe(1) H.qf(1) B.c B.cx B.cy B.ce B.cf A.c A.cx A.cy A.ce A.cf H.c H.cx H.cy H.ce H.cf|rows=|g=0', P.GetG());
    end;

    [Test]
    [HandlerFunctions('Hdl')]
    procedure C2_V_Herr_Bqx_F()
    var
        Src: Record "MX Src";
        P: Page "MX C2";
        Act: Action;
    begin
        Cfg.Start('B.qx=F', '');
        asserterror P.RunModal();
        Cfg.Caught();
        Cfg.Finish('err=FormCloseNotAllowed:The page cannot be closed at this time.|t=hd B.q(None) B.qx(None) B.qy(None) B.qe(1) B.qf(1)|rows=|g=0', P.GetG());
    end;

    [Test]
    [HandlerFunctions('Hdl')]
    procedure C2_V_Herr_Bqy_E()
    var
        Src: Record "MX Src";
        P: Page "MX C2";
        Act: Action;
    begin
        Cfg.Start('B.qy=E', '');
        asserterror P.RunModal();
        Cfg.Caught();
        Cfg.Finish('err=MissingUIHandler:Unhandled UI: Message E:B.qy|t=hd B.q(None) B.qx(None) B.qy(None)|rows=|g=0', P.GetG());
    end;

    [Test]
    [HandlerFunctions('Hdl')]
    procedure C2_V_Herr_Bcy_E()
    var
        Src: Record "MX Src";
        P: Page "MX C2";
        Act: Action;
    begin
        Cfg.Start('B.cy=E', '');
        asserterror P.RunModal();
        Cfg.Caught();
        Cfg.Finish('err=TestWrapped:One or more errors occurred while closing the page.\\E:B.cy|t=hd B.q(None) B.qx(None) B.qy(None) B.qe(1) B.qf(1) A.q(None) A.qx(None) A.qy(None) A.qe(1) A.qf(1) H.q(OK) H.qx(OK) H.qy(OK) H.qe(1) H.qf(1) B.c B.cx B.cy A.c A.cx A.cy A.ce A.cf H.c H.cx H.cy H.ce H.cf|rows=|g=0', P.GetG());
    end;

    [Test]
    [HandlerFunctions('Hdl')]
    procedure C2_V_Herr_Acy_E()
    var
        Src: Record "MX Src";
        P: Page "MX C2";
        Act: Action;
    begin
        Cfg.Start('A.cy=E', '');
        asserterror P.RunModal();
        Cfg.Caught();
        Cfg.Finish('err=TestWrapped:One or more errors occurred while closing the page.\\E:A.cy|t=hd B.q(None) B.qx(None) B.qy(None) B.qe(1) B.qf(1) A.q(None) A.qx(None) A.qy(None) A.qe(1) A.qf(1) H.q(OK) H.qx(OK) H.qy(OK) H.qe(1) H.qf(1) B.c B.cx B.cy B.ce B.cf A.c A.cx A.cy H.c H.cx H.cy H.ce H.cf|rows=|g=0', P.GetG());
    end;

    [Test]
    [HandlerFunctions('Hdl')]
    procedure C2_V_Herr_Bcx_E__Bcy_E()
    var
        Src: Record "MX Src";
        P: Page "MX C2";
        Act: Action;
    begin
        Cfg.Start('B.cx=E;B.cy=E', '');
        asserterror P.RunModal();
        Cfg.Caught();
        Cfg.Finish('err=TestWrapped:One or more errors occurred while closing the page.\\E:B.cx|t=hd B.q(None) B.qx(None) B.qy(None) B.qe(1) B.qf(1) A.q(None) A.qx(None) A.qy(None) A.qe(1) A.qf(1) H.q(OK) H.qx(OK) H.qy(OK) H.qe(1) H.qf(1) B.c B.cx A.c A.cx A.cy A.ce A.cf H.c H.cx H.cy H.ce H.cf|rows=|g=0', P.GetG());
    end;

    [ModalPageHandler]
    procedure Hdl(var TP: TestPage "MX C2")
    begin
        Cfg.Note('hd');
        if Cfg.InActionMode() then
            TP.Fail.Invoke()
        else
            Error('HERR');
    end;

    [MessageHandler]
    procedure MH(Msg: Text[1024])
    begin
        Cfg.Note('m[' + Msg + ']');
    end;
}

codeunit 70302 "MX T L0"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Cfg: Codeunit "MX Cfg";

    [Test]
    [HandlerFunctions('Hdl')]
    procedure L0_V_Herr_Allow()
    var
        Src: Record "MX Src";
        P: Page "MX L0";
        Act: Action;
    begin
        Cfg.Start('', '');
        asserterror P.RunModal();
        Cfg.Caught();
        Cfg.Finish('err=Dialog:HERR|t=hd H.q(OK) H.qx(OK) H.qy(OK) H.qe(1) H.qf(1) H.c H.cx H.cy H.ce H.cf|rows=|g=0', P.GetG());
    end;

    [Test]
    [HandlerFunctions('Hdl')]
    procedure L0_V_Herr_Hqy_F()
    var
        Src: Record "MX Src";
        P: Page "MX L0";
        Act: Action;
    begin
        Cfg.Start('H.qy=F', '');
        asserterror P.RunModal();
        Cfg.Caught();
        Cfg.Finish('err=FormCloseNotAllowed:The page cannot be closed at this time.|t=hd H.q(OK) H.qx(OK) H.qy(OK) H.qe(1) H.qf(1)|rows=|g=0', P.GetG());
    end;

    [ModalPageHandler]
    procedure Hdl(var TP: TestPage "MX L0")
    begin
        Cfg.Note('hd');
        if Cfg.InActionMode() then
            TP.Fail.Invoke()
        else
            Error('HERR');
    end;

    [MessageHandler]
    procedure MH(Msg: Text[1024])
    begin
        Cfg.Note('m[' + Msg + ']');
    end;
}

