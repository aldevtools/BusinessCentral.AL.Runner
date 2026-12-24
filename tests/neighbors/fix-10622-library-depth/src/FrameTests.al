codeunit 76051 "NB Frame Test"
{
    Subtype = Test;

    [Test]
    [HandlerFunctions('PostingMessage')]
    procedure MessageHandlerFromTestMethod()
    var
        Row: Record "CKK Row" temporary;
    begin
        Start(Row);
        Message('go');
        Check();
    end;

    [Test]
    [HandlerFunctions('PostingMessage')]
    procedure MessageHandlerFromTestLocal()
    var
        Row: Record "CKK Row" temporary;
    begin
        Start(Row);
        RaiseMessage();
        Check();
    end;

    [Test]
    [HandlerFunctions('PostingMessage')]
    procedure MessageHandlerFromLibrary()
    var
        Lib: Codeunit "NB Frame Lib";
        Row: Record "CKK Row" temporary;
    begin
        Start(Row);
        Lib.MessageThenHandler();
        Check();
    end;

    [Test]
    [HandlerFunctions('NoteMessage')]
    procedure MessageInLibraryThenCallsOn()
    var
        Lib: Codeunit "NB Frame Lib";
        Row: Record "CKK Row" temporary;
    begin
        Start(Row);
        Lib.MessageThenPost(Row);
        Check();
    end;

    [Test]
    [HandlerFunctions('PostingConfirm')]
    procedure ConfirmHandlerFromTestMethod()
    var
        Row: Record "CKK Row" temporary;
    begin
        Start(Row);
        if not Confirm('go', false) then
            Error('not confirmed');
        Check();
    end;

    [Test]
    [HandlerFunctions('PostingConfirm')]
    procedure ConfirmHandlerFromTestLocal()
    var
        Row: Record "CKK Row" temporary;
    begin
        Start(Row);
        RaiseConfirm();
        Check();
    end;

    [Test]
    [HandlerFunctions('PostingConfirm')]
    procedure ConfirmHandlerFromLibrary()
    var
        Lib: Codeunit "NB Frame Lib";
        Row: Record "CKK Row" temporary;
    begin
        Start(Row);
        Lib.ConfirmThenHandler();
        Check();
    end;

    [Test]
    [HandlerFunctions('NoteConfirm')]
    procedure ConfirmInLibraryThenCallsOn()
    var
        Lib: Codeunit "NB Frame Lib";
        Row: Record "CKK Row" temporary;
    begin
        Start(Row);
        Lib.ConfirmThenPost(Row);
        Check();
    end;

    [Test]
    procedure ManyTableProceduresSameRecord()
    var
        First: Record "NB First";
        Row: Record "CKK Row" temporary;
    begin
        Start(Row);
        First.Many(Row);
        Check();
    end;

    [Test]
    procedure TwoTableProceduresSameRecord()
    var
        First: Record "NB First";
        Row: Record "CKK Row" temporary;
    begin
        Start(Row);
        First.Two(Row);
        Check();
    end;

    [Test]
    procedure TableProcedureOfSecondTable()
    var
        First: Record "NB First";
        Row: Record "CKK Row" temporary;
    begin
        Start(Row);
        First.ToSecond(Row);
        Check();
    end;

    [Test]
    procedure ManyTableProceduresTwoTables()
    var
        First: Record "NB First";
        Row: Record "CKK Row" temporary;
    begin
        Start(Row);
        First.Alternate(Row);
        Check();
    end;

    [Test]
    procedure LibraryBetweenTableProcedures()
    var
        First: Record "NB First";
        Row: Record "CKK Row" temporary;
    begin
        Start(Row);
        First.ThroughLibrary(Row);
        Check();
    end;

    [Test]
    procedure TryFunctionInLibrary()
    var
        Lib: Codeunit "NB Frame Lib";
        Row: Record "CKK Row" temporary;
    begin
        Start(Row);
        Lib.ViaTry(Row);
        Check();
    end;

    [Test]
    procedure CommitBehaviorIgnoreInLibrary()
    var
        Lib: Codeunit "NB Frame Lib";
        Row: Record "CKK Row" temporary;
    begin
        Start(Row);
        Lib.ViaCommitIgnore(Row);
        Check();
    end;

    [Test]
    procedure CommitBehaviorErrorInLibrary()
    var
        Lib: Codeunit "NB Frame Lib";
        Row: Record "CKK Row" temporary;
    begin
        Start(Row);
        Lib.ViaCommitError(Row);
        Check();
    end;

    [MessageHandler]
    procedure PostingMessage(Msg: Text[1024])
    begin
        PostFromHandler();
    end;

    [MessageHandler]
    procedure NoteMessage(Msg: Text[1024])
    begin
    end;

    [ConfirmHandler]
    procedure PostingConfirm(Question: Text[1024]; var Reply: Boolean)
    begin
        PostFromHandler();
        Reply := true;
    end;

    [ConfirmHandler]
    procedure NoteConfirm(Question: Text[1024]; var Reply: Boolean)
    begin
        Reply := true;
    end;

    local procedure PostFromHandler()
    var
        Lib: Codeunit "NB Frame Lib";
        Row: Record "CKK Row" temporary;
    begin
        Row."No." := 1;
        Row.Insert();
        Lib.PostPick(Row);
    end;

    local procedure RaiseMessage()
    begin
        Message('go');
    end;

    local procedure RaiseConfirm()
    begin
        if not Confirm('go', false) then
            Error('not confirmed');
    end;

    local procedure Start(var Row: Record "CKK Row" temporary)
    var
        Entry: Record "CNC Reg Entry";
        UomMgt: Codeunit "CNC U";
        Impl: Codeunit "CNC I";
        Spy: Codeunit "CNP Spy";
    begin
        Entry.DeleteAll();
        Commit();
        UomMgt.Set(270);
        Impl.SetFlag(true);
        Spy.Reset();
        Row."No." := 1;
        Row.Insert();
    end;

    local procedure Check()
    var
        Spy: Codeunit "CNP Spy";
        Name: Text;
        Got: Text;
    begin
        foreach Name in 'result,owner,end,after,cleared'.Split(',') do
            Got += Name + '=' + Spy.View(Name) + ';';
        if Got <> 'result=true;owner=reg[0,0,0,,,21,reg label,reg plain,false];end=reg[0,0,0,,,21,reg label,reg plain,false];after=reg[0,0,0,,,0,reg label,reg plain,false];cleared=reg[0,0,0,,,0,reg label,reg plain,false];' then
            Error('%1', Got);
    end;
}
