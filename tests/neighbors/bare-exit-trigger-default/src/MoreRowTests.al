codeunit 78668 "Neighbors BE More Row Tests"
{
    Subtype = Test;

    var
        S: Codeunit "Neighbors BE State";

    [Test]
    procedure VetoDocument_Exit()
    begin
        DocumentVeto('O:exit');
    end;

    [Test]
    procedure VetoDocument_Named()
    begin
        DocumentVeto('O:no');
    end;

    [Test]
    procedure VetoDocument_Skipped()
    begin
        DocumentVeto('O:skip');
    end;

    [Test]
    procedure VetoDeepPart_Exit()
    var
        Head: Record "Neighbors BE Head";
        H: TestPage "Neighbors BE Deep Host";
    begin
        Head.DeleteAll();
        Head.Id := 1;
        Head.Insert();
        Start('O:exit');
        H.OpenEdit();
        H.Mid.Lines.New();
        H.Mid.Lines.Id.SetValue(1);
        H.Mid.Lines.Name.SetValue('b');
        H.Close();
        CheckNotStored();
    end;

    [Test]
    procedure VetoExtensionWorksheet_Ext()
    var
        P: TestPage "Neighbors BE Ext Work";
    begin
        Start('X:no');
        P.OpenEdit();
        P.New();
        P.Id.SetValue(1);
        P.Name.SetValue('b');
        P.Close();
        CheckNotStored();
    end;

    [Test]
    [HandlerFunctions('InsertReportHandler')]
    procedure VetoRequestPage_Exit()
    begin
        Start('O:exit');
        Report.RunModal(Report::"Neighbors BE Insert Report", true);
        CheckNotStored();
    end;

    [RequestPageHandler]
    procedure InsertReportHandler(var R: TestRequestPage "Neighbors BE Insert Report")
    begin
        R.New();
        R.Id.SetValue(1);
        R.Name.SetValue('b');
        R.OK().Invoke();
    end;

    local procedure DocumentVeto(Mode: Text)
    var
        P: TestPage "Neighbors BE Doc";
    begin
        Start(Mode);
        P.OpenNew();
        P.Id.SetValue(1);
        P.Name.SetValue('b');
        P.Close();
        CheckNotStored();
    end;

    local procedure Start(Mode: Text)
    var
        Row: Record "Neighbors BE Row";
    begin
        Row.DeleteAll();
        S.Init(Mode);
        Commit();
    end;

    local procedure CheckNotStored()
    var
        Row: Record "Neighbors BE Row";
    begin
        if Row.Get(1) then
            Error('row 1 is stored');
    end;
}
