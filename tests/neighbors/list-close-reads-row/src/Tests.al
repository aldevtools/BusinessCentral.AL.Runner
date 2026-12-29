codeunit 50101 "NCR Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Row: Record "NCR Row";
        Log: Codeunit "NCR Log";

    [Test]
    procedure List_Next_Close()
    var
        P: TestPage "NCR List";
    begin
        Seed();
        P.OpenView();
        P.Next();
        Log.Forget();
        P.Close();
        Check('RB Q C');
    end;

    [Test]
    procedure List_NoMove_Close()
    var
        P: TestPage "NCR List";
    begin
        Seed();
        P.OpenView();
        Log.Forget();
        P.Close();
        Check('Q C');
    end;

    [Test]
    procedure List_NextPrevious_Close()
    var
        P: TestPage "NCR List";
    begin
        Seed();
        P.OpenView();
        P.Next();
        P.Previous();
        Log.Forget();
        P.Close();
        Check('Q C');
    end;

    [Test]
    procedure List_GoToRecord_Close()
    var
        P: TestPage "NCR List";
    begin
        Seed();
        P.OpenView();
        Row.Get('B');
        P.GoToRecord(Row);
        Log.Forget();
        P.Close();
        Check('RB Q C');
    end;

    [Test]
    procedure List_GoToKey_Close()
    var
        P: TestPage "NCR List";
    begin
        Seed();
        P.OpenView();
        P.GoToKey('C');
        Log.Forget();
        P.Close();
        Check('RC Q C');
    end;

    // Not measured: the row is deleted elsewhere after the move. The answer from before stays.
    [Test]
    procedure List_NextRowDeletedElsewhere_Close()
    var
        Row: Record "NCR Row";
        P: TestPage "NCR List";
    begin
        Seed();
        P.OpenView();
        P.Next();
        Row.Get('B');
        Row.Delete();
        Log.Forget();
        P.Close();
        Check('Q C');
    end;

    // Not measured: the row is changed elsewhere after the move. The answer from before stays.
    [Test]
    procedure List_NextRowChangedElsewhere_Close()
    var
        Row: Record "NCR Row";
        P: TestPage "NCR List";
    begin
        Seed();
        P.OpenView();
        P.Next();
        Row.Get('B');
        Row.Name := 'changed';
        Row.Modify();
        Log.Forget();
        P.Close();
        Check('Q C');
    end;

    [Test]
    procedure List_SetValueNext_Close()
    var
        P: TestPage "NCR List";
    begin
        Seed();
        P.OpenEdit();
        P.Name.SetValue('x');
        P.Next();
        Log.Forget();
        P.Close();
        Check('RB Q C');
    end;

    // Not measured: an unsaved value at the close. The answer from before stays.
    [Test]
    procedure List_NextSetValue_Close()
    var
        P: TestPage "NCR List";
    begin
        Seed();
        P.OpenEdit();
        P.Next();
        P.Name.SetValue('x');
        Log.Forget();
        P.Close();
        Check('Q C');
    end;

    [Test]
    procedure List_FilterNoRows_Close()
    var
        P: TestPage "NCR List";
    begin
        Seed();
        P.OpenView();
        P.Next();
        P.Filter.SetFilter("No.", 'X');
        Log.Forget();
        P.Close();
        Check('Q C');
    end;

    [Test]
    procedure List_ExtensionTrigger_Next_Close()
    var
        P: TestPage "NCR List Ext";
    begin
        Seed();
        P.OpenView();
        P.Next();
        Log.Forget();
        P.Close();
        Check('XB Q C');
    end;

    [Test]
    procedure List_NoTrigger_Next_Close()
    var
        P: TestPage "NCR List No Trigger";
    begin
        Seed();
        P.OpenView();
        P.Next();
        Log.Forget();
        P.Close();
        Check('Q C');
    end;

    [Test]
    procedure List_CurrRecord_Next_Close()
    var
        P: TestPage "NCR List Curr";
    begin
        Seed();
        P.OpenView();
        P.Next();
        Log.Forget();
        P.Close();
        Check('Q C');
    end;

    [Test]
    procedure List_Temporary_Next_Close()
    var
        P: TestPage "NCR List Temp";
    begin
        Seed();
        P.OpenView();
        P.Next();
        Log.Forget();
        P.Close();
        Check('RB Q C');
    end;

    [Test]
    procedure List_Next_Close_ReadFails()
    var
        P: TestPage "NCR List";
    begin
        Seed();
        P.OpenView();
        P.Next();
        Log.Forget();
        Log.FailOn('B');
        asserterror P.Close();
        CheckReadFailed('RB');
    end;

    // Not measured: the page's own code closes it. The answer from before stays.
    [Test]
    procedure List_Next_CurrPageClose()
    var
        P: TestPage "NCR List";
    begin
        Seed();
        P.OpenView();
        P.Next();
        Log.Forget();
        P.CloseIt.Invoke();
        Check('RB Q C RB');
    end;

    // Not measured: the test ends with the page open. The next test reads the log.
    [Test]
    procedure List_Next_LeftOpen_1()
    var
        P: TestPage "NCR List";
    begin
        Seed();
        P.OpenView();
        P.Next();
        Log.Forget();
    end;

    [Test]
    procedure List_Next_LeftOpen_2_Log()
    begin
        Check('Q C');
    end;

    [Test]
    [HandlerFunctions('ModalNextOk')]
    procedure Modal_Next_Ok()
    begin
        Seed();
        Page.RunModal(Page::"NCR List");
        Check('RB Q C');
    end;

    [Test]
    [HandlerFunctions('ModalNextOk')]
    procedure Lookup_Next_Ok()
    var
        ListPage: Page "NCR List";
    begin
        Seed();
        ListPage.LookupMode(true);
        ListPage.RunModal();
        Check('RB Q C');
    end;

    [Test]
    [HandlerFunctions('ModalNextCancel')]
    procedure Lookup_Next_Cancel()
    var
        ListPage: Page "NCR List";
    begin
        Seed();
        ListPage.LookupMode(true);
        ListPage.RunModal();
        Check('RB RB Q C');
    end;

    // Not measured: the handler leaves the page open. The answer from before stays.
    [Test]
    [HandlerFunctions('ModalNextLeftOpen')]
    procedure Modal_Next_LeftOpen()
    begin
        Seed();
        Page.RunModal(Page::"NCR List");
        Check('Q C');
    end;

    // Not measured: the handler raises an error. The answer from before stays.
    [Test]
    [HandlerFunctions('ModalNextError')]
    procedure Modal_Next_HandlerError()
    begin
        Seed();
        asserterror Page.RunModal(Page::"NCR List");
        Check('');
    end;

    [Test]
    [HandlerFunctions('ModalNextFailOk')]
    procedure Modal_Next_Ok_ReadFails()
    begin
        Seed();
        asserterror Page.RunModal(Page::"NCR List");
        CheckReadFailed('RB');
    end;

    [Test]
    [HandlerFunctions('RunNextClose')]
    procedure Run_Next_Close()
    begin
        Seed();
        Page.Run(Page::"NCR List");
        Check('RB Q C');
    end;

    [Test]
    procedure Worksheet_Next_Close()
    var
        P: TestPage "NCR Worksheet";
    begin
        Seed();
        P.OpenView();
        P.Next();
        Log.Forget();
        P.Close();
        Check('RB Q C');
    end;

    [Test]
    procedure Worksheet_FirstLastPreviousFirst_Close()
    var
        P: TestPage "NCR Worksheet";
    begin
        Seed();
        P.OpenView();
        P.First();
        P.Last();
        P.Previous();
        P.First();
        Log.Forget();
        P.Close();
        Check('RA Q C');
    end;

    [Test]
    procedure Card_Next_Close()
    var
        P: TestPage "NCR Card";
    begin
        Seed();
        P.OpenView();
        P.Next();
        Log.Forget();
        P.Close();
        Check('Q C');
    end;

    [Test]
    procedure Part_Next_Close()
    var
        P: TestPage "NCR Host One";
    begin
        Seed();
        P.OpenView();
        P.Lines.Next();
        Log.Forget();
        P.Close();
        Check('PB Q C');
    end;

    [Test]
    procedure Part_GoToKey_Close()
    var
        P: TestPage "NCR Host One";
    begin
        Seed();
        P.OpenView();
        P.Lines.GoToKey('C');
        Log.Forget();
        P.Close();
        Check('PC Q C');
    end;

    [Test]
    procedure Part_SetValueNext_Close()
    var
        P: TestPage "NCR Host One";
    begin
        Seed();
        P.OpenEdit();
        P.Lines.Name.SetValue('x');
        P.Lines.Next();
        Log.Forget();
        P.Close();
        Check('PB Q C');
    end;

    // Not measured: the host holds an unsaved value. The answer from before stays.
    [Test]
    procedure Part_Next_HostUnsaved_Close()
    var
        P: TestPage "NCR Host One";
    begin
        Seed();
        P.OpenEdit();
        P.Lines.Next();
        P.Name.SetValue('x');
        Log.Forget();
        P.Close();
        Check('Q C');
    end;

    [Test]
    procedure Part_Next_Close_ReadFails()
    var
        P: TestPage "NCR Host One";
    begin
        Seed();
        P.OpenView();
        P.Lines.Next();
        Log.Forget();
        Log.FailOn('B');
        asserterror P.Close();
        CheckReadFailed('PB');
    end;

    [Test]
    procedure TwoParts_OneNext_Close()
    var
        P: TestPage "NCR Host Two";
    begin
        Seed();
        P.OpenView();
        P.Lines2.Next();
        Log.Forget();
        P.Close();
        Check('SB Q C');
    end;

    [Test]
    procedure TwoParts_BothNext_Close()
    var
        P: TestPage "NCR Host Two";
    begin
        Seed();
        P.OpenView();
        P.Lines.Next();
        P.Lines2.Next();
        Log.Forget();
        P.Close();
        Check('SB PB Q C');
    end;

    [ModalPageHandler]
    procedure ModalNextOk(var P: TestPage "NCR List")
    begin
        P.Next();
        Log.Forget();
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure ModalNextCancel(var P: TestPage "NCR List")
    begin
        P.Next();
        Log.Forget();
        P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure ModalNextLeftOpen(var P: TestPage "NCR List")
    begin
        P.Next();
        Log.Forget();
    end;

    [ModalPageHandler]
    procedure ModalNextError(var P: TestPage "NCR List")
    begin
        P.Next();
        Log.Forget();
        Error('handler error');
    end;

    [ModalPageHandler]
    procedure ModalNextFailOk(var P: TestPage "NCR List")
    begin
        P.Next();
        Log.Forget();
        Log.FailOn('B');
        P.OK().Invoke();
    end;

    [PageHandler]
    procedure RunNextClose(var P: TestPage "NCR List")
    begin
        P.Next();
        Log.Forget();
        P.Close();
    end;

    [Test]
    procedure Worksheet_EmptyView_NoLine()
    var
        P: TestPage "NCR Worksheet";
    begin
        Seed();
        Row.DeleteAll();
        P.OpenView();
        Log.Add(Format(P.Next()));
        P.Close();
        Check('No Q C');
    end;

    [Test]
    procedure Worksheet_PartDeclaresVisible_NoLine()
    var
        P: TestPage "NCR Worksheet Host Vis";
    begin
        Seed();
        P.OpenView();
        Log.Forget();
        Log.Add(Format(P.Next()));
        Check('No');
    end;

    // Last in this codeunit: a refused test flags the tests after it.
    // Not measured: what a failed Get of the read at the close raises. BC runs the read, so passing without it would be false:
    // refused.
    [Test]
    procedure List_Next_Close_ReadFailsWithGet()
    var
        P: TestPage "NCR List";
    begin
        Seed();
        P.OpenView();
        P.Next();
        Log.Forget();
        Log.FailByGetOn('B');
        P.Close();
        Check('Q C');
    end;

    local procedure Seed()
    var
        Host: Record "NCR Host";
        RowNo: Code[10];
    begin
        Log.FailOn('');
        Row.DeleteAll();
        Host.DeleteAll();
        foreach RowNo in 'A,B,C'.Split(',') do begin
            Row."No." := RowNo;
            Row.Name := RowNo;
            Row.Insert();
        end;
        Host."No." := 'H';
        Host.Insert();
        Log.Forget();
    end;

    /// The error of a failed read at the close is the last error, and only that read ran.
    local procedure CheckReadFailed(Want: Text)
    begin
        if GetLastErrorCode() <> 'TestWrapped' then
            Error('code %1, text %2', GetLastErrorCode(), GetLastErrorText());
        if GetLastErrorText() <> 'One or more errors occurred while closing the page.\\Raised for B' then
            Error('text %1', GetLastErrorText());
        Check(Want);
    end;

    local procedure Check(Want: Text)
    var
        Got: Text;
    begin
        Got := Log.Take();
        if Got <> Want then
            Error('got "%1", want "%2"', Got, Want);
    end;
}
