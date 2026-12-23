// Every cell of the review round 2 matrix (al-runner issue 7380), each with what a BC 28.5 service tier gave: the key typed
// under OpenNew (not blank, blank, the key of a stored head), the Descr line value (none, text, blank), both enum
// sizes, and the input (V: Value(Format(blank)), S: SetValue(blank member), N: no enum input).
codeunit 91307 "NB Enum Cells"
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
    procedure E3_BlankKey_V()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Before: Text;
        Mid: Text;
        After: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Host.OpenNew();
        Host.NoCtl.SetValue('');
        Host.Lines.Last();
        Host.Lines.Next();
        Before := Host.Lines.Action3Ctl.Value();
        Host.Lines.Action3Ctl.Value(Format(Enum::"NB Action3"::Empty));
        After := Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('before=[ ] after=[ ] mid= heads=1 []/ lines=0 closed= heads=1 []/ lines=0',
            'before=[' + Before + '] after=[' + After + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure E3_BlankKey_S()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Before: Text;
        Mid: Text;
        After: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Host.OpenNew();
        Host.NoCtl.SetValue('');
        Host.Lines.Last();
        Host.Lines.Next();
        Before := Host.Lines.Action3Ctl.Value();
        Host.Lines.Action3Ctl.SetValue(Enum::"NB Action3"::Empty);
        After := Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('before=[ ] after=[ ] mid= heads=1 []/ lines=0 closed= heads=1 []/ lines=0',
            'before=[' + Before + '] after=[' + After + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure E3_BlankKey_N()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Before: Text;
        Mid: Text;
        After: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Host.OpenNew();
        Host.NoCtl.SetValue('');
        Host.Lines.Last();
        Host.Lines.Next();
        Before := Host.Lines.Action3Ctl.Value();
        After := Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('before=[ ] after=[ ] mid= heads=1 []/ lines=0 closed= heads=1 []/ lines=0',
            'before=[' + Before + '] after=[' + After + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure E3_BlankKeyD_V()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Before: Text;
        Mid: Text;
        After: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Host.OpenNew();
        Host.NoCtl.SetValue('');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('typed');
        Before := Host.Lines.Action3Ctl.Value();
        Host.Lines.Action3Ctl.Value(Format(Enum::"NB Action3"::Empty));
        After := Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('before=[ ] after=[ ] mid= heads=1 []/ lines=0 closed= heads=1 []/ lines=1 []/10000:0/0/typed',
            'before=[' + Before + '] after=[' + After + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure E3_BlankKeyD_S()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Before: Text;
        Mid: Text;
        After: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Host.OpenNew();
        Host.NoCtl.SetValue('');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('typed');
        Before := Host.Lines.Action3Ctl.Value();
        Host.Lines.Action3Ctl.SetValue(Enum::"NB Action3"::Empty);
        After := Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('before=[ ] after=[ ] mid= heads=1 []/ lines=0 closed= heads=1 []/ lines=1 []/10000:0/0/typed',
            'before=[' + Before + '] after=[' + After + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure E3_BlankKeyD_N()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Before: Text;
        Mid: Text;
        After: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Host.OpenNew();
        Host.NoCtl.SetValue('');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('typed');
        Before := Host.Lines.Action3Ctl.Value();
        After := Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('before=[ ] after=[ ] mid= heads=1 []/ lines=0 closed= heads=1 []/ lines=1 []/10000:0/0/typed',
            'before=[' + Before + '] after=[' + After + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure E3_DupKey_V()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Before: Text;
        Mid: Text;
        After: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Head."No." := 'H1';
        Head.Insert();
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Before := Host.Lines.Action3Ctl.Value();
        asserterror Host.Lines.Action3Ctl.Value(Format(Enum::"NB Action3"::Empty));
        Expect('The row does not exist on the TestPage.', GetLastErrorText());
    end;

    [Test]
    procedure E3_DupKey_S()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Before: Text;
        Mid: Text;
        After: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Head."No." := 'H1';
        Head.Insert();
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Before := Host.Lines.Action3Ctl.Value();
        asserterror Host.Lines.Action3Ctl.SetValue(Enum::"NB Action3"::Empty);
        Expect('The row does not exist on the TestPage.', GetLastErrorText());
    end;

    [Test]
    procedure E3_DupKey_N()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Before: Text;
        Mid: Text;
        After: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Head."No." := 'H1';
        Head.Insert();
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Before := Host.Lines.Action3Ctl.Value();
        After := Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('before=[] after=[] mid= heads=1 [H1]/ lines=0 closed= heads=1 [H1]/ lines=0',
            'before=[' + Before + '] after=[' + After + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure E3_DupKeyD_V()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Before: Text;
        Mid: Text;
        After: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Head."No." := 'H1';
        Head.Insert();
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        asserterror Host.Lines.DescrCtl.SetValue('typed');
        Expect('The row does not exist on the TestPage.', GetLastErrorText());
    end;

    [Test]
    procedure E3_DupKeyD_S()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Before: Text;
        Mid: Text;
        After: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Head."No." := 'H1';
        Head.Insert();
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        asserterror Host.Lines.DescrCtl.SetValue('typed');
        Expect('The row does not exist on the TestPage.', GetLastErrorText());
    end;

    [Test]
    procedure E3_DupKeyD_N()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Before: Text;
        Mid: Text;
        After: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Head."No." := 'H1';
        Head.Insert();
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        asserterror Host.Lines.DescrCtl.SetValue('typed');
        Expect('The row does not exist on the TestPage.', GetLastErrorText());
    end;

    [Test]
    procedure E3_BlankDescr_V()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Before: Text;
        Mid: Text;
        After: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Before := Host.Lines.Action3Ctl.Value();
        Host.Lines.Action3Ctl.Value(Format(Enum::"NB Action3"::Empty));
        After := Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('before=[ ] after=[ ] mid= heads=1 [H1]/ lines=0 closed= heads=1 [H1]/ lines=0',
            'before=[' + Before + '] after=[' + After + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure E3_BlankDescr_S()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Before: Text;
        Mid: Text;
        After: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Before := Host.Lines.Action3Ctl.Value();
        Host.Lines.Action3Ctl.SetValue(Enum::"NB Action3"::Empty);
        After := Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('before=[ ] after=[ ] mid= heads=1 [H1]/ lines=0 closed= heads=1 [H1]/ lines=0',
            'before=[' + Before + '] after=[' + After + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure E3_BlankDescr_N()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Before: Text;
        Mid: Text;
        After: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Before := Host.Lines.Action3Ctl.Value();
        After := Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('before=[ ] after=[ ] mid= heads=1 [H1]/ lines=0 closed= heads=1 [H1]/ lines=0',
            'before=[' + Before + '] after=[' + After + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure E3_BlankKeyBlankDescr_V()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Before: Text;
        Mid: Text;
        After: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Host.OpenNew();
        Host.NoCtl.SetValue('');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Before := Host.Lines.Action3Ctl.Value();
        Host.Lines.Action3Ctl.Value(Format(Enum::"NB Action3"::Empty));
        After := Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('before=[ ] after=[ ] mid= heads=1 []/ lines=0 closed= heads=1 []/ lines=0',
            'before=[' + Before + '] after=[' + After + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure E3_BlankKeyBlankDescr_S()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Before: Text;
        Mid: Text;
        After: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Host.OpenNew();
        Host.NoCtl.SetValue('');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Before := Host.Lines.Action3Ctl.Value();
        Host.Lines.Action3Ctl.SetValue(Enum::"NB Action3"::Empty);
        After := Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('before=[ ] after=[ ] mid= heads=1 []/ lines=0 closed= heads=1 []/ lines=0',
            'before=[' + Before + '] after=[' + After + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure E3_BlankKeyBlankDescr_N()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Before: Text;
        Mid: Text;
        After: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Host.OpenNew();
        Host.NoCtl.SetValue('');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Before := Host.Lines.Action3Ctl.Value();
        After := Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('before=[ ] after=[ ] mid= heads=1 []/ lines=0 closed= heads=1 []/ lines=0',
            'before=[' + Before + '] after=[' + After + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure E3_Typed_V()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Before: Text;
        Mid: Text;
        After: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Before := Host.Lines.Action3Ctl.Value();
        Host.Lines.Action3Ctl.Value(Format(Enum::"NB Action3"::Empty));
        After := Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('before=[ ] after=[ ] mid= heads=1 [H1]/ lines=0 closed= heads=1 [H1]/ lines=0',
            'before=[' + Before + '] after=[' + After + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure E3_Typed_S()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Before: Text;
        Mid: Text;
        After: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Before := Host.Lines.Action3Ctl.Value();
        Host.Lines.Action3Ctl.SetValue(Enum::"NB Action3"::Empty);
        After := Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('before=[ ] after=[ ] mid= heads=1 [H1]/ lines=0 closed= heads=1 [H1]/ lines=0',
            'before=[' + Before + '] after=[' + After + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure E3_Typed_N()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Before: Text;
        Mid: Text;
        After: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Before := Host.Lines.Action3Ctl.Value();
        After := Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('before=[ ] after=[ ] mid= heads=1 [H1]/ lines=0 closed= heads=1 [H1]/ lines=0',
            'before=[' + Before + '] after=[' + After + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure E3_TypedD_V()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Before: Text;
        Mid: Text;
        After: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('typed');
        Before := Host.Lines.Action3Ctl.Value();
        Host.Lines.Action3Ctl.Value(Format(Enum::"NB Action3"::Empty));
        After := Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('before=[ ] after=[ ] mid= heads=1 [H1]/ lines=0 closed= heads=1 [H1]/ lines=1 [H1]/10000:0/0/typed',
            'before=[' + Before + '] after=[' + After + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure E3_TypedD_S()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Before: Text;
        Mid: Text;
        After: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('typed');
        Before := Host.Lines.Action3Ctl.Value();
        Host.Lines.Action3Ctl.SetValue(Enum::"NB Action3"::Empty);
        After := Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('before=[ ] after=[ ] mid= heads=1 [H1]/ lines=0 closed= heads=1 [H1]/ lines=1 [H1]/10000:0/0/typed',
            'before=[' + Before + '] after=[' + After + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure E3_TypedD_N()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Before: Text;
        Mid: Text;
        After: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('typed');
        Before := Host.Lines.Action3Ctl.Value();
        After := Host.Lines.Action3Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('before=[ ] after=[ ] mid= heads=1 [H1]/ lines=0 closed= heads=1 [H1]/ lines=1 [H1]/10000:0/0/typed',
            'before=[' + Before + '] after=[' + After + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure E2_BlankKey_V()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Before: Text;
        Mid: Text;
        After: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Host.OpenNew();
        Host.NoCtl.SetValue('');
        Host.Lines.Last();
        Host.Lines.Next();
        Before := Host.Lines.Action2Ctl.Value();
        Host.Lines.Action2Ctl.Value(Format(Enum::"NB Action2"::Empty));
        After := Host.Lines.Action2Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('before=[ ] after=[ ] mid= heads=1 []/ lines=0 closed= heads=1 []/ lines=0',
            'before=[' + Before + '] after=[' + After + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure E2_BlankKey_S()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Before: Text;
        Mid: Text;
        After: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Host.OpenNew();
        Host.NoCtl.SetValue('');
        Host.Lines.Last();
        Host.Lines.Next();
        Before := Host.Lines.Action2Ctl.Value();
        Host.Lines.Action2Ctl.SetValue(Enum::"NB Action2"::Empty);
        After := Host.Lines.Action2Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('before=[ ] after=[ ] mid= heads=1 []/ lines=0 closed= heads=1 []/ lines=0',
            'before=[' + Before + '] after=[' + After + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure E2_BlankKey_N()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Before: Text;
        Mid: Text;
        After: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Host.OpenNew();
        Host.NoCtl.SetValue('');
        Host.Lines.Last();
        Host.Lines.Next();
        Before := Host.Lines.Action2Ctl.Value();
        After := Host.Lines.Action2Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('before=[ ] after=[ ] mid= heads=1 []/ lines=0 closed= heads=1 []/ lines=0',
            'before=[' + Before + '] after=[' + After + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure E2_BlankKeyD_V()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Before: Text;
        Mid: Text;
        After: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Host.OpenNew();
        Host.NoCtl.SetValue('');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('typed');
        Before := Host.Lines.Action2Ctl.Value();
        Host.Lines.Action2Ctl.Value(Format(Enum::"NB Action2"::Empty));
        After := Host.Lines.Action2Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('before=[ ] after=[ ] mid= heads=1 []/ lines=0 closed= heads=1 []/ lines=1 []/10000:0/0/typed',
            'before=[' + Before + '] after=[' + After + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure E2_BlankKeyD_S()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Before: Text;
        Mid: Text;
        After: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Host.OpenNew();
        Host.NoCtl.SetValue('');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('typed');
        Before := Host.Lines.Action2Ctl.Value();
        Host.Lines.Action2Ctl.SetValue(Enum::"NB Action2"::Empty);
        After := Host.Lines.Action2Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('before=[ ] after=[ ] mid= heads=1 []/ lines=0 closed= heads=1 []/ lines=1 []/10000:0/0/typed',
            'before=[' + Before + '] after=[' + After + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure E2_BlankKeyD_N()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Before: Text;
        Mid: Text;
        After: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Host.OpenNew();
        Host.NoCtl.SetValue('');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('typed');
        Before := Host.Lines.Action2Ctl.Value();
        After := Host.Lines.Action2Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('before=[ ] after=[ ] mid= heads=1 []/ lines=0 closed= heads=1 []/ lines=1 []/10000:0/0/typed',
            'before=[' + Before + '] after=[' + After + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure E2_DupKey_V()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Before: Text;
        Mid: Text;
        After: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Head."No." := 'H1';
        Head.Insert();
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Before := Host.Lines.Action2Ctl.Value();
        asserterror Host.Lines.Action2Ctl.Value(Format(Enum::"NB Action2"::Empty));
        Expect('The row does not exist on the TestPage.', GetLastErrorText());
    end;

    [Test]
    procedure E2_DupKey_S()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Before: Text;
        Mid: Text;
        After: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Head."No." := 'H1';
        Head.Insert();
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Before := Host.Lines.Action2Ctl.Value();
        asserterror Host.Lines.Action2Ctl.SetValue(Enum::"NB Action2"::Empty);
        Expect('The row does not exist on the TestPage.', GetLastErrorText());
    end;

    [Test]
    procedure E2_DupKey_N()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Before: Text;
        Mid: Text;
        After: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Head."No." := 'H1';
        Head.Insert();
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Before := Host.Lines.Action2Ctl.Value();
        After := Host.Lines.Action2Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('before=[] after=[] mid= heads=1 [H1]/ lines=0 closed= heads=1 [H1]/ lines=0',
            'before=[' + Before + '] after=[' + After + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure E2_DupKeyD_V()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Before: Text;
        Mid: Text;
        After: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Head."No." := 'H1';
        Head.Insert();
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        asserterror Host.Lines.DescrCtl.SetValue('typed');
        Expect('The row does not exist on the TestPage.', GetLastErrorText());
    end;

    [Test]
    procedure E2_DupKeyD_S()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Before: Text;
        Mid: Text;
        After: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Head."No." := 'H1';
        Head.Insert();
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        asserterror Host.Lines.DescrCtl.SetValue('typed');
        Expect('The row does not exist on the TestPage.', GetLastErrorText());
    end;

    [Test]
    procedure E2_DupKeyD_N()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Before: Text;
        Mid: Text;
        After: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Head."No." := 'H1';
        Head.Insert();
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        asserterror Host.Lines.DescrCtl.SetValue('typed');
        Expect('The row does not exist on the TestPage.', GetLastErrorText());
    end;

    [Test]
    procedure E2_BlankDescr_V()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Before: Text;
        Mid: Text;
        After: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Before := Host.Lines.Action2Ctl.Value();
        Host.Lines.Action2Ctl.Value(Format(Enum::"NB Action2"::Empty));
        After := Host.Lines.Action2Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('before=[ ] after=[ ] mid= heads=1 [H1]/ lines=0 closed= heads=1 [H1]/ lines=0',
            'before=[' + Before + '] after=[' + After + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure E2_BlankDescr_S()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Before: Text;
        Mid: Text;
        After: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Before := Host.Lines.Action2Ctl.Value();
        Host.Lines.Action2Ctl.SetValue(Enum::"NB Action2"::Empty);
        After := Host.Lines.Action2Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('before=[ ] after=[ ] mid= heads=1 [H1]/ lines=0 closed= heads=1 [H1]/ lines=0',
            'before=[' + Before + '] after=[' + After + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure E2_BlankDescr_N()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Before: Text;
        Mid: Text;
        After: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Before := Host.Lines.Action2Ctl.Value();
        After := Host.Lines.Action2Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('before=[ ] after=[ ] mid= heads=1 [H1]/ lines=0 closed= heads=1 [H1]/ lines=0',
            'before=[' + Before + '] after=[' + After + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure E2_BlankKeyBlankDescr_V()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Before: Text;
        Mid: Text;
        After: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Host.OpenNew();
        Host.NoCtl.SetValue('');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Before := Host.Lines.Action2Ctl.Value();
        Host.Lines.Action2Ctl.Value(Format(Enum::"NB Action2"::Empty));
        After := Host.Lines.Action2Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('before=[ ] after=[ ] mid= heads=1 []/ lines=0 closed= heads=1 []/ lines=0',
            'before=[' + Before + '] after=[' + After + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure E2_BlankKeyBlankDescr_S()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Before: Text;
        Mid: Text;
        After: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Host.OpenNew();
        Host.NoCtl.SetValue('');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Before := Host.Lines.Action2Ctl.Value();
        Host.Lines.Action2Ctl.SetValue(Enum::"NB Action2"::Empty);
        After := Host.Lines.Action2Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('before=[ ] after=[ ] mid= heads=1 []/ lines=0 closed= heads=1 []/ lines=0',
            'before=[' + Before + '] after=[' + After + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure E2_BlankKeyBlankDescr_N()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Before: Text;
        Mid: Text;
        After: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Host.OpenNew();
        Host.NoCtl.SetValue('');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('');
        Before := Host.Lines.Action2Ctl.Value();
        After := Host.Lines.Action2Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('before=[ ] after=[ ] mid= heads=1 []/ lines=0 closed= heads=1 []/ lines=0',
            'before=[' + Before + '] after=[' + After + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure E2_Typed_V()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Before: Text;
        Mid: Text;
        After: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Before := Host.Lines.Action2Ctl.Value();
        Host.Lines.Action2Ctl.Value(Format(Enum::"NB Action2"::Empty));
        After := Host.Lines.Action2Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('before=[ ] after=[ ] mid= heads=1 [H1]/ lines=0 closed= heads=1 [H1]/ lines=0',
            'before=[' + Before + '] after=[' + After + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure E2_Typed_S()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Before: Text;
        Mid: Text;
        After: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Before := Host.Lines.Action2Ctl.Value();
        Host.Lines.Action2Ctl.SetValue(Enum::"NB Action2"::Empty);
        After := Host.Lines.Action2Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('before=[ ] after=[ ] mid= heads=1 [H1]/ lines=0 closed= heads=1 [H1]/ lines=0',
            'before=[' + Before + '] after=[' + After + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure E2_Typed_N()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Before: Text;
        Mid: Text;
        After: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Before := Host.Lines.Action2Ctl.Value();
        After := Host.Lines.Action2Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('before=[ ] after=[ ] mid= heads=1 [H1]/ lines=0 closed= heads=1 [H1]/ lines=0',
            'before=[' + Before + '] after=[' + After + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure E2_TypedD_V()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Before: Text;
        Mid: Text;
        After: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('typed');
        Before := Host.Lines.Action2Ctl.Value();
        Host.Lines.Action2Ctl.Value(Format(Enum::"NB Action2"::Empty));
        After := Host.Lines.Action2Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('before=[ ] after=[ ] mid= heads=1 [H1]/ lines=0 closed= heads=1 [H1]/ lines=1 [H1]/10000:0/0/typed',
            'before=[' + Before + '] after=[' + After + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure E2_TypedD_S()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Before: Text;
        Mid: Text;
        After: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('typed');
        Before := Host.Lines.Action2Ctl.Value();
        Host.Lines.Action2Ctl.SetValue(Enum::"NB Action2"::Empty);
        After := Host.Lines.Action2Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('before=[ ] after=[ ] mid= heads=1 [H1]/ lines=0 closed= heads=1 [H1]/ lines=1 [H1]/10000:0/0/typed',
            'before=[' + Before + '] after=[' + After + '] mid=' + Mid + ' closed=' + Observe());
    end;

    [Test]
    procedure E2_TypedD_N()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Host: TestPage "NB Head Card";
        Before: Text;
        Mid: Text;
        After: Text;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('typed');
        Before := Host.Lines.Action2Ctl.Value();
        After := Host.Lines.Action2Ctl.Value();
        Mid := Observe();
        Host.Close();
        Expect('before=[ ] after=[ ] mid= heads=1 [H1]/ lines=0 closed= heads=1 [H1]/ lines=1 [H1]/10000:0/0/typed',
            'before=[' + Before + '] after=[' + After + '] mid=' + Mid + ' closed=' + Observe());
    end;
}
