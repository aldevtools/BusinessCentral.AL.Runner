// Each test ends with the row the Card shows: `OBS 2` is the landing, `OBS 1` main's row; the List tests end with the filter text. The first two are controls (bodies the cells ran).
codeunit 51790 "R11 Tests"
{
    Subtype = Test;

    [Test]
    procedure Go()
    var
        R: Record "R11 Row";
        C: TestPage "R11 Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure GoObserve()
    var
        R: Record "R11 Row";
        C: TestPage "R11 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoObserve.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure With_AroundSetRange()
    var
        R: Record "R11 Row";
        C: TestPage "R11 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoWithCall.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure With_EmptyAfterSetRange()
    var
        R: Record "R11 Row";
        C: TestPage "R11 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoWithEmpty.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure With_InObserver()
    var
        R: Record "R11 Row";
        C: TestPage "R11 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoObserveWith.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure Observe_OnPage()
    var
        R: Record "R11 Row";
        C: TestPage "R11 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoObservePage.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure Observe_OnReport()
    var
        R: Record "R11 Row";
        C: TestPage "R11 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoObserveReport.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure List_ByRange()
    var
        R: Record "R11 Line";
        L: TestPage "R11 List";
    begin
        R.Id := 2;
        R.Flag := true;
        R.Insert();
        L.OpenView();
        L.ByRange.Invoke();
        Error('OBS %1', L.Filter.GetFilter(Flag));
    end;

    [Test]
    procedure List_ByView()
    var
        R: Record "R11 Line";
        L: TestPage "R11 List";
    begin
        R.Id := 2;
        R.Flag := true;
        R.Insert();
        L.OpenView();
        L.ByView.Invoke();
        Error('OBS %1', L.Filter.GetFilter(Flag));
    end;

    [Test]
    procedure List_ByCopyFilters()
    var
        R: Record "R11 Line";
        L: TestPage "R11 List";
    begin
        R.Id := 2;
        R.Flag := true;
        R.Insert();
        L.OpenView();
        L.ByCopyFilters.Invoke();
        Error('OBS %1', L.Filter.GetFilter(Flag));
    end;

    [Test]
    procedure List_ByValidate()
    var
        R: Record "R11 Line";
        L: TestPage "R11 List";
    begin
        R.Id := 2;
        R.Flag := true;
        R.Insert();
        L.OpenView();
        L.ByValidate.Invoke();
        Error('OBS %1', L.Filter.GetFilter(Flag));
    end;

    // The control that passes: the rows every Card test starts from.
    [Test]
    procedure Seeded()
    var
        R: Record "R11 Row";
    begin
        R.Seed();
        R.SetRange(Flag, true);
        if R.Count() <> 2 then
            Error('OBS %1', R.Count());
    end;

    [Test]
    procedure List_ByCopyFilter()
    var
        R: Record "R11 Line";
        L: TestPage "R11 List";
    begin
        R.Id := 2;
        R.Flag := true;
        R.Insert();
        L.OpenView();
        L.ByCopyFilter.Invoke();
        Error('OBS %1', L.Filter.GetFilter(Flag));
    end;

    [Test]
    procedure List_ByRecordRefView()
    var
        R: Record "R11 Line";
        L: TestPage "R11 List";
    begin
        R.Id := 2;
        R.Flag := true;
        R.Insert();
        L.OpenView();
        L.ByRecordRefView.Invoke();
        Error('OBS %1', L.Filter.GetFilter(Flag));
    end;

    [Test]
    procedure Kind_ByRange()
    var
        R: Record "R11 Kind";
        L: TestPage "R11 Kind List";
    begin
        R.Kind := R.Kind::Order;
        R.Insert();
        L.OpenView();
        L.ByRange.Invoke();
        Error('OBS %1', L.Filter.GetFilter(Kind));
    end;

    [Test]
    procedure Kind_ByRecFilter()
    var
        R: Record "R11 Kind";
        L: TestPage "R11 Kind List";
    begin
        R.Kind := R.Kind::Order;
        R.Insert();
        L.OpenView();
        L.ByRecFilter.Invoke();
        Error('OBS %1', L.Filter.GetFilter(Kind));
    end;

    [Test]
    procedure Kind_BySelection()
    var
        R: Record "R11 Kind";
        L: TestPage "R11 Kind List";
    begin
        R.Kind := R.Kind::Order;
        R.Insert();
        L.OpenView();
        L.BySelection.Invoke();
        Error('OBS %1', L.Filter.GetFilter(Kind));
    end;
}
