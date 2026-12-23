codeunit 64673 "NB Close Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "CRD Log";

    [Test]
    [HandlerFunctions('HNone')]
    procedure Dialog_CallAfterRefusedRun()
    var
        Dialog: Page "CRD Dialog";
    begin
        Log.Reset();
        Dialog.Run();
        Dialog.SetDetails('again');
        Error('%1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HNone,MNone')]
    procedure Dialog_RunModalAfterRefusedRun()
    var
        Dialog: Page "CRD Dialog";
    begin
        Log.Reset();
        Dialog.Run();
        Error('%1; %2', Format(Dialog.RunModal()), Log.Get());
    end;

    [Test]
    [HandlerFunctions('HOkC')]
    procedure Card_Run_Vetoed_HandlerOk()
    var
        Card: Page "CRD Card";
    begin
        Log.Reset();
        Card.Run();
        Error('%1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('HNoneC')]
    procedure Card_SecondRunModalAfterVeto()
    var
        Card: Page "CRD Card";
    begin
        Log.Reset();
        Card.RunModal();
        Error('%1; %2', Format(Card.RunModal()), Log.Get());
    end;

    [PageHandler]
    procedure HNone(var Dialog: TestPage "CRD Dialog")
    begin
        Log.Add('handler');
    end;

    [ModalPageHandler]
    procedure MNone(var Dialog: TestPage "CRD Dialog")
    begin
        Log.Add('mhandler');
    end;

    [ModalPageHandler]
    procedure HNoneC(var Card: TestPage "CRD Card")
    begin
        Log.Add('handler');
    end;

    [PageHandler]
    procedure HOkC(var Card: TestPage "CRD Card")
    begin
        Log.Add('handler');
        Card.OK().Invoke();
    end;
}
