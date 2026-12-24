// The shapes next to OK in a ModalPageHandler over a line the table refuses to save (al-runner issue 10806). The pinned cells are
// corpus:"CEM Document Tests"/DocumentStaticRunModal_HandlerLineRefusesOk_NoError and its two siblings; every other test here
// differs from them in one fact (or reads what they do not measure) and is refused, as on main.
codeunit 50120 "RL Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "RL Log";
        Handled: Boolean;

    // The pinned cell.
    [Test]
    [HandlerFunctions('PinnedShapeHandler')]
    procedure PinnedShape()
    var
        Row: Record "RL Row";
        Res: Action;
    begin
        Setup(Row, '');
        asserterror begin
            Res := Page.RunModal(Page::"RL Doc", Row);
            Error('END %1 %2', Res, Log.Peek());
        end;
        ExpectNone();
    end;

    [ModalPageHandler]
    procedure PinnedShapeHandler(var P: TestPage "RL Doc")
    begin
        P.Lines.First();
        P.Lines.Qty.SetValue(-1);
        P.OK().Invoke();
    end;

    // A modal run of another page after it.
    [Test]
    [HandlerFunctions('ModalRunAfterRunHandler,NextPageHandler')]
    procedure ModalRunAfterRun()
    var
        Row: Record "RL Row";
        Second: Record "RL Row";
        Res: Action;
    begin
        Setup(Row, '');
        Second.Get('R1');
        asserterror begin
            Res := Page.RunModal(Page::"RL Doc", Row);
            Res := Page.RunModal(Page::"RL Card", Second);
            Error('END %1 %2', Res, Log.Peek());
        end;
        if GetLastErrorText() <> 'END LookupCancel L-mod; Q LookupCancel; C; ' then
            Error(GetLastErrorText());
    end;

    [ModalPageHandler]
    procedure ModalRunAfterRunHandler(var P: TestPage "RL Doc")
    begin
        P.Lines.First();
        P.Lines.Qty.SetValue(-1);
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure NextPageHandler(var P: TestPage "RL Card")
    begin
    end;

    // The pinned cell after an error the handler caught.
    [Test]
    [HandlerFunctions('CaughtFirstHandler')]
    procedure CaughtFirst()
    var
        Row: Record "RL Row";
        Res: Action;
    begin
        Setup(Row, '');
        asserterror begin
            Res := Page.RunModal(Page::"RL Doc", Row);
            Error('END %1 %2', Res, Log.Peek());
        end;
        ExpectNone();
    end;

    [ModalPageHandler]
    procedure CaughtFirstHandler(var P: TestPage "RL Doc")
    begin
        asserterror Error('caught');
        P.Lines.First();
        P.Lines.Qty.SetValue(-1);
        P.OK().Invoke();
    end;

    // The same, caught by a TryFunction.
    [Test]
    [HandlerFunctions('CaughtFirstByTryHandler')]
    procedure CaughtFirstByTry()
    var
        Row: Record "RL Row";
        Res: Action;
    begin
        Setup(Row, '');
        asserterror begin
            Res := Page.RunModal(Page::"RL Doc", Row);
            Error('END %1 %2', Res, Log.Peek());
        end;
        ExpectNone();
    end;

    [ModalPageHandler]
    procedure CaughtFirstByTryHandler(var P: TestPage "RL Doc")
    begin
        if TryFail() then;
        P.Lines.First();
        P.Lines.Qty.SetValue(-1);
        P.OK().Invoke();
    end;

    // Cancel instead of OK.
    [Test]
    [HandlerFunctions('CancelHandler')]
    procedure Cancel()
    var
        Row: Record "RL Row";
        Res: Action;
    begin
        Setup(Row, '');
        asserterror begin
            Res := Page.RunModal(Page::"RL Doc", Row);
            Error('END %1 %2', Res, Log.Peek());
        end;
        ExpectNone();
    end;

    [ModalPageHandler]
    procedure CancelHandler(var P: TestPage "RL Doc")
    begin
        P.Lines.First();
        P.Lines.Qty.SetValue(-1);
        P.Cancel().Invoke();
    end;

    // The handler goes on after OK: an error.
    [Test]
    [HandlerFunctions('ErrorAfterOkHandler')]
    procedure ErrorAfterOk()
    var
        Row: Record "RL Row";
        Res: Action;
    begin
        Setup(Row, '');
        asserterror begin
            Res := Page.RunModal(Page::"RL Doc", Row);
            Error('END %1 %2', Res, Log.Peek());
        end;
        ExpectNone();
    end;

    [ModalPageHandler]
    procedure ErrorAfterOkHandler(var P: TestPage "RL Doc")
    begin
        P.Lines.First();
        P.Lines.Qty.SetValue(-1);
        P.OK().Invoke();
        Error('handler error');
    end;

    // The handler goes on after OK: a caught error.
    [Test]
    [HandlerFunctions('CaughtErrorAfterOkHandler')]
    procedure CaughtErrorAfterOk()
    var
        Row: Record "RL Row";
        Res: Action;
    begin
        Setup(Row, '');
        asserterror begin
            Res := Page.RunModal(Page::"RL Doc", Row);
            Error('END %1 %2', Res, Log.Peek());
        end;
        ExpectNone();
    end;

    [ModalPageHandler]
    procedure CaughtErrorAfterOkHandler(var P: TestPage "RL Doc")
    begin
        P.Lines.First();
        P.Lines.Qty.SetValue(-1);
        P.OK().Invoke();
        asserterror Error('later');
    end;

    // The handler goes on after OK: a write.
    [Test]
    [HandlerFunctions('WriteAfterOkHandler')]
    procedure WriteAfterOk()
    var
        Row: Record "RL Row";
        Res: Action;
    begin
        Setup(Row, '');
        asserterror begin
            Res := Page.RunModal(Page::"RL Doc", Row);
            Error('END %1 %2', Res, Log.Peek());
        end;
        ExpectNone();
    end;

    [ModalPageHandler]
    procedure WriteAfterOkHandler(var P: TestPage "RL Doc")
    var
        Trace: Record "RL Trace";
    begin
        P.Lines.First();
        P.Lines.Qty.SetValue(-1);
        P.OK().Invoke();
        Trace.Id := 5;
        Trace.Insert();
    end;

    // The handler goes on after OK: a read of the page.
    [Test]
    [HandlerFunctions('ReadAfterOkHandler')]
    procedure ReadAfterOk()
    var
        Row: Record "RL Row";
        Res: Action;
    begin
        Setup(Row, '');
        asserterror begin
            Res := Page.RunModal(Page::"RL Doc", Row);
            Error('END %1 %2', Res, Log.Peek());
        end;
        ExpectNone();
    end;

    [ModalPageHandler]
    procedure ReadAfterOkHandler(var P: TestPage "RL Doc")
    begin
        P.Lines.First();
        P.Lines.Qty.SetValue(-1);
        P.OK().Invoke();
        Log.Add(P.Name.Value());
    end;

    // The handler goes on after OK: a second OK.
    [Test]
    [HandlerFunctions('SecondOkHandler')]
    procedure SecondOk()
    var
        Row: Record "RL Row";
        Res: Action;
    begin
        Setup(Row, '');
        asserterror begin
            Res := Page.RunModal(Page::"RL Doc", Row);
            Error('END %1 %2', Res, Log.Peek());
        end;
        ExpectNone();
    end;

    [ModalPageHandler]
    procedure SecondOkHandler(var P: TestPage "RL Doc")
    begin
        P.Lines.First();
        P.Lines.Qty.SetValue(-1);
        P.OK().Invoke();
        P.OK().Invoke();
    end;

    // The last error OK leaves, read by the handler.
    [Test]
    [HandlerFunctions('LastErrorInHandlerHandler')]
    procedure LastErrorInHandler()
    var
        Row: Record "RL Row";
        Res: Action;
    begin
        Setup(Row, '');
        asserterror begin
            Res := Page.RunModal(Page::"RL Doc", Row);
            Error('END %1 %2', Res, Log.Peek());
        end;
        ExpectNone();
    end;

    [ModalPageHandler]
    procedure LastErrorInHandlerHandler(var P: TestPage "RL Doc")
    begin
        P.Lines.First();
        P.Lines.Qty.SetValue(-1);
        P.OK().Invoke();
        Log.Add(GetLastErrorText());
    end;

    // OK under an asserterror of the handler.
    [Test]
    [HandlerFunctions('OkUnderAssertErrorHandler')]
    procedure OkUnderAssertError()
    var
        Row: Record "RL Row";
        Res: Action;
    begin
        Setup(Row, '');
        asserterror begin
            Res := Page.RunModal(Page::"RL Doc", Row);
            Error('END %1 %2', Res, Log.Peek());
        end;
        ExpectNone();
    end;

    [ModalPageHandler]
    procedure OkUnderAssertErrorHandler(var P: TestPage "RL Doc")
    begin
        P.Lines.First();
        P.Lines.Qty.SetValue(-1);
        asserterror P.OK().Invoke();
    end;

    // OK in a procedure the handler calls.
    [Test]
    [HandlerFunctions('OkInProcedureHandler')]
    procedure OkInProcedure()
    var
        Row: Record "RL Row";
        Res: Action;
    begin
        Setup(Row, '');
        asserterror begin
            Res := Page.RunModal(Page::"RL Doc", Row);
            Error('END %1 %2', Res, Log.Peek());
        end;
        ExpectNone();
    end;

    [ModalPageHandler]
    procedure OkInProcedureHandler(var P: TestPage "RL Doc")
    begin
        P.Lines.First();
        P.Lines.Qty.SetValue(-1);
        InvokeOk(P);
    end;

    // OK in a TryFunction whose result is used.
    [Test]
    [HandlerFunctions('OkInTryFunctionHandler')]
    procedure OkInTryFunction()
    var
        Row: Record "RL Row";
        Res: Action;
    begin
        Setup(Row, '');
        asserterror begin
            Res := Page.RunModal(Page::"RL Doc", Row);
            Error('END %1 %2', Res, Log.Peek());
        end;
        ExpectNone();
    end;

    [ModalPageHandler]
    procedure OkInTryFunctionHandler(var P: TestPage "RL Doc")
    begin
        P.Lines.First();
        P.Lines.Qty.SetValue(-1);
        if TryOk(P) then;
    end;

    // OK in a TryFunction called as a statement.
    [Test]
    [HandlerFunctions('OkInTryStatementHandler')]
    procedure OkInTryStatement()
    var
        Row: Record "RL Row";
        Res: Action;
    begin
        Setup(Row, '');
        asserterror begin
            Res := Page.RunModal(Page::"RL Doc", Row);
            Error('END %1 %2', Res, Log.Peek());
        end;
        ExpectNone();
    end;

    [ModalPageHandler]
    procedure OkInTryStatementHandler(var P: TestPage "RL Doc")
    begin
        P.Lines.First();
        P.Lines.Qty.SetValue(-1);
        TryOk(P);
    end;

    // A value typed into an Integer field.
    [Test]
    [HandlerFunctions('IntegerFieldHandler')]
    procedure IntegerField()
    var
        Row: Record "RL Row";
        Res: Action;
    begin
        Setup(Row, '');
        asserterror begin
            Res := Page.RunModal(Page::"RL Doc", Row);
            Error('END %1 %2', Res, Log.Peek());
        end;
        ExpectNone();
    end;

    [ModalPageHandler]
    procedure IntegerFieldHandler(var P: TestPage "RL Doc")
    begin
        P.Lines.First();
        P.Lines.Pieces.SetValue(7);
        P.OK().Invoke();
    end;

    // A value typed into a Text field.
    [Test]
    [HandlerFunctions('TextFieldHandler')]
    procedure TextField()
    var
        Row: Record "RL Row";
        Res: Action;
    begin
        Setup(Row, '');
        asserterror begin
            Res := Page.RunModal(Page::"RL Doc", Row);
            Error('END %1 %2', Res, Log.Peek());
        end;
        ExpectNone();
    end;

    [ModalPageHandler]
    procedure TextFieldHandler(var P: TestPage "RL Doc")
    begin
        P.Lines.First();
        P.Lines.Remark.SetValue('x');
        P.OK().Invoke();
    end;

    // Two values typed into the line.
    [Test]
    [HandlerFunctions('TwoValuesHandler')]
    procedure TwoValues()
    var
        Row: Record "RL Row";
        Res: Action;
    begin
        Setup(Row, '');
        asserterror begin
            Res := Page.RunModal(Page::"RL Doc", Row);
            Error('END %1 %2', Res, Log.Peek());
        end;
        ExpectNone();
    end;

    [ModalPageHandler]
    procedure TwoValuesHandler(var P: TestPage "RL Doc")
    begin
        P.Lines.First();
        P.Lines.Qty.SetValue(-1);
        P.Lines.Pieces.SetValue(7);
        P.OK().Invoke();
    end;

    // No First before the value.
    [Test]
    [HandlerFunctions('NoFirstHandler')]
    procedure NoFirst()
    var
        Row: Record "RL Row";
        Res: Action;
    begin
        Setup(Row, '');
        asserterror begin
            Res := Page.RunModal(Page::"RL Doc", Row);
            Error('END %1 %2', Res, Log.Peek());
        end;
        ExpectNone();
    end;

    [ModalPageHandler]
    procedure NoFirstHandler(var P: TestPage "RL Doc")
    begin
        P.Lines.Qty.SetValue(-1);
        P.OK().Invoke();
    end;

    // The second line.
    [Test]
    [HandlerFunctions('SecondLineHandler')]
    procedure SecondLine()
    var
        Row: Record "RL Row";
        Res: Action;
    begin
        Setup(Row, '');
        asserterror begin
            Res := Page.RunModal(Page::"RL Doc", Row);
            Error('END %1 %2', Res, Log.Peek());
        end;
        ExpectNone();
    end;

    [ModalPageHandler]
    procedure SecondLineHandler(var P: TestPage "RL Doc")
    begin
        P.Lines.First();
        P.Lines.Next();
        P.Lines.Qty.SetValue(-1);
        P.OK().Invoke();
    end;

    // The header is edited too.
    [Test]
    [HandlerFunctions('HeaderTooHandler')]
    procedure HeaderToo()
    var
        Row: Record "RL Row";
        Res: Action;
    begin
        Setup(Row, '');
        asserterror begin
            Res := Page.RunModal(Page::"RL Doc", Row);
            Error('END %1 %2', Res, Log.Peek());
        end;
        ExpectNone();
    end;

    [ModalPageHandler]
    procedure HeaderTooHandler(var P: TestPage "RL Doc")
    begin
        P.Name.SetValue('edit');
        P.Lines.First();
        P.Lines.Qty.SetValue(-1);
        P.OK().Invoke();
    end;

    // The table trigger writes a row before it raises.
    [Test]
    [HandlerFunctions('TriggerWritesHandler')]
    procedure TriggerWrites()
    var
        Row: Record "RL Row";
        Res: Action;
    begin
        Setup(Row, 'write');
        asserterror begin
            Res := Page.RunModal(Page::"RL Doc", Row);
            Error('END %1 %2', Res, Log.Peek());
        end;
        ExpectNone();
    end;

    [ModalPageHandler]
    procedure TriggerWritesHandler(var P: TestPage "RL Doc")
    begin
        P.Lines.First();
        P.Lines.Qty.SetValue(-1);
        P.OK().Invoke();
    end;

    // The table trigger raises Error('').
    [Test]
    [HandlerFunctions('EmptyErrorHandler')]
    procedure EmptyError()
    var
        Row: Record "RL Row";
        Res: Action;
    begin
        Setup(Row, 'empty');
        asserterror begin
            Res := Page.RunModal(Page::"RL Doc", Row);
            Error('END %1 %2', Res, Log.Peek());
        end;
        ExpectNone();
    end;

    [ModalPageHandler]
    procedure EmptyErrorHandler(var P: TestPage "RL Doc")
    begin
        P.Lines.First();
        P.Lines.Qty.SetValue(-1);
        P.OK().Invoke();
    end;

    // The table trigger writes a row and commits before it raises.
    [Test]
    [HandlerFunctions('TriggerCommitsHandler')]
    procedure TriggerCommits()
    var
        Row: Record "RL Row";
        Res: Action;
    begin
        Setup(Row, 'commit');
        asserterror begin
            Res := Page.RunModal(Page::"RL Doc", Row);
            Error('END %1 %2', Res, Log.Peek());
        end;
        ExpectNone();
    end;

    [ModalPageHandler]
    procedure TriggerCommitsHandler(var P: TestPage "RL Doc")
    begin
        P.Lines.First();
        P.Lines.Qty.SetValue(-1);
        P.OK().Invoke();
    end;

    // The table trigger raises an ErrorInfo.
    [Test]
    [HandlerFunctions('ErrorInfoErrorHandler')]
    procedure ErrorInfoError()
    var
        Row: Record "RL Row";
        Res: Action;
    begin
        Setup(Row, 'errorinfo');
        asserterror begin
            Res := Page.RunModal(Page::"RL Doc", Row);
            Error('END %1 %2', Res, Log.Peek());
        end;
        ExpectNone();
    end;

    [ModalPageHandler]
    procedure ErrorInfoErrorHandler(var P: TestPage "RL Doc")
    begin
        P.Lines.First();
        P.Lines.Qty.SetValue(-1);
        P.OK().Invoke();
    end;

    // The table trigger raises a TestField error.
    [Test]
    [HandlerFunctions('TestFieldErrorHandler')]
    procedure TestFieldError()
    var
        Row: Record "RL Row";
        Res: Action;
    begin
        Setup(Row, 'testfield');
        asserterror begin
            Res := Page.RunModal(Page::"RL Doc", Row);
            Error('END %1 %2', Res, Log.Peek());
        end;
        ExpectNone();
    end;

    [ModalPageHandler]
    procedure TestFieldErrorHandler(var P: TestPage "RL Doc")
    begin
        P.Lines.First();
        P.Lines.Qty.SetValue(-1);
        P.OK().Invoke();
    end;

    // The last error after RunModal, read by the test.
    [Test]
    [HandlerFunctions('LastErrorAfterRunHandler')]
    procedure LastErrorAfterRun()
    var
        Row: Record "RL Row";
        Res: Action;
    begin
        Setup(Row, '');
        asserterror begin
            Res := Page.RunModal(Page::"RL Doc", Row);
            Error('LAST %1', GetLastErrorText());
        end;
        Error(GetLastErrorText());
    end;

    [ModalPageHandler]
    procedure LastErrorAfterRunHandler(var P: TestPage "RL Doc")
    begin
        P.Lines.First();
        P.Lines.Qty.SetValue(-1);
        P.OK().Invoke();
    end;

    // Whether a write transaction is open after RunModal.
    [Test]
    [HandlerFunctions('WriteTransactionAfterRunHandler')]
    procedure WriteTransactionAfterRun()
    var
        Row: Record "RL Row";
        Res: Action;
    begin
        Setup(Row, '');
        asserterror begin
            Res := Page.RunModal(Page::"RL Doc", Row);
            Error('TX %1', Database.IsInWriteTransaction());
        end;
        if GetLastErrorText() <> 'TX No' then
            Error(GetLastErrorText());
    end;

    [ModalPageHandler]
    procedure WriteTransactionAfterRunHandler(var P: TestPage "RL Doc")
    begin
        P.Lines.First();
        P.Lines.Qty.SetValue(-1);
        P.OK().Invoke();
    end;

    // The handler writes and commits before its first page call.
    [Test]
    [HandlerFunctions('CommitFirstHandler')]
    procedure CommitFirst()
    var
        Row: Record "RL Row";
        Res: Action;
    begin
        Setup(Row, '');
        asserterror begin
            Res := Page.RunModal(Page::"RL Doc", Row);
            Error('END %1 %2', Res, Log.Peek());
        end;
        ExpectNone();
    end;

    [ModalPageHandler]
    procedure CommitFirstHandler(var P: TestPage "RL Doc")
    var
        Other: Record "RL Row";
    begin
        Other."Code" := 'W';
        Other.Insert();
        Commit();
        P.Lines.First();
        P.Lines.Qty.SetValue(-1);
        P.OK().Invoke();
    end;

    // The handler goes on after OK: a Message.
    [Test]
    [HandlerFunctions('MessageStatementAfterOkHandler,NoteHandler')]
    procedure MessageStatementAfterOk()
    var
        Row: Record "RL Row";
        Res: Action;
    begin
        Setup(Row, '');
        asserterror begin
            Res := Page.RunModal(Page::"RL Doc", Row);
            Error('END %1 %2', Res, Log.Peek());
        end;
        ExpectNone();
    end;

    [ModalPageHandler]
    procedure MessageStatementAfterOkHandler(var P: TestPage "RL Doc")
    begin
        P.Lines.First();
        P.Lines.Qty.SetValue(-1);
        P.OK().Invoke();
        Message('note');
    end;

    // The handler begins with a Message.
    [Test]
    [HandlerFunctions('MessageStatementBeforeHandler,NoteHandler')]
    procedure MessageStatementBefore()
    var
        Row: Record "RL Row";
        Res: Action;
    begin
        Setup(Row, '');
        asserterror begin
            Res := Page.RunModal(Page::"RL Doc", Row);
            Error('END %1 %2', Res, Log.Peek());
        end;
        ExpectNone();
    end;

    [ModalPageHandler]
    procedure MessageStatementBeforeHandler(var P: TestPage "RL Doc")
    begin
        Message('note');
        P.Lines.First();
        P.Lines.Qty.SetValue(-1);
        P.OK().Invoke();
    end;

    // The handler goes on after OK: IsolatedStorage.Set.
    [Test]
    [HandlerFunctions('StorageStatementAfterOkHandler')]
    procedure StorageStatementAfterOk()
    var
        Row: Record "RL Row";
        Res: Action;
    begin
        Setup(Row, '');
        asserterror begin
            Res := Page.RunModal(Page::"RL Doc", Row);
            Error('END %1 %2', Res, Log.Peek());
        end;
        ExpectNone();
    end;

    [ModalPageHandler]
    procedure StorageStatementAfterOkHandler(var P: TestPage "RL Doc")
    begin
        P.Lines.First();
        P.Lines.Qty.SetValue(-1);
        P.OK().Invoke();
        IsolatedStorage.Set('rl', 'v');
    end;

    // The handler begins with IsolatedStorage.Set.
    [Test]
    [HandlerFunctions('StorageStatementBeforeHandler')]
    procedure StorageStatementBefore()
    var
        Row: Record "RL Row";
        Res: Action;
    begin
        Setup(Row, '');
        asserterror begin
            Res := Page.RunModal(Page::"RL Doc", Row);
            Error('END %1 %2', Res, Log.Peek());
        end;
        ExpectNone();
    end;

    [ModalPageHandler]
    procedure StorageStatementBeforeHandler(var P: TestPage "RL Doc")
    begin
        IsolatedStorage.Set('rl', 'v');
        P.Lines.First();
        P.Lines.Qty.SetValue(-1);
        P.OK().Invoke();
    end;

    // The handler goes on after OK: LockTable.
    [Test]
    [HandlerFunctions('LockStatementAfterOkHandler')]
    procedure LockStatementAfterOk()
    var
        Row: Record "RL Row";
        Res: Action;
    begin
        Setup(Row, '');
        asserterror begin
            Res := Page.RunModal(Page::"RL Doc", Row);
            Error('END %1 %2', Res, Log.Peek());
        end;
        ExpectNone();
    end;

    [ModalPageHandler]
    procedure LockStatementAfterOkHandler(var P: TestPage "RL Doc")
    var
        Other: Record "RL Row";
    begin
        P.Lines.First();
        P.Lines.Qty.SetValue(-1);
        P.OK().Invoke();
        Other.LockTable();
    end;

    // The handler begins with LockTable.
    [Test]
    [HandlerFunctions('LockStatementBeforeHandler')]
    procedure LockStatementBefore()
    var
        Row: Record "RL Row";
        Res: Action;
    begin
        Setup(Row, '');
        asserterror begin
            Res := Page.RunModal(Page::"RL Doc", Row);
            Error('END %1 %2', Res, Log.Peek());
        end;
        ExpectNone();
    end;

    [ModalPageHandler]
    procedure LockStatementBeforeHandler(var P: TestPage "RL Doc")
    var
        Other: Record "RL Row";
    begin
        Other.LockTable();
        P.Lines.First();
        P.Lines.Qty.SetValue(-1);
        P.OK().Invoke();
    end;

    // The handler goes on after OK: DeleteAll of no row.
    [Test]
    [HandlerFunctions('EmptyDeleteStatementAfterOkHandler')]
    procedure EmptyDeleteStatementAfterOk()
    var
        Row: Record "RL Row";
        Res: Action;
    begin
        Setup(Row, '');
        asserterror begin
            Res := Page.RunModal(Page::"RL Doc", Row);
            Error('END %1 %2', Res, Log.Peek());
        end;
        ExpectNone();
    end;

    [ModalPageHandler]
    procedure EmptyDeleteStatementAfterOkHandler(var P: TestPage "RL Doc")
    var
        Other: Record "RL Row";
    begin
        P.Lines.First();
        P.Lines.Qty.SetValue(-1);
        P.OK().Invoke();
        Other.SetRange("Code", 'NONE');
        Other.DeleteAll();
    end;

    // The handler begins with DeleteAll of no row.
    [Test]
    [HandlerFunctions('EmptyDeleteStatementBeforeHandler')]
    procedure EmptyDeleteStatementBefore()
    var
        Row: Record "RL Row";
        Res: Action;
    begin
        Setup(Row, '');
        asserterror begin
            Res := Page.RunModal(Page::"RL Doc", Row);
            Error('END %1 %2', Res, Log.Peek());
        end;
        ExpectNone();
    end;

    [ModalPageHandler]
    procedure EmptyDeleteStatementBeforeHandler(var P: TestPage "RL Doc")
    var
        Other: Record "RL Row";
    begin
        Other.SetRange("Code", 'NONE');
        Other.DeleteAll();
        P.Lines.First();
        P.Lines.Qty.SetValue(-1);
        P.OK().Invoke();
    end;

    // The handler goes on after OK: a record read.
    [Test]
    [HandlerFunctions('ReadStatementAfterOkHandler')]
    procedure ReadStatementAfterOk()
    var
        Row: Record "RL Row";
        Res: Action;
    begin
        Setup(Row, '');
        asserterror begin
            Res := Page.RunModal(Page::"RL Doc", Row);
            Error('END %1 %2', Res, Log.Peek());
        end;
        ExpectNone();
    end;

    [ModalPageHandler]
    procedure ReadStatementAfterOkHandler(var P: TestPage "RL Doc")
    var
        Other: Record "RL Row";
    begin
        P.Lines.First();
        P.Lines.Qty.SetValue(-1);
        P.OK().Invoke();
        if Other.FindFirst() then;
    end;

    // The handler begins with a record read.
    [Test]
    [HandlerFunctions('ReadStatementBeforeHandler')]
    procedure ReadStatementBefore()
    var
        Row: Record "RL Row";
        Res: Action;
    begin
        Setup(Row, '');
        asserterror begin
            Res := Page.RunModal(Page::"RL Doc", Row);
            Error('END %1 %2', Res, Log.Peek());
        end;
        ExpectNone();
    end;

    [ModalPageHandler]
    procedure ReadStatementBeforeHandler(var P: TestPage "RL Doc")
    var
        Other: Record "RL Row";
    begin
        if Other.FindFirst() then;
        P.Lines.First();
        P.Lines.Qty.SetValue(-1);
        P.OK().Invoke();
    end;

    // The handler sets a variable after OK.
    [Test]
    [HandlerFunctions('AssignmentAfterOkHandler')]
    procedure AssignmentAfterOk()
    var
        Row: Record "RL Row";
        Res: Action;
    begin
        Setup(Row, '');
        asserterror begin
            Res := Page.RunModal(Page::"RL Doc", Row);
            Error('END %1 %2', Res, Log.Peek());
        end;
        ExpectNone();
    end;

    [ModalPageHandler]
    procedure AssignmentAfterOkHandler(var P: TestPage "RL Doc")
    begin
        P.Lines.First();
        P.Lines.Qty.SetValue(-1);
        P.OK().Invoke();
        Handled := true;
    end;

    // OnModify calls IsolatedStorage.Set before its error.
    [Test]
    [HandlerFunctions('TriggerStorageHandler')]
    procedure TriggerStorage()
    var
        Row: Record "RL Row";
        Res: Action;
    begin
        Setup(Row, 'storage');
        asserterror begin
            Res := Page.RunModal(Page::"RL Doc", Row);
            Error('END %1 %2', Res, Log.Peek());
        end;
        ExpectNone();
    end;

    [ModalPageHandler]
    procedure TriggerStorageHandler(var P: TestPage "RL Doc")
    begin
        P.Lines.First();
        P.Lines.Qty.SetValue(-1);
        P.OK().Invoke();
    end;

    // OnModify calls LockTable before its error.
    [Test]
    [HandlerFunctions('TriggerLockHandler')]
    procedure TriggerLock()
    var
        Row: Record "RL Row";
        Res: Action;
    begin
        Setup(Row, 'lock');
        asserterror begin
            Res := Page.RunModal(Page::"RL Doc", Row);
            Error('END %1 %2', Res, Log.Peek());
        end;
        ExpectNone();
    end;

    [ModalPageHandler]
    procedure TriggerLockHandler(var P: TestPage "RL Doc")
    begin
        P.Lines.First();
        P.Lines.Qty.SetValue(-1);
        P.OK().Invoke();
    end;

    // OnModify calls DeleteAll of no row before its error.
    [Test]
    [HandlerFunctions('TriggerEmptydeleteHandler')]
    procedure TriggerEmptydelete()
    var
        Row: Record "RL Row";
        Res: Action;
    begin
        Setup(Row, 'emptydelete');
        asserterror begin
            Res := Page.RunModal(Page::"RL Doc", Row);
            Error('END %1 %2', Res, Log.Peek());
        end;
        ExpectNone();
    end;

    [ModalPageHandler]
    procedure TriggerEmptydeleteHandler(var P: TestPage "RL Doc")
    begin
        P.Lines.First();
        P.Lines.Qty.SetValue(-1);
        P.OK().Invoke();
    end;

    // OnModify reads a table before its error.
    [Test]
    [HandlerFunctions('TriggerReadHandler')]
    procedure TriggerRead()
    var
        Row: Record "RL Row";
        Res: Action;
    begin
        Setup(Row, 'read');
        asserterror begin
            Res := Page.RunModal(Page::"RL Doc", Row);
            Error('END %1 %2', Res, Log.Peek());
        end;
        ExpectNone();
    end;

    [ModalPageHandler]
    procedure TriggerReadHandler(var P: TestPage "RL Doc")
    begin
        P.Lines.First();
        P.Lines.Qty.SetValue(-1);
        P.OK().Invoke();
    end;

    // The test locks a table before the run.
    [Test]
    [HandlerFunctions('LockBeforeRunHandler')]
    procedure LockBeforeRun()
    var
        Row: Record "RL Row";
        Other: Record "RL Row";
        Res: Action;
    begin
        Setup(Row, '');
        Other.LockTable();
        asserterror begin
            Res := Page.RunModal(Page::"RL Doc", Row);
            Error('END %1 %2', Res, Log.Peek());
        end;
        ExpectNone();
    end;

    [ModalPageHandler]
    procedure LockBeforeRunHandler(var P: TestPage "RL Doc")
    begin
        P.Lines.First();
        P.Lines.Qty.SetValue(-1);
        P.OK().Invoke();
    end;

    // The test calls DeleteAll of no row before the run.
    [Test]
    [HandlerFunctions('EmptyDeleteBeforeRunHandler')]
    procedure EmptyDeleteBeforeRun()
    var
        Row: Record "RL Row";
        Other: Record "RL Row";
        Res: Action;
    begin
        Setup(Row, '');
        Other.SetRange("Code", 'NONE');
        Other.DeleteAll();
        asserterror begin
            Res := Page.RunModal(Page::"RL Doc", Row);
            Error('END %1 %2', Res, Log.Peek());
        end;
        ExpectNone();
    end;

    [ModalPageHandler]
    procedure EmptyDeleteBeforeRunHandler(var P: TestPage "RL Doc")
    begin
        P.Lines.First();
        P.Lines.Qty.SetValue(-1);
        P.OK().Invoke();
    end;

    // The filters of the record passed in, after the run.
    [Test]
    [HandlerFunctions('RowFiltersAfterRunHandler')]
    procedure RowFiltersAfterRun()
    var
        Row: Record "RL Row";
        Res: Action;
    begin
        Setup(Row, '');
        Row.SetRange("Code", 'R1');
        asserterror begin
            Res := Page.RunModal(Page::"RL Doc", Row);
            if Row.GetFilters() = '' then
                Error('no filter');
            Error('END %1 %2', Res, Log.Peek());
        end;
        ExpectNone();
    end;

    [ModalPageHandler]
    procedure RowFiltersAfterRunHandler(var P: TestPage "RL Doc")
    begin
        P.Lines.First();
        P.Lines.Qty.SetValue(-1);
        P.OK().Invoke();
    end;

    // A field of the record passed in, after the run.
    [Test]
    [HandlerFunctions('RowFieldAfterRunHandler')]
    procedure RowFieldAfterRun()
    var
        Row: Record "RL Row";
        Res: Action;
    begin
        Setup(Row, '');
        asserterror begin
            Res := Page.RunModal(Page::"RL Doc", Row);
            if Row."Code" <> 'R1' then
                Error('other row');
            Error('END %1 %2', Res, Log.Peek());
        end;
        ExpectNone();
    end;

    [ModalPageHandler]
    procedure RowFieldAfterRunHandler(var P: TestPage "RL Doc")
    begin
        P.Lines.First();
        P.Lines.Qty.SetValue(-1);
        P.OK().Invoke();
    end;

    // The handler begins with ApplicationArea.
    [Test]
    [HandlerFunctions('AreaStatementBeforeHandler')]
    procedure AreaStatementBefore()
    var
        Row: Record "RL Row";
        Res: Action;
    begin
        Setup(Row, '');
        asserterror begin
            Res := Page.RunModal(Page::"RL Doc", Row);
            Error('END %1 %2', Res, Log.Peek());
        end;
        ExpectNone();
    end;

    [ModalPageHandler]
    procedure AreaStatementBeforeHandler(var P: TestPage "RL Doc")
    begin
        ApplicationArea('#RL');
        P.Lines.First();
        P.Lines.Qty.SetValue(-1);
        P.OK().Invoke();
    end;

    // The handler begins with BindSubscription.
    [Test]
    [HandlerFunctions('BindStatementBeforeHandler')]
    procedure BindStatementBefore()
    var
        Row: Record "RL Row";
        Res: Action;
    begin
        Setup(Row, '');
        asserterror begin
            Res := Page.RunModal(Page::"RL Doc", Row);
            Error('END %1 %2', Res, Log.Peek());
        end;
        ExpectNone();
    end;

    [ModalPageHandler]
    procedure BindStatementBeforeHandler(var P: TestPage "RL Doc")
    var
        Manual: Codeunit "RL Manual";
    begin
        BindSubscription(Manual);
        P.Lines.First();
        P.Lines.Qty.SetValue(-1);
        P.OK().Invoke();
    end;

    // OnModify calls ApplicationArea before its error.
    [Test]
    [HandlerFunctions('TriggerApplicationareaHandler')]
    procedure TriggerApplicationarea()
    var
        Row: Record "RL Row";
        Res: Action;
    begin
        Setup(Row, 'applicationarea');
        asserterror begin
            Res := Page.RunModal(Page::"RL Doc", Row);
            Error('END %1 %2', Res, Log.Peek());
        end;
        ExpectNone();
    end;

    [ModalPageHandler]
    procedure TriggerApplicationareaHandler(var P: TestPage "RL Doc")
    begin
        P.Lines.First();
        P.Lines.Qty.SetValue(-1);
        P.OK().Invoke();
    end;

    // The record passed in has a filter.
    [Test]
    [HandlerFunctions('FilteredRecordHandler')]
    procedure FilteredRecord()
    var
        Row: Record "RL Row";
        Res: Action;
    begin
        Setup(Row, '');
        Row.SetRange("Code", 'R1');
        asserterror begin
            Res := Page.RunModal(Page::"RL Doc", Row);
            Error('END %1 %2', Res, Log.Peek());
        end;
        ExpectNone();
    end;

    [ModalPageHandler]
    procedure FilteredRecordHandler(var P: TestPage "RL Doc")
    begin
        P.Lines.First();
        P.Lines.Qty.SetValue(-1);
        P.OK().Invoke();
    end;

    [MessageHandler]
    procedure NoteHandler(Note: Text)
    begin
    end;

    // The asserterror and RunModal in a procedure the test calls.
    [Test]
    [HandlerFunctions('AssertErrorInProcedureHandler')]
    procedure AssertErrorInProcedure()
    var
        Row: Record "RL Row";
    begin
        Setup(Row, '');
        AssertedRun(Row);
        ExpectNone();
    end;

    [ModalPageHandler]
    procedure AssertErrorInProcedureHandler(var P: TestPage "RL Doc")
    begin
        P.Lines.First();
        P.Lines.Qty.SetValue(-1);
        P.OK().Invoke();
    end;

    // Codeunit.Run with its result used after RunModal.
    [Test]
    [HandlerFunctions('GuardedRunAfterRunHandler')]
    procedure GuardedRunAfterRun()
    var
        Row: Record "RL Row";
        Res: Action;
    begin
        Setup(Row, '');
        asserterror begin
            Res := Page.RunModal(Page::"RL Doc", Row);
            if Codeunit.Run(Codeunit::"RL Nothing") then
                Error('RAN');
        end;
        if GetLastErrorText() <> 'RAN' then
            Error(GetLastErrorText());
    end;

    [ModalPageHandler]
    procedure GuardedRunAfterRunHandler(var P: TestPage "RL Doc")
    begin
        P.Lines.First();
        P.Lines.Qty.SetValue(-1);
        P.OK().Invoke();
    end;

    // RunModal one frame below the asserterror.
    [Test]
    [HandlerFunctions('RunInProcedureHandler')]
    procedure RunInProcedure()
    var
        Row: Record "RL Row";
        Res: Action;
    begin
        Setup(Row, '');
        asserterror begin
            Res := RunDoc(Row);
            Error('END %1 %2', Res, Log.Peek());
        end;
        ExpectNone();
    end;

    [ModalPageHandler]
    procedure RunInProcedureHandler(var P: TestPage "RL Doc")
    begin
        P.Lines.First();
        P.Lines.Qty.SetValue(-1);
        P.OK().Invoke();
    end;

    // RunModal outside an asserterror.
    [Test]
    [HandlerFunctions('RunNotAssertedHandler')]
    procedure RunNotAsserted()
    var
        Row: Record "RL Row";
        Res: Action;
    begin
        Setup(Row, '');
        Res := Page.RunModal(Page::"RL Doc", Row);
        if Res <> Action::None then
            Error('%1', Res);
    end;

    [ModalPageHandler]
    procedure RunNotAssertedHandler(var P: TestPage "RL Doc")
    begin
        P.Lines.First();
        P.Lines.Qty.SetValue(-1);
        P.OK().Invoke();
    end;

    // RunModal as a statement.
    [Test]
    [HandlerFunctions('RunAsStatementHandler')]
    procedure RunAsStatement()
    var
        Row: Record "RL Row";
    begin
        Setup(Row, '');
        asserterror begin
            Page.RunModal(Page::"RL Doc", Row);
            Error('END');
        end;
        if GetLastErrorText() <> 'END' then
            Error(GetLastErrorText());
    end;

    [ModalPageHandler]
    procedure RunAsStatementHandler(var P: TestPage "RL Doc")
    begin
        P.Lines.First();
        P.Lines.Qty.SetValue(-1);
        P.OK().Invoke();
    end;

    // RunModal with a field argument.
    [Test]
    [HandlerFunctions('RunWithFieldHandler')]
    procedure RunWithField()
    var
        Row: Record "RL Row";
        Res: Action;
    begin
        Setup(Row, '');
        asserterror begin
            Res := Page.RunModal(Page::"RL Doc", Row, Row.Name);
            Error('END %1 %2', Res, Log.Peek());
        end;
        ExpectNone();
    end;

    [ModalPageHandler]
    procedure RunWithFieldHandler(var P: TestPage "RL Doc")
    begin
        P.Lines.First();
        P.Lines.Qty.SetValue(-1);
        P.OK().Invoke();
    end;

    // RunModal without a record.
    [Test]
    [HandlerFunctions('RunWithoutRecordHandler')]
    procedure RunWithoutRecord()
    var
        Row: Record "RL Row";
        Res: Action;
    begin
        Setup(Row, '');
        asserterror begin
            Res := Page.RunModal(Page::"RL Doc");
            Error('END %1 %2', Res, Log.Peek());
        end;
        ExpectNone();
    end;

    [ModalPageHandler]
    procedure RunWithoutRecordHandler(var P: TestPage "RL Doc")
    begin
        P.Lines.First();
        P.Lines.Qty.SetValue(-1);
        P.OK().Invoke();
    end;

    // RunModal of a Page variable.
    [Test]
    [HandlerFunctions('RunPageVariableHandler')]
    procedure RunPageVariable()
    var
        Row: Record "RL Row";
        Res: Action;
        Doc: Page "RL Doc";
    begin
        Setup(Row, '');
        asserterror begin
            Doc.SetRecord(Row);
            Res := Doc.RunModal();
            Error('END %1 %2', Res, Log.Peek());
        end;
        ExpectNone();
    end;

    [ModalPageHandler]
    procedure RunPageVariableHandler(var P: TestPage "RL Doc")
    begin
        P.Lines.First();
        P.Lines.Qty.SetValue(-1);
        P.OK().Invoke();
    end;

    // A Document without factboxes.
    [Test]
    [HandlerFunctions('DocumentWithoutFactboxesHandler')]
    procedure DocumentWithoutFactboxes()
    var
        Row: Record "RL Row";
        Res: Action;
    begin
        Setup(Row, '');
        asserterror begin
            Res := Page.RunModal(Page::"RL Plain Doc", Row);
            Error('END %1 %2', Res, Log.Peek());
        end;
        ExpectNone();
    end;

    [ModalPageHandler]
    procedure DocumentWithoutFactboxesHandler(var P: TestPage "RL Plain Doc")
    begin
        P.Lines.First();
        P.Lines.Qty.SetValue(-1);
        P.OK().Invoke();
    end;

    // A Card with the same parts.
    [Test]
    [HandlerFunctions('CardHostHandler')]
    procedure CardHost()
    var
        Row: Record "RL Row";
        Res: Action;
    begin
        Setup(Row, '');
        asserterror begin
            Res := Page.RunModal(Page::"RL Card", Row);
            Error('END %1 %2', Res, Log.Peek());
        end;
        ExpectNone();
    end;

    [ModalPageHandler]
    procedure CardHostHandler(var P: TestPage "RL Card")
    begin
        P.Lines.First();
        P.Lines.Qty.SetValue(-1);
        P.OK().Invoke();
    end;

    local procedure Setup(var Row: Record "RL Row"; Kind: Text)
    var
        Line: Record "RL Line";
        Trace: Record "RL Trace";
    begin
        Row.DeleteAll();
        Line.DeleteAll();
        Trace.DeleteAll();
        Row."Code" := 'R1';
        Row.Insert();
        Line.DocCode := 'R1';
        Line.LineNo := 1;
        Line.Qty := 1;
        Line.Insert();
        Line.LineNo := 2;
        Line.Insert();
        Commit();
        Log.Set(Kind);
        ClearLastError();
    end;

    local procedure ExpectNone()
    begin
        if GetLastErrorText() <> 'END None L-mod; ' then
            Error(GetLastErrorText());
    end;

    local procedure RunDoc(var Row: Record "RL Row"): Action
    begin
        exit(Page.RunModal(Page::"RL Doc", Row));
    end;

    local procedure AssertedRun(var Row: Record "RL Row")
    var
        Res: Action;
    begin
        asserterror begin
            Res := Page.RunModal(Page::"RL Doc", Row);
            Error('END %1 %2', Res, Log.Peek());
        end;
    end;

    local procedure InvokeOk(var P: TestPage "RL Doc")
    begin
        P.OK().Invoke();
    end;

    [TryFunction]
    local procedure TryOk(var P: TestPage "RL Doc")
    begin
        P.OK().Invoke();
    end;

    [TryFunction]
    local procedure TryFail()
    begin
        Error('caught');
    end;
}
