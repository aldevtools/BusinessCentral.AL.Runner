codeunit 52273 "R10 Tests"
{
    Subtype = Test;

    [Test]
    procedure XRecRead_Land()
    var
        R: Record "R10 Row";
        C: TestPage "R10 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        C.ReadX.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure XRecRead_Ref()
    var
        R: Record "R10 Row";
        C: TestPage "R10 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoToKey(2);
        C.ReadX.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure OnModify_Land()
    var
        R: Record "R10 Row";
        C: TestPage "R10 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        C.ModTrig.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure OnModify_Ref()
    var
        R: Record "R10 Row";
        C: TestPage "R10 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoToKey(2);
        C.ModTrig.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure Flow_Land()
    var
        R: Record "R10 Flow Row";
        C: TestPage "R10 Card Flow";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        Error('OBS %1', C.CntCtl.Value());
    end;

    [Test]
    procedure Flow_Ref()
    var
        R: Record "R10 Flow Row";
        C: TestPage "R10 Card Flow";
    begin
        R.Seed();
        C.OpenView();
        C.GoToKey(2);
        Error('OBS %1', C.CntCtl.Value());
    end;

    [Test]
    procedure Flow_OnModify_Land()
    var
        R: Record "R10 Flow Row";
        C: TestPage "R10 Card Flow";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        C.ModTrig.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure Flow_OnModify_Ref()
    var
        R: Record "R10 Flow Row";
        C: TestPage "R10 Card Flow";
    begin
        R.Seed();
        C.OpenView();
        C.GoToKey(2);
        C.ModTrig.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure Flow_NoLand_Start3()
    var
        R: Record "R10 Flow Row";
        C: TestPage "R10 Card Flow";
    begin
        R.Seed();
        C.OpenView();
        C.GoToKey(3);
        C.Go.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure Class_NoLand()
    var
        R: Record "R10 Cls Row";
        C: TestPage "R10 Card Cls";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure ReopenAfterSetFilter()
    var
        R: Record "R10 Row";
        C: TestPage "R10 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Filter.SetFilter(Id, '1..4');
        C.Close();
        C.OpenView();
        C.Go.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure Stale_Land()
    var
        R: Record "R10 Row";
        C: TestPage "R10 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        R.Get(2);
        R.Txt := 'ext';
        R.Modify();
        C.ModPlain.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure Stale_Ref()
    var
        R: Record "R10 Row";
        C: TestPage "R10 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoToKey(2);
        R.Get(2);
        R.Txt := 'ext';
        R.Modify();
        C.ModPlain.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure Clear_ThenInvoke()
    var
        R: Record "R10 Row";
        C: TestPage "R10 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        C.Filter.SetFilter(Flag, ' ');
        C.Go.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure Clear_Ref()
    var
        R: Record "R10 Row";
        C: TestPage "R10 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoToKey(2);
        C.Filter.SetFilter(Flag, ' ');
        C.Go.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure SetFilterFirst_ThenGo()
    var
        R: Record "R10 Row";
        C: TestPage "R10 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Filter.SetFilter(Id, '1..4');
        C.Filter.SetFilter(Id, ' ');
        C.Go.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure Clear_ThenModTrig()
    var
        R: Record "R10 Row";
        C: TestPage "R10 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        C.Filter.SetFilter(Flag, ' ');
        C.ModTrig.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure OpenEdit_Editable()
    var
        R: Record "R10 Row";
        C: TestPage "R10 Card";
    begin
        R.Seed();
        C.OpenEdit();
        C.Go.Invoke();
        Error('OBS %1', StrSubstNo('%1 %2', C.IdCtl.Editable(), C.Editable()));
    end;

    [Test]
    procedure Stay_SetFilterRead()
    var
        R: Record "R10 Row";
        C: TestPage "R10 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoToKey(4);
        C.Go.Invoke();
        C.Filter.SetFilter(Flag, '0');
        Error('OBS %1', C.Filter.GetFilter(Flag));
    end;
}
