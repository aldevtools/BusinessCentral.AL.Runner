// The other parts of the host: cells of corpus pull request 2724, codeunit "NPX Other Part Tests", with the values of BC 28.5.
codeunit 85212 "NPX Other Part Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NPX TP Log";
        Observer: Codeunit "Probe Observer";

    local procedure Initialize(Rows: Integer; SaveArg: Boolean; Caller: Text)
    var
        Head: Record "NPX TP Head";
        Line: Record "NPX TP Line";
        Note: Record "NPX TP Note";
        i: Integer;
    begin
        Clear(Observer);
        Line.DeleteAll(false);
        Note.DeleteAll(false);
        Head.DeleteAll(false);
        Head."No." := 'H1';
        Head.Total := 1;
        Head.Insert(false);
        for i := 1 to Rows do begin
            Line.Init();
            Line."Doc No." := 'H1';
            Line."Line No." := i * 10000;
            Line.Item := 'R' + Format(i);
            Line.Qty := i;
            Line.Insert(false);
        end;
        for i := 1 to 2 do begin
            Note.Init();
            Note."Doc No." := 'H1';
            Note."Line No." := i * 10000;
            Note.Item := 'N' + Format(i);
            Note.Insert(false);
        end;
        Log.Setup(SaveArg, Caller);
    end;

    local procedure Stored(): Text
    var
        Line: Record "NPX TP Line";
        Result: Text;
    begin
        if Line.FindSet() then
            repeat
                Result += ' ' + Format(Line."Line No.") + ':' + Line.Item + ':' + Format(Line.Qty);
            until Line.Next() = 0;
        exit('rows' + Result);
    end;

    local procedure ObserveStep(Step: Text; Succeeded: Boolean)
    begin
        Observer.Observe(Step + ' ok', Format(Succeeded, 0, 9));
        if not Succeeded then
            Observer.ObserveError(Step);
        Observer.Observe(Step + ' log', Log.Take());
        Observer.Observe(Step + ' stored', Stored());
    end;

    local procedure RunTwo(OtherRow: Integer; Extra: Text)
    var
        Host: TestPage "NPX TP Two";
        i: Integer;
    begin
        Host.OpenEdit();
        Host.GoToKey('H1');
        for i := 2 to OtherRow do
            Host.Other.Next();
        Log.Take();
        Host.Lines.New();
        ObserveStep('new', true);
        Host.Lines.ItemF.SetValue('NEW');
        ObserveStep('item', true);
        Observer.Observe('item shown', 'line=' + Host.Lines.LineNoF.Value() + ' other=' + Host.Other.LineNoF.Value() + ' box=' + Host.Box.TotalF.Value());
        ObserveStep('item read', true);
        case Extra of
            '':
                Host.Lines.QtyF.SetValue(7);
            'OtherNext':
                Observer.Observe('moved', Format(Host.Other.Next()));
            'OtherFirst':
                Observer.Observe('moved', Format(Host.Other.First()));
            'Host':
                Host.TotalF.SetValue(9);
        end;
        ObserveStep('extra', true);
        Observer.Observe('last shown', 'line=' + Host.Lines.LineNoF.Value() + ' other=' + Host.Other.LineNoF.Value() + ' box=' + Host.Box.TotalF.Value());
        ObserveStep('last read', true);
        Host.Close();
        ObserveStep('close', true);
    end;

    local procedure RunTwoBoth(OtherRow: Integer; Extra: Text)
    var
        Host: TestPage "NPX TP TwoBoth";
        i: Integer;
    begin
        Host.OpenEdit();
        Host.GoToKey('H1');
        for i := 2 to OtherRow do
            Host.Other.Next();
        Log.Take();
        Host.Lines.New();
        ObserveStep('new', true);
        Host.Lines.ItemF.SetValue('NEW');
        ObserveStep('item', true);
        Observer.Observe('item shown', 'line=' + Host.Lines.LineNoF.Value() + ' other=' + Host.Other.LineNoF.Value() + ' box=' + Host.Box.TotalF.Value());
        ObserveStep('item read', true);
        case Extra of
            '':
                Host.Lines.QtyF.SetValue(7);
            'OtherNext':
                Observer.Observe('moved', Format(Host.Other.Next()));
            'OtherFirst':
                Observer.Observe('moved', Format(Host.Other.First()));
            'Host':
                Host.TotalF.SetValue(9);
        end;
        ObserveStep('extra', true);
        Observer.Observe('last shown', 'line=' + Host.Lines.LineNoF.Value() + ' other=' + Host.Other.LineNoF.Value() + ' box=' + Host.Box.TotalF.Value());
        ObserveStep('last read', true);
        Host.Close();
        ObserveStep('close', true);
    end;

    local procedure RunFront(OtherRow: Integer; Extra: Text)
    var
        Host: TestPage "NPX TP Front";
        i: Integer;
    begin
        Host.OpenEdit();
        Host.GoToKey('H1');
        for i := 2 to OtherRow do
            Host.Other.Next();
        Log.Take();
        Host.Lines.New();
        ObserveStep('new', true);
        Host.Lines.ItemF.SetValue('NEW');
        ObserveStep('item', true);
        Observer.Observe('item shown', 'line=' + Host.Lines.LineNoF.Value() + ' other=' + Host.Other.LineNoF.Value() + ' box=' + Host.Box.TotalF.Value());
        ObserveStep('item read', true);
        case Extra of
            '':
                Host.Lines.QtyF.SetValue(7);
            'OtherNext':
                Observer.Observe('moved', Format(Host.Other.Next()));
            'OtherFirst':
                Observer.Observe('moved', Format(Host.Other.First()));
            'Host':
                Host.TotalF.SetValue(9);
        end;
        ObserveStep('extra', true);
        Observer.Observe('last shown', 'line=' + Host.Lines.LineNoF.Value() + ' other=' + Host.Other.LineNoF.Value() + ' box=' + Host.Box.TotalF.Value());
        ObserveStep('last read', true);
        Host.Close();
        ObserveStep('close', true);
    end;

    local procedure RunNote(OtherRow: Integer; Extra: Text)
    var
        Host: TestPage "NPX TP Note";
        i: Integer;
    begin
        Host.OpenEdit();
        Host.GoToKey('H1');
        for i := 2 to OtherRow do
            Host.Other.Next();
        Log.Take();
        Host.Lines.New();
        ObserveStep('new', true);
        Host.Lines.ItemF.SetValue('NEW');
        ObserveStep('item', true);
        Observer.Observe('item shown', 'line=' + Host.Lines.LineNoF.Value() + ' other=' + Host.Other.LineNoF.Value() + ' box=' + Host.Box.TotalF.Value());
        ObserveStep('item read', true);
        case Extra of
            '':
                Host.Lines.QtyF.SetValue(7);
            'OtherNext':
                Observer.Observe('moved', Format(Host.Other.Next()));
            'OtherFirst':
                Observer.Observe('moved', Format(Host.Other.First()));
            'Host':
                Host.TotalF.SetValue(9);
        end;
        ObserveStep('extra', true);
        Observer.Observe('last shown', 'line=' + Host.Lines.LineNoF.Value() + ' other=' + Host.Other.LineNoF.Value() + ' box=' + Host.Box.TotalF.Value());
        ObserveStep('last read', true);
        Host.Close();
        ObserveStep('close', true);
    end;

    local procedure RunNoteBoth(OtherRow: Integer; Extra: Text)
    var
        Host: TestPage "NPX TP NoteBoth";
        i: Integer;
    begin
        Host.OpenEdit();
        Host.GoToKey('H1');
        for i := 2 to OtherRow do
            Host.Other.Next();
        Log.Take();
        Host.Lines.New();
        ObserveStep('new', true);
        Host.Lines.ItemF.SetValue('NEW');
        ObserveStep('item', true);
        Observer.Observe('item shown', 'line=' + Host.Lines.LineNoF.Value() + ' other=' + Host.Other.LineNoF.Value() + ' box=' + Host.Box.TotalF.Value());
        ObserveStep('item read', true);
        case Extra of
            '':
                Host.Lines.QtyF.SetValue(7);
            'OtherNext':
                Observer.Observe('moved', Format(Host.Other.Next()));
            'OtherFirst':
                Observer.Observe('moved', Format(Host.Other.First()));
            'Host':
                Host.TotalF.SetValue(9);
        end;
        ObserveStep('extra', true);
        Observer.Observe('last shown', 'line=' + Host.Lines.LineNoF.Value() + ' other=' + Host.Other.LineNoF.Value() + ' box=' + Host.Box.TotalF.Value());
        ObserveStep('last read', true);
        Host.Close();
        ObserveStep('close', true);
    end;

    [Test]
    procedure Two_3Rows_UpdateTrue_HostSame_None()
    begin
        Initialize(3, true, '');
        RunTwo(1, 'None');
        Observer.Expect('new ok', 'true');
        Observer.Expect('new log', 'L.AGCR(0  q=0 x=0)');
        Observer.Expect('new stored', 'rows 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('item ok', 'true');
        Observer.Expect('item log', 'L.V(0 NEW x=) L.INSR(15000 NEW q=0) T.INS(15000 NEW q=0) L.V.end(15000 NEW) L.AGR(15000 NEW q=0 x=0) L.AGR(20000 R2 q=2 x=15000) L.AGR(30000 R3 q=3 x=20000) L.AGR(15000 NEW q=0 x=30000) L.AGR(10000 R1 q=1 x=15000) L.AGR(15000 NEW q=0 x=10000) L.AGR(15000 NEW q=0 x=15000) L.AGCR(15000 NEW q=0 x=15000) O.AGR(15000 NEW x=10000) O.AGR(15000 NEW x=15000) O.AGCR(15000 NEW x=0)');
        Observer.Expect('item stored', 'rows 10000:R1:1 15000:NEW:0 20000:R2:2 30000:R3:3');
        Observer.Expect('item shown', 'line=15000 other=10000 box=1');
        Observer.Expect('item read ok', 'true');
        Observer.Expect('item read log', '');
        Observer.Expect('item read stored', 'rows 10000:R1:1 15000:NEW:0 20000:R2:2 30000:R3:3');
        Observer.Expect('extra ok', 'true');
        Observer.Expect('extra log', '');
        Observer.Expect('extra stored', 'rows 10000:R1:1 15000:NEW:0 20000:R2:2 30000:R3:3');
        Observer.Expect('last shown', 'line=15000 other=10000 box=1');
        Observer.Expect('last read ok', 'true');
        Observer.Expect('last read log', '');
        Observer.Expect('last read stored', 'rows 10000:R1:1 15000:NEW:0 20000:R2:2 30000:R3:3');
        Observer.Expect('close ok', 'true');
        Observer.Expect('close log', 'O.AGR(10000 R1 x=15000)');
        Observer.Expect('close stored', 'rows 10000:R1:1 15000:NEW:0 20000:R2:2 30000:R3:3');
        Observer.Verify();
    end;

    [Test]
    procedure Two_3Rows_UpdateTrue_HostSame_OtherNext()
    begin
        Initialize(3, true, '');
        RunTwo(1, 'OtherNext');
        Observer.Expect('new ok', 'true');
        Observer.Expect('new log', 'L.AGCR(0  q=0 x=0)');
        Observer.Expect('new stored', 'rows 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('item ok', 'true');
        Observer.Expect('item log', 'L.V(0 NEW x=) L.INSR(15000 NEW q=0) T.INS(15000 NEW q=0) L.V.end(15000 NEW) L.AGR(15000 NEW q=0 x=0) L.AGR(20000 R2 q=2 x=15000) L.AGR(30000 R3 q=3 x=20000) L.AGR(15000 NEW q=0 x=30000) L.AGR(10000 R1 q=1 x=15000) L.AGR(15000 NEW q=0 x=10000) L.AGR(15000 NEW q=0 x=15000) L.AGCR(15000 NEW q=0 x=15000) O.AGR(15000 NEW x=10000) O.AGR(15000 NEW x=15000) O.AGCR(15000 NEW x=0)');
        Observer.Expect('item stored', 'rows 10000:R1:1 15000:NEW:0 20000:R2:2 30000:R3:3');
        Observer.Expect('item shown', 'line=15000 other=10000 box=1');
        Observer.Expect('item read ok', 'true');
        Observer.Expect('item read log', '');
        Observer.Expect('item read stored', 'rows 10000:R1:1 15000:NEW:0 20000:R2:2 30000:R3:3');
        Observer.Expect('moved', 'Yes');
        Observer.Expect('extra ok', 'true');
        Observer.Expect('extra log', 'O.AGR(20000 R2 x=15000) O.AGR(20000 R2 x=20000) O.AGCR(20000 R2 x=10000)');
        Observer.Expect('extra stored', 'rows 10000:R1:1 15000:NEW:0 20000:R2:2 30000:R3:3');
        Observer.Expect('last shown', 'line=15000 other=20000 box=1');
        Observer.Expect('last read ok', 'true');
        Observer.Expect('last read log', '');
        Observer.Expect('last read stored', 'rows 10000:R1:1 15000:NEW:0 20000:R2:2 30000:R3:3');
        Observer.Expect('close ok', 'true');
        Observer.Expect('close log', '');
        Observer.Expect('close stored', 'rows 10000:R1:1 15000:NEW:0 20000:R2:2 30000:R3:3');
        Observer.Verify();
    end;

    [Test]
    procedure Two_3Rows_UpdateTrue_HostSame_Host()
    begin
        Initialize(3, true, '');
        RunTwo(1, 'Host');
        Observer.Expect('new ok', 'true');
        Observer.Expect('new log', 'L.AGCR(0  q=0 x=0)');
        Observer.Expect('new stored', 'rows 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('item ok', 'true');
        Observer.Expect('item log', 'L.V(0 NEW x=) L.INSR(15000 NEW q=0) T.INS(15000 NEW q=0) L.V.end(15000 NEW) L.AGR(15000 NEW q=0 x=0) L.AGR(20000 R2 q=2 x=15000) L.AGR(30000 R3 q=3 x=20000) L.AGR(15000 NEW q=0 x=30000) L.AGR(10000 R1 q=1 x=15000) L.AGR(15000 NEW q=0 x=10000) L.AGR(15000 NEW q=0 x=15000) L.AGCR(15000 NEW q=0 x=15000) O.AGR(15000 NEW x=10000) O.AGR(15000 NEW x=15000) O.AGCR(15000 NEW x=0)');
        Observer.Expect('item stored', 'rows 10000:R1:1 15000:NEW:0 20000:R2:2 30000:R3:3');
        Observer.Expect('item shown', 'line=15000 other=10000 box=1');
        Observer.Expect('item read ok', 'true');
        Observer.Expect('item read log', '');
        Observer.Expect('item read stored', 'rows 10000:R1:1 15000:NEW:0 20000:R2:2 30000:R3:3');
        Observer.Expect('extra ok', 'true');
        Observer.Expect('extra log', '');
        Observer.Expect('extra stored', 'rows 10000:R1:1 15000:NEW:0 20000:R2:2 30000:R3:3');
        Observer.Expect('last shown', 'line=15000 other=10000 box=1');
        Observer.Expect('last read ok', 'true');
        Observer.Expect('last read log', '');
        Observer.Expect('last read stored', 'rows 10000:R1:1 15000:NEW:0 20000:R2:2 30000:R3:3');
        Observer.Expect('close ok', 'true');
        Observer.Expect('close log', 'O.AGR(10000 R1 x=15000)');
        Observer.Expect('close stored', 'rows 10000:R1:1 15000:NEW:0 20000:R2:2 30000:R3:3');
        Observer.Verify();
    end;

    [Test]
    procedure Two_3Rows_OtherOn2_UpdateTrue_HostSame()
    begin
        Initialize(3, true, '');
        RunTwo(2, '');
        Observer.Expect('new ok', 'true');
        Observer.Expect('new log', 'L.AGCR(0  q=0 x=0)');
        Observer.Expect('new stored', 'rows 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('item ok', 'true');
        Observer.Expect('item log', 'L.V(0 NEW x=) L.INSR(15000 NEW q=0) T.INS(15000 NEW q=0) L.V.end(15000 NEW) L.AGR(15000 NEW q=0 x=0) L.AGR(20000 R2 q=2 x=15000) L.AGR(30000 R3 q=3 x=20000) L.AGR(15000 NEW q=0 x=30000) L.AGR(10000 R1 q=1 x=15000) L.AGR(15000 NEW q=0 x=10000) L.AGR(15000 NEW q=0 x=15000) L.AGCR(15000 NEW q=0 x=15000) O.AGR(15000 NEW x=20000) O.AGR(15000 NEW x=15000) O.AGCR(15000 NEW x=10000)');
        Observer.Expect('item stored', 'rows 10000:R1:1 15000:NEW:0 20000:R2:2 30000:R3:3');
        Observer.Expect('item shown', 'line=15000 other=20000 box=1');
        Observer.Expect('item read ok', 'true');
        Observer.Expect('item read log', '');
        Observer.Expect('item read stored', 'rows 10000:R1:1 15000:NEW:0 20000:R2:2 30000:R3:3');
        Observer.Expect('extra ok', 'true');
        Observer.Expect('extra log', '');
        Observer.Expect('extra stored', 'rows 10000:R1:1 15000:NEW:0 20000:R2:2 30000:R3:3');
        Observer.Expect('last shown', 'line=15000 other=20000 box=1');
        Observer.Expect('last read ok', 'true');
        Observer.Expect('last read log', '');
        Observer.Expect('last read stored', 'rows 10000:R1:1 15000:NEW:0 20000:R2:2 30000:R3:3');
        Observer.Expect('close ok', 'true');
        Observer.Expect('close log', 'L.MODR(15000 NEW q=7) T.MOD(15000 NEW q=7) O.AGR(20000 R2 x=15000)');
        Observer.Expect('close stored', 'rows 10000:R1:1 15000:NEW:7 20000:R2:2 30000:R3:3');
        Observer.Verify();
    end;

    [Test]
    procedure Two_3Rows_OtherOn2_UpdateTrue_HostSame_OtherFirst()
    begin
        Initialize(3, true, '');
        RunTwo(2, 'OtherFirst');
        Observer.Expect('new ok', 'true');
        Observer.Expect('new log', 'L.AGCR(0  q=0 x=0)');
        Observer.Expect('new stored', 'rows 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('item ok', 'true');
        Observer.Expect('item log', 'L.V(0 NEW x=) L.INSR(15000 NEW q=0) T.INS(15000 NEW q=0) L.V.end(15000 NEW) L.AGR(15000 NEW q=0 x=0) L.AGR(20000 R2 q=2 x=15000) L.AGR(30000 R3 q=3 x=20000) L.AGR(15000 NEW q=0 x=30000) L.AGR(10000 R1 q=1 x=15000) L.AGR(15000 NEW q=0 x=10000) L.AGR(15000 NEW q=0 x=15000) L.AGCR(15000 NEW q=0 x=15000) O.AGR(15000 NEW x=20000) O.AGR(15000 NEW x=15000) O.AGCR(15000 NEW x=10000)');
        Observer.Expect('item stored', 'rows 10000:R1:1 15000:NEW:0 20000:R2:2 30000:R3:3');
        Observer.Expect('item shown', 'line=15000 other=20000 box=1');
        Observer.Expect('item read ok', 'true');
        Observer.Expect('item read log', '');
        Observer.Expect('item read stored', 'rows 10000:R1:1 15000:NEW:0 20000:R2:2 30000:R3:3');
        Observer.Expect('moved', 'Yes');
        Observer.Expect('extra ok', 'true');
        Observer.Expect('extra log', 'O.AGR(10000 R1 x=15000) O.AGR(10000 R1 x=10000) O.AGCR(10000 R1 x=20000)');
        Observer.Expect('extra stored', 'rows 10000:R1:1 15000:NEW:0 20000:R2:2 30000:R3:3');
        Observer.Expect('last shown', 'line=15000 other=10000 box=1');
        Observer.Expect('last read ok', 'true');
        Observer.Expect('last read log', '');
        Observer.Expect('last read stored', 'rows 10000:R1:1 15000:NEW:0 20000:R2:2 30000:R3:3');
        Observer.Expect('close ok', 'true');
        Observer.Expect('close log', '');
        Observer.Expect('close stored', 'rows 10000:R1:1 15000:NEW:0 20000:R2:2 30000:R3:3');
        Observer.Verify();
    end;

    [Test]
    procedure Two_0Rows_UpdateTrue_HostChanged_None()
    begin
        Initialize(0, true, 'HOST');
        RunTwo(1, 'None');
        Observer.Expect('new ok', 'true');
        Observer.Expect('new log', 'L.AGCR(0  q=0 x=0)');
        Observer.Expect('new stored', 'rows');
        Observer.Expect('item ok', 'true');
        Observer.Expect('item log', 'L.V(0 NEW x=) L.INSR(20000 NEW q=0) T.INS(20000 NEW q=0) L.V.end(20000 NEW) L.AGR(20000 NEW q=0 x=0) L.AGR(20000 NEW q=0 x=20000) L.AGCR(20000 NEW q=0 x=20000) O.AGR(20000 NEW x=0) O.AGR(20000 NEW x=20000) O.AGCR(20000 NEW x=0) O.AGR(20000 NEW x=20000) O.AGCR(20000 NEW x=0) B.AGR(t=2 x.t=1) B.AGCR(t=2 x.t=0) H.AGR(t=2 x.t=1) H.AGCR(t=2 x.t=1)');
        Observer.Expect('item stored', 'rows 20000:NEW:0');
        Observer.Expect('item shown', 'line=20000 other=20000 box=2');
        Observer.Expect('item read ok', 'true');
        Observer.Expect('item read log', '');
        Observer.Expect('item read stored', 'rows 20000:NEW:0');
        Observer.Expect('extra ok', 'true');
        Observer.Expect('extra log', '');
        Observer.Expect('extra stored', 'rows 20000:NEW:0');
        Observer.Expect('last shown', 'line=20000 other=20000 box=2');
        Observer.Expect('last read ok', 'true');
        Observer.Expect('last read log', '');
        Observer.Expect('last read stored', 'rows 20000:NEW:0');
        Observer.Expect('close ok', 'true');
        Observer.Expect('close log', '');
        Observer.Expect('close stored', 'rows 20000:NEW:0');
        Observer.Verify();
    end;

    [Test]
    procedure Two_0Rows_UpdateFalse_HostChanged_None()
    begin
        Initialize(0, false, 'HOST');
        RunTwo(1, 'None');
        Observer.Expect('new ok', 'true');
        Observer.Expect('new log', 'L.AGCR(0  q=0 x=0)');
        Observer.Expect('new stored', 'rows');
        Observer.Expect('item ok', 'true');
        Observer.Expect('item log', 'L.V(0 NEW x=) L.V.end(0 NEW) L.AGCR(0  q=0 x=0) L.AGCR(0  q=0 x=0) L.AGCR(0  q=0 x=0) B.AGR(t=2 x.t=1) B.AGCR(t=2 x.t=0) H.AGR(t=2 x.t=1) H.AGCR(t=2 x.t=1)');
        Observer.Expect('item stored', 'rows');
        Observer.Expect('item shown', 'line=0 other=0 box=2');
        Observer.Expect('item read ok', 'true');
        Observer.Expect('item read log', '');
        Observer.Expect('item read stored', 'rows');
        Observer.Expect('extra ok', 'true');
        Observer.Expect('extra log', '');
        Observer.Expect('extra stored', 'rows');
        Observer.Expect('last shown', 'line=0 other=0 box=2');
        Observer.Expect('last read ok', 'true');
        Observer.Expect('last read log', '');
        Observer.Expect('last read stored', 'rows');
        Observer.Expect('close ok', 'true');
        Observer.Expect('close log', '');
        Observer.Expect('close stored', 'rows');
        Observer.Verify();
    end;

    [Test]
    procedure Two_3Rows_UpdateFalse_HostChanged_None()
    begin
        Initialize(3, false, 'HOST');
        RunTwo(1, 'None');
        Observer.Expect('new ok', 'true');
        Observer.Expect('new log', 'L.AGCR(0  q=0 x=0)');
        Observer.Expect('new stored', 'rows 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('item ok', 'true');
        Observer.Expect('item log', 'L.V(0 NEW x=) L.V.end(0 NEW) L.AGR(10000 R1 q=1 x=0) L.AGR(10000 R1 q=1 x=10000) L.AGR(20000 R2 q=2 x=10000) L.AGR(30000 R3 q=3 x=20000) L.AGR(10000 R1 q=1 x=30000) L.AGR(10000 R1 q=1 x=10000) L.AGCR(10000 R1 q=1 x=10000) L.AGCR(0  q=0 x=0) B.AGR(t=2 x.t=1) B.AGCR(t=2 x.t=0) H.AGR(t=2 x.t=1) H.AGCR(t=2 x.t=1)');
        Observer.Expect('item stored', 'rows 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('item shown', 'line=0 other=10000 box=2');
        Observer.Expect('item read ok', 'true');
        Observer.Expect('item read log', '');
        Observer.Expect('item read stored', 'rows 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('extra ok', 'true');
        Observer.Expect('extra log', '');
        Observer.Expect('extra stored', 'rows 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('last shown', 'line=0 other=10000 box=2');
        Observer.Expect('last read ok', 'true');
        Observer.Expect('last read log', '');
        Observer.Expect('last read stored', 'rows 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('close ok', 'true');
        Observer.Expect('close log', '');
        Observer.Expect('close stored', 'rows 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Verify();
    end;

    [Test]
    procedure Front_3Rows_UpdateTrue_HostSame()
    begin
        Initialize(3, true, '');
        RunFront(1, '');
        Observer.Expect('new ok', 'true');
        Observer.Expect('new log', 'L.AGCR(0  q=0 x=0)');
        Observer.Expect('new stored', 'rows 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('item ok', 'true');
        Observer.Expect('item log', 'L.V(0 NEW x=) L.INSR(15000 NEW q=0) T.INS(15000 NEW q=0) L.V.end(15000 NEW) L.AGR(15000 NEW q=0 x=0) L.AGR(20000 R2 q=2 x=15000) L.AGR(30000 R3 q=3 x=20000) L.AGR(15000 NEW q=0 x=30000) L.AGR(10000 R1 q=1 x=15000) L.AGR(15000 NEW q=0 x=10000) L.AGR(15000 NEW q=0 x=15000) L.AGCR(15000 NEW q=0 x=15000) O.AGR(15000 NEW x=10000) O.AGR(15000 NEW x=15000) O.AGCR(15000 NEW x=0)');
        Observer.Expect('item stored', 'rows 10000:R1:1 15000:NEW:0 20000:R2:2 30000:R3:3');
        Observer.Expect('item shown', 'line=15000 other=10000 box=1');
        Observer.Expect('item read ok', 'true');
        Observer.Expect('item read log', '');
        Observer.Expect('item read stored', 'rows 10000:R1:1 15000:NEW:0 20000:R2:2 30000:R3:3');
        Observer.Expect('extra ok', 'true');
        Observer.Expect('extra log', '');
        Observer.Expect('extra stored', 'rows 10000:R1:1 15000:NEW:0 20000:R2:2 30000:R3:3');
        Observer.Expect('last shown', 'line=15000 other=10000 box=1');
        Observer.Expect('last read ok', 'true');
        Observer.Expect('last read log', '');
        Observer.Expect('last read stored', 'rows 10000:R1:1 15000:NEW:0 20000:R2:2 30000:R3:3');
        Observer.Expect('close ok', 'true');
        Observer.Expect('close log', 'L.MODR(15000 NEW q=7) T.MOD(15000 NEW q=7) O.AGR(10000 R1 x=15000)');
        Observer.Expect('close stored', 'rows 10000:R1:1 15000:NEW:7 20000:R2:2 30000:R3:3');
        Observer.Verify();
    end;

    [Test]
    procedure Front_3Rows_UpdateTrue_HostChanged()
    begin
        Initialize(3, true, 'HOST');
        RunFront(1, '');
        Observer.Expect('new ok', 'true');
        Observer.Expect('new log', 'L.AGCR(0  q=0 x=0)');
        Observer.Expect('new stored', 'rows 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('item ok', 'true');
        Observer.Expect('item log', 'L.V(0 NEW x=) L.INSR(15000 NEW q=0) T.INS(15000 NEW q=0) L.V.end(15000 NEW) L.AGR(15000 NEW q=0 x=0) L.AGR(20000 R2 q=2 x=15000) L.AGR(30000 R3 q=3 x=20000) L.AGR(15000 NEW q=0 x=30000) L.AGR(10000 R1 q=1 x=15000) L.AGR(15000 NEW q=0 x=10000) L.AGR(15000 NEW q=0 x=15000) L.AGCR(15000 NEW q=0 x=15000) O.AGR(15000 NEW x=10000) O.AGR(15000 NEW x=15000) O.AGCR(15000 NEW x=0) B.AGR(t=2 x.t=1) B.AGCR(t=2 x.t=0) H.AGR(t=2 x.t=1) H.AGCR(t=2 x.t=1)');
        Observer.Expect('item stored', 'rows 10000:R1:1 15000:NEW:0 20000:R2:2 30000:R3:3');
        Observer.Expect('item shown', 'line=15000 other=10000 box=2');
        Observer.Expect('item read ok', 'true');
        Observer.Expect('item read log', '');
        Observer.Expect('item read stored', 'rows 10000:R1:1 15000:NEW:0 20000:R2:2 30000:R3:3');
        Observer.Expect('extra ok', 'true');
        Observer.Expect('extra log', '');
        Observer.Expect('extra stored', 'rows 10000:R1:1 15000:NEW:0 20000:R2:2 30000:R3:3');
        Observer.Expect('last shown', 'line=15000 other=10000 box=2');
        Observer.Expect('last read ok', 'true');
        Observer.Expect('last read log', '');
        Observer.Expect('last read stored', 'rows 10000:R1:1 15000:NEW:0 20000:R2:2 30000:R3:3');
        Observer.Expect('close ok', 'true');
        Observer.Expect('close log', 'L.MODR(15000 NEW q=7) T.MOD(15000 NEW q=7) O.AGR(10000 R1 x=15000)');
        Observer.Expect('close stored', 'rows 10000:R1:1 15000:NEW:7 20000:R2:2 30000:R3:3');
        Observer.Verify();
    end;

    [Test]
    procedure Note_3Rows_UpdateTrue_HostChanged()
    begin
        Initialize(3, true, 'HOST');
        RunNote(1, '');
        Observer.Expect('new ok', 'true');
        Observer.Expect('new log', 'L.AGCR(0  q=0 x=0)');
        Observer.Expect('new stored', 'rows 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('item ok', 'true');
        Observer.Expect('item log', 'L.V(0 NEW x=) L.INSR(15000 NEW q=0) T.INS(15000 NEW q=0) L.V.end(15000 NEW) L.AGR(15000 NEW q=0 x=0) L.AGR(20000 R2 q=2 x=15000) L.AGR(30000 R3 q=3 x=20000) L.AGR(15000 NEW q=0 x=30000) L.AGR(10000 R1 q=1 x=15000) L.AGR(15000 NEW q=0 x=10000) L.AGR(15000 NEW q=0 x=15000) L.AGCR(15000 NEW q=0 x=15000) B.AGR(t=2 x.t=1) B.AGCR(t=2 x.t=0) H.AGR(t=2 x.t=1) H.AGCR(t=2 x.t=1)');
        Observer.Expect('item stored', 'rows 10000:R1:1 15000:NEW:0 20000:R2:2 30000:R3:3');
        Observer.Expect('item shown', 'line=15000 other=10000 box=2');
        Observer.Expect('item read ok', 'true');
        Observer.Expect('item read log', '');
        Observer.Expect('item read stored', 'rows 10000:R1:1 15000:NEW:0 20000:R2:2 30000:R3:3');
        Observer.Expect('extra ok', 'true');
        Observer.Expect('extra log', '');
        Observer.Expect('extra stored', 'rows 10000:R1:1 15000:NEW:0 20000:R2:2 30000:R3:3');
        Observer.Expect('last shown', 'line=15000 other=10000 box=2');
        Observer.Expect('last read ok', 'true');
        Observer.Expect('last read log', '');
        Observer.Expect('last read stored', 'rows 10000:R1:1 15000:NEW:0 20000:R2:2 30000:R3:3');
        Observer.Expect('close ok', 'true');
        Observer.Expect('close log', 'L.MODR(15000 NEW q=7) T.MOD(15000 NEW q=7)');
        Observer.Expect('close stored', 'rows 10000:R1:1 15000:NEW:7 20000:R2:2 30000:R3:3');
        Observer.Verify();
    end;

    [Test]
    procedure TwoBoth_3Rows_OtherOn2_UpdateTrue_HostSame()
    begin
        Initialize(3, true, '');
        RunTwoBoth(2, '');
        Observer.Expect('new ok', 'true');
        Observer.Expect('new log', 'L.AGCR(0  q=0 x=0)');
        Observer.Expect('new stored', 'rows 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('item ok', 'true');
        Observer.Expect('item log', 'L.V(0 NEW x=) L.INSR(15000 NEW q=0) T.INS(15000 NEW q=0) L.V.end(15000 NEW) H.AGR(t=1 x.t=1) H.AGCR(t=1 x.t=1) L.AGR(15000 NEW q=0 x=0) L.AGR(20000 R2 q=2 x=15000) L.AGR(30000 R3 q=3 x=20000) L.AGR(15000 NEW q=0 x=30000) L.AGR(10000 R1 q=1 x=15000) L.AGR(15000 NEW q=0 x=10000) L.AGR(15000 NEW q=0 x=15000) L.AGCR(15000 NEW q=0 x=15000) O.AGR(20000 R2 x=20000) O.AGR(30000 R3 x=20000) O.AGR(20000 R2 x=30000) O.AGR(15000 NEW x=20000) O.AGR(10000 R1 x=15000) O.AGR(20000 R2 x=10000) O.AGR(20000 R2 x=20000) O.AGCR(20000 R2 x=20000) B.AGR(t=1 x.t=1) B.AGCR(t=1 x.t=1)');
        Observer.Expect('item stored', 'rows 10000:R1:1 15000:NEW:0 20000:R2:2 30000:R3:3');
        Observer.Expect('item shown', 'line=15000 other=20000 box=1');
        Observer.Expect('item read ok', 'true');
        Observer.Expect('item read log', '');
        Observer.Expect('item read stored', 'rows 10000:R1:1 15000:NEW:0 20000:R2:2 30000:R3:3');
        Observer.Expect('extra ok', 'true');
        Observer.Expect('extra log', '');
        Observer.Expect('extra stored', 'rows 10000:R1:1 15000:NEW:0 20000:R2:2 30000:R3:3');
        Observer.Expect('last shown', 'line=15000 other=20000 box=1');
        Observer.Expect('last read ok', 'true');
        Observer.Expect('last read log', '');
        Observer.Expect('last read stored', 'rows 10000:R1:1 15000:NEW:0 20000:R2:2 30000:R3:3');
        Observer.Expect('close ok', 'true');
        Observer.Expect('close log', 'L.MODR(15000 NEW q=7) T.MOD(15000 NEW q=7)');
        Observer.Expect('close stored', 'rows 10000:R1:1 15000:NEW:7 20000:R2:2 30000:R3:3');
        Observer.Verify();
    end;

    [Test]
    procedure TwoBoth_0Rows_UpdateTrue_HostChanged_None()
    begin
        Initialize(0, true, 'HOST');
        RunTwoBoth(1, 'None');
        Observer.Expect('new ok', 'true');
        Observer.Expect('new log', 'L.AGCR(0  q=0 x=0)');
        Observer.Expect('new stored', 'rows');
        Observer.Expect('item ok', 'true');
        Observer.Expect('item log', 'L.V(0 NEW x=) L.INSR(20000 NEW q=0) T.INS(20000 NEW q=0) L.V.end(20000 NEW) H.AGR(t=2 x.t=1) H.AGCR(t=2 x.t=1) L.AGR(20000 NEW q=0 x=0) L.AGR(20000 NEW q=0 x=20000) L.AGCR(20000 NEW q=0 x=20000) O.AGR(20000 NEW x=0) O.AGR(20000 NEW x=20000) O.AGCR(20000 NEW x=0) O.AGCR(0  x=0) B.AGR(t=2 x.t=1) B.AGCR(t=2 x.t=1)');
        Observer.Expect('item stored', 'rows 20000:NEW:0');
        Observer.Expect('item shown', 'line=20000 other=0 box=2');
        Observer.Expect('item read ok', 'true');
        Observer.Expect('item read log', '');
        Observer.Expect('item read stored', 'rows 20000:NEW:0');
        Observer.Expect('extra ok', 'true');
        Observer.Expect('extra log', '');
        Observer.Expect('extra stored', 'rows 20000:NEW:0');
        Observer.Expect('last shown', 'line=20000 other=0 box=2');
        Observer.Expect('last read ok', 'true');
        Observer.Expect('last read log', '');
        Observer.Expect('last read stored', 'rows 20000:NEW:0');
        Observer.Expect('close ok', 'true');
        Observer.Expect('close log', '');
        Observer.Expect('close stored', 'rows 20000:NEW:0');
        Observer.Verify();
    end;

    [Test]
    procedure TwoBoth_3Rows_UpdateFalse_HostSame_None()
    begin
        Initialize(3, false, '');
        RunTwoBoth(1, 'None');
        Observer.Expect('new ok', 'true');
        Observer.Expect('new log', 'L.AGCR(0  q=0 x=0)');
        Observer.Expect('new stored', 'rows 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('item ok', 'true');
        Observer.Expect('item log', 'L.V(0 NEW x=) L.V.end(0 NEW) H.AGR(t=1 x.t=1) H.AGCR(t=1 x.t=1) O.AGR(10000 R1 x=10000) O.AGR(20000 R2 x=10000) O.AGR(30000 R3 x=20000) O.AGR(10000 R1 x=30000) O.AGR(10000 R1 x=10000) O.AGCR(10000 R1 x=10000) B.AGR(t=1 x.t=1) B.AGCR(t=1 x.t=1)');
        Observer.Expect('item stored', 'rows 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('item shown', 'line=0 other=10000 box=1');
        Observer.Expect('item read ok', 'true');
        Observer.Expect('item read log', 'L.INSR(15000 NEW q=0) T.INS(15000 NEW q=0) O.AGR(15000 NEW x=10000) O.AGR(15000 NEW x=15000) O.AGCR(15000 NEW x=10000)');
        Observer.Expect('item read stored', 'rows 10000:R1:1 15000:NEW:0 20000:R2:2 30000:R3:3');
        Observer.Expect('extra ok', 'true');
        Observer.Expect('extra log', '');
        Observer.Expect('extra stored', 'rows 10000:R1:1 15000:NEW:0 20000:R2:2 30000:R3:3');
        Observer.Expect('last shown', 'line=15000 other=10000 box=1');
        Observer.Expect('last read ok', 'true');
        Observer.Expect('last read log', '');
        Observer.Expect('last read stored', 'rows 10000:R1:1 15000:NEW:0 20000:R2:2 30000:R3:3');
        Observer.Expect('close ok', 'true');
        Observer.Expect('close log', 'O.AGR(10000 R1 x=15000)');
        Observer.Expect('close stored', 'rows 10000:R1:1 15000:NEW:0 20000:R2:2 30000:R3:3');
        Observer.Verify();
    end;

    [Test]
    procedure NoteBoth_3Rows_UpdateFalse_HostSame()
    begin
        Initialize(3, false, '');
        RunNoteBoth(1, '');
        Observer.Expect('new ok', 'true');
        Observer.Expect('new log', 'L.AGCR(0  q=0 x=0)');
        Observer.Expect('new stored', 'rows 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('item ok', 'true');
        Observer.Expect('item log', 'L.V(0 NEW x=) L.V.end(0 NEW) H.AGR(t=1 x.t=1) H.AGCR(t=1 x.t=1) O.AGR(10000 N1 x=10000) O.AGR(20000 N2 x=10000) O.AGR(10000 N1 x=20000) O.AGR(10000 N1 x=10000) O.AGCR(10000 N1 x=10000) B.AGR(t=1 x.t=1) B.AGCR(t=1 x.t=1)');
        Observer.Expect('item stored', 'rows 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('item shown', 'line=0 other=10000 box=1');
        Observer.Expect('item read ok', 'true');
        Observer.Expect('item read log', 'L.INSR(15000 NEW q=0) T.INS(15000 NEW q=0)');
        Observer.Expect('item read stored', 'rows 10000:R1:1 15000:NEW:0 20000:R2:2 30000:R3:3');
        Observer.Expect('extra ok', 'true');
        Observer.Expect('extra log', '');
        Observer.Expect('extra stored', 'rows 10000:R1:1 15000:NEW:0 20000:R2:2 30000:R3:3');
        Observer.Expect('last shown', 'line=15000 other=10000 box=1');
        Observer.Expect('last read ok', 'true');
        Observer.Expect('last read log', '');
        Observer.Expect('last read stored', 'rows 10000:R1:1 15000:NEW:0 20000:R2:2 30000:R3:3');
        Observer.Expect('close ok', 'true');
        Observer.Expect('close log', 'L.MODR(15000 NEW q=7) T.MOD(15000 NEW q=7)');
        Observer.Expect('close stored', 'rows 10000:R1:1 15000:NEW:7 20000:R2:2 30000:R3:3');
        Observer.Verify();
    end;
}
