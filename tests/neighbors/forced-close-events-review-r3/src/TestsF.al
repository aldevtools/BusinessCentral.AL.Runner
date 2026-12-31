codeunit 93124 "GQ Tests F"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Trace: Codeunit "GQ Trace";
        Manual: Codeunit "GQ Manual";

    // Steps: 1 delete, 2 read, 3 close.
    [TryFunction]
    local procedure SC(var P: TestPage "GQ Card"; Step: Integer)
    begin
        case Step of
            1: P.Delete.Invoke();
            2: Trace.Add('shown ' + P.IdCtl.Value());
            3: P.Close();
            4: P.Again.Invoke();
        end;
    end;

    [TryFunction]
    local procedure SB(var P: TestPage "GQ Card B"; Step: Integer)
    begin
        case Step of
            1: P.Delete.Invoke();
            2: Trace.Add('shown ' + P.IdCtl.Value());
            3: P.Close();
        end;
    end;

    [TryFunction]
    local procedure SP(var P: TestPage "GQ Card P"; Step: Integer)
    begin
        case Step of
            1: P.Delete.Invoke();
            2: Trace.Add('shown ' + P.IdCtl.Value());
            3: P.Close();
        end;
    end;

    [TryFunction]
    local procedure SD(var P: TestPage "GQ Doc P"; Step: Integer)
    begin
        case Step of
            1: P.Delete.Invoke();
            2: Trace.Add('shown ' + P.IdCtl.Value());
            3: P.Close();
        end;
    end;

    [TryFunction]
    local procedure ModalTry(var Row: Record "GQ Head")
    begin
        Trace.Add('result ' + Format(Page.RunModal(Page::"GQ Card", Row)));
    end;

    local procedure E(B: Integer; Rows: Integer; Place: Text; What: Text)
    begin
        Edit(B, Rows, Place, What, false, 1);
    end;

    local procedure Edit(B: Integer; Rows: Integer; Place: Text; What: Text; Veto: Boolean; Closes: Integer)
    var
        Row: Record "GQ Head";
        P: TestPage "GQ Card";
        I: Integer;
    begin
        Trace.Init(Row, B, Rows, Place, What);
        if Veto then
            Trace.SetVeto();
        P.OpenEdit();
        P.GoToRecord(Row);
        Trace.Take();
        Trace.Done(SC(P, 1));
        for I := 1 to Closes do begin
            Trace.Done(SC(P, 2));
            Trace.Done(SC(P, 3));
        end;
        Trace.Finish();
    end;

    local procedure M(B: Integer; Rows: Integer; Place: Text; What: Text; Veto: Boolean)
    var
        Row: Record "GQ Head";
    begin
        Trace.Init(Row, B, Rows, Place, What);
        if Veto then
            Trace.SetVeto();
        Trace.Done(ModalTry(Row));
        Trace.Finish();
    end;

    local procedure Bound(B: Integer; Rows: Integer; Place: Text)
    var
        Row: Record "GQ Head";
        P: TestPage "GQ Card B";
        I: Integer;
    begin
        Trace.Init(Row, B, Rows, Place, 'err');
        BindSubscription(Manual);
        P.OpenEdit();
        P.GoToRecord(Row);
        Trace.Take();
        for I := 1 to 3 do
            Trace.Done(SB(P, I));
        UnbindSubscription(Manual);
        Trace.Finish();
    end;

    local procedure CP(B: Integer; Rows: Integer; Place: Text; What: Text)
    var
        Row: Record "GQ Head";
        P: TestPage "GQ Card P";
        I: Integer;
    begin
        Trace.Init(Row, B, Rows, Place, What);
        P.OpenEdit();
        P.GoToRecord(Row);
        Trace.Take();
        for I := 1 to 3 do
            Trace.Done(SP(P, I));
        Trace.Finish();
    end;

    local procedure DP(B: Integer; Rows: Integer; Place: Text; What: Text)
    var
        Row: Record "GQ Head";
        P: TestPage "GQ Doc P";
        I: Integer;
    begin
        Trace.Init(Row, B, Rows, Place, What);
        P.OpenEdit();
        P.GoToRecord(Row);
        Trace.Take();
        for I := 1 to 3 do
            Trace.Done(SD(P, I));
        Trace.Finish();
    end;

    // The delete is rolled back by an asserterror, then a second action and a close without a try function.
    local procedure RolledBack(B: Integer; TryClose: Boolean)
    var
        Row: Record "GQ Head";
        P: TestPage "GQ Card";
    begin
        Trace.Init(Row, B, 2, '', '');
        Trace.SetVeto();
        P.OpenEdit();
        P.GoToRecord(Row);
        Trace.Take();
        asserterror begin
            P.Delete.Invoke();
            Error('no error');
        end;
        Trace.Done(true);
        P.Again.Invoke();
        ClearLastError();
        if TryClose then
            Trace.Done(SC(P, 3))
        else begin
            P.Close();
            Trace.Done(true);
        end;
        Trace.Finish();
    end;

    [ModalPageHandler]
    procedure HC(var P: TestPage "GQ Card")
    begin
        Trace.Take();
        Trace.Done(SC(P, 1));
        Trace.Done(SC(P, 2));
    end;

    [ModalPageHandler]
    procedure HOBad(var P: TestPage "GQ Other")
    begin
        Trace.Add('handlerOther');
        Error('raised in handler');
    end;

    [PageHandler]
    procedure PO(var P: TestPage "GQ Other")
    begin
        Trace.Add('handlerOther');
    end;

    [MessageHandler]
    procedure Msg(Message: Text[1024])
    begin
        Trace.Add('message ' + Message);
    end;

    [StrMenuHandler]
    procedure MenuBad(Options: Text[1024]; var Choice: Integer; Instruction: Text[1024])
    begin
        Trace.Add('menu ' + Options);
        Error('raised in handler');
    end;

    // The page's own OnQueryClosePage: another error kind, an unhandled dialog.
    [Test] procedure F_E2tq_get() begin E(401, 2, 'tq', 'get'); end;
    [Test] [HandlerFunctions('Msg')] procedure F_E2tq_get_h() begin E(402, 2, 'tq', 'get'); end;
    [Test] [HandlerFunctions('Msg')] procedure F_E1tq_get_h() begin E(403, 1, 'tq', 'get'); end;
    [Test] [HandlerFunctions('Msg')] procedure F_E2tq_mod_h() begin E(404, 2, 'tq', 'mod'); end;
    [Test] [HandlerFunctions('Msg')] procedure F_E1tq_mod_h() begin E(405, 1, 'tq', 'mod'); end;
    [Test] procedure F_E2tq_msg() begin E(406, 2, 'tq', 'msg'); end;
    [Test] procedure F_E1tq_msg() begin E(407, 1, 'tq', 'msg'); end;
    [Test] procedure F_E2tq_cf() begin E(408, 2, 'tq', 'cf'); end;
    [Test] procedure F_E2tq_rm() begin E(409, 2, 'tq', 'rm'); end;
    [Test] procedure F_E2tc_msg() begin E(410, 2, 'tc', 'msg'); end;
    [Test] [HandlerFunctions('HC')] procedure F_M2tq_msg() begin M(411, 2, 'tq', 'msg', false); end;
    // A StrMenu or ModalPage handler that raises.
    [Test] [HandlerFunctions('MenuBad')] procedure F_E2q_menu_bad() begin E(412, 2, 'q', 'menu'); end;
    [Test] [HandlerFunctions('MenuBad')] procedure F_E1q_menu_bad() begin E(413, 1, 'q', 'menu'); end;
    [Test] [HandlerFunctions('MenuBad,Msg')] procedure F_E2q_menu_bad_h() begin E(414, 2, 'q', 'menu'); end;
    [Test] [HandlerFunctions('HOBad')] procedure F_E2q_rm_bad() begin E(415, 2, 'q', 'rm'); end;
    [Test] [HandlerFunctions('HOBad')] procedure F_E1q_rm_bad() begin E(416, 1, 'q', 'rm'); end;
    [Test] [HandlerFunctions('HOBad,Msg')] procedure F_E2q_rm_bad_h() begin E(417, 2, 'q', 'rm'); end;
    [Test] [HandlerFunctions('MenuBad')] procedure F_E2c_menu_bad() begin E(418, 2, 'c', 'menu'); end;
    [Test] [HandlerFunctions('HOBad')] procedure F_E2c_rm_bad() begin E(419, 2, 'c', 'rm'); end;
    // A bound manual subscriber that raises.
    [Test] procedure F_Bnd2q() begin Bound(420, 2, 'q'); end;
    [Test] procedure F_Bnd1q() begin Bound(421, 1, 'q'); end;
    [Test] [HandlerFunctions('Msg')] procedure F_Bnd2q_h() begin Bound(422, 2, 'q'); end;
    [Test] [HandlerFunctions('Msg')] procedure F_Bnd1q_h() begin Bound(423, 1, 'q'); end;
    [Test] procedure F_Bnd2c() begin Bound(424, 2, 'c'); end;
    // Page.Run in a subscriber with no row left.
    [Test] procedure F_E1q_run() begin E(425, 1, 'q', 'run'); end;
    [Test] [HandlerFunctions('PO')] procedure F_E1q_run_h() begin E(426, 1, 'q', 'run'); end;
    [Test] procedure F_E1c_run() begin E(427, 1, 'c', 'run'); end;
    [Test] [HandlerFunctions('PO')] procedure F_E1c_run_h() begin E(428, 1, 'c', 'run'); end;
    // A subscriber that changes Rec and vetoes or raises; the page is closed twice.
    [Test] procedure F_E2veto_set() begin Edit(429, 2, 'q', 'set', true, 2); end;
    [Test] procedure F_E1veto_set() begin Edit(430, 1, 'q', 'set', true, 2); end;
    [Test] [HandlerFunctions('HC')] procedure F_M2veto_set() begin M(431, 2, 'q', 'set', true); end;
    [Test] [HandlerFunctions('Msg')] procedure F_E2q_mod_twice() begin Edit(432, 2, 'q', 'mod', false, 2); end;
    [Test] [HandlerFunctions('Msg')] procedure F_E1q_mod_twice() begin Edit(433, 1, 'q', 'mod', false, 2); end;
    // A part that declares both close triggers: no leftover page (parts and raise cells), other error kinds, two errors.
    [Test] procedure F_CE2() begin CP(434, 2, '', ''); end;
    [Test] procedure F_DocE2() begin DP(435, 2, '', ''); end;
    [Test] [HandlerFunctions('Msg')] procedure F_CE2q_h() begin CP(436, 2, 'q', 'err'); end;
    [Test] [HandlerFunctions('Msg')] procedure F_DocE2q_h() begin DP(437, 2, 'q', 'err'); end;
    [Test] procedure F_CE2pq_get() begin CP(438, 2, 'pq', 'get'); end;
    [Test] [HandlerFunctions('Msg')] procedure F_CE2pq_get_h() begin CP(439, 2, 'pq', 'get'); end;
    [Test] procedure F_CE2pq_msg() begin CP(440, 2, 'pq', 'msg'); end;
    [Test] procedure F_CE2pc_get() begin CP(441, 2, 'pc', 'get'); end;
    [Test] procedure F_CE2pc_msg() begin CP(442, 2, 'pc', 'msg'); end;
    [Test] procedure F_CE2pc_c() begin CP(443, 2, 'pc|c', 'err'); end;
    [Test] procedure F_CE2pc_tc() begin CP(444, 2, 'pc|tc', 'err'); end;
    // The delete rolled back before the second action.
    [Test] procedure F_RolledTry() begin RolledBack(445, true); end;
    [Test] procedure F_RolledPlain() begin RolledBack(446, false); end;
}
