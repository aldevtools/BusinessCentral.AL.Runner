codeunit 93125 "GQ Tests G"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Trace: Codeunit "GQ Trace";

    // Steps: 1 delete, 2 read, 3 close, 4 second action.
    [TryFunction]
    local procedure SC(var P: TestPage "GQ Card"; Step: Integer)
    begin
        case Step of
            1: P.Delete.Invoke();
            2: Trace.Add('shown ' + P.IdCtl.Value() + ' v' + P.ValCtl.Value());
            3: P.Close();
            4: P.Again.Invoke();
        end;
    end;

    [TryFunction]
    local procedure SDc(var P: TestPage "GQ Doc"; Step: Integer)
    begin
        case Step of
            1: P.Delete.Invoke();
            2: Trace.Add('shown ' + P.IdCtl.Value() + ' v' + P.ValCtl.Value());
            3: P.Close();
        end;
    end;

    [TryFunction]
    local procedure SCP(var P: TestPage "GQ Card P"; Step: Integer)
    begin
        case Step of
            1: P.Delete.Invoke();
            2: Trace.Add('shown ' + P.IdCtl.Value());
        end;
    end;

    [TryFunction]
    local procedure ModalTry(PageNo: Integer; var Row: Record "GQ Head")
    begin
        Trace.Add('result ' + Format(Page.RunModal(PageNo, Row)));
    end;

    local procedure Edit(B: Integer; Rows: Integer; Place: Text; What: Text)
    var
        Row: Record "GQ Head";
        P: TestPage "GQ Card";
    begin
        Trace.Init(Row, B, Rows, Place, What);
        Trace.SetVeto();
        P.OpenEdit();
        P.GoToRecord(Row);
        Trace.Take();
        Trace.Done(SC(P, 1));
        Trace.Done(SC(P, 2));
        Trace.Done(SC(P, 4));
        Trace.Done(SC(P, 3));
        Trace.Done(SC(P, 2));
        Trace.Done(SC(P, 3));
        Stored(B, Rows);
        Trace.Finish();
    end;

    local procedure DocEdit(B: Integer; Rows: Integer; Place: Text; What: Text)
    var
        Row: Record "GQ Head";
        P: TestPage "GQ Doc";
    begin
        Trace.Init(Row, B, Rows, Place, What);
        Trace.SetVeto();
        P.OpenEdit();
        P.GoToRecord(Row);
        Trace.Take();
        Trace.Done(SDc(P, 1));
        Trace.Done(SDc(P, 2));
        Trace.Done(SDc(P, 3));
        Trace.Done(SDc(P, 2));
        Stored(B, Rows);
        Trace.Finish();
    end;

    local procedure Stored(B: Integer; Rows: Integer)
    var
        Row: Record "GQ Head";
    begin
        if Row.Get(B * 100 + Rows * 10) then
            Trace.Add('stored v' + Format(Row.Val));
    end;

    local procedure M(B: Integer; Rows: Integer; What: Text)
    var
        Row: Record "GQ Head";
    begin
        Trace.Init(Row, B, Rows, 'pq', What);
        Trace.Done(ModalTry(Page::"GQ Card P", Row));
        Trace.Finish();
    end;

    local procedure MQ(B: Integer; Rows: Integer; What: Text)
    var
        Row: Record "GQ Head";
    begin
        Trace.Init(Row, B, Rows, 'q', What);
        Trace.SetVeto();
        Trace.Done(ModalTry(Page::"GQ Card", Row));
        Stored(B, Rows);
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
    procedure HCP(var P: TestPage "GQ Card P")
    begin
        Trace.Take();
        Trace.Done(SCP(P, 1));
        Trace.Done(SCP(P, 2));
    end;

    [MessageHandler]
    procedure Msg(Message: Text[1024])
    begin
        Trace.Add('message ' + Message);
    end;

    // A rolled back delete on a page that stayed open, then a close with no second action.
    [Test]
    procedure G_RolledNoAgain()
    var
        Row: Record "GQ Head";
        P: TestPage "GQ Card";
    begin
        Trace.Init(Row, 501, 2, '', '');
        Trace.SetVeto();
        P.OpenEdit();
        P.GoToRecord(Row);
        Trace.Take();
        asserterror begin
            P.Delete.Invoke();
            Error('no error');
        end;
        Trace.Done(true);
        Trace.Add('shown ' + P.IdCtl.Value());
        Trace.Done(SC(P, 3));
        Trace.Finish();
    end;

    local procedure Again(B: Integer; Place: Text; What: Text)
    var
        Row: Record "GQ Head";
        P: TestPage "GQ Card";
    begin
        Trace.Init(Row, B, 2, Place, What);
        P.OpenEdit();
        P.GoToRecord(Row);
        Trace.Take();
        Trace.Done(SC(P, 1));
        Trace.Done(SC(P, 4));
        Trace.Done(SC(P, 3));
        Trace.Finish();
    end;

    // A trigger error shown as a message, then another action and the next close.
    [Test] [HandlerFunctions('Msg')] procedure G_E2tq_again_h() begin Again(521, 'tq', 'err'); end;
    // A subscriber Message with no handler.
    [Test] procedure G_E2q_msg() begin Again(522, 'q', 'msg'); end;
    [Test] [HandlerFunctions('HCP,Msg')] procedure G_CM2pq_err_h() begin M(523, 2, 'err'); end;

    // The subscriber writes the row and then vetoes.
    [Test] procedure G_ModOk2() begin Edit(502, 2, 'q', 'modok'); end;
    [Test] procedure G_SetV2() begin Edit(503, 2, 'q', 'setv'); end;
    [Test] procedure G_ModOkTq2() begin Edit(504, 2, 'tq', 'modok'); end;
    [Test] [HandlerFunctions('Msg')] procedure G_ModErr2_h() begin Edit(505, 2, 'q', 'moderr'); end;
    [Test] procedure G_DocModOk2() begin DocEdit(506, 2, 'q', 'modok'); end;
    [Test] [HandlerFunctions('HC')] procedure G_ModOkM2() begin MQ(507, 2, 'modok'); end;

    // The later close of a modal page after its part raised.
    [Test] [HandlerFunctions('HCP,Msg')] procedure G_CM2pq_get_h() begin M(511, 2, 'get'); end;
    [Test] [HandlerFunctions('HCP,Msg')] procedure G_CM1pq_get_h() begin M(512, 1, 'get'); end;
    [Test] [HandlerFunctions('HCP,Msg')] procedure G_CM2pq_fe_h() begin M(513, 2, 'fe'); end;
    [Test] [HandlerFunctions('HCP,Msg')] procedure G_CM1pq_fe_h() begin M(514, 1, 'fe'); end;
    [Test] [HandlerFunctions('HCP,Msg')] procedure G_CM2pq_div_h() begin M(515, 2, 'div'); end;
    [Test] [HandlerFunctions('HCP,Msg')] procedure G_CM1pq_div_h() begin M(516, 1, 'div'); end;
}
