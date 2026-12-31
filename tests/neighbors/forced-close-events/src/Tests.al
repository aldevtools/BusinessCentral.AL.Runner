codeunit 58702 "NB FC Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Trace: Codeunit "NB FC Log";

    local procedure Rows(Count: Integer)
    var
        Row: Record "NB FC Row";
        i: Integer;
    begin
        Row.DeleteAll();
        for i := 1 to Count do begin
            Row.Id := i * 10;
            Row.Num := 1;
            Row.Insert();
        end;
        Trace.Reset();
    end;

    [Test]
    procedure Card_DeletesOnlyRow()
    var
        Card: TestPage "NB FC Card";
    begin
        Rows(1);
        Card.OpenEdit();
        Card.Delete.Invoke();
        Error(Trace.Get());
    end;

    // Control for the row below: what an action on an open card with row 20 logs after the open.
    [Test]
    procedure Card_ActionOnAnOpenRow()
    var
        Row: Record "NB FC Row";
        Card: TestPage "NB FC Card";
    begin
        Rows(2);
        Row.Get(10);
        Row.Delete();
        Card.OpenEdit();
        Trace.Add('|');
        Card.Nothing.Invoke();
        Error(Trace.Get());
    end;

    [Test]
    procedure Card_VetoThenAnotherActionReads()
    var
        Card: TestPage "NB FC Card";
    begin
        Rows(2);
        Card.OpenEdit();
        Trace.SetVeto(true);
        Card.Delete.Invoke();
        Trace.Add('|');
        Card.Nothing.Invoke();
        Error(Trace.Get());
    end;

    [Test]
    [HandlerFunctions('VetoHandler')]
    procedure Modal_VetoWithRowLeft()
    var
        Row: Record "NB FC Row";
        Answer: Action;
    begin
        Rows(2);
        Row.Get(10);
        Answer := Page.RunModal(Page::"NB FC Card", Row);
        Error(Trace.Get() + Format(Answer));
    end;

    [ModalPageHandler]
    procedure VetoHandler(var Card: TestPage "NB FC Card")
    begin
        Trace.SetVeto(true);
        Card.Delete.Invoke();
        Trace.Add('handler end');
    end;

    [Test]
    [HandlerFunctions('LeaveHandler')]
    procedure Modal_RowLeftTheViewStillStored()
    var
        Row: Record "NB FC Row";
    begin
        Rows(1);
        Row.Get(10);
        Page.RunModal(Page::"NB FC Card", Row);
        Error(Trace.Get());
    end;

    [ModalPageHandler]
    procedure LeaveHandler(var Card: TestPage "NB FC Card")
    begin
        Card.Leave.Invoke();
        Trace.Add('handler end');
    end;

    [Test]
    procedure Document_PartWithoutCloseCode()
    var
        Doc: TestPage "NB FC Doc Plain Part";
    begin
        Rows(1);
        Doc.OpenEdit();
        Doc.Delete.Invoke();
        Error(Trace.Get());
    end;

    [Test]
    procedure Document_PartWithCloseSubscriber()
    var
        Doc: TestPage "NB FC Doc Heard Part";
    begin
        Rows(1);
        Doc.OpenEdit();
        Doc.Delete.Invoke();
        Error(Trace.Get());
    end;

    [Test]
    procedure Card_NoSubscriber()
    var
        Card: TestPage "NB FC Unheard Card";
    begin
        Rows(1);
        Card.OpenEdit();
        Card.Delete.Invoke();
        Error(Trace.Get());
    end;

    [Test]
    procedure List_StaysOpen()
    var
        List: TestPage "NB FC List";
    begin
        Rows(1);
        List.OpenEdit();
        List.Delete.Invoke();
        Error(Trace.Get());
    end;

    [Test]
    procedure Card_TemporarySource()
    var
        Card: TestPage "NB FC Temp Card";
    begin
        Rows(0);
        Card.OpenEdit();
        Card.Delete.Invoke();
        Error(Trace.Get());
    end;

    [Test]
    procedure Card_ExtensionCloseTrigger()
    var
        Row: Record "NB FC Base Row";
        Card: TestPage "NB FC Base Card";
    begin
        Trace.Reset();
        Row.DeleteAll();
        Row.Id := 10;
        Row.Insert();
        Card.OpenEdit();
        Card.Delete.Invoke();
        Error(Trace.Get());
    end;

    // The subscriber's error does not reach the test: the answer before the rule.
    // The query subscriber's error is a message; no handler takes it, so BC raises it.
    [Test]
    procedure Card_SubscriberRaises()
    var
        Card: TestPage "NB FC Card";
    begin
        Rows(1);
        Card.OpenEdit();
        Trace.SetRaise(true);
        asserterror Card.Delete.Invoke();
        Trace.Add(GetLastErrorCode() + '|' + GetLastErrorText());
        Error(Trace.Get());
    end;

    [Test]
    procedure Card_CloseSubscriberRaises()
    var
        Card: TestPage "NB FC Card";
    begin
        Rows(1);
        Card.OpenEdit();
        Trace.SetRaiseClose(true);
        asserterror Card.Delete.Invoke();
        Trace.Add(GetLastErrorCode() + '|' + GetLastErrorText());
        Error(Trace.Get());
    end;

    // A taken message keeps the page open; the later Close() shows it again and returns.
    [Test]
    [HandlerFunctions('ShownHandler')]
    procedure Card_TakenRaiseThenClose()
    var
        Card: TestPage "NB FC Card";
    begin
        Rows(2);
        Card.OpenEdit();
        Trace.SetRaise(true);
        Card.Delete.Invoke();
        Trace.Add(GetLastErrorCode());
        Card.Close();
        Trace.Add(GetLastErrorCode() + '|' + GetLastErrorText());
        Error(Trace.Get());
    end;

    [MessageHandler]
    procedure ShownHandler(Message: Text[1024])
    begin
        Trace.Add('message ' + Message);
    end;

    // The action is a RunObject one: no cell, the answer before the rule.
    [Test]
    procedure Card_RunObjectDeletes()
    var
        Card: TestPage "NB FC Card";
    begin
        Rows(2);
        Card.OpenEdit();
        Card.DeleteByObject.Invoke();
        Error(Trace.Get());
    end;

    // Cards without a source table: the later closes of this change ask them for no record, the answer before the rule.
    [Test]
    procedure NoSource_QueryRaisesOnClose()
    var
        Card: TestPage "NB FC No Source Card";
    begin
        Rows(1);
        Card.OpenView();
        Trace.SetRaise(true);
        Card.Close();
        Trace.Add(GetLastErrorCode() + '|' + GetLastErrorText());
        Error(Trace.Get());
    end;

    [Test]
    procedure NoSource_QueryVetoesClose()
    var
        Card: TestPage "NB FC No Source Card";
    begin
        Rows(1);
        Card.OpenEdit();
        Trace.SetVeto(true);
        Card.Close();
        Trace.Add(GetLastErrorCode() + '|' + GetLastErrorText());
        Error(Trace.Get());
    end;

    [Test]
    [HandlerFunctions('NoSourceVetoHandler')]
    procedure NoSource_ModalQueryVetoes()
    begin
        Rows(1);
        Page.RunModal(Page::"NB FC No Source Card");
        Error(Trace.Get());
    end;

    [ModalPageHandler]
    procedure NoSourceVetoHandler(var Card: TestPage "NB FC No Source Card")
    begin
        Trace.SetVeto(true);
        Card.Close();
        Trace.Add('handler end');
    end;

    // Main refuses this one; it runs last, so no test runs after a refused one.
    [Test]
    procedure TrigPart_VetoRereadsPartAndKeepsError()
    var
        Doc: TestPage "NB FC Trig Doc";
    begin
        Rows(2);
        Doc.OpenEdit();
        Trace.SetVeto(true);
        Doc.Delete.Invoke();
        Trace.Add(GetLastErrorCode());
        Doc.Close();
        Trace.Add(GetLastErrorCode());
        Error(Trace.Get());
    end;
}
