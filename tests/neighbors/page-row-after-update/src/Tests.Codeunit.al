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
        TP: TestPage "NB10563 P93010";
    begin
        Setup();
        TP.OpenView();
        TP.Go.Invoke();
        TP.Close();
    end;

    [Test]
    procedure Edit_KeyOther()
    var
        TP: TestPage "NB10563 P93011";
    begin
        Setup();
        TP.OpenEdit();
        TP.Go.Invoke();
        TP.Close();
    end;

    [Test]
    procedure Triggers_AGR_AGCR_Edit_WholeRow()
    var
        TP: TestPage "NB10563 P93012";
    begin
        Setup();
        TP.OpenEdit();
        TP.Go.Invoke();
        TP.Close();
    end;

    [Test]
    procedure Triggers_AGR_View_KeyOther()
    var
        TP: TestPage "NB10563 P93013";
    begin
        Setup();
        TP.OpenView();
        TP.Go.Invoke();
        TP.Close();
    end;

    [Test]
    procedure NonKeyChanged_View()
    var
        TP: TestPage "NB10563 P93014";
    begin
        Setup();
        TP.OpenView();
        TP.Go.Invoke();
        TP.Close();
    end;

    [Test]
    procedure FilterGroup2_View()
    var
        TP: TestPage "NB10563 P93015";
    begin
        Setup();
        TP.OpenView();
        TP.Go.Invoke();
        TP.Close();
    end;

    [Test]
    procedure Card_View_KeyOther()
    var
        TP: TestPage "NB10563 P93016";
    begin
        Setup();
        TP.OpenView();
        TP.Go.Invoke();
        TP.Close();
    end;

    [Test]
    procedure SortedByName_View()
    var
        TP: TestPage "NB10563 P93017";
    begin
        Setup();
        TP.OpenView();
        TP.Go.Invoke();
        TP.Close();
    end;

    [Test]
    procedure Triggers_FindRecord_View()
    var
        TP: TestPage "NB10563 P93018";
    begin
        Setup();
        TP.OpenView();
        TP.Go.Invoke();
        TP.Close();
    end;

    [Test]
    procedure Update_True_KeyOther_View()
    var
        TP: TestPage "NB10563 P93019";
    begin
        Setup();
        TP.OpenView();
        TP.Go.Invoke();
        TP.Close();
    end;

    [Test]
    procedure FieldTable_Update_True_View()
    var
        TP: TestPage "NB10563 P93020";
    begin
        Setup();
        TP.OpenView();
        asserterror TP.Go.Invoke();
        TP.Close();
    end;

    [Test]
    procedure WholeRow_WithFilter_View()
    var
        TP: TestPage "NB10563 P93021";
    begin
        Setup();
        TP.OpenView();
        TP.Go.Invoke();
        TP.Close();
    end;

    [Test]
    procedure WholeRow_NoFilter_View()
    var
        TP: TestPage "NB10563 P93022";
    begin
        Setup();
        TP.OpenView();
        TP.Go.Invoke();
        TP.Close();
    end;

    [Test]
    procedure TransferFields_NoFilter_View()
    var
        TP: TestPage "NB10563 P93023";
    begin
        Setup();
        TP.OpenView();
        TP.Go.Invoke();
        TP.Close();
    end;

    [Test]
    procedure NameEdit_NoUpdate_View()
    var
        TP: TestPage "NB10563 P93024";
    begin
        Setup();
        TP.OpenView();
        TP.Go.Invoke();
        TP.Close();
    end;

    [Test]
    procedure WholeRow_UpdateTrue_View()
    var
        TP: TestPage "NB10563 P93025";
    begin
        Setup();
        TP.OpenView();
        TP.Go.Invoke();
        TP.Close();
    end;
}
