codeunit 71103 "PFN Long Tests"
{
    // Kept: each test shows its whole walk, and the walk is main's.
    Subtype = Test;
    TestPermissions = Disabled;

    var
        L: Codeunit "PFN Log";
        Lines: Codeunit "PFN Seed";

    [Test]
    procedure Kept_Part21Lines_Find_Edit()
    var
        T: TestPage "PFN Back CPFGC";
        X: Text;
        A: Text;
    begin
        Lines.Lines('A', 21);
        Lines.Lines('B', 0);
        L.Take();
        T.OpenEdit();
        X := 'open ' + L.Take();
        A := Format(T.Next());
        X += ' / 01 Next() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        A := Format(T.First());
        X += ' / 02 First() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        A := Format(T.Lines.Previous());
        X += ' / 03 Lines.Previous() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        A := Format(T.Lines.First());
        X += ' / 04 Lines.First() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        A := Format(T.Lines.Next());
        X += ' / 05 Lines.Next() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        A := Format(T.Lines.Last());
        X += ' / 06 Lines.Last() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Kept_Part21Lines_Find_View()
    var
        T: TestPage "PFN Back CPFGC";
        X: Text;
        A: Text;
    begin
        Lines.Lines('A', 21);
        Lines.Lines('B', 0);
        L.Take();
        T.OpenView();
        X := 'open ' + L.Take();
        A := Format(T.Next());
        X += ' / 01 Next() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        A := Format(T.First());
        X += ' / 02 First() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        A := Format(T.Lines.Previous());
        X += ' / 03 Lines.Previous() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        A := Format(T.Lines.First());
        X += ' / 04 Lines.First() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        A := Format(T.Lines.Next());
        X += ' / 05 Lines.Next() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        A := Format(T.Lines.Last());
        X += ' / 06 Lines.Last() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Kept_Part40Lines_Find_Edit()
    var
        T: TestPage "PFN Back CPFGC";
        X: Text;
        A: Text;
    begin
        Lines.Lines('A', 40);
        Lines.Lines('B', 0);
        L.Take();
        T.OpenEdit();
        X := 'open ' + L.Take();
        A := Format(T.Next());
        X += ' / 01 Next() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        A := Format(T.First());
        X += ' / 02 First() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        A := Format(T.Lines.Previous());
        X += ' / 03 Lines.Previous() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        A := Format(T.Lines.First());
        X += ' / 04 Lines.First() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        A := Format(T.Lines.Next());
        X += ' / 05 Lines.Next() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        A := Format(T.Lines.Last());
        X += ' / 06 Lines.Last() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Kept_Part40Lines_Find_View()
    var
        T: TestPage "PFN Back CPFGC";
        X: Text;
        A: Text;
    begin
        Lines.Lines('A', 40);
        Lines.Lines('B', 0);
        L.Take();
        T.OpenView();
        X := 'open ' + L.Take();
        A := Format(T.Next());
        X += ' / 01 Next() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        A := Format(T.First());
        X += ' / 02 First() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        A := Format(T.Lines.Previous());
        X += ' / 03 Lines.Previous() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        A := Format(T.Lines.First());
        X += ' / 04 Lines.First() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        A := Format(T.Lines.Next());
        X += ' / 05 Lines.Next() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        A := Format(T.Lines.Last());
        X += ' / 06 Lines.Last() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Kept_Part21Lines_All_Edit()
    var
        T: TestPage "PFN Back CPAll";
        X: Text;
        A: Text;
    begin
        Lines.Lines('A', 21);
        Lines.Lines('B', 0);
        L.Take();
        T.OpenEdit();
        X := 'open ' + L.Take();
        A := Format(T.Next());
        X += ' / 01 Next() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        A := Format(T.First());
        X += ' / 02 First() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        A := Format(T.Lines.Previous());
        X += ' / 03 Lines.Previous() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        A := Format(T.Lines.First());
        X += ' / 04 Lines.First() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        A := Format(T.Lines.Next());
        X += ' / 05 Lines.Next() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        A := Format(T.Lines.Last());
        X += ' / 06 Lines.Last() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Kept_Part21Lines_All_View()
    var
        T: TestPage "PFN Back CPAll";
        X: Text;
        A: Text;
    begin
        Lines.Lines('A', 21);
        Lines.Lines('B', 0);
        L.Take();
        T.OpenView();
        X := 'open ' + L.Take();
        A := Format(T.Next());
        X += ' / 01 Next() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        A := Format(T.First());
        X += ' / 02 First() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        A := Format(T.Lines.Previous());
        X += ' / 03 Lines.Previous() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        A := Format(T.Lines.First());
        X += ' / 04 Lines.First() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        A := Format(T.Lines.Next());
        X += ' / 05 Lines.Next() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        A := Format(T.Lines.Last());
        X += ' / 06 Lines.Last() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Kept_Part40Lines_All_Edit()
    var
        T: TestPage "PFN Back CPAll";
        X: Text;
        A: Text;
    begin
        Lines.Lines('A', 40);
        Lines.Lines('B', 0);
        L.Take();
        T.OpenEdit();
        X := 'open ' + L.Take();
        A := Format(T.Next());
        X += ' / 01 Next() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        A := Format(T.First());
        X += ' / 02 First() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        A := Format(T.Lines.Previous());
        X += ' / 03 Lines.Previous() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        A := Format(T.Lines.First());
        X += ' / 04 Lines.First() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        A := Format(T.Lines.Next());
        X += ' / 05 Lines.Next() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        A := Format(T.Lines.Last());
        X += ' / 06 Lines.Last() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Kept_Part40Lines_All_View()
    var
        T: TestPage "PFN Back CPAll";
        X: Text;
        A: Text;
    begin
        Lines.Lines('A', 40);
        Lines.Lines('B', 0);
        L.Take();
        T.OpenView();
        X := 'open ' + L.Take();
        A := Format(T.Next());
        X += ' / 01 Next() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        A := Format(T.First());
        X += ' / 02 First() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        A := Format(T.Lines.Previous());
        X += ' / 03 Lines.Previous() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        A := Format(T.Lines.First());
        X += ' / 04 Lines.First() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        A := Format(T.Lines.Next());
        X += ' / 05 Lines.Next() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        A := Format(T.Lines.Last());
        X += ' / 06 Lines.Last() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Kept_TempPartOwnFilter_Edit()
    var
        T: TestPage "PFN Own Filter Card";
        X: Text;
        A: Text;
    begin
        Lines.Lines('A', 0);
        L.Take();
        T.OpenEdit();
        X := 'open ' + L.Take();
        A := Format(T.Lines.First());
        X += ' / 01 Lines.First() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        A := Format(T.Lines.Next());
        X += ' / 02 Lines.Next() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        A := Format(T.Lines.Previous());
        X += ' / 03 Lines.Previous() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        A := Format(T.Lines.Last());
        X += ' / 04 Lines.Last() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        A := Format(T.Lines.Previous());
        X += ' / 05 Lines.Previous() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        A := Format(T.Lines.Next());
        X += ' / 06 Lines.Next() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        A := Format(T.Lines.First());
        X += ' / 07 Lines.First() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Kept_TempPartOwnFilter_View()
    var
        T: TestPage "PFN Own Filter Card";
        X: Text;
        A: Text;
    begin
        Lines.Lines('A', 0);
        L.Take();
        T.OpenView();
        X := 'open ' + L.Take();
        A := Format(T.Lines.First());
        X += ' / 01 Lines.First() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        A := Format(T.Lines.Next());
        X += ' / 02 Lines.Next() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        A := Format(T.Lines.Previous());
        X += ' / 03 Lines.Previous() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        A := Format(T.Lines.Last());
        X += ' / 04 Lines.Last() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        A := Format(T.Lines.Previous());
        X += ' / 05 Lines.Previous() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        A := Format(T.Lines.Next());
        X += ' / 06 Lines.Next() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        A := Format(T.Lines.First());
        X += ' / 07 Lines.First() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Kept_TempPartGroupFilter_Edit()
    var
        T: TestPage "PFN Group Filter Card";
        X: Text;
        A: Text;
    begin
        Lines.Lines('A', 0);
        L.Take();
        T.OpenEdit();
        X := 'open ' + L.Take();
        // The page sets its group 2 filter on row 2, so it is on the source when the test filters.
        A := Format(T.Lines.Next());
        X += ' / 00 Lines.Next() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        T.Lines.Filter.SetFilter("Line No.", '1..3');
        X += ' / 00 Lines.SetFilter |' + T.Lines."Line No.".Value() + '|' + L.Take();
        A := Format(T.Lines.First());
        X += ' / 01 Lines.First() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        A := Format(T.Lines.Next());
        X += ' / 02 Lines.Next() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        A := Format(T.Lines.Previous());
        X += ' / 03 Lines.Previous() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        A := Format(T.Lines.Last());
        X += ' / 04 Lines.Last() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        A := Format(T.Lines.Previous());
        X += ' / 05 Lines.Previous() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        A := Format(T.Lines.Next());
        X += ' / 06 Lines.Next() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        A := Format(T.Lines.First());
        X += ' / 07 Lines.First() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Kept_TempPartGroupFilter_View()
    var
        T: TestPage "PFN Group Filter Card";
        X: Text;
        A: Text;
    begin
        Lines.Lines('A', 0);
        L.Take();
        T.OpenView();
        X := 'open ' + L.Take();
        // The page sets its group 2 filter on row 2, so it is on the source when the test filters.
        A := Format(T.Lines.Next());
        X += ' / 00 Lines.Next() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        T.Lines.Filter.SetFilter("Line No.", '1..3');
        X += ' / 00 Lines.SetFilter |' + T.Lines."Line No.".Value() + '|' + L.Take();
        A := Format(T.Lines.First());
        X += ' / 01 Lines.First() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        A := Format(T.Lines.Next());
        X += ' / 02 Lines.Next() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        A := Format(T.Lines.Previous());
        X += ' / 03 Lines.Previous() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        A := Format(T.Lines.Last());
        X += ' / 04 Lines.Last() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        A := Format(T.Lines.Previous());
        X += ' / 05 Lines.Previous() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        A := Format(T.Lines.Next());
        X += ' / 06 Lines.Next() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        A := Format(T.Lines.First());
        X += ' / 07 Lines.First() ' + A + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;
}
