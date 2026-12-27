codeunit 71100 "PFN Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        L: Codeunit "PFN Log";
        Seed: Codeunit "PFN Seed";

    [Test]
    procedure Served_FindPage_Edit()
    var
        T: TestPage "PFN F";
        X: Text;
    begin
        Seed.Lines('A', 3);
        L.Take();
        T.OpenEdit();
        X := 'open ' + L.Take();
        X += ' / First ' + Format(T.First()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / First ' + Format(T.First()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Last ' + Format(T.Last()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Last ' + Format(T.Last()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Previous ' + Format(T.Previous()) + '|' + T."Line No.".Value() + '|' + L.Take();
        T.Filter.SetFilter("Line No.", '2..3');
        X += ' / Filter ' + Format('-') + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / First ' + Format(T.First()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        T.Filter.SetFilter("Line No.", '');
        X += ' / Unfilter ' + Format('-') + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Served_FindPage_View()
    var
        T: TestPage "PFN F";
        X: Text;
    begin
        Seed.Lines('A', 3);
        L.Take();
        T.OpenView();
        X := 'open ' + L.Take();
        X += ' / First ' + Format(T.First()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / First ' + Format(T.First()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Last ' + Format(T.Last()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Last ' + Format(T.Last()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Previous ' + Format(T.Previous()) + '|' + T."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Served_NextOntoLineAndBack()
    var
        T: TestPage "PFN F";
        X: Text;
    begin
        Seed.Lines('A', 3);
        L.Take();
        T.OpenEdit();
        X := 'open ' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / First ' + Format(T.First()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Last ' + Format(T.Last()) + '|' + T."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Served_RowTriggersPage()
    var
        T: TestPage "PFN GC";
        X: Text;
    begin
        Seed.Lines('A', 3);
        L.Take();
        T.OpenEdit();
        X := 'open ' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / First ' + Format(T.First()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Last ' + Format(T.Last()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Last ' + Format(T.Last()) + '|' + T."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Served_Part_HostMove()
    var
        T: TestPage "PFN Card";
        X: Text;
    begin
        Seed.Lines('A', 3);
        Seed.Lines('B', 2);
        L.Take();
        T.OpenEdit();
        X := 'open ' + L.Take();
        X += ' / Next ' + Format(T.Lines.Next()) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Lines.Next()) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        X += ' / HNext ' + Format(T.Next()) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        X += ' / First ' + Format(T.Lines.First()) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        X += ' / HPrevious ' + Format(T.Previous()) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Lines.Next()) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Lines.Next()) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        X += ' / Last ' + Format(T.Lines.Last()) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Served_Part_HostThereAndBack()
    var
        T: TestPage "PFN Card";
        X: Text;
    begin
        Seed.Lines('A', 3);
        Seed.Lines('B', 2);
        L.Take();
        T.OpenEdit();
        X := 'open ' + L.Take();
        X += ' / HNext ' + Format(T.Next()) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        X += ' / HNext ' + Format(T.Next()) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        X += ' / HPrevious ' + Format(T.Previous()) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        X += ' / Previous ' + Format(T.Lines.Previous()) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Lines.Next()) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Served_NewOnFirstRow_First_Next()
    var
        T: TestPage "PFN F";
        X: Text;
    begin
        Seed.Lines('A', 3);
        L.Take();
        T.OpenEdit();
        X := 'open ' + L.Take();
        T.New();
        X += ' / New ' + Format('-') + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / First ' + Format(T.First()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Read ' + Format('-') + '|' + T."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Served_Temp_OpenOnFirstRow()
    var
        T: TestPage "PFN Temp";
        X: Text;
    begin
        L.Take();
        T.OpenEdit();
        X := 'open ' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / First ' + Format(T.First()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Last ' + Format(T.Last()) + '|' + T."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Served_NewBelowSecondRow()
    var
        T: TestPage "PFN F";
        X: Text;
    begin
        Seed.Lines('A', 3);
        L.Take();
        T.OpenEdit();
        X := 'open ' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        T.New();
        X += ' / New ' + Format('-') + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / First ' + Format(T.First()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Served_NewFirstNext_ThenNext()
    var
        T: TestPage "PFN F";
        X: Text;
    begin
        Seed.Lines('A', 3);
        L.Take();
        T.OpenEdit();
        X := 'open ' + L.Take();
        T.New();
        X += ' / New ' + Format('-') + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / First ' + Format(T.First()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Served_NewFirstNext_ThenPrevious()
    var
        T: TestPage "PFN F";
        X: Text;
    begin
        Seed.Lines('A', 3);
        L.Take();
        T.OpenEdit();
        X := 'open ' + L.Take();
        T.New();
        X += ' / New ' + Format('-') + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / First ' + Format(T.First()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Previous ' + Format(T.Previous()) + '|' + T."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Served_NewFirstNext_ThenLast()
    var
        T: TestPage "PFN F";
        X: Text;
    begin
        Seed.Lines('A', 3);
        L.Take();
        T.OpenEdit();
        X := 'open ' + L.Take();
        T.New();
        X += ' / New ' + Format('-') + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / First ' + Format(T.First()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Last ' + Format(T.Last()) + '|' + T."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Served_New_Last()
    var
        T: TestPage "PFN F";
        X: Text;
    begin
        Seed.Lines('A', 3);
        L.Take();
        T.OpenEdit();
        X := 'open ' + L.Take();
        T.New();
        X += ' / New ' + Format('-') + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Last ' + Format(T.Last()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Served_New_Previous()
    var
        T: TestPage "PFN F";
        X: Text;
    begin
        Seed.Lines('A', 3);
        L.Take();
        T.OpenEdit();
        X := 'open ' + L.Take();
        T.New();
        X += ' / New ' + Format('-') + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Previous ' + Format(T.Previous()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Served_NewFirst_Set_Next()
    var
        T: TestPage "PFN F";
        X: Text;
    begin
        Seed.Lines('A', 3);
        L.Take();
        T.OpenEdit();
        X := 'open ' + L.Take();
        T.New();
        X += ' / New ' + Format('-') + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / First ' + Format(T.First()) + '|' + T."Line No.".Value() + '|' + L.Take();
        T.Name.SetValue('X');
        X += ' / Set ' + Format('-') + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Served_NewFirst_HostCall_Next()
    var
        T: TestPage "PFN Card";
        X: Text;
    begin
        Seed.Lines('A', 3);
        Seed.Lines('B', 2);
        L.Take();
        T.OpenEdit();
        X := 'open ' + L.Take();
        T.Lines.New();
        X += ' / New ' + Format('-') + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        X += ' / First ' + Format(T.Lines.First()) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        X += ' / HNext ' + Format(T.Next()) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        X += ' / HPrevious ' + Format(T.Previous()) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Lines.Next()) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Served_LastReachedByNext_Last()
    var
        T: TestPage "PFN F";
        X: Text;
    begin
        Seed.Lines('A', 3);
        L.Take();
        T.OpenEdit();
        X := 'open ' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Last ' + Format(T.Last()) + '|' + T."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Served_LastReachedByPrevious_Last()
    var
        T: TestPage "PFN F";
        X: Text;
    begin
        Seed.Lines('A', 3);
        L.Take();
        T.OpenEdit();
        X := 'open ' + L.Take();
        X += ' / Last ' + Format(T.Last()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Previous ' + Format(T.Previous()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Last ' + Format(T.Last()) + '|' + T."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Kept_LastReachedByGoTo_Last()
    var
        T: TestPage "PFN F";
        X: Text;
    begin
        Seed.Lines('A', 3);
        L.Take();
        T.OpenEdit();
        X := 'open ' + L.Take();
        X += ' / GoTo ' + Format(T.GoToKey('A', 3)) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Last ' + Format(T.Last()) + '|' + T."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Served_OneRow_Last()
    var
        T: TestPage "PFN F";
        X: Text;
    begin
        Seed.Lines('A', 1);
        L.Take();
        T.OpenEdit();
        X := 'open ' + L.Take();
        X += ' / Last ' + Format(T.Last()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / First ' + Format(T.First()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Last ' + Format(T.Last()) + '|' + T."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Kept_NoInsert_Edit()
    var
        T: TestPage "PFN No Insert";
        X: Text;
    begin
        Seed.Lines('A', 3);
        L.Take();
        T.OpenEdit();
        X := 'open ' + L.Take();
        X += ' / First ' + Format(T.First()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / First ' + Format(T.First()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Last ' + Format(T.Last()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Last ' + Format(T.Last()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Previous ' + Format(T.Previous()) + '|' + T."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Kept_SkippingFind()
    var
        T: TestPage "PFN Skipping";
        X: Text;
    begin
        Seed.Lines('A', 3);
        L.Take();
        T.OpenEdit();
        X := 'open ' + L.Take();
        X += ' / First ' + Format(T.First()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / First ' + Format(T.First()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Last ' + Format(T.Last()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Last ' + Format(T.Last()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Previous ' + Format(T.Previous()) + '|' + T."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Kept_PageExtension()
    var
        T: TestPage "PFN Ext";
        X: Text;
    begin
        Seed.Lines('A', 3);
        L.Take();
        T.OpenEdit();
        X := 'open ' + L.Take();
        X += ' / First ' + Format(T.First()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / First ' + Format(T.First()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Last ' + Format(T.Last()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Last ' + Format(T.Last()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Previous ' + Format(T.Previous()) + '|' + T."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Kept_Subscriber()
    var
        T: TestPage "PFN Sub";
        X: Text;
    begin
        Seed.Lines('A', 3);
        L.Take();
        T.OpenEdit();
        X := 'open ' + L.Take();
        X += ' / First ' + Format(T.First()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / First ' + Format(T.First()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Last ' + Format(T.Last()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Last ' + Format(T.Last()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Previous ' + Format(T.Previous()) + '|' + T."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Kept_SourceTableView()
    var
        T: TestPage "PFN Viewed";
        X: Text;
    begin
        Seed.Lines('A', 3);
        L.Take();
        T.OpenEdit();
        X := 'open ' + L.Take();
        X += ' / First ' + Format(T.First()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / First ' + Format(T.First()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Last ' + Format(T.Last()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Last ' + Format(T.Last()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Previous ' + Format(T.Previous()) + '|' + T."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Kept_OnNewRecord()
    var
        T: TestPage "PFN NewRec";
        X: Text;
    begin
        Seed.Lines('A', 3);
        L.Take();
        T.OpenEdit();
        X := 'open ' + L.Take();
        X += ' / First ' + Format(T.First()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / First ' + Format(T.First()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Last ' + Format(T.Last()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Last ' + Format(T.Last()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Previous ' + Format(T.Previous()) + '|' + T."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Kept_OnOpenPageStored()
    var
        T: TestPage "PFN OpenStored";
        X: Text;
    begin
        Seed.Lines('A', 3);
        L.Take();
        T.OpenEdit();
        X := 'open ' + L.Take();
        X += ' / First ' + Format(T.First()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / First ' + Format(T.First()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Last ' + Format(T.Last()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Last ' + Format(T.Last()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Previous ' + Format(T.Previous()) + '|' + T."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Kept_OnAfterGetRecordAlone()
    var
        T: TestPage "PFN G Only";
        X: Text;
    begin
        Seed.Lines('A', 3);
        L.Take();
        T.OpenEdit();
        X := 'open ' + L.Take();
        X += ' / First ' + Format(T.First()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / First ' + Format(T.First()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Last ' + Format(T.Last()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Last ' + Format(T.Last()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Previous ' + Format(T.Previous()) + '|' + T."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Kept_OnNextRecordAlone()
    var
        T: TestPage "PFN N Only";
        X: Text;
    begin
        Seed.Lines('A', 3);
        L.Take();
        T.OpenEdit();
        X := 'open ' + L.Take();
        X += ' / First ' + Format(T.First()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / First ' + Format(T.First()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Last ' + Format(T.Last()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Last ' + Format(T.Last()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Previous ' + Format(T.Previous()) + '|' + T."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Kept_Descending()
    var
        T: TestPage "PFN F";
        X: Text;
    begin
        Seed.Lines('A', 3);
        L.Take();
        T.OpenEdit();
        X := 'open ' + L.Take();
        T.Filter.Ascending(false);
        X += ' / Descending ' + Format('-') + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / First ' + Format(T.First()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / First ' + Format(T.First()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Last ' + Format(T.Last()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Last ' + Format(T.Last()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Previous ' + Format(T.Previous()) + '|' + T."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Kept_OtherKey()
    var
        T: TestPage "PFN F";
        X: Text;
    begin
        Seed.Lines('A', 3);
        L.Take();
        T.OpenEdit();
        X := 'open ' + L.Take();
        T.Filter.SetCurrentKey(Name);
        X += ' / ByName ' + Format('-') + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / First ' + Format(T.First()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / First ' + Format(T.First()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Last ' + Format(T.Last()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Last ' + Format(T.Last()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Previous ' + Format(T.Previous()) + '|' + T."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Kept_Trap()
    var
        P: Page "PFN F";
        T: TestPage "PFN F";
        X: Text;
    begin
        Seed.Lines('A', 3);
        L.Take();
        T.Trap();
        P.Run();
        X := 'open ' + L.Take();
        X += ' / First ' + Format(T.First()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / First ' + Format(T.First()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Last ' + Format(T.Last()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Last ' + Format(T.Last()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Previous ' + Format(T.Previous()) + '|' + T."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Kept_FieldSearch_Edit()
    var
        T: TestPage "PFN F";
        X: Text;
    begin
        Seed.Lines('A', 3);
        L.Take();
        T.OpenEdit();
        X := 'open ' + L.Take();
        X += ' / FindFirst 2 ' + Format(T.FindFirstField(T."Line No.", 2)) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / FindNext 3 ' + Format(T.FindNextField(T."Line No.", 3)) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / FindPrevious 1 ' + Format(T.FindPreviousField(T."Line No.", 1)) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / FindFirst 1 ' + Format(T.FindFirstField(T."Line No.", 1)) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / FindNext 9 ' + Format(T.FindNextField(T."Line No.", 9)) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / FindFirst 9 ' + Format(T.FindFirstField(T."Line No.", 9)) + '|' + T."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Kept_FieldSearch_View()
    var
        T: TestPage "PFN F";
        X: Text;
    begin
        Seed.Lines('A', 3);
        L.Take();
        T.OpenView();
        X := 'open ' + L.Take();
        X += ' / FindFirst 2 ' + Format(T.FindFirstField(T."Line No.", 2)) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / FindNext 3 ' + Format(T.FindNextField(T."Line No.", 3)) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / FindPrevious 1 ' + Format(T.FindPreviousField(T."Line No.", 1)) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / FindFirst 1 ' + Format(T.FindFirstField(T."Line No.", 1)) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / FindNext 9 ' + Format(T.FindNextField(T."Line No.", 9)) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / FindFirst 9 ' + Format(T.FindFirstField(T."Line No.", 9)) + '|' + T."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Kept_FieldSearch_RowTriggers()
    var
        T: TestPage "PFN GC";
        X: Text;
    begin
        Seed.Lines('A', 3);
        L.Take();
        T.OpenEdit();
        X := 'open ' + L.Take();
        X += ' / FindFirst 2 ' + Format(T.FindFirstField(T."Line No.", 2)) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / FindNext 3 ' + Format(T.FindNextField(T."Line No.", 3)) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / FindPrevious 1 ' + Format(T.FindPreviousField(T."Line No.", 1)) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / FindFirst 9 ' + Format(T.FindFirstField(T."Line No.", 9)) + '|' + T."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Kept_LastSearch_Last()
    var
        T: TestPage "PFN F";
        X: Text;
    begin
        Seed.Lines('A', 3);
        L.Take();
        T.OpenEdit();
        T.Last();
        T.FindFirstField(T."Line No.", 3);
        L.Take();
        X := 'after the search';
        X += ' / Last ' + Format(T.Last()) + '|' + T."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Kept_Part_FieldSearch()
    var
        T: TestPage "PFN Card";
        X: Text;
    begin
        Seed.Lines('A', 3);
        Seed.Lines('B', 2);
        L.Take();
        T.OpenEdit();
        X := 'open ' + L.Take();
        X += ' / FindFirst 2 ' + Format(T.Lines.FindFirstField(T.Lines."Line No.", 2)) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        X += ' / FindNext 3 ' + Format(T.Lines.FindNextField(T.Lines."Line No.", 3)) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        X += ' / HFindNext B ' + Format(T.FindNextField(T."No.", 'B')) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        X += ' / HFindPrevious A ' + Format(T.FindPreviousField(T."No.", 'A')) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        X += ' / HFindFirst B ' + Format(T.FindFirstField(T."No.", 'B')) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Kept_Part_HostSearchFromNoRows()
    var
        T: TestPage "PFN Card";
        X: Text;
    begin
        Seed.Lines('A', 3);
        Seed.Lines('B', 0);
        L.Take();
        T.OpenView();
        X := 'open ' + L.Take();
        X += ' / HFindNext B ' + Format(T.FindNextField(T."No.", 'B')) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        X += ' / HFindPrevious A ' + Format(T.FindPreviousField(T."No.", 'A')) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Kept_Part_HostGoToKeyFromNoRows()
    var
        T: TestPage "PFN Card";
        X: Text;
    begin
        Seed.Lines('A', 3);
        Seed.Lines('B', 0);
        L.Take();
        T.OpenView();
        X := 'open ' + L.Take();
        X += ' / HGoToKey B ' + Format(T.GoToKey('B')) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        X += ' / HGoToKey A ' + Format(T.GoToKey('A')) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Kept_Part_HostUpdateOnNoRows()
    var
        T: TestPage "PFN Card";
        X: Text;
    begin
        Seed.Lines('A', 3);
        Seed.Lines('B', 0);
        L.Take();
        T.OpenView();
        X := 'open ' + L.Take();
        X += ' / HNext ' + Format(T.Next()) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        T.Refresh.Invoke();
        X += ' / HUpdate ' + T.Lines."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Kept_Part_HostGoToKeyBack()
    var
        T: TestPage "PFN Card";
        X: Text;
    begin
        Seed.Lines('A', 3);
        Seed.Lines('B', 2);
        L.Take();
        T.OpenEdit();
        X := 'open ' + L.Take();
        X += ' / HGoToKey B ' + Format(T.GoToKey('B')) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        X += ' / HGoToKey A ' + Format(T.GoToKey('A')) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Kept_Part_HostGoToRecordFromNoRows()
    var
        H: Record "PFN Head";
        T: TestPage "PFN Card";
        X: Text;
    begin
        Seed.Lines('A', 3);
        Seed.Lines('B', 0);
        L.Take();
        T.OpenView();
        X := 'open ' + L.Take();
        H.Get('B');
        X += ' / HGoToRecord B ' + Format(T.GoToRecord(H)) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        H.Get('A');
        X += ' / HGoToRecord A ' + Format(T.GoToRecord(H)) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    procedure Kept_Part_HostGoToRecordBack()
    var
        H: Record "PFN Head";
        T: TestPage "PFN Card";
        X: Text;
    begin
        Seed.Lines('A', 3);
        Seed.Lines('B', 2);
        L.Take();
        T.OpenEdit();
        X := 'open ' + L.Take();
        H.Get('B');
        X += ' / HGoToRecord B ' + Format(T.GoToRecord(H)) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        H.Get('A');
        X += ' / HGoToRecord A ' + Format(T.GoToRecord(H)) + '|' + T.Lines."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;

    [Test]
    [HandlerFunctions('ModalF')]
    procedure Kept_RunModal()
    var
        P: Page "PFN F";
    begin
        Seed.Lines('A', 3);
        L.Take();
        P.RunModal();
    end;

    [ModalPageHandler]
    procedure ModalF(var T: TestPage "PFN F")
    var
        X: Text;
    begin
        X := 'open ' + L.Take();
        X += ' / First ' + Format(T.First()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Next ' + Format(T.Next()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / First ' + Format(T.First()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Last ' + Format(T.Last()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Last ' + Format(T.Last()) + '|' + T."Line No.".Value() + '|' + L.Take();
        X += ' / Previous ' + Format(T.Previous()) + '|' + T."Line No.".Value() + '|' + L.Take();
        Error(X);
    end;
}
