codeunit 61090 "QPE Tests"
{
    Subtype = Test;

    var
        State: Codeunit "QPE State";

    [Test]
    procedure Unnamed_PlainExit()
    begin
        Unnamed('plain', 'Q;C;');
    end;

    [Test]
    procedure Unnamed_PlainExitInFor()
    begin
        Unnamed('loop', 'Q;C;');
    end;

    [Test]
    procedure Unnamed_PlainExitInWhile()
    begin
        Unnamed('while', 'Q;C;');
    end;

    [Test]
    procedure Unnamed_PlainExitInRepeat()
    begin
        Unnamed('repeat', 'Q;C;');
    end;

    [Test]
    procedure Unnamed_ExitFalse()
    begin
        Unnamed('false', 'Q;');
    end;

    [Test]
    procedure Unnamed_End()
    begin
        Unnamed('', 'Q;C;');
    end;

    [Test]
    procedure Named_PlainExit()
    begin
        Named('plain', 'Q;C;');
    end;

    [Test]
    procedure Named_FalseThenPlainExit()
    begin
        Named('falseplain', 'Q;');
    end;

    [Test]
    procedure Named_FalseByReference()
    begin
        Named('varfalse', 'Q;');
    end;

    [Test]
    procedure Named_FalseByReferenceThenPlainExit()
    begin
        Named('varfalseplain', 'Q;');
    end;

    [Test]
    procedure Named_ReadByReference()
    begin
        Named('varshow', 'Q;Yes;C;');
    end;

    [Test]
    procedure Named_AssignedThenByReference()
    begin
        Named('giventhenvar', 'Q;C;');
    end;

    [Test]
    procedure Named_Clear()
    begin
        Named('clear', 'Q;');
    end;

    [Test]
    [HandlerFunctions('ListOK')]
    procedure List_PageRun_PlainExit()
    begin
        State.Start('', '');
        Page.Run(Page::"QPE List");
        Check('Q;');
    end;

    [Test]
    [HandlerFunctions('ListModalOK')]
    procedure List_RunModal_PlainExit()
    begin
        State.Start('', '');
        if Page.RunModal(Page::"QPE List") <> Action::LookupOK then
            Error('not LookupOK');
        Check('Q;');
    end;

    [Test]
    procedure Extension_PlainExit()
    begin
        Base('', 'plain', 'Q;X;C;');
    end;

    [Test]
    procedure Extension_PlainExit_PageFalse()
    begin
        Base('false', 'plain', 'Q;X;');
    end;

    [Test]
    procedure Extension_ExitFalse()
    begin
        Base('', 'false', 'Q;X;');
    end;

    [Test]
    procedure ExtensionNamed_PlainExit()
    begin
        BaseNamed('plain', 'X;C;');
    end;

    [Test]
    procedure ExtensionNamed_FalseByReference()
    begin
        BaseNamed('varfalse', 'X;');
    end;

    [Test]
    [HandlerFunctions('RequestOK')]
    procedure RequestPage_PlainExit_OK()
    begin
        State.Start('', '');
        Report.RunModal(Report::"QPE Report", true);
        Check('Q;C;Pre;');
    end;

    [Test]
    [HandlerFunctions('RequestCancel')]
    procedure RequestPage_PlainExit_Cancel()
    begin
        State.Start('', '');
        Report.RunModal(Report::"QPE Report", true);
        Check('Q;C;');
    end;

    [Test]
    procedure ExtensionNamed_ClearedOnly()
    begin
        BaseNamed('clearonly', 'X;');
    end;

    [Test]
    [HandlerFunctions('RequestFalseOK')]
    procedure RequestPage_False_RunModalId()
    begin
        State.Start('', '');
        Report.RunModal(Report::"QPE Report False");
        Check('Q;Q;Pre;');
    end;

    [Test]
    [HandlerFunctions('RequestFalseOK')]
    procedure RequestPage_False_RunModalWindow()
    begin
        State.Start('', '');
        Report.RunModal(Report::"QPE Report False", true);
        Check('Q;Q;Pre;');
    end;

    // The two refused rows stay last: a refused test marks the ones that run after it.
    [Test]
    procedure ExtensionNamed_FalseAtTheEnd()
    begin
        BaseNamed('false', 'X;');
    end;

    [Test]
    procedure ExtensionNamed_ClearedAfterAssignment()
    begin
        BaseNamed('clear', 'X;');
    end;

    local procedure Unnamed(Form: Text; Expected: Text)
    var
        P: TestPage "QPE Unnamed";
    begin
        State.Start(Form, '');
        P.OpenView();
        P.Close();
        Check(Expected);
    end;

    local procedure Named(Form: Text; Expected: Text)
    var
        P: TestPage "QPE Named";
    begin
        State.Start(Form, '');
        P.OpenView();
        P.Close();
        Check(Expected);
    end;

    local procedure Base(PageForm: Text; ExtForm: Text; Expected: Text)
    var
        P: TestPage "QPE Base";
    begin
        State.Start(PageForm, ExtForm);
        P.OpenView();
        P.Close();
        Check(Expected);
    end;

    local procedure BaseNamed(ExtForm: Text; Expected: Text)
    var
        P: TestPage "QPE Base Named";
    begin
        State.Start('', ExtForm);
        P.OpenView();
        P.Close();
        Check(Expected);
    end;

    local procedure Check(Expected: Text)
    begin
        if State.GetTrace() <> Expected then
            Error('expected %1, got %2', Expected, State.GetTrace());
    end;

    [PageHandler]
    procedure ListOK(var P: TestPage "QPE List")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure ListModalOK(var P: TestPage "QPE List")
    begin
        P.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure RequestOK(var R: TestRequestPage "QPE Report")
    begin
        R.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure RequestCancel(var R: TestRequestPage "QPE Report")
    begin
        R.Cancel().Invoke();
    end;

    [RequestPageHandler]
    procedure RequestFalseOK(var R: TestRequestPage "QPE Report False")
    begin
        R.OK().Invoke();
    end;
}
