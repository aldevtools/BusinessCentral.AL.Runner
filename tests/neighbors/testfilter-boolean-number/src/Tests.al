// TestPage.Filter.GetFilter of a field the record handed to Page.Run filters. Measured on BC: a Boolean filtered to
// one value reads 1 or 0. The neighbors (the record's own GetFilter, an Option, two values, another filter group, a
// filter the TestPage set) fail with what they read, so a changed answer shows as a difference.
codeunit 50832 "TFB Tests"
{
    Subtype = Test;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got %1, want %2', Got, Want);
    end;

    local procedure Handed(var R: Record "TFB Row"; var TP: TestPage "TFB Rows")
    begin
        TP.Trap();
        Page.Run(Page::"TFB Rows", R);
    end;

    [Test]
    procedure Boolean_SetRangeTrue()
    var
        R: Record "TFB Row";
        TP: TestPage "TFB Rows";
    begin
        R.SetRange(Open, true);
        Handed(R, TP);
        Check(TP.Filter.GetFilter(Open), '1');
    end;

    [Test]
    procedure Boolean_SetRangeFalse()
    var
        R: Record "TFB Row";
        TP: TestPage "TFB Rows";
    begin
        R.SetRange(Open, false);
        Handed(R, TP);
        Check(TP.Filter.GetFilter(Open), '0');
    end;

    [Test]
    procedure Boolean_SetFilterYesText()
    var
        R: Record "TFB Row";
        TP: TestPage "TFB Rows";
    begin
        R.SetFilter(Open, 'Yes');
        Handed(R, TP);
        Check(TP.Filter.GetFilter(Open), '1');
    end;

    [Test]
    procedure Boolean_SetFilterTypedTrue()
    var
        R: Record "TFB Row";
        TP: TestPage "TFB Rows";
    begin
        R.SetFilter(Open, '%1', true);
        Handed(R, TP);
        Check(TP.Filter.GetFilter(Open), '1');
    end;

    [Test]
    procedure Boolean_RecordOwnGetFilter()
    var
        R: Record "TFB Row";
        TP: TestPage "TFB Rows";
    begin
        R.SetRange(Open, true);
        Handed(R, TP);
        Check(R.GetFilter(Open), 'Yes');
    end;

    [Test]
    procedure Boolean_TwoValues()
    var
        R: Record "TFB Row";
        TP: TestPage "TFB Rows";
    begin
        R.SetFilter(Open, 'Yes|No');
        Handed(R, TP);
        Error('OBS %1', TP.Filter.GetFilter(Open));
    end;

    [Test]
    procedure Boolean_FilterGroup2()
    var
        R: Record "TFB Row";
        TP: TestPage "TFB Rows";
    begin
        R.FilterGroup(2);
        R.SetRange(Open, true);
        R.FilterGroup(0);
        Handed(R, TP);
        Error('OBS %1', TP.Filter.GetFilter(Open));
    end;

    [Test]
    procedure Boolean_SetByTestPage()
    var
        TP: TestPage "TFB Rows";
    begin
        TP.OpenView();
        TP.Filter.SetFilter(Open, 'true');
        Error('OBS %1', TP.Filter.GetFilter(Open));
    end;

    [Test]
    procedure Boolean_HandedThenTestPageSetFilter()
    var
        R: Record "TFB Row";
        TP: TestPage "TFB Rows";
    begin
        R.SetRange(Open, true);
        Handed(R, TP);
        TP.Filter.SetFilter(Open, 'Yes');
        Error('OBS %1', TP.Filter.GetFilter(Open));
    end;

    [Test]
    procedure Code_SetRange()
    var
        R: Record "TFB Row";
        TP: TestPage "TFB Rows";
    begin
        R.SetRange(Code, 'BLUE');
        Handed(R, TP);
        Check(TP.Filter.GetFilter(Code), 'BLUE');
    end;
}

// The Option row alone in its codeunit: main refuses its read, which flags the tests run after it.
codeunit 50833 "TFB Option Tests"
{
    Subtype = Test;

    [Test]
    procedure Option_SetRange()
    var
        R: Record "TFB Row";
        TP: TestPage "TFB Rows";
    begin
        R.SetRange(Kind, R.Kind::Second);
        TP.Trap();
        Page.Run(Page::"TFB Rows", R);
        Error('OBS %1', TP.Filter.GetFilter(Kind));
    end;
}
