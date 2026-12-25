codeunit 71100 "PFN Tests 0"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        L: Codeunit "PFN Log";
        A: Text;

    [Test]
    procedure WDF_Edit_A()
    var
        T: TestPage "PFN WDF";
    begin
        Seed(false);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'F=><:1;');
        A := Format(T.First());
        Check('01 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('02 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        A := Format(T.Next());
        Check('03 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        A := Format(T.First());
        Check('04 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.First());
        Check('05 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Last());
        Check('06 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        A := Format(T.Last());
        Check('07 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        A := Format(T.Previous());
        Check('08 Previous', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        T.Filter.SetFilter("Line No.", '2..3');
        A := '-';
        Check('09 Filter 2..3', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|2|A2|F-:2;');
        A := Format(T.First());
        Check('10 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        A := Format(T.Next());
        Check('11 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        A := Format(T.First());
        Check('12 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('13 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;');
        A := Format(T.First());
        Check('14 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('15 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('16 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;');
        A := Format(T.Last());
        Check('17 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure WDF_View_A()
    var
        T: TestPage "PFN WDF";
    begin
        Seed(false);
        L.Take();
        T.OpenView();
        Check('open', L.Take(), 'F=><:1;');
        A := Format(T.First());
        Check('01 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('02 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        A := Format(T.Next());
        Check('03 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        A := Format(T.First());
        Check('04 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.First());
        Check('05 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Last());
        Check('06 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        A := Format(T.Last());
        Check('07 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        A := Format(T.Previous());
        Check('08 Previous', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        T.Filter.SetFilter("Line No.", '2..3');
        A := '-';
        Check('09 Filter 2..3', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|2|A2|F-:2;');
        A := Format(T.First());
        Check('10 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        A := Format(T.Next());
        Check('11 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        A := Format(T.First());
        Check('12 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('13 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;');
        A := Format(T.First());
        Check('14 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('15 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('16 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;');
        A := Format(T.Last());
        Check('17 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure WDF_Edit_S()
    var
        T: TestPage "PFN WDF";
    begin
        Seed(false);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'F=><:1;');
        A := Format(T.Next());
        Check('01 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|2|A2||A1,A2,A3,');
        T.Name.SetValue('X');
        A := '-';
        Check('02 Set X', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|2|X||A1,A2,A3,');
        T.Filter.SetFilter("Line No.", '2..3');
        A := '-';
        Check('03 Filter 2..3', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|2|X|F-:2;|A1,X,A3,');
        A := Format(T.Next());
        Check('04 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|3|A3||A1,X,A3,');
        T.Name.SetValue('Y');
        A := '-';
        Check('05 Set Y', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|3|Y||A1,X,A3,');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('06 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|1|A1|F-:1;|A1,X,Y,');
        T.Name.SetValue('Z');
        A := '-';
        Check('07 Set Z', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|1|Z||A1,X,Y,');
        A := Format(T.First());
        Check('08 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|1|Z||A1,X,Y,');
        A := Format(T.Next());
        Check('09 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|2|X||Z,X,Y,');
        T.Name.SetValue('V');
        A := '-';
        Check('10 Set V', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|2|V||Z,X,Y,');
        A := Format(T.Next());
        Check('11 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|3|Y||Z,V,Y,');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure WDF_Edit_N()
    var
        T: TestPage "PFN WDF";
    begin
        Seed(false);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'F=><:1;');
        T.Filter.SetFilter("Line No.", '9');
        A := '-';
        Check('01 Filter 9', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|9||F-:1;');
        A := Format(T.First());
        Check('02 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|9||');
        A := Format(T.Last());
        Check('03 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|9||');
        A := Format(T.Next());
        Check('04 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|9||');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('05 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;');
        A := Format(T.First());
        Check('06 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure WDF_View_N()
    var
        T: TestPage "PFN WDF";
    begin
        Seed(false);
        L.Take();
        T.OpenView();
        Check('open', L.Take(), 'F=><:1;');
        T.Filter.SetFilter("Line No.", '9');
        A := '-';
        Check('01 Filter 9', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|9||F-:1;');
        A := Format(T.First());
        Check('02 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|9||');
        A := Format(T.Last());
        Check('03 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|9||');
        A := Format(T.Next());
        Check('04 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|9||');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('05 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;');
        A := Format(T.First());
        Check('06 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure WDF_Edit_D()
    var
        T: TestPage "PFN WDF";
    begin
        Seed(false);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'F=><:1;');
        A := Format(T.Last());
        Check('01 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        A := Format(T.Next());
        Check('02 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|0||');
        A := Format(T.First());
        Check('03 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        T.New();
        A := '-';
        Check('04 New', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|0||');
        A := Format(T.First());
        Check('05 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('06 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|0||');
        T.New();
        A := '-';
        Check('07 New', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|0||');
        T.Filter.SetFilter("Line No.", '1..2');
        A := '-';
        Check('08 Filter 1..2', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;');
        T.New();
        A := '-';
        Check('09 New', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|0||');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('10 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;');
        T.New();
        A := '-';
        Check('11 New', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|0||');
        A := Format(T.Last());
        Check('12 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure WDFN_Edit_A()
    var
        T: TestPage "PFN WDFN";
    begin
        Seed(false);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'F=><:1;N1=1:2;N1=1:3;N1=0:3;N-1=0:1;');
        A := Format(T.First());
        Check('01 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('02 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        A := Format(T.Next());
        Check('03 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        A := Format(T.First());
        Check('04 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.First());
        Check('05 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Last());
        Check('06 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        A := Format(T.Last());
        Check('07 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        A := Format(T.Previous());
        Check('08 Previous', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        T.Filter.SetFilter("Line No.", '2..3');
        A := '-';
        Check('09 Filter 2..3', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|2|A2|F-:2;N1=1:3;N1=0:3;');
        A := Format(T.First());
        Check('10 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        A := Format(T.Next());
        Check('11 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        A := Format(T.First());
        Check('12 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('13 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;N1=1:2;N1=1:3;N1=0:3;');
        A := Format(T.First());
        Check('14 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('15 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('16 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;N1=1:2;N1=1:3;N1=0:3;');
        A := Format(T.Last());
        Check('17 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure WDFN_View_A()
    var
        T: TestPage "PFN WDFN";
    begin
        Seed(false);
        L.Take();
        T.OpenView();
        Check('open', L.Take(), 'F=><:1;N1=1:2;N1=1:3;N1=0:3;N-1=0:1;');
        A := Format(T.First());
        Check('01 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('02 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        A := Format(T.Next());
        Check('03 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        A := Format(T.First());
        Check('04 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.First());
        Check('05 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Last());
        Check('06 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        A := Format(T.Last());
        Check('07 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        A := Format(T.Previous());
        Check('08 Previous', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        T.Filter.SetFilter("Line No.", '2..3');
        A := '-';
        Check('09 Filter 2..3', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|2|A2|F-:2;N1=1:3;N1=0:3;');
        A := Format(T.First());
        Check('10 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        A := Format(T.Next());
        Check('11 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        A := Format(T.First());
        Check('12 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('13 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;N1=1:2;N1=1:3;N1=0:3;');
        A := Format(T.First());
        Check('14 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('15 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('16 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;N1=1:2;N1=1:3;N1=0:3;');
        A := Format(T.Last());
        Check('17 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure WDFN_Edit_S()
    var
        T: TestPage "PFN WDFN";
    begin
        Seed(false);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'F=><:1;N1=1:2;N1=1:3;N1=0:3;N-1=0:1;');
        A := Format(T.Next());
        Check('01 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|2|A2||A1,A2,A3,');
        T.Name.SetValue('X');
        A := '-';
        Check('02 Set X', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|2|X||A1,A2,A3,');
        T.Filter.SetFilter("Line No.", '2..3');
        A := '-';
        Check('03 Filter 2..3', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|2|X|F-:2;N1=1:3;N1=0:3;|A1,X,A3,');
        A := Format(T.Next());
        Check('04 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|3|A3||A1,X,A3,');
        T.Name.SetValue('Y');
        A := '-';
        Check('05 Set Y', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|3|Y||A1,X,A3,');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('06 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|1|A1|F-:1;N1=1:2;N1=1:3;N1=0:3;|A1,X,Y,');
        T.Name.SetValue('Z');
        A := '-';
        Check('07 Set Z', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|1|Z||A1,X,Y,');
        A := Format(T.First());
        Check('08 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|1|Z||A1,X,Y,');
        A := Format(T.Next());
        Check('09 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|2|X||Z,X,Y,');
        T.Name.SetValue('V');
        A := '-';
        Check('10 Set V', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|2|V||Z,X,Y,');
        A := Format(T.Next());
        Check('11 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|3|Y||Z,V,Y,');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure WDFN_Edit_N()
    var
        T: TestPage "PFN WDFN";
    begin
        Seed(false);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'F=><:1;N1=1:2;N1=1:3;N1=0:3;N-1=0:1;');
        T.Filter.SetFilter("Line No.", '9');
        A := '-';
        Check('01 Filter 9', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|9||F-:1;');
        A := Format(T.First());
        Check('02 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|9||');
        A := Format(T.Last());
        Check('03 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|9||');
        A := Format(T.Next());
        Check('04 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|9||');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('05 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;N1=1:2;N1=1:3;N1=0:3;');
        A := Format(T.First());
        Check('06 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure WDFN_View_N()
    var
        T: TestPage "PFN WDFN";
    begin
        Seed(false);
        L.Take();
        T.OpenView();
        Check('open', L.Take(), 'F=><:1;N1=1:2;N1=1:3;N1=0:3;N-1=0:1;');
        T.Filter.SetFilter("Line No.", '9');
        A := '-';
        Check('01 Filter 9', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|9||F-:1;');
        A := Format(T.First());
        Check('02 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|9||');
        A := Format(T.Last());
        Check('03 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|9||');
        A := Format(T.Next());
        Check('04 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|9||');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('05 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;N1=1:2;N1=1:3;N1=0:3;');
        A := Format(T.First());
        Check('06 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure WDFN_Edit_D()
    var
        T: TestPage "PFN WDFN";
    begin
        Seed(false);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'F=><:1;N1=1:2;N1=1:3;N1=0:3;N-1=0:1;');
        A := Format(T.Last());
        Check('01 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        A := Format(T.Next());
        Check('02 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|0||');
        A := Format(T.First());
        Check('03 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        T.New();
        A := '-';
        Check('04 New', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|0||');
        A := Format(T.First());
        Check('05 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('06 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|0||');
        T.New();
        A := '-';
        Check('07 New', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|0||');
        T.Filter.SetFilter("Line No.", '1..2');
        A := '-';
        Check('08 Filter 1..2', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;N1=1:2;N1=0:2;');
        T.New();
        A := '-';
        Check('09 New', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|0||');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('10 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;N1=1:2;N1=1:3;N1=0:3;');
        T.New();
        A := '-';
        Check('11 New', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|0||');
        A := Format(T.Last());
        Check('12 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure WTFN_Edit_A()
    var
        T: TestPage "PFN WTFN";
    begin
        Seed(false);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'F=>:1;N1=1:2;N1=1:3;N1=0:3;N-1=0:1;');
        A := Format(T.First());
        Check('01 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('02 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        A := Format(T.Next());
        Check('03 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        A := Format(T.First());
        Check('04 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.First());
        Check('05 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Last());
        Check('06 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        A := Format(T.Last());
        Check('07 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        A := Format(T.Previous());
        Check('08 Previous', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        T.Filter.SetFilter("Line No.", '2..3');
        A := '-';
        Check('09 Filter 2..3', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|2|A2|F-:2;N1=1:3;N1=0:3;');
        A := Format(T.First());
        Check('10 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        A := Format(T.Next());
        Check('11 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        A := Format(T.First());
        Check('12 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('13 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;N1=1:2;N1=1:3;N1=0:3;');
        A := Format(T.First());
        Check('14 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('15 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('16 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;N1=1:2;N1=1:3;N1=0:3;');
        A := Format(T.Last());
        Check('17 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure WTFN_View_A()
    var
        T: TestPage "PFN WTFN";
    begin
        Seed(false);
        L.Take();
        T.OpenView();
        Check('open', L.Take(), 'F=>:1;N1=1:2;N1=1:3;N1=0:3;N-1=0:1;');
        A := Format(T.First());
        Check('01 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('02 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        A := Format(T.Next());
        Check('03 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        A := Format(T.First());
        Check('04 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.First());
        Check('05 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Last());
        Check('06 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        A := Format(T.Last());
        Check('07 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        A := Format(T.Previous());
        Check('08 Previous', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        T.Filter.SetFilter("Line No.", '2..3');
        A := '-';
        Check('09 Filter 2..3', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|2|A2|F-:2;N1=1:3;N1=0:3;');
        A := Format(T.First());
        Check('10 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        A := Format(T.Next());
        Check('11 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        A := Format(T.First());
        Check('12 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('13 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;N1=1:2;N1=1:3;N1=0:3;');
        A := Format(T.First());
        Check('14 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('15 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('16 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;N1=1:2;N1=1:3;N1=0:3;');
        A := Format(T.Last());
        Check('17 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure WTFN_Edit_S()
    var
        T: TestPage "PFN WTFN";
    begin
        Seed(false);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'F=>:1;N1=1:2;N1=1:3;N1=0:3;N-1=0:1;');
        A := Format(T.Next());
        Check('01 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|2|A2||A1,A2,A3,');
        T.Name.SetValue('X');
        A := '-';
        Check('02 Set X', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|2|X||A1,A2,A3,');
        T.Filter.SetFilter("Line No.", '2..3');
        A := '-';
        Check('03 Filter 2..3', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|2|X|F-:2;N1=1:3;N1=0:3;|A1,A2,A3,');
        A := Format(T.Next());
        Check('04 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|3|A3||A1,A2,A3,');
        T.Name.SetValue('Y');
        A := '-';
        Check('05 Set Y', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|3|Y||A1,A2,A3,');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('06 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|1|A1|F-:1;N1=1:2;N1=1:3;N1=0:3;|A1,A2,A3,');
        T.Name.SetValue('Z');
        A := '-';
        Check('07 Set Z', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|1|Z||A1,A2,A3,');
        A := Format(T.First());
        Check('08 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|1|Z||A1,A2,A3,');
        A := Format(T.Next());
        Check('09 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|2|X||A1,A2,A3,');
        T.Name.SetValue('V');
        A := '-';
        Check('10 Set V', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|2|V||A1,A2,A3,');
        A := Format(T.Next());
        Check('11 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|3|Y||A1,A2,A3,');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure WTFN_Edit_N()
    var
        T: TestPage "PFN WTFN";
    begin
        Seed(false);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'F=>:1;N1=1:2;N1=1:3;N1=0:3;N-1=0:1;');
        T.Filter.SetFilter("Line No.", '9');
        A := '-';
        Check('01 Filter 9', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|9||F-:1;');
        A := Format(T.First());
        Check('02 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|9||');
        A := Format(T.Last());
        Check('03 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|9||');
        A := Format(T.Next());
        Check('04 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|9||');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('05 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;N1=1:2;N1=1:3;N1=0:3;');
        A := Format(T.First());
        Check('06 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure WTFN_View_N()
    var
        T: TestPage "PFN WTFN";
    begin
        Seed(false);
        L.Take();
        T.OpenView();
        Check('open', L.Take(), 'F=>:1;N1=1:2;N1=1:3;N1=0:3;N-1=0:1;');
        T.Filter.SetFilter("Line No.", '9');
        A := '-';
        Check('01 Filter 9', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|9||F-:1;');
        A := Format(T.First());
        Check('02 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|9||');
        A := Format(T.Last());
        Check('03 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|9||');
        A := Format(T.Next());
        Check('04 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|9||');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('05 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;N1=1:2;N1=1:3;N1=0:3;');
        A := Format(T.First());
        Check('06 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure WTFN_Edit_D()
    var
        T: TestPage "PFN WTFN";
    begin
        Seed(false);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'F=>:1;N1=1:2;N1=1:3;N1=0:3;N-1=0:1;');
        A := Format(T.Last());
        Check('01 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        A := Format(T.Next());
        Check('02 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|0||');
        A := Format(T.First());
        Check('03 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        T.New();
        A := '-';
        Check('04 New', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|0||');
        A := Format(T.First());
        Check('05 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('06 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|0||');
        T.New();
        A := '-';
        Check('07 New', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|0||');
        T.Filter.SetFilter("Line No.", '1..2');
        A := '-';
        Check('08 Filter 1..2', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;N1=1:2;N1=0:2;');
        T.New();
        A := '-';
        Check('09 New', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|0||');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('10 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;N1=1:2;N1=1:3;N1=0:3;');
        T.New();
        A := '-';
        Check('11 New', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|0||');
        A := Format(T.Last());
        Check('12 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure WDFGC_Edit_A()
    var
        T: TestPage "PFN WDFGC";
    begin
        Seed(false);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'F=><:1;G:1;G:2;G:3;G:1;F=:1;G:1;C:1;');
        A := Format(T.First());
        Check('01 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('02 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;');
        A := Format(T.Next());
        Check('03 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;F=:3;G:3;C:3;');
        A := Format(T.First());
        Check('04 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|G:1;F=:1;G:1;C:1;');
        A := Format(T.First());
        Check('05 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Last());
        Check('06 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;G:3;F=:3;G:3;C:3;');
        A := Format(T.Last());
        Check('07 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;C:0;G:3;F=:3;G:3;C:3;');
        A := Format(T.Previous());
        Check('08 Previous', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;');
        T.Filter.SetFilter("Line No.", '2..3');
        A := '-';
        Check('09 Filter 2..3', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|2|A2|F-:2;G:2;G:3;G:2;F=:2;G:2;C:2;');
        A := Format(T.First());
        Check('10 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        A := Format(T.Next());
        Check('11 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;F=:3;G:3;C:3;');
        A := Format(T.First());
        Check('12 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('13 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;G:1;G:2;G:3;G:1;F=:1;G:1;C:1;');
        A := Format(T.First());
        Check('14 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('15 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('16 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;G:1;G:2;G:3;G:1;F=:1;G:1;C:1;');
        A := Format(T.Last());
        Check('17 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;G:3;F=:3;G:3;C:3;');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure WDFGC_View_A()
    var
        T: TestPage "PFN WDFGC";
    begin
        Seed(false);
        L.Take();
        T.OpenView();
        Check('open', L.Take(), 'F=><:1;G:1;G:2;G:3;G:1;F=:1;G:1;C:1;');
        A := Format(T.First());
        Check('01 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('02 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;');
        A := Format(T.Next());
        Check('03 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;F=:3;G:3;C:3;');
        A := Format(T.First());
        Check('04 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|G:1;F=:1;G:1;C:1;');
        A := Format(T.First());
        Check('05 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Last());
        Check('06 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;G:3;F=:3;G:3;C:3;');
        A := Format(T.Last());
        Check('07 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;C:0;G:3;F=:3;G:3;C:3;');
        A := Format(T.Previous());
        Check('08 Previous', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;');
        T.Filter.SetFilter("Line No.", '2..3');
        A := '-';
        Check('09 Filter 2..3', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|2|A2|F-:2;G:2;G:3;G:2;F=:2;G:2;C:2;');
        A := Format(T.First());
        Check('10 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        A := Format(T.Next());
        Check('11 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;F=:3;G:3;C:3;');
        A := Format(T.First());
        Check('12 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('13 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;G:1;G:2;G:3;G:1;F=:1;G:1;C:1;');
        A := Format(T.First());
        Check('14 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('15 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('16 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;G:1;G:2;G:3;G:1;F=:1;G:1;C:1;');
        A := Format(T.Last());
        Check('17 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;G:3;F=:3;G:3;C:3;');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure WDFGC_Edit_S()
    var
        T: TestPage "PFN WDFGC";
    begin
        Seed(false);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'F=><:1;G:1;G:2;G:3;G:1;F=:1;G:1;C:1;');
        A := Format(T.Next());
        Check('01 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;|A1,A2,A3,');
        T.Name.SetValue('X');
        A := '-';
        Check('02 Set X', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|2|X||A1,A2,A3,');
        T.Filter.SetFilter("Line No.", '2..3');
        A := '-';
        Check('03 Filter 2..3', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|2|X|F-:2;G:2;G:3;G:2;F=:2;G:2;C:2;|A1,X,A3,');
        A := Format(T.Next());
        Check('04 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|3|A3|G:3;F=:3;G:3;C:3;|A1,X,A3,');
        T.Name.SetValue('Y');
        A := '-';
        Check('05 Set Y', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|3|Y||A1,X,A3,');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('06 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|1|A1|F-:1;G:1;G:2;G:3;G:1;F=:1;G:1;C:1;|A1,X,Y,');
        T.Name.SetValue('Z');
        A := '-';
        Check('07 Set Z', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|1|Z||A1,X,Y,');
        A := Format(T.First());
        Check('08 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|1|Z||A1,X,Y,');
        A := Format(T.Next());
        Check('09 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|2|X|G:2;F=:2;G:2;C:2;|Z,X,Y,');
        T.Name.SetValue('V');
        A := '-';
        Check('10 Set V', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|2|V||Z,X,Y,');
        A := Format(T.Next());
        Check('11 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|3|Y|G:3;F=:3;G:3;C:3;|Z,V,Y,');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure WDFGC_Edit_N()
    var
        T: TestPage "PFN WDFGC";
    begin
        Seed(false);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'F=><:1;G:1;G:2;G:3;G:1;F=:1;G:1;C:1;');
        T.Filter.SetFilter("Line No.", '9');
        A := '-';
        Check('01 Filter 9', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|9||F-:1;C:9;C:9;');
        A := Format(T.First());
        Check('02 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|9||');
        A := Format(T.Last());
        Check('03 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|9||C:9;C:9;');
        A := Format(T.Next());
        Check('04 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|9||');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('05 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;G:1;G:2;G:3;G:1;F=:1;G:1;C:1;');
        A := Format(T.First());
        Check('06 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure WDFGC_View_N()
    var
        T: TestPage "PFN WDFGC";
    begin
        Seed(false);
        L.Take();
        T.OpenView();
        Check('open', L.Take(), 'F=><:1;G:1;G:2;G:3;G:1;F=:1;G:1;C:1;');
        T.Filter.SetFilter("Line No.", '9');
        A := '-';
        Check('01 Filter 9', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|9||F-:1;C:9;C:9;');
        A := Format(T.First());
        Check('02 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|9||');
        A := Format(T.Last());
        Check('03 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|9||C:9;C:9;');
        A := Format(T.Next());
        Check('04 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|9||');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('05 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;G:1;G:2;G:3;G:1;F=:1;G:1;C:1;');
        A := Format(T.First());
        Check('06 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure WDFGC_Edit_D()
    var
        T: TestPage "PFN WDFGC";
    begin
        Seed(false);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'F=><:1;G:1;G:2;G:3;G:1;F=:1;G:1;C:1;');
        A := Format(T.Last());
        Check('01 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;G:3;F=:3;G:3;C:3;');
        A := Format(T.Next());
        Check('02 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|0||C:0;');
        A := Format(T.First());
        Check('03 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|G:1;F=:1;G:1;C:1;');
        T.New();
        A := '-';
        Check('04 New', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|0||C:0;');
        A := Format(T.First());
        Check('05 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|G:1;F=:1;G:1;C:1;');
        A := Format(T.Next());
        Check('06 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|0||C:0;');
        T.New();
        A := '-';
        Check('07 New', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|0||C:0;');
        T.Filter.SetFilter("Line No.", '1..2');
        A := '-';
        Check('08 Filter 1..2', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;G:1;G:2;G:1;F=:1;G:1;C:1;');
        T.New();
        A := '-';
        Check('09 New', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|0||C:0;');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('10 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;G:1;G:2;G:3;G:1;F=:1;G:1;C:1;');
        T.New();
        A := '-';
        Check('11 New', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|0||C:0;');
        A := Format(T.Last());
        Check('12 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;G:3;F=:3;G:3;C:3;');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure WDAll_Edit_A()
    var
        T: TestPage "PFN WDAll";
    begin
        Seed(false);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'F=><:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;N-1=0:1;F=:1;G:1;C:1;');
        A := Format(T.First());
        Check('01 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('02 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;');
        A := Format(T.Next());
        Check('03 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;F=:3;G:3;C:3;');
        A := Format(T.First());
        Check('04 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|G:1;F=:1;G:1;C:1;');
        A := Format(T.First());
        Check('05 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Last());
        Check('06 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;G:3;F=:3;G:3;C:3;');
        A := Format(T.Last());
        Check('07 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;C:0;G:3;F=:3;G:3;C:3;');
        A := Format(T.Previous());
        Check('08 Previous', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;');
        T.Filter.SetFilter("Line No.", '2..3');
        A := '-';
        Check('09 Filter 2..3', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|2|A2|F-:2;G:2;N1=1:3;G:3;N1=0:3;G:2;F=:2;G:2;C:2;');
        A := Format(T.First());
        Check('10 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        A := Format(T.Next());
        Check('11 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;F=:3;G:3;C:3;');
        A := Format(T.First());
        Check('12 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('13 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;F=:1;G:1;C:1;');
        A := Format(T.First());
        Check('14 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('15 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('16 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;F=:1;G:1;C:1;');
        A := Format(T.Last());
        Check('17 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;G:3;F=:3;G:3;C:3;');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure WDAll_View_A()
    var
        T: TestPage "PFN WDAll";
    begin
        Seed(false);
        L.Take();
        T.OpenView();
        Check('open', L.Take(), 'F=><:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;N-1=0:1;F=:1;G:1;C:1;');
        A := Format(T.First());
        Check('01 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('02 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;');
        A := Format(T.Next());
        Check('03 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;F=:3;G:3;C:3;');
        A := Format(T.First());
        Check('04 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|G:1;F=:1;G:1;C:1;');
        A := Format(T.First());
        Check('05 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Last());
        Check('06 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;G:3;F=:3;G:3;C:3;');
        A := Format(T.Last());
        Check('07 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;C:0;G:3;F=:3;G:3;C:3;');
        A := Format(T.Previous());
        Check('08 Previous', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;');
        T.Filter.SetFilter("Line No.", '2..3');
        A := '-';
        Check('09 Filter 2..3', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|2|A2|F-:2;G:2;N1=1:3;G:3;N1=0:3;G:2;F=:2;G:2;C:2;');
        A := Format(T.First());
        Check('10 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        A := Format(T.Next());
        Check('11 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;F=:3;G:3;C:3;');
        A := Format(T.First());
        Check('12 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('13 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;F=:1;G:1;C:1;');
        A := Format(T.First());
        Check('14 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('15 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('16 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;F=:1;G:1;C:1;');
        A := Format(T.Last());
        Check('17 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;G:3;F=:3;G:3;C:3;');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure WDAll_Edit_S()
    var
        T: TestPage "PFN WDAll";
    begin
        Seed(false);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'F=><:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;N-1=0:1;F=:1;G:1;C:1;');
        A := Format(T.Next());
        Check('01 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;|A1,A2,A3,');
        T.Name.SetValue('X');
        A := '-';
        Check('02 Set X', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|2|X||A1,A2,A3,');
        T.Filter.SetFilter("Line No.", '2..3');
        A := '-';
        Check('03 Filter 2..3', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|2|X|M:2;F-:2;G:2;N1=1:3;G:3;N1=0:3;G:2;F=:2;G:2;C:2;|A1,X,A3,');
        A := Format(T.Next());
        Check('04 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|3|A3|G:3;F=:3;G:3;C:3;|A1,X,A3,');
        T.Name.SetValue('Y');
        A := '-';
        Check('05 Set Y', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|3|Y||A1,X,A3,');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('06 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|1|A1|M:3;F-:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;F=:1;G:1;C:1;|A1,X,Y,');
        T.Name.SetValue('Z');
        A := '-';
        Check('07 Set Z', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|1|Z||A1,X,Y,');
        A := Format(T.First());
        Check('08 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|1|Z||A1,X,Y,');
        A := Format(T.Next());
        Check('09 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|2|X|M:1;G:2;F=:2;G:2;C:2;|Z,X,Y,');
        T.Name.SetValue('V');
        A := '-';
        Check('10 Set V', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|2|V||Z,X,Y,');
        A := Format(T.Next());
        Check('11 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|3|Y|M:2;G:3;F=:3;G:3;C:3;|Z,V,Y,');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure WDAll_Edit_N()
    var
        T: TestPage "PFN WDAll";
    begin
        Seed(false);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'F=><:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;N-1=0:1;F=:1;G:1;C:1;');
        T.Filter.SetFilter("Line No.", '9');
        A := '-';
        Check('01 Filter 9', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|9||F-:1;C:9;C:9;');
        A := Format(T.First());
        Check('02 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|9||');
        A := Format(T.Last());
        Check('03 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|9||C:9;C:9;');
        A := Format(T.Next());
        Check('04 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|9||');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('05 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;F=:1;G:1;C:1;');
        A := Format(T.First());
        Check('06 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure WDAll_View_N()
    var
        T: TestPage "PFN WDAll";
    begin
        Seed(false);
        L.Take();
        T.OpenView();
        Check('open', L.Take(), 'F=><:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;N-1=0:1;F=:1;G:1;C:1;');
        T.Filter.SetFilter("Line No.", '9');
        A := '-';
        Check('01 Filter 9', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|9||F-:1;C:9;C:9;');
        A := Format(T.First());
        Check('02 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|9||');
        A := Format(T.Last());
        Check('03 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|9||C:9;C:9;');
        A := Format(T.Next());
        Check('04 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|9||');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('05 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;F=:1;G:1;C:1;');
        A := Format(T.First());
        Check('06 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure WDAll_Edit_D()
    var
        T: TestPage "PFN WDAll";
    begin
        Seed(false);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'F=><:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;N-1=0:1;F=:1;G:1;C:1;');
        A := Format(T.Last());
        Check('01 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;G:3;F=:3;G:3;C:3;');
        A := Format(T.Next());
        Check('02 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|0||C:0;');
        A := Format(T.First());
        Check('03 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|G:1;F=:1;G:1;C:1;');
        T.New();
        A := '-';
        Check('04 New', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|0||C:0;');
        A := Format(T.First());
        Check('05 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|G:1;F=:1;G:1;C:1;');
        A := Format(T.Next());
        Check('06 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|0||C:0;');
        T.New();
        A := '-';
        Check('07 New', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|0||C:0;');
        T.Filter.SetFilter("Line No.", '1..2');
        A := '-';
        Check('08 Filter 1..2', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;G:1;N1=1:2;G:2;N1=0:2;G:1;F=:1;G:1;C:1;');
        T.New();
        A := '-';
        Check('09 New', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|0||C:0;');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('10 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;F=:1;G:1;C:1;');
        T.New();
        A := '-';
        Check('11 New', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|0||C:0;');
        A := Format(T.Last());
        Check('12 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;G:3;F=:3;G:3;C:3;');
        T.Close();
        Check('close', L.Take(), '');
    end;

    local procedure Check(Step: Text; Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('%1: BC [%2], here [%3]', Step, Want, Got);
    end;

    local procedure Seed(Parts: Boolean)
    var
        Head: Record "PFN Head";
        Line: Record "PFN Line";
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        AddHead('A', 3);
        if not Parts then
            exit;
        AddHead('B', 0);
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
                R += Line.Name + ',';
            until Line.Next() = 0;
    end;
}

codeunit 71101 "PFN Tests 1"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        L: Codeunit "PFN Log";
        A: Text;

    [Test]
    procedure WTAll_Edit_A()
    var
        T: TestPage "PFN WTAll";
    begin
        Seed(false);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'F=>:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;N-1=0:1;F=:1;G:1;C:1;');
        A := Format(T.First());
        Check('01 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('02 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;');
        A := Format(T.Next());
        Check('03 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;F=:3;G:3;C:3;');
        A := Format(T.First());
        Check('04 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|G:1;F=:1;G:1;C:1;');
        A := Format(T.First());
        Check('05 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Last());
        Check('06 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;G:3;F=:3;G:3;C:3;');
        A := Format(T.Last());
        Check('07 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;C:0;G:3;F=:3;G:3;C:3;');
        A := Format(T.Previous());
        Check('08 Previous', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;');
        T.Filter.SetFilter("Line No.", '2..3');
        A := '-';
        Check('09 Filter 2..3', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|2|A2|F-:2;G:2;N1=1:3;G:3;N1=0:3;G:2;F=:2;G:2;C:2;');
        A := Format(T.First());
        Check('10 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        A := Format(T.Next());
        Check('11 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;F=:3;G:3;C:3;');
        A := Format(T.First());
        Check('12 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('13 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;F=:1;G:1;C:1;');
        A := Format(T.First());
        Check('14 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('15 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('16 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;F=:1;G:1;C:1;');
        A := Format(T.Last());
        Check('17 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;G:3;F=:3;G:3;C:3;');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure WTAll_View_A()
    var
        T: TestPage "PFN WTAll";
    begin
        Seed(false);
        L.Take();
        T.OpenView();
        Check('open', L.Take(), 'F=>:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;N-1=0:1;F=:1;G:1;C:1;');
        A := Format(T.First());
        Check('01 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('02 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;');
        A := Format(T.Next());
        Check('03 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;F=:3;G:3;C:3;');
        A := Format(T.First());
        Check('04 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|G:1;F=:1;G:1;C:1;');
        A := Format(T.First());
        Check('05 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Last());
        Check('06 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;G:3;F=:3;G:3;C:3;');
        A := Format(T.Last());
        Check('07 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;C:0;G:3;F=:3;G:3;C:3;');
        A := Format(T.Previous());
        Check('08 Previous', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;');
        T.Filter.SetFilter("Line No.", '2..3');
        A := '-';
        Check('09 Filter 2..3', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|2|A2|F-:2;G:2;N1=1:3;G:3;N1=0:3;G:2;F=:2;G:2;C:2;');
        A := Format(T.First());
        Check('10 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        A := Format(T.Next());
        Check('11 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;F=:3;G:3;C:3;');
        A := Format(T.First());
        Check('12 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('13 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;F=:1;G:1;C:1;');
        A := Format(T.First());
        Check('14 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('15 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('16 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;F=:1;G:1;C:1;');
        A := Format(T.Last());
        Check('17 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;G:3;F=:3;G:3;C:3;');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure WTAll_Edit_S()
    var
        T: TestPage "PFN WTAll";
    begin
        Seed(false);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'F=>:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;N-1=0:1;F=:1;G:1;C:1;');
        A := Format(T.Next());
        Check('01 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;|A1,A2,A3,');
        T.Name.SetValue('X');
        A := '-';
        Check('02 Set X', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|2|X||A1,A2,A3,');
        T.Filter.SetFilter("Line No.", '2..3');
        A := '-';
        Check('03 Filter 2..3', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|2|X|M:2;F-:2;G:2;N1=1:3;G:3;N1=0:3;G:2;F=:2;G:2;C:2;|A1,A2,A3,');
        A := Format(T.Next());
        Check('04 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|3|A3|G:3;F=:3;G:3;C:3;|A1,A2,A3,');
        T.Name.SetValue('Y');
        A := '-';
        Check('05 Set Y', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|3|Y||A1,A2,A3,');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('06 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|1|A1|M:3;F-:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;F=:1;G:1;C:1;|A1,A2,A3,');
        T.Name.SetValue('Z');
        A := '-';
        Check('07 Set Z', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|1|Z||A1,A2,A3,');
        A := Format(T.First());
        Check('08 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|1|Z||A1,A2,A3,');
        A := Format(T.Next());
        Check('09 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|2|X|M:1;G:2;F=:2;G:2;C:2;|A1,A2,A3,');
        T.Name.SetValue('V');
        A := '-';
        Check('10 Set V', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|2|V||A1,A2,A3,');
        A := Format(T.Next());
        Check('11 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|3|Y|M:2;G:3;F=:3;G:3;C:3;|A1,A2,A3,');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure WTAll_Edit_N()
    var
        T: TestPage "PFN WTAll";
    begin
        Seed(false);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'F=>:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;N-1=0:1;F=:1;G:1;C:1;');
        T.Filter.SetFilter("Line No.", '9');
        A := '-';
        Check('01 Filter 9', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|9||F-:1;C:9;C:9;');
        A := Format(T.First());
        Check('02 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|9||');
        A := Format(T.Last());
        Check('03 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|9||C:9;C:9;');
        A := Format(T.Next());
        Check('04 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|9||');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('05 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;F=:1;G:1;C:1;');
        A := Format(T.First());
        Check('06 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure WTAll_View_N()
    var
        T: TestPage "PFN WTAll";
    begin
        Seed(false);
        L.Take();
        T.OpenView();
        Check('open', L.Take(), 'F=>:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;N-1=0:1;F=:1;G:1;C:1;');
        T.Filter.SetFilter("Line No.", '9');
        A := '-';
        Check('01 Filter 9', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|9||F-:1;C:9;C:9;');
        A := Format(T.First());
        Check('02 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|9||');
        A := Format(T.Last());
        Check('03 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|9||C:9;C:9;');
        A := Format(T.Next());
        Check('04 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|9||');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('05 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;F=:1;G:1;C:1;');
        A := Format(T.First());
        Check('06 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure WTAll_Edit_D()
    var
        T: TestPage "PFN WTAll";
    begin
        Seed(false);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'F=>:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;N-1=0:1;F=:1;G:1;C:1;');
        A := Format(T.Last());
        Check('01 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;G:3;F=:3;G:3;C:3;');
        A := Format(T.Next());
        Check('02 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|0||C:0;');
        A := Format(T.First());
        Check('03 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|G:1;F=:1;G:1;C:1;');
        T.New();
        A := '-';
        Check('04 New', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|0||C:0;');
        A := Format(T.First());
        Check('05 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|G:1;F=:1;G:1;C:1;');
        A := Format(T.Next());
        Check('06 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|0||C:0;');
        T.New();
        A := '-';
        Check('07 New', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|0||C:0;');
        T.Filter.SetFilter("Line No.", '1..2');
        A := '-';
        Check('08 Filter 1..2', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;G:1;N1=1:2;G:2;N1=0:2;G:1;F=:1;G:1;C:1;');
        T.New();
        A := '-';
        Check('09 New', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|0||C:0;');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('10 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;F=:1;G:1;C:1;');
        T.New();
        A := '-';
        Check('11 New', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|0||C:0;');
        A := Format(T.Last());
        Check('12 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;G:3;F=:3;G:3;C:3;');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure WDGC_Edit_A()
    var
        T: TestPage "PFN WDGC";
    begin
        Seed(false);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'G:1;G:2;G:3;G:1;G:1;C:1;');
        A := Format(T.First());
        Check('01 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('02 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;G:2;C:2;');
        A := Format(T.Next());
        Check('03 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;G:3;C:3;');
        A := Format(T.First());
        Check('04 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|G:1;G:1;C:1;');
        A := Format(T.First());
        Check('05 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Last());
        Check('06 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;G:3;G:3;C:3;');
        A := Format(T.Last());
        Check('07 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;C:0;G:3;G:3;C:3;');
        A := Format(T.Previous());
        Check('08 Previous', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;G:2;C:2;');
        T.Filter.SetFilter("Line No.", '2..3');
        A := '-';
        Check('09 Filter 2..3', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|2|A2|G:2;G:3;G:2;G:2;C:2;');
        A := Format(T.First());
        Check('10 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        A := Format(T.Next());
        Check('11 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;G:3;C:3;');
        A := Format(T.First());
        Check('12 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;G:2;C:2;');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('13 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|G:1;G:2;G:3;G:1;G:1;C:1;');
        A := Format(T.First());
        Check('14 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('15 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;G:2;C:2;');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('16 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|G:1;G:2;G:3;G:1;G:1;C:1;');
        A := Format(T.Last());
        Check('17 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;G:3;G:3;C:3;');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure WDGC_View_A()
    var
        T: TestPage "PFN WDGC";
    begin
        Seed(false);
        L.Take();
        T.OpenView();
        Check('open', L.Take(), 'G:1;G:2;G:3;G:1;G:1;C:1;');
        A := Format(T.First());
        Check('01 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('02 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;G:2;C:2;');
        A := Format(T.Next());
        Check('03 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;G:3;C:3;');
        A := Format(T.First());
        Check('04 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|G:1;G:1;C:1;');
        A := Format(T.First());
        Check('05 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Last());
        Check('06 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;G:3;G:3;C:3;');
        A := Format(T.Last());
        Check('07 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;C:0;G:3;G:3;C:3;');
        A := Format(T.Previous());
        Check('08 Previous', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;G:2;C:2;');
        T.Filter.SetFilter("Line No.", '2..3');
        A := '-';
        Check('09 Filter 2..3', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|2|A2|G:2;G:3;G:2;G:2;C:2;');
        A := Format(T.First());
        Check('10 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        A := Format(T.Next());
        Check('11 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;G:3;C:3;');
        A := Format(T.First());
        Check('12 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;G:2;C:2;');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('13 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|G:1;G:2;G:3;G:1;G:1;C:1;');
        A := Format(T.First());
        Check('14 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('15 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;G:2;C:2;');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('16 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|G:1;G:2;G:3;G:1;G:1;C:1;');
        A := Format(T.Last());
        Check('17 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;G:3;G:3;C:3;');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure WDGC_Edit_S()
    var
        T: TestPage "PFN WDGC";
    begin
        Seed(false);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'G:1;G:2;G:3;G:1;G:1;C:1;');
        A := Format(T.Next());
        Check('01 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|2|A2|G:2;G:2;C:2;|A1,A2,A3,');
        T.Name.SetValue('X');
        A := '-';
        Check('02 Set X', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|2|X||A1,A2,A3,');
        T.Filter.SetFilter("Line No.", '2..3');
        A := '-';
        Check('03 Filter 2..3', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|2|X|G:2;G:3;G:2;G:2;C:2;|A1,X,A3,');
        A := Format(T.Next());
        Check('04 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|3|A3|G:3;G:3;C:3;|A1,X,A3,');
        T.Name.SetValue('Y');
        A := '-';
        Check('05 Set Y', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|3|Y||A1,X,A3,');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('06 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|1|A1|G:1;G:2;G:3;G:1;G:1;C:1;|A1,X,Y,');
        T.Name.SetValue('Z');
        A := '-';
        Check('07 Set Z', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|1|Z||A1,X,Y,');
        A := Format(T.First());
        Check('08 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|1|Z||A1,X,Y,');
        A := Format(T.Next());
        Check('09 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|2|X|G:2;G:2;C:2;|Z,X,Y,');
        T.Name.SetValue('V');
        A := '-';
        Check('10 Set V', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|2|V||Z,X,Y,');
        A := Format(T.Next());
        Check('11 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|3|Y|G:3;G:3;C:3;|Z,V,Y,');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure WDGC_Edit_N()
    var
        T: TestPage "PFN WDGC";
    begin
        Seed(false);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'G:1;G:2;G:3;G:1;G:1;C:1;');
        T.Filter.SetFilter("Line No.", '9');
        A := '-';
        Check('01 Filter 9', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|9||C:9;C:9;');
        A := Format(T.First());
        Check('02 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|9||');
        A := Format(T.Last());
        Check('03 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|9||C:9;C:9;');
        A := Format(T.Next());
        Check('04 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|9||');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('05 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|G:1;G:2;G:3;G:1;G:1;C:1;');
        A := Format(T.First());
        Check('06 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure WDGC_View_N()
    var
        T: TestPage "PFN WDGC";
    begin
        Seed(false);
        L.Take();
        T.OpenView();
        Check('open', L.Take(), 'G:1;G:2;G:3;G:1;G:1;C:1;');
        T.Filter.SetFilter("Line No.", '9');
        A := '-';
        Check('01 Filter 9', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|9||C:9;C:9;');
        A := Format(T.First());
        Check('02 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|9||');
        A := Format(T.Last());
        Check('03 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|9||C:9;C:9;');
        A := Format(T.Next());
        Check('04 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|9||');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('05 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|G:1;G:2;G:3;G:1;G:1;C:1;');
        A := Format(T.First());
        Check('06 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure WDGC_Edit_D()
    var
        T: TestPage "PFN WDGC";
    begin
        Seed(false);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'G:1;G:2;G:3;G:1;G:1;C:1;');
        A := Format(T.Last());
        Check('01 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;G:3;G:3;C:3;');
        A := Format(T.Next());
        Check('02 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|0||C:0;');
        A := Format(T.First());
        Check('03 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|G:1;G:1;C:1;');
        T.New();
        A := '-';
        Check('04 New', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|0||C:0;');
        A := Format(T.First());
        Check('05 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|G:1;G:1;C:1;');
        A := Format(T.Next());
        Check('06 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|0||C:0;');
        T.New();
        A := '-';
        Check('07 New', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|0||C:0;');
        T.Filter.SetFilter("Line No.", '1..2');
        A := '-';
        Check('08 Filter 1..2', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|G:1;G:2;G:1;G:1;C:1;');
        T.New();
        A := '-';
        Check('09 New', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|0||C:0;');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('10 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|G:1;G:2;G:3;G:1;G:1;C:1;');
        T.New();
        A := '-';
        Check('11 New', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|0||C:0;');
        A := Format(T.Last());
        Check('12 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;G:3;G:3;C:3;');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure WTGC_Edit_A()
    var
        T: TestPage "PFN WTGC";
    begin
        Seed(false);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'G:1;G:2;G:3;G:1;G:1;C:1;');
        A := Format(T.First());
        Check('01 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('02 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;G:2;C:2;');
        A := Format(T.Next());
        Check('03 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;G:3;C:3;');
        A := Format(T.First());
        Check('04 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|G:1;G:1;C:1;');
        A := Format(T.First());
        Check('05 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Last());
        Check('06 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;G:3;G:3;C:3;');
        A := Format(T.Last());
        Check('07 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;C:0;G:3;G:3;C:3;');
        A := Format(T.Previous());
        Check('08 Previous', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;G:2;C:2;');
        T.Filter.SetFilter("Line No.", '2..3');
        A := '-';
        Check('09 Filter 2..3', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|2|A2|G:2;G:3;G:2;G:2;C:2;');
        A := Format(T.First());
        Check('10 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        A := Format(T.Next());
        Check('11 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;G:3;C:3;');
        A := Format(T.First());
        Check('12 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;G:2;C:2;');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('13 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|G:1;G:2;G:3;G:1;G:1;C:1;');
        A := Format(T.First());
        Check('14 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('15 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;G:2;C:2;');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('16 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|G:1;G:2;G:3;G:1;G:1;C:1;');
        A := Format(T.Last());
        Check('17 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;G:3;G:3;C:3;');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure WTGC_View_A()
    var
        T: TestPage "PFN WTGC";
    begin
        Seed(false);
        L.Take();
        T.OpenView();
        Check('open', L.Take(), 'G:1;G:2;G:3;G:1;G:1;C:1;');
        A := Format(T.First());
        Check('01 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('02 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;G:2;C:2;');
        A := Format(T.Next());
        Check('03 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;G:3;C:3;');
        A := Format(T.First());
        Check('04 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|G:1;G:1;C:1;');
        A := Format(T.First());
        Check('05 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Last());
        Check('06 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;G:3;G:3;C:3;');
        A := Format(T.Last());
        Check('07 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;C:0;G:3;G:3;C:3;');
        A := Format(T.Previous());
        Check('08 Previous', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;G:2;C:2;');
        T.Filter.SetFilter("Line No.", '2..3');
        A := '-';
        Check('09 Filter 2..3', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|2|A2|G:2;G:3;G:2;G:2;C:2;');
        A := Format(T.First());
        Check('10 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        A := Format(T.Next());
        Check('11 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;G:3;C:3;');
        A := Format(T.First());
        Check('12 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;G:2;C:2;');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('13 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|G:1;G:2;G:3;G:1;G:1;C:1;');
        A := Format(T.First());
        Check('14 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('15 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;G:2;C:2;');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('16 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|G:1;G:2;G:3;G:1;G:1;C:1;');
        A := Format(T.Last());
        Check('17 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;G:3;G:3;C:3;');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure WTGC_Edit_S()
    var
        T: TestPage "PFN WTGC";
    begin
        Seed(false);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'G:1;G:2;G:3;G:1;G:1;C:1;');
        A := Format(T.Next());
        Check('01 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|2|A2|G:2;G:2;C:2;|A1,A2,A3,');
        T.Name.SetValue('X');
        A := '-';
        Check('02 Set X', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|2|X||A1,A2,A3,');
        T.Filter.SetFilter("Line No.", '2..3');
        A := '-';
        Check('03 Filter 2..3', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|2|X|G:2;G:3;G:2;G:2;C:2;|A1,A2,A3,');
        A := Format(T.Next());
        Check('04 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|3|A3|G:3;G:3;C:3;|A1,A2,A3,');
        T.Name.SetValue('Y');
        A := '-';
        Check('05 Set Y', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|3|Y||A1,A2,A3,');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('06 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|1|A1|G:1;G:2;G:3;G:1;G:1;C:1;|A1,A2,A3,');
        T.Name.SetValue('Z');
        A := '-';
        Check('07 Set Z', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|1|Z||A1,A2,A3,');
        A := Format(T.First());
        Check('08 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|1|Z||A1,A2,A3,');
        A := Format(T.Next());
        Check('09 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|2|X|G:2;G:2;C:2;|A1,A2,A3,');
        T.Name.SetValue('V');
        A := '-';
        Check('10 Set V', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|2|V||A1,A2,A3,');
        A := Format(T.Next());
        Check('11 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|3|Y|G:3;G:3;C:3;|A1,A2,A3,');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure WTGC_Edit_N()
    var
        T: TestPage "PFN WTGC";
    begin
        Seed(false);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'G:1;G:2;G:3;G:1;G:1;C:1;');
        T.Filter.SetFilter("Line No.", '9');
        A := '-';
        Check('01 Filter 9', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|9||C:9;C:9;');
        A := Format(T.First());
        Check('02 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|9||');
        A := Format(T.Last());
        Check('03 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|9||C:9;C:9;');
        A := Format(T.Next());
        Check('04 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|9||');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('05 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|G:1;G:2;G:3;G:1;G:1;C:1;');
        A := Format(T.First());
        Check('06 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure WTGC_View_N()
    var
        T: TestPage "PFN WTGC";
    begin
        Seed(false);
        L.Take();
        T.OpenView();
        Check('open', L.Take(), 'G:1;G:2;G:3;G:1;G:1;C:1;');
        T.Filter.SetFilter("Line No.", '9');
        A := '-';
        Check('01 Filter 9', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|9||C:9;C:9;');
        A := Format(T.First());
        Check('02 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|9||');
        A := Format(T.Last());
        Check('03 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|9||C:9;C:9;');
        A := Format(T.Next());
        Check('04 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|9||');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('05 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|G:1;G:2;G:3;G:1;G:1;C:1;');
        A := Format(T.First());
        Check('06 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure WTGC_Edit_D()
    var
        T: TestPage "PFN WTGC";
    begin
        Seed(false);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'G:1;G:2;G:3;G:1;G:1;C:1;');
        A := Format(T.Last());
        Check('01 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;G:3;G:3;C:3;');
        A := Format(T.Next());
        Check('02 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|0||C:0;');
        A := Format(T.First());
        Check('03 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|G:1;G:1;C:1;');
        T.New();
        A := '-';
        Check('04 New', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|0||C:0;');
        A := Format(T.First());
        Check('05 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|G:1;G:1;C:1;');
        A := Format(T.Next());
        Check('06 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|0||C:0;');
        T.New();
        A := '-';
        Check('07 New', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|0||C:0;');
        T.Filter.SetFilter("Line No.", '1..2');
        A := '-';
        Check('08 Filter 1..2', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|G:1;G:2;G:1;G:1;C:1;');
        T.New();
        A := '-';
        Check('09 New', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|0||C:0;');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('10 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|G:1;G:2;G:3;G:1;G:1;C:1;');
        T.New();
        A := '-';
        Check('11 New', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|0||C:0;');
        A := Format(T.Last());
        Check('12 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;G:3;G:3;C:3;');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure LDF_Edit_A()
    var
        T: TestPage "PFN LDF";
    begin
        Seed(false);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'F=><:1;');
        A := Format(T.First());
        Check('01 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('02 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        A := Format(T.Next());
        Check('03 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        A := Format(T.First());
        Check('04 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.First());
        Check('05 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Last());
        Check('06 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        A := Format(T.Last());
        Check('07 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        A := Format(T.Previous());
        Check('08 Previous', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        T.Filter.SetFilter("Line No.", '2..3');
        A := '-';
        Check('09 Filter 2..3', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|2|A2|F-:2;');
        A := Format(T.First());
        Check('10 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        A := Format(T.Next());
        Check('11 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        A := Format(T.First());
        Check('12 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('13 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;');
        A := Format(T.First());
        Check('14 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('15 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('16 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;');
        A := Format(T.Last());
        Check('17 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure LDF_View_A()
    var
        T: TestPage "PFN LDF";
    begin
        Seed(false);
        L.Take();
        T.OpenView();
        Check('open', L.Take(), 'F=><:1;');
        A := Format(T.First());
        Check('01 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('02 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        A := Format(T.Next());
        Check('03 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        A := Format(T.First());
        Check('04 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.First());
        Check('05 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Last());
        Check('06 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        A := Format(T.Last());
        Check('07 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        A := Format(T.Previous());
        Check('08 Previous', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        T.Filter.SetFilter("Line No.", '2..3');
        A := '-';
        Check('09 Filter 2..3', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|2|A2|F-:2;');
        A := Format(T.First());
        Check('10 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        A := Format(T.Next());
        Check('11 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        A := Format(T.First());
        Check('12 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('13 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;');
        A := Format(T.First());
        Check('14 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('15 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('16 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;');
        A := Format(T.Last());
        Check('17 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure LDF_Edit_S()
    var
        T: TestPage "PFN LDF";
    begin
        Seed(false);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'F=><:1;');
        A := Format(T.Next());
        Check('01 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|2|A2||A1,A2,A3,');
        T.Name.SetValue('X');
        A := '-';
        Check('02 Set X', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|2|X||A1,A2,A3,');
        T.Filter.SetFilter("Line No.", '2..3');
        A := '-';
        Check('03 Filter 2..3', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|2|X|F-:2;|A1,X,A3,');
        A := Format(T.Next());
        Check('04 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|3|A3||A1,X,A3,');
        T.Name.SetValue('Y');
        A := '-';
        Check('05 Set Y', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|3|Y||A1,X,A3,');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('06 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|1|A1|F-:1;|A1,X,Y,');
        T.Name.SetValue('Z');
        A := '-';
        Check('07 Set Z', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|1|Z||A1,X,Y,');
        A := Format(T.First());
        Check('08 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|1|Z||A1,X,Y,');
        A := Format(T.Next());
        Check('09 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|2|X||Z,X,Y,');
        T.Name.SetValue('V');
        A := '-';
        Check('10 Set V', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|2|V||Z,X,Y,');
        A := Format(T.Next());
        Check('11 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|3|Y||Z,V,Y,');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure LDF_Edit_N()
    var
        T: TestPage "PFN LDF";
    begin
        Seed(false);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'F=><:1;');
        T.Filter.SetFilter("Line No.", '9');
        A := '-';
        Check('01 Filter 9', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|9||F-:1;');
        A := Format(T.First());
        Check('02 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|9||');
        A := Format(T.Last());
        Check('03 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|9||');
        A := Format(T.Next());
        Check('04 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|9||');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('05 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;');
        A := Format(T.First());
        Check('06 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure LDF_View_N()
    var
        T: TestPage "PFN LDF";
    begin
        Seed(false);
        L.Take();
        T.OpenView();
        Check('open', L.Take(), 'F=><:1;');
        T.Filter.SetFilter("Line No.", '9');
        A := '-';
        Check('01 Filter 9', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|||F-:1;');
        A := Format(T.First());
        Check('02 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|||');
        A := Format(T.Last());
        Check('03 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|||');
        A := Format(T.Next());
        Check('04 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|||');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('05 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;');
        A := Format(T.First());
        Check('06 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure LDF_Edit_D()
    var
        T: TestPage "PFN LDF";
    begin
        Seed(false);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'F=><:1;');
        A := Format(T.Last());
        Check('01 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        A := Format(T.Next());
        Check('02 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|0||');
        A := Format(T.First());
        Check('03 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        T.New();
        A := '-';
        Check('04 New', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|0||');
        A := Format(T.First());
        Check('05 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('06 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|0||');
        T.New();
        A := '-';
        Check('07 New', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|0||');
        T.Filter.SetFilter("Line No.", '1..2');
        A := '-';
        Check('08 Filter 1..2', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;');
        T.New();
        A := '-';
        Check('09 New', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|0||');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('10 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;');
        T.New();
        A := '-';
        Check('11 New', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|0||');
        A := Format(T.Last());
        Check('12 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure LDFN_Edit_A()
    var
        T: TestPage "PFN LDFN";
    begin
        Seed(false);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'F=><:1;N1=1:2;N1=1:3;N1=0:3;N-1=0:1;');
        A := Format(T.First());
        Check('01 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('02 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        A := Format(T.Next());
        Check('03 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        A := Format(T.First());
        Check('04 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.First());
        Check('05 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Last());
        Check('06 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        A := Format(T.Last());
        Check('07 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        A := Format(T.Previous());
        Check('08 Previous', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        T.Filter.SetFilter("Line No.", '2..3');
        A := '-';
        Check('09 Filter 2..3', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|2|A2|F-:2;N1=1:3;N1=0:3;');
        A := Format(T.First());
        Check('10 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        A := Format(T.Next());
        Check('11 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        A := Format(T.First());
        Check('12 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('13 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;N1=1:2;N1=1:3;N1=0:3;');
        A := Format(T.First());
        Check('14 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('15 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('16 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;N1=1:2;N1=1:3;N1=0:3;');
        A := Format(T.Last());
        Check('17 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure LDFN_View_A()
    var
        T: TestPage "PFN LDFN";
    begin
        Seed(false);
        L.Take();
        T.OpenView();
        Check('open', L.Take(), 'F=><:1;N1=1:2;N1=1:3;N1=0:3;N-1=0:1;');
        A := Format(T.First());
        Check('01 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('02 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        A := Format(T.Next());
        Check('03 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        A := Format(T.First());
        Check('04 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.First());
        Check('05 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Last());
        Check('06 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        A := Format(T.Last());
        Check('07 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        A := Format(T.Previous());
        Check('08 Previous', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        T.Filter.SetFilter("Line No.", '2..3');
        A := '-';
        Check('09 Filter 2..3', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|2|A2|F-:2;N1=1:3;N1=0:3;');
        A := Format(T.First());
        Check('10 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        A := Format(T.Next());
        Check('11 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        A := Format(T.First());
        Check('12 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('13 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;N1=1:2;N1=1:3;N1=0:3;');
        A := Format(T.First());
        Check('14 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('15 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('16 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;N1=1:2;N1=1:3;N1=0:3;');
        A := Format(T.Last());
        Check('17 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure LDFN_Edit_S()
    var
        T: TestPage "PFN LDFN";
    begin
        Seed(false);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'F=><:1;N1=1:2;N1=1:3;N1=0:3;N-1=0:1;');
        A := Format(T.Next());
        Check('01 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|2|A2||A1,A2,A3,');
        T.Name.SetValue('X');
        A := '-';
        Check('02 Set X', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|2|X||A1,A2,A3,');
        T.Filter.SetFilter("Line No.", '2..3');
        A := '-';
        Check('03 Filter 2..3', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|2|X|F-:2;N1=1:3;N1=0:3;|A1,X,A3,');
        A := Format(T.Next());
        Check('04 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|3|A3||A1,X,A3,');
        T.Name.SetValue('Y');
        A := '-';
        Check('05 Set Y', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|3|Y||A1,X,A3,');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('06 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|1|A1|F-:1;N1=1:2;N1=1:3;N1=0:3;|A1,X,Y,');
        T.Name.SetValue('Z');
        A := '-';
        Check('07 Set Z', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|1|Z||A1,X,Y,');
        A := Format(T.First());
        Check('08 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|1|Z||A1,X,Y,');
        A := Format(T.Next());
        Check('09 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|2|X||Z,X,Y,');
        T.Name.SetValue('V');
        A := '-';
        Check('10 Set V', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|2|V||Z,X,Y,');
        A := Format(T.Next());
        Check('11 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|3|Y||Z,V,Y,');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure LDFN_Edit_N()
    var
        T: TestPage "PFN LDFN";
    begin
        Seed(false);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'F=><:1;N1=1:2;N1=1:3;N1=0:3;N-1=0:1;');
        T.Filter.SetFilter("Line No.", '9');
        A := '-';
        Check('01 Filter 9', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|9||F-:1;');
        A := Format(T.First());
        Check('02 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|9||');
        A := Format(T.Last());
        Check('03 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|9||');
        A := Format(T.Next());
        Check('04 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|9||');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('05 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;N1=1:2;N1=1:3;N1=0:3;');
        A := Format(T.First());
        Check('06 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure LDFN_View_N()
    var
        T: TestPage "PFN LDFN";
    begin
        Seed(false);
        L.Take();
        T.OpenView();
        Check('open', L.Take(), 'F=><:1;N1=1:2;N1=1:3;N1=0:3;N-1=0:1;');
        T.Filter.SetFilter("Line No.", '9');
        A := '-';
        Check('01 Filter 9', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|||F-:1;');
        A := Format(T.First());
        Check('02 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|||');
        A := Format(T.Last());
        Check('03 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|||');
        A := Format(T.Next());
        Check('04 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|||');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('05 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;N1=1:2;N1=1:3;N1=0:3;');
        A := Format(T.First());
        Check('06 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure LDFN_Edit_D()
    var
        T: TestPage "PFN LDFN";
    begin
        Seed(false);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'F=><:1;N1=1:2;N1=1:3;N1=0:3;N-1=0:1;');
        A := Format(T.Last());
        Check('01 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        A := Format(T.Next());
        Check('02 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|0||');
        A := Format(T.First());
        Check('03 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        T.New();
        A := '-';
        Check('04 New', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|0||');
        A := Format(T.First());
        Check('05 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('06 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|0||');
        T.New();
        A := '-';
        Check('07 New', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|0||');
        T.Filter.SetFilter("Line No.", '1..2');
        A := '-';
        Check('08 Filter 1..2', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;N1=1:2;N1=0:2;');
        T.New();
        A := '-';
        Check('09 New', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|0||');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('10 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;N1=1:2;N1=1:3;N1=0:3;');
        T.New();
        A := '-';
        Check('11 New', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|0||');
        A := Format(T.Last());
        Check('12 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        T.Close();
        Check('close', L.Take(), '');
    end;

    local procedure Check(Step: Text; Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('%1: BC [%2], here [%3]', Step, Want, Got);
    end;

    local procedure Seed(Parts: Boolean)
    var
        Head: Record "PFN Head";
        Line: Record "PFN Line";
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        AddHead('A', 3);
        if not Parts then
            exit;
        AddHead('B', 0);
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
                R += Line.Name + ',';
            until Line.Next() = 0;
    end;
}

codeunit 71102 "PFN Tests 2"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        L: Codeunit "PFN Log";
        A: Text;

    [Test]
    procedure LDFGC_Edit_A()
    var
        T: TestPage "PFN LDFGC";
    begin
        Seed(false);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'F=><:1;G:1;G:2;G:3;G:1;F=:1;G:1;C:1;');
        A := Format(T.First());
        Check('01 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('02 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;');
        A := Format(T.Next());
        Check('03 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;F=:3;G:3;C:3;');
        A := Format(T.First());
        Check('04 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|G:1;F=:1;G:1;C:1;');
        A := Format(T.First());
        Check('05 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Last());
        Check('06 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;G:3;F=:3;G:3;C:3;');
        A := Format(T.Last());
        Check('07 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;C:0;G:3;F=:3;G:3;C:3;');
        A := Format(T.Previous());
        Check('08 Previous', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;');
        T.Filter.SetFilter("Line No.", '2..3');
        A := '-';
        Check('09 Filter 2..3', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|2|A2|F-:2;G:2;G:3;G:2;F=:2;G:2;C:2;');
        A := Format(T.First());
        Check('10 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        A := Format(T.Next());
        Check('11 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;F=:3;G:3;C:3;');
        A := Format(T.First());
        Check('12 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('13 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;G:1;G:2;G:3;G:1;F=:1;G:1;C:1;');
        A := Format(T.First());
        Check('14 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('15 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('16 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;G:1;G:2;G:3;G:1;F=:1;G:1;C:1;');
        A := Format(T.Last());
        Check('17 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;G:3;F=:3;G:3;C:3;');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure LDFGC_View_A()
    var
        T: TestPage "PFN LDFGC";
    begin
        Seed(false);
        L.Take();
        T.OpenView();
        Check('open', L.Take(), 'F=><:1;G:1;G:2;G:3;G:1;F=:1;G:1;C:1;');
        A := Format(T.First());
        Check('01 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('02 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;');
        A := Format(T.Next());
        Check('03 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;F=:3;G:3;C:3;');
        A := Format(T.First());
        Check('04 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|G:1;F=:1;G:1;C:1;');
        A := Format(T.First());
        Check('05 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Last());
        Check('06 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;F=:3;G:3;C:3;');
        A := Format(T.Last());
        Check('07 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        A := Format(T.Previous());
        Check('08 Previous', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;');
        T.Filter.SetFilter("Line No.", '2..3');
        A := '-';
        Check('09 Filter 2..3', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|2|A2|F-:2;G:2;G:3;G:2;F=:2;G:2;C:2;');
        A := Format(T.First());
        Check('10 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        A := Format(T.Next());
        Check('11 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;F=:3;G:3;C:3;');
        A := Format(T.First());
        Check('12 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('13 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;G:1;G:2;G:3;G:1;F=:1;G:1;C:1;');
        A := Format(T.First());
        Check('14 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('15 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('16 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;G:1;G:2;G:3;G:1;F=:1;G:1;C:1;');
        A := Format(T.Last());
        Check('17 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;F=:3;G:3;C:3;');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure LDFGC_Edit_S()
    var
        T: TestPage "PFN LDFGC";
    begin
        Seed(false);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'F=><:1;G:1;G:2;G:3;G:1;F=:1;G:1;C:1;');
        A := Format(T.Next());
        Check('01 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;|A1,A2,A3,');
        T.Name.SetValue('X');
        A := '-';
        Check('02 Set X', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|2|X||A1,A2,A3,');
        T.Filter.SetFilter("Line No.", '2..3');
        A := '-';
        Check('03 Filter 2..3', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|2|X|F-:2;G:2;G:3;G:2;F=:2;G:2;C:2;|A1,X,A3,');
        A := Format(T.Next());
        Check('04 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|3|A3|G:3;F=:3;G:3;C:3;|A1,X,A3,');
        T.Name.SetValue('Y');
        A := '-';
        Check('05 Set Y', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|3|Y||A1,X,A3,');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('06 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|1|A1|F-:1;G:1;G:2;G:3;G:1;F=:1;G:1;C:1;|A1,X,Y,');
        T.Name.SetValue('Z');
        A := '-';
        Check('07 Set Z', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|1|Z||A1,X,Y,');
        A := Format(T.First());
        Check('08 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|1|Z||A1,X,Y,');
        A := Format(T.Next());
        Check('09 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|2|X|G:2;F=:2;G:2;C:2;|Z,X,Y,');
        T.Name.SetValue('V');
        A := '-';
        Check('10 Set V', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|2|V||Z,X,Y,');
        A := Format(T.Next());
        Check('11 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|3|Y|G:3;F=:3;G:3;C:3;|Z,V,Y,');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure LDFGC_Edit_N()
    var
        T: TestPage "PFN LDFGC";
    begin
        Seed(false);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'F=><:1;G:1;G:2;G:3;G:1;F=:1;G:1;C:1;');
        T.Filter.SetFilter("Line No.", '9');
        A := '-';
        Check('01 Filter 9', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|9||F-:1;C:9;C:9;');
        A := Format(T.First());
        Check('02 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|9||');
        A := Format(T.Last());
        Check('03 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|9||C:9;C:9;');
        A := Format(T.Next());
        Check('04 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|9||');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('05 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;G:1;G:2;G:3;G:1;F=:1;G:1;C:1;');
        A := Format(T.First());
        Check('06 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure LDFGC_View_N()
    var
        T: TestPage "PFN LDFGC";
    begin
        Seed(false);
        L.Take();
        T.OpenView();
        Check('open', L.Take(), 'F=><:1;G:1;G:2;G:3;G:1;F=:1;G:1;C:1;');
        T.Filter.SetFilter("Line No.", '9');
        A := '-';
        Check('01 Filter 9', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|||F-:1;');
        A := Format(T.First());
        Check('02 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|||');
        A := Format(T.Last());
        Check('03 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|||');
        A := Format(T.Next());
        Check('04 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|||');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('05 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;G:1;G:2;G:3;G:1;F=:1;G:1;C:1;');
        A := Format(T.First());
        Check('06 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure LDFGC_Edit_D()
    var
        T: TestPage "PFN LDFGC";
    begin
        Seed(false);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'F=><:1;G:1;G:2;G:3;G:1;F=:1;G:1;C:1;');
        A := Format(T.Last());
        Check('01 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;G:3;F=:3;G:3;C:3;');
        A := Format(T.Next());
        Check('02 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|0||C:0;');
        A := Format(T.First());
        Check('03 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|G:1;F=:1;G:1;C:1;');
        T.New();
        A := '-';
        Check('04 New', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|0||C:0;');
        A := Format(T.First());
        Check('05 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|G:1;F=:1;G:1;C:1;');
        A := Format(T.Next());
        Check('06 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|0||C:0;');
        T.New();
        A := '-';
        Check('07 New', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|0||C:0;');
        T.Filter.SetFilter("Line No.", '1..2');
        A := '-';
        Check('08 Filter 1..2', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;G:1;G:2;G:1;F=:1;G:1;C:1;');
        T.New();
        A := '-';
        Check('09 New', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|0||C:0;');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('10 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;G:1;G:2;G:3;G:1;F=:1;G:1;C:1;');
        T.New();
        A := '-';
        Check('11 New', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|0||C:0;');
        A := Format(T.Last());
        Check('12 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;G:3;F=:3;G:3;C:3;');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure LDAll_Edit_A()
    var
        T: TestPage "PFN LDAll";
    begin
        Seed(false);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'F=><:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;N-1=0:1;F=:1;G:1;C:1;');
        A := Format(T.First());
        Check('01 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('02 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;');
        A := Format(T.Next());
        Check('03 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;F=:3;G:3;C:3;');
        A := Format(T.First());
        Check('04 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|G:1;F=:1;G:1;C:1;');
        A := Format(T.First());
        Check('05 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Last());
        Check('06 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;G:3;F=:3;G:3;C:3;');
        A := Format(T.Last());
        Check('07 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;C:0;G:3;F=:3;G:3;C:3;');
        A := Format(T.Previous());
        Check('08 Previous', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;');
        T.Filter.SetFilter("Line No.", '2..3');
        A := '-';
        Check('09 Filter 2..3', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|2|A2|F-:2;G:2;N1=1:3;G:3;N1=0:3;G:2;F=:2;G:2;C:2;');
        A := Format(T.First());
        Check('10 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        A := Format(T.Next());
        Check('11 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;F=:3;G:3;C:3;');
        A := Format(T.First());
        Check('12 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('13 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;F=:1;G:1;C:1;');
        A := Format(T.First());
        Check('14 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('15 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('16 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;F=:1;G:1;C:1;');
        A := Format(T.Last());
        Check('17 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;G:3;F=:3;G:3;C:3;');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure LDAll_View_A()
    var
        T: TestPage "PFN LDAll";
    begin
        Seed(false);
        L.Take();
        T.OpenView();
        Check('open', L.Take(), 'F=><:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;N-1=0:1;F=:1;G:1;C:1;');
        A := Format(T.First());
        Check('01 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('02 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;');
        A := Format(T.Next());
        Check('03 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;F=:3;G:3;C:3;');
        A := Format(T.First());
        Check('04 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|G:1;F=:1;G:1;C:1;');
        A := Format(T.First());
        Check('05 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Last());
        Check('06 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;F=:3;G:3;C:3;');
        A := Format(T.Last());
        Check('07 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        A := Format(T.Previous());
        Check('08 Previous', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;');
        T.Filter.SetFilter("Line No.", '2..3');
        A := '-';
        Check('09 Filter 2..3', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|2|A2|F-:2;G:2;N1=1:3;G:3;N1=0:3;G:2;F=:2;G:2;C:2;');
        A := Format(T.First());
        Check('10 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        A := Format(T.Next());
        Check('11 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;F=:3;G:3;C:3;');
        A := Format(T.First());
        Check('12 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('13 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;F=:1;G:1;C:1;');
        A := Format(T.First());
        Check('14 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('15 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('16 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;F=:1;G:1;C:1;');
        A := Format(T.Last());
        Check('17 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;F=:3;G:3;C:3;');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure LDAll_Edit_S()
    var
        T: TestPage "PFN LDAll";
    begin
        Seed(false);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'F=><:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;N-1=0:1;F=:1;G:1;C:1;');
        A := Format(T.Next());
        Check('01 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;|A1,A2,A3,');
        T.Name.SetValue('X');
        A := '-';
        Check('02 Set X', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|2|X||A1,A2,A3,');
        T.Filter.SetFilter("Line No.", '2..3');
        A := '-';
        Check('03 Filter 2..3', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|2|X|M:2;F-:2;G:2;N1=1:3;G:3;N1=0:3;G:2;F=:2;G:2;C:2;|A1,X,A3,');
        A := Format(T.Next());
        Check('04 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|3|A3|G:3;F=:3;G:3;C:3;|A1,X,A3,');
        T.Name.SetValue('Y');
        A := '-';
        Check('05 Set Y', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|3|Y||A1,X,A3,');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('06 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|1|A1|M:3;F-:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;F=:1;G:1;C:1;|A1,X,Y,');
        T.Name.SetValue('Z');
        A := '-';
        Check('07 Set Z', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|1|Z||A1,X,Y,');
        A := Format(T.First());
        Check('08 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|1|Z||A1,X,Y,');
        A := Format(T.Next());
        Check('09 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|2|X|M:1;G:2;F=:2;G:2;C:2;|Z,X,Y,');
        T.Name.SetValue('V');
        A := '-';
        Check('10 Set V', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|2|V||Z,X,Y,');
        A := Format(T.Next());
        Check('11 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|3|Y|M:2;G:3;F=:3;G:3;C:3;|Z,V,Y,');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure LDAll_Edit_N()
    var
        T: TestPage "PFN LDAll";
    begin
        Seed(false);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'F=><:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;N-1=0:1;F=:1;G:1;C:1;');
        T.Filter.SetFilter("Line No.", '9');
        A := '-';
        Check('01 Filter 9', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|9||F-:1;C:9;C:9;');
        A := Format(T.First());
        Check('02 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|9||');
        A := Format(T.Last());
        Check('03 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|9||C:9;C:9;');
        A := Format(T.Next());
        Check('04 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|9||');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('05 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;F=:1;G:1;C:1;');
        A := Format(T.First());
        Check('06 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure LDAll_View_N()
    var
        T: TestPage "PFN LDAll";
    begin
        Seed(false);
        L.Take();
        T.OpenView();
        Check('open', L.Take(), 'F=><:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;N-1=0:1;F=:1;G:1;C:1;');
        T.Filter.SetFilter("Line No.", '9');
        A := '-';
        Check('01 Filter 9', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|||F-:1;');
        A := Format(T.First());
        Check('02 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|||');
        A := Format(T.Last());
        Check('03 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|||');
        A := Format(T.Next());
        Check('04 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|||');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('05 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;F=:1;G:1;C:1;');
        A := Format(T.First());
        Check('06 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure LDAll_Edit_D()
    var
        T: TestPage "PFN LDAll";
    begin
        Seed(false);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'F=><:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;N-1=0:1;F=:1;G:1;C:1;');
        A := Format(T.Last());
        Check('01 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;G:3;F=:3;G:3;C:3;');
        A := Format(T.Next());
        Check('02 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|0||C:0;');
        A := Format(T.First());
        Check('03 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|G:1;F=:1;G:1;C:1;');
        T.New();
        A := '-';
        Check('04 New', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|0||C:0;');
        A := Format(T.First());
        Check('05 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|G:1;F=:1;G:1;C:1;');
        A := Format(T.Next());
        Check('06 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|0||C:0;');
        T.New();
        A := '-';
        Check('07 New', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|0||C:0;');
        T.Filter.SetFilter("Line No.", '1..2');
        A := '-';
        Check('08 Filter 1..2', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;G:1;N1=1:2;G:2;N1=0:2;G:1;F=:1;G:1;C:1;');
        T.New();
        A := '-';
        Check('09 New', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|0||C:0;');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('10 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;F=:1;G:1;C:1;');
        T.New();
        A := '-';
        Check('11 New', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|0||C:0;');
        A := Format(T.Last());
        Check('12 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;G:3;F=:3;G:3;C:3;');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure LTAll_Edit_A()
    var
        T: TestPage "PFN LTAll";
    begin
        Seed(false);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'F=>:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;N-1=0:1;F=:1;G:1;C:1;');
        A := Format(T.First());
        Check('01 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('02 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;');
        A := Format(T.Next());
        Check('03 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;F=:3;G:3;C:3;');
        A := Format(T.First());
        Check('04 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|G:1;F=:1;G:1;C:1;');
        A := Format(T.First());
        Check('05 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Last());
        Check('06 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;G:3;F=:3;G:3;C:3;');
        A := Format(T.Last());
        Check('07 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;C:0;G:3;F=:3;G:3;C:3;');
        A := Format(T.Previous());
        Check('08 Previous', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;');
        T.Filter.SetFilter("Line No.", '2..3');
        A := '-';
        Check('09 Filter 2..3', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|2|A2|F-:2;G:2;N1=1:3;G:3;N1=0:3;G:2;F=:2;G:2;C:2;');
        A := Format(T.First());
        Check('10 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        A := Format(T.Next());
        Check('11 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;F=:3;G:3;C:3;');
        A := Format(T.First());
        Check('12 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('13 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;F=:1;G:1;C:1;');
        A := Format(T.First());
        Check('14 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('15 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('16 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;F=:1;G:1;C:1;');
        A := Format(T.Last());
        Check('17 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;G:3;F=:3;G:3;C:3;');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure LTAll_View_A()
    var
        T: TestPage "PFN LTAll";
    begin
        Seed(false);
        L.Take();
        T.OpenView();
        Check('open', L.Take(), 'F=>:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;N-1=0:1;F=:1;G:1;C:1;');
        A := Format(T.First());
        Check('01 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('02 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;');
        A := Format(T.Next());
        Check('03 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;F=:3;G:3;C:3;');
        A := Format(T.First());
        Check('04 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|G:1;F=:1;G:1;C:1;');
        A := Format(T.First());
        Check('05 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Last());
        Check('06 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;F=:3;G:3;C:3;');
        A := Format(T.Last());
        Check('07 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        A := Format(T.Previous());
        Check('08 Previous', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;');
        T.Filter.SetFilter("Line No.", '2..3');
        A := '-';
        Check('09 Filter 2..3', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|2|A2|F-:2;G:2;N1=1:3;G:3;N1=0:3;G:2;F=:2;G:2;C:2;');
        A := Format(T.First());
        Check('10 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        A := Format(T.Next());
        Check('11 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;F=:3;G:3;C:3;');
        A := Format(T.First());
        Check('12 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('13 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;F=:1;G:1;C:1;');
        A := Format(T.First());
        Check('14 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('15 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('16 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;F=:1;G:1;C:1;');
        A := Format(T.Last());
        Check('17 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;F=:3;G:3;C:3;');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure LTAll_Edit_S()
    var
        T: TestPage "PFN LTAll";
    begin
        Seed(false);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'F=>:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;N-1=0:1;F=:1;G:1;C:1;');
        A := Format(T.Next());
        Check('01 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;|A1,A2,A3,');
        T.Name.SetValue('X');
        A := '-';
        Check('02 Set X', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|2|X||A1,A2,A3,');
        T.Filter.SetFilter("Line No.", '2..3');
        A := '-';
        Check('03 Filter 2..3', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|2|X|M:2;F-:2;G:2;N1=1:3;G:3;N1=0:3;G:2;F=:2;G:2;C:2;|A1,A2,A3,');
        A := Format(T.Next());
        Check('04 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|3|A3|G:3;F=:3;G:3;C:3;|A1,A2,A3,');
        T.Name.SetValue('Y');
        A := '-';
        Check('05 Set Y', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|3|Y||A1,A2,A3,');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('06 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|1|A1|M:3;F-:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;F=:1;G:1;C:1;|A1,A2,A3,');
        T.Name.SetValue('Z');
        A := '-';
        Check('07 Set Z', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|1|Z||A1,A2,A3,');
        A := Format(T.First());
        Check('08 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|1|Z||A1,A2,A3,');
        A := Format(T.Next());
        Check('09 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|2|X|M:1;G:2;F=:2;G:2;C:2;|A1,A2,A3,');
        T.Name.SetValue('V');
        A := '-';
        Check('10 Set V', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|2|V||A1,A2,A3,');
        A := Format(T.Next());
        Check('11 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|3|Y|M:2;G:3;F=:3;G:3;C:3;|A1,A2,A3,');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure LTAll_Edit_N()
    var
        T: TestPage "PFN LTAll";
    begin
        Seed(false);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'F=>:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;N-1=0:1;F=:1;G:1;C:1;');
        T.Filter.SetFilter("Line No.", '9');
        A := '-';
        Check('01 Filter 9', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|9||F-:1;C:9;C:9;');
        A := Format(T.First());
        Check('02 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|9||');
        A := Format(T.Last());
        Check('03 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|9||C:9;C:9;');
        A := Format(T.Next());
        Check('04 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|9||');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('05 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;F=:1;G:1;C:1;');
        A := Format(T.First());
        Check('06 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure LTAll_View_N()
    var
        T: TestPage "PFN LTAll";
    begin
        Seed(false);
        L.Take();
        T.OpenView();
        Check('open', L.Take(), 'F=>:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;N-1=0:1;F=:1;G:1;C:1;');
        T.Filter.SetFilter("Line No.", '9');
        A := '-';
        Check('01 Filter 9', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|||F-:1;');
        A := Format(T.First());
        Check('02 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|||');
        A := Format(T.Last());
        Check('03 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|||');
        A := Format(T.Next());
        Check('04 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|||');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('05 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;F=:1;G:1;C:1;');
        A := Format(T.First());
        Check('06 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure LTAll_Edit_D()
    var
        T: TestPage "PFN LTAll";
    begin
        Seed(false);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'F=>:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;N-1=0:1;F=:1;G:1;C:1;');
        A := Format(T.Last());
        Check('01 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;G:3;F=:3;G:3;C:3;');
        A := Format(T.Next());
        Check('02 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|0||C:0;');
        A := Format(T.First());
        Check('03 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|G:1;F=:1;G:1;C:1;');
        T.New();
        A := '-';
        Check('04 New', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|0||C:0;');
        A := Format(T.First());
        Check('05 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|G:1;F=:1;G:1;C:1;');
        A := Format(T.Next());
        Check('06 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|0||C:0;');
        T.New();
        A := '-';
        Check('07 New', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|0||C:0;');
        T.Filter.SetFilter("Line No.", '1..2');
        A := '-';
        Check('08 Filter 1..2', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;G:1;N1=1:2;G:2;N1=0:2;G:1;F=:1;G:1;C:1;');
        T.New();
        A := '-';
        Check('09 New', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|0||C:0;');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('10 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;F=:1;G:1;C:1;');
        T.New();
        A := '-';
        Check('11 New', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|0||C:0;');
        A := Format(T.Last());
        Check('12 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;G:3;F=:3;G:3;C:3;');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure LDGC_Edit_A()
    var
        T: TestPage "PFN LDGC";
    begin
        Seed(false);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'G:1;G:2;G:3;G:1;G:1;C:1;');
        A := Format(T.First());
        Check('01 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('02 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;G:2;C:2;');
        A := Format(T.Next());
        Check('03 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;G:3;C:3;');
        A := Format(T.First());
        Check('04 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|G:1;G:1;C:1;');
        A := Format(T.First());
        Check('05 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Last());
        Check('06 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;G:3;G:3;C:3;');
        A := Format(T.Last());
        Check('07 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;C:0;G:3;G:3;C:3;');
        A := Format(T.Previous());
        Check('08 Previous', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;G:2;C:2;');
        T.Filter.SetFilter("Line No.", '2..3');
        A := '-';
        Check('09 Filter 2..3', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|2|A2|G:2;G:3;G:2;G:2;C:2;');
        A := Format(T.First());
        Check('10 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        A := Format(T.Next());
        Check('11 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;G:3;C:3;');
        A := Format(T.First());
        Check('12 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;G:2;C:2;');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('13 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|G:1;G:2;G:3;G:1;G:1;C:1;');
        A := Format(T.First());
        Check('14 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('15 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;G:2;C:2;');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('16 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|G:1;G:2;G:3;G:1;G:1;C:1;');
        A := Format(T.Last());
        Check('17 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;G:3;G:3;C:3;');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure LDGC_View_A()
    var
        T: TestPage "PFN LDGC";
    begin
        Seed(false);
        L.Take();
        T.OpenView();
        Check('open', L.Take(), 'G:1;G:2;G:3;G:1;G:1;C:1;');
        A := Format(T.First());
        Check('01 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('02 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;G:2;C:2;');
        A := Format(T.Next());
        Check('03 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;G:3;C:3;');
        A := Format(T.First());
        Check('04 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|G:1;G:1;C:1;');
        A := Format(T.First());
        Check('05 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Last());
        Check('06 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;G:3;C:3;');
        A := Format(T.Last());
        Check('07 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        A := Format(T.Previous());
        Check('08 Previous', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;G:2;C:2;');
        T.Filter.SetFilter("Line No.", '2..3');
        A := '-';
        Check('09 Filter 2..3', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|2|A2|G:2;G:3;G:2;G:2;C:2;');
        A := Format(T.First());
        Check('10 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        A := Format(T.Next());
        Check('11 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;G:3;C:3;');
        A := Format(T.First());
        Check('12 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;G:2;C:2;');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('13 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|G:1;G:2;G:3;G:1;G:1;C:1;');
        A := Format(T.First());
        Check('14 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('15 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;G:2;C:2;');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('16 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|G:1;G:2;G:3;G:1;G:1;C:1;');
        A := Format(T.Last());
        Check('17 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;G:3;C:3;');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure LDGC_Edit_S()
    var
        T: TestPage "PFN LDGC";
    begin
        Seed(false);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'G:1;G:2;G:3;G:1;G:1;C:1;');
        A := Format(T.Next());
        Check('01 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|2|A2|G:2;G:2;C:2;|A1,A2,A3,');
        T.Name.SetValue('X');
        A := '-';
        Check('02 Set X', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|2|X||A1,A2,A3,');
        T.Filter.SetFilter("Line No.", '2..3');
        A := '-';
        Check('03 Filter 2..3', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|2|X|G:2;G:3;G:2;G:2;C:2;|A1,X,A3,');
        A := Format(T.Next());
        Check('04 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|3|A3|G:3;G:3;C:3;|A1,X,A3,');
        T.Name.SetValue('Y');
        A := '-';
        Check('05 Set Y', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|3|Y||A1,X,A3,');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('06 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|1|A1|G:1;G:2;G:3;G:1;G:1;C:1;|A1,X,Y,');
        T.Name.SetValue('Z');
        A := '-';
        Check('07 Set Z', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|1|Z||A1,X,Y,');
        A := Format(T.First());
        Check('08 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|1|Z||A1,X,Y,');
        A := Format(T.Next());
        Check('09 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|2|X|G:2;G:2;C:2;|Z,X,Y,');
        T.Name.SetValue('V');
        A := '-';
        Check('10 Set V', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|2|V||Z,X,Y,');
        A := Format(T.Next());
        Check('11 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|3|Y|G:3;G:3;C:3;|Z,V,Y,');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure LDGC_Edit_N()
    var
        T: TestPage "PFN LDGC";
    begin
        Seed(false);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'G:1;G:2;G:3;G:1;G:1;C:1;');
        T.Filter.SetFilter("Line No.", '9');
        A := '-';
        Check('01 Filter 9', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|9||C:9;C:9;');
        A := Format(T.First());
        Check('02 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|9||');
        A := Format(T.Last());
        Check('03 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|9||C:9;C:9;');
        A := Format(T.Next());
        Check('04 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|9||');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('05 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|G:1;G:2;G:3;G:1;G:1;C:1;');
        A := Format(T.First());
        Check('06 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure LDGC_View_N()
    var
        T: TestPage "PFN LDGC";
    begin
        Seed(false);
        L.Take();
        T.OpenView();
        Check('open', L.Take(), 'G:1;G:2;G:3;G:1;G:1;C:1;');
        T.Filter.SetFilter("Line No.", '9');
        A := '-';
        Check('01 Filter 9', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|||');
        A := Format(T.First());
        Check('02 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|||');
        A := Format(T.Last());
        Check('03 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|||');
        A := Format(T.Next());
        Check('04 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'No|||');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('05 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|G:1;G:2;G:3;G:1;G:1;C:1;');
        A := Format(T.First());
        Check('06 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure LDGC_Edit_D()
    var
        T: TestPage "PFN LDGC";
    begin
        Seed(false);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'G:1;G:2;G:3;G:1;G:1;C:1;');
        A := Format(T.Last());
        Check('01 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;G:3;G:3;C:3;');
        A := Format(T.Next());
        Check('02 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|0||C:0;');
        A := Format(T.First());
        Check('03 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|G:1;G:1;C:1;');
        T.New();
        A := '-';
        Check('04 New', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|0||C:0;');
        A := Format(T.First());
        Check('05 First', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|1|A1|G:1;G:1;C:1;');
        A := Format(T.Next());
        Check('06 Next', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|0||C:0;');
        T.New();
        A := '-';
        Check('07 New', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|0||C:0;');
        T.Filter.SetFilter("Line No.", '1..2');
        A := '-';
        Check('08 Filter 1..2', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|G:1;G:2;G:1;G:1;C:1;');
        T.New();
        A := '-';
        Check('09 New', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|0||C:0;');
        T.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('10 Filter', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|1|A1|G:1;G:2;G:3;G:1;G:1;C:1;');
        T.New();
        A := '-';
        Check('11 New', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), '-|0||C:0;');
        A := Format(T.Last());
        Check('12 Last', A + '|' + T."Line No.".Value() + '|' + T.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;G:3;G:3;C:3;');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure CPF_Edit_H()
    var
        T: TestPage "PFN CPF";
    begin
        Seed(true);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'F=><:1;');
        A := Format(T.Lines.First());
        Check('01 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('02 HNext', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|0||F=><:1;');
        A := Format(T.Lines.First());
        Check('03 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|0||');
        A := Format(T.Lines.Last());
        Check('04 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|0||');
        A := Format(T.Lines.First());
        Check('05 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|0||');
        A := Format(T.Next());
        Check('06 HNext', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|C1|F=><:1;');
        A := Format(T.Lines.First());
        Check('07 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|C1|');
        A := Format(T.Next());
        Check('08 HNext', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|D1|F=><:1;');
        A := Format(T.Lines.Next());
        Check('09 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|D2|');
        A := Format(T.Lines.First());
        Check('10 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|D1|');
        A := Format(T.Previous());
        Check('11 HPrevious', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|C1|F=><:1;');
        A := Format(T.Previous());
        Check('12 HPrevious', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|0||F=><:1;');
        A := Format(T.Lines.First());
        Check('13 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|0||');
        A := Format(T.First());
        Check('14 HFirst', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|F=><:3;');
        A := Format(T.Lines.First());
        Check('15 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure CPF_View_H()
    var
        T: TestPage "PFN CPF";
    begin
        Seed(true);
        L.Take();
        T.OpenView();
        Check('open', L.Take(), 'F=><:1;');
        A := Format(T.Lines.First());
        Check('01 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('02 HNext', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|||F=><:1;');
        A := Format(T.Lines.First());
        Check('03 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|||');
        A := Format(T.Lines.Last());
        Check('04 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|||');
        A := Format(T.Lines.First());
        Check('05 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|||');
        A := Format(T.Next());
        Check('06 HNext', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|C1|F=><:1;');
        A := Format(T.Lines.First());
        Check('07 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|C1|');
        A := Format(T.Next());
        Check('08 HNext', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|D1|F=><:1;');
        A := Format(T.Lines.Next());
        Check('09 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|D2|');
        A := Format(T.Lines.First());
        Check('10 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|D1|');
        A := Format(T.Previous());
        Check('11 HPrevious', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|C1|F=><:1;');
        A := Format(T.Previous());
        Check('12 HPrevious', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|||F=><:1;');
        A := Format(T.Lines.First());
        Check('13 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|||');
        A := Format(T.First());
        Check('14 HFirst', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|F=><:3;');
        A := Format(T.Lines.First());
        Check('15 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure CPF_Edit_A()
    var
        T: TestPage "PFN CPF";
    begin
        Seed(true);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'F=><:1;');
        A := Format(T.Lines.First());
        Check('01 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Lines.Next());
        Check('02 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        A := Format(T.Lines.Next());
        Check('03 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        A := Format(T.Lines.First());
        Check('04 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Lines.First());
        Check('05 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Lines.Last());
        Check('06 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        A := Format(T.Lines.Last());
        Check('07 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        A := Format(T.Lines.Previous());
        Check('08 Previous', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        T.Lines.Filter.SetFilter("Line No.", '2..3');
        A := '-';
        Check('09 Filter 2..3', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|2|A2|F-:2;');
        A := Format(T.Lines.First());
        Check('10 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        A := Format(T.Lines.Next());
        Check('11 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        A := Format(T.Lines.First());
        Check('12 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        T.Lines.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('13 Filter', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;');
        A := Format(T.Lines.First());
        Check('14 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Lines.Next());
        Check('15 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        T.Lines.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('16 Filter', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;');
        A := Format(T.Lines.Last());
        Check('17 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure CPF_View_A()
    var
        T: TestPage "PFN CPF";
    begin
        Seed(true);
        L.Take();
        T.OpenView();
        Check('open', L.Take(), 'F=><:1;');
        A := Format(T.Lines.First());
        Check('01 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Lines.Next());
        Check('02 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        A := Format(T.Lines.Next());
        Check('03 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        A := Format(T.Lines.First());
        Check('04 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Lines.First());
        Check('05 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Lines.Last());
        Check('06 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        A := Format(T.Lines.Last());
        Check('07 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        A := Format(T.Lines.Previous());
        Check('08 Previous', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        T.Lines.Filter.SetFilter("Line No.", '2..3');
        A := '-';
        Check('09 Filter 2..3', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|2|A2|F-:2;');
        A := Format(T.Lines.First());
        Check('10 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        A := Format(T.Lines.Next());
        Check('11 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        A := Format(T.Lines.First());
        Check('12 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        T.Lines.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('13 Filter', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;');
        A := Format(T.Lines.First());
        Check('14 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Lines.Next());
        Check('15 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        T.Lines.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('16 Filter', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;');
        A := Format(T.Lines.Last());
        Check('17 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure CPF_Edit_S()
    var
        T: TestPage "PFN CPF";
    begin
        Seed(true);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'F=><:1;');
        A := Format(T.Lines.Next());
        Check('01 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|2|A2||A1,A2,A3,');
        T.Lines.Name.SetValue('X');
        A := '-';
        Check('02 Set X', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|2|X||A1,A2,A3,');
        T.Lines.Filter.SetFilter("Line No.", '2..3');
        A := '-';
        Check('03 Filter 2..3', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|2|X|F-:2;|A1,X,A3,');
        A := Format(T.Lines.Next());
        Check('04 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|3|A3||A1,X,A3,');
        T.Lines.Name.SetValue('Y');
        A := '-';
        Check('05 Set Y', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|3|Y||A1,X,A3,');
        T.Lines.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('06 Filter', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|1|A1|F-:1;|A1,X,Y,');
        T.Lines.Name.SetValue('Z');
        A := '-';
        Check('07 Set Z', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|1|Z||A1,X,Y,');
        A := Format(T.Lines.First());
        Check('08 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|1|Z||A1,X,Y,');
        A := Format(T.Lines.Next());
        Check('09 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|2|X||Z,X,Y,');
        T.Lines.Name.SetValue('V');
        A := '-';
        Check('10 Set V', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|2|V||Z,X,Y,');
        A := Format(T.Lines.Next());
        Check('11 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|3|Y||Z,V,Y,');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure CPF_Edit_N()
    var
        T: TestPage "PFN CPF";
    begin
        Seed(true);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'F=><:1;');
        T.Lines.Filter.SetFilter("Line No.", '9');
        A := '-';
        Check('01 Filter 9', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|9||F-:1;');
        A := Format(T.Lines.First());
        Check('02 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|9||');
        A := Format(T.Lines.Last());
        Check('03 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|9||');
        A := Format(T.Lines.Next());
        Check('04 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|9||');
        T.Lines.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('05 Filter', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;');
        A := Format(T.Lines.First());
        Check('06 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        T.Close();
        Check('close', L.Take(), '');
    end;

    local procedure Check(Step: Text; Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('%1: BC [%2], here [%3]', Step, Want, Got);
    end;

    local procedure Seed(Parts: Boolean)
    var
        Head: Record "PFN Head";
        Line: Record "PFN Line";
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        AddHead('A', 3);
        if not Parts then
            exit;
        AddHead('B', 0);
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
                R += Line.Name + ',';
            until Line.Next() = 0;
    end;
}

codeunit 71103 "PFN Tests 3"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        L: Codeunit "PFN Log";
        A: Text;

    [Test]
    procedure CPF_Edit_D()
    var
        T: TestPage "PFN CPF";
    begin
        Seed(true);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'F=><:1;');
        A := Format(T.Lines.Last());
        Check('01 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        A := Format(T.Lines.Next());
        Check('02 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|0||');
        A := Format(T.Lines.First());
        Check('03 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        T.Lines.New();
        A := '-';
        Check('04 New', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|0||');
        A := Format(T.Lines.First());
        Check('05 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Lines.Next());
        Check('06 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|0||');
        T.Lines.New();
        A := '-';
        Check('07 New', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|0||');
        T.Lines.Filter.SetFilter("Line No.", '1..2');
        A := '-';
        Check('08 Filter 1..2', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;');
        T.Lines.New();
        A := '-';
        Check('09 New', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|0||');
        T.Lines.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('10 Filter', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;');
        T.Lines.New();
        A := '-';
        Check('11 New', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|0||');
        A := Format(T.Lines.Last());
        Check('12 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure CPFN_Edit_H()
    var
        T: TestPage "PFN CPFN";
    begin
        Seed(true);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'F=><:1;N1=1:2;N1=1:3;N1=0:3;N-1=0:1;');
        A := Format(T.Lines.First());
        Check('01 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('02 HNext', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|0||F=><:1;');
        A := Format(T.Lines.First());
        Check('03 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|0||');
        A := Format(T.Lines.Last());
        Check('04 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|0||');
        A := Format(T.Lines.First());
        Check('05 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|0||');
        A := Format(T.Next());
        Check('06 HNext', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|C1|F=><:1;N1=0:1;N-1=0:1;');
        A := Format(T.Lines.First());
        Check('07 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|C1|');
        A := Format(T.Next());
        Check('08 HNext', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|D1|F=><:1;N1=1:2;N1=0:2;N-1=0:1;');
        A := Format(T.Lines.Next());
        Check('09 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|D2|');
        A := Format(T.Lines.First());
        Check('10 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|D1|');
        A := Format(T.Previous());
        Check('11 HPrevious', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|C1|F=><:1;N1=0:1;N-1=0:1;');
        A := Format(T.Previous());
        Check('12 HPrevious', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|0||F=><:1;');
        A := Format(T.Lines.First());
        Check('13 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|0||');
        A := Format(T.First());
        Check('14 HFirst', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|F=><:3;N1=0:3;N-1=-1:2;N-1=-1:1;N-1=0:1;');
        A := Format(T.Lines.First());
        Check('15 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure CPFN_View_H()
    var
        T: TestPage "PFN CPFN";
    begin
        Seed(true);
        L.Take();
        T.OpenView();
        Check('open', L.Take(), 'F=><:1;N1=1:2;N1=1:3;N1=0:3;N-1=0:1;');
        A := Format(T.Lines.First());
        Check('01 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('02 HNext', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|||F=><:1;');
        A := Format(T.Lines.First());
        Check('03 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|||');
        A := Format(T.Lines.Last());
        Check('04 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|||');
        A := Format(T.Lines.First());
        Check('05 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|||');
        A := Format(T.Next());
        Check('06 HNext', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|C1|F=><:1;N1=0:1;N-1=0:1;');
        A := Format(T.Lines.First());
        Check('07 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|C1|');
        A := Format(T.Next());
        Check('08 HNext', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|D1|F=><:1;N1=1:2;N1=0:2;N-1=0:1;');
        A := Format(T.Lines.Next());
        Check('09 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|D2|');
        A := Format(T.Lines.First());
        Check('10 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|D1|');
        A := Format(T.Previous());
        Check('11 HPrevious', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|C1|F=><:1;N1=0:1;N-1=0:1;');
        A := Format(T.Previous());
        Check('12 HPrevious', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|||F=><:1;');
        A := Format(T.Lines.First());
        Check('13 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|||');
        A := Format(T.First());
        Check('14 HFirst', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|F=><:3;N1=0:3;N-1=-1:2;N-1=-1:1;N-1=0:1;');
        A := Format(T.Lines.First());
        Check('15 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure CPFN_Edit_A()
    var
        T: TestPage "PFN CPFN";
    begin
        Seed(true);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'F=><:1;N1=1:2;N1=1:3;N1=0:3;N-1=0:1;');
        A := Format(T.Lines.First());
        Check('01 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Lines.Next());
        Check('02 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        A := Format(T.Lines.Next());
        Check('03 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        A := Format(T.Lines.First());
        Check('04 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Lines.First());
        Check('05 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Lines.Last());
        Check('06 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        A := Format(T.Lines.Last());
        Check('07 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        A := Format(T.Lines.Previous());
        Check('08 Previous', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        T.Lines.Filter.SetFilter("Line No.", '2..3');
        A := '-';
        Check('09 Filter 2..3', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|2|A2|F-:2;N1=1:3;N1=0:3;');
        A := Format(T.Lines.First());
        Check('10 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        A := Format(T.Lines.Next());
        Check('11 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        A := Format(T.Lines.First());
        Check('12 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        T.Lines.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('13 Filter', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;N1=1:2;N1=1:3;N1=0:3;');
        A := Format(T.Lines.First());
        Check('14 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Lines.Next());
        Check('15 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        T.Lines.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('16 Filter', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;N1=1:2;N1=1:3;N1=0:3;');
        A := Format(T.Lines.Last());
        Check('17 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure CPFN_View_A()
    var
        T: TestPage "PFN CPFN";
    begin
        Seed(true);
        L.Take();
        T.OpenView();
        Check('open', L.Take(), 'F=><:1;N1=1:2;N1=1:3;N1=0:3;N-1=0:1;');
        A := Format(T.Lines.First());
        Check('01 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Lines.Next());
        Check('02 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        A := Format(T.Lines.Next());
        Check('03 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        A := Format(T.Lines.First());
        Check('04 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Lines.First());
        Check('05 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Lines.Last());
        Check('06 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        A := Format(T.Lines.Last());
        Check('07 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        A := Format(T.Lines.Previous());
        Check('08 Previous', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        T.Lines.Filter.SetFilter("Line No.", '2..3');
        A := '-';
        Check('09 Filter 2..3', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|2|A2|F-:2;N1=1:3;N1=0:3;');
        A := Format(T.Lines.First());
        Check('10 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        A := Format(T.Lines.Next());
        Check('11 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        A := Format(T.Lines.First());
        Check('12 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        T.Lines.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('13 Filter', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;N1=1:2;N1=1:3;N1=0:3;');
        A := Format(T.Lines.First());
        Check('14 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Lines.Next());
        Check('15 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        T.Lines.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('16 Filter', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;N1=1:2;N1=1:3;N1=0:3;');
        A := Format(T.Lines.Last());
        Check('17 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure CPFN_Edit_S()
    var
        T: TestPage "PFN CPFN";
    begin
        Seed(true);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'F=><:1;N1=1:2;N1=1:3;N1=0:3;N-1=0:1;');
        A := Format(T.Lines.Next());
        Check('01 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|2|A2||A1,A2,A3,');
        T.Lines.Name.SetValue('X');
        A := '-';
        Check('02 Set X', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|2|X||A1,A2,A3,');
        T.Lines.Filter.SetFilter("Line No.", '2..3');
        A := '-';
        Check('03 Filter 2..3', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|2|X|F-:2;N1=1:3;N1=0:3;|A1,X,A3,');
        A := Format(T.Lines.Next());
        Check('04 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|3|A3||A1,X,A3,');
        T.Lines.Name.SetValue('Y');
        A := '-';
        Check('05 Set Y', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|3|Y||A1,X,A3,');
        T.Lines.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('06 Filter', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|1|A1|F-:1;N1=1:2;N1=1:3;N1=0:3;|A1,X,Y,');
        T.Lines.Name.SetValue('Z');
        A := '-';
        Check('07 Set Z', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|1|Z||A1,X,Y,');
        A := Format(T.Lines.First());
        Check('08 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|1|Z||A1,X,Y,');
        A := Format(T.Lines.Next());
        Check('09 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|2|X||Z,X,Y,');
        T.Lines.Name.SetValue('V');
        A := '-';
        Check('10 Set V', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|2|V||Z,X,Y,');
        A := Format(T.Lines.Next());
        Check('11 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|3|Y||Z,V,Y,');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure CPFN_Edit_N()
    var
        T: TestPage "PFN CPFN";
    begin
        Seed(true);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'F=><:1;N1=1:2;N1=1:3;N1=0:3;N-1=0:1;');
        T.Lines.Filter.SetFilter("Line No.", '9');
        A := '-';
        Check('01 Filter 9', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|9||F-:1;');
        A := Format(T.Lines.First());
        Check('02 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|9||');
        A := Format(T.Lines.Last());
        Check('03 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|9||');
        A := Format(T.Lines.Next());
        Check('04 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|9||');
        T.Lines.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('05 Filter', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;N1=1:2;N1=1:3;N1=0:3;');
        A := Format(T.Lines.First());
        Check('06 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure CPFN_Edit_D()
    var
        T: TestPage "PFN CPFN";
    begin
        Seed(true);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'F=><:1;N1=1:2;N1=1:3;N1=0:3;N-1=0:1;');
        A := Format(T.Lines.Last());
        Check('01 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        A := Format(T.Lines.Next());
        Check('02 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|0||');
        A := Format(T.Lines.First());
        Check('03 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        T.Lines.New();
        A := '-';
        Check('04 New', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|0||');
        A := Format(T.Lines.First());
        Check('05 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Lines.Next());
        Check('06 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|0||');
        T.Lines.New();
        A := '-';
        Check('07 New', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|0||');
        T.Lines.Filter.SetFilter("Line No.", '1..2');
        A := '-';
        Check('08 Filter 1..2', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;N1=1:2;N1=0:2;');
        T.Lines.New();
        A := '-';
        Check('09 New', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|0||');
        T.Lines.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('10 Filter', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;N1=1:2;N1=1:3;N1=0:3;');
        T.Lines.New();
        A := '-';
        Check('11 New', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|0||');
        A := Format(T.Lines.Last());
        Check('12 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure CPFGC_Edit_H()
    var
        T: TestPage "PFN CPFGC";
    begin
        Seed(true);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'F=><:1;G:1;G:2;G:3;G:1;F=:1;G:1;C:1;');
        A := Format(T.Lines.First());
        Check('01 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('02 HNext', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|0||F=><:1;C:0;C:0;C:0;');
        A := Format(T.Lines.First());
        Check('03 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|0||');
        A := Format(T.Lines.Last());
        Check('04 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|0||C:0;C:0;');
        A := Format(T.Lines.First());
        Check('05 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|0||');
        A := Format(T.Next());
        Check('06 HNext', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|C1|F=><:1;G:1;F=:1;G:1;C:1;');
        A := Format(T.Lines.First());
        Check('07 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|C1|');
        A := Format(T.Next());
        Check('08 HNext', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|D1|F=><:1;G:1;G:2;G:1;F=:1;G:1;C:1;');
        A := Format(T.Lines.Next());
        Check('09 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|D2|G:2;F=:2;G:2;C:2;');
        A := Format(T.Lines.First());
        Check('10 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|D1|G:1;F=:1;G:1;C:1;');
        A := Format(T.Previous());
        Check('11 HPrevious', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|C1|F=><:1;G:1;F=:1;G:1;C:1;');
        A := Format(T.Previous());
        Check('12 HPrevious', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|0||F=><:1;C:0;C:0;C:0;');
        A := Format(T.Lines.First());
        Check('13 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|0||');
        A := Format(T.First());
        Check('14 HFirst', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|F=><:3;G:3;G:2;G:1;G:3;F=:3;G:3;C:3;');
        A := Format(T.Lines.First());
        Check('15 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|G:1;F=:1;G:1;C:1;');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure CPFGC_View_H()
    var
        T: TestPage "PFN CPFGC";
    begin
        Seed(true);
        L.Take();
        T.OpenView();
        Check('open', L.Take(), 'F=><:1;G:1;G:2;G:3;G:1;F=:1;G:1;C:1;');
        A := Format(T.Lines.First());
        Check('01 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('02 HNext', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|||F=><:1;C:0;');
        A := Format(T.Lines.First());
        Check('03 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|||');
        A := Format(T.Lines.Last());
        Check('04 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|||');
        A := Format(T.Lines.First());
        Check('05 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|||');
        A := Format(T.Next());
        Check('06 HNext', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|C1|F=><:1;G:1;F=:1;G:1;C:1;');
        A := Format(T.Lines.First());
        Check('07 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|C1|');
        A := Format(T.Next());
        Check('08 HNext', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|D1|F=><:1;G:1;G:2;G:1;F=:1;G:1;C:1;');
        A := Format(T.Lines.Next());
        Check('09 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|D2|G:2;F=:2;G:2;C:2;');
        A := Format(T.Lines.First());
        Check('10 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|D1|G:1;F=:1;G:1;C:1;');
        A := Format(T.Previous());
        Check('11 HPrevious', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|C1|F=><:1;G:1;F=:1;G:1;C:1;');
        A := Format(T.Previous());
        Check('12 HPrevious', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|||F=><:1;C:0;');
        A := Format(T.Lines.First());
        Check('13 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|||');
        A := Format(T.First());
        Check('14 HFirst', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|F=><:3;G:3;G:2;G:1;G:3;F=:3;G:3;C:3;');
        A := Format(T.Lines.First());
        Check('15 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|G:1;F=:1;G:1;C:1;');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure CPFGC_Edit_A()
    var
        T: TestPage "PFN CPFGC";
    begin
        Seed(true);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'F=><:1;G:1;G:2;G:3;G:1;F=:1;G:1;C:1;');
        A := Format(T.Lines.First());
        Check('01 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Lines.Next());
        Check('02 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;');
        A := Format(T.Lines.Next());
        Check('03 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;F=:3;G:3;C:3;');
        A := Format(T.Lines.First());
        Check('04 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|G:1;F=:1;G:1;C:1;');
        A := Format(T.Lines.First());
        Check('05 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Lines.Last());
        Check('06 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;G:3;F=:3;G:3;C:3;');
        A := Format(T.Lines.Last());
        Check('07 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;C:0;G:3;F=:3;G:3;C:3;');
        A := Format(T.Lines.Previous());
        Check('08 Previous', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;');
        T.Lines.Filter.SetFilter("Line No.", '2..3');
        A := '-';
        Check('09 Filter 2..3', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|2|A2|F-:2;G:2;G:3;G:2;F=:2;G:2;C:2;');
        A := Format(T.Lines.First());
        Check('10 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        A := Format(T.Lines.Next());
        Check('11 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;F=:3;G:3;C:3;');
        A := Format(T.Lines.First());
        Check('12 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;');
        T.Lines.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('13 Filter', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;G:1;G:2;G:3;G:1;F=:1;G:1;C:1;');
        A := Format(T.Lines.First());
        Check('14 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Lines.Next());
        Check('15 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;');
        T.Lines.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('16 Filter', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;G:1;G:2;G:3;G:1;F=:1;G:1;C:1;');
        A := Format(T.Lines.Last());
        Check('17 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;G:3;F=:3;G:3;C:3;');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure CPFGC_View_A()
    var
        T: TestPage "PFN CPFGC";
    begin
        Seed(true);
        L.Take();
        T.OpenView();
        Check('open', L.Take(), 'F=><:1;G:1;G:2;G:3;G:1;F=:1;G:1;C:1;');
        A := Format(T.Lines.First());
        Check('01 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Lines.Next());
        Check('02 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;');
        A := Format(T.Lines.Next());
        Check('03 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;F=:3;G:3;C:3;');
        A := Format(T.Lines.First());
        Check('04 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|G:1;F=:1;G:1;C:1;');
        A := Format(T.Lines.First());
        Check('05 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Lines.Last());
        Check('06 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;F=:3;G:3;C:3;');
        A := Format(T.Lines.Last());
        Check('07 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        A := Format(T.Lines.Previous());
        Check('08 Previous', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;');
        T.Lines.Filter.SetFilter("Line No.", '2..3');
        A := '-';
        Check('09 Filter 2..3', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|2|A2|F-:2;G:2;G:3;G:2;F=:2;G:2;C:2;');
        A := Format(T.Lines.First());
        Check('10 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        A := Format(T.Lines.Next());
        Check('11 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;F=:3;G:3;C:3;');
        A := Format(T.Lines.First());
        Check('12 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;');
        T.Lines.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('13 Filter', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;G:1;G:2;G:3;G:1;F=:1;G:1;C:1;');
        A := Format(T.Lines.First());
        Check('14 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Lines.Next());
        Check('15 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;');
        T.Lines.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('16 Filter', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;G:1;G:2;G:3;G:1;F=:1;G:1;C:1;');
        A := Format(T.Lines.Last());
        Check('17 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;F=:3;G:3;C:3;');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure CPFGC_Edit_S()
    var
        T: TestPage "PFN CPFGC";
    begin
        Seed(true);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'F=><:1;G:1;G:2;G:3;G:1;F=:1;G:1;C:1;');
        A := Format(T.Lines.Next());
        Check('01 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;|A1,A2,A3,');
        T.Lines.Name.SetValue('X');
        A := '-';
        Check('02 Set X', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|2|X||A1,A2,A3,');
        T.Lines.Filter.SetFilter("Line No.", '2..3');
        A := '-';
        Check('03 Filter 2..3', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|2|X|F-:2;G:2;G:3;G:2;F=:2;G:2;C:2;|A1,X,A3,');
        A := Format(T.Lines.Next());
        Check('04 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|3|A3|G:3;F=:3;G:3;C:3;|A1,X,A3,');
        T.Lines.Name.SetValue('Y');
        A := '-';
        Check('05 Set Y', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|3|Y||A1,X,A3,');
        T.Lines.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('06 Filter', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|1|A1|F-:1;G:1;G:2;G:3;G:1;F=:1;G:1;C:1;|A1,X,Y,');
        T.Lines.Name.SetValue('Z');
        A := '-';
        Check('07 Set Z', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|1|Z||A1,X,Y,');
        A := Format(T.Lines.First());
        Check('08 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|1|Z||A1,X,Y,');
        A := Format(T.Lines.Next());
        Check('09 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|2|X|G:2;F=:2;G:2;C:2;|Z,X,Y,');
        T.Lines.Name.SetValue('V');
        A := '-';
        Check('10 Set V', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|2|V||Z,X,Y,');
        A := Format(T.Lines.Next());
        Check('11 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|3|Y|G:3;F=:3;G:3;C:3;|Z,V,Y,');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure CPFGC_Edit_N()
    var
        T: TestPage "PFN CPFGC";
    begin
        Seed(true);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'F=><:1;G:1;G:2;G:3;G:1;F=:1;G:1;C:1;');
        T.Lines.Filter.SetFilter("Line No.", '9');
        A := '-';
        Check('01 Filter 9', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|9||F-:1;C:9;C:9;C:9;');
        A := Format(T.Lines.First());
        Check('02 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|9||');
        A := Format(T.Lines.Last());
        Check('03 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|9||C:9;C:9;');
        A := Format(T.Lines.Next());
        Check('04 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|9||');
        T.Lines.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('05 Filter', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;G:1;G:2;G:3;G:1;F=:1;G:1;C:1;');
        A := Format(T.Lines.First());
        Check('06 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure CPFGC_Edit_D()
    var
        T: TestPage "PFN CPFGC";
    begin
        Seed(true);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'F=><:1;G:1;G:2;G:3;G:1;F=:1;G:1;C:1;');
        A := Format(T.Lines.Last());
        Check('01 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;G:3;F=:3;G:3;C:3;');
        A := Format(T.Lines.Next());
        Check('02 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|0||C:0;');
        A := Format(T.Lines.First());
        Check('03 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|G:1;F=:1;G:1;C:1;');
        T.Lines.New();
        A := '-';
        Check('04 New', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|0||C:0;');
        A := Format(T.Lines.First());
        Check('05 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|G:1;F=:1;G:1;C:1;');
        A := Format(T.Lines.Next());
        Check('06 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|0||C:0;');
        T.Lines.New();
        A := '-';
        Check('07 New', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|0||C:0;');
        T.Lines.Filter.SetFilter("Line No.", '1..2');
        A := '-';
        Check('08 Filter 1..2', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;G:1;G:2;G:1;F=:1;G:1;C:1;');
        T.Lines.New();
        A := '-';
        Check('09 New', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|0||C:0;');
        T.Lines.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('10 Filter', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;G:1;G:2;G:3;G:1;F=:1;G:1;C:1;');
        T.Lines.New();
        A := '-';
        Check('11 New', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|0||C:0;');
        A := Format(T.Lines.Last());
        Check('12 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;G:3;F=:3;G:3;C:3;');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure DPFGC_Edit_H()
    var
        T: TestPage "PFN DPFGC";
    begin
        Seed(true);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'F=><:1;G:1;G:2;G:3;G:1;F=:1;G:1;C:1;');
        A := Format(T.Lines.First());
        Check('01 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('02 HNext', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|0||F=><:1;C:0;C:0;C:0;');
        A := Format(T.Lines.First());
        Check('03 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|0||');
        A := Format(T.Lines.Last());
        Check('04 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|0||C:0;C:0;');
        A := Format(T.Lines.First());
        Check('05 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|0||');
        A := Format(T.Next());
        Check('06 HNext', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|C1|F=><:1;G:1;F=:1;G:1;C:1;');
        A := Format(T.Lines.First());
        Check('07 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|C1|');
        A := Format(T.Next());
        Check('08 HNext', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|D1|F=><:1;G:1;G:2;G:1;F=:1;G:1;C:1;');
        A := Format(T.Lines.Next());
        Check('09 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|D2|G:2;F=:2;G:2;C:2;');
        A := Format(T.Lines.First());
        Check('10 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|D1|G:1;F=:1;G:1;C:1;');
        A := Format(T.Previous());
        Check('11 HPrevious', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|C1|F=><:1;G:1;F=:1;G:1;C:1;');
        A := Format(T.Previous());
        Check('12 HPrevious', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|0||F=><:1;C:0;C:0;C:0;');
        A := Format(T.Lines.First());
        Check('13 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|0||');
        A := Format(T.First());
        Check('14 HFirst', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|F=><:3;G:3;G:2;G:1;G:3;F=:3;G:3;C:3;');
        A := Format(T.Lines.First());
        Check('15 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|G:1;F=:1;G:1;C:1;');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure DPFGC_View_H()
    var
        T: TestPage "PFN DPFGC";
    begin
        Seed(true);
        L.Take();
        T.OpenView();
        Check('open', L.Take(), 'F=><:1;G:1;G:2;G:3;G:1;F=:1;G:1;C:1;');
        A := Format(T.Lines.First());
        Check('01 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('02 HNext', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|||F=><:1;C:0;');
        A := Format(T.Lines.First());
        Check('03 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|||');
        A := Format(T.Lines.Last());
        Check('04 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|||');
        A := Format(T.Lines.First());
        Check('05 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|||');
        A := Format(T.Next());
        Check('06 HNext', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|C1|F=><:1;G:1;F=:1;G:1;C:1;');
        A := Format(T.Lines.First());
        Check('07 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|C1|');
        A := Format(T.Next());
        Check('08 HNext', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|D1|F=><:1;G:1;G:2;G:1;F=:1;G:1;C:1;');
        A := Format(T.Lines.Next());
        Check('09 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|D2|G:2;F=:2;G:2;C:2;');
        A := Format(T.Lines.First());
        Check('10 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|D1|G:1;F=:1;G:1;C:1;');
        A := Format(T.Previous());
        Check('11 HPrevious', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|C1|F=><:1;G:1;F=:1;G:1;C:1;');
        A := Format(T.Previous());
        Check('12 HPrevious', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|||F=><:1;C:0;');
        A := Format(T.Lines.First());
        Check('13 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|||');
        A := Format(T.First());
        Check('14 HFirst', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|F=><:3;G:3;G:2;G:1;G:3;F=:3;G:3;C:3;');
        A := Format(T.Lines.First());
        Check('15 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|G:1;F=:1;G:1;C:1;');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure DPFGC_Edit_A()
    var
        T: TestPage "PFN DPFGC";
    begin
        Seed(true);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'F=><:1;G:1;G:2;G:3;G:1;F=:1;G:1;C:1;');
        A := Format(T.Lines.First());
        Check('01 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Lines.Next());
        Check('02 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;');
        A := Format(T.Lines.Next());
        Check('03 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;F=:3;G:3;C:3;');
        A := Format(T.Lines.First());
        Check('04 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|G:1;F=:1;G:1;C:1;');
        A := Format(T.Lines.First());
        Check('05 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Lines.Last());
        Check('06 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;G:3;F=:3;G:3;C:3;');
        A := Format(T.Lines.Last());
        Check('07 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;C:0;G:3;F=:3;G:3;C:3;');
        A := Format(T.Lines.Previous());
        Check('08 Previous', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;');
        T.Lines.Filter.SetFilter("Line No.", '2..3');
        A := '-';
        Check('09 Filter 2..3', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|2|A2|F-:2;G:2;G:3;G:2;F=:2;G:2;C:2;');
        A := Format(T.Lines.First());
        Check('10 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        A := Format(T.Lines.Next());
        Check('11 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;F=:3;G:3;C:3;');
        A := Format(T.Lines.First());
        Check('12 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;');
        T.Lines.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('13 Filter', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;G:1;G:2;G:3;G:1;F=:1;G:1;C:1;');
        A := Format(T.Lines.First());
        Check('14 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Lines.Next());
        Check('15 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;');
        T.Lines.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('16 Filter', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;G:1;G:2;G:3;G:1;F=:1;G:1;C:1;');
        A := Format(T.Lines.Last());
        Check('17 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;G:3;F=:3;G:3;C:3;');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure CPAll_Edit_H()
    var
        T: TestPage "PFN CPAll";
    begin
        Seed(true);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'F=><:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;N-1=0:1;F=:1;G:1;C:1;');
        A := Format(T.Lines.First());
        Check('01 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('02 HNext', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|0||F=><:1;C:0;C:0;C:0;');
        A := Format(T.Lines.First());
        Check('03 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|0||');
        A := Format(T.Lines.Last());
        Check('04 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|0||C:0;C:0;');
        A := Format(T.Lines.First());
        Check('05 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|0||');
        A := Format(T.Next());
        Check('06 HNext', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|C1|F=><:1;G:1;N1=0:1;N-1=0:1;F=:1;G:1;C:1;');
        A := Format(T.Lines.First());
        Check('07 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|C1|');
        A := Format(T.Next());
        Check('08 HNext', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|D1|F=><:1;G:1;N1=1:2;G:2;N1=0:2;G:1;N-1=0:1;F=:1;G:1;C:1;');
        A := Format(T.Lines.Next());
        Check('09 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|D2|G:2;F=:2;G:2;C:2;');
        A := Format(T.Lines.First());
        Check('10 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|D1|G:1;F=:1;G:1;C:1;');
        A := Format(T.Previous());
        Check('11 HPrevious', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|C1|F=><:1;G:1;N1=0:1;N-1=0:1;F=:1;G:1;C:1;');
        A := Format(T.Previous());
        Check('12 HPrevious', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|0||F=><:1;C:0;C:0;C:0;');
        A := Format(T.Lines.First());
        Check('13 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|0||');
        A := Format(T.First());
        Check('14 HFirst', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|F=><:3;G:3;N1=0:3;N-1=-1:2;G:2;N-1=-1:1;G:1;N-1=0:1;G:3;F=:3;G:3;C:3;');
        A := Format(T.Lines.First());
        Check('15 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|G:1;F=:1;G:1;C:1;');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure CPAll_View_H()
    var
        T: TestPage "PFN CPAll";
    begin
        Seed(true);
        L.Take();
        T.OpenView();
        Check('open', L.Take(), 'F=><:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;N-1=0:1;F=:1;G:1;C:1;');
        A := Format(T.Lines.First());
        Check('01 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('02 HNext', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|||F=><:1;C:0;');
        A := Format(T.Lines.First());
        Check('03 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|||');
        A := Format(T.Lines.Last());
        Check('04 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|||');
        A := Format(T.Lines.First());
        Check('05 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|||');
        A := Format(T.Next());
        Check('06 HNext', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|C1|F=><:1;G:1;N1=0:1;N-1=0:1;F=:1;G:1;C:1;');
        A := Format(T.Lines.First());
        Check('07 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|C1|');
        A := Format(T.Next());
        Check('08 HNext', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|D1|F=><:1;G:1;N1=1:2;G:2;N1=0:2;G:1;N-1=0:1;F=:1;G:1;C:1;');
        A := Format(T.Lines.Next());
        Check('09 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|D2|G:2;F=:2;G:2;C:2;');
        A := Format(T.Lines.First());
        Check('10 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|D1|G:1;F=:1;G:1;C:1;');
        A := Format(T.Previous());
        Check('11 HPrevious', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|C1|F=><:1;G:1;N1=0:1;N-1=0:1;F=:1;G:1;C:1;');
        A := Format(T.Previous());
        Check('12 HPrevious', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|||F=><:1;C:0;');
        A := Format(T.Lines.First());
        Check('13 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|||');
        A := Format(T.First());
        Check('14 HFirst', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|F=><:3;G:3;N1=0:3;N-1=-1:2;G:2;N-1=-1:1;G:1;N-1=0:1;G:3;F=:3;G:3;C:3;');
        A := Format(T.Lines.First());
        Check('15 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|G:1;F=:1;G:1;C:1;');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure CPAll_Edit_A()
    var
        T: TestPage "PFN CPAll";
    begin
        Seed(true);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'F=><:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;N-1=0:1;F=:1;G:1;C:1;');
        A := Format(T.Lines.First());
        Check('01 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Lines.Next());
        Check('02 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;');
        A := Format(T.Lines.Next());
        Check('03 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;F=:3;G:3;C:3;');
        A := Format(T.Lines.First());
        Check('04 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|G:1;F=:1;G:1;C:1;');
        A := Format(T.Lines.First());
        Check('05 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Lines.Last());
        Check('06 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;G:3;F=:3;G:3;C:3;');
        A := Format(T.Lines.Last());
        Check('07 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;C:0;G:3;F=:3;G:3;C:3;');
        A := Format(T.Lines.Previous());
        Check('08 Previous', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;');
        T.Lines.Filter.SetFilter("Line No.", '2..3');
        A := '-';
        Check('09 Filter 2..3', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|2|A2|F-:2;G:2;N1=1:3;G:3;N1=0:3;G:2;F=:2;G:2;C:2;');
        A := Format(T.Lines.First());
        Check('10 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        A := Format(T.Lines.Next());
        Check('11 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;F=:3;G:3;C:3;');
        A := Format(T.Lines.First());
        Check('12 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;');
        T.Lines.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('13 Filter', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;F=:1;G:1;C:1;');
        A := Format(T.Lines.First());
        Check('14 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Lines.Next());
        Check('15 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;');
        T.Lines.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('16 Filter', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;F=:1;G:1;C:1;');
        A := Format(T.Lines.Last());
        Check('17 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;G:3;F=:3;G:3;C:3;');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure CPAll_View_A()
    var
        T: TestPage "PFN CPAll";
    begin
        Seed(true);
        L.Take();
        T.OpenView();
        Check('open', L.Take(), 'F=><:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;N-1=0:1;F=:1;G:1;C:1;');
        A := Format(T.Lines.First());
        Check('01 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Lines.Next());
        Check('02 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;');
        A := Format(T.Lines.Next());
        Check('03 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;F=:3;G:3;C:3;');
        A := Format(T.Lines.First());
        Check('04 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|G:1;F=:1;G:1;C:1;');
        A := Format(T.Lines.First());
        Check('05 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Lines.Last());
        Check('06 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;F=:3;G:3;C:3;');
        A := Format(T.Lines.Last());
        Check('07 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        A := Format(T.Lines.Previous());
        Check('08 Previous', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;');
        T.Lines.Filter.SetFilter("Line No.", '2..3');
        A := '-';
        Check('09 Filter 2..3', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|2|A2|F-:2;G:2;N1=1:3;G:3;N1=0:3;G:2;F=:2;G:2;C:2;');
        A := Format(T.Lines.First());
        Check('10 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        A := Format(T.Lines.Next());
        Check('11 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;F=:3;G:3;C:3;');
        A := Format(T.Lines.First());
        Check('12 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;');
        T.Lines.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('13 Filter', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;F=:1;G:1;C:1;');
        A := Format(T.Lines.First());
        Check('14 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Lines.Next());
        Check('15 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;');
        T.Lines.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('16 Filter', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;F=:1;G:1;C:1;');
        A := Format(T.Lines.Last());
        Check('17 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;F=:3;G:3;C:3;');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure CPAll_Edit_S()
    var
        T: TestPage "PFN CPAll";
    begin
        Seed(true);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'F=><:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;N-1=0:1;F=:1;G:1;C:1;');
        A := Format(T.Lines.Next());
        Check('01 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;|A1,A2,A3,');
        T.Lines.Name.SetValue('X');
        A := '-';
        Check('02 Set X', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|2|X||A1,A2,A3,');
        T.Lines.Filter.SetFilter("Line No.", '2..3');
        A := '-';
        Check('03 Filter 2..3', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|2|X|M:2;F-:2;G:2;N1=1:3;G:3;N1=0:3;G:2;F=:2;G:2;C:2;|A1,X,A3,');
        A := Format(T.Lines.Next());
        Check('04 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|3|A3|G:3;F=:3;G:3;C:3;|A1,X,A3,');
        T.Lines.Name.SetValue('Y');
        A := '-';
        Check('05 Set Y', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|3|Y||A1,X,A3,');
        T.Lines.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('06 Filter', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|1|A1|M:3;F-:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;F=:1;G:1;C:1;|A1,X,Y,');
        T.Lines.Name.SetValue('Z');
        A := '-';
        Check('07 Set Z', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|1|Z||A1,X,Y,');
        A := Format(T.Lines.First());
        Check('08 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|1|Z||A1,X,Y,');
        A := Format(T.Lines.Next());
        Check('09 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|2|X|M:1;G:2;F=:2;G:2;C:2;|Z,X,Y,');
        T.Lines.Name.SetValue('V');
        A := '-';
        Check('10 Set V', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|2|V||Z,X,Y,');
        A := Format(T.Lines.Next());
        Check('11 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|3|Y|M:2;G:3;F=:3;G:3;C:3;|Z,V,Y,');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure CPAll_Edit_N()
    var
        T: TestPage "PFN CPAll";
    begin
        Seed(true);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'F=><:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;N-1=0:1;F=:1;G:1;C:1;');
        T.Lines.Filter.SetFilter("Line No.", '9');
        A := '-';
        Check('01 Filter 9', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|9||F-:1;C:9;C:9;C:9;');
        A := Format(T.Lines.First());
        Check('02 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|9||');
        A := Format(T.Lines.Last());
        Check('03 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|9||C:9;C:9;');
        A := Format(T.Lines.Next());
        Check('04 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|9||');
        T.Lines.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('05 Filter', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;F=:1;G:1;C:1;');
        A := Format(T.Lines.First());
        Check('06 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure CPAll_Edit_D()
    var
        T: TestPage "PFN CPAll";
    begin
        Seed(true);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'F=><:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;N-1=0:1;F=:1;G:1;C:1;');
        A := Format(T.Lines.Last());
        Check('01 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;G:3;F=:3;G:3;C:3;');
        A := Format(T.Lines.Next());
        Check('02 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|0||C:0;');
        A := Format(T.Lines.First());
        Check('03 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|G:1;F=:1;G:1;C:1;');
        T.Lines.New();
        A := '-';
        Check('04 New', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|0||C:0;');
        A := Format(T.Lines.First());
        Check('05 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|G:1;F=:1;G:1;C:1;');
        A := Format(T.Lines.Next());
        Check('06 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|0||C:0;');
        T.Lines.New();
        A := '-';
        Check('07 New', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|0||C:0;');
        T.Lines.Filter.SetFilter("Line No.", '1..2');
        A := '-';
        Check('08 Filter 1..2', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;G:1;N1=1:2;G:2;N1=0:2;G:1;F=:1;G:1;C:1;');
        T.Lines.New();
        A := '-';
        Check('09 New', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|0||C:0;');
        T.Lines.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('10 Filter', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;F=:1;G:1;C:1;');
        T.Lines.New();
        A := '-';
        Check('11 New', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|0||C:0;');
        A := Format(T.Lines.Last());
        Check('12 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;G:3;F=:3;G:3;C:3;');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure DPAll_Edit_H()
    var
        T: TestPage "PFN DPAll";
    begin
        Seed(true);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'F=><:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;N-1=0:1;F=:1;G:1;C:1;');
        A := Format(T.Lines.First());
        Check('01 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('02 HNext', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|0||F=><:1;C:0;C:0;C:0;');
        A := Format(T.Lines.First());
        Check('03 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|0||');
        A := Format(T.Lines.Last());
        Check('04 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|0||C:0;C:0;');
        A := Format(T.Lines.First());
        Check('05 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|0||');
        A := Format(T.Next());
        Check('06 HNext', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|C1|F=><:1;G:1;N1=0:1;N-1=0:1;F=:1;G:1;C:1;');
        A := Format(T.Lines.First());
        Check('07 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|C1|');
        A := Format(T.Next());
        Check('08 HNext', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|D1|F=><:1;G:1;N1=1:2;G:2;N1=0:2;G:1;N-1=0:1;F=:1;G:1;C:1;');
        A := Format(T.Lines.Next());
        Check('09 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|D2|G:2;F=:2;G:2;C:2;');
        A := Format(T.Lines.First());
        Check('10 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|D1|G:1;F=:1;G:1;C:1;');
        A := Format(T.Previous());
        Check('11 HPrevious', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|C1|F=><:1;G:1;N1=0:1;N-1=0:1;F=:1;G:1;C:1;');
        A := Format(T.Previous());
        Check('12 HPrevious', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|0||F=><:1;C:0;C:0;C:0;');
        A := Format(T.Lines.First());
        Check('13 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|0||');
        A := Format(T.First());
        Check('14 HFirst', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|F=><:3;G:3;N1=0:3;N-1=-1:2;G:2;N-1=-1:1;G:1;N-1=0:1;G:3;F=:3;G:3;C:3;');
        A := Format(T.Lines.First());
        Check('15 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|G:1;F=:1;G:1;C:1;');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure DPAll_View_H()
    var
        T: TestPage "PFN DPAll";
    begin
        Seed(true);
        L.Take();
        T.OpenView();
        Check('open', L.Take(), 'F=><:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;N-1=0:1;F=:1;G:1;C:1;');
        A := Format(T.Lines.First());
        Check('01 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('02 HNext', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|||F=><:1;C:0;');
        A := Format(T.Lines.First());
        Check('03 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|||');
        A := Format(T.Lines.Last());
        Check('04 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|||');
        A := Format(T.Lines.First());
        Check('05 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|||');
        A := Format(T.Next());
        Check('06 HNext', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|C1|F=><:1;G:1;N1=0:1;N-1=0:1;F=:1;G:1;C:1;');
        A := Format(T.Lines.First());
        Check('07 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|C1|');
        A := Format(T.Next());
        Check('08 HNext', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|D1|F=><:1;G:1;N1=1:2;G:2;N1=0:2;G:1;N-1=0:1;F=:1;G:1;C:1;');
        A := Format(T.Lines.Next());
        Check('09 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|D2|G:2;F=:2;G:2;C:2;');
        A := Format(T.Lines.First());
        Check('10 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|D1|G:1;F=:1;G:1;C:1;');
        A := Format(T.Previous());
        Check('11 HPrevious', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|C1|F=><:1;G:1;N1=0:1;N-1=0:1;F=:1;G:1;C:1;');
        A := Format(T.Previous());
        Check('12 HPrevious', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|||F=><:1;C:0;');
        A := Format(T.Lines.First());
        Check('13 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|||');
        A := Format(T.First());
        Check('14 HFirst', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|F=><:3;G:3;N1=0:3;N-1=-1:2;G:2;N-1=-1:1;G:1;N-1=0:1;G:3;F=:3;G:3;C:3;');
        A := Format(T.Lines.First());
        Check('15 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|G:1;F=:1;G:1;C:1;');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure DPAll_Edit_A()
    var
        T: TestPage "PFN DPAll";
    begin
        Seed(true);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'F=><:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;N-1=0:1;F=:1;G:1;C:1;');
        A := Format(T.Lines.First());
        Check('01 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Lines.Next());
        Check('02 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;');
        A := Format(T.Lines.Next());
        Check('03 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;F=:3;G:3;C:3;');
        A := Format(T.Lines.First());
        Check('04 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|G:1;F=:1;G:1;C:1;');
        A := Format(T.Lines.First());
        Check('05 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Lines.Last());
        Check('06 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;G:3;F=:3;G:3;C:3;');
        A := Format(T.Lines.Last());
        Check('07 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;C:0;G:3;F=:3;G:3;C:3;');
        A := Format(T.Lines.Previous());
        Check('08 Previous', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;');
        T.Lines.Filter.SetFilter("Line No.", '2..3');
        A := '-';
        Check('09 Filter 2..3', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|2|A2|F-:2;G:2;N1=1:3;G:3;N1=0:3;G:2;F=:2;G:2;C:2;');
        A := Format(T.Lines.First());
        Check('10 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        A := Format(T.Lines.Next());
        Check('11 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;F=:3;G:3;C:3;');
        A := Format(T.Lines.First());
        Check('12 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;');
        T.Lines.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('13 Filter', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;F=:1;G:1;C:1;');
        A := Format(T.Lines.First());
        Check('14 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Lines.Next());
        Check('15 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;');
        T.Lines.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('16 Filter', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;F=:1;G:1;C:1;');
        A := Format(T.Lines.Last());
        Check('17 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;G:3;F=:3;G:3;C:3;');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure CPGC_Edit_H()
    var
        T: TestPage "PFN CPGC";
    begin
        Seed(true);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'G:1;G:2;G:3;G:1;G:1;C:1;');
        A := Format(T.Lines.First());
        Check('01 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('02 HNext', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|0||C:0;C:0;C:0;');
        A := Format(T.Lines.First());
        Check('03 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|0||');
        A := Format(T.Lines.Last());
        Check('04 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|0||C:0;C:0;');
        A := Format(T.Lines.First());
        Check('05 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|0||');
        A := Format(T.Next());
        Check('06 HNext', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|C1|G:1;G:1;C:1;');
        A := Format(T.Lines.First());
        Check('07 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|C1|');
        A := Format(T.Next());
        Check('08 HNext', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|D1|G:1;G:2;G:1;G:1;C:1;');
        A := Format(T.Lines.Next());
        Check('09 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|D2|G:2;G:2;C:2;');
        A := Format(T.Lines.First());
        Check('10 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|D1|G:1;G:1;C:1;');
        A := Format(T.Previous());
        Check('11 HPrevious', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|C1|G:1;G:1;C:1;');
        A := Format(T.Previous());
        Check('12 HPrevious', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|0||C:0;C:0;C:0;');
        A := Format(T.Lines.First());
        Check('13 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|0||');
        A := Format(T.First());
        Check('14 HFirst', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;G:2;G:1;G:3;G:3;C:3;');
        A := Format(T.Lines.First());
        Check('15 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|G:1;G:1;C:1;');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure CPGC_View_H()
    var
        T: TestPage "PFN CPGC";
    begin
        Seed(true);
        L.Take();
        T.OpenView();
        Check('open', L.Take(), 'G:1;G:2;G:3;G:1;G:1;C:1;');
        A := Format(T.Lines.First());
        Check('01 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('02 HNext', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|||C:0;');
        A := Format(T.Lines.First());
        Check('03 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|||');
        A := Format(T.Lines.Last());
        Check('04 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|||');
        A := Format(T.Lines.First());
        Check('05 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|||');
        A := Format(T.Next());
        Check('06 HNext', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|C1|G:1;G:1;C:1;');
        A := Format(T.Lines.First());
        Check('07 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|C1|');
        A := Format(T.Next());
        Check('08 HNext', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|D1|G:1;G:2;G:1;G:1;C:1;');
        A := Format(T.Lines.Next());
        Check('09 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|D2|G:2;G:2;C:2;');
        A := Format(T.Lines.First());
        Check('10 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|D1|G:1;G:1;C:1;');
        A := Format(T.Previous());
        Check('11 HPrevious', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|C1|G:1;G:1;C:1;');
        A := Format(T.Previous());
        Check('12 HPrevious', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|||C:0;');
        A := Format(T.Lines.First());
        Check('13 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|||');
        A := Format(T.First());
        Check('14 HFirst', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;G:2;G:1;G:3;G:3;C:3;');
        A := Format(T.Lines.First());
        Check('15 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|G:1;G:1;C:1;');
        T.Close();
        Check('close', L.Take(), '');
    end;

    local procedure Check(Step: Text; Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('%1: BC [%2], here [%3]', Step, Want, Got);
    end;

    local procedure Seed(Parts: Boolean)
    var
        Head: Record "PFN Head";
        Line: Record "PFN Line";
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        AddHead('A', 3);
        if not Parts then
            exit;
        AddHead('B', 0);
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
                R += Line.Name + ',';
            until Line.Next() = 0;
    end;
}

codeunit 71104 "PFN Tests 4"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        L: Codeunit "PFN Log";
        A: Text;

    [Test]
    procedure CPGC_Edit_A()
    var
        T: TestPage "PFN CPGC";
    begin
        Seed(true);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'G:1;G:2;G:3;G:1;G:1;C:1;');
        A := Format(T.Lines.First());
        Check('01 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Lines.Next());
        Check('02 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;G:2;C:2;');
        A := Format(T.Lines.Next());
        Check('03 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;G:3;C:3;');
        A := Format(T.Lines.First());
        Check('04 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|G:1;G:1;C:1;');
        A := Format(T.Lines.First());
        Check('05 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Lines.Last());
        Check('06 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;G:3;G:3;C:3;');
        A := Format(T.Lines.Last());
        Check('07 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;C:0;G:3;G:3;C:3;');
        A := Format(T.Lines.Previous());
        Check('08 Previous', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;G:2;C:2;');
        T.Lines.Filter.SetFilter("Line No.", '2..3');
        A := '-';
        Check('09 Filter 2..3', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|2|A2|G:2;G:3;G:2;G:2;C:2;');
        A := Format(T.Lines.First());
        Check('10 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        A := Format(T.Lines.Next());
        Check('11 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;G:3;C:3;');
        A := Format(T.Lines.First());
        Check('12 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;G:2;C:2;');
        T.Lines.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('13 Filter', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|1|A1|G:1;G:2;G:3;G:1;G:1;C:1;');
        A := Format(T.Lines.First());
        Check('14 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Lines.Next());
        Check('15 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;G:2;C:2;');
        T.Lines.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('16 Filter', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|1|A1|G:1;G:2;G:3;G:1;G:1;C:1;');
        A := Format(T.Lines.Last());
        Check('17 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;G:3;G:3;C:3;');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure CPGC_View_A()
    var
        T: TestPage "PFN CPGC";
    begin
        Seed(true);
        L.Take();
        T.OpenView();
        Check('open', L.Take(), 'G:1;G:2;G:3;G:1;G:1;C:1;');
        A := Format(T.Lines.First());
        Check('01 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Lines.Next());
        Check('02 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;G:2;C:2;');
        A := Format(T.Lines.Next());
        Check('03 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;G:3;C:3;');
        A := Format(T.Lines.First());
        Check('04 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|G:1;G:1;C:1;');
        A := Format(T.Lines.First());
        Check('05 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Lines.Last());
        Check('06 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;G:3;C:3;');
        A := Format(T.Lines.Last());
        Check('07 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        A := Format(T.Lines.Previous());
        Check('08 Previous', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;G:2;C:2;');
        T.Lines.Filter.SetFilter("Line No.", '2..3');
        A := '-';
        Check('09 Filter 2..3', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|2|A2|G:2;G:3;G:2;G:2;C:2;');
        A := Format(T.Lines.First());
        Check('10 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        A := Format(T.Lines.Next());
        Check('11 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;G:3;C:3;');
        A := Format(T.Lines.First());
        Check('12 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;G:2;C:2;');
        T.Lines.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('13 Filter', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|1|A1|G:1;G:2;G:3;G:1;G:1;C:1;');
        A := Format(T.Lines.First());
        Check('14 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Lines.Next());
        Check('15 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;G:2;C:2;');
        T.Lines.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('16 Filter', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|1|A1|G:1;G:2;G:3;G:1;G:1;C:1;');
        A := Format(T.Lines.Last());
        Check('17 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;G:3;C:3;');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure CPGC_Edit_S()
    var
        T: TestPage "PFN CPGC";
    begin
        Seed(true);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'G:1;G:2;G:3;G:1;G:1;C:1;');
        A := Format(T.Lines.Next());
        Check('01 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|2|A2|G:2;G:2;C:2;|A1,A2,A3,');
        T.Lines.Name.SetValue('X');
        A := '-';
        Check('02 Set X', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|2|X||A1,A2,A3,');
        T.Lines.Filter.SetFilter("Line No.", '2..3');
        A := '-';
        Check('03 Filter 2..3', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|2|X|G:2;G:3;G:2;G:2;C:2;|A1,X,A3,');
        A := Format(T.Lines.Next());
        Check('04 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|3|A3|G:3;G:3;C:3;|A1,X,A3,');
        T.Lines.Name.SetValue('Y');
        A := '-';
        Check('05 Set Y', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|3|Y||A1,X,A3,');
        T.Lines.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('06 Filter', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|1|A1|G:1;G:2;G:3;G:1;G:1;C:1;|A1,X,Y,');
        T.Lines.Name.SetValue('Z');
        A := '-';
        Check('07 Set Z', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|1|Z||A1,X,Y,');
        A := Format(T.Lines.First());
        Check('08 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|1|Z||A1,X,Y,');
        A := Format(T.Lines.Next());
        Check('09 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|2|X|G:2;G:2;C:2;|Z,X,Y,');
        T.Lines.Name.SetValue('V');
        A := '-';
        Check('10 Set V', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take() + '|' + Stored(), '-|2|V||Z,X,Y,');
        A := Format(T.Lines.Next());
        Check('11 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take() + '|' + Stored(), 'Yes|3|Y|G:3;G:3;C:3;|Z,V,Y,');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure CPGC_Edit_N()
    var
        T: TestPage "PFN CPGC";
    begin
        Seed(true);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'G:1;G:2;G:3;G:1;G:1;C:1;');
        T.Lines.Filter.SetFilter("Line No.", '9');
        A := '-';
        Check('01 Filter 9', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|9||C:9;C:9;C:9;');
        A := Format(T.Lines.First());
        Check('02 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|9||');
        A := Format(T.Lines.Last());
        Check('03 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|9||C:9;C:9;');
        A := Format(T.Lines.Next());
        Check('04 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|9||');
        T.Lines.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('05 Filter', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|1|A1|G:1;G:2;G:3;G:1;G:1;C:1;');
        A := Format(T.Lines.First());
        Check('06 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure CPGC_Edit_D()
    var
        T: TestPage "PFN CPGC";
    begin
        Seed(true);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'G:1;G:2;G:3;G:1;G:1;C:1;');
        A := Format(T.Lines.Last());
        Check('01 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;G:3;G:3;C:3;');
        A := Format(T.Lines.Next());
        Check('02 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|0||C:0;');
        A := Format(T.Lines.First());
        Check('03 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|G:1;G:1;C:1;');
        T.Lines.New();
        A := '-';
        Check('04 New', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|0||C:0;');
        A := Format(T.Lines.First());
        Check('05 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|G:1;G:1;C:1;');
        A := Format(T.Lines.Next());
        Check('06 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|0||C:0;');
        T.Lines.New();
        A := '-';
        Check('07 New', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|0||C:0;');
        T.Lines.Filter.SetFilter("Line No.", '1..2');
        A := '-';
        Check('08 Filter 1..2', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|1|A1|G:1;G:2;G:1;G:1;C:1;');
        T.Lines.New();
        A := '-';
        Check('09 New', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|0||C:0;');
        T.Lines.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('10 Filter', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|1|A1|G:1;G:2;G:3;G:1;G:1;C:1;');
        T.Lines.New();
        A := '-';
        Check('11 New', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|0||C:0;');
        A := Format(T.Lines.Last());
        Check('12 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;G:3;G:3;C:3;');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure DPGC_Edit_H()
    var
        T: TestPage "PFN DPGC";
    begin
        Seed(true);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'G:1;G:2;G:3;G:1;G:1;C:1;');
        A := Format(T.Lines.First());
        Check('01 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('02 HNext', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|0||C:0;C:0;C:0;');
        A := Format(T.Lines.First());
        Check('03 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|0||');
        A := Format(T.Lines.Last());
        Check('04 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|0||C:0;C:0;');
        A := Format(T.Lines.First());
        Check('05 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|0||');
        A := Format(T.Next());
        Check('06 HNext', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|C1|G:1;G:1;C:1;');
        A := Format(T.Lines.First());
        Check('07 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|C1|');
        A := Format(T.Next());
        Check('08 HNext', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|D1|G:1;G:2;G:1;G:1;C:1;');
        A := Format(T.Lines.Next());
        Check('09 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|D2|G:2;G:2;C:2;');
        A := Format(T.Lines.First());
        Check('10 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|D1|G:1;G:1;C:1;');
        A := Format(T.Previous());
        Check('11 HPrevious', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|C1|G:1;G:1;C:1;');
        A := Format(T.Previous());
        Check('12 HPrevious', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|0||C:0;C:0;C:0;');
        A := Format(T.Lines.First());
        Check('13 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|0||');
        A := Format(T.First());
        Check('14 HFirst', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;G:2;G:1;G:3;G:3;C:3;');
        A := Format(T.Lines.First());
        Check('15 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|G:1;G:1;C:1;');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure DPGC_View_H()
    var
        T: TestPage "PFN DPGC";
    begin
        Seed(true);
        L.Take();
        T.OpenView();
        Check('open', L.Take(), 'G:1;G:2;G:3;G:1;G:1;C:1;');
        A := Format(T.Lines.First());
        Check('01 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('02 HNext', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|||C:0;');
        A := Format(T.Lines.First());
        Check('03 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|||');
        A := Format(T.Lines.Last());
        Check('04 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|||');
        A := Format(T.Lines.First());
        Check('05 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|||');
        A := Format(T.Next());
        Check('06 HNext', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|C1|G:1;G:1;C:1;');
        A := Format(T.Lines.First());
        Check('07 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|C1|');
        A := Format(T.Next());
        Check('08 HNext', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|D1|G:1;G:2;G:1;G:1;C:1;');
        A := Format(T.Lines.Next());
        Check('09 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|D2|G:2;G:2;C:2;');
        A := Format(T.Lines.First());
        Check('10 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|D1|G:1;G:1;C:1;');
        A := Format(T.Previous());
        Check('11 HPrevious', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|C1|G:1;G:1;C:1;');
        A := Format(T.Previous());
        Check('12 HPrevious', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|||C:0;');
        A := Format(T.Lines.First());
        Check('13 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|||');
        A := Format(T.First());
        Check('14 HFirst', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;G:2;G:1;G:3;G:3;C:3;');
        A := Format(T.Lines.First());
        Check('15 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|G:1;G:1;C:1;');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure DPGC_Edit_A()
    var
        T: TestPage "PFN DPGC";
    begin
        Seed(true);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'G:1;G:2;G:3;G:1;G:1;C:1;');
        A := Format(T.Lines.First());
        Check('01 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Lines.Next());
        Check('02 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;G:2;C:2;');
        A := Format(T.Lines.Next());
        Check('03 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;G:3;C:3;');
        A := Format(T.Lines.First());
        Check('04 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|G:1;G:1;C:1;');
        A := Format(T.Lines.First());
        Check('05 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Lines.Last());
        Check('06 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;G:3;G:3;C:3;');
        A := Format(T.Lines.Last());
        Check('07 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;C:0;G:3;G:3;C:3;');
        A := Format(T.Lines.Previous());
        Check('08 Previous', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;G:2;C:2;');
        T.Lines.Filter.SetFilter("Line No.", '2..3');
        A := '-';
        Check('09 Filter 2..3', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|2|A2|G:2;G:3;G:2;G:2;C:2;');
        A := Format(T.Lines.First());
        Check('10 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        A := Format(T.Lines.Next());
        Check('11 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;G:3;C:3;');
        A := Format(T.Lines.First());
        Check('12 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;G:2;C:2;');
        T.Lines.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('13 Filter', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|1|A1|G:1;G:2;G:3;G:1;G:1;C:1;');
        A := Format(T.Lines.First());
        Check('14 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Lines.Next());
        Check('15 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;G:2;C:2;');
        T.Lines.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('16 Filter', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|1|A1|G:1;G:2;G:3;G:1;G:1;C:1;');
        A := Format(T.Lines.Last());
        Check('17 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;G:3;G:3;C:3;');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure CVAll_Edit_H()
    var
        T: TestPage "PFN CV";
    begin
        Seed(true);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'F=><:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;N-1=0:1;F=:1;G:1;C:1;dF=><:1;dG:1;dN1=0:1;dN-1=0:1;dF=:1;dG:1;dC:1;');
        A := Format(T.Lines.First());
        Check('01 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('02 HNext', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|0||F=><:1;C:0;C:0;C:0;dF=><:1;dC:0;dC:0;dC:0;');
        A := Format(T.Lines.First());
        Check('03 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|0||');
        A := Format(T.Lines.Last());
        Check('04 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|0||C:0;C:0;dF=><:0;dC:0;dC:0;dC:0;');
        A := Format(T.Lines.First());
        Check('05 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|0||');
        A := Format(T.Next());
        Check('06 HNext', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|C1|F=><:1;G:1;N1=0:1;N-1=0:1;F=:1;G:1;C:1;dF=><:1;dG:1;dN1=0:1;dN-1=0:1;dF=:1;dG:1;dC:1;');
        A := Format(T.Lines.First());
        Check('07 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|C1|');
        A := Format(T.Next());
        Check('08 HNext', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|D1|F=><:1;G:1;N1=1:2;G:2;N1=0:2;G:1;N-1=0:1;F=:1;G:1;C:1;dF=><:1;dG:1;dN1=0:1;dN-1=0:1;dF=:1;dG:1;dC:1;');
        A := Format(T.Lines.Next());
        Check('09 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|D2|G:2;F=:2;G:2;C:2;dF=><:2;dG:2;dN1=0:2;dN-1=0:2;dF=:2;dG:2;dC:2;');
        A := Format(T.Lines.First());
        Check('10 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|D1|G:1;F=:1;G:1;C:1;dF=><:1;dG:1;dN1=0:1;dN-1=0:1;dF=:1;dG:1;dC:1;');
        A := Format(T.Previous());
        Check('11 HPrevious', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|C1|F=><:1;G:1;N1=0:1;N-1=0:1;F=:1;G:1;C:1;dF=><:1;dG:1;dN1=0:1;dN-1=0:1;dF=:1;dG:1;dC:1;');
        A := Format(T.Previous());
        Check('12 HPrevious', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|0||F=><:1;C:0;C:0;C:0;dF=><:1;dC:0;dC:0;dC:0;');
        A := Format(T.Lines.First());
        Check('13 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'No|0||');
        A := Format(T.First());
        Check('14 HFirst', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|F=><:3;G:3;N1=0:3;N-1=-1:2;G:2;N-1=-1:1;G:1;N-1=0:1;G:3;F=:3;G:3;C:3;dF=><:3;dG:3;dN1=0:3;dN-1=0:3;dF=:3;dG:3;dC:3;');
        A := Format(T.Lines.First());
        Check('15 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|G:1;F=:1;G:1;C:1;dF=><:1;dG:1;dN1=0:1;dN-1=0:1;dF=:1;dG:1;dC:1;');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure CVAll_Edit_A()
    var
        T: TestPage "PFN CV";
    begin
        Seed(true);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'F=><:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;N-1=0:1;F=:1;G:1;C:1;dF=><:1;dG:1;dN1=0:1;dN-1=0:1;dF=:1;dG:1;dC:1;');
        A := Format(T.Lines.First());
        Check('01 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Lines.Next());
        Check('02 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;dF=><:2;dG:2;dN1=0:2;dN-1=0:2;dF=:2;dG:2;dC:2;');
        A := Format(T.Lines.Next());
        Check('03 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;F=:3;G:3;C:3;dF=><:3;dG:3;dN1=0:3;dN-1=0:3;dF=:3;dG:3;dC:3;');
        A := Format(T.Lines.First());
        Check('04 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|G:1;F=:1;G:1;C:1;dF=><:1;dG:1;dN1=0:1;dN-1=0:1;dF=:1;dG:1;dC:1;');
        A := Format(T.Lines.First());
        Check('05 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Lines.Last());
        Check('06 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;G:3;F=:3;G:3;C:3;dF=><:3;dG:3;dN1=0:3;dN-1=0:3;dF=:3;dG:3;dC:3;');
        A := Format(T.Lines.Last());
        Check('07 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;C:0;G:3;F=:3;G:3;C:3;');
        A := Format(T.Lines.Previous());
        Check('08 Previous', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;dF=><:2;dG:2;dN1=0:2;dN-1=0:2;dF=:2;dG:2;dC:2;');
        T.Lines.Filter.SetFilter("Line No.", '2..3');
        A := '-';
        Check('09 Filter 2..3', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|2|A2|F-:2;G:2;N1=1:3;G:3;N1=0:3;G:2;F=:2;G:2;C:2;');
        A := Format(T.Lines.First());
        Check('10 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        A := Format(T.Lines.Next());
        Check('11 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;F=:3;G:3;C:3;dF=><:3;dG:3;dN1=0:3;dN-1=0:3;dF=:3;dG:3;dC:3;');
        A := Format(T.Lines.First());
        Check('12 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;dF=><:2;dG:2;dN1=0:2;dN-1=0:2;dF=:2;dG:2;dC:2;');
        T.Lines.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('13 Filter', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;F=:1;G:1;C:1;dF=><:1;dG:1;dN1=0:1;dN-1=0:1;dF=:1;dG:1;dC:1;');
        A := Format(T.Lines.First());
        Check('14 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Lines.Next());
        Check('15 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;dF=><:2;dG:2;dN1=0:2;dN-1=0:2;dF=:2;dG:2;dC:2;');
        T.Lines.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('16 Filter', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;F=:1;G:1;C:1;dF=><:1;dG:1;dN1=0:1;dN-1=0:1;dF=:1;dG:1;dC:1;');
        A := Format(T.Lines.Last());
        Check('17 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|C:0;G:3;F=:3;G:3;C:3;dF=><:3;dG:3;dN1=0:3;dN-1=0:3;dF=:3;dG:3;dC:3;');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure CVAll_View_A()
    var
        T: TestPage "PFN CV";
    begin
        Seed(true);
        L.Take();
        T.OpenView();
        Check('open', L.Take(), 'F=><:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;N-1=0:1;F=:1;G:1;C:1;dF=><:1;dG:1;dN1=0:1;dN-1=0:1;dF=:1;dG:1;dC:1;');
        A := Format(T.Lines.First());
        Check('01 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Lines.Next());
        Check('02 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;dF=><:2;dG:2;dN1=0:2;dN-1=0:2;dF=:2;dG:2;dC:2;');
        A := Format(T.Lines.Next());
        Check('03 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;F=:3;G:3;C:3;dF=><:3;dG:3;dN1=0:3;dN-1=0:3;dF=:3;dG:3;dC:3;');
        A := Format(T.Lines.First());
        Check('04 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|G:1;F=:1;G:1;C:1;dF=><:1;dG:1;dN1=0:1;dN-1=0:1;dF=:1;dG:1;dC:1;');
        A := Format(T.Lines.First());
        Check('05 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Lines.Last());
        Check('06 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;F=:3;G:3;C:3;dF=><:3;dG:3;dN1=0:3;dN-1=0:3;dF=:3;dG:3;dC:3;');
        A := Format(T.Lines.Last());
        Check('07 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        A := Format(T.Lines.Previous());
        Check('08 Previous', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;dF=><:2;dG:2;dN1=0:2;dN-1=0:2;dF=:2;dG:2;dC:2;');
        T.Lines.Filter.SetFilter("Line No.", '2..3');
        A := '-';
        Check('09 Filter 2..3', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|2|A2|F-:2;G:2;N1=1:3;G:3;N1=0:3;G:2;F=:2;G:2;C:2;');
        A := Format(T.Lines.First());
        Check('10 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|');
        A := Format(T.Lines.Next());
        Check('11 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;F=:3;G:3;C:3;dF=><:3;dG:3;dN1=0:3;dN-1=0:3;dF=:3;dG:3;dC:3;');
        A := Format(T.Lines.First());
        Check('12 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;dF=><:2;dG:2;dN1=0:2;dN-1=0:2;dF=:2;dG:2;dC:2;');
        T.Lines.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('13 Filter', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;F=:1;G:1;C:1;dF=><:1;dG:1;dN1=0:1;dN-1=0:1;dF=:1;dG:1;dC:1;');
        A := Format(T.Lines.First());
        Check('14 First', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Lines.Next());
        Check('15 Next', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|2|A2|G:2;F=:2;G:2;C:2;dF=><:2;dG:2;dN1=0:2;dN-1=0:2;dF=:2;dG:2;dC:2;');
        T.Lines.Filter.SetFilter("Line No.", '');
        A := '-';
        Check('16 Filter', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), '-|1|A1|F-:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;F=:1;G:1;C:1;dF=><:1;dG:1;dN1=0:1;dN-1=0:1;dF=:1;dG:1;dC:1;');
        A := Format(T.Lines.Last());
        Check('17 Last', A + '|' + T.Lines."Line No.".Value() + '|' + T.Lines.Name.Value() + '|' + L.Take(), 'Yes|3|A3|G:3;F=:3;G:3;C:3;dF=><:3;dG:3;dN1=0:3;dN-1=0:3;dF=:3;dG:3;dC:3;');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure CVDet_Edit_H()
    var
        T: TestPage "PFN CV";
    begin
        Seed(true);
        L.Take();
        T.OpenEdit();
        Check('open', L.Take(), 'F=><:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;N-1=0:1;F=:1;G:1;C:1;dF=><:1;dG:1;dN1=0:1;dN-1=0:1;dF=:1;dG:1;dC:1;');
        A := Format(T.Details.First());
        Check('01 First', A + '|' + T.Details."Line No.".Value() + '|' + T.Details.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('02 HNext', A + '|' + T.Details."Line No.".Value() + '|' + T.Details.Name.Value() + '|' + L.Take(), 'Yes|0||F=><:1;C:0;C:0;C:0;dF=><:1;dC:0;dC:0;dC:0;');
        A := Format(T.Details.First());
        Check('03 First', A + '|' + T.Details."Line No.".Value() + '|' + T.Details.Name.Value() + '|' + L.Take(), 'No|0||');
        A := Format(T.Details.Last());
        Check('04 Last', A + '|' + T.Details."Line No.".Value() + '|' + T.Details.Name.Value() + '|' + L.Take(), 'No|0||dC:0;dC:0;');
        A := Format(T.Details.First());
        Check('05 First', A + '|' + T.Details."Line No.".Value() + '|' + T.Details.Name.Value() + '|' + L.Take(), 'No|0||');
        A := Format(T.Next());
        Check('06 HNext', A + '|' + T.Details."Line No.".Value() + '|' + T.Details.Name.Value() + '|' + L.Take(), 'Yes|1|C1|F=><:1;G:1;N1=0:1;N-1=0:1;F=:1;G:1;C:1;dF=><:1;dG:1;dN1=0:1;dN-1=0:1;dF=:1;dG:1;dC:1;');
        A := Format(T.Details.First());
        Check('07 First', A + '|' + T.Details."Line No.".Value() + '|' + T.Details.Name.Value() + '|' + L.Take(), 'Yes|1|C1|');
        A := Format(T.Next());
        Check('08 HNext', A + '|' + T.Details."Line No.".Value() + '|' + T.Details.Name.Value() + '|' + L.Take(), 'Yes|1|D1|F=><:1;G:1;N1=1:2;G:2;N1=0:2;G:1;N-1=0:1;F=:1;G:1;C:1;dF=><:1;dG:1;dN1=0:1;dN-1=0:1;dF=:1;dG:1;dC:1;');
        A := Format(T.Details.Next());
        Check('09 Next', A + '|' + T.Details."Line No.".Value() + '|' + T.Details.Name.Value() + '|' + L.Take(), 'Yes|1||dC:1;');
        A := Format(T.Details.First());
        Check('10 First', A + '|' + T.Details."Line No.".Value() + '|' + T.Details.Name.Value() + '|' + L.Take(), 'Yes|1|D1|dF=:1;dG:1;dC:1;');
        A := Format(T.Previous());
        Check('11 HPrevious', A + '|' + T.Details."Line No.".Value() + '|' + T.Details.Name.Value() + '|' + L.Take(), 'Yes|1|C1|F=><:1;G:1;N1=0:1;N-1=0:1;F=:1;G:1;C:1;dF=><:1;dG:1;dN1=0:1;dN-1=0:1;dF=:1;dG:1;dC:1;');
        A := Format(T.Previous());
        Check('12 HPrevious', A + '|' + T.Details."Line No.".Value() + '|' + T.Details.Name.Value() + '|' + L.Take(), 'Yes|0||F=><:1;C:0;C:0;C:0;dF=><:1;dC:0;dC:0;dC:0;');
        A := Format(T.Details.First());
        Check('13 First', A + '|' + T.Details."Line No.".Value() + '|' + T.Details.Name.Value() + '|' + L.Take(), 'No|0||');
        A := Format(T.First());
        Check('14 HFirst', A + '|' + T.Details."Line No.".Value() + '|' + T.Details.Name.Value() + '|' + L.Take(), 'Yes|3|A3|F=><:3;G:3;N1=0:3;N-1=-1:2;G:2;N-1=-1:1;G:1;N-1=0:1;G:3;F=:3;G:3;C:3;dF=><:3;dG:3;dN1=0:3;dN-1=0:3;dF=:3;dG:3;dC:3;');
        A := Format(T.Details.First());
        Check('15 First', A + '|' + T.Details."Line No.".Value() + '|' + T.Details.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        T.Close();
        Check('close', L.Take(), '');
    end;

    [Test]
    procedure CVDet_View_H()
    var
        T: TestPage "PFN CV";
    begin
        Seed(true);
        L.Take();
        T.OpenView();
        Check('open', L.Take(), 'F=><:1;G:1;N1=1:2;G:2;N1=1:3;G:3;N1=0:3;G:1;N-1=0:1;F=:1;G:1;C:1;dF=><:1;dG:1;dN1=0:1;dN-1=0:1;dF=:1;dG:1;dC:1;');
        A := Format(T.Details.First());
        Check('01 First', A + '|' + T.Details."Line No.".Value() + '|' + T.Details.Name.Value() + '|' + L.Take(), 'Yes|1|A1|');
        A := Format(T.Next());
        Check('02 HNext', A + '|' + T.Details."Line No.".Value() + '|' + T.Details.Name.Value() + '|' + L.Take(), 'Yes|||F=><:1;C:0;dC:0;');
        A := Format(T.Details.First());
        Check('03 First', A + '|' + T.Details."Line No.".Value() + '|' + T.Details.Name.Value() + '|' + L.Take(), 'No|||');
        A := Format(T.Details.Last());
        Check('04 Last', A + '|' + T.Details."Line No.".Value() + '|' + T.Details.Name.Value() + '|' + L.Take(), 'No|||');
        A := Format(T.Details.First());
        Check('05 First', A + '|' + T.Details."Line No.".Value() + '|' + T.Details.Name.Value() + '|' + L.Take(), 'No|||');
        A := Format(T.Next());
        Check('06 HNext', A + '|' + T.Details."Line No.".Value() + '|' + T.Details.Name.Value() + '|' + L.Take(), 'Yes|1|C1|F=><:1;G:1;N1=0:1;N-1=0:1;F=:1;G:1;C:1;dF=><:1;dG:1;dN1=0:1;dN-1=0:1;dF=:1;dG:1;dC:1;');
        A := Format(T.Details.First());
        Check('07 First', A + '|' + T.Details."Line No.".Value() + '|' + T.Details.Name.Value() + '|' + L.Take(), 'Yes|1|C1|');
        A := Format(T.Next());
        Check('08 HNext', A + '|' + T.Details."Line No.".Value() + '|' + T.Details.Name.Value() + '|' + L.Take(), 'Yes|1|D1|F=><:1;G:1;N1=1:2;G:2;N1=0:2;G:1;N-1=0:1;F=:1;G:1;C:1;dF=><:1;dG:1;dN1=0:1;dN-1=0:1;dF=:1;dG:1;dC:1;');
        A := Format(T.Details.Next());
        Check('09 Next', A + '|' + T.Details."Line No.".Value() + '|' + T.Details.Name.Value() + '|' + L.Take(), 'No|1|D1|');
        A := Format(T.Details.First());
        Check('10 First', A + '|' + T.Details."Line No.".Value() + '|' + T.Details.Name.Value() + '|' + L.Take(), 'Yes|1|D1|');
        A := Format(T.Previous());
        Check('11 HPrevious', A + '|' + T.Details."Line No.".Value() + '|' + T.Details.Name.Value() + '|' + L.Take(), 'Yes|1|C1|F=><:1;G:1;N1=0:1;N-1=0:1;F=:1;G:1;C:1;dF=><:1;dG:1;dN1=0:1;dN-1=0:1;dF=:1;dG:1;dC:1;');
        A := Format(T.Previous());
        Check('12 HPrevious', A + '|' + T.Details."Line No.".Value() + '|' + T.Details.Name.Value() + '|' + L.Take(), 'Yes|||F=><:1;C:0;dC:0;');
        A := Format(T.Details.First());
        Check('13 First', A + '|' + T.Details."Line No.".Value() + '|' + T.Details.Name.Value() + '|' + L.Take(), 'No|||');
        A := Format(T.First());
        Check('14 HFirst', A + '|' + T.Details."Line No.".Value() + '|' + T.Details.Name.Value() + '|' + L.Take(), 'Yes|3|A3|F=><:3;G:3;N1=0:3;N-1=-1:2;G:2;N-1=-1:1;G:1;N-1=0:1;G:3;F=:3;G:3;C:3;dF=><:3;dG:3;dN1=0:3;dN-1=0:3;dF=:3;dG:3;dC:3;');
        A := Format(T.Details.First());
        Check('15 First', A + '|' + T.Details."Line No.".Value() + '|' + T.Details.Name.Value() + '|' + L.Take(), 'Yes|3|A3|');
        T.Close();
        Check('close', L.Take(), '');
    end;

    local procedure Check(Step: Text; Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('%1: BC [%2], here [%3]', Step, Want, Got);
    end;

    local procedure Seed(Parts: Boolean)
    var
        Head: Record "PFN Head";
        Line: Record "PFN Line";
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        AddHead('A', 3);
        if not Parts then
            exit;
        AddHead('B', 0);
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
                R += Line.Name + ',';
            until Line.Next() = 0;
    end;
}
