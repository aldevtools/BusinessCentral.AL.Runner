codeunit 52232 "R8 Tests"
{
    Subtype = Test;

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
}
