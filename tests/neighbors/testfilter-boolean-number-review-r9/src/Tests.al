codeunit 52252 "R9 Tests"
{
    Subtype = Test;

    [Test]
    procedure Prev_S1()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        if C.Previous() then;
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure Last_S1()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        if C.Last() then;
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure First_S1()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        if C.First() then;
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure PrevPrev_S1()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        if C.Previous() then;
        if C.Previous() then;
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure Props_S1()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        Error('OBS %1', StrSubstNo('%1 %2 %3', C.IdCtl.Editable(), C.IdCtl.Visible(), C.IdCtl.Caption()));
    end;

    [Test]
    procedure SetFilterZeroRead_S1()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        C.Filter.SetFilter(Flag, '0');
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure SetFilterOneRead_S1()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        C.Filter.SetFilter(Flag, '1');
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure SetFilterIdRange_S1()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        C.Filter.SetFilter(Id, '2..4');
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure SetFilterIdThree_S1()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        C.Filter.SetFilter(Id, '3');
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure SetFilterIdView_S1()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoThree.Invoke();
        C.Filter.SetFilter(Id, '2..4');
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure Prev_S4()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoToKey(4);
        C.Go.Invoke();
        if C.Previous() then;
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure Last_S4()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoToKey(4);
        C.Go.Invoke();
        if C.Last() then;
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure First_S4()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoToKey(4);
        C.Go.Invoke();
        if C.First() then;
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure PrevPrev_S4()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoToKey(4);
        C.Go.Invoke();
        if C.Previous() then;
        if C.Previous() then;
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure Props_S4()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoToKey(4);
        C.Go.Invoke();
        Error('OBS %1', StrSubstNo('%1 %2 %3', C.IdCtl.Editable(), C.IdCtl.Visible(), C.IdCtl.Caption()));
    end;

    [Test]
    procedure SetFilterZeroRead_S4()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoToKey(4);
        C.Go.Invoke();
        C.Filter.SetFilter(Flag, '0');
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure SetFilterOneRead_S4()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoToKey(4);
        C.Go.Invoke();
        C.Filter.SetFilter(Flag, '1');
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure SetFilterIdRange_S4()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoToKey(4);
        C.Go.Invoke();
        C.Filter.SetFilter(Id, '2..4');
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure SetFilterIdThree_S4()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoToKey(4);
        C.Go.Invoke();
        C.Filter.SetFilter(Id, '3');
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure SetFilterIdView_S4()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoToKey(4);
        C.GoThree.Invoke();
        C.Filter.SetFilter(Id, '2..4');
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure Stay_SetValue()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoToKey(4);
        C.Go.Invoke();
        C.TxtCtl.SetValue('x');
        Error('OBS %1', C.TxtCtl.Value());
    end;

    [Test]
    procedure Stay_AssertEquals()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoToKey(4);
        C.Go.Invoke();
        C.TxtCtl.AssertEquals('y');
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure Stay_ActionEnabled()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoToKey(4);
        C.Go.Invoke();
        Error('OBS %1', C.Go.Enabled());
    end;

    [Test]
    procedure Stay_PageCaption()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoToKey(4);
        C.Go.Invoke();
        Error('OBS %1', C.Caption());
    end;

    [Test]
    procedure Stay_GoToRecord()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoToKey(4);
        C.Go.Invoke();
        R.Get(2);
        C.GoToRecord(R);
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure Stay_SecondOther()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoToKey(4);
        C.Go.Invoke();
        C.SecOther.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure Stay_SecondDelete()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoToKey(4);
        C.Go.Invoke();
        C.SecDelete.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure Stay_SetFilterRead()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoToKey(4);
        C.Go.Invoke();
        C.Filter.SetFilter(Flag, '0');
        Error('OBS %1', C.Filter.GetFilter(Flag));
    end;

    [Test]
    procedure Stay_GetFilterFlag()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoToKey(4);
        C.Go.Invoke();
        Error('OBS %1', C.Filter.GetFilter(Flag));
    end;

    [Test]
    procedure Landed_SetFilterGetFilterId()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        C.Filter.SetFilter(Id, '1..2');
        Error('OBS %1', C.Filter.GetFilter(Id));
    end;

    [Test]
    procedure Landed_GetFilterFlagNoSet()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        Error('OBS %1', C.Filter.GetFilter(Flag));
    end;

    [Test]
    procedure Landed_SetFilterGetFilterFlag()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        C.Filter.SetFilter(Flag, '0');
        Error('OBS %1', C.Filter.GetFilter(Flag));
    end;

    [Test]
    procedure Landed_SetValue()
    var
        R: Record "R9 Row";
        C: TestPage "R9 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        C.TxtCtl.SetValue('x');
        Error('OBS %1', C.TxtCtl.Value());
    end;
}
