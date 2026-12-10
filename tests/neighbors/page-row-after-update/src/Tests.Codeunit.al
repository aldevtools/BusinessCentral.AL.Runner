codeunit 93002 "NB10563 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Setup()
    var
        Row: Record "NB10563 Row";
    begin
        Row.DeleteAll();
        Row.Id := 1; Row.Grp := 1; Row.Name := 'N1'; Row.Insert();
        Row.Id := 2; Row.Grp := 1; Row.Name := 'N2'; Row.Insert();
        Row.Id := 3; Row.Grp := 1; Row.Name := 'N3'; Row.Insert();
        Row.Id := 4; Row.Grp := 2; Row.Name := 'N4'; Row.Insert();
    end;

    [Test]
    procedure Measured_View_KeyOther()
    var
        TP: TestPage "NB10563 Measured_View_KeyOther";
    begin
        Setup();
        TP.OpenView();
        TP.Go.Invoke();
        TP.Close();
    end;

    [Test]
    procedure Edit_KeyOther()
    var
        TP: TestPage "NB10563 Edit_KeyOther";
    begin
        Setup();
        TP.OpenEdit();
        TP.Go.Invoke();
        TP.Close();
    end;

    [Test]
    procedure Triggers_AGR_AGCR_Edit_WholeRow()
    var
        TP: TestPage "NB10563 Triggers_AGR_AGCR_Edit_WholeRow";
    begin
        Setup();
        TP.OpenEdit();
        TP.Go.Invoke();
        TP.Close();
    end;

    [Test]
    procedure Triggers_AGR_View_KeyOther()
    var
        TP: TestPage "NB10563 Triggers_AGR_View_KeyOther";
    begin
        Setup();
        TP.OpenView();
        TP.Go.Invoke();
        TP.Close();
    end;

    [Test]
    procedure NonKeyChanged_View()
    var
        TP: TestPage "NB10563 NonKeyChanged_View";
    begin
        Setup();
        TP.OpenView();
        TP.Go.Invoke();
        TP.Close();
    end;

    [Test]
    procedure FilterGroup2_View()
    var
        TP: TestPage "NB10563 FilterGroup2_View";
    begin
        Setup();
        TP.OpenView();
        TP.Go.Invoke();
        TP.Close();
    end;

    [Test]
    procedure Card_View_KeyOther()
    var
        TP: TestPage "NB10563 Card_View_KeyOther";
    begin
        Setup();
        TP.OpenView();
        TP.Go.Invoke();
        TP.Close();
    end;

    [Test]
    procedure SortedByName_View()
    var
        TP: TestPage "NB10563 SortedByName_View";
    begin
        Setup();
        TP.OpenView();
        TP.Go.Invoke();
        TP.Close();
    end;

    [Test]
    procedure Triggers_FindRecord_View()
    var
        TP: TestPage "NB10563 Triggers_FindRecord_View";
    begin
        Setup();
        TP.OpenView();
        TP.Go.Invoke();
        TP.Close();
    end;
}
