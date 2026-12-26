codeunit 50150 "P2 H2 Bodies"
{
    Subtype = Test;
    TestPermissions = Disabled;
    var
        Expected: Text;
        Log: Codeunit "P2 Log";
        Out: Text;
        Steps: Text;
        Phase: Integer;
    [Test]
    [TransactionModel(TransactionModel::AutoCommit)]
    [HandlerFunctions('HH')]
    procedure H2_none_OrdP2()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|ord:P2=ok:B1:[A1 ]A1 B1 B2 B3 B4 B5 B1|all=B1:B1 S(B1,B2,B3,B4,B5,) B1 B1 B2 B3 B4 B5 B1|ok=ok|res=OK: || first=Yes:B1:|rows=B1,B2,B3,B4,B5,|ok=ok|res=OK:B5 || next=Yes:B2:|next2=Yes:B3:|sel=ok:B3:B3 v:B3|ok=ok|res=OK:';
        Cell(10, '', 'ord:P2');
    end;
    [Test]
    [TransactionModel(TransactionModel::AutoCommit)]
    [HandlerFunctions('HH')]
    procedure H2_none_Act()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|ord:P2=ok:B1:[A1 ]A1 B1 B2 B3 B4 B5 B1|act:=ok:B1:B1 S(B1,B2,B3,B4,B5,) B1 B1 B2 B3 B4 B5 B1|all=B1:B1 S(B1,B2,B3,B4,B5,) B1 B1 B2 B3 B4 B5 B1|ok=ok|res=OK: || first=Yes:B1:|rows=B1,B2,B3,B4,B5,|ok=ok|res=OK:B5 || next=Yes:B2:|next2=Yes:B3:|sel=ok:B3:B3 v:B3|ok=ok|res=OK:';
        Cell(10, '', 'ord:P2;act:');
    end;
    [Test]
    [TransactionModel(TransactionModel::AutoCommit)]
    [HandlerFunctions('HH')]
    procedure H2_insother_OrdP2()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|ord:P2=ok:B0:[A1 ]A1 B0 B1 B2 B3 B4 B5 B0|all=B0:B0 S(B0,B1,B2,B3,B4,B5,) B0 B0 B1 B2 B3 B4 B5 B0|ok=ok|res=OK: || first=Yes:B0:|rows=B0,B1,B2,B3,B4,B5,|ok=ok|res=OK:B5 || next=Yes:B1:|next2=Yes:B2:|sel=ok:B2:B2 v:B2|ok=ok|res=OK:';
        Cell(10, 'insother', 'ord:P2');
    end;
    [Test]
    [TransactionModel(TransactionModel::AutoCommit)]
    [HandlerFunctions('HH')]
    procedure H2_insother_Act()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|ord:P2=ok:B0:[A1 ]A1 B0 B1 B2 B3 B4 B5 B0|act:=ok:B0:B0 S(B0,B1,B2,B3,B4,B5,) B0 B0 B1 B2 B3 B4 B5 B0|all=B0:B0 S(B0,B1,B2,B3,B4,B5,) B0 B0 B1 B2 B3 B4 B5 B0|ok=ok|res=OK: || first=Yes:B0:|rows=B0,B1,B2,B3,B4,B5,|ok=ok|res=OK:B5 || next=Yes:B1:|next2=Yes:B2:|sel=ok:B2:B2 v:B2|ok=ok|res=OK:';
        Cell(10, 'insother', 'ord:P2;act:');
    end;
    [Test]
    [TransactionModel(TransactionModel::AutoCommit)]
    [HandlerFunctions('HH')]
    procedure H2_delother_OrdP2()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|ord:P2=ok:B1:[A1 ]A1 B1 B2 B4 B5 B1|all=B1:B1 S(B1,B2,B4,B5,) B1 B1 B2 B4 B5 B1|ok=ok|res=OK: || first=Yes:B1:|rows=B1,B2,B4,B5,|ok=ok|res=OK:B5 || next=Yes:B2:|next2=Yes:B4:|sel=ok:B4:B4 v:B4|ok=ok|res=OK:';
        Cell(10, 'delother', 'ord:P2');
    end;
    [Test]
    [TransactionModel(TransactionModel::AutoCommit)]
    [HandlerFunctions('HH')]
    procedure H2_delother_Act()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|ord:P2=ok:B1:[A1 ]A1 B1 B2 B4 B5 B1|act:=ok:B1:B1 S(B1,B2,B4,B5,) B1 B1 B2 B4 B5 B1|all=B1:B1 S(B1,B2,B4,B5,) B1 B1 B2 B4 B5 B1|ok=ok|res=OK: || first=Yes:B1:|rows=B1,B2,B4,B5,|ok=ok|res=OK:B5 || next=Yes:B2:|next2=Yes:B4:|sel=ok:B4:B4 v:B4|ok=ok|res=OK:';
        Cell(10, 'delother', 'ord:P2;act:');
    end;
    [Test]
    [TransactionModel(TransactionModel::AutoCommit)]
    [HandlerFunctions('HH')]
    procedure H2_delfirst_OrdP2()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|ord:P2=ok:B2:[A1 ]A1 B2 B3 B4 B5 B2|all=B2:B2 S(B2,B3,B4,B5,) B2 B2 B3 B4 B5 B2|ok=ok|res=OK: || first=Yes:B2:|rows=B2,B3,B4,B5,|ok=ok|res=OK:B5 || next=Yes:B3:|next2=Yes:B4:|sel=ok:B4:B4 v:B4|ok=ok|res=OK:';
        Cell(10, 'delfirst', 'ord:P2');
    end;
    [Test]
    [TransactionModel(TransactionModel::AutoCommit)]
    [HandlerFunctions('HH')]
    procedure H2_delfirst_Act()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|ord:P2=ok:B2:[A1 ]A1 B2 B3 B4 B5 B2|act:=ok:B2:B2 S(B2,B3,B4,B5,) B2 B2 B3 B4 B5 B2|all=B2:B2 S(B2,B3,B4,B5,) B2 B2 B3 B4 B5 B2|ok=ok|res=OK: || first=Yes:B2:|rows=B2,B3,B4,B5,|ok=ok|res=OK:B5 || next=Yes:B3:|next2=Yes:B4:|sel=ok:B4:B4 v:B4|ok=ok|res=OK:';
        Cell(10, 'delfirst', 'ord:P2;act:');
    end;
    [Test]
    [TransactionModel(TransactionModel::AutoCommit)]
    [HandlerFunctions('HH')]
    procedure H2_delcur_OrdP2()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|ord:P2=ok:B1:[A1 ]A1 B1 B2 B3 B4 B5 B1|all=B1:B1 S(B1,B2,B3,B4,B5,) B1 B1 B2 B3 B4 B5 B1|ok=ok|res=OK: || first=Yes:B1:|rows=B1,B2,B3,B4,B5,|ok=ok|res=OK:B5 || next=Yes:B2:|next2=Yes:B3:|sel=ok:B3:B3 v:B3|ok=ok|res=OK:';
        Cell(10, 'delcur', 'ord:P2');
    end;
    [Test]
    [TransactionModel(TransactionModel::AutoCommit)]
    [HandlerFunctions('HH')]
    procedure H2_delcur_Act()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|ord:P2=ok:B1:[A1 ]A1 B1 B2 B3 B4 B5 B1|act:=ok:B1:B1 S(B1,B2,B3,B4,B5,) B1 B1 B2 B3 B4 B5 B1|all=B1:B1 S(B1,B2,B3,B4,B5,) B1 B1 B2 B3 B4 B5 B1|ok=ok|res=OK: || first=Yes:B1:|rows=B1,B2,B3,B4,B5,|ok=ok|res=OK:B5 || next=Yes:B2:|next2=Yes:B3:|sel=ok:B3:B3 v:B3|ok=ok|res=OK:';
        Cell(10, 'delcur', 'ord:P2;act:');
    end;
    [Test]
    [TransactionModel(TransactionModel::AutoCommit)]
    [HandlerFunctions('HH')]
    procedure H2_modother_OrdP2()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|ord:P2=ok:M1:[A1 ]A1 M1 B2 B3 B4 B5 M1|all=M1:M1 S(M1,B2,B3,B4,B5,) M1 M1 B2 B3 B4 B5 M1|ok=ok|res=OK: || first=Yes:M1:|rows=M1,B2,B3,B4,B5,|ok=ok|res=OK:B5 || next=Yes:B2:|next2=Yes:B3:|sel=ok:B3:B3 v:B3|ok=ok|res=OK:';
        Cell(10, 'modother', 'ord:P2');
    end;
    [Test]
    [TransactionModel(TransactionModel::AutoCommit)]
    [HandlerFunctions('HH')]
    procedure H2_modother_Act()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|ord:P2=ok:M1:[A1 ]A1 M1 B2 B3 B4 B5 M1|act:=ok:M1:M1 S(M1,B2,B3,B4,B5,) M1 M1 B2 B3 B4 B5 M1|all=M1:M1 S(M1,B2,B3,B4,B5,) M1 M1 B2 B3 B4 B5 M1|ok=ok|res=OK: || first=Yes:M1:|rows=M1,B2,B3,B4,B5,|ok=ok|res=OK:B5 || next=Yes:B2:|next2=Yes:B3:|sel=ok:B3:B3 v:B3|ok=ok|res=OK:';
        Cell(10, 'modother', 'ord:P2;act:');
    end;
    [Test]
    [TransactionModel(TransactionModel::AutoCommit)]
    [HandlerFunctions('HH')]
    procedure H2_findlast_OrdP2()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|ord:P2=ok:B5:[A1 ]B5 B5 B4 B3 B2 B1|all=B5:B5 B5 S(B1,B2,B3,B4,B5,) B5 B5 B4 B3 B2 B1|ok=ok|res=OK:B5 || first=Yes:B1:|rows=B1,B2,B3,B4,B5,|ok=ok|res=OK:B5 || next=No:B5:|next2=No:B5:|sel=ok:B5:B5 v:B5|ok=ok|res=OK:';
        Cell(10, 'findlast', 'ord:P2');
    end;
    [Test]
    [TransactionModel(TransactionModel::AutoCommit)]
    [HandlerFunctions('HH')]
    procedure H2_findlast_Act()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|ord:P2=ok:B5:[A1 ]B5 B5 B4 B3 B2 B1|act:=ok:B5:B5 B5 S(B1,B2,B3,B4,B5,) B5 B5 B4 B3 B2 B1|all=B5:B5 B5 S(B1,B2,B3,B4,B5,) B5 B5 B4 B3 B2 B1|ok=ok|res=OK:B5 || first=Yes:B1:|rows=B1,B2,B3,B4,B5,|ok=ok|res=OK:B5 || next=No:B5:|next2=No:B5:|sel=ok:B5:B5 v:B5|ok=ok|res=OK:';
        Cell(10, 'findlast', 'ord:P2;act:');
    end;
    [Test]
    [TransactionModel(TransactionModel::AutoCommit)]
    [HandlerFunctions('HH')]
    procedure H2_findfirst_OrdP2()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|ord:P2=ok:B1:[A1 ]B1 B1 B2 B3 B4 B5 B1|all=B1:B1 S(B1,B2,B3,B4,B5,) B1 B1 B2 B3 B4 B5 B1|ok=ok|res=OK: || first=Yes:B1:|rows=B1,B2,B3,B4,B5,|ok=ok|res=OK:B5 || next=Yes:B2:|next2=Yes:B3:|sel=ok:B3:B3 v:B3|ok=ok|res=OK:';
        Cell(10, 'findfirst', 'ord:P2');
    end;
    [Test]
    [TransactionModel(TransactionModel::AutoCommit)]
    [HandlerFunctions('HH')]
    procedure H2_findfirst_Act()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|ord:P2=ok:B1:[A1 ]B1 B1 B2 B3 B4 B5 B1|act:=ok:B1:B1 S(B1,B2,B3,B4,B5,) B1 B1 B2 B3 B4 B5 B1|all=B1:B1 S(B1,B2,B3,B4,B5,) B1 B1 B2 B3 B4 B5 B1|ok=ok|res=OK: || first=Yes:B1:|rows=B1,B2,B3,B4,B5,|ok=ok|res=OK:B5 || next=Yes:B2:|next2=Yes:B3:|sel=ok:B3:B3 v:B3|ok=ok|res=OK:';
        Cell(10, 'findfirst', 'ord:P2;act:');
    end;
    [Test]
    [TransactionModel(TransactionModel::AutoCommit)]
    [HandlerFunctions('HH')]
    procedure H2_next_OrdP2()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|ord:P2=ok:B1:[A1 ]B1 B1 B2 B3 B4 B5 B1|all=B1:B1 S(B1,B2,B3,B4,B5,) B1 B1 B2 B3 B4 B5 B1|ok=ok|res=OK: || first=Yes:B1:|rows=B1,B2,B3,B4,B5,|ok=ok|res=OK:B5 || next=Yes:B2:|next2=Yes:B3:|sel=ok:B3:B3 v:B3|ok=ok|res=OK:';
        Cell(10, 'next', 'ord:P2');
    end;
    [Test]
    [TransactionModel(TransactionModel::AutoCommit)]
    [HandlerFunctions('HH')]
    procedure H2_next_Act()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|ord:P2=ok:B1:[A1 ]B1 B1 B2 B3 B4 B5 B1|act:=ok:B1:B1 S(B1,B2,B3,B4,B5,) B1 B1 B2 B3 B4 B5 B1|all=B1:B1 S(B1,B2,B3,B4,B5,) B1 B1 B2 B3 B4 B5 B1|ok=ok|res=OK: || first=Yes:B1:|rows=B1,B2,B3,B4,B5,|ok=ok|res=OK:B5 || next=Yes:B2:|next2=Yes:B3:|sel=ok:B3:B3 v:B3|ok=ok|res=OK:';
        Cell(10, 'next', 'ord:P2;act:');
    end;
    [Test]
    [TransactionModel(TransactionModel::AutoCommit)]
    [HandlerFunctions('HH')]
    procedure H2_assign_OrdP2()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|ord:P2=ok:B1:[A1 ]A1 B1 B2 B3 B4 B5 B1|all=B1:B1 S(B1,B2,B3,B4,B5,) B1 B1 B2 B3 B4 B5 B1|ok=ok|res=OK: || first=Yes:B1:|rows=B1,B2,B3,B4,B5,|ok=ok|res=OK:B5 || next=Yes:B2:|next2=Yes:B3:|sel=ok:B3:B3 v:B3|ok=ok|res=OK:';
        Cell(10, 'assign', 'ord:P2');
    end;
    [Test]
    [TransactionModel(TransactionModel::AutoCommit)]
    [HandlerFunctions('HH')]
    procedure H2_assign_Act()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|ord:P2=ok:B1:[A1 ]A1 B1 B2 B3 B4 B5 B1|act:=ok:B1:B1 S(B1,B2,B3,B4,B5,) B1 B1 B2 B3 B4 B5 B1|all=B1:B1 S(B1,B2,B3,B4,B5,) B1 B1 B2 B3 B4 B5 B1|ok=ok|res=OK: || first=Yes:B1:|rows=B1,B2,B3,B4,B5,|ok=ok|res=OK:B5 || next=Yes:B2:|next2=Yes:B3:|sel=ok:B3:B3 v:B3|ok=ok|res=OK:';
        Cell(10, 'assign', 'ord:P2;act:');
    end;
    [Test]
    [TransactionModel(TransactionModel::AutoCommit)]
    [HandlerFunctions('HH')]
    procedure H2_modcur_OrdP2()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|ord:P2=ok:B1:[A1 ]A1 B1 B2 B3 B4 B5 B1|all=B1:B1 S(B1,B2,B3,B4,B5,) B1 B1 B2 B3 B4 B5 B1|ok=ok|res=OK: || first=Yes:B1:|rows=B1,B2,B3,B4,B5,|ok=ok|res=OK:B5 || next=Yes:B2:|next2=Yes:B3:|sel=ok:B3:B3 v:B3|ok=ok|res=OK:';
        Cell(10, 'modcur', 'ord:P2');
    end;
    [Test]
    [TransactionModel(TransactionModel::AutoCommit)]
    [HandlerFunctions('HH')]
    procedure H2_modcur_Act()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|ord:P2=ok:B1:[A1 ]A1 B1 B2 B3 B4 B5 B1|act:=ok:B1:B1 S(B1,B2,B3,B4,B5,) B1 B1 B2 B3 B4 B5 B1|all=B1:B1 S(B1,B2,B3,B4,B5,) B1 B1 B2 B3 B4 B5 B1|ok=ok|res=OK: || first=Yes:B1:|rows=B1,B2,B3,B4,B5,|ok=ok|res=OK:B5 || next=Yes:B2:|next2=Yes:B3:|sel=ok:B3:B3 v:B3|ok=ok|res=OK:';
        Cell(10, 'modcur', 'ord:P2;act:');
    end;
    [Test]
    [TransactionModel(TransactionModel::AutoCommit)]
    [HandlerFunctions('HH')]
    procedure H2_real_OrdP2()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|ord:P2=ok:B1:[A1 ]A1 B1 B2 B3 B4 B5 B1|all=B1:B1 S(B1,B2,B3,B4,B5,) B1 B1 B2 B3 B4 B5 B1|ok=ok|res=OK: || first=Yes:B1:|rows=B1,B2,B3,B4,B5,|ok=ok|res=OK:B5 || next=Yes:B2:|next2=Yes:B3:|sel=ok:B3:B3 v:B3|ok=ok|res=OK:';
        Cell(10, 'real', 'ord:P2');
    end;
    [Test]
    [TransactionModel(TransactionModel::AutoCommit)]
    [HandlerFunctions('HH')]
    procedure H2_real_Act()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|ord:P2=ok:B1:[A1 ]A1 B1 B2 B3 B4 B5 B1|act:=ok:B1:B1 S(B1,B2,B3,B4,B5,) B1 B1 B2 B3 B4 B5 B1|all=B1:B1 S(B1,B2,B3,B4,B5,) B1 B1 B2 B3 B4 B5 B1|ok=ok|res=OK: || first=Yes:B1:|rows=B1,B2,B3,B4,B5,|ok=ok|res=OK:B5 || next=Yes:B2:|next2=Yes:B3:|sel=ok:B3:B3 v:B3|ok=ok|res=OK:';
        Cell(10, 'real', 'ord:P2;act:');
    end;
    [Test]
    [TransactionModel(TransactionModel::AutoCommit)]
    [HandlerFunctions('HH')]
    procedure H2_commit_OrdP2()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|ord:P2=ok:B1:[A1 ]A1 B1 B2 B3 B4 B5 B1|all=B1:B1 S(B1,B2,B3,B4,B5,) B1 B1 B2 B3 B4 B5 B1|ok=ok|res=OK: || first=Yes:B1:|rows=B1,B2,B3,B4,B5,|ok=ok|res=OK:B5 || next=Yes:B2:|next2=Yes:B3:|sel=ok:B3:B3 v:B3|ok=ok|res=OK:';
        Cell(10, 'commit', 'ord:P2');
    end;
    [Test]
    [TransactionModel(TransactionModel::AutoCommit)]
    [HandlerFunctions('HH')]
    procedure H2_commit_Act()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|ord:P2=ok:B1:[A1 ]A1 B1 B2 B3 B4 B5 B1|act:=ok:B1:B1 S(B1,B2,B3,B4,B5,) B1 B1 B2 B3 B4 B5 B1|all=B1:B1 S(B1,B2,B3,B4,B5,) B1 B1 B2 B3 B4 B5 B1|ok=ok|res=OK: || first=Yes:B1:|rows=B1,B2,B3,B4,B5,|ok=ok|res=OK:B5 || next=Yes:B2:|next2=Yes:B3:|sel=ok:B3:B3 v:B3|ok=ok|res=OK:';
        Cell(10, 'commit', 'ord:P2;act:');
    end;

    local procedure Cell(Count: Integer; Mode: Text; NewSteps: Text)
    var
        TempLine: Record "P2 Line" temporary;
        Lines: Page "P2 H2";
        Result: Action;
    begin
        Out := '';
        Steps := NewSteps;
        for Phase := 1 to 3 do begin
            if Phase > 1 then
                Out += ' || ';
            Log.Take();
            TempLine.Reset();
            TempLine.DeleteAll();
            Fill(TempLine, Count);
            if TempLine.FindSet() then;
            Clear(Lines);
            Lines.SetMode(Mode);
            Lines.SetLinesToDisplay(TempLine);
            Lines.Editable(true);
            Result := Lines.RunModal();
            Out += '|res=' + Format(Result) + ':' + Log.Take();
        end;
        if DelChr(Out, '>', ' ') <> Expected then
            Error('is %1', Out);
    end;

    local procedure Fill(var TempLine: Record "P2 Line" temporary; Count: Integer)
    var
        N: Integer;
        Half: Integer;
        Doc: Integer;
        Nr: Integer;
    begin
        Half := (Count + 1) div 2;
        for N := 1 to Count do begin
            if N <= Half then begin Doc := 1; Nr := N; end else begin Doc := 2; Nr := N - Half; end;
            TempLine.Init();
            TempLine."Document No." := 'P' + Format(Doc);
            TempLine."Line No." := Nr * 10000;
            TempLine."No." := 'I' + Format(Nr);
            TempLine."Planned Receipt Date" := 20260120D;
            TempLine.Tag := CopyStr('AB', Doc, 1) + Format(Nr);
            if TempLine.Tag = 'A3' then TempLine."Planned Receipt Date" := 20260115D;
            if TempLine.Tag = 'B4' then TempLine."Planned Receipt Date" := 20260117D;
            TempLine.Insert();
        end;
    end;

    [TryFunction]
    local procedure TryStep(var P: TestPage "P2 H2"; Op: Text; Arg: Text)
    var
        Days: Integer;
    begin
        case Op of
            'ord': P.OrderNoFld.SetValue(Arg);
            'date': begin Evaluate(Days, Arg); P.PlannedDateFld.SetValue(20260120D + Days); end;
            'fsno': P.Filter.SetFilter("No.", Arg);
            'goto': P.GoToKey(CopyStr(Arg, 1, 2), 30000);
            'sel': P.SelFld.SetValue(true);
            'rep': P.RepVarFld.SetValue(Arg);
            'bound': P.BoundTag.SetValue(Arg);
            'act': P.SelectAllAction.Invoke();
        end;
    end;
    [TryFunction]
    local procedure TryOk(var P: TestPage "P2 H2")
    begin
        P.OK().Invoke();
    end;
    [ModalPageHandler]
    procedure HH(var P: TestPage "P2 H2")
    var
        Step: Text;
        Outcome: Text;
        Rows: Text;
    begin
        if Phase = 1 then
            Out += 'open=' + P.Tag.Value() + ':' + Log.Take();
        foreach Step in Steps.Split(';') do
            if Step <> '' then begin
                if TryStep(P, Step.Split(':').Get(1), Step.Split(':').Get(2)) then
                    Outcome := 'ok'
                else
                    Outcome := GetLastErrorCode();
                ClearLastError();
                if Phase = 1 then
                    Out += '|' + Step + '=' + Outcome + ':' + P.Tag.Value() + ':' + Log.Take();
            end;
        Log.Take();
        case Phase of
            1:
                begin
                    P.SelectAllAction.Invoke();
                    Out += '|all=' + P.Tag.Value() + ':' + Log.Take();
                end;
            2:
                begin
                    Out += 'first=' + Format(P.First()) + ':' + P.Tag.Value() + ':' + Log.Take();
                    if P.Tag.Value() <> '' then
                        repeat
                            Rows += P.Tag.Value() + ',';
                        until not P.Next();
                    Out += '|rows=' + Rows;
                    Log.Take();
                end;
            3:
                begin
                    Out += 'next=' + Format(P.Next()) + ':' + P.Tag.Value() + ':' + Log.Take();
                    Out += '|next2=' + Format(P.Next()) + ':' + P.Tag.Value() + ':' + Log.Take();
                    if TryStep(P, 'sel', '') then
                        Outcome := 'ok'
                    else
                        Outcome := GetLastErrorCode();
                    ClearLastError();
                    Out += '|sel=' + Outcome + ':' + P.Tag.Value() + ':' + Log.Take();
                end;
        end;
        if TryOk(P) then
            Outcome := 'ok'
        else
            Outcome := GetLastErrorCode();
        ClearLastError();
        Out += '|ok=' + Outcome;
    end;
}
