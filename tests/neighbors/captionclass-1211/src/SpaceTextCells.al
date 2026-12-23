// Texts of spaces with no enum input: main runs these too. Their own codeunit, so that no refused step of another cell
// flags them on main.
codeunit 91306 "NB Space Cells"
{
    Subtype = Test;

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
}
