// Review round 4 of al-runner issue 7380: how the Card opens, the stored lines under the link, the enum members and what is
// typed on the new-row line. Name: open (H OpenEdit on a stored head, Z OpenEdit with no stored head, N OpenNew with key H1
// typed and no stored head), enum members, stored lines under the link's key, typed (m Value(Format(blank member)), E empty
// text into Descr, Em both).
codeunit 91309 "NB Matrix Cells"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Seed(HeadKey: Code[20]; WithHead: Boolean; Lines: Integer)
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        I: Integer;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        if WithHead then begin
            Head."No." := HeadKey;
            Head.Insert();
        end;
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
    procedure H2_0_m()
    var
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Seed('H1', true, 0);
        Host.OpenEdit();
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.Action2Ctl.Value(Format(Enum::"NB Action2"::Empty));
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action2Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('shown=[| ] mid=heads=1 [H1] lines=0 closed=heads=1 [H1] lines=0',
            'shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure H2_0_E()
    var
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Seed('H1', true, 0);
        Host.OpenEdit();
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action2Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('shown=[| ] mid=heads=1 [H1] lines=0 closed=heads=1 [H1] lines=0',
            'shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure H2_0_Em()
    var
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Seed('H1', true, 0);
        Host.OpenEdit();
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Host.Lines.Action2Ctl.SetValue(Enum::"NB Action2"::Empty);
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action2Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('shown=[| ] mid=heads=1 [H1] lines=0 closed=heads=1 [H1] lines=0',
            'shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure H3_0_m()
    var
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Seed('H1', true, 0);
        Host.OpenEdit();
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.Action3Ctl.Value(Format(Enum::"NB Action3"::Empty));
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('shown=[| ] mid=heads=1 [H1] lines=0 closed=heads=1 [H1] lines=0',
            'shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure H3_0_E()
    var
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Seed('H1', true, 0);
        Host.OpenEdit();
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('shown=[| ] mid=heads=1 [H1] lines=0 closed=heads=1 [H1] lines=0',
            'shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure H3_0_Em()
    var
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Seed('H1', true, 0);
        Host.OpenEdit();
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Host.Lines.Action3Ctl.SetValue(Enum::"NB Action3"::Empty);
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('shown=[| ] mid=heads=1 [H1] lines=0 closed=heads=1 [H1] lines=0',
            'shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure H2_1_m()
    var
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Seed('H1', true, 1);
        Host.OpenEdit();
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.Action2Ctl.Value(Format(Enum::"NB Action2"::Empty));
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action2Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('shown=[| ] mid=heads=1 [H1] lines=1 [H1]/10000:1/1/L1 closed=heads=1 [H1] lines=1 [H1]/10000:1/1/L1',
            'shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure H2_1_E()
    var
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Seed('H1', true, 1);
        Host.OpenEdit();
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action2Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('shown=[| ] mid=heads=1 [H1] lines=1 [H1]/10000:1/1/L1 closed=heads=1 [H1] lines=1 [H1]/10000:1/1/L1',
            'shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure H2_1_Em()
    var
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Seed('H1', true, 1);
        Host.OpenEdit();
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Host.Lines.Action2Ctl.SetValue(Enum::"NB Action2"::Empty);
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action2Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('shown=[| ] mid=heads=1 [H1] lines=1 [H1]/10000:1/1/L1 closed=heads=1 [H1] lines=1 [H1]/10000:1/1/L1',
            'shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure H3_1_m()
    var
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Seed('H1', true, 1);
        Host.OpenEdit();
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.Action3Ctl.Value(Format(Enum::"NB Action3"::Empty));
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('shown=[| ] mid=heads=1 [H1] lines=1 [H1]/10000:1/1/L1 closed=heads=1 [H1] lines=1 [H1]/10000:1/1/L1',
            'shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure H3_1_E()
    var
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Seed('H1', true, 1);
        Host.OpenEdit();
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('shown=[| ] mid=heads=1 [H1] lines=1 [H1]/10000:1/1/L1 closed=heads=1 [H1] lines=1 [H1]/10000:1/1/L1',
            'shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure H3_1_Em()
    var
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Seed('H1', true, 1);
        Host.OpenEdit();
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Host.Lines.Action3Ctl.SetValue(Enum::"NB Action3"::Empty);
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('shown=[| ] mid=heads=1 [H1] lines=1 [H1]/10000:1/1/L1 closed=heads=1 [H1] lines=1 [H1]/10000:1/1/L1',
            'shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure H2_2_m()
    var
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Seed('H1', true, 2);
        Host.OpenEdit();
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.Action2Ctl.Value(Format(Enum::"NB Action2"::Empty));
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action2Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('shown=[| ] mid=heads=1 [H1] lines=2 [H1]/10000:1/1/L1 [H1]/20000:1/1/L2 closed=heads=1 [H1] lines=2 [H1]/10000:1/1/L1 [H1]/20000:1/1/L2',
            'shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure H2_2_E()
    var
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Seed('H1', true, 2);
        Host.OpenEdit();
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action2Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('shown=[| ] mid=heads=1 [H1] lines=2 [H1]/10000:1/1/L1 [H1]/20000:1/1/L2 closed=heads=1 [H1] lines=2 [H1]/10000:1/1/L1 [H1]/20000:1/1/L2',
            'shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure H2_2_Em()
    var
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Seed('H1', true, 2);
        Host.OpenEdit();
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Host.Lines.Action2Ctl.SetValue(Enum::"NB Action2"::Empty);
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action2Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('shown=[| ] mid=heads=1 [H1] lines=2 [H1]/10000:1/1/L1 [H1]/20000:1/1/L2 closed=heads=1 [H1] lines=2 [H1]/10000:1/1/L1 [H1]/20000:1/1/L2',
            'shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure H3_2_m()
    var
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Seed('H1', true, 2);
        Host.OpenEdit();
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.Action3Ctl.Value(Format(Enum::"NB Action3"::Empty));
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('shown=[| ] mid=heads=1 [H1] lines=2 [H1]/10000:1/1/L1 [H1]/20000:1/1/L2 closed=heads=1 [H1] lines=2 [H1]/10000:1/1/L1 [H1]/20000:1/1/L2',
            'shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure H3_2_E()
    var
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Seed('H1', true, 2);
        Host.OpenEdit();
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('shown=[| ] mid=heads=1 [H1] lines=2 [H1]/10000:1/1/L1 [H1]/20000:1/1/L2 closed=heads=1 [H1] lines=2 [H1]/10000:1/1/L1 [H1]/20000:1/1/L2',
            'shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure H3_2_Em()
    var
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Seed('H1', true, 2);
        Host.OpenEdit();
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Host.Lines.Action3Ctl.SetValue(Enum::"NB Action3"::Empty);
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('shown=[| ] mid=heads=1 [H1] lines=2 [H1]/10000:1/1/L1 [H1]/20000:1/1/L2 closed=heads=1 [H1] lines=2 [H1]/10000:1/1/L1 [H1]/20000:1/1/L2',
            'shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure H2_10_m()
    var
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Seed('H1', true, 10);
        Host.OpenEdit();
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.Action2Ctl.Value(Format(Enum::"NB Action2"::Empty));
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action2Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('shown=[| ] mid=heads=1 [H1] lines=10 [H1]/10000:1/1/L1 [H1]/20000:1/1/L2 [H1]/30000:1/1/L3 [H1]/40000:1/1/L4 [H1]/50000:1/1/L5 [H1]/60000:1/1/L6 [H1]/70000:1/1/L7 [H1]/80000:1/1/L8 [H1]/90000:1/1/L9 [H1]/100000:1/1/L10 closed=heads=1 [H1] lines=10 [H1]/10000:1/1/L1 [H1]/20000:1/1/L2 [H1]/30000:1/1/L3 [H1]/40000:1/1/L4 [H1]/50000:1/1/L5 [H1]/60000:1/1/L6 [H1]/70000:1/1/L7 [H1]/80000:1/1/L8 [H1]/90000:1/1/L9 [H1]/100000:1/1/L10',
            'shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure H2_10_E()
    var
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Seed('H1', true, 10);
        Host.OpenEdit();
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action2Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('shown=[| ] mid=heads=1 [H1] lines=10 [H1]/10000:1/1/L1 [H1]/20000:1/1/L2 [H1]/30000:1/1/L3 [H1]/40000:1/1/L4 [H1]/50000:1/1/L5 [H1]/60000:1/1/L6 [H1]/70000:1/1/L7 [H1]/80000:1/1/L8 [H1]/90000:1/1/L9 [H1]/100000:1/1/L10 closed=heads=1 [H1] lines=10 [H1]/10000:1/1/L1 [H1]/20000:1/1/L2 [H1]/30000:1/1/L3 [H1]/40000:1/1/L4 [H1]/50000:1/1/L5 [H1]/60000:1/1/L6 [H1]/70000:1/1/L7 [H1]/80000:1/1/L8 [H1]/90000:1/1/L9 [H1]/100000:1/1/L10',
            'shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure H2_10_Em()
    var
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Seed('H1', true, 10);
        Host.OpenEdit();
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Host.Lines.Action2Ctl.SetValue(Enum::"NB Action2"::Empty);
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action2Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('shown=[| ] mid=heads=1 [H1] lines=10 [H1]/10000:1/1/L1 [H1]/20000:1/1/L2 [H1]/30000:1/1/L3 [H1]/40000:1/1/L4 [H1]/50000:1/1/L5 [H1]/60000:1/1/L6 [H1]/70000:1/1/L7 [H1]/80000:1/1/L8 [H1]/90000:1/1/L9 [H1]/100000:1/1/L10 closed=heads=1 [H1] lines=10 [H1]/10000:1/1/L1 [H1]/20000:1/1/L2 [H1]/30000:1/1/L3 [H1]/40000:1/1/L4 [H1]/50000:1/1/L5 [H1]/60000:1/1/L6 [H1]/70000:1/1/L7 [H1]/80000:1/1/L8 [H1]/90000:1/1/L9 [H1]/100000:1/1/L10',
            'shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure H3_10_m()
    var
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Seed('H1', true, 10);
        Host.OpenEdit();
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.Action3Ctl.Value(Format(Enum::"NB Action3"::Empty));
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('shown=[| ] mid=heads=1 [H1] lines=10 [H1]/10000:1/1/L1 [H1]/20000:1/1/L2 [H1]/30000:1/1/L3 [H1]/40000:1/1/L4 [H1]/50000:1/1/L5 [H1]/60000:1/1/L6 [H1]/70000:1/1/L7 [H1]/80000:1/1/L8 [H1]/90000:1/1/L9 [H1]/100000:1/1/L10 closed=heads=1 [H1] lines=10 [H1]/10000:1/1/L1 [H1]/20000:1/1/L2 [H1]/30000:1/1/L3 [H1]/40000:1/1/L4 [H1]/50000:1/1/L5 [H1]/60000:1/1/L6 [H1]/70000:1/1/L7 [H1]/80000:1/1/L8 [H1]/90000:1/1/L9 [H1]/100000:1/1/L10',
            'shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure H3_10_E()
    var
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Seed('H1', true, 10);
        Host.OpenEdit();
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('shown=[| ] mid=heads=1 [H1] lines=10 [H1]/10000:1/1/L1 [H1]/20000:1/1/L2 [H1]/30000:1/1/L3 [H1]/40000:1/1/L4 [H1]/50000:1/1/L5 [H1]/60000:1/1/L6 [H1]/70000:1/1/L7 [H1]/80000:1/1/L8 [H1]/90000:1/1/L9 [H1]/100000:1/1/L10 closed=heads=1 [H1] lines=10 [H1]/10000:1/1/L1 [H1]/20000:1/1/L2 [H1]/30000:1/1/L3 [H1]/40000:1/1/L4 [H1]/50000:1/1/L5 [H1]/60000:1/1/L6 [H1]/70000:1/1/L7 [H1]/80000:1/1/L8 [H1]/90000:1/1/L9 [H1]/100000:1/1/L10',
            'shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure H3_10_Em()
    var
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Seed('H1', true, 10);
        Host.OpenEdit();
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Host.Lines.Action3Ctl.SetValue(Enum::"NB Action3"::Empty);
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('shown=[| ] mid=heads=1 [H1] lines=10 [H1]/10000:1/1/L1 [H1]/20000:1/1/L2 [H1]/30000:1/1/L3 [H1]/40000:1/1/L4 [H1]/50000:1/1/L5 [H1]/60000:1/1/L6 [H1]/70000:1/1/L7 [H1]/80000:1/1/L8 [H1]/90000:1/1/L9 [H1]/100000:1/1/L10 closed=heads=1 [H1] lines=10 [H1]/10000:1/1/L1 [H1]/20000:1/1/L2 [H1]/30000:1/1/L3 [H1]/40000:1/1/L4 [H1]/50000:1/1/L5 [H1]/60000:1/1/L6 [H1]/70000:1/1/L7 [H1]/80000:1/1/L8 [H1]/90000:1/1/L9 [H1]/100000:1/1/L10',
            'shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure Z2_0_m()
    var
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Seed('', false, 0);
        Host.OpenEdit();
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.Action2Ctl.Value(Format(Enum::"NB Action2"::Empty));
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action2Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('shown=[| ] mid=heads=0 lines=0 closed=heads=0 lines=0',
            'shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure Z2_0_E()
    var
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Seed('', false, 0);
        Host.OpenEdit();
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action2Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('shown=[| ] mid=heads=0 lines=0 closed=heads=0 lines=0',
            'shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure Z2_0_Em()
    var
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Seed('', false, 0);
        Host.OpenEdit();
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Host.Lines.Action2Ctl.SetValue(Enum::"NB Action2"::Empty);
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action2Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('shown=[| ] mid=heads=0 lines=0 closed=heads=0 lines=0',
            'shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure Z3_0_m()
    var
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Seed('', false, 0);
        Host.OpenEdit();
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.Action3Ctl.Value(Format(Enum::"NB Action3"::Empty));
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('shown=[| ] mid=heads=0 lines=0 closed=heads=0 lines=0',
            'shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure Z3_0_E()
    var
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Seed('', false, 0);
        Host.OpenEdit();
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('shown=[| ] mid=heads=0 lines=0 closed=heads=0 lines=0',
            'shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure Z3_0_Em()
    var
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Seed('', false, 0);
        Host.OpenEdit();
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Host.Lines.Action3Ctl.SetValue(Enum::"NB Action3"::Empty);
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('shown=[| ] mid=heads=0 lines=0 closed=heads=0 lines=0',
            'shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure Z2_1_m()
    var
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Seed('', false, 1);
        Host.OpenEdit();
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.Action2Ctl.Value(Format(Enum::"NB Action2"::Empty));
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action2Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('shown=[| ] mid=heads=0 lines=1 []/10000:1/1/L1 closed=heads=0 lines=1 []/10000:1/1/L1',
            'shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure Z2_1_E()
    var
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Seed('', false, 1);
        Host.OpenEdit();
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action2Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('shown=[| ] mid=heads=0 lines=1 []/10000:1/1/L1 closed=heads=0 lines=1 []/10000:1/1/L1',
            'shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure Z2_1_Em()
    var
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Seed('', false, 1);
        Host.OpenEdit();
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Host.Lines.Action2Ctl.SetValue(Enum::"NB Action2"::Empty);
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action2Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('shown=[| ] mid=heads=0 lines=1 []/10000:1/1/L1 closed=heads=0 lines=1 []/10000:1/1/L1',
            'shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure Z3_1_m()
    var
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Seed('', false, 1);
        Host.OpenEdit();
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.Action3Ctl.Value(Format(Enum::"NB Action3"::Empty));
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('shown=[| ] mid=heads=0 lines=1 []/10000:1/1/L1 closed=heads=0 lines=1 []/10000:1/1/L1',
            'shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure Z3_1_E()
    var
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Seed('', false, 1);
        Host.OpenEdit();
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('shown=[| ] mid=heads=0 lines=1 []/10000:1/1/L1 closed=heads=0 lines=1 []/10000:1/1/L1',
            'shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure Z3_1_Em()
    var
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Seed('', false, 1);
        Host.OpenEdit();
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Host.Lines.Action3Ctl.SetValue(Enum::"NB Action3"::Empty);
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('shown=[| ] mid=heads=0 lines=1 []/10000:1/1/L1 closed=heads=0 lines=1 []/10000:1/1/L1',
            'shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure Z2_2_m()
    var
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Seed('', false, 2);
        Host.OpenEdit();
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.Action2Ctl.Value(Format(Enum::"NB Action2"::Empty));
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action2Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('shown=[| ] mid=heads=0 lines=2 []/10000:1/1/L1 []/20000:1/1/L2 closed=heads=0 lines=2 []/10000:1/1/L1 []/20000:1/1/L2',
            'shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure Z2_2_E()
    var
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Seed('', false, 2);
        Host.OpenEdit();
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action2Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('shown=[| ] mid=heads=0 lines=2 []/10000:1/1/L1 []/20000:1/1/L2 closed=heads=0 lines=2 []/10000:1/1/L1 []/20000:1/1/L2',
            'shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure Z2_2_Em()
    var
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Seed('', false, 2);
        Host.OpenEdit();
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Host.Lines.Action2Ctl.SetValue(Enum::"NB Action2"::Empty);
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action2Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('shown=[| ] mid=heads=0 lines=2 []/10000:1/1/L1 []/20000:1/1/L2 closed=heads=0 lines=2 []/10000:1/1/L1 []/20000:1/1/L2',
            'shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure Z3_2_m()
    var
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Seed('', false, 2);
        Host.OpenEdit();
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.Action3Ctl.Value(Format(Enum::"NB Action3"::Empty));
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('shown=[| ] mid=heads=0 lines=2 []/10000:1/1/L1 []/20000:1/1/L2 closed=heads=0 lines=2 []/10000:1/1/L1 []/20000:1/1/L2',
            'shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure Z3_2_E()
    var
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Seed('', false, 2);
        Host.OpenEdit();
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('shown=[| ] mid=heads=0 lines=2 []/10000:1/1/L1 []/20000:1/1/L2 closed=heads=0 lines=2 []/10000:1/1/L1 []/20000:1/1/L2',
            'shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure Z3_2_Em()
    var
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Seed('', false, 2);
        Host.OpenEdit();
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Host.Lines.Action3Ctl.SetValue(Enum::"NB Action3"::Empty);
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('shown=[| ] mid=heads=0 lines=2 []/10000:1/1/L1 []/20000:1/1/L2 closed=heads=0 lines=2 []/10000:1/1/L1 []/20000:1/1/L2',
            'shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure Z2_10_m()
    var
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Seed('', false, 10);
        Host.OpenEdit();
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.Action2Ctl.Value(Format(Enum::"NB Action2"::Empty));
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action2Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('shown=[| ] mid=heads=0 lines=10 []/10000:1/1/L1 []/20000:1/1/L2 []/30000:1/1/L3 []/40000:1/1/L4 []/50000:1/1/L5 []/60000:1/1/L6 []/70000:1/1/L7 []/80000:1/1/L8 []/90000:1/1/L9 []/100000:1/1/L10 closed=heads=0 lines=10 []/10000:1/1/L1 []/20000:1/1/L2 []/30000:1/1/L3 []/40000:1/1/L4 []/50000:1/1/L5 []/60000:1/1/L6 []/70000:1/1/L7 []/80000:1/1/L8 []/90000:1/1/L9 []/100000:1/1/L10',
            'shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure Z2_10_E()
    var
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Seed('', false, 10);
        Host.OpenEdit();
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action2Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('shown=[| ] mid=heads=0 lines=10 []/10000:1/1/L1 []/20000:1/1/L2 []/30000:1/1/L3 []/40000:1/1/L4 []/50000:1/1/L5 []/60000:1/1/L6 []/70000:1/1/L7 []/80000:1/1/L8 []/90000:1/1/L9 []/100000:1/1/L10 closed=heads=0 lines=10 []/10000:1/1/L1 []/20000:1/1/L2 []/30000:1/1/L3 []/40000:1/1/L4 []/50000:1/1/L5 []/60000:1/1/L6 []/70000:1/1/L7 []/80000:1/1/L8 []/90000:1/1/L9 []/100000:1/1/L10',
            'shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure Z2_10_Em()
    var
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Seed('', false, 10);
        Host.OpenEdit();
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Host.Lines.Action2Ctl.SetValue(Enum::"NB Action2"::Empty);
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action2Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('shown=[| ] mid=heads=0 lines=10 []/10000:1/1/L1 []/20000:1/1/L2 []/30000:1/1/L3 []/40000:1/1/L4 []/50000:1/1/L5 []/60000:1/1/L6 []/70000:1/1/L7 []/80000:1/1/L8 []/90000:1/1/L9 []/100000:1/1/L10 closed=heads=0 lines=10 []/10000:1/1/L1 []/20000:1/1/L2 []/30000:1/1/L3 []/40000:1/1/L4 []/50000:1/1/L5 []/60000:1/1/L6 []/70000:1/1/L7 []/80000:1/1/L8 []/90000:1/1/L9 []/100000:1/1/L10',
            'shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure Z3_10_m()
    var
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Seed('', false, 10);
        Host.OpenEdit();
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.Action3Ctl.Value(Format(Enum::"NB Action3"::Empty));
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('shown=[| ] mid=heads=0 lines=10 []/10000:1/1/L1 []/20000:1/1/L2 []/30000:1/1/L3 []/40000:1/1/L4 []/50000:1/1/L5 []/60000:1/1/L6 []/70000:1/1/L7 []/80000:1/1/L8 []/90000:1/1/L9 []/100000:1/1/L10 closed=heads=0 lines=10 []/10000:1/1/L1 []/20000:1/1/L2 []/30000:1/1/L3 []/40000:1/1/L4 []/50000:1/1/L5 []/60000:1/1/L6 []/70000:1/1/L7 []/80000:1/1/L8 []/90000:1/1/L9 []/100000:1/1/L10',
            'shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure Z3_10_E()
    var
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Seed('', false, 10);
        Host.OpenEdit();
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('shown=[| ] mid=heads=0 lines=10 []/10000:1/1/L1 []/20000:1/1/L2 []/30000:1/1/L3 []/40000:1/1/L4 []/50000:1/1/L5 []/60000:1/1/L6 []/70000:1/1/L7 []/80000:1/1/L8 []/90000:1/1/L9 []/100000:1/1/L10 closed=heads=0 lines=10 []/10000:1/1/L1 []/20000:1/1/L2 []/30000:1/1/L3 []/40000:1/1/L4 []/50000:1/1/L5 []/60000:1/1/L6 []/70000:1/1/L7 []/80000:1/1/L8 []/90000:1/1/L9 []/100000:1/1/L10',
            'shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure Z3_10_Em()
    var
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Seed('', false, 10);
        Host.OpenEdit();
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Host.Lines.Action3Ctl.SetValue(Enum::"NB Action3"::Empty);
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('shown=[| ] mid=heads=0 lines=10 []/10000:1/1/L1 []/20000:1/1/L2 []/30000:1/1/L3 []/40000:1/1/L4 []/50000:1/1/L5 []/60000:1/1/L6 []/70000:1/1/L7 []/80000:1/1/L8 []/90000:1/1/L9 []/100000:1/1/L10 closed=heads=0 lines=10 []/10000:1/1/L1 []/20000:1/1/L2 []/30000:1/1/L3 []/40000:1/1/L4 []/50000:1/1/L5 []/60000:1/1/L6 []/70000:1/1/L7 []/80000:1/1/L8 []/90000:1/1/L9 []/100000:1/1/L10',
            'shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure N2_0_m()
    var
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Seed('H1', false, 0);
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.Action2Ctl.Value(Format(Enum::"NB Action2"::Empty));
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action2Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('shown=[| ] mid=heads=1 [H1] lines=0 closed=heads=1 [H1] lines=0',
            'shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure N2_0_E()
    var
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Seed('H1', false, 0);
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action2Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('shown=[| ] mid=heads=1 [H1] lines=0 closed=heads=1 [H1] lines=0',
            'shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure N2_0_Em()
    var
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Seed('H1', false, 0);
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Host.Lines.Action2Ctl.SetValue(Enum::"NB Action2"::Empty);
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action2Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('shown=[| ] mid=heads=1 [H1] lines=0 closed=heads=1 [H1] lines=0',
            'shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure N3_0_m()
    var
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Seed('H1', false, 0);
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.Action3Ctl.Value(Format(Enum::"NB Action3"::Empty));
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('shown=[| ] mid=heads=1 [H1] lines=0 closed=heads=1 [H1] lines=0',
            'shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure N3_0_E()
    var
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Seed('H1', false, 0);
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('shown=[| ] mid=heads=1 [H1] lines=0 closed=heads=1 [H1] lines=0',
            'shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure N3_0_Em()
    var
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Seed('H1', false, 0);
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Host.Lines.Action3Ctl.SetValue(Enum::"NB Action3"::Empty);
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('shown=[| ] mid=heads=1 [H1] lines=0 closed=heads=1 [H1] lines=0',
            'shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure N2_1_m()
    var
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Seed('H1', false, 1);
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.Action2Ctl.Value(Format(Enum::"NB Action2"::Empty));
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action2Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('shown=[| ] mid=heads=1 [H1] lines=1 [H1]/10000:1/1/L1 closed=heads=1 [H1] lines=1 [H1]/10000:1/1/L1',
            'shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure N2_1_E()
    var
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Seed('H1', false, 1);
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action2Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('shown=[| ] mid=heads=1 [H1] lines=1 [H1]/10000:1/1/L1 closed=heads=1 [H1] lines=1 [H1]/10000:1/1/L1',
            'shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure N2_1_Em()
    var
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Seed('H1', false, 1);
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Host.Lines.Action2Ctl.SetValue(Enum::"NB Action2"::Empty);
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action2Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('shown=[| ] mid=heads=1 [H1] lines=1 [H1]/10000:1/1/L1 closed=heads=1 [H1] lines=1 [H1]/10000:1/1/L1',
            'shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure N3_1_m()
    var
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Seed('H1', false, 1);
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.Action3Ctl.Value(Format(Enum::"NB Action3"::Empty));
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('shown=[| ] mid=heads=1 [H1] lines=1 [H1]/10000:1/1/L1 closed=heads=1 [H1] lines=1 [H1]/10000:1/1/L1',
            'shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure N3_1_E()
    var
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Seed('H1', false, 1);
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('shown=[| ] mid=heads=1 [H1] lines=1 [H1]/10000:1/1/L1 closed=heads=1 [H1] lines=1 [H1]/10000:1/1/L1',
            'shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure N3_1_Em()
    var
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Seed('H1', false, 1);
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Host.Lines.Action3Ctl.SetValue(Enum::"NB Action3"::Empty);
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('shown=[| ] mid=heads=1 [H1] lines=1 [H1]/10000:1/1/L1 closed=heads=1 [H1] lines=1 [H1]/10000:1/1/L1',
            'shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure N2_2_m()
    var
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Seed('H1', false, 2);
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.Action2Ctl.Value(Format(Enum::"NB Action2"::Empty));
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action2Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('shown=[| ] mid=heads=1 [H1] lines=2 [H1]/10000:1/1/L1 [H1]/20000:1/1/L2 closed=heads=1 [H1] lines=2 [H1]/10000:1/1/L1 [H1]/20000:1/1/L2',
            'shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure N2_2_E()
    var
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Seed('H1', false, 2);
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action2Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('shown=[| ] mid=heads=1 [H1] lines=2 [H1]/10000:1/1/L1 [H1]/20000:1/1/L2 closed=heads=1 [H1] lines=2 [H1]/10000:1/1/L1 [H1]/20000:1/1/L2',
            'shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure N2_2_Em()
    var
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Seed('H1', false, 2);
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Host.Lines.Action2Ctl.SetValue(Enum::"NB Action2"::Empty);
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action2Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('shown=[| ] mid=heads=1 [H1] lines=2 [H1]/10000:1/1/L1 [H1]/20000:1/1/L2 closed=heads=1 [H1] lines=2 [H1]/10000:1/1/L1 [H1]/20000:1/1/L2',
            'shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure N3_2_m()
    var
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Seed('H1', false, 2);
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.Action3Ctl.Value(Format(Enum::"NB Action3"::Empty));
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('shown=[| ] mid=heads=1 [H1] lines=2 [H1]/10000:1/1/L1 [H1]/20000:1/1/L2 closed=heads=1 [H1] lines=2 [H1]/10000:1/1/L1 [H1]/20000:1/1/L2',
            'shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure N3_2_E()
    var
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Seed('H1', false, 2);
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('shown=[| ] mid=heads=1 [H1] lines=2 [H1]/10000:1/1/L1 [H1]/20000:1/1/L2 closed=heads=1 [H1] lines=2 [H1]/10000:1/1/L1 [H1]/20000:1/1/L2',
            'shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure N3_2_Em()
    var
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Seed('H1', false, 2);
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Host.Lines.Action3Ctl.SetValue(Enum::"NB Action3"::Empty);
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('shown=[| ] mid=heads=1 [H1] lines=2 [H1]/10000:1/1/L1 [H1]/20000:1/1/L2 closed=heads=1 [H1] lines=2 [H1]/10000:1/1/L1 [H1]/20000:1/1/L2',
            'shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure N2_10_m()
    var
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Seed('H1', false, 10);
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.Action2Ctl.Value(Format(Enum::"NB Action2"::Empty));
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action2Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('shown=[| ] mid=heads=1 [H1] lines=10 [H1]/10000:1/1/L1 [H1]/20000:1/1/L2 [H1]/30000:1/1/L3 [H1]/40000:1/1/L4 [H1]/50000:1/1/L5 [H1]/60000:1/1/L6 [H1]/70000:1/1/L7 [H1]/80000:1/1/L8 [H1]/90000:1/1/L9 [H1]/100000:1/1/L10 closed=heads=1 [H1] lines=10 [H1]/10000:1/1/L1 [H1]/20000:1/1/L2 [H1]/30000:1/1/L3 [H1]/40000:1/1/L4 [H1]/50000:1/1/L5 [H1]/60000:1/1/L6 [H1]/70000:1/1/L7 [H1]/80000:1/1/L8 [H1]/90000:1/1/L9 [H1]/100000:1/1/L10',
            'shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure N2_10_E()
    var
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Seed('H1', false, 10);
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action2Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('shown=[| ] mid=heads=1 [H1] lines=10 [H1]/10000:1/1/L1 [H1]/20000:1/1/L2 [H1]/30000:1/1/L3 [H1]/40000:1/1/L4 [H1]/50000:1/1/L5 [H1]/60000:1/1/L6 [H1]/70000:1/1/L7 [H1]/80000:1/1/L8 [H1]/90000:1/1/L9 [H1]/100000:1/1/L10 closed=heads=1 [H1] lines=10 [H1]/10000:1/1/L1 [H1]/20000:1/1/L2 [H1]/30000:1/1/L3 [H1]/40000:1/1/L4 [H1]/50000:1/1/L5 [H1]/60000:1/1/L6 [H1]/70000:1/1/L7 [H1]/80000:1/1/L8 [H1]/90000:1/1/L9 [H1]/100000:1/1/L10',
            'shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure N2_10_Em()
    var
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Seed('H1', false, 10);
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Host.Lines.Action2Ctl.SetValue(Enum::"NB Action2"::Empty);
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action2Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('shown=[| ] mid=heads=1 [H1] lines=10 [H1]/10000:1/1/L1 [H1]/20000:1/1/L2 [H1]/30000:1/1/L3 [H1]/40000:1/1/L4 [H1]/50000:1/1/L5 [H1]/60000:1/1/L6 [H1]/70000:1/1/L7 [H1]/80000:1/1/L8 [H1]/90000:1/1/L9 [H1]/100000:1/1/L10 closed=heads=1 [H1] lines=10 [H1]/10000:1/1/L1 [H1]/20000:1/1/L2 [H1]/30000:1/1/L3 [H1]/40000:1/1/L4 [H1]/50000:1/1/L5 [H1]/60000:1/1/L6 [H1]/70000:1/1/L7 [H1]/80000:1/1/L8 [H1]/90000:1/1/L9 [H1]/100000:1/1/L10',
            'shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure N3_10_m()
    var
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Seed('H1', false, 10);
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.Action3Ctl.Value(Format(Enum::"NB Action3"::Empty));
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('shown=[| ] mid=heads=1 [H1] lines=10 [H1]/10000:1/1/L1 [H1]/20000:1/1/L2 [H1]/30000:1/1/L3 [H1]/40000:1/1/L4 [H1]/50000:1/1/L5 [H1]/60000:1/1/L6 [H1]/70000:1/1/L7 [H1]/80000:1/1/L8 [H1]/90000:1/1/L9 [H1]/100000:1/1/L10 closed=heads=1 [H1] lines=10 [H1]/10000:1/1/L1 [H1]/20000:1/1/L2 [H1]/30000:1/1/L3 [H1]/40000:1/1/L4 [H1]/50000:1/1/L5 [H1]/60000:1/1/L6 [H1]/70000:1/1/L7 [H1]/80000:1/1/L8 [H1]/90000:1/1/L9 [H1]/100000:1/1/L10',
            'shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure N3_10_E()
    var
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Seed('H1', false, 10);
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('shown=[| ] mid=heads=1 [H1] lines=10 [H1]/10000:1/1/L1 [H1]/20000:1/1/L2 [H1]/30000:1/1/L3 [H1]/40000:1/1/L4 [H1]/50000:1/1/L5 [H1]/60000:1/1/L6 [H1]/70000:1/1/L7 [H1]/80000:1/1/L8 [H1]/90000:1/1/L9 [H1]/100000:1/1/L10 closed=heads=1 [H1] lines=10 [H1]/10000:1/1/L1 [H1]/20000:1/1/L2 [H1]/30000:1/1/L3 [H1]/40000:1/1/L4 [H1]/50000:1/1/L5 [H1]/60000:1/1/L6 [H1]/70000:1/1/L7 [H1]/80000:1/1/L8 [H1]/90000:1/1/L9 [H1]/100000:1/1/L10',
            'shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure N3_10_Em()
    var
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Seed('H1', false, 10);
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Host.Lines.Action3Ctl.SetValue(Enum::"NB Action3"::Empty);
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('shown=[| ] mid=heads=1 [H1] lines=10 [H1]/10000:1/1/L1 [H1]/20000:1/1/L2 [H1]/30000:1/1/L3 [H1]/40000:1/1/L4 [H1]/50000:1/1/L5 [H1]/60000:1/1/L6 [H1]/70000:1/1/L7 [H1]/80000:1/1/L8 [H1]/90000:1/1/L9 [H1]/100000:1/1/L10 closed=heads=1 [H1] lines=10 [H1]/10000:1/1/L1 [H1]/20000:1/1/L2 [H1]/30000:1/1/L3 [H1]/40000:1/1/L4 [H1]/50000:1/1/L5 [H1]/60000:1/1/L6 [H1]/70000:1/1/L7 [H1]/80000:1/1/L8 [H1]/90000:1/1/L9 [H1]/100000:1/1/L10',
            'shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;
}
