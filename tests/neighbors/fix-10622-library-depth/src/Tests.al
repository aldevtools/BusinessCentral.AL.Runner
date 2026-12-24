codeunit 76050 "NB Depth Test"
{
    Subtype = Test;

    [Test]
    procedure LocalAboveAndBelowPublic()
    var
        Lib: Codeunit "NB Lib";
        Row: Record "CKK Row" temporary;
    begin
        Start(Row);
        Lib.P1(Row, 1, false);
        Check();
    end;

    [Test]
    procedure FourLocalHops()
    var
        Lib: Codeunit "NB Lib";
        Row: Record "CKK Row" temporary;
    begin
        Start(Row);
        Lib.Four(Row, 1, false);
        Check();
    end;

    [Test]
    procedure TestLocalsThenLibraryLocals()
    var
        Row: Record "CKK Row" temporary;
    begin
        Start(Row);
        TestLocal1(Row);
        Check();
    end;

    [Test]
    procedure TestLocalThenTableProcedure()
    var
        Row: Record "CKK Row" temporary;
    begin
        Start(Row);
        TableFromLocal(Row);
        Check();
    end;

    [Test]
    procedure InterfaceFromTestLocal()
    var
        Row: Record "CKK Row" temporary;
    begin
        Start(Row);
        InterfaceFromLocal(Row);
        Check();
    end;

    [Test]
    procedure GlobalHolderStatementRunLocalHop()
    var
        Lib: Codeunit "NB Global Lib";
        Row: Record "CKK Row" temporary;
    begin
        Start(Row);
        Lib.PostStatement(Row, 1, false);
        Check();
    end;

    [Test]
    procedure TemporaryRecordTableProcedure()
    var
        Journal: Record "NB Journal" temporary;
        Row: Record "CKK Row" temporary;
    begin
        Start(Row);
        Journal.Post(Row, 1, false);
        Check();
    end;

    [Test]
    procedure GlobalHolderGuardedRun()
    var
        Lib: Codeunit "NB Global Lib";
        Row: Record "CKK Row" temporary;
    begin
        Start(Row);
        Lib.Post(Row, 1, false);
        Check();
    end;

    [Test]
    procedure InternalLibraryProcedureBetween()
    var
        Lib: Codeunit "NB Lib";
        Row: Record "CKK Row" temporary;
    begin
        Start(Row);
        Lib.ViaInternal(Row, 1, false);
        Check();
    end;

    [Test]
    procedure InternalLibraryEntry()
    var
        Lib: Codeunit "NB Lib";
        Row: Record "CKK Row" temporary;
    begin
        Start(Row);
        Lib.InternalEntry(Row, 1, false);
        Check();
    end;

    [Test]
    procedure OtherCodeunitCallsLibrary()
    var
        Relay: Codeunit "NB Relay";
        Row: Record "CKK Row" temporary;
    begin
        Start(Row);
        Relay.Post(Row, 1, false);
        Check();
    end;

    [Test]
    procedure TableProcedureCallsTableProcedure()
    var
        Journal: Record "NB Journal";
        Row: Record "CKK Row" temporary;
    begin
        Start(Row);
        Journal.PostThroughSecond(Row, 1, false);
        Check();
    end;

    [Test]
    procedure TableLocalProcedure()
    var
        Journal: Record "NB Journal";
        Row: Record "CKK Row" temporary;
    begin
        Start(Row);
        Journal.PostThroughLocal(Row, 1, false);
        Check();
    end;

    [Test]
    procedure TableExtensionProcedure()
    var
        Journal: Record "CNP Pick Journal";
        Row: Record "CKK Row" temporary;
    begin
        Start(Row);
        Journal.PostFromExtension(Row, 1, false);
        Check();
    end;

    [Test]
    procedure TableTriggerCallsLibrary()
    var
        Journal: Record "NB Journal";
        Row: Record "CKK Row" temporary;
    begin
        Start(Row);
        Journal."No." := 1;
        Journal.Insert(true);
        Check();
    end;

    [Test]
    procedure PublicTestProcedureBetween()
    var
        Row: Record "CKK Row" temporary;
    begin
        Start(Row);
        PublicStep(Row);
        Check();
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

    local procedure TestLocal1(var Row: Record "CKK Row" temporary)
    begin
        TestLocal2(Row);
    end;

    local procedure TestLocal2(var Row: Record "CKK Row" temporary)
    var
        Lib: Codeunit "NB Lib";
    begin
        Lib.P1(Row, 1, false);
    end;

    local procedure TableFromLocal(var Row: Record "CKK Row" temporary)
    var
        Journal: Record "NB Journal";
    begin
        Journal.Post(Row, 1, false);
    end;

    local procedure InterfaceFromLocal(var Row: Record "CKK Row" temporary)
    var
        Library: Codeunit "CNP Library Local";
        Poster: Interface "CNP Post InvtPick";
    begin
        Poster := Library;
        Poster.PostInvtPick(Row, 1, false);
    end;

    procedure PublicStep(var Row: Record "CKK Row" temporary)
    var
        Lib: Codeunit "NB Lib";
    begin
        Lib.Four(Row, 1, false);
    end;
}
