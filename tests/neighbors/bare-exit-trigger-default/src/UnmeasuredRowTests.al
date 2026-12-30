codeunit 78665 "Neighbors BE Unmeasured Tests"
{
    Subtype = Test;

    var
        S: Codeunit "Neighbors BE State";

    [Test]
    procedure VetoSplit_Exit()
    begin
        SplitVeto('O:exit');
    end;

    [Test]
    procedure VetoSplit_Ext()
    begin
        SplitVeto('X:no');
    end;

    [Test]
    procedure VetoDelayed_Exit()
    begin
        DelayedVeto('O:exit');
    end;

    [Test]
    procedure VetoWorksheet_Exit()
    var
        P: TestPage "Neighbors BE Work";
    begin
        Start('O:exit');
        P.OpenEdit();
        P.New();
        P.Id.SetValue(1);
        P.Name.SetValue('b');
        P.Close();
        CheckNotStored(1);
    end;

    [Test]
    procedure VetoBlankKey_Exit()
    var
        P: TestPage "Neighbors BE Blank";
    begin
        Start('O:exit');
        P.OpenNew();
        P.Name.SetValue('b');
        P.Close();
        CheckNotStored(0);
    end;

    // Last: main refuses it, and the tests that ran after it would be flagged there.
    [Test]
    procedure VetoDelayed_Named()
    begin
        DelayedVeto('O:no');
    end;

    local procedure SplitVeto(Mode: Text)
    var
        Head: Record "Neighbors BE Head";
        H: TestPage "Neighbors BE SplitHost";
    begin
        Head.DeleteAll();
        Head.Id := 1;
        Head.Insert();
        Start(Mode);
        H.OpenEdit();
        H.Lines.New();
        H.Lines.Id.SetValue(1);
        H.Lines.Name.SetValue('b');
        H.Close();
        CheckNotStored(1);
    end;

    local procedure DelayedVeto(Mode: Text)
    var
        P: TestPage "Neighbors BE Delayed";
    begin
        Start(Mode);
        P.OpenNew();
        P.Id.SetValue(1);
        P.Name.SetValue('b');
        P.Close();
        CheckNotStored(1);
    end;

    local procedure Start(Mode: Text)
    var
        Row: Record "Neighbors BE Row";
    begin
        Row.DeleteAll();
        S.Init(Mode);
        Commit();
    end;

    local procedure CheckNotStored(Id: Integer)
    var
        Row: Record "Neighbors BE Row";
    begin
        if Row.Get(Id) then
            Error('row %1 is stored', Id);
    end;
}
