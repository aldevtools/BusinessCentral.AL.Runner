// Round 7 of al-runner issue 7380: cells of the rule for the cursor of the ListPart, one group per point of it, with the
// values of Business Central (28 series; corpus PR 2668, "EBN Enum Blank Rule Tests"). Names: open mode and stored
// headers, members, lines under the linked key, the calls before the write; `_Read`: the part is read before the write.
codeunit 91312 "NB Rule Cells"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Seen: Text;

    local procedure SeedHead(HeadKey: Code[20])
    var
        Head: Record "NB Head";
    begin
        Head.Init();
        Head."No." := HeadKey;
        Head.Insert();
    end;

    local procedure SeedLines(HeadKey: Code[20]; Lines: Integer)
    var
        Line: Record "NB Line";
        I: Integer;
    begin
        for I := 1 to Lines do begin
            Line.Init();
            Line."Head No." := HeadKey;
            Line."Line No." := I * 10000;
            Line.Descr := 'L' + Format(I);
            Line.Action3 := Line.Action3::Replace;
            Line.Action2 := Line.Action2::Replace;
            Line.Insert();
        end;
    end;

    local procedure Reset()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Clear(Seen);
    end;

    local procedure Observe(): Text
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        T: TextBuilder;
    begin
        T.Append('heads=' + Format(Head.Count()));
        if Head.FindSet() then
            repeat
                T.Append(' [' + Head."No." + ']');
            until Head.Next() = 0;
        T.Append(' lines=' + Format(Line.Count()));
        if Line.FindSet() then
            repeat
                T.Append(' [' + Line."Head No." + ']/' + Format(Line."Line No.") + ':' + Format(Line.Action3, 0, 9) + '/' + Format(Line.Action2, 0, 9) + '/' + Line.Descr);
            until Line.Next() = 0;
        exit(T.ToText());
    end;

    local procedure Expect(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected %1, got %2', Expected, Actual);
    end;

    [Test]
    procedure NH_3_0_C()
    begin
        asserterror Run_NH_3_0_C();
        Expect('', Seen);
        Expect('TestRowNotFound|The row does not exist on the TestPage.', GetLastErrorCode() + '|' + GetLastErrorText());
    end;

    local procedure Run_NH_3_0_C()
    var
        Host: TestPage "NB Head Card";
    begin
        Reset();
        SeedHead('H1');
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Action3Ctl.Value(Format(Enum::"NB Action3"::Empty));
    end;

    [Test]
    procedure NH_2_2_F()
    begin
        asserterror Run_NH_2_2_F();
        Expect('', Seen);
        Expect('TestRowNotFound|The row does not exist on the TestPage.', GetLastErrorCode() + '|' + GetLastErrorText());
    end;

    local procedure Run_NH_2_2_F()
    var
        Host: TestPage "NB Head Card";
    begin
        Reset();
        SeedHead('H1');
        SeedLines('H1', 2);
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.First();
        Host.Lines.Action2Ctl.Value(Format(Enum::"NB Action2"::Empty));
    end;

    [Test]
    procedure NHX_3_1_L()
    begin
        asserterror Run_NHX_3_1_L();
        Expect('', Seen);
        Expect('TestRowNotFound|The row does not exist on the TestPage.', GetLastErrorCode() + '|' + GetLastErrorText());
    end;

    local procedure Run_NHX_3_1_L()
    var
        Host: TestPage "NB Head Card";
    begin
        Reset();
        SeedHead('H1');
        SeedHead('H2');
        SeedLines('H1', 1);
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Action3Ctl.Value(Format(Enum::"NB Action3"::Empty));
    end;

    [Test]
    procedure NHX_2_10_X()
    begin
        asserterror Run_NHX_2_10_X();
        Expect('', Seen);
        Expect('TestRowNotFound|The row does not exist on the TestPage.', GetLastErrorCode() + '|' + GetLastErrorText());
    end;

    local procedure Run_NHX_2_10_X()
    var
        Host: TestPage "NB Head Card";
    begin
        Reset();
        SeedHead('H1');
        SeedHead('H2');
        SeedLines('H1', 10);
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Next();
        Host.Lines.Action2Ctl.Value(Format(Enum::"NB Action2"::Empty));
    end;

    [Test]
    procedure EZ_3_10_F()
    var
        Host: TestPage "NB Head Card";
    begin
        Reset();
        SeedLines('', 10);
        Host.OpenEdit();
        Host.Lines.First();
        Host.Lines.Action3Ctl.Value(Format(Enum::"NB Action3"::Empty));
        Seen += ' shown=[' + Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value() + ']';
        Seen += ' mid=' + Observe();
        Host.Close();
        Expect(' shown=[| ] mid=heads=0 lines=10 []/10000:1/1/L1 []/20000:1/1/L2 []/30000:1/1/L3 []/40000:1/1/L4 []/50000:1/1/L5 []/60000:1/1/L6 []/70000:1/1/L7 []/80000:1/1/L8 []/90000:1/1/L9 []/100000:1/1/L10 closed=heads=0 lines=10 []/10000:1/1/L1 []/20000:1/1/L2 []/30000:1/1/L3 []/40000:1/1/L4 []/50000:1/1/L5 []/60000:1/1/L6 []/70000:1/1/L7 []/80000:1/1/L8 []/90000:1/1/L9 []/100000:1/1/L10', Seen + ' closed=' + Observe());
    end;

    [Test]
    procedure EZ_2_2_L()
    var
        Host: TestPage "NB Head Card";
    begin
        Reset();
        SeedLines('', 2);
        Host.OpenEdit();
        Host.Lines.Last();
        Host.Lines.Action2Ctl.Value(Format(Enum::"NB Action2"::Empty));
        Seen += ' shown=[' + Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action2Ctl.Value() + ']';
        Seen += ' mid=' + Observe();
        Host.Close();
        Expect(' shown=[| ] mid=heads=0 lines=2 []/10000:1/1/L1 []/20000:1/1/L2 closed=heads=0 lines=2 []/10000:1/1/L1 []/20000:1/1/L2', Seen + ' closed=' + Observe());
    end;

    [Test]
    procedure EZ_2_10_F()
    var
        Host: TestPage "NB Head Card";
    begin
        Reset();
        SeedLines('', 10);
        Host.OpenEdit();
        Host.Lines.First();
        Host.Lines.Action2Ctl.Value(Format(Enum::"NB Action2"::Empty));
        Seen += ' shown=[' + Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action2Ctl.Value() + ']';
        Seen += ' mid=' + Observe();
        Host.Close();
        Expect(' shown=[| ] mid=heads=0 lines=10 []/10000:1/1/L1 []/20000:1/1/L2 []/30000:1/1/L3 []/40000:1/1/L4 []/50000:1/1/L5 []/60000:1/1/L6 []/70000:1/1/L7 []/80000:1/1/L8 []/90000:1/1/L9 []/100000:1/1/L10 closed=heads=0 lines=10 []/10000:1/1/L1 []/20000:1/1/L2 []/30000:1/1/L3 []/40000:1/1/L4 []/50000:1/1/L5 []/60000:1/1/L6 []/70000:1/1/L7 []/80000:1/1/L8 []/90000:1/1/L9 []/100000:1/1/L10', Seen + ' closed=' + Observe());
    end;

    [Test]
    procedure EZ_3_1_L()
    var
        Host: TestPage "NB Head Card";
    begin
        Reset();
        SeedLines('', 1);
        Host.OpenEdit();
        Host.Lines.Last();
        Host.Lines.Action3Ctl.Value(Format(Enum::"NB Action3"::Empty));
        Seen += ' shown=[' + Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value() + ']';
        Seen += ' mid=' + Observe();
        Host.Close();
        Expect(' shown=[| ] mid=heads=0 lines=1 []/10000:1/1/L1 closed=heads=0 lines=1 []/10000:1/1/L1', Seen + ' closed=' + Observe());
    end;

    [Test]
    procedure VZ_3_1_F()
    begin
        asserterror Run_VZ_3_1_F();
        Expect('', Seen);
        Expect('TestRowNotFound|The row does not exist on the TestPage.', GetLastErrorCode() + '|' + GetLastErrorText());
    end;

    local procedure Run_VZ_3_1_F()
    var
        Host: TestPage "NB Head Card";
    begin
        Reset();
        SeedLines('', 1);
        Host.OpenView();
        Host.Lines.First();
        Host.Lines.Action3Ctl.Value(Format(Enum::"NB Action3"::Empty));
    end;

    [Test]
    procedure VZ_2_2_L()
    begin
        asserterror Run_VZ_2_2_L();
        Expect('', Seen);
        Expect('TestRowNotFound|The row does not exist on the TestPage.', GetLastErrorCode() + '|' + GetLastErrorText());
    end;

    local procedure Run_VZ_2_2_L()
    var
        Host: TestPage "NB Head Card";
    begin
        Reset();
        SeedLines('', 2);
        Host.OpenView();
        Host.Lines.Last();
        Host.Lines.Action2Ctl.Value(Format(Enum::"NB Action2"::Empty));
    end;

    [Test]
    procedure NZ_3_0_C()
    var
        Host: TestPage "NB Head Card";
    begin
        Reset();
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Action3Ctl.Value(Format(Enum::"NB Action3"::Empty));
        Seen += ' shown=[' + Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value() + ']';
        Seen += ' mid=' + Observe();
        Host.Close();
        Expect(' shown=[| ] mid=heads=1 [H1] lines=0 closed=heads=1 [H1] lines=0', Seen + ' closed=' + Observe());
    end;

    [Test]
    procedure NB_3_2_F()
    var
        Host: TestPage "NB Head Card";
    begin
        Reset();
        SeedHead('');
        SeedLines('H1', 2);
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.First();
        Host.Lines.Action3Ctl.Value(Format(Enum::"NB Action3"::Empty));
        Seen += ' shown=[' + Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value() + ']';
        Seen += ' mid=' + Observe();
        Host.Close();
        Expect(' shown=[L1| ] mid=heads=2 [] [H1] lines=2 [H1]/10000:1/1/L1 [H1]/20000:1/1/L2 closed=heads=2 [] [H1] lines=2 [H1]/10000:0/1/L1 [H1]/20000:1/1/L2', Seen + ' closed=' + Observe());
    end;

    [Test]
    procedure NZ_2_1_L()
    var
        Host: TestPage "NB Head Card";
    begin
        Reset();
        SeedLines('H1', 1);
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Action2Ctl.Value(Format(Enum::"NB Action2"::Empty));
        Seen += ' shown=[' + Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action2Ctl.Value() + ']';
        Seen += ' mid=' + Observe();
        Host.Close();
        Expect(' shown=[L1| ] mid=heads=1 [H1] lines=1 [H1]/10000:1/1/L1 closed=heads=1 [H1] lines=1 [H1]/10000:1/0/L1', Seen + ' closed=' + Observe());
    end;

    [Test]
    procedure NH_3_2_W()
    begin
        asserterror Run_NH_3_2_W();
        Expect('', Seen);
        Expect('DB:ClientInsertDenied|New method failed because Insert is not allowed. Page = NB Line Part, Id = 91300.', GetLastErrorCode() + '|' + GetLastErrorText());
    end;

    local procedure Run_NH_3_2_W()
    var
        Host: TestPage "NB Head Card";
    begin
        Reset();
        SeedHead('H1');
        SeedLines('H1', 2);
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.New();
    end;

    [Test]
    procedure NHX_2_0_W()
    begin
        asserterror Run_NHX_2_0_W();
        Expect('', Seen);
        Expect('DB:ClientInsertDenied|New method failed because Insert is not allowed. Page = NB Line Part, Id = 91300.', GetLastErrorCode() + '|' + GetLastErrorText());
    end;

    local procedure Run_NHX_2_0_W()
    var
        Host: TestPage "NB Head Card";
    begin
        Reset();
        SeedHead('H1');
        SeedHead('H2');
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.New();
    end;

    [Test]
    procedure VH_3_2_W()
    begin
        asserterror Run_VH_3_2_W();
        Expect('', Seen);
        Expect('DB:ClientInsertDenied|New method failed because Insert is not allowed. Page = NB Line Part, Id = 91300.', GetLastErrorCode() + '|' + GetLastErrorText());
    end;

    local procedure Run_VH_3_2_W()
    var
        Host: TestPage "NB Head Card";
    begin
        Reset();
        SeedHead('H1');
        SeedLines('H1', 2);
        Host.OpenView();
        Host.Lines.New();
    end;

    [Test]
    procedure VZ_2_1_W()
    begin
        asserterror Run_VZ_2_1_W();
        Expect('', Seen);
        Expect('DB:ClientInsertDenied|New method failed because Insert is not allowed. Page = NB Line Part, Id = 91300.', GetLastErrorCode() + '|' + GetLastErrorText());
    end;

    local procedure Run_VZ_2_1_W()
    var
        Host: TestPage "NB Head Card";
    begin
        Reset();
        SeedLines('', 1);
        Host.OpenView();
        Host.Lines.New();
    end;

    [Test]
    procedure NZ_3_2_X()
    var
        Host: TestPage "NB Head Card";
    begin
        Reset();
        SeedLines('H1', 2);
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Next();
        Host.Lines.Action3Ctl.Value(Format(Enum::"NB Action3"::Empty));
        Seen += ' shown=[' + Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value() + ']';
        Seen += ' mid=' + Observe();
        Host.Close();
        Expect(' shown=[L2| ] mid=heads=1 [H1] lines=2 [H1]/10000:1/1/L1 [H1]/20000:1/1/L2 closed=heads=1 [H1] lines=2 [H1]/10000:1/1/L1 [H1]/20000:0/1/L2', Seen + ' closed=' + Observe());
    end;

    [Test]
    procedure NZ_2_2_W()
    var
        Host: TestPage "NB Head Card";
    begin
        Reset();
        SeedLines('H1', 2);
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.New();
        Host.Lines.Action2Ctl.Value(Format(Enum::"NB Action2"::Empty));
        Seen += ' shown=[' + Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action2Ctl.Value() + ']';
        Seen += ' mid=' + Observe();
        Host.Close();
        Expect(' shown=[| ] mid=heads=1 [H1] lines=2 [H1]/10000:1/1/L1 [H1]/20000:1/1/L2 closed=heads=1 [H1] lines=2 [H1]/10000:1/1/L1 [H1]/20000:1/1/L2', Seen + ' closed=' + Observe());
    end;

    [Test]
    procedure EH_3_2_X()
    var
        Host: TestPage "NB Head Card";
    begin
        Reset();
        SeedHead('H1');
        SeedLines('H1', 2);
        Host.OpenEdit();
        Host.Lines.Next();
        Host.Lines.Action3Ctl.Value(Format(Enum::"NB Action3"::Empty));
        Seen += ' shown=[' + Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value() + ']';
        Seen += ' mid=' + Observe();
        Host.Close();
        Expect(' shown=[L2| ] mid=heads=1 [H1] lines=2 [H1]/10000:1/1/L1 [H1]/20000:1/1/L2 closed=heads=1 [H1] lines=2 [H1]/10000:1/1/L1 [H1]/20000:0/1/L2', Seen + ' closed=' + Observe());
    end;

    [Test]
    procedure VH_2_2_X()
    var
        Host: TestPage "NB Head Card";
    begin
        Reset();
        SeedHead('H1');
        SeedLines('H1', 2);
        Host.OpenView();
        Host.Lines.Next();
        Host.Lines.Action2Ctl.Value(Format(Enum::"NB Action2"::Empty));
        Seen += ' shown=[' + Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action2Ctl.Value() + ']';
        Seen += ' mid=' + Observe();
        Host.Close();
        Expect(' shown=[L2| ] mid=heads=1 [H1] lines=2 [H1]/10000:1/1/L1 [H1]/20000:1/1/L2 closed=heads=1 [H1] lines=2 [H1]/10000:1/1/L1 [H1]/20000:1/0/L2', Seen + ' closed=' + Observe());
    end;

    [Test]
    procedure VHX_3_10_L()
    var
        Host: TestPage "NB Head Card";
    begin
        Reset();
        SeedHead('H1');
        SeedHead('H2');
        SeedLines('H1', 10);
        Host.OpenView();
        Host.Lines.Last();
        Host.Lines.Action3Ctl.Value(Format(Enum::"NB Action3"::Empty));
        Seen += ' shown=[' + Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value() + ']';
        Seen += ' mid=' + Observe();
        Host.Close();
        Expect(' shown=[L10| ] mid=heads=2 [H1] [H2] lines=10 [H1]/10000:1/1/L1 [H1]/20000:1/1/L2 [H1]/30000:1/1/L3 [H1]/40000:1/1/L4 [H1]/50000:1/1/L5 [H1]/60000:1/1/L6 [H1]/70000:1/1/L7 [H1]/80000:1/1/L8 [H1]/90000:1/1/L9 [H1]/100000:1/1/L10 closed=heads=2 [H1] [H2] lines=10 [H1]/10000:1/1/L1 [H1]/20000:1/1/L2 [H1]/30000:1/1/L3 [H1]/40000:1/1/L4 [H1]/50000:1/1/L5 [H1]/60000:1/1/L6 [H1]/70000:1/1/L7 [H1]/80000:1/1/L8 [H1]/90000:1/1/L9 [H1]/100000:0/1/L10', Seen + ' closed=' + Observe());
    end;

    [Test]
    procedure VH_3_0_C()
    begin
        asserterror Run_VH_3_0_C();
        Expect('', Seen);
        Expect('TestRowNotFound|The row does not exist on the TestPage.', GetLastErrorCode() + '|' + GetLastErrorText());
    end;

    local procedure Run_VH_3_0_C()
    var
        Host: TestPage "NB Head Card";
    begin
        Reset();
        SeedHead('H1');
        Host.OpenView();
        Host.Lines.Action3Ctl.Value(Format(Enum::"NB Action3"::Empty));
    end;

    [Test]
    procedure VB_2_1_F()
    var
        Host: TestPage "NB Head Card";
    begin
        Reset();
        SeedHead('');
        SeedLines('', 1);
        Host.OpenView();
        Host.Lines.First();
        Host.Lines.Action2Ctl.Value(Format(Enum::"NB Action2"::Empty));
        Seen += ' shown=[' + Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action2Ctl.Value() + ']';
        Seen += ' mid=' + Observe();
        Host.Close();
        Expect(' shown=[L1| ] mid=heads=1 [] lines=1 []/10000:1/1/L1 closed=heads=1 [] lines=1 []/10000:1/0/L1', Seen + ' closed=' + Observe());
    end;

    [Test]
    procedure NZ_3_0_F_Read()
    var
        Host: TestPage "NB Head Card";
    begin
        Reset();
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.First();
        Seen := 'atcall=' + Observe();
        Seen += ' before=[' + Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value() + ']';
        Host.Lines.Action3Ctl.Value(Format(Enum::"NB Action3"::Empty));
        Seen += ' shown=[' + Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value() + ']';
        Seen += ' mid=' + Observe();
        Host.Close();
        Expect('atcall=heads=1 [H1] lines=0 before=[| ] shown=[| ] mid=heads=1 [H1] lines=0 closed=heads=1 [H1] lines=0', Seen + ' closed=' + Observe());
    end;

    [Test]
    procedure NH_3_1_F_Read()
    begin
        asserterror Run_NH_3_1_F();
        Expect('atcall=heads=1 [H1] lines=1 [H1]/10000:1/1/L1 before=[|]', Seen);
        Expect('TestRowNotFound|The row does not exist on the TestPage.', GetLastErrorCode() + '|' + GetLastErrorText());
    end;

    local procedure Run_NH_3_1_F()
    var
        Host: TestPage "NB Head Card";
    begin
        Reset();
        SeedHead('H1');
        SeedLines('H1', 1);
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.First();
        Seen := 'atcall=' + Observe();
        Seen += ' before=[' + Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value() + ']';
        Host.Lines.Action3Ctl.Value(Format(Enum::"NB Action3"::Empty));
    end;

    [Test]
    procedure NB_2_2_C_Read()
    var
        Host: TestPage "NB Head Card";
    begin
        Reset();
        SeedHead('');
        SeedLines('H1', 2);
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Seen := 'atcall=' + Observe();
        Seen += ' before=[' + Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action2Ctl.Value() + ']';
        Host.Lines.Action2Ctl.Value(Format(Enum::"NB Action2"::Empty));
        Seen += ' shown=[' + Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action2Ctl.Value() + ']';
        Seen += ' mid=' + Observe();
        Host.Close();
        Expect('atcall=heads=1 [] lines=2 [H1]/10000:1/1/L1 [H1]/20000:1/1/L2 before=[L1|Replace] shown=[L1| ] mid=heads=2 [] [H1] lines=2 [H1]/10000:1/1/L1 [H1]/20000:1/1/L2 closed=heads=2 [] [H1] lines=2 [H1]/10000:1/0/L1 [H1]/20000:1/1/L2', Seen + ' closed=' + Observe());
    end;
}
