codeunit 71101 "PFN More Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        L: Codeunit "PFN Log";
        Seed: Codeunit "PFN Seed";

    [Test]
    procedure Pinned_ListEdit_Next()
    var
        T: TestPage "PFN More List";
        X: Text;
    begin
        Seed.Lines('A', 3);
        L.Take();
        T.OpenEdit();
        X := 'open ' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Pinned_ListEdit_Last()
    var
        T: TestPage "PFN More List";
        X: Text;
    begin
        Seed.Lines('A', 3);
        L.Take();
        T.OpenEdit();
        X := 'open ' + L.Take();
        X += ' / Last ' + Format(T.Last()) + '|' + T."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Pinned_ListView()
    var
        T: TestPage "PFN More List";
        X: Text;
    begin
        Seed.Lines('A', 3);
        L.Take();
        T.OpenView();
        X := 'open ' + L.Take();
        X += ' / First ' + Format(T.First()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Previous ' + Format(T.Previous()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / First ' + Format(T.First()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Last ' + Format(T.Last()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / First ' + Format(T.First()) + '|' + T."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Pinned_FindListView()
    var
        T: TestPage "PFN More Find List";
        X: Text;
    begin
        Seed.Lines('A', 3);
        L.Take();
        T.OpenView();
        X := 'open ' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / First ' + Format(T.First()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Last ' + Format(T.Last()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Previous ' + Format(T.Previous()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Last ' + Format(T.Last()) + '|' + T."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Pinned_PartView()
    var
        T: TestPage "PFN More Card";
        X: Text;
    begin
        Seed.Lines('A', 3);
        L.Take();
        T.OpenView();
        X := 'open ' + L.Take();
        X += ' / First ' + Format(T.Lines.First()) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Lines.Next()) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        X += ' / Last ' + Format(T.Lines.Last()) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        X += ' / Previous ' + Format(T.Lines.Previous()) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Pinned_NotEditableWorksheet()
    var
        T: TestPage "PFN More Not Editable";
        X: Text;
    begin
        Seed.Lines('A', 3);
        L.Take();
        T.OpenView();
        X := 'open ' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / First ' + Format(T.First()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Last ' + Format(T.Last()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Previous ' + Format(T.Previous()) + '|' + T."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Pinned_TempWorksheet()
    var
        T: TestPage "PFN More Temp";
        X: Text;
    begin
        Seed.Lines('A', 3);
        L.Take();
        T.OpenView();
        X := 'open ' + L.Take();
        X += ' / First ' + Format(T.First()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Previous ' + Format(T.Previous()) + '|' + T."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Served_ListEdit_MoreMoves()
    var
        T: TestPage "PFN More List";
        X: Text;
    begin
        Seed.Lines('A', 3);
        L.Take();
        T.OpenEdit();
        X := 'open ' + L.Take();
        X += ' / First ' + Format(T.First()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Previous ' + Format(T.Previous()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Last ' + Format(T.Last()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Last ' + Format(T.Last()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / First ' + Format(T.First()) + '|' + T."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Served_ListView_MoreMoves()
    var
        T: TestPage "PFN More List";
        X: Text;
    begin
        Seed.Lines('A', 3);
        L.Take();
        T.OpenView();
        X := 'open ' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Previous ' + Format(T.Previous()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Last ' + Format(T.Last()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Last ' + Format(T.Last()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Previous ' + Format(T.Previous()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Previous ' + Format(T.Previous()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Previous ' + Format(T.Previous()) + '|' + T."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Served_FindListView_MoreMoves()
    var
        T: TestPage "PFN More Find List";
        X: Text;
    begin
        Seed.Lines('A', 3);
        L.Take();
        T.OpenView();
        X := 'open ' + L.Take();
        X += ' / First ' + Format(T.First()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / First ' + Format(T.First()) + '|' + T."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Served_PartView_MoreMoves()
    var
        T: TestPage "PFN More Card";
        X: Text;
    begin
        Seed.Lines('A', 3);
        L.Take();
        T.OpenView();
        X := 'open ' + L.Take();
        X += ' / Next ' + Format(T.Lines.Next()) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Lines.Next()) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Lines.Next()) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        X += ' / Last ' + Format(T.Lines.Last()) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        X += ' / First ' + Format(T.Lines.First()) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Served_NotEditableWorksheet_MoreMoves()
    var
        T: TestPage "PFN More Not Editable";
        X: Text;
    begin
        Seed.Lines('A', 3);
        L.Take();
        T.OpenView();
        X := 'open ' + L.Take();
        X += ' / First ' + Format(T.First()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Last ' + Format(T.Last()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / First ' + Format(T.First()) + '|' + T."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Served_TempWorksheet_MoreMoves()
    var
        T: TestPage "PFN More Temp";
        X: Text;
    begin
        Seed.Lines('A', 3);
        L.Take();
        T.OpenView();
        X := 'open ' + L.Take();
        X += ' / Last ' + Format(T.Last()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Last ' + Format(T.Last()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Previous ' + Format(T.Previous()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / First ' + Format(T.First()) + '|' + T."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Served_ReadsBetweenMoves_List()
    var
        T: TestPage "PFN More List";
        X: Text;
        S: Text;
        N: Integer;
        B: Boolean;
    begin
        Seed.Lines('A', 3);
        L.Take();
        T.OpenEdit();
        X := 'open ' + L.Take();
        T."Line No.".AssertEquals(T."Line No.".Value());
        N := T."Line No.".AsInteger();
        B := T."Line No.".Editable();
        B := T.Name.Visible();
        B := T.Name.Enabled();
        S := T.Name.Caption();
        B := T.Editable();
        X += ' / First ' + Format(T.First()) + '|' + T."Line No.".Value() + '|' + L.Take();
        T."Line No.".AssertEquals(T."Line No.".Value());
        N := T."Line No.".AsInteger();
        B := T."Line No.".Editable();
        B := T.Name.Visible();
        B := T.Name.Enabled();
        S := T.Name.Caption();
        B := T.Editable();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        T."Line No.".AssertEquals(T."Line No.".Value());
        N := T."Line No.".AsInteger();
        B := T."Line No.".Editable();
        B := T.Name.Visible();
        B := T.Name.Enabled();
        S := T.Name.Caption();
        B := T.Editable();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        T."Line No.".AssertEquals(T."Line No.".Value());
        N := T."Line No.".AsInteger();
        B := T."Line No.".Editable();
        B := T.Name.Visible();
        B := T.Name.Enabled();
        S := T.Name.Caption();
        B := T.Editable();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        T."Line No.".AssertEquals(T."Line No.".Value());
        N := T."Line No.".AsInteger();
        B := T."Line No.".Editable();
        B := T.Name.Visible();
        B := T.Name.Enabled();
        S := T.Name.Caption();
        B := T.Editable();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        T."Line No.".AssertEquals(T."Line No.".Value());
        N := T."Line No.".AsInteger();
        B := T."Line No.".Editable();
        B := T.Name.Visible();
        B := T.Name.Enabled();
        S := T.Name.Caption();
        B := T.Editable();
        X += ' / Last ' + Format(T.Last()) + '|' + T."Line No.".Value() + '|' + L.Take();
        T."Line No.".AssertEquals(T."Line No.".Value());
        N := T."Line No.".AsInteger();
        B := T."Line No.".Editable();
        B := T.Name.Visible();
        B := T.Name.Enabled();
        S := T.Name.Caption();
        B := T.Editable();
        X += ' / Previous ' + Format(T.Previous()) + '|' + T."Line No.".Value() + '|' + L.Take();
        T."Line No.".AssertEquals(T."Line No.".Value());
        N := T."Line No.".AsInteger();
        B := T."Line No.".Editable();
        B := T.Name.Visible();
        B := T.Name.Enabled();
        S := T.Name.Caption();
        B := T.Editable();
        X += ' / Last ' + Format(T.Last()) + '|' + T."Line No.".Value() + '|' + L.Take();
        T."Line No.".AssertEquals(T."Line No.".Value());
        N := T."Line No.".AsInteger();
        B := T."Line No.".Editable();
        B := T.Name.Visible();
        B := T.Name.Enabled();
        S := T.Name.Caption();
        B := T.Editable();
        X += ' / Last ' + Format(T.Last()) + '|' + T."Line No.".Value() + '|' + L.Take();
        T."Line No.".AssertEquals(T."Line No.".Value());
        N := T."Line No.".AsInteger();
        B := T."Line No.".Editable();
        B := T.Name.Visible();
        B := T.Name.Enabled();
        S := T.Name.Caption();
        B := T.Editable();
        X += ' / First ' + Format(T.First()) + '|' + T."Line No.".Value() + '|' + L.Take();
        T."Line No.".AssertEquals(T."Line No.".Value());
        N := T."Line No.".AsInteger();
        B := T."Line No.".Editable();
        B := T.Name.Visible();
        B := T.Name.Enabled();
        S := T.Name.Caption();
        B := T.Editable();
        Error(X);
    end;

    [Test]
    procedure Served_ReadsBetweenMoves_Part()
    var
        T: TestPage "PFN More Card";
        X: Text;
        S: Text;
        N: Integer;
        B: Boolean;
    begin
        Seed.Lines('A', 3);
        L.Take();
        T.OpenEdit();
        X := 'open ' + L.Take();
        T.Lines."Line No.".AssertEquals(T.Lines."Line No.".Value());
        N := T.Lines."Line No.".AsInteger();
        B := T.Lines."Line No.".Editable();
        B := T.Lines.Name.Visible();
        B := T.Lines.Name.Enabled();
        S := T.Lines.Name.Caption();
        B := T.Editable();
        X += ' / First ' + Format(T.Lines.First()) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        T.Lines."Line No.".AssertEquals(T.Lines."Line No.".Value());
        N := T.Lines."Line No.".AsInteger();
        B := T.Lines."Line No.".Editable();
        B := T.Lines.Name.Visible();
        B := T.Lines.Name.Enabled();
        S := T.Lines.Name.Caption();
        B := T.Editable();
        X += ' / Next ' + Format(T.Lines.Next()) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        T.Lines."Line No.".AssertEquals(T.Lines."Line No.".Value());
        N := T.Lines."Line No.".AsInteger();
        B := T.Lines."Line No.".Editable();
        B := T.Lines.Name.Visible();
        B := T.Lines.Name.Enabled();
        S := T.Lines.Name.Caption();
        B := T.Editable();
        X += ' / Next ' + Format(T.Lines.Next()) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        T.Lines."Line No.".AssertEquals(T.Lines."Line No.".Value());
        N := T.Lines."Line No.".AsInteger();
        B := T.Lines."Line No.".Editable();
        B := T.Lines.Name.Visible();
        B := T.Lines.Name.Enabled();
        S := T.Lines.Name.Caption();
        B := T.Editable();
        X += ' / Next ' + Format(T.Lines.Next()) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        T.Lines."Line No.".AssertEquals(T.Lines."Line No.".Value());
        N := T.Lines."Line No.".AsInteger();
        B := T.Lines."Line No.".Editable();
        B := T.Lines.Name.Visible();
        B := T.Lines.Name.Enabled();
        S := T.Lines.Name.Caption();
        B := T.Editable();
        X += ' / Next ' + Format(T.Lines.Next()) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        T.Lines."Line No.".AssertEquals(T.Lines."Line No.".Value());
        N := T.Lines."Line No.".AsInteger();
        B := T.Lines."Line No.".Editable();
        B := T.Lines.Name.Visible();
        B := T.Lines.Name.Enabled();
        S := T.Lines.Name.Caption();
        B := T.Editable();
        X += ' / Last ' + Format(T.Lines.Last()) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        T.Lines."Line No.".AssertEquals(T.Lines."Line No.".Value());
        N := T.Lines."Line No.".AsInteger();
        B := T.Lines."Line No.".Editable();
        B := T.Lines.Name.Visible();
        B := T.Lines.Name.Enabled();
        S := T.Lines.Name.Caption();
        B := T.Editable();
        X += ' / Previous ' + Format(T.Lines.Previous()) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        T.Lines."Line No.".AssertEquals(T.Lines."Line No.".Value());
        N := T.Lines."Line No.".AsInteger();
        B := T.Lines."Line No.".Editable();
        B := T.Lines.Name.Visible();
        B := T.Lines.Name.Enabled();
        S := T.Lines.Name.Caption();
        B := T.Editable();
        X += ' / Last ' + Format(T.Lines.Last()) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        T.Lines."Line No.".AssertEquals(T.Lines."Line No.".Value());
        N := T.Lines."Line No.".AsInteger();
        B := T.Lines."Line No.".Editable();
        B := T.Lines.Name.Visible();
        B := T.Lines.Name.Enabled();
        S := T.Lines.Name.Caption();
        B := T.Editable();
        X += ' / Last ' + Format(T.Lines.Last()) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        T.Lines."Line No.".AssertEquals(T.Lines."Line No.".Value());
        N := T.Lines."Line No.".AsInteger();
        B := T.Lines."Line No.".Editable();
        B := T.Lines.Name.Visible();
        B := T.Lines.Name.Enabled();
        S := T.Lines.Name.Caption();
        B := T.Editable();
        X += ' / First ' + Format(T.Lines.First()) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        T.Lines."Line No.".AssertEquals(T.Lines."Line No.".Value());
        N := T.Lines."Line No.".AsInteger();
        B := T.Lines."Line No.".Editable();
        B := T.Lines.Name.Visible();
        B := T.Lines.Name.Enabled();
        S := T.Lines.Name.Caption();
        B := T.Editable();
        Error(X);
    end;

    [Test]
    procedure Served_FindNext_Filter()
    var
        T: TestPage "PFN More Find Next";
        X: Text;
    begin
        Seed.Lines('A', 3);
        L.Take();
        T.OpenEdit();
        X := 'open ' + L.Take();
        T.Filter.SetFilter("Line No.", '2..3');
        X += ' / Filter 2..3 -|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        T.Filter.SetFilter("Line No.", '');
        X += ' / Filter  -|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / First ' + Format(T.First()) + '|' + T."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Served_StoredWorksheet_View()
    var
        T: TestPage "PFN GC";
        X: Text;
    begin
        Seed.Lines('A', 3);
        L.Take();
        T.OpenView();
        X := 'open ' + L.Take();
        X += ' / Last ' + Format(T.Last()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Last ' + Format(T.Last()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Previous ' + Format(T.Previous()) + '|' + T."Line No.".Value() + '|' + L.Take();
        T.Filter.SetFilter("Line No.", '9');
        X += ' / Filter 9 -|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / First ' + Format(T.First()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Last ' + Format(T.Last()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        T.Filter.SetFilter("Line No.", '');
        X += ' / Filter  -|' + T."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Served_EmptyFilter_List()
    var
        T: TestPage "PFN More List";
        X: Text;
    begin
        Seed.Lines('A', 3);
        L.Take();
        T.OpenEdit();
        X := 'open ' + L.Take();
        T.Filter.SetFilter("Line No.", '9');
        X += ' / Filter 9 -|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / First ' + Format(T.First()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Last ' + Format(T.Last()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        T.Filter.SetFilter("Line No.", '');
        X += ' / Filter  -|' + T."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Served_EmptyFilter_PartEdit()
    var
        T: TestPage "PFN More Card";
        X: Text;
    begin
        Seed.Lines('A', 3);
        L.Take();
        T.OpenEdit();
        X := 'open ' + L.Take();
        T.Lines.Filter.SetFilter("Line No.", '9');
        X += ' / Filter 9 -|' + T.Lines."Line No.".Value() + '|' + L.Take();
        X += ' / First ' + Format(T.Lines.First()) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        X += ' / Last ' + Format(T.Lines.Last()) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Lines.Next()) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        T.Lines.Filter.SetFilter("Line No.", '');
        X += ' / Filter  -|' + T.Lines."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Kept_EmptyFilter_PartView()
    var
        T: TestPage "PFN More Card";
        X: Text;
    begin
        Seed.Lines('A', 3);
        L.Take();
        T.OpenView();
        X := 'open ' + L.Take();
        T.Lines.Filter.SetFilter("Line No.", '9');
        X += ' / Filter 9 -|' + T.Lines."Line No.".Value() + '|' + L.Take();
        X += ' / First ' + Format(T.Lines.First()) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        X += ' / Last ' + Format(T.Lines.Last()) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Kept_EmptyRangeFilter()
    var
        T: TestPage "PFN More List";
        X: Text;
    begin
        Seed.Lines('A', 3);
        L.Take();
        T.OpenEdit();
        X := 'open ' + L.Take();
        T.Filter.SetFilter("Line No.", '8..9');
        X += ' / Filter 8..9 -|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / First ' + Format(T.First()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Last ' + Format(T.Last()) + '|' + T."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Served_LastCountsTheLines()
    var
        T: TestPage "PFN GC";
        X: Text;
    begin
        Seed.Lines('A', 3);
        L.Take();
        T.OpenEdit();
        X := 'open ' + L.Take();
        X += ' / Last ' + Format(T.Last()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / First ' + Format(T.First()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Last ' + Format(T.Last()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Last ' + Format(T.Last()) + '|' + T."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Served_Part_LaterLast()
    var
        T: TestPage "PFN More Card";
        X: Text;
    begin
        Seed.Lines('A', 3);
        L.Take();
        T.OpenEdit();
        X := 'open ' + L.Take();
        X += ' / Last ' + Format(T.Lines.Last()) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        X += ' / First ' + Format(T.Lines.First()) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        X += ' / Last ' + Format(T.Lines.Last()) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        X += ' / Last ' + Format(T.Lines.Last()) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Served_Part_OneRow_Last()
    var
        T: TestPage "PFN Card";
        X: Text;
    begin
        Seed.Lines('A', 1);
        L.Take();
        T.OpenEdit();
        X := 'open ' + L.Take();
        X += ' / Last ' + Format(T.Lines.Last()) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        X += ' / First ' + Format(T.Lines.First()) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        X += ' / Last ' + Format(T.Lines.Last()) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Served_Part_OneRow_RowTriggers_Last()
    var
        T: TestPage "PFN More Card";
        X: Text;
    begin
        Seed.Lines('A', 1);
        L.Take();
        T.OpenEdit();
        X := 'open ' + L.Take();
        X += ' / Last ' + Format(T.Lines.Last()) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        X += ' / Last ' + Format(T.Lines.Last()) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Kept_Part_HostBackToOneRow()
    var
        T: TestPage "PFN More Card";
        X: Text;
    begin
        Seed.Lines('A', 3);
        Seed.Lines('B', 1);
        Seed.Lines('C', 2);
        L.Take();
        T.OpenEdit();
        X := 'open ' + L.Take();
        X += ' / HNext ' + Format(T.Next()) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        X += ' / HNext ' + Format(T.Next()) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        X += ' / First ' + Format(T.Lines.First()) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        X += ' / HPrevious ' + Format(T.Previous()) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Served_NineteenRows()
    var
        T: TestPage "PFN F";
        X: Text;
    begin
        Seed.Lines('A', 19);
        L.Take();
        T.OpenEdit();
        X := 'open ' + L.Take();
        X += ' / First ' + Format(T.First()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Last ' + Format(T.Last()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / First ' + Format(T.First()) + '|' + T."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Kept_TwentyRows()
    var
        T: TestPage "PFN F";
        X: Text;
    begin
        Seed.Lines('A', 20);
        L.Take();
        T.OpenEdit();
        X := 'open ' + L.Take();
        X += ' / First ' + Format(T.First()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Last ' + Format(T.Last()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / First ' + Format(T.First()) + '|' + T."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Kept_RefusedEntry()
    var
        T: TestPage "PFN More All";
        X: Text;
    begin
        Seed.Lines('A', 3);
        L.Take();
        T.OpenEdit();
        X := 'open ' + L.Take();
        asserterror T.Name.SetValue('BAD');
        X += ' / Bad -|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Last ' + Format(T.Last()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / First ' + Format(T.First()) + '|' + T."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Kept_HostWithTrigger()
    var
        T: TestPage "PFN More Host Trigger";
        X: Text;
    begin
        Seed.Lines('A', 3);
        Seed.Lines('B', 2);
        L.Take();
        T.OpenEdit();
        X := 'open ' + L.Take();
        X += ' / Next ' + Format(T.Lines.Next()) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Lines.Next()) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Lines.Next()) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        X += ' / Last ' + Format(T.Lines.Last()) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        X += ' / HNext ' + Format(T.Next()) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        X += ' / HPrevious ' + Format(T.Previous()) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Kept_PartWithoutSource()
    var
        T: TestPage "PFN More Two Parts";
        X: Text;
    begin
        Seed.Lines('A', 3);
        Seed.Lines('B', 2);
        L.Take();
        T.OpenEdit();
        X := 'open ' + L.Take();
        X += ' / Next ' + Format(T.Lines.Next()) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        X += ' / Last ' + Format(T.Lines.Last()) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        X += ' / HNext ' + Format(T.Next()) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Lines.Next()) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        X += ' / HPrevious ' + Format(T.Previous()) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Kept_SecondNew()
    var
        T: TestPage "PFN F";
        X: Text;
    begin
        Seed.Lines('A', 3);
        L.Take();
        T.OpenEdit();
        X := 'open ' + L.Take();
        T.New();
        X += ' / New -|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / First ' + Format(T.First()) + '|' + T."Line No.".Value() + '|' + L.Take();
        T.New();
        X += ' / New -|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / First ' + Format(T.First()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Served_OnModify_AllFour()
    var
        T: TestPage "PFN More All";
        X: Text;
    begin
        Seed.Lines('A', 3);
        L.Take();
        T.OpenEdit();
        X := 'open ' + L.Take();
        T.Name.SetValue('X');
        X += ' / Set X -|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Last ' + Format(T.Last()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / First ' + Format(T.First()) + '|' + T."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Kept_OnModify_RowTriggers()
    var
        T: TestPage "PFN More Modify";
        X: Text;
    begin
        Seed.Lines('A', 3);
        L.Take();
        T.OpenEdit();
        X := 'open ' + L.Take();
        T.Name.SetValue('X');
        X += ' / Set X -|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Last ' + Format(T.Last()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / First ' + Format(T.First()) + '|' + T."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Kept_TypedOnNewLine()
    var
        T: TestPage "PFN GC";
        X: Text;
    begin
        Seed.Lines('A', 3);
        L.Take();
        T.OpenEdit();
        X := 'open ' + L.Take();
        T.New();
        X += ' / New -|' + T."Line No.".Value() + '|' + L.Take();
        T.Name.SetValue('X');
        X += ' / Set X -|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / First ' + Format(T.First()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Served_EmptyFilterView_RowTriggers()
    var
        T: TestPage "PFN GC";
        X: Text;
    begin
        Seed.Lines('A', 3);
        L.Take();
        T.OpenView();
        X := 'open ' + L.Take();
        T.Filter.SetFilter("Line No.", '9');
        X += ' / filter -|' + T."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Flagged_Part_HostBackToOneRow_FindNext()
    var
        T: TestPage "PFN More Find Card";
        X: Text;
    begin
        Seed.Lines('A', 1);
        Seed.Lines('B', 0);
        L.Take();
        T.OpenEdit();
        X := 'open ' + L.Take();
        X += ' / HNext ' + Format(T.Next()) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        X += ' / HPrevious ' + Format(T.Previous()) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;
}
