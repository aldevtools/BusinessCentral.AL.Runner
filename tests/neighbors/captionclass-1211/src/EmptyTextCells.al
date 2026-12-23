// Review round 3 of al-runner issue 7380: empty and blank texts on the new-row line, earlier writes, and the header keys under
// OpenNew. Each test asserts what a BC 28.5 service tier gave. Names: open mode (N OpenNew with key H1, B blank key, K no
// key write, D OpenEdit, R OpenEdit with one stored line, T with two, G/H the key of a stored head / stored blank head),
// enum members, then the writes: E empty Descr, V empty from a Variant, w Value(''), d/f empty Descr/Descr2, s one space,
// x three spaces, t 'typed', m SetValue(blank member), v Value(Format(blank member)).
codeunit 91308 "NB Empty Cells"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Observe(): Text
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        T: TextBuilder;
    begin
        T.Append(' heads=' + Format(Head.Count()));
        if Head.FindSet() then
            repeat
                T.Append(' [' + Head."No." + ']/' + Head.Descr);
            until Head.Next() = 0;
        T.Append(' lines=' + Format(Line.Count()));
        if Line.FindSet() then
            repeat
                T.Append(' [' + Line."Head No." + ']/' + Format(Line."Line No.") + ':' + Format(Line.Action3, 0, 9) + '/' + Format(Line.Action2, 0, 9) + '/[' + Line.Descr + ']/[' + Line.Descr2 + ']');
            until Line.Next() = 0;
        exit(T.ToText());
    end;

    local procedure Expect(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected %1, got %2', Expected, Actual);
    end;

    [Test]
    procedure N2_EE()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Host.Lines.DescrCtl.SetValue('');
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action2Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('OBS shown=[| ] mid= heads=1 [H1]/ lines=0 closed= heads=1 [H1]/ lines=0',
            'OBS shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure N2_EEm()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Host.Lines.DescrCtl.SetValue('');
        Host.Lines.Action2Ctl.SetValue(Enum::"NB Action2"::Empty);
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action2Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('OBS shown=[| ] mid= heads=1 [H1]/ lines=0 closed= heads=1 [H1]/ lines=0',
            'OBS shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure N2_mE()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.Action2Ctl.SetValue(Enum::"NB Action2"::Empty);
        Host.Lines.DescrCtl.SetValue('');
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action2Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('OBS shown=[| ] mid= heads=1 [H1]/ lines=0 closed= heads=1 [H1]/ lines=0',
            'OBS shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure N2_EEEm()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Host.Lines.DescrCtl.SetValue('');
        Host.Lines.DescrCtl.SetValue('');
        Host.Lines.Action2Ctl.SetValue(Enum::"NB Action2"::Empty);
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action2Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('OBS shown=[| ] mid= heads=1 [H1]/ lines=0 closed= heads=1 [H1]/ lines=0',
            'OBS shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure N2_df()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Host.Lines.Descr2Ctl.SetValue('');
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action2Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('OBS shown=[| ] mid= heads=1 [H1]/ lines=0 closed= heads=1 [H1]/ lines=0',
            'OBS shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure N2_dfm()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Host.Lines.Descr2Ctl.SetValue('');
        Host.Lines.Action2Ctl.SetValue(Enum::"NB Action2"::Empty);
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action2Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('OBS shown=[| ] mid= heads=1 [H1]/ lines=0 closed= heads=1 [H1]/ lines=0',
            'OBS shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure N2_s()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue(' ');
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action2Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('OBS shown=[ | ] mid= heads=1 [H1]/ lines=0 closed= heads=1 [H1]/ lines=1 [H1]/10000:0/0/[ ]/[]',
            'OBS shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure N2_sm()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue(' ');
        Host.Lines.Action2Ctl.SetValue(Enum::"NB Action2"::Empty);
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action2Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('OBS shown=[ | ] mid= heads=1 [H1]/ lines=0 closed= heads=1 [H1]/ lines=1 [H1]/10000:0/0/[ ]/[]',
            'OBS shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure N2_sv()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue(' ');
        Host.Lines.Action2Ctl.Value(Format(Enum::"NB Action2"::Empty));
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action2Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('OBS shown=[ | ] mid= heads=1 [H1]/ lines=0 closed= heads=1 [H1]/ lines=1 [H1]/10000:0/0/[ ]/[]',
            'OBS shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure N2_x()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('   ');
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action2Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('OBS shown=[   | ] mid= heads=1 [H1]/ lines=0 closed= heads=1 [H1]/ lines=1 [H1]/10000:0/0/[   ]/[]',
            'OBS shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure N2_sEm()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue(' ');
        Host.Lines.DescrCtl.SetValue('');
        Host.Lines.Action2Ctl.SetValue(Enum::"NB Action2"::Empty);
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action2Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('OBS shown=[| ] mid= heads=1 [H1]/ lines=0 closed= heads=1 [H1]/ lines=1 [H1]/10000:0/0/[]/[]',
            'OBS shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure N2_Esm()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Host.Lines.DescrCtl.SetValue(' ');
        Host.Lines.Action2Ctl.SetValue(Enum::"NB Action2"::Empty);
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action2Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('OBS shown=[ | ] mid= heads=1 [H1]/ lines=0 closed= heads=1 [H1]/ lines=1 [H1]/10000:0/0/[ ]/[]',
            'OBS shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure N2_tEm()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('typed');
        Host.Lines.DescrCtl.SetValue('');
        Host.Lines.Action2Ctl.SetValue(Enum::"NB Action2"::Empty);
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action2Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('OBS shown=[| ] mid= heads=1 [H1]/ lines=0 closed= heads=1 [H1]/ lines=1 [H1]/10000:0/0/[]/[]',
            'OBS shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure N3_EE()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Host.Lines.DescrCtl.SetValue('');
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('OBS shown=[| ] mid= heads=1 [H1]/ lines=0 closed= heads=1 [H1]/ lines=0',
            'OBS shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure N3_EEm()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Host.Lines.DescrCtl.SetValue('');
        Host.Lines.Action3Ctl.SetValue(Enum::"NB Action3"::Empty);
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('OBS shown=[| ] mid= heads=1 [H1]/ lines=0 closed= heads=1 [H1]/ lines=0',
            'OBS shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure N3_mE()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.Action3Ctl.SetValue(Enum::"NB Action3"::Empty);
        Host.Lines.DescrCtl.SetValue('');
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('OBS shown=[| ] mid= heads=1 [H1]/ lines=0 closed= heads=1 [H1]/ lines=0',
            'OBS shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure N3_EEEm()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Host.Lines.DescrCtl.SetValue('');
        Host.Lines.DescrCtl.SetValue('');
        Host.Lines.Action3Ctl.SetValue(Enum::"NB Action3"::Empty);
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('OBS shown=[| ] mid= heads=1 [H1]/ lines=0 closed= heads=1 [H1]/ lines=0',
            'OBS shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure N3_df()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Host.Lines.Descr2Ctl.SetValue('');
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('OBS shown=[| ] mid= heads=1 [H1]/ lines=0 closed= heads=1 [H1]/ lines=0',
            'OBS shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure N3_dfm()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Host.Lines.Descr2Ctl.SetValue('');
        Host.Lines.Action3Ctl.SetValue(Enum::"NB Action3"::Empty);
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('OBS shown=[| ] mid= heads=1 [H1]/ lines=0 closed= heads=1 [H1]/ lines=0',
            'OBS shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure N3_s()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue(' ');
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('OBS shown=[ | ] mid= heads=1 [H1]/ lines=0 closed= heads=1 [H1]/ lines=1 [H1]/10000:0/0/[ ]/[]',
            'OBS shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure N3_sm()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue(' ');
        Host.Lines.Action3Ctl.SetValue(Enum::"NB Action3"::Empty);
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('OBS shown=[ | ] mid= heads=1 [H1]/ lines=0 closed= heads=1 [H1]/ lines=1 [H1]/10000:0/0/[ ]/[]',
            'OBS shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure N3_sv()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue(' ');
        Host.Lines.Action3Ctl.Value(Format(Enum::"NB Action3"::Empty));
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('OBS shown=[ | ] mid= heads=1 [H1]/ lines=0 closed= heads=1 [H1]/ lines=1 [H1]/10000:0/0/[ ]/[]',
            'OBS shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure N3_x()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('   ');
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('OBS shown=[   | ] mid= heads=1 [H1]/ lines=0 closed= heads=1 [H1]/ lines=1 [H1]/10000:0/0/[   ]/[]',
            'OBS shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure N3_sEm()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue(' ');
        Host.Lines.DescrCtl.SetValue('');
        Host.Lines.Action3Ctl.SetValue(Enum::"NB Action3"::Empty);
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('OBS shown=[| ] mid= heads=1 [H1]/ lines=0 closed= heads=1 [H1]/ lines=1 [H1]/10000:0/0/[]/[]',
            'OBS shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure N3_Esm()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Host.Lines.DescrCtl.SetValue(' ');
        Host.Lines.Action3Ctl.SetValue(Enum::"NB Action3"::Empty);
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('OBS shown=[ | ] mid= heads=1 [H1]/ lines=0 closed= heads=1 [H1]/ lines=1 [H1]/10000:0/0/[ ]/[]',
            'OBS shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure N3_tEm()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('typed');
        Host.Lines.DescrCtl.SetValue('');
        Host.Lines.Action3Ctl.SetValue(Enum::"NB Action3"::Empty);
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('OBS shown=[| ] mid= heads=1 [H1]/ lines=0 closed= heads=1 [H1]/ lines=1 [H1]/10000:0/0/[]/[]',
            'OBS shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure N3_E()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('OBS shown=[| ] mid= heads=1 [H1]/ lines=0 closed= heads=1 [H1]/ lines=0',
            'OBS shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure N3_Em()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Host.Lines.Action3Ctl.SetValue(Enum::"NB Action3"::Empty);
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('OBS shown=[| ] mid= heads=1 [H1]/ lines=0 closed= heads=1 [H1]/ lines=0',
            'OBS shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure N3_V()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
        Empty: Variant;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Empty := '';
        Host.Lines.DescrCtl.SetValue(Empty);
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('OBS shown=[| ] mid= heads=1 [H1]/ lines=0 closed= heads=1 [H1]/ lines=0',
            'OBS shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure N3_Vm()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
        Empty: Variant;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Empty := '';
        Host.Lines.DescrCtl.SetValue(Empty);
        Host.Lines.Action3Ctl.SetValue(Enum::"NB Action3"::Empty);
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('OBS shown=[| ] mid= heads=1 [H1]/ lines=0 closed= heads=1 [H1]/ lines=0',
            'OBS shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure N3_w()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.Value('');
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('OBS shown=[| ] mid= heads=1 [H1]/ lines=0 closed= heads=1 [H1]/ lines=0',
            'OBS shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure N3_wm()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.Value('');
        Host.Lines.Action3Ctl.SetValue(Enum::"NB Action3"::Empty);
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('OBS shown=[| ] mid= heads=1 [H1]/ lines=0 closed= heads=1 [H1]/ lines=0',
            'OBS shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure D3_EE()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Head."No." := 'H1';
        Head.Insert();
        Host.OpenEdit();
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Host.Lines.DescrCtl.SetValue('');
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('OBS shown=[| ] mid= heads=1 [H1]/ lines=0 closed= heads=1 [H1]/ lines=0',
            'OBS shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure D3_mE()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Head."No." := 'H1';
        Head.Insert();
        Host.OpenEdit();
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.Action3Ctl.SetValue(Enum::"NB Action3"::Empty);
        Host.Lines.DescrCtl.SetValue('');
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('OBS shown=[| ] mid= heads=1 [H1]/ lines=0 closed= heads=1 [H1]/ lines=0',
            'OBS shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure D3_Em()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Head."No." := 'H1';
        Head.Insert();
        Host.OpenEdit();
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Host.Lines.Action3Ctl.SetValue(Enum::"NB Action3"::Empty);
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('OBS shown=[| ] mid= heads=1 [H1]/ lines=0 closed= heads=1 [H1]/ lines=0',
            'OBS shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure D3_EEm()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Head."No." := 'H1';
        Head.Insert();
        Host.OpenEdit();
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Host.Lines.DescrCtl.SetValue('');
        Host.Lines.Action3Ctl.SetValue(Enum::"NB Action3"::Empty);
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('OBS shown=[| ] mid= heads=1 [H1]/ lines=0 closed= heads=1 [H1]/ lines=0',
            'OBS shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure D3_Vm()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
        Empty: Variant;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Head."No." := 'H1';
        Head.Insert();
        Host.OpenEdit();
        Host.Lines.Last();
        Host.Lines.Next();
        Empty := '';
        Host.Lines.DescrCtl.SetValue(Empty);
        Host.Lines.Action3Ctl.SetValue(Enum::"NB Action3"::Empty);
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('OBS shown=[| ] mid= heads=1 [H1]/ lines=0 closed= heads=1 [H1]/ lines=0',
            'OBS shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure D3_w()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Head."No." := 'H1';
        Head.Insert();
        Host.OpenEdit();
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.Value('');
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('OBS shown=[| ] mid= heads=1 [H1]/ lines=0 closed= heads=1 [H1]/ lines=0',
            'OBS shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure D3_s()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Head."No." := 'H1';
        Head.Insert();
        Host.OpenEdit();
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue(' ');
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('OBS shown=[ | ] mid= heads=1 [H1]/ lines=0 closed= heads=1 [H1]/ lines=1 [H1]/10000:0/0/[ ]/[]',
            'OBS shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure D3_sm()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Head."No." := 'H1';
        Head.Insert();
        Host.OpenEdit();
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue(' ');
        Host.Lines.Action3Ctl.SetValue(Enum::"NB Action3"::Empty);
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('OBS shown=[ | ] mid= heads=1 [H1]/ lines=0 closed= heads=1 [H1]/ lines=1 [H1]/10000:0/0/[ ]/[]',
            'OBS shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure D3_df()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Head."No." := 'H1';
        Head.Insert();
        Host.OpenEdit();
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Host.Lines.Descr2Ctl.SetValue('');
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('OBS shown=[| ] mid= heads=1 [H1]/ lines=0 closed= heads=1 [H1]/ lines=0',
            'OBS shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure R3_E()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Head."No." := 'H1';
        Head.Insert();
        Line."Head No." := 'H1';
        Line."Line No." := 10000;
        Line.Descr := 'one';
        Line.Insert();
        Host.OpenEdit();
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('OBS shown=[| ] mid= heads=1 [H1]/ lines=1 [H1]/10000:0/0/[one]/[] closed= heads=1 [H1]/ lines=1 [H1]/10000:0/0/[one]/[]',
            'OBS shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure R3_Em()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Head."No." := 'H1';
        Head.Insert();
        Line."Head No." := 'H1';
        Line."Line No." := 10000;
        Line.Descr := 'one';
        Line.Insert();
        Host.OpenEdit();
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Host.Lines.Action3Ctl.SetValue(Enum::"NB Action3"::Empty);
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('OBS shown=[| ] mid= heads=1 [H1]/ lines=1 [H1]/10000:0/0/[one]/[] closed= heads=1 [H1]/ lines=1 [H1]/10000:0/0/[one]/[]',
            'OBS shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure R3_mE()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Head."No." := 'H1';
        Head.Insert();
        Line."Head No." := 'H1';
        Line."Line No." := 10000;
        Line.Descr := 'one';
        Line.Insert();
        Host.OpenEdit();
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.Action3Ctl.SetValue(Enum::"NB Action3"::Empty);
        Host.Lines.DescrCtl.SetValue('');
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('OBS shown=[| ] mid= heads=1 [H1]/ lines=1 [H1]/10000:0/0/[one]/[] closed= heads=1 [H1]/ lines=1 [H1]/10000:0/0/[one]/[]',
            'OBS shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure R3_s()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Head."No." := 'H1';
        Head.Insert();
        Line."Head No." := 'H1';
        Line."Line No." := 10000;
        Line.Descr := 'one';
        Line.Insert();
        Host.OpenEdit();
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue(' ');
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('OBS shown=[ | ] mid= heads=1 [H1]/ lines=1 [H1]/10000:0/0/[one]/[] closed= heads=1 [H1]/ lines=2 [H1]/10000:0/0/[one]/[] [H1]/20000:0/0/[ ]/[]',
            'OBS shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure B3_EE()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Host.OpenNew();
        Host.NoCtl.SetValue('');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Host.Lines.DescrCtl.SetValue('');
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('OBS shown=[| ] mid= heads=1 []/ lines=0 closed= heads=1 []/ lines=0',
            'OBS shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure B3_s()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Host.OpenNew();
        Host.NoCtl.SetValue('');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue(' ');
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('OBS shown=[ | ] mid= heads=1 []/ lines=0 closed= heads=1 []/ lines=1 []/10000:0/0/[ ]/[]',
            'OBS shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure B3_sm()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Host.OpenNew();
        Host.NoCtl.SetValue('');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue(' ');
        Host.Lines.Action3Ctl.SetValue(Enum::"NB Action3"::Empty);
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('OBS shown=[ | ] mid= heads=1 []/ lines=0 closed= heads=1 []/ lines=1 []/10000:0/0/[ ]/[]',
            'OBS shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure K3_E()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Host.OpenNew();
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('OBS shown=[| ] mid= heads=1 []/ lines=0 closed= heads=1 []/ lines=0',
            'OBS shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure K3_Em()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Host.OpenNew();
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Host.Lines.Action3Ctl.SetValue(Enum::"NB Action3"::Empty);
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('OBS shown=[| ] mid= heads=1 []/ lines=0 closed= heads=1 []/ lines=0',
            'OBS shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure K3_s()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Host.OpenNew();
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue(' ');
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('OBS shown=[ | ] mid= heads=1 []/ lines=0 closed= heads=1 []/ lines=1 []/10000:0/0/[ ]/[]',
            'OBS shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure G3_none()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Head."No." := 'H1';
        Head.Insert();
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('OBS shown=[|] mid= heads=1 [H1]/ lines=0 closed= heads=1 [H1]/ lines=0',
            'OBS shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure H3_none()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Head."No." := '';
        Head.Insert();
        Host.OpenNew();
        Host.NoCtl.SetValue('');
        Host.Lines.Last();
        Host.Lines.Next();
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('OBS shown=[|] mid= heads=1 []/ lines=0 closed= heads=1 []/ lines=0',
            'OBS shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure G3_m()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Head."No." := 'H1';
        Head.Insert();
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        asserterror Host.Lines.Action3Ctl.SetValue(Enum::"NB Action3"::Empty);
        Expect('The row does not exist on the TestPage.', GetLastErrorText());
    end;

    [Test]
    procedure H3_m()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Head."No." := '';
        Head.Insert();
        Host.OpenNew();
        Host.NoCtl.SetValue('');
        Host.Lines.Last();
        Host.Lines.Next();
        asserterror Host.Lines.Action3Ctl.SetValue(Enum::"NB Action3"::Empty);
        Expect('The row does not exist on the TestPage.', GetLastErrorText());
    end;

    [Test]
    procedure H2_m()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Head."No." := '';
        Head.Insert();
        Host.OpenNew();
        Host.NoCtl.SetValue('');
        Host.Lines.Last();
        Host.Lines.Next();
        asserterror Host.Lines.Action2Ctl.SetValue(Enum::"NB Action2"::Empty);
        Expect('The row does not exist on the TestPage.', GetLastErrorText());
    end;

    [Test]
    procedure H3_key()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Head."No." := '';
        Head.Insert();
        Host.OpenNew();
        Host.NoCtl.SetValue('');
        Expect('OBS key write passed  heads=1 []/ lines=0', 'OBS key write passed ' + Observe());
    end;

    [Test]
    procedure T3_E()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Head."No." := 'H1';
        Head.Insert();
        Line."Head No." := 'H1';
        Line."Line No." := 10000;
        Line.Descr := 'one';
        Line.Insert();
        Line."Line No." := 20000;
        Line.Descr := 'two';
        Line.Insert();
        Host.OpenEdit();
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('OBS shown=[| ] mid= heads=1 [H1]/ lines=2 [H1]/10000:0/0/[one]/[] [H1]/20000:0/0/[two]/[] closed= heads=1 [H1]/ lines=2 [H1]/10000:0/0/[one]/[] [H1]/20000:0/0/[two]/[]',
            'OBS shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure T3_Em()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Shown: Text;
        Mid: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Head."No." := 'H1';
        Head.Insert();
        Line."Head No." := 'H1';
        Line."Line No." := 10000;
        Line.Descr := 'one';
        Line.Insert();
        Line."Line No." := 20000;
        Line.Descr := 'two';
        Line.Insert();
        Host.OpenEdit();
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Host.Lines.Action3Ctl.SetValue(Enum::"NB Action3"::Empty);
        Shown := Host.Lines.DescrCtl.Value() + '|' + Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('OBS shown=[| ] mid= heads=1 [H1]/ lines=2 [H1]/10000:0/0/[one]/[] [H1]/20000:0/0/[two]/[] closed= heads=1 [H1]/ lines=2 [H1]/10000:0/0/[one]/[] [H1]/20000:0/0/[two]/[]',
            'OBS shown=[' + Shown + '] mid=' + Mid + ' closed=' + Observe());
    end;
}
