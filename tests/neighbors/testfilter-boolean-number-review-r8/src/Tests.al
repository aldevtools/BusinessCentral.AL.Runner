codeunit 52232 "R8 Tests"
{
    Subtype = Test;

    [Test]
    procedure SetFilterFlagZero_Card()
    var
        R: Record "R8 Row";
        C: TestPage "R8 Card";
        L: TestPage "R8 List";
    begin
        R.Seed();
        C.OpenView();
        C.Filter.SetFilter(Flag, '0');
        Error('OBS flag=[%1] id=%2', C.Filter.GetFilter(Flag), C.IdCtl.Value());
    end;

    [Test]
    procedure SetFilterFlagZero_List()
    var
        R: Record "R8 Row";
        C: TestPage "R8 Card";
        L: TestPage "R8 List";
    begin
        R.Seed();
        L.OpenView();
        L.Filter.SetFilter(Flag, '0');
        Error('OBS flag=[%1] id=%2', L.Filter.GetFilter(Flag), L.IdCtl.Value());
    end;

    [Test]
    procedure SetFilterFlagOne_Card()
    var
        R: Record "R8 Row";
        C: TestPage "R8 Card";
        L: TestPage "R8 List";
    begin
        R.Seed();
        C.OpenView();
        C.Filter.SetFilter(Flag, '1');
        Error('OBS flag=[%1] id=%2', C.Filter.GetFilter(Flag), C.IdCtl.Value());
    end;

    [Test]
    procedure SetFilterFlagOne_List()
    var
        R: Record "R8 Row";
        C: TestPage "R8 Card";
        L: TestPage "R8 List";
    begin
        R.Seed();
        L.OpenView();
        L.Filter.SetFilter(Flag, '1');
        Error('OBS flag=[%1] id=%2', L.Filter.GetFilter(Flag), L.IdCtl.Value());
    end;

    [Test]
    procedure SetFilterFlagYes_Card()
    var
        R: Record "R8 Row";
        C: TestPage "R8 Card";
        L: TestPage "R8 List";
    begin
        R.Seed();
        C.OpenView();
        C.Filter.SetFilter(Flag, 'Yes');
        Error('OBS flag=[%1] id=%2', C.Filter.GetFilter(Flag), C.IdCtl.Value());
    end;

    [Test]
    procedure SetFilterFlagYes_List()
    var
        R: Record "R8 Row";
        C: TestPage "R8 Card";
        L: TestPage "R8 List";
    begin
        R.Seed();
        L.OpenView();
        L.Filter.SetFilter(Flag, 'Yes');
        Error('OBS flag=[%1] id=%2', L.Filter.GetFilter(Flag), L.IdCtl.Value());
    end;

    [Test]
    procedure LandCloseReopen()
    var
        R: Record "R8 Row";
        C: TestPage "R8 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        C.Close();
        C.OpenView();
        C.GoToKey(1);
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure LandCloseReopenNoMove()
    var
        R: Record "R8 Row";
        C: TestPage "R8 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        C.Close();
        C.OpenView();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure LandOpenAgain()
    var
        R: Record "R8 Row";
        C: TestPage "R8 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        C.OpenView();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure ClosedByLandingRead()
    var
        R: Record "R8 Row";
        C: TestPage "R8 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoNine.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure IdViewGoToKey()
    var
        R: Record "R8 Row";
        C: TestPage "R8 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoThree.Invoke();
        if C.GoToKey(1) then;
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure IdViewFirst()
    var
        R: Record "R8 Row";
        C: TestPage "R8 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoThree.Invoke();
        if C.First() then;
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure ClosedByLandingReopen()
    var
        R: Record "R8 Row";
        C: TestPage "R8 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoNine.Invoke();
        C.OpenView();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure SecondFindFirst()
    var
        R: Record "R8 Row";
        C: TestPage "R8 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        C.SecFindFirst.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure IdViewInvokeAgain()
    var
        R: Record "R8 Row";
        C: TestPage "R8 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoThree.Invoke();
        C.GoThree.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure IdViewSetFilter()
    var
        R: Record "R8 Row";
        C: TestPage "R8 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoThree.Invoke();
        C.Filter.SetFilter(Flag, '1');
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure IdViewControlEditable()
    var
        R: Record "R8 Row";
        C: TestPage "R8 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoThree.Invoke();
        if C.IdCtl.Editable() then;
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure IdViewPageEditable()
    var
        R: Record "R8 Row";
        C: TestPage "R8 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoThree.Invoke();
        if C.Editable() then;
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure SecondDelete()
    var
        R: Record "R8 Row";
        C: TestPage "R8 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        C.SecDelete.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure SecondNotInBodies()
    var
        R: Record "R8 Row";
        C: TestPage "R8 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        C.SecOther.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure SecondInBodiesNotInvoked()
    var
        R: Record "R8 Row";
        C: TestPage "R8 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        C.SecModifyFlag.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;
}
