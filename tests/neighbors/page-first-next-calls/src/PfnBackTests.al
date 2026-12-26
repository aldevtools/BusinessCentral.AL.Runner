codeunit 71102 "PFN Back Tests"
{
    // Every test passes when the whole walk is BC's text (BC 28.5 standalone run) and shows its own text when it is not.
    Subtype = Test;
    TestPermissions = Disabled;

    var
        L: Codeunit "PFN Log";

    /// Walk CPFN_Edit_H20b of the BC run.
    [Test]
    procedure Back20_FindNext_Edit()
    var
        X: Text;
        A: Text;
        T: TestPage "PFN Back CPFN";
    begin
        Seed(true, 20);
        L.Take();
        T.OpenEdit();
        X := 'open ' + L.Take();
        A := Format(T.Next());
        X += '/01 HNext ' + A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take();
        A := Format(T.First());
        X += '/02 HFirst ' + A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take();
        A := Format(T.Lines.Last());
        X += '/03 Last ' + A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take();
        A := Format(T.Lines.Previous());
        X += '/04 Previous ' + A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take();
        A := Format(T.Lines.Last());
        X += '/05 Last ' + A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take();
        A := Format(T.Lines.Next());
        X += '/06 Next ' + A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take();
        A := Format(T.Lines.Next());
        X += '/07 Next ' + A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take();
        A := Format(T.Lines.First());
        X += '/08 First ' + A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take();
        T.Close();
        X += '/close ' + L.Take();
        Check(X, 'open F=><:1;N1=1:2;N1=1:3;N1=1:4;N1=1:5;N1=1:6;N1=1:7;N1=1:8;N1=1:9;N1=1:10;N1=1:11;N1=1:12;N1=1:13;N1=1:14;N1=1:15;N1=1:16;N1=1:17;N1=1:18;N1=1:19;N1' +
            '=1:20;N-1=0:1;/01 HNext Yes|0||F=><:1;/02 HFirst Yes|20|A20|F=><:20;N1=0:20;N-1=-1:19;N-1=-1:18;N-1=-1:17;N-1=-1:16;N-1=-1:15;N-1=-1:14;N-1=-1:13;N-1=' +
            '-1:12;N-1=-1:11;N-1=-1:10;N-1=-1:9;N-1=-1:8;N-1=-1:7;N-1=-1:6;N-1=-1:5;N-1=-1:4;N-1=-1:3;N-1=-1:2;N-1=-1:1;N-1=0:1;/03 Last Yes|20|A20|/04 Previous Ye' +
            's|19|A19|/05 Last Yes|20|A20|/06 Next Yes|0||/07 Next No|0||/08 First Yes|1|A1|/close ');
    end;

    /// Walk CPF_View_H20f of the BC run.
    [Test]
    procedure Back20_Find_View_Filter()
    var
        X: Text;
        A: Text;
        T: TestPage "PFN Back CPF";
    begin
        Seed(true, 20);
        L.Take();
        T.OpenView();
        X := 'open ' + L.Take();
        A := Format(T.Lines.Last());
        X += '/01 Last ' + A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take();
        A := Format(T.Next());
        X += '/02 HNext ' + A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take();
        A := Format(T.First());
        X += '/03 HFirst ' + A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take();
        T.Lines.Filter.SetFilter("Line No.", '2..3');
        A := '-';
        X += '/04 Filter 2..3 ' + A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take();
        A := Format(T.Lines.Next());
        X += '/05 Next ' + A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take();
        T.Lines.Filter.SetFilter("Line No.", '');
        A := '-';
        X += '/06 Filter ' + A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take();
        A := Format(T.Lines.Last());
        X += '/07 Last ' + A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take();
        T.Close();
        X += '/close ' + L.Take();
        Check(X, 'open F=><:1;/01 Last Yes|20|A20|/02 HNext Yes|||F=><:1;/03 HFirst Yes|20|A20|F=><:20;/04 Filter 2..3 -|2|A2|F-:2;/05 Next Yes|3|A3|/06 Filter -|1|A1|F' +
            '-:1;/07 Last Yes|20|A20|/close ');
    end;

    /// Walk CPFGC_View_H20c of the BC run.
    [Test]
    procedure Back20_FindRows_View()
    var
        X: Text;
        A: Text;
        T: TestPage "PFN Back CPFGC";
    begin
        Seed(true, 20);
        L.Take();
        T.OpenView();
        X := 'open ' + L.Take();
        A := Format(T.Next());
        X += '/01 HNext ' + A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take();
        A := Format(T.First());
        X += '/02 HFirst ' + A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take();
        A := Format(T.Lines.Next());
        X += '/03 Next ' + A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take();
        A := Format(T.Lines.Next());
        X += '/04 Next ' + A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take();
        A := Format(T.Lines.Previous());
        X += '/05 Previous ' + A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take();
        A := Format(T.Lines.Previous());
        X += '/06 Previous ' + A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take();
        A := Format(T.Lines.First());
        X += '/07 First ' + A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take();
        T.Close();
        X += '/close ' + L.Take();
        Check(X, 'open F=><:1;G:1;G:2;G:3;G:4;G:5;G:6;G:7;G:8;G:9;G:10;G:11;G:12;G:13;G:14;G:15;G:16;G:17;G:18;G:19;G:20;G:1;F=:1;G:1;C:1;/01 HNext Yes|||F=><:1;C:0;/02' +
            ' HFirst Yes|20|A20|F=><:20;G:20;G:19;G:18;G:17;G:16;G:15;G:14;G:13;G:12;G:11;G:10;G:9;G:8;G:7;G:6;G:5;G:4;G:3;G:2;G:1;G:20;F=:20;G:20;C:20;/03 Next No' +
            '|20|A20|/04 Next No|20|A20|/05 Previous Yes|19|A19|G:19;F=:19;G:19;C:19;/06 Previous Yes|18|A18|G:18;F=:18;G:18;C:18;/07 First Yes|1|A1|G:1;F=:1;G:1;C' +
            ':1;/close ');
    end;

    /// Walk CPAll_View_H20c of the BC run.
    [Test]
    procedure Back20_All_View()
    var
        X: Text;
        A: Text;
        T: TestPage "PFN Back CPAll";
    begin
        Seed(true, 20);
        L.Take();
        T.OpenView();
        X := 'open ' + L.Take();
        A := Format(T.Next());
        X += '/01 HNext ' + A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take();
        A := Format(T.First());
        X += '/02 HFirst ' + A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take();
        A := Format(T.Lines.Next());
        X += '/03 Next ' + A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take();
        A := Format(T.Lines.Next());
        X += '/04 Next ' + A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take();
        A := Format(T.Lines.Previous());
        X += '/05 Previous ' + A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take();
        A := Format(T.Lines.Previous());
        X += '/06 Previous ' + A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take();
        A := Format(T.Lines.First());
        X += '/07 First ' + A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take();
        T.Close();
        X += '/close ' + L.Take();
        Check(X, 'open F=><:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=1:4;G:4;N1=1:5;G:5;N1=1:6;G:6;N1=1:7;G:7;N1=1:8;G:8;N1=1:9;G:9;N1=1:10;G:10;N1=1:11;G:11;N1=1:12;G:12;N1=1:13' +
            ';G:13;N1=1:14;G:14;N1=1:15;G:15;N1=1:16;G:16;N1=1:17;G:17;N1=1:18;G:18;N1=1:19;G:19;N1=1:20;G:20;G:1;N-1=0:1;F=:1;G:1;C:1;/01 HNext Yes|||F=><:1;C:0;/' +
            '02 HFirst Yes|20|A20|F=><:20;G:20;N1=0:20;N-1=-1:19;G:19;N-1=-1:18;G:18;N-1=-1:17;G:17;N-1=-1:16;G:16;N-1=-1:15;G:15;N-1=-1:14;G:14;N-1=-1:13;G:13;N-1' +
            '=-1:12;G:12;N-1=-1:11;G:11;N-1=-1:10;G:10;N-1=-1:9;G:9;N-1=-1:8;G:8;N-1=-1:7;G:7;N-1=-1:6;G:6;N-1=-1:5;G:5;N-1=-1:4;G:4;N-1=-1:3;G:3;N-1=-1:2;G:2;N-1=' +
            '-1:1;G:1;N-1=0:1;G:20;F=:20;G:20;C:20;/03 Next No|20|A20|/04 Next No|20|A20|/05 Previous Yes|19|A19|G:19;F=:19;G:19;C:19;/06 Previous Yes|18|A18|G:18;' +
            'F=:18;G:18;C:18;/07 First Yes|1|A1|G:1;F=:1;G:1;C:1;/close ');
    end;

    /// Walk LDFGCbE_Edit_m of the BC run.
    [Test]
    procedure FindBranchOnEqual_FindRows_Edit()
    var
        X: Text;
        A: Text;
        T: TestPage "PFN Back LDFGCbE";
    begin
        Seed(false, 3);
        L.Take();
        T.OpenEdit();
        X := 'open ' + L.Take();
        A := Format(T.First());
        X += '/01 First ' + A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored();
        A := Format(T.Next());
        X += '/02 Next ' + A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored();
        A := Format(T.Next());
        X += '/03 Next ' + A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored();
        A := Format(T.Next());
        X += '/04 Next ' + A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored();
        A := Format(T.Previous());
        X += '/05 Previous ' + A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored();
        A := Format(T.Last());
        X += '/06 Last ' + A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored();
        A := Format(T.Last());
        X += '/07 Last ' + A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored();
        A := Format(T.Previous());
        X += '/08 Previous ' + A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored();
        A := Format(T.First());
        X += '/09 First ' + A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored();
        T.Close();
        X += '/close ' + L.Take();
        Check(X, 'open F=><:1;G:1;G:2;G:3;G:1;F=:3;G:3;C:3;G:2;F=:3;G:3;C:3;F=:3;G:3;C:3;/01 First Yes|3|A3||1=A1,2=A2,3=A3,/02 Next Yes|0||C:0;|1=A1,2=A2,3=A3,/03 Next' +
            ' No|0|||1=A1,2=A2,3=A3,/04 Next No|0|||1=A1,2=A2,3=A3,/05 Previous Yes|3|A3|G:3;F=:3;G:3;C:3;|1=A1,2=A2,3=A3,/06 Last Yes|3|A3|C:0;C:0;G:3;F=:3;G:3;C:' +
            '3;|1=A1,2=A2,3=A3,/07 Last Yes|3|A3|C:0;C:0;C:0;G:3;F=:3;G:3;C:3;|1=A1,2=A2,3=A3,/08 Previous No|3|A3||1=A1,2=A2,3=A3,/09 First Yes|3|A3||1=A1,2=A2,3=' +
            'A3,/close ');
    end;

    /// Walk LDAllbE_View_f of the BC run.
    [Test]
    procedure FindBranchOnEqual_All_View_Filter()
    var
        X: Text;
        A: Text;
        T: TestPage "PFN Back LDAllbE";
    begin
        Seed(false, 3);
        L.Take();
        T.OpenView();
        X := 'open ' + L.Take();
        T.Filter.SetFilter("Line No.", '2..3');
        A := '-';
        X += '/01 Filter 2..3 ' + A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored();
        A := Format(T.First());
        X += '/02 First ' + A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored();
        A := Format(T.Next());
        X += '/03 Next ' + A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored();
        A := Format(T.Previous());
        X += '/04 Previous ' + A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored();
        A := Format(T.Last());
        X += '/05 Last ' + A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored();
        T.Filter.SetFilter("Line No.", '2');
        A := '-';
        X += '/06 Filter 2 ' + A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored();
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        X += '/07 Filter ' + A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored();
        A := Format(T.Next());
        X += '/08 Next ' + A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored();
        A := Format(T.Last());
        X += '/09 Last ' + A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored();
        T.Close();
        X += '/close ' + L.Take();
        Check(X, 'open F=><:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;N-1=0:1;F=:3;G:3;C:3;G:2;F=:3;G:3;C:3;F=:3;G:3;C:3;/01 Filter 2..3 -|3|A3|F-:2;G:2;N1=1:3;G:3;N1=0:3;' +
            'G:2;F=:3;G:3;C:3;F=:3;G:3;C:3;|1=A1,2=A2,3=A3,/02 First Yes|3|A3||1=A1,2=A2,3=A3,/03 Next No|3|A3||1=A1,2=A2,3=A3,/04 Previous No|3|A3||1=A1,2=A2,3=A3' +
            ',/05 Last Yes|3|A3||1=A1,2=A2,3=A3,/06 Filter 2 -|2|A2|F-:2;G:2;N1=0:2;F=:2;G:2;C:2;|1=A1,2=A2,3=A3,/07 Filter -|3|A3|F-:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N' +
            '1=0:3;G:1;F=:3;G:3;C:3;G:2;F=:3;G:3;C:3;F=:3;G:3;C:3;|1=A1,2=A2,3=A3,/08 Next No|3|A3||1=A1,2=A2,3=A3,/09 Last Yes|3|A3||1=A1,2=A2,3=A3,/close ');
    end;

    /// Walk CPFGC_Edit_O1a of the BC run.
    [Test]
    procedure PartOneRow_Edit_LastAfterNext()
    var
        X: Text;
        A: Text;
        T: TestPage "PFN Back CPFGC";
    begin
        Seed(true, 1);
        L.Take();
        T.OpenEdit();
        X := 'open ' + L.Take();
        A := Format(T.Lines.Next());
        X += '/01 Next ' + A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take();
        A := Format(T.Lines.Previous());
        X += '/02 Previous ' + A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take();
        A := Format(T.Lines.Last());
        X += '/03 Last ' + A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take();
        A := Format(T.Lines.Last());
        X += '/04 Last ' + A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take();
        A := Format(T.Lines.First());
        X += '/05 First ' + A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take();
        A := Format(T.Lines.Last());
        X += '/06 Last ' + A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take();
        T.Close();
        X += '/close ' + L.Take();
        Check(X, 'open F=><:1;G:1;F=:1;G:1;C:1;/01 Next Yes|0||C:0;/02 Previous Yes|1|A1|G:1;F=:1;G:1;C:1;/03 Last Yes|1|A1|C:0;C:0;G:1;F=:1;G:1;C:1;/04 Last Yes|1|A1|C' +
            ':0;C:0;C:0;G:1;F=:1;G:1;C:1;/05 First Yes|1|A1|/06 Last Yes|1|A1|C:0;C:0;C:0;C:0;G:1;F=:1;G:1;C:1;/close ');
    end;

    /// Walk CPFGC_Edit_O1d of the BC run.
    [Test]
    procedure PartOneRow_Edit_FirstLast()
    var
        X: Text;
        A: Text;
        T: TestPage "PFN Back CPFGC";
    begin
        Seed(true, 1);
        L.Take();
        T.OpenEdit();
        X := 'open ' + L.Take();
        A := Format(T.Lines.Next());
        X += '/01 Next ' + A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take();
        A := Format(T.Lines.Last());
        X += '/02 Last ' + A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take();
        A := Format(T.Lines.Last());
        X += '/03 Last ' + A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take();
        T.Close();
        X += '/close ' + L.Take();
        Check(X, 'open F=><:1;G:1;F=:1;G:1;C:1;/01 Next Yes|0||C:0;/02 Last Yes|1|A1|C:0;C:0;G:1;F=:1;G:1;C:1;/03 Last Yes|1|A1|C:0;C:0;C:0;G:1;F=:1;G:1;C:1;/close ');
    end;

    /// Walk CPFGC_Edit_O3b of the BC run.
    [Test]
    procedure PartOneRowByFilter_Edit()
    var
        X: Text;
        A: Text;
        T: TestPage "PFN Back CPFGC";
    begin
        Seed(true, 3);
        L.Take();
        T.OpenEdit();
        X := 'open ' + L.Take();
        T.Lines.Filter.SetFilter("Line No.", '2');
        A := '-';
        X += '/01 Filter 2 ' + A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take() + '|' + Stored();
        A := Format(T.Lines.Next());
        X += '/02 Next ' + A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take() + '|' + Stored();
        A := Format(T.Lines.Previous());
        X += '/03 Previous ' + A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take() + '|' + Stored();
        A := Format(T.Lines.Next());
        X += '/04 Next ' + A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take() + '|' + Stored();
        A := Format(T.Lines.Previous());
        X += '/05 Previous ' + A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take() + '|' + Stored();
        A := Format(T.Lines.Last());
        X += '/06 Last ' + A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take() + '|' + Stored();
        A := Format(T.Lines.Last());
        X += '/07 Last ' + A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take() + '|' + Stored();
        T.Close();
        X += '/close ' + L.Take();
        Check(X, 'open F=><:1;G:1;G:2;G:3;G:1;F=:1;G:1;C:1;/01 Filter 2 -|2|A2|F-:2;G:2;F=:2;G:2;C:2;|1=A1,2=A2,3=A3,/02 Next Yes|2||C:2;|1=A1,2=A2,3=A3,/03 Previous Ye' +
            's|2|A2|F=:2;G:2;C:2;|1=A1,2=A2,3=A3,/04 Next Yes|2||C:2;|1=A1,2=A2,3=A3,/05 Previous Yes|2|A2|F=:2;G:2;C:2;|1=A1,2=A2,3=A3,/06 Last Yes|2|A2|C:2;C:2;F' +
            '=:2;G:2;C:2;|1=A1,2=A2,3=A3,/07 Last Yes|2|A2|C:2;C:2;C:2;F=:2;G:2;C:2;|1=A1,2=A2,3=A3,/close ');
    end;

    /// Walk CPAll_Edit_O1a of the BC run.
    [Test]
    procedure PartOneRow_All_Edit()
    var
        X: Text;
        A: Text;
        T: TestPage "PFN Back CPAll";
    begin
        Seed(true, 1);
        L.Take();
        T.OpenEdit();
        X := 'open ' + L.Take();
        A := Format(T.Lines.Next());
        X += '/01 Next ' + A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take();
        A := Format(T.Lines.Previous());
        X += '/02 Previous ' + A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take();
        A := Format(T.Lines.Last());
        X += '/03 Last ' + A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take();
        A := Format(T.Lines.Last());
        X += '/04 Last ' + A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take();
        A := Format(T.Lines.First());
        X += '/05 First ' + A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take();
        A := Format(T.Lines.Last());
        X += '/06 Last ' + A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take();
        T.Close();
        X += '/close ' + L.Take();
        Check(X, 'open F=><:1;G:1;N1=0:1;N-1=0:1;F=:1;G:1;C:1;/01 Next Yes|0||C:0;/02 Previous Yes|1|A1|G:1;F=:1;G:1;C:1;/03 Last Yes|1|A1|C:0;C:0;G:1;F=:1;G:1;C:1;/04 ' +
            'Last Yes|1|A1|C:0;C:0;C:0;G:1;F=:1;G:1;C:1;/05 First Yes|1|A1|/06 Last Yes|1|A1|C:0;C:0;C:0;C:0;G:1;F=:1;G:1;C:1;/close ');
    end;

    /// Walk CPFGC_Edit_Re of the BC run.
    [Test]
    procedure PartOneRowByRange_Edit()
    var
        X: Text;
        A: Text;
        T: TestPage "PFN Back CPFGC";
    begin
        Seed(true, 3);
        L.Take();
        T.OpenEdit();
        X := 'open ' + L.Take();
        T.Lines.Filter.SetFilter("Line No.", '3..9');
        A := '-';
        X += '/01 Filter 3..9 ' + A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take() + '|' + Stored();
        A := Format(T.Lines.Next());
        X += '/02 Next ' + A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take() + '|' + Stored();
        A := Format(T.Lines.Previous());
        X += '/03 Previous ' + A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take() + '|' + Stored();
        A := Format(T.Lines.Last());
        X += '/04 Last ' + A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take() + '|' + Stored();
        A := Format(T.Lines.Next());
        X += '/05 Next ' + A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take() + '|' + Stored();
        A := Format(T.Lines.First());
        X += '/06 First ' + A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take() + '|' + Stored();
        T.Close();
        X += '/close ' + L.Take();
        Check(X, 'open F=><:1;G:1;G:2;G:3;G:1;F=:1;G:1;C:1;/01 Filter 3..9 -|3|A3|F-:3;G:3;F=:3;G:3;C:3;|1=A1,2=A2,3=A3,/02 Next Yes|0||C:0;|1=A1,2=A2,3=A3,/03 Previous' +
            ' Yes|3|A3|G:3;F=:3;G:3;C:3;|1=A1,2=A2,3=A3,/04 Last Yes|3|A3|C:0;C:0;G:3;F=:3;G:3;C:3;|1=A1,2=A2,3=A3,/05 Next Yes|0||C:0;|1=A1,2=A2,3=A3,/06 First Ye' +
            's|3|A3|G:3;F=:3;G:3;C:3;|1=A1,2=A2,3=A3,/close ');
    end;

    local procedure Check(Got: Text; Bc: Text)
    begin
        if Got <> Bc then
            Error(Got);
    end;

    local procedure Seed(Parts: Boolean; Rows: Integer)
    var
        Head: Record "PFN Head";
        Line: Record "PFN Line";
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        AddHead('A', Rows);
        if not Parts then
            exit;
        AddHead('B', 0);
        if Rows > 3 then
            AddHead('C', Rows)
        else
            AddHead('C', 1);
        AddHead('D', 2);
    end;

    local procedure AddHead(No: Code[10]; Lines: Integer)
    var
        Head: Record "PFN Head";
        Line: Record "PFN Line";
        i: Integer;
    begin
        Head."No." := No;
        Head.Insert();
        for i := 1 to Lines do begin
            Line."Head No." := No;
            Line."Line No." := i;
            Line.Name := No + Format(i);
            Line.Insert();
        end;
    end;

    local procedure Stored() R: Text
    var
        Line: Record "PFN Line";
    begin
        Line.SetFilter("Head No.", '%1|%2', '', 'A');
        if Line.FindSet() then
            repeat
                R += Format(Line."Line No.") + '=' + Line.Name + ',';
            until Line.Next() = 0;
    end;
}
