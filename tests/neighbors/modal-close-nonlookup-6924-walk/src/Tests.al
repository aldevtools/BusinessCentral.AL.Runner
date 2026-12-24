codeunit 69800 "MX T C0"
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
        Cfg.Finish('err=Dialog:HERR|t=hd H.q(OK) H.qx(OK) H.qe(1) H.qf(1) H.c H.cx H.ce H.cf|rows=|g=0', P.GetG());
    end;

    [Test]
    [HandlerFunctions('Hdl')]
    procedure C0_V_Herr_Hq_F()
    var
        Src: Record "MX Src";
        P: Page "MX C0";
        Act: Action;
    begin
        Cfg.Start('H.q=F', '');
        asserterror P.RunModal();
        Cfg.Caught();
        Cfg.Finish('err=FormCloseNotAllowed:The page cannot be closed at this time.|t=hd H.q(OK) H.qx(OK) H.qe(1) H.qf(1)|rows=|g=0', P.GetG());
    end;

    [Test]
    [HandlerFunctions('Hdl')]
    procedure C0_V_Herr_Hq_E()
    var
        Src: Record "MX Src";
        P: Page "MX C0";
        Act: Action;
    begin
        Cfg.Start('H.q=E', '');
        asserterror P.RunModal();
        Cfg.Caught();
        Cfg.Finish('err=MissingUIHandler:Unhandled UI: Message E:H.q|t=hd H.q(OK)|rows=|g=0', P.GetG());
    end;

    [Test]
    [HandlerFunctions('Hdl')]
    procedure C0_V_Herr_Hc_E()
    var
        Src: Record "MX Src";
        P: Page "MX C0";
        Act: Action;
    begin
        Cfg.Start('H.c=E', '');
        asserterror P.RunModal();
        Cfg.Caught();
        Cfg.Finish('err=TestWrapped:One or more errors occurred while closing the page.\\E:H.c|t=hd H.q(OK) H.qx(OK) H.qe(1) H.qf(1) H.c|rows=|g=0', P.GetG());
    end;

    [Test]
    [HandlerFunctions('Hdl')]
    procedure C0_V_Herr_Hq_WKE()
    var
        Src: Record "MX Src";
        P: Page "MX C0";
        Act: Action;
    begin
        Cfg.Start('H.q=WKE', '');
        asserterror P.RunModal();
        Cfg.Caught();
        Cfg.Finish('err=MissingUIHandler:Unhandled UI: Message E:H.q|t=hd H.q(OK)|rows=H.Q,PRE,|g=0', P.GetG());
    end;

    [Test]
    [HandlerFunctions('Hdl')]
    procedure C0_V_Herr_Hc_WKE()
    var
        Src: Record "MX Src";
        P: Page "MX C0";
        Act: Action;
    begin
        Cfg.Start('H.c=WKE', '');
        asserterror P.RunModal();
        Cfg.Caught();
        Cfg.Finish('err=TestWrapped:One or more errors occurred while closing the page.\\E:H.c|t=hd H.q(OK) H.qx(OK) H.qe(1) H.qf(1) H.c|rows=H.C,PRE,|g=0', P.GetG());
    end;

    [Test]
    [HandlerFunctions('Hdl')]
    procedure C0_V_Herr_Hqe_F()
    var
        Src: Record "MX Src";
        P: Page "MX C0";
        Act: Action;
    begin
        Cfg.Start('H.qe=F', '');
        asserterror P.RunModal();
        Cfg.Caught();
        Cfg.Finish('err=FormCloseNotAllowed:The page cannot be closed at this time.|t=hd H.q(OK) H.qx(OK) H.qe(1) H.qf(0)|rows=|g=0', P.GetG());
    end;

    [Test]
    [HandlerFunctions('Hdl')]
    procedure C0_V_Herr_Hqf_F()
    var
        Src: Record "MX Src";
        P: Page "MX C0";
        Act: Action;
    begin
        Cfg.Start('H.qf=F', '');
        asserterror P.RunModal();
        Cfg.Caught();
        Cfg.Finish('err=FormCloseNotAllowed:The page cannot be closed at this time.|t=hd H.q(OK) H.qx(OK) H.qe(1) H.qf(1)|rows=|g=0', P.GetG());
    end;

    [Test]
    [HandlerFunctions('Hdl')]
    procedure C0_V_Herr_Hce_E()
    var
        Src: Record "MX Src";
        P: Page "MX C0";
        Act: Action;
    begin
        Cfg.Start('H.ce=E', '');
        asserterror P.RunModal();
        Cfg.Caught();
        Cfg.Finish('err=TestWrapped:One or more errors occurred while closing the page.\\E:H.ce|t=hd H.q(OK) H.qx(OK) H.qe(1) H.qf(1) H.c H.cx H.ce|rows=|g=0', P.GetG());
    end;

    [Test]
    [HandlerFunctions('Hdl')]
    procedure C0_VT_Herr_Allow()
    var
        Src: Record "MX Src";
        P: Page "MX C0";
        Act: Action;
    begin
        Cfg.Start('', '');
        P.LookupMode(true);
        asserterror P.RunModal();
        Cfg.Caught();
        Cfg.Finish('err=Dialog:HERR|t=hd H.q(LookupCancel) H.qx(LookupCancel) H.qe(1) H.qf(1) H.c H.cx H.ce H.cf|rows=|g=0', P.GetG());
    end;

    [Test]
    [HandlerFunctions('Hdl')]
    procedure C0_VF_Herr_Allow()
    var
        Src: Record "MX Src";
        P: Page "MX C0";
        Act: Action;
    begin
        Cfg.Start('', '');
        P.LookupMode(false);
        asserterror P.RunModal();
        Cfg.Caught();
        Cfg.Finish('err=Dialog:HERR|t=hd H.q(OK) H.qx(OK) H.qe(1) H.qf(1) H.c H.cx H.ce H.cf|rows=|g=0', P.GetG());
    end;

    [Test]
    [HandlerFunctions('Hdl')]
    procedure C0_S_Herr_Allow()
    var
        Src: Record "MX Src";
        P: Page "MX C0";
        Act: Action;
    begin
        Cfg.Start('', '');
        asserterror Page.RunModal(Page::"MX C0");
        Cfg.Caught();
        Cfg.Finish('err=Dialog:HERR|t=hd H.q(OK) H.qx(OK) H.qe(1) H.qf(1) H.c H.cx H.ce H.cf|rows=|g=-1', -1);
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
        Cfg.Finish('err=Dialog:HERR|t=hd H.q(LookupCancel) H.qx(LookupCancel) H.qe(1) H.qf(1) H.c H.cx H.ce H.cf|rows=|g=-1', -1);
    end;

    [Test]
    [HandlerFunctions('Hdl')]
    procedure C0_VA_Herr_Allow()
    var
        Src: Record "MX Src";
        P: Page "MX C0";
        Act: Action;
    begin
        Cfg.Start('', '');
        asserterror Act := P.RunModal();
        Cfg.Caught();
        Cfg.Finish('err=Dialog:HERR|t=hd H.q(OK) H.qx(OK) H.qe(1) H.qf(1) H.c H.cx H.ce H.cf|rows=|g=0', P.GetG());
    end;

    [Test]
    [HandlerFunctions('Hdl')]
    procedure C0_SR_Herr_Allow()
    var
        Src: Record "MX Src";
        P: Page "MX C0";
        Act: Action;
    begin
        Cfg.Start('', '');
        if Src.FindFirst() then;
        asserterror Page.RunModal(Page::"MX C0", Src);
        Cfg.Caught();
        Cfg.Finish('err=Dialog:HERR|t=hd H.q(OK) H.qx(OK) H.qe(1) H.qf(1) H.c H.cx H.ce H.cf|rows=|g=-1', -1);
    end;

    [Test]
    [HandlerFunctions('Hdl')]
    procedure C0_SRA_Herr_Allow()
    var
        Src: Record "MX Src";
        P: Page "MX C0";
        Act: Action;
    begin
        Cfg.Start('', '');
        if Src.FindFirst() then;
        asserterror Act := Page.RunModal(Page::"MX C0", Src);
        Cfg.Caught();
        Cfg.Finish('err=Dialog:HERR|t=hd H.q(LookupCancel) H.qx(LookupCancel) H.qe(1) H.qf(1) H.c H.cx H.ce H.cf|rows=|g=-1', -1);
    end;

    [Test]
    [HandlerFunctions('Hdl')]
    procedure C0_SA_Herr_Hc_E()
    var
        Src: Record "MX Src";
        P: Page "MX C0";
        Act: Action;
    begin
        Cfg.Start('H.c=E', '');
        asserterror Act := Page.RunModal(Page::"MX C0");
        Cfg.Caught();
        Cfg.Finish('err=TestWrapped:One or more errors occurred while closing the page.\\E:H.c|t=hd H.q(LookupCancel) H.qx(LookupCancel) H.qe(1) H.qf(1) H.c|rows=|g=-1', -1);
    end;

    [Test]
    [HandlerFunctions('Hdl')]
    procedure C0_V_Aerr_Allow()
    var
        Src: Record "MX Src";
        P: Page "MX C0";
        Act: Action;
    begin
        Cfg.Start('', 'AA');
        asserterror P.RunModal();
        Cfg.Caught();
        Cfg.Finish('err=TestWrapped:Dialog:AERR|t=hd H.q(OK) H.qx(OK) H.qe(1) H.qf(1) H.c H.cx H.ce H.cf|rows=|g=0', P.GetG());
    end;

    [Test]
    [HandlerFunctions('Hdl,MH')]
    procedure C0_V_Herr_Hq_ME()
    var
        Src: Record "MX Src";
        P: Page "MX C0";
        Act: Action;
    begin
        Cfg.Start('H.q=ME', '');
        asserterror P.RunModal();
        Cfg.Caught();
        Cfg.Finish('err=Dialog:E:H.q|t=m[prime] hd H.q(OK) m[M:H.q] m[E:H.q]|rows=|g=0', P.GetG());
    end;

    [Test]
    [HandlerFunctions('Hdl,MH')]
    procedure C0_V_Herr_Hc_ME()
    var
        Src: Record "MX Src";
        P: Page "MX C0";
        Act: Action;
    begin
        Cfg.Start('H.c=ME', '');
        asserterror P.RunModal();
        Cfg.Caught();
        Cfg.Finish('err=TestWrapped:One or more errors occurred while closing the page.\\E:H.c|t=m[prime] hd H.q(OK) H.qx(OK) H.qe(1) H.qf(1) H.c m[M:H.c]|rows=|g=0', P.GetG());
    end;

    [Test]
    [HandlerFunctions('Hdl,MH')]
    procedure C0_V_Herr_Hq_M()
    var
        Src: Record "MX Src";
        P: Page "MX C0";
        Act: Action;
    begin
        Cfg.Start('H.q=M', '');
        asserterror P.RunModal();
        Cfg.Caught();
        Cfg.Finish('err=Dialog:HERR|t=m[prime] hd H.q(OK) m[M:H.q] H.qx(OK) H.qe(1) H.qf(1) H.c H.cx H.ce H.cf|rows=|g=0', P.GetG());
    end;

    [Test]
    [HandlerFunctions('Hdl')]
    procedure C0_V_Herr_Below_Hq_E()
    var
        Src: Record "MX Src";
        P: Page "MX C0";
        Act: Action;
    begin
        Cfg.Start('H.q=E', 'BB');
        asserterror RunV();
        Cfg.Caught();
        Cfg.Finish('err=Dialog:HERR|t=hd H.q(OK)|rows=|g=-1', -1);
    end;

    [Test]
    [HandlerFunctions('Hdl')]
    procedure C0_V_Herr_Below_Hc_E()
    var
        Src: Record "MX Src";
        P: Page "MX C0";
        Act: Action;
    begin
        Cfg.Start('H.c=E', 'BB');
        asserterror RunV();
        Cfg.Caught();
        Cfg.Finish('err=Dialog:HERR|t=hd H.q(OK) H.qx(OK) H.qe(1) H.qf(1) H.c|rows=|g=-1', -1);
    end;

    [Test]
    [HandlerFunctions('Hdl')]
    procedure C0_V_Herr_Below_Allow()
    var
        Src: Record "MX Src";
        P: Page "MX C0";
        Act: Action;
    begin
        Cfg.Start('', 'BB');
        asserterror RunV();
        Cfg.Caught();
        Cfg.Finish('err=Dialog:HERR|t=hd H.q(OK) H.qx(OK) H.qe(1) H.qf(1) H.c H.cx H.ce H.cf|rows=|g=-1', -1);
    end;

    local procedure RunV()
    var
        Src: Record "MX Src";
        P: Page "MX C0";
        Act: Action;
    begin
        
        P.RunModal();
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

codeunit 69801 "MX T C2"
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
        Cfg.Finish('err=Dialog:HERR|t=hd B.q(None) B.qx(None) B.qe(1) B.qf(1) A.q(None) A.qx(None) A.qe(1) A.qf(1) H.q(OK) H.qx(OK) H.qe(1) H.qf(1) B.c B.cx B.ce B.cf A.c A.cx A.ce A.cf H.c H.cx H.ce H.cf|rows=|g=0', P.GetG());
    end;

    [Test]
    [HandlerFunctions('Hdl')]
    procedure C2_V_Herr_Bq_F()
    var
        Src: Record "MX Src";
        P: Page "MX C2";
        Act: Action;
    begin
        Cfg.Start('B.q=F', '');
        asserterror P.RunModal();
        Cfg.Caught();
        Cfg.Finish('err=FormCloseNotAllowed:The page cannot be closed at this time.|t=hd B.q(None) B.qx(None) B.qe(1) B.qf(1)|rows=|g=0', P.GetG());
    end;

    [Test]
    [HandlerFunctions('Hdl')]
    procedure C2_V_Herr_Bq_E()
    var
        Src: Record "MX Src";
        P: Page "MX C2";
        Act: Action;
    begin
        Cfg.Start('B.q=E', '');
        asserterror P.RunModal();
        Cfg.Caught();
        Cfg.Finish('err=MissingUIHandler:Unhandled UI: Message E:B.q|t=hd B.q(None)|rows=|g=0', P.GetG());
    end;

    [Test]
    [HandlerFunctions('Hdl')]
    procedure C2_V_Herr_Bc_E()
    var
        Src: Record "MX Src";
        P: Page "MX C2";
        Act: Action;
    begin
        Cfg.Start('B.c=E', '');
        asserterror P.RunModal();
        Cfg.Caught();
        Cfg.Finish('err=TestWrapped:One or more errors occurred while closing the page.\\E:B.c|t=hd B.q(None) B.qx(None) B.qe(1) B.qf(1) A.q(None) A.qx(None) A.qe(1) A.qf(1) H.q(OK) H.qx(OK) H.qe(1) H.qf(1) B.c A.c A.cx A.ce A.cf H.c H.cx H.ce H.cf|rows=|g=0', P.GetG());
    end;

    [Test]
    [HandlerFunctions('Hdl')]
    procedure C2_V_Herr_Aqe_F()
    var
        Src: Record "MX Src";
        P: Page "MX C2";
        Act: Action;
    begin
        Cfg.Start('A.qe=F', '');
        asserterror P.RunModal();
        Cfg.Caught();
        Cfg.Finish('err=FormCloseNotAllowed:The page cannot be closed at this time.|t=hd B.q(None) B.qx(None) B.qe(1) B.qf(1) A.q(None) A.qx(None) A.qe(1) A.qf(0)|rows=|g=0', P.GetG());
    end;

    [Test]
    [HandlerFunctions('Hdl')]
    procedure C2_V_Herr_Bc_WKE()
    var
        Src: Record "MX Src";
        P: Page "MX C2";
        Act: Action;
    begin
        Cfg.Start('B.c=WKE', '');
        asserterror P.RunModal();
        Cfg.Caught();
        Cfg.Finish('err=TestWrapped:One or more errors occurred while closing the page.\\E:B.c|t=hd B.q(None) B.qx(None) B.qe(1) B.qf(1) A.q(None) A.qx(None) A.qe(1) A.qf(1) H.q(OK) H.qx(OK) H.qe(1) H.qf(1) B.c A.c A.cx A.ce A.cf H.c H.cx H.ce H.cf|rows=B.C,PRE,|g=0', P.GetG());
    end;

    [Test]
    [HandlerFunctions('Hdl')]
    procedure C2_V_Herr_Bq_F__Hq_E()
    var
        Src: Record "MX Src";
        P: Page "MX C2";
        Act: Action;
    begin
        Cfg.Start('B.q=F;H.q=E', '');
        asserterror P.RunModal();
        Cfg.Caught();
        Cfg.Finish('err=FormCloseNotAllowed:The page cannot be closed at this time.|t=hd B.q(None) B.qx(None) B.qe(1) B.qf(1)|rows=|g=0', P.GetG());
    end;

    [Test]
    [HandlerFunctions('Hdl')]
    procedure C2_V_Herr_Bq_E__Aq_F()
    var
        Src: Record "MX Src";
        P: Page "MX C2";
        Act: Action;
    begin
        Cfg.Start('B.q=E;A.q=F', '');
        asserterror P.RunModal();
        Cfg.Caught();
        Cfg.Finish('err=MissingUIHandler:Unhandled UI: Message E:B.q|t=hd B.q(None)|rows=|g=0', P.GetG());
    end;

    [Test]
    [HandlerFunctions('Hdl')]
    procedure C2_V_Herr_Bc_E__Hc_E()
    var
        Src: Record "MX Src";
        P: Page "MX C2";
        Act: Action;
    begin
        Cfg.Start('B.c=E;H.c=E', '');
        asserterror P.RunModal();
        Cfg.Caught();
        Cfg.Finish('err=TestWrapped:One or more errors occurred while closing the page.\\E:B.c|t=hd B.q(None) B.qx(None) B.qe(1) B.qf(1) A.q(None) A.qx(None) A.qe(1) A.qf(1) H.q(OK) H.qx(OK) H.qe(1) H.qf(1) B.c A.c A.cx A.ce A.cf H.c|rows=|g=0', P.GetG());
    end;

    [Test]
    [HandlerFunctions('Hdl')]
    procedure C2_V_Herr_Hq_WE()
    var
        Src: Record "MX Src";
        P: Page "MX C2";
        Act: Action;
    begin
        Cfg.Start('H.q=WE', '');
        asserterror P.RunModal();
        Cfg.Caught();
        Cfg.Finish('err=MissingUIHandler:Unhandled UI: Message E:H.q|t=hd B.q(None) B.qx(None) B.qe(1) B.qf(1) A.q(None) A.qx(None) A.qe(1) A.qf(1) H.q(OK)|rows=|g=0', P.GetG());
    end;

    [Test]
    [HandlerFunctions('Hdl')]
    procedure C2_V_Herr_Hc_WK()
    var
        Src: Record "MX Src";
        P: Page "MX C2";
        Act: Action;
    begin
        Cfg.Start('H.c=WK', '');
        asserterror P.RunModal();
        Cfg.Caught();
        Cfg.Finish('err=Dialog:HERR|t=hd B.q(None) B.qx(None) B.qe(1) B.qf(1) A.q(None) A.qx(None) A.qe(1) A.qf(1) H.q(OK) H.qx(OK) H.qe(1) H.qf(1) B.c B.cx B.ce B.cf A.c A.cx A.ce A.cf H.c H.cx H.ce H.cf|rows=H.C,PRE,|g=0', P.GetG());
    end;

    [Test]
    [HandlerFunctions('Hdl')]
    procedure C2_SA_Herr_Bq_F()
    var
        Src: Record "MX Src";
        P: Page "MX C2";
        Act: Action;
    begin
        Cfg.Start('B.q=F', '');
        asserterror Act := Page.RunModal(Page::"MX C2");
        Cfg.Caught();
        Cfg.Finish('err=FormCloseNotAllowed:The page cannot be closed at this time.|t=hd B.q(None) B.qx(None) B.qe(1) B.qf(1)|rows=|g=-1', -1);
    end;

    [Test]
    [HandlerFunctions('Hdl,MH')]
    procedure C2_V_Herr_Bq_ME()
    var
        Src: Record "MX Src";
        P: Page "MX C2";
        Act: Action;
    begin
        Cfg.Start('B.q=ME', '');
        asserterror P.RunModal();
        Cfg.Caught();
        Cfg.Finish('err=Dialog:E:B.q|t=m[prime] hd B.q(None) m[M:B.q] m[E:B.q]|rows=|g=0', P.GetG());
    end;

    [Test]
    [HandlerFunctions('Hdl')]
    procedure C2_VF_Herr_Allow()
    var
        Src: Record "MX Src";
        P: Page "MX C2";
        Act: Action;
    begin
        Cfg.Start('', '');
        P.LookupMode(false);
        asserterror P.RunModal();
        Cfg.Caught();
        Cfg.Finish('err=Dialog:HERR|t=hd B.q(None) B.qx(None) B.qe(1) B.qf(1) A.q(None) A.qx(None) A.qe(1) A.qf(1) H.q(OK) H.qx(OK) H.qe(1) H.qf(1) B.c B.cx B.ce B.cf A.c A.cx A.ce A.cf H.c H.cx H.ce H.cf|rows=|g=0', P.GetG());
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

codeunit 69802 "MX T L0"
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
        Cfg.Finish('err=Dialog:HERR|t=hd H.q(OK) H.qx(OK) H.qe(1) H.qf(1) H.c H.cx H.ce H.cf|rows=|g=0', P.GetG());
    end;

    [Test]
    [HandlerFunctions('Hdl')]
    procedure L0_VF_Herr_Allow()
    var
        Src: Record "MX Src";
        P: Page "MX L0";
        Act: Action;
    begin
        Cfg.Start('', '');
        P.LookupMode(false);
        asserterror P.RunModal();
        Cfg.Caught();
        Cfg.Finish('err=Dialog:HERR|t=hd H.q(OK) H.qx(OK) H.qe(1) H.qf(1) H.c H.cx H.ce H.cf|rows=|g=0', P.GetG());
    end;

    [Test]
    [HandlerFunctions('Hdl')]
    procedure L0_S_Herr_Allow()
    var
        Src: Record "MX Src";
        P: Page "MX L0";
        Act: Action;
    begin
        Cfg.Start('', '');
        asserterror Page.RunModal(Page::"MX L0");
        Cfg.Caught();
        Cfg.Finish('err=Dialog:HERR|t=hd H.q(OK) H.qx(OK) H.qe(1) H.qf(1) H.c H.cx H.ce H.cf|rows=|g=-1', -1);
    end;

    [Test]
    [HandlerFunctions('Hdl')]
    procedure L0_V_Herr_Hq_F()
    var
        Src: Record "MX Src";
        P: Page "MX L0";
        Act: Action;
    begin
        Cfg.Start('H.q=F', '');
        asserterror P.RunModal();
        Cfg.Caught();
        Cfg.Finish('err=FormCloseNotAllowed:The page cannot be closed at this time.|t=hd H.q(OK) H.qx(OK) H.qe(1) H.qf(1)|rows=|g=0', P.GetG());
    end;

    [Test]
    [HandlerFunctions('Hdl')]
    procedure L0_VF_Herr_Hq_F()
    var
        Src: Record "MX Src";
        P: Page "MX L0";
        Act: Action;
    begin
        Cfg.Start('H.q=F', '');
        P.LookupMode(false);
        asserterror P.RunModal();
        Cfg.Caught();
        Cfg.Finish('err=FormCloseNotAllowed:The page cannot be closed at this time.|t=hd H.q(OK) H.qx(OK) H.qe(1) H.qf(1)|rows=|g=0', P.GetG());
    end;

    [Test]
    [HandlerFunctions('Hdl')]
    procedure L0_S_Herr_Hq_F()
    var
        Src: Record "MX Src";
        P: Page "MX L0";
        Act: Action;
    begin
        Cfg.Start('H.q=F', '');
        asserterror Page.RunModal(Page::"MX L0");
        Cfg.Caught();
        Cfg.Finish('err=FormCloseNotAllowed:The page cannot be closed at this time.|t=hd H.q(OK) H.qx(OK) H.qe(1) H.qf(1)|rows=|g=-1', -1);
    end;

    [Test]
    [HandlerFunctions('Hdl')]
    procedure L0_V_Herr_Hc_E()
    var
        Src: Record "MX Src";
        P: Page "MX L0";
        Act: Action;
    begin
        Cfg.Start('H.c=E', '');
        asserterror P.RunModal();
        Cfg.Caught();
        Cfg.Finish('err=TestWrapped:One or more errors occurred while closing the page.\\E:H.c|t=hd H.q(OK) H.qx(OK) H.qe(1) H.qf(1) H.c|rows=|g=0', P.GetG());
    end;

    [Test]
    [HandlerFunctions('Hdl')]
    procedure L0_VF_Herr_Hc_E()
    var
        Src: Record "MX Src";
        P: Page "MX L0";
        Act: Action;
    begin
        Cfg.Start('H.c=E', '');
        P.LookupMode(false);
        asserterror P.RunModal();
        Cfg.Caught();
        Cfg.Finish('err=TestWrapped:One or more errors occurred while closing the page.\\E:H.c|t=hd H.q(OK) H.qx(OK) H.qe(1) H.qf(1) H.c|rows=|g=0', P.GetG());
    end;

    [Test]
    [HandlerFunctions('Hdl')]
    procedure L0_S_Herr_Hc_E()
    var
        Src: Record "MX Src";
        P: Page "MX L0";
        Act: Action;
    begin
        Cfg.Start('H.c=E', '');
        asserterror Page.RunModal(Page::"MX L0");
        Cfg.Caught();
        Cfg.Finish('err=TestWrapped:One or more errors occurred while closing the page.\\E:H.c|t=hd H.q(OK) H.qx(OK) H.qe(1) H.qf(1) H.c|rows=|g=-1', -1);
    end;

    [Test]
    [HandlerFunctions('Hdl')]
    procedure L0_V_Herr_Empty_Allow()
    var
        Src: Record "MX Src";
        P: Page "MX L0";
        Act: Action;
    begin
        Cfg.Start('', 'ZZ');
        asserterror P.RunModal();
        Cfg.Caught();
        Cfg.Finish('err=Dialog:HERR|t=hd H.q(OK) H.qx(OK) H.qe(1) H.qf(1) H.c H.cx H.ce H.cf|rows=|g=0', P.GetG());
    end;

    [Test]
    [HandlerFunctions('Hdl')]
    procedure L0_V_Herr_Empty_Hq_F()
    var
        Src: Record "MX Src";
        P: Page "MX L0";
        Act: Action;
    begin
        Cfg.Start('H.q=F', 'ZZ');
        asserterror P.RunModal();
        Cfg.Caught();
        Cfg.Finish('err=FormCloseNotAllowed:The page cannot be closed at this time.|t=hd H.q(OK) H.qx(OK) H.qe(1) H.qf(1)|rows=|g=0', P.GetG());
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

codeunit 69803 "MX T L2"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Cfg: Codeunit "MX Cfg";

    [Test]
    [HandlerFunctions('Hdl')]
    procedure L2_V_Herr_Allow()
    var
        Src: Record "MX Src";
        P: Page "MX L2";
        Act: Action;
    begin
        Cfg.Start('', '');
        asserterror P.RunModal();
        Cfg.Caught();
        Cfg.Finish('err=Dialog:HERR|t=hd B.q(None) B.qx(None) B.qe(1) B.qf(1) A.q(None) A.qx(None) A.qe(1) A.qf(1) H.q(OK) H.qx(OK) H.qe(1) H.qf(1) B.c B.cx B.ce B.cf A.c A.cx A.ce A.cf H.c H.cx H.ce H.cf|rows=|g=0', P.GetG());
    end;

    [Test]
    [HandlerFunctions('Hdl')]
    procedure L2_VF_Herr_Allow()
    var
        Src: Record "MX Src";
        P: Page "MX L2";
        Act: Action;
    begin
        Cfg.Start('', '');
        P.LookupMode(false);
        asserterror P.RunModal();
        Cfg.Caught();
        Cfg.Finish('err=Dialog:HERR|t=hd B.q(None) B.qx(None) B.qe(1) B.qf(1) A.q(None) A.qx(None) A.qe(1) A.qf(1) H.q(OK) H.qx(OK) H.qe(1) H.qf(1) B.c B.cx B.ce B.cf A.c A.cx A.ce A.cf H.c H.cx H.ce H.cf|rows=|g=0', P.GetG());
    end;

    [Test]
    [HandlerFunctions('Hdl')]
    procedure L2_V_Herr_Bq_F()
    var
        Src: Record "MX Src";
        P: Page "MX L2";
        Act: Action;
    begin
        Cfg.Start('B.q=F', '');
        asserterror P.RunModal();
        Cfg.Caught();
        Cfg.Finish('err=FormCloseNotAllowed:The page cannot be closed at this time.|t=hd B.q(None) B.qx(None) B.qe(1) B.qf(1)|rows=|g=0', P.GetG());
    end;

    [Test]
    [HandlerFunctions('Hdl')]
    procedure L2_VF_Herr_Bq_F()
    var
        Src: Record "MX Src";
        P: Page "MX L2";
        Act: Action;
    begin
        Cfg.Start('B.q=F', '');
        P.LookupMode(false);
        asserterror P.RunModal();
        Cfg.Caught();
        Cfg.Finish('err=FormCloseNotAllowed:The page cannot be closed at this time.|t=hd B.q(None) B.qx(None) B.qe(1) B.qf(1)|rows=|g=0', P.GetG());
    end;

    [Test]
    [HandlerFunctions('Hdl')]
    procedure L2_V_Herr_Bc_E()
    var
        Src: Record "MX Src";
        P: Page "MX L2";
        Act: Action;
    begin
        Cfg.Start('B.c=E', '');
        asserterror P.RunModal();
        Cfg.Caught();
        Cfg.Finish('err=TestWrapped:One or more errors occurred while closing the page.\\E:B.c|t=hd B.q(None) B.qx(None) B.qe(1) B.qf(1) A.q(None) A.qx(None) A.qe(1) A.qf(1) H.q(OK) H.qx(OK) H.qe(1) H.qf(1) B.c A.c A.cx A.ce A.cf H.c H.cx H.ce H.cf|rows=|g=0', P.GetG());
    end;

    [Test]
    [HandlerFunctions('Hdl')]
    procedure L2_VF_Herr_Empty_Allow()
    var
        Src: Record "MX Src";
        P: Page "MX L2";
        Act: Action;
    begin
        Cfg.Start('', 'ZZ');
        P.LookupMode(false);
        asserterror P.RunModal();
        Cfg.Caught();
        Cfg.Finish('err=Dialog:HERR|t=hd B.q(None) B.qx(None) B.qe(1) B.qf(1) A.q(None) A.qx(None) A.qe(1) A.qf(1) H.q(OK) H.qx(OK) H.qe(1) H.qf(1) B.c B.cx B.ce B.cf A.c A.cx A.ce A.cf H.c H.cx H.ce H.cf|rows=|g=0', P.GetG());
    end;

    [ModalPageHandler]
    procedure Hdl(var TP: TestPage "MX L2")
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

codeunit 69804 "MX T N0"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Cfg: Codeunit "MX Cfg";

    [Test]
    [HandlerFunctions('Hdl')]
    procedure N0_V_Herr_Allow()
    var
        Src: Record "MX Src";
        P: Page "MX N0";
        Act: Action;
    begin
        Cfg.Start('', '');
        asserterror P.RunModal();
        Cfg.Caught();
        Cfg.Finish('err=Dialog:HERR|t=hd H.q(OK) H.qx(OK) H.qe(1) H.qf(1) H.c H.cx H.ce H.cf|rows=|g=0', P.GetG());
    end;

    [Test]
    [HandlerFunctions('Hdl')]
    procedure N0_V_Herr_Hq_E()
    var
        Src: Record "MX Src";
        P: Page "MX N0";
        Act: Action;
    begin
        Cfg.Start('H.q=E', '');
        asserterror P.RunModal();
        Cfg.Caught();
        Cfg.Finish('err=MissingUIHandler:Unhandled UI: Message E:H.q|t=hd H.q(OK)|rows=|g=0', P.GetG());
    end;

    [Test]
    [HandlerFunctions('Hdl')]
    procedure N0_SA_Herr_Hc_E()
    var
        Src: Record "MX Src";
        P: Page "MX N0";
        Act: Action;
    begin
        Cfg.Start('H.c=E', '');
        asserterror Act := Page.RunModal(Page::"MX N0");
        Cfg.Caught();
        Cfg.Finish('err=TestWrapped:One or more errors occurred while closing the page.\\E:H.c|t=hd H.q(LookupCancel) H.qx(LookupCancel) H.qe(1) H.qf(1) H.c|rows=|g=-1', -1);
    end;

    [ModalPageHandler]
    procedure Hdl(var TP: TestPage "MX N0")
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

codeunit 69805 "MX T D1"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Cfg: Codeunit "MX Cfg";

    [Test]
    [HandlerFunctions('Hdl')]
    procedure D1_V_Herr_Allow()
    var
        Src: Record "MX Src";
        P: Page "MX D1";
        Act: Action;
    begin
        Cfg.Start('', '');
        asserterror P.RunModal();
        Cfg.Caught();
        Cfg.Finish('err=Dialog:HERR|t=hd A.q(None) A.qx(None) A.qe(1) A.qf(1) H.q(OK) H.qx(OK) H.qe(1) H.qf(1) A.c A.cx A.ce A.cf H.c H.cx H.ce H.cf|rows=|g=0', P.GetG());
    end;

    [Test]
    [HandlerFunctions('Hdl')]
    procedure D1_V_Herr_Hq_E()
    var
        Src: Record "MX Src";
        P: Page "MX D1";
        Act: Action;
    begin
        Cfg.Start('H.q=E', '');
        asserterror P.RunModal();
        Cfg.Caught();
        Cfg.Finish('err=MissingUIHandler:Unhandled UI: Message E:H.q|t=hd A.q(None) A.qx(None) A.qe(1) A.qf(1) H.q(OK)|rows=|g=0', P.GetG());
    end;

    [Test]
    [HandlerFunctions('Hdl')]
    procedure D1_SA_Herr_Hc_E()
    var
        Src: Record "MX Src";
        P: Page "MX D1";
        Act: Action;
    begin
        Cfg.Start('H.c=E', '');
        asserterror Act := Page.RunModal(Page::"MX D1");
        Cfg.Caught();
        Cfg.Finish('err=TestWrapped:One or more errors occurred while closing the page.\\E:H.c|t=hd A.q(None) A.qx(None) A.qe(1) A.qf(1) H.q(LookupCancel) H.qx(LookupCancel) H.qe(1) H.qf(1) A.c A.cx A.ce A.cf H.c|rows=|g=-1', -1);
    end;

    [ModalPageHandler]
    procedure Hdl(var TP: TestPage "MX D1")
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

codeunit 69806 "MX T W3"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Cfg: Codeunit "MX Cfg";

    [Test]
    [HandlerFunctions('Hdl')]
    procedure W3_V_Herr_Allow()
    var
        Src: Record "MX Src";
        P: Page "MX W3";
        Act: Action;
    begin
        Cfg.Start('', '');
        asserterror P.RunModal();
        Cfg.Caught();
        Cfg.Finish('err=Dialog:HERR|t=hd C.q(None) C.qx(None) C.qe(1) C.qf(1) B.q(None) B.qx(None) B.qe(1) B.qf(1) A.q(None) A.qx(None) A.qe(1) A.qf(1) H.q(OK) H.qx(OK) H.qe(1) H.qf(1) C.c C.cx C.ce C.cf B.c B.cx B.ce B.cf A.c A.cx A.ce A.cf H.c H.cx H.ce H.cf|rows=|g=0', P.GetG());
    end;

    [Test]
    [HandlerFunctions('Hdl')]
    procedure W3_V_Herr_Hq_E()
    var
        Src: Record "MX Src";
        P: Page "MX W3";
        Act: Action;
    begin
        Cfg.Start('H.q=E', '');
        asserterror P.RunModal();
        Cfg.Caught();
        Cfg.Finish('err=MissingUIHandler:Unhandled UI: Message E:H.q|t=hd C.q(None) C.qx(None) C.qe(1) C.qf(1) B.q(None) B.qx(None) B.qe(1) B.qf(1) A.q(None) A.qx(None) A.qe(1) A.qf(1) H.q(OK)|rows=|g=0', P.GetG());
    end;

    [Test]
    [HandlerFunctions('Hdl')]
    procedure W3_SA_Herr_Hc_E()
    var
        Src: Record "MX Src";
        P: Page "MX W3";
        Act: Action;
    begin
        Cfg.Start('H.c=E', '');
        asserterror Act := Page.RunModal(Page::"MX W3");
        Cfg.Caught();
        Cfg.Finish('err=TestWrapped:One or more errors occurred while closing the page.\\E:H.c|t=hd C.q(None) C.qx(None) C.qe(1) C.qf(1) B.q(None) B.qx(None) B.qe(1) B.qf(1) A.q(None) A.qx(None) A.qe(1) A.qf(1) H.q(LookupCancel) H.qx(LookupCancel) H.qe(1) H.qf(1) C.c C.cx C.ce C.cf B.c B.cx B.ce B.cf A.c A.cx A.ce A.cf H.c|rows=|g=-1', -1);
    end;

    [ModalPageHandler]
    procedure Hdl(var TP: TestPage "MX W3")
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

codeunit 69807 "MX T F2"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Cfg: Codeunit "MX Cfg";

    [Test]
    [HandlerFunctions('Hdl')]
    procedure F2_V_Herr_Allow()
    var
        Src: Record "MX Src";
        P: Page "MX F2";
        Act: Action;
    begin
        Cfg.Start('', '');
        asserterror P.RunModal();
        Cfg.Caught();
        Cfg.Finish('err=Dialog:HERR|t=hd B.q(None) B.qx(None) B.qe(1) B.qf(1) A.q(None) A.qx(None) A.qe(1) A.qf(1) H.q(OK) H.qx(OK) H.qe(1) H.qf(1) B.c B.cx B.ce B.cf A.c A.cx A.ce A.cf H.c H.cx H.ce H.cf|rows=|g=0', P.GetG());
    end;

    [Test]
    [HandlerFunctions('Hdl')]
    procedure F2_V_Herr_Hq_E()
    var
        Src: Record "MX Src";
        P: Page "MX F2";
        Act: Action;
    begin
        Cfg.Start('H.q=E', '');
        asserterror P.RunModal();
        Cfg.Caught();
        Cfg.Finish('err=MissingUIHandler:Unhandled UI: Message E:H.q|t=hd B.q(None) B.qx(None) B.qe(1) B.qf(1) A.q(None) A.qx(None) A.qe(1) A.qf(1) H.q(OK)|rows=|g=0', P.GetG());
    end;

    [Test]
    [HandlerFunctions('Hdl')]
    procedure F2_SA_Herr_Hc_E()
    var
        Src: Record "MX Src";
        P: Page "MX F2";
        Act: Action;
    begin
        Cfg.Start('H.c=E', '');
        asserterror Act := Page.RunModal(Page::"MX F2");
        Cfg.Caught();
        Cfg.Finish('err=TestWrapped:One or more errors occurred while closing the page.\\E:H.c|t=hd B.q(None) B.qx(None) B.qe(1) B.qf(1) A.q(None) A.qx(None) A.qe(1) A.qf(1) H.q(LookupCancel) H.qx(LookupCancel) H.qe(1) H.qf(1) B.c B.cx B.ce B.cf A.c A.cx A.ce A.cf H.c|rows=|g=-1', -1);
    end;

    [ModalPageHandler]
    procedure Hdl(var TP: TestPage "MX F2")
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

codeunit 69808 "MX T Q2"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Cfg: Codeunit "MX Cfg";

    [Test]
    [HandlerFunctions('Hdl')]
    procedure Q2_V_Herr_Allow()
    var
        Src: Record "MX Src";
        P: Page "MX Q2";
        Act: Action;
    begin
        Cfg.Start('', '');
        asserterror P.RunModal();
        Cfg.Caught();
        Cfg.Finish('err=Dialog:HERR|t=hd B.q(None) B.qx(None) B.qe(1) B.qf(1) A.q(None) A.qx(None) A.qe(1) A.qf(1) H.q(OK) H.qx(OK) H.qe(1) H.qf(1) B.c B.cx B.ce B.cf A.c A.cx A.ce A.cf H.c H.cx H.ce H.cf|rows=|g=0', P.GetG());
    end;

    [Test]
    [HandlerFunctions('Hdl')]
    procedure Q2_V_Herr_Hq_E()
    var
        Src: Record "MX Src";
        P: Page "MX Q2";
        Act: Action;
    begin
        Cfg.Start('H.q=E', '');
        asserterror P.RunModal();
        Cfg.Caught();
        Cfg.Finish('err=MissingUIHandler:Unhandled UI: Message E:H.q|t=hd B.q(None) B.qx(None) B.qe(1) B.qf(1) A.q(None) A.qx(None) A.qe(1) A.qf(1) H.q(OK)|rows=|g=0', P.GetG());
    end;

    [Test]
    [HandlerFunctions('Hdl')]
    procedure Q2_SA_Herr_Hc_E()
    var
        Src: Record "MX Src";
        P: Page "MX Q2";
        Act: Action;
    begin
        Cfg.Start('H.c=E', '');
        asserterror Act := Page.RunModal(Page::"MX Q2");
        Cfg.Caught();
        Cfg.Finish('err=TestWrapped:One or more errors occurred while closing the page.\\E:H.c|t=hd B.q(None) B.qx(None) B.qe(1) B.qf(1) A.q(None) A.qx(None) A.qe(1) A.qf(1) H.q(LookupCancel) H.qx(LookupCancel) H.qe(1) H.qf(1) B.c B.cx B.ce B.cf A.c A.cx A.ce A.cf H.c|rows=|g=-1', -1);
    end;

    [ModalPageHandler]
    procedure Hdl(var TP: TestPage "MX Q2")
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

