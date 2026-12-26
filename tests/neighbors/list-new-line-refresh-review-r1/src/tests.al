// Every answer is one text: per step the row the page shows (No. and Note, a slash, Batch) and the triggers since the step before.
// V and v: begin and end of the header control's OnValidate; W, R, C: OnNewRecord, OnAfterGetRecord, OnAfterGetCurrRecord; A and a: an
// action; x and y: page extensions; s: a subscriber.
codeunit 78742 "NLS Check"
{
    var
        Log: Codeunit "NLS Log";
        Steps: Text;

    procedure Start()
    var
        Row: Record "NLS Row";
        I: Integer;
    begin
        Row.DeleteAll();
        Log.AddRow('A1', 1);
        for I := 1 to 3 do begin
            Log.AddRow('B' + Format(I), 3);
            Log.AddRow('C' + Format(I), 9);
        end;
        for I := 1 to 20 do
            Log.AddRow('F' + Format(2000 + I), 20);
        Log.Take();
        Steps := '';
    end;

    procedure Step(Name: Text; Shown: Text)
    begin
        Steps += Name + ' ' + Shown + ':' + Log.Take() + ' | ';
    end;

    procedure Finish(Expected: Text)
    var
        Row: Record "NLS Row";
    begin
        Steps += 'Close ' + Log.Take() + ' | stored ';
        Row.SetFilter(Batch, '<9');
        if Row.FindSet() then
            repeat
                Steps += Row."No." + Row.Note + '=' + Format(Row.Batch) + ',';
            until Row.Next() = 0;
        if Steps <> Expected then
            Error('Expected %1\Actual %2', Expected, Steps);
    end;
}

// Steps on the page that declares all three row triggers. Answers of a Business Central container of the 28 series, minor 5.
codeunit 78743 "NLS Steps"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NLS Log";
        Check: Codeunit "NLS Check";

    [Test]
    procedure Both_Three_First_Next()
    var
        P: TestPage "NLS Both";
        Moved: Boolean;
    begin
        Check.Start();
        P.OpenEdit();
        Check.Step('open', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(3);
        Check.Step('3', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Moved := P.First();
        Check.Step('First', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Moved := P.Next();
        Check.Step('Next', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Close();
        Check.Finish('open /0:O;W:0;C:;W:0;C:; | 3 /3:V;v;R:B1;R:B2;R:B3;R:B1;R:B1;C:B1;W:3;C:; | First true,B1/3:R:B1;R:B1;C:B1; | ' +
            'Next true,B2/3:R:B2;R:B2;C:B2; | Close  | stored A1=1,B1=3,B2=3,B3=3,');
    end;

    [Test]
    procedure Both_R20_First()
    var
        P: TestPage "NLS Both";
        Moved: Boolean;
    begin
        Check.Start();
        P.OpenEdit();
        Check.Step('open', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(20);
        Check.Step('20', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Moved := P.First();
        Check.Step('First', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Close();
        Check.Finish('open /0:O;W:0;C:;W:0;C:; | 20 /20:V;v;R:F2001;R:F2002;R:F2003;R:F2004;R:F2005;R:F2006;R:F2007;R:F2008;R:F2009;' +
            'R:F2010;R:F2011;R:F2012;R:F2013;R:F2014;R:F2015;R:F2016;R:F2017;R:F2018;R:F2019;R:F2020;R:F2001;R:F2001;C:F200' +
            '1;W:20;C:; | First true,F2001/20:R:F2001;R:F2001;C:F2001; | Close  | stored A1=1,B1=3,B2=3,B3=3,');
    end;

    [Test]
    procedure Both_Three_One_Nothing_First()
    var
        P: TestPage "NLS Both";
        Moved: Boolean;
    begin
        Check.Start();
        P.OpenEdit();
        Check.Step('open', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(3);
        Check.Step('3', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(1);
        Check.Step('1', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Nothing.Invoke();
        Check.Step('Nothing', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Moved := P.First();
        Check.Step('First', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Close();
        Check.Finish('open /0:O;W:0;C:;W:0;C:; | 3 /3:V;v;R:B1;R:B2;R:B3;R:B1;R:B1;C:B1;W:3;C:; | 1 /1:V;v;R:A1;R:A1;C:A1;W:1;C:; | ' +
            'Nothing /1:R:;A:;a:;R:A1;R:A1;R:A1;C:A1;W:1;C:; | First true,A1/1:R:A1;R:A1;C:A1; | Close  | stored A1=1,B1=3,' +
            'B2=3,B3=3,');
    end;

    [Test]
    procedure Both_NoRow_Three_Nothing_First()
    var
        P: TestPage "NLS Both";
        Moved: Boolean;
    begin
        Check.Start();
        P.OpenEdit();
        Check.Step('open', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(5);
        Check.Step('5', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(3);
        Check.Step('3', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Nothing.Invoke();
        Check.Step('Nothing', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Moved := P.First();
        Check.Step('First', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Close();
        Check.Finish('open /0:O;W:0;C:;W:0;C:; | 5 /5:V;v;W:5;C:;W:5;C:; | 3 /3:V;v;R:B1;R:B2;R:B3;R:B1;R:B1;C:B1;W:3;C:; | Nothing ' +
            '/3:R:;A:;a:;R:B1;R:B1;R:B2;R:B3;R:B1;R:B1;C:B1;W:3;C:; | First true,B1/3:R:B1;R:B1;C:B1; | Close  | stored A1=' +
            '1,B1=3,B2=3,B3=3,');
    end;

    [Test]
    procedure Both_Three_NoRow_Three_First_Next()
    var
        P: TestPage "NLS Both";
        Moved: Boolean;
    begin
        Check.Start();
        P.OpenEdit();
        Check.Step('open', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(3);
        Check.Step('3', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(5);
        Check.Step('5', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(3);
        Check.Step('3', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Moved := P.First();
        Check.Step('First', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Moved := P.Next();
        Check.Step('Next', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Close();
        Check.Finish('open /0:O;W:0;C:;W:0;C:; | 3 /3:V;v;R:B1;R:B2;R:B3;R:B1;R:B1;C:B1;W:3;C:; | 5 /5:V;v;W:5;C:;W:5;C:; | 3 /3:V;v' +
            ';R:B1;R:B1;R:B2;R:B3;R:B1;R:B1;C:B1;W:3;C:; | First true,B1/3:R:B1;R:B1;C:B1; | Next true,B2/3:R:B2;R:B2;C:B2;' +
            ' | Close  | stored A1=1,B1=3,B2=3,B3=3,');
    end;

    [Test]
    procedure Both_Three_DelFirst_First_Next()
    var
        P: TestPage "NLS Both";
        Moved: Boolean;
    begin
        Check.Start();
        P.OpenEdit();
        Check.Step('open', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(3);
        Check.Step('3', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.DelFirst.Invoke();
        Check.Step('DelFirst', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Moved := P.First();
        Check.Step('First', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Moved := P.Next();
        Check.Step('Next', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Close();
        Check.Finish('open /0:O;W:0;C:;W:0;C:; | 3 /3:V;v;R:B1;R:B2;R:B3;R:B1;R:B1;C:B1;W:3;C:; | DelFirst /3:R:;A:;a:;R:B2;R:B3;R:B' +
            '2;R:B2;C:B2;W:3;C:; | First true,B2/3:R:B2;R:B2;C:B2; | Next true,B3/3:R:B3;R:B3;C:B3; | Close  | stored A1=1,' +
            'B2=3,B3=3,');
    end;

    [Test]
    procedure Both_Three_DelIns_First_Next()
    var
        P: TestPage "NLS Both";
        Moved: Boolean;
    begin
        Check.Start();
        P.OpenEdit();
        Check.Step('open', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(3);
        Check.Step('3', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.DelIns.Invoke();
        Check.Step('DelIns', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Moved := P.First();
        Check.Step('First', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Moved := P.Next();
        Check.Step('Next', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Close();
        Check.Finish('open /0:O;W:0;C:;W:0;C:; | 3 /3:V;v;R:B1;R:B2;R:B3;R:B1;R:B1;C:B1;W:3;C:; | DelIns /3:R:;A:;a:;R:B1x;R:B1x;R:B' +
            '2;R:B3;R:B1x;R:B1x;C:B1x;W:3;C:; | First true,B1x/3:R:B1x;R:B1x;C:B1x; | Next true,B2/3:R:B2;R:B2;C:B2; | Clos' +
            'e  | stored A1=1,B1x=3,B2=3,B3=3,');
    end;

    [Test]
    procedure Both_Three_DelAll_First_Next()
    var
        P: TestPage "NLS Both";
        Moved: Boolean;
    begin
        Check.Start();
        P.OpenEdit();
        Check.Step('open', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(3);
        Check.Step('3', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.DelAll.Invoke();
        Check.Step('DelAll', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Moved := P.First();
        Check.Step('First', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Moved := P.Next();
        Check.Step('Next', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Close();
        Check.Finish('open /0:O;W:0;C:;W:0;C:; | 3 /3:V;v;R:B1;R:B2;R:B3;R:B1;R:B1;C:B1;W:3;C:; | DelAll /3:R:;A:;a:;W:3;C:;W:3;C:; ' +
            '| First false,/3: | Next false,/3: | Close  | stored A1=1,');
    end;

    [Test]
    procedure Both_Three_AddFirst_First_Next()
    var
        P: TestPage "NLS Both";
        Moved: Boolean;
    begin
        Check.Start();
        P.OpenEdit();
        Check.Step('open', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(3);
        Check.Step('3', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.AddFirst.Invoke();
        Check.Step('AddFirst', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Moved := P.First();
        Check.Step('First', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Moved := P.Next();
        Check.Step('Next', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Close();
        Check.Finish('open /0:O;W:0;C:;W:0;C:; | 3 /3:V;v;R:B1;R:B2;R:B3;R:B1;R:B1;C:B1;W:3;C:; | AddFirst /3:R:;A:;a:;R:B1;R:B1;R:B' +
            '2;R:B3;R:B1;R:A0;R:B1;R:B1;C:B1;W:3;C:; | First true,A0/3:R:A0;R:A0;C:A0; | Next true,B1/3:R:B1;R:B1;C:B1; | C' +
            'lose  | stored A0=3,A1=1,B1=3,B2=3,B3=3,');
    end;

    [Test]
    procedure Both_One_DelFirst_First()
    var
        P: TestPage "NLS Both";
        Moved: Boolean;
    begin
        Check.Start();
        P.OpenEdit();
        Check.Step('open', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(1);
        Check.Step('1', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.DelFirst.Invoke();
        Check.Step('DelFirst', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Moved := P.First();
        Check.Step('First', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Close();
        Check.Finish('open /0:O;W:0;C:;W:0;C:; | 1 /1:V;v;R:A1;R:A1;C:A1;W:1;C:; | DelFirst /1:R:;A:;a:;W:1;C:;W:1;C:; | First false' +
            ',/1: | Close  | stored B1=3,B2=3,B3=3,');
    end;

    [Test]
    procedure Both_Three_TestDelB1_First_Next()
    var
        P: TestPage "NLS Both";
        Moved: Boolean;
    begin
        Check.Start();
        P.OpenEdit();
        Check.Step('open', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(3);
        Check.Step('3', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Log.DeleteRow('B1');
        Moved := P.First();
        Check.Step('First', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Moved := P.Next();
        Check.Step('Next', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Close();
        Check.Finish('open /0:O;W:0;C:;W:0;C:; | 3 /3:V;v;R:B1;R:B2;R:B3;R:B1;R:B1;C:B1;W:3;C:; | First true,B2/3:R:B2;R:B2;C:B2; | ' +
            'Next true,B3/3:R:B3;R:B3;C:B3; | Close  | stored A1=1,B2=3,B3=3,');
    end;

    [Test]
    procedure Both_Three_New_Next()
    var
        P: TestPage "NLS Both";
        Moved: Boolean;
    begin
        Check.Start();
        P.OpenEdit();
        Check.Step('open', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(3);
        Check.Step('3', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.New();
        Check.Step('New', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Moved := P.Next();
        Check.Step('Next', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Close();
        Check.Finish('open /0:O;W:0;C:;W:0;C:; | 3 /3:V;v;R:B1;R:B2;R:B3;R:B1;R:B1;C:B1;W:3;C:; | New /3:W:3;C:; | Next false,/3: | ' +
            'Close  | stored A1=1,B1=3,B2=3,B3=3,');
    end;

    [Test]
    procedure Both_Three_New()
    var
        P: TestPage "NLS Both";
    begin
        Check.Start();
        P.OpenEdit();
        Check.Step('open', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(3);
        Check.Step('3', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.New();
        Check.Step('New', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Close();
        Check.Finish('open /0:O;W:0;C:;W:0;C:; | 3 /3:V;v;R:B1;R:B2;R:B3;R:B1;R:B1;C:B1;W:3;C:; | New /3:W:3;C:; | Close  | stored A' +
            '1=1,B1=3,B2=3,B3=3,');
    end;

    [Test]
    procedure Both_Three_New_Nothing()
    var
        P: TestPage "NLS Both";
    begin
        Check.Start();
        P.OpenEdit();
        Check.Step('open', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(3);
        Check.Step('3', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.New();
        Check.Step('New', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Nothing.Invoke();
        Check.Step('Nothing', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Close();
        Check.Finish('open /0:O;W:0;C:;W:0;C:; | 3 /3:V;v;R:B1;R:B2;R:B3;R:B1;R:B1;C:B1;W:3;C:; | New /3:W:3;C:; | Nothing /3:R:;A:;' +
            'a:;R:B1;R:B1;R:B2;R:B3;R:B1;R:B1;C:B1;W:3;C:; | Close  | stored A1=1,B1=3,B2=3,B3=3,');
    end;

    [Test]
    procedure Both_Three_Previous()
    var
        P: TestPage "NLS Both";
        Moved: Boolean;
    begin
        Check.Start();
        P.OpenEdit();
        Check.Step('open', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(3);
        Check.Step('3', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Moved := P.Previous();
        Check.Step('Previous', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Close();
        Check.Finish('open /0:O;W:0;C:;W:0;C:; | 3 /3:V;v;R:B1;R:B2;R:B3;R:B1;R:B1;C:B1;W:3;C:; | Previous true,B3/3:R:B3;R:B3;C:B3;' +
            ' | Close  | stored A1=1,B1=3,B2=3,B3=3,');
    end;

    [Test]
    procedure Both_Three_Last()
    var
        P: TestPage "NLS Both";
        Moved: Boolean;
    begin
        Check.Start();
        P.OpenEdit();
        Check.Step('open', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(3);
        Check.Step('3', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Moved := P.Last();
        Check.Step('Last', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Close();
        Check.Finish('open /0:O;W:0;C:;W:0;C:; | 3 /3:V;v;R:B1;R:B2;R:B3;R:B1;R:B1;C:B1;W:3;C:; | Last true,B3/3:W:3;C:;W:3;C:;R:B3;' +
            'R:B3;C:B3; | Close  | stored A1=1,B1=3,B2=3,B3=3,');
    end;

    [Test]
    procedure Both_Three_TypeY1()
    var
        P: TestPage "NLS Both";
    begin
        Check.Start();
        P.OpenEdit();
        Check.Step('open', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(3);
        Check.Step('3', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.NoCtl.SetValue('Y1');
        Check.Step('TypeY1', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Close();
        Check.Finish('open /0:O;W:0;C:;W:0;C:; | 3 /3:V;v;R:B1;R:B2;R:B3;R:B1;R:B1;C:B1;W:3;C:; | TypeY1 Y1/3: | Close  | stored A1=' +
            '1,B1=3,B2=3,B3=3,Y1=3,');
    end;

    [Test]
    procedure Both_Three_TypeB1_Next()
    var
        P: TestPage "NLS Both";
        Moved: Boolean;
    begin
        Check.Start();
        P.OpenEdit();
        Check.Step('open', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(3);
        Check.Step('3', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.NoCtl.SetValue('B1');
        Check.Step('TypeB1', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Moved := P.Next();
        Check.Step('Next', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Close();
        Check.Finish('open /0:O;W:0;C:;W:0;C:; | 3 /3:V;v;R:B1;R:B2;R:B3;R:B1;R:B1;C:B1;W:3;C:; | TypeB1 B1/3: | Next false,B1/3: | ' +
            'Close  | stored A1=1,B1=3,B2=3,B3=3,');
    end;

    [Test]
    procedure Both_Three_Clear_First_Next()
    var
        P: TestPage "NLS Both";
        Moved: Boolean;
    begin
        Check.Start();
        Log.DeleteRows(20);
        P.OpenEdit();
        Check.Step('open', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(3);
        Check.Step('3', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.ClearCtl.SetValue(0);
        Check.Step('Clear', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Moved := P.First();
        Check.Step('First', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Moved := P.Next();
        Check.Step('Next', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Close();
        Check.Finish('open /0:O;W:0;C:;W:0;C:; | 3 /3:V;v;R:B1;R:B2;R:B3;R:B1;R:B1;C:B1;W:3;C:; | Clear /0:V;v;R:B1;R:B1;R:B2;R:B3;R' +
            ':C1;R:C2;R:C3;R:B1;R:A1;R:B1;R:B1;C:B1;W:0;C:; | First true,A1/1:R:A1;R:A1;C:A1; | Next true,B1/3:R:B1;R:B1;C:' +
            'B1; | Close  | stored A1=1,B1=3,B2=3,B3=3,');
    end;
}

// Other sets of row triggers and other views. Answers of a Business Central container of the 28 series, minor 5.
codeunit 78744 "NLS Triggers"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NLS Log";
        Check: Codeunit "NLS Check";

    [Test]
    procedure RecNew_Three_One_Nothing_First()
    var
        P: TestPage "NLS RecNew";
        Moved: Boolean;
    begin
        Check.Start();
        P.OpenEdit();
        Check.Step('open', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(3);
        Check.Step('3', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(1);
        Check.Step('1', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Nothing.Invoke();
        Check.Step('Nothing', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Moved := P.First();
        Check.Step('First', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Close();
        Check.Finish('open /0:O;W:0;W:0; | 3 /3:V;v;R:B1;R:B2;R:B3;R:B1;W:3; | 1 /1:V;v;R:A1;W:1; | Nothing /1:R:;A:;a:;R:A1;R:A1;W:' +
            '1; | First true,A1/1: | Close R:A1; | stored A1=1,B1=3,B2=3,B3=3,');
    end;

    [Test]
    procedure RecNew_NoRow_Three_Nothing_First()
    var
        P: TestPage "NLS RecNew";
        Moved: Boolean;
    begin
        Check.Start();
        P.OpenEdit();
        Check.Step('open', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(5);
        Check.Step('5', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(3);
        Check.Step('3', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Nothing.Invoke();
        Check.Step('Nothing', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Moved := P.First();
        Check.Step('First', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Close();
        Check.Finish('open /0:O;W:0;W:0; | 5 /5:V;v;W:5;W:5; | 3 /3:V;v;R:B1;R:B2;R:B3;R:B1;W:3; | Nothing /3:R:;A:;a:;R:B1;R:B1;R:B' +
            '2;R:B3;R:B1;W:3; | First true,B1/3: | Close R:B1; | stored A1=1,B1=3,B2=3,B3=3,');
    end;

    [Test]
    procedure GetCurr_NoRow_AddUpd_First()
    var
        P: TestPage "NLS GetCurr";
        Moved: Boolean;
    begin
        Check.Start();
        P.OpenEdit();
        Check.Step('open', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(5);
        Check.Step('5', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.AddUpd.Invoke();
        Check.Step('AddUpd', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Moved := P.First();
        Check.Step('First', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Close();
        Check.Finish('open /0:O;C:;C:; | 5 /0:V;v;C:;C:; | AddUpd /0:A:;a:;R:Z1;R:Z2;R:Z1;R:Z1;C:Z1;C:; | First true,Z1/5:R:Z1;R:Z1;' +
            'C:Z1; | Close  | stored A1=1,B1=3,B2=3,B3=3,Z1=5,Z2=5,');
    end;

    [Test]
    procedure CurrNew_NoRow_AddUpd_First()
    var
        P: TestPage "NLS CurrNew";
        Moved: Boolean;
    begin
        Check.Start();
        P.OpenEdit();
        Check.Step('open', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(5);
        Check.Step('5', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.AddUpd.Invoke();
        Check.Step('AddUpd', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Moved := P.First();
        Check.Step('First', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Close();
        Check.Finish('open /0:O;W:0;C:;W:0;C:; | 5 /5:V;v;W:5;C:;W:5;C:; | AddUpd /5:A:;a:;C:Z1;W:5;C:; | First true,Z1/5:C:Z1; | Cl' +
            'ose  | stored A1=1,B1=3,B2=3,B3=3,Z1=5,Z2=5,');
    end;

    [Test]
    procedure New_NoRow_AddUpd_First()
    var
        P: TestPage "NLS New";
        Moved: Boolean;
    begin
        Check.Start();
        P.OpenEdit();
        Check.Step('open', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(5);
        Check.Step('5', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.AddUpd.Invoke();
        Check.Step('AddUpd', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Moved := P.First();
        Check.Step('First', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Close();
        Check.Finish('open /0:O;W:0;W:0; | 5 /5:V;v;W:5;W:5; | AddUpd /5:A:;a:;W:5; | First true,Z1/5: | Close  | stored A1=1,B1=3,B' +
            '2=3,B3=3,Z1=5,Z2=5,');
    end;

    [Test]
    procedure BothDesc_Three_One_First()
    var
        P: TestPage "NLS BothDesc";
        Moved: Boolean;
    begin
        Check.Start();
        P.OpenEdit();
        Check.Step('open', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(3);
        Check.Step('3', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(1);
        Check.Step('1', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Moved := P.First();
        Check.Step('First', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Close();
        Check.Finish('open /0:O;W:0;C:;W:0;C:; | 3 /3:V;v;R:B1;R:B2;R:B3;R:B1;R:B1;C:B1;W:3;C:; | 1 /1:V;v;R:A1;R:A1;C:A1;W:1;C:; | ' +
            'First true,A1/1:R:A1;R:A1;C:A1; | Close  | stored A1=1,B1=3,B2=3,B3=3,');
    end;

    [Test]
    procedure RecNew_Three_Clear_First_Next()
    var
        P: TestPage "NLS RecNew";
        Moved: Boolean;
    begin
        Check.Start();
        Log.DeleteRows(20);
        P.OpenEdit();
        Check.Step('open', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(3);
        Check.Step('3', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.ClearCtl.SetValue(0);
        Check.Step('Clear', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Moved := P.First();
        Check.Step('First', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Moved := P.Next();
        Check.Step('Next', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Close();
        Check.Finish('open /0:O;W:0;W:0; | 3 /3:V;v;R:B1;R:B2;R:B3;R:B1;W:3; | Clear /0:V;v;R:B1;R:B1;R:B2;R:B3;R:C1;R:C2;R:C3;R:B1;' +
            'R:A1;W:0; | First true,A1/1: | Next true,B1/3: | Close R:B1; | stored A1=1,B1=3,B2=3,B3=3,');
    end;
}

// Row triggers of page extensions and subscribers. Answers of a Business Central container of the 28 series, minor 5.
codeunit 78745 "NLS Extensions"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NLS Log";
        Check: Codeunit "NLS Check";

    [Test]
    procedure RecNewExtCurr_Three_First()
    var
        P: TestPage "NLS RecNewExtCurr";
        Moved: Boolean;
    begin
        Check.Start();
        P.OpenEdit();
        Check.Step('open', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(3);
        Check.Step('3', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Moved := P.First();
        Check.Step('First', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Close();
        Check.Finish('open /0:O;W:0;xC:;W:0;xC:; | 3 /3:V;v;R:B1;R:B2;R:B3;R:B1;R:B1;xC:B1;W:3;xC:; | First true,B1/3:R:B1;R:B1;xC:B' +
            '1; | Close  | stored A1=1,B1=3,B2=3,B3=3,');
    end;

    [Test]
    procedure CurrExtGet_Three_First()
    var
        P: TestPage "NLS CurrExtGet";
        Moved: Boolean;
    begin
        Check.Start();
        P.OpenEdit();
        Check.Step('open', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(3);
        Check.Step('3', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Moved := P.First();
        Check.Step('First', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Close();
        Check.Finish('open /0:O;C:;C:; | 3 /0:V;v;xR:B1;xR:B2;xR:B3;xR:B1;xR:B1;C:B1;C:; | First true,B1/3:xR:B1;xR:B1;C:B1; | Close' +
            '  | stored A1=1,B1=3,B2=3,B3=3,');
    end;

    [Test]
    procedure BareExtGet_Three_First()
    var
        P: TestPage "NLS BareExtGet";
        Moved: Boolean;
    begin
        Check.Start();
        P.OpenEdit();
        Check.Step('open', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(3);
        Check.Step('3', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Moved := P.First();
        Check.Step('First', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Close();
        Check.Finish('open /0:O; | 3 /0:V;v;xR:B1;xR:B2;xR:B3;xR:B1; | First true,B1/3: | Close xR:B1; | stored A1=1,B1=3,B2=3,B3=3,');
    end;

    [Test]
    procedure RecNewExtTwo_Three_First()
    var
        P: TestPage "NLS RecNewExtTwo";
        Moved: Boolean;
    begin
        Check.Start();
        P.OpenEdit();
        Check.Step('open', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(3);
        Check.Step('3', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Moved := P.First();
        Check.Step('First', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Close();
        Check.Finish('open /0:O;W:0;xC:;yC:;W:0;xC:;yC:; | 3 /3:V;v;R:B1;xR:B1;yR:B1;R:B2;xR:B2;yR:B2;R:B3;xR:B3;yR:B3;R:B1;xR:B1;yR' +
            ':B1;R:B1;xR:B1;yR:B1;xC:B1;yC:B1;W:3;xC:;yC:; | First true,B1/3:R:B1;xR:B1;yR:B1;R:B1;xR:B1;yR:B1;xC:B1;yC:B1;' +
            ' | Close  | stored A1=1,B1=3,B2=3,B3=3,');
    end;

    [Test]
    procedure RecNewSubGet_Three_First()
    var
        P: TestPage "NLS RecNewSubGet";
        Moved: Boolean;
    begin
        Check.Start();
        P.OpenEdit();
        Check.Step('open', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(3);
        Check.Step('3', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Moved := P.First();
        Check.Step('First', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Close();
        Check.Finish('open /0:O;W:0;W:0; | 3 /3:V;v;R:B1;sR:B1;R:B2;sR:B2;R:B3;sR:B3;R:B1;sR:B1;W:3; | First true,B1/3: | Close R:B1' +
            ';sR:B1; | stored A1=1,B1=3,B2=3,B3=3,');
    end;

    [Test]
    procedure RecNewSubCurr_Three_First()
    var
        P: TestPage "NLS RecNewSubCurr";
        Moved: Boolean;
    begin
        Check.Start();
        P.OpenEdit();
        Check.Step('open', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(3);
        Check.Step('3', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Moved := P.First();
        Check.Step('First', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Close();
        Check.Finish('open /0:O;W:0;sC:;W:0;sC:; | 3 /3:V;v;R:B1;R:B2;R:B3;R:B1;R:B1;sC:B1;W:3;sC:; | First true,B1/3:R:B1;R:B1;sC:B' +
            '1; | Close  | stored A1=1,B1=3,B2=3,B3=3,');
    end;

    [Test]
    procedure BothSubAll_Three_First()
    var
        P: TestPage "NLS BothSubAll";
        Moved: Boolean;
    begin
        Check.Start();
        P.OpenEdit();
        Check.Step('open', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(3);
        Check.Step('3', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Moved := P.First();
        Check.Step('First', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Close();
        Check.Finish('open /0:O;W:0;sW:;C:;sC:;W:0;sW:;C:;sC:; | 3 /3:V;v;R:B1;sR:B1;R:B2;sR:B2;R:B3;sR:B3;R:B1;sR:B1;R:B1;sR:B1;C:B' +
            '1;sC:B1;W:3;sW:;C:;sC:; | First true,B1/3:R:B1;sR:B1;R:B1;sR:B1;C:B1;sC:B1; | Close  | stored A1=1,B1=3,B2=3,B' +
            '3=3,');
    end;

    // The refresh alone: the page declares all three triggers itself, the subscriber or the extension adds a second body to each.
    [Test]
    procedure BothSubAll_Three()
    var
        P: TestPage "NLS BothSubAll";
    begin
        Check.Start();
        P.OpenEdit();
        Check.Step('open', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(3);
        Check.Step('3', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Close();
        Check.Finish('open /0:O;W:0;sW:;C:;sC:;W:0;sW:;C:;sC:; | 3 /3:V;v;R:B1;sR:B1;R:B2;sR:B2;R:B3;sR:B3;R:B1;sR:B1;R:B1;sR:B1;C:B' +
            '1;sC:B1;W:3;sW:;C:;sC:; | Close  | stored A1=1,B1=3,B2=3,B3=3,');
    end;

    [Test]
    procedure BothExtAll_Three()
    var
        P: TestPage "NLS BothExtAll";
    begin
        Check.Start();
        P.OpenEdit();
        Check.Step('open', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(3);
        Check.Step('3', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Close();
        Check.Finish('open /0:O;W:0;xW:;C:;xC:;W:0;xW:;C:;xC:; | 3 /3:V;v;R:B1;xR:B1;R:B2;xR:B2;R:B3;xR:B3;R:B1;xR:B1;R:B1;xR:B1;C:B' +
            '1;xC:B1;W:3;xW:;C:;xC:; | Close  | stored A1=1,B1=3,B2=3,B3=3,');
    end;
}

// The same filter again and a SetValue without a refresh.
codeunit 78746 "NLS Second Filters"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NLS Log";
        Check: Codeunit "NLS Check";

    [Test]
    procedure Both_NoRow_Plain_Three()
    var
        P: TestPage "NLS Both";
    begin
        Check.Start();
        P.OpenEdit();
        Check.Step('open', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(5);
        Check.Step('5', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.PlainCtl.SetValue(7);
        Check.Step('Plain', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(3);
        Check.Step('3', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Close();
        Check.Finish('open /0:O;W:0;C:;W:0;C:; | 5 /5:V;v;W:5;C:;W:5;C:; | Plain /5: | 3 /3:V;v;R:B1;R:B2;R:B3;R:B1;R:B1;C:B1;W:3;C:' +
            '; | Close  | stored A1=1,B1=3,B2=3,B3=3,');
    end;

    [Test]
    procedure Both_NoRow_NoRow()
    var
        P: TestPage "NLS Both";
    begin
        Check.Start();
        P.OpenEdit();
        Check.Step('open', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(5);
        Check.Step('5', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(5);
        Check.Step('5', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Close();
        Check.Finish('open /0:O;W:0;C:;W:0;C:; | 5 /5:V;v;W:5;C:;W:5;C:; | 5 /5:V;v;W:5;C:;W:5;C:; | Close  | stored A1=1,B1=3,B2=3,' +
            'B3=3,');
    end;

    [Test]
    procedure RecNew_NoRow_Plain_NoRow()
    var
        P: TestPage "NLS RecNew";
    begin
        Check.Start();
        P.OpenEdit();
        Check.Step('open', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(5);
        Check.Step('5', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.PlainCtl.SetValue(7);
        Check.Step('Plain', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(5);
        Check.Step('5', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Close();
        Check.Finish('open /0:O;W:0;W:0; | 5 /5:V;v;W:5;W:5; | Plain /5: | 5 /5:V;v;W:5;W:5; | Close  | stored A1=1,B1=3,B2=3,B3=3,');
    end;

    [Test]
    procedure RecNew_NoRow_NoRow()
    var
        P: TestPage "NLS RecNew";
    begin
        Check.Start();
        P.OpenEdit();
        Check.Step('open', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(5);
        Check.Step('5', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(5);
        Check.Step('5', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Close();
        Check.Finish('open /0:O;W:0;W:0; | 5 /5:V;v;W:5;W:5; | 5 /5:V;v;W:5;W:5; | Close  | stored A1=1,B1=3,B2=3,B3=3,');
    end;

    [Test]
    procedure Both_Three_Plain_First_Three()
    var
        P: TestPage "NLS Both";
        Moved: Boolean;
    begin
        Check.Start();
        P.OpenEdit();
        Check.Step('open', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(3);
        Check.Step('3', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.PlainCtl.SetValue(7);
        Check.Step('Plain', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Moved := P.First();
        Check.Step('First', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(3);
        Check.Step('3', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Close();
        Check.Finish('open /0:O;W:0;C:;W:0;C:; | 3 /3:V;v;R:B1;R:B2;R:B3;R:B1;R:B1;C:B1;W:3;C:; | Plain /3: | First true,B1/3:R:B1;R' +
            ':B1;C:B1; | 3 B1/3:V;v;R:B1;R:B2;R:B3;R:B1;R:B1;C:B1; | Close  | stored A1=1,B1=3,B2=3,B3=3,');
    end;

    [Test]
    procedure Both_Three_Three()
    var
        P: TestPage "NLS Both";
    begin
        Check.Start();
        P.OpenEdit();
        Check.Step('open', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(3);
        Check.Step('3', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(3);
        Check.Step('3', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Close();
        Check.Finish('open /0:O;W:0;C:;W:0;C:; | 3 /3:V;v;R:B1;R:B2;R:B3;R:B1;R:B1;C:B1;W:3;C:; | 3 /3:V;v;R:B1;R:B1;R:B2;R:B3;R:B1;' +
            'R:B1;C:B1;W:3;C:; | Close  | stored A1=1,B1=3,B2=3,B3=3,');
    end;

    [Test]
    procedure Both_Three_Plain_Three()
    var
        P: TestPage "NLS Both";
    begin
        Check.Start();
        P.OpenEdit();
        Check.Step('open', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(3);
        Check.Step('3', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.PlainCtl.SetValue(7);
        Check.Step('Plain', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(3);
        Check.Step('3', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Close();
        Check.Finish('open /0:O;W:0;C:;W:0;C:; | 3 /3:V;v;R:B1;R:B2;R:B3;R:B1;R:B1;C:B1;W:3;C:; | Plain /3: | 3 /3:V;v;R:B1;R:B1;R:B' +
            '2;R:B3;R:B1;R:B1;C:B1;W:3;C:; | Close  | stored A1=1,B1=3,B2=3,B3=3,');
    end;
}

// The last steps alone. Answers of a Business Central container of the 28 series, minor 5.
codeunit 78747 "NLS Last Steps"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NLS Log";
        Check: Codeunit "NLS Check";

    [Test]
    procedure Both_Three_Three_First_Last()
    var
        P: TestPage "NLS Both";
        Moved: Boolean;
    begin
        Check.Start();
        P.OpenEdit();
        P.BatchCtl.SetValue(3);
        Log.Take();
        P.BatchCtl.SetValue(3);
        Check.Step('3', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Moved := P.First();
        Check.Step('First', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Close();
        Check.Finish('3 /3:V;v;R:B1;R:B1;R:B2;R:B3;R:B1;R:B1;C:B1;W:3;C:; | First true,B1/3:R:B1;R:B1;C:B1; | Close  | stored A1=1,B' +
            '1=3,B2=3,B3=3,');
    end;

    [Test]
    procedure Both_Three_Plain_Three_First_Last()
    var
        P: TestPage "NLS Both";
        Moved: Boolean;
    begin
        Check.Start();
        P.OpenEdit();
        P.BatchCtl.SetValue(3);
        P.PlainCtl.SetValue(7);
        Log.Take();
        P.BatchCtl.SetValue(3);
        Check.Step('3', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Moved := P.First();
        Check.Step('First', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Close();
        Check.Finish('3 /3:V;v;R:B1;R:B1;R:B2;R:B3;R:B1;R:B1;C:B1;W:3;C:; | First true,B1/3:R:B1;R:B1;C:B1; | Close  | stored A1=1,B' +
            '1=3,B2=3,B3=3,');
    end;

    [Test]
    procedure Both_Three_Note3_First_Last()
    var
        P: TestPage "NLS Both";
        Moved: Boolean;
    begin
        Check.Start();
        P.OpenEdit();
        P.BatchCtl.SetValue(3);
        Log.Take();
        P.NoteFilterCtl.SetValue(3);
        Check.Step('Note3', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Moved := P.First();
        Check.Step('First', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Close();
        Check.Finish('Note3 /3:V;v;R:B1;R:B1;R:B2;R:B3;R:B1;R:B1;C:B1;W:3;C:; | First true,B1/3:R:B1;R:B1;C:B1; | Close  | stored A1' +
            '=1,B1=3,B2=3,B3=3,');
    end;

    [Test]
    procedure Both_Three_Find3_First_Last()
    var
        P: TestPage "NLS Both";
        Moved: Boolean;
    begin
        Check.Start();
        P.OpenEdit();
        P.BatchCtl.SetValue(3);
        Log.Take();
        P.FindFilterCtl.SetValue(3);
        Check.Step('Find3', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Moved := P.First();
        Check.Step('First', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Close();
        Check.Finish('Find3 /3:V;v;R:B1;R:B1;R:B2;R:B3;R:B1;R:B1;C:B1;W:3;C:; | First true,B1/3:R:B1;R:B1;C:B1; | Close  | stored A1' +
            '=1,B1=3,B2=3,B3=3,');
    end;

    [Test]
    procedure BothDesc_Three_Three_Next_Last()
    var
        P: TestPage "NLS BothDesc";
        Moved: Boolean;
    begin
        Check.Start();
        P.OpenEdit();
        P.BatchCtl.SetValue(3);
        Log.Take();
        P.BatchCtl.SetValue(3);
        Check.Step('3', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Moved := P.Next();
        Check.Step('Next', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Close();
        Check.Finish('3 /3:V;v;R:B1;R:B1;R:B2;R:B3;R:B1;R:B1;C:B1;W:3;C:; | Next false,/3: | Close  | stored A1=1,B1=3,B2=3,B3=3,');
    end;

    [Test]
    procedure Both_Three_DelFirst_Three_First_Last()
    var
        P: TestPage "NLS Both";
        Moved: Boolean;
    begin
        Check.Start();
        P.OpenEdit();
        P.BatchCtl.SetValue(3);
        P.DelFirst.Invoke();
        Log.Take();
        P.BatchCtl.SetValue(3);
        Check.Step('3', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Moved := P.First();
        Check.Step('First', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Close();
        Check.Finish('3 /3:V;v;R:B2;R:B2;R:B3;R:B2;R:B2;C:B2;W:3;C:; | First true,B2/3:R:B2;R:B2;C:B2; | Close  | stored A1=1,B2=3,B' +
            '3=3,');
    end;

    [Test]
    procedure Both_Three_Clear_First_Last()
    var
        P: TestPage "NLS Both";
        Moved: Boolean;
    begin
        Check.Start();
        P.OpenEdit();
        P.BatchCtl.SetValue(3);
        Log.Take();
        P.ClearCtl.SetValue(0);
        Check.Step('Clear', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Moved := P.First();
        Check.Step('First', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Close();
        Check.Finish('Clear /0:V;v;R:B1;R:B1;R:B2;R:B3;R:C1;R:C2;R:C3;R:F2001;R:F2002;R:F2003;R:F2004;R:F2005;R:F2006;R:F2007;R:F200' +
            '8;R:F2009;R:F2010;R:F2011;R:F2012;R:F2013;R:F2014;R:B1;R:A1;R:B1;R:F2014;R:F2015;R:F2016;R:F2017;R:F2018;R:F20' +
            '19;R:F2020;R:B1;R:B1;C:B1;W:0;C:; | First true,A1/1:R:A1;R:A1;C:A1; | Close  | stored A1=1,B1=3,B2=3,B3=3,');
    end;

    [Test]
    procedure Both_Three_TypeB1_Three_First_Last()
    var
        P: TestPage "NLS Both";
        Moved: Boolean;
    begin
        Check.Start();
        P.OpenEdit();
        P.BatchCtl.SetValue(3);
        P.NoCtl.SetValue('B1');
        Log.Take();
        P.BatchCtl.SetValue(3);
        Check.Step('3', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Moved := P.First();
        Check.Step('First', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Close();
        Check.Finish('3 /3:V;v;R:B1;R:B2;R:B3;R:B1;R:B1;C:B1;W:3;C:; | First true,B1/3:R:B1;R:B1;C:B1; | Close  | stored A1=1,B1=3,B' +
            '2=3,B3=3,');
    end;

    [Test]
    procedure Both_Three_TypeY1_Three_First_Last()
    var
        P: TestPage "NLS Both";
        Moved: Boolean;
    begin
        Check.Start();
        P.OpenEdit();
        P.BatchCtl.SetValue(3);
        P.NoCtl.SetValue('Y1');
        Log.Take();
        P.BatchCtl.SetValue(3);
        Check.Step('3', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Moved := P.First();
        Check.Step('First', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Close();
        Check.Finish('3 Y1/3:V;v;R:Y1;R:B3;R:B2;R:B1;R:Y1;R:Y1;C:Y1; | First true,B1/3:R:B1;R:B1;C:B1; | Close  | stored A1=1,B1=3,B' +
            '2=3,B3=3,Y1=3,');
    end;
}

// Steps no rule serves. The first six expect the answer of the container, the others what the main branch answers, or no text where it refuses.
codeunit 78748 "NLS Refused"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NLS Log";
        Check: Codeunit "NLS Check";

    [Test]
    procedure BothByRank_Three_One_First()
    var
        P: TestPage "NLS BothByRank";
        Moved: Boolean;
    begin
        Check.Start();
        P.OpenEdit();
        Check.Step('open', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(3);
        Check.Step('3', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(1);
        Check.Step('1', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Moved := P.First();
        Check.Step('First', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Close();
        Check.Finish('open /0:O;W:0;C:;W:0;C:; | 3 /3:V;v;R:B1;R:B2;R:B3;R:B1;R:B1;R:B1;C:B1;W:3;C:; | 1 /1:V;v;R:B1;R:A1;R:A1;R:A1;' +
            'C:A1;W:1;C:; | First true,A1/1:R:A1;R:A1;R:A1;C:A1; | Close  | stored A1=1,B1=3,B2=3,B3=3,');
    end;

    [Test]
    procedure Both_Three_TypeB1_One_First()
    var
        P: TestPage "NLS Both";
        Moved: Boolean;
    begin
        Check.Start();
        P.OpenEdit();
        Check.Step('open', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(3);
        Check.Step('3', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.NoCtl.SetValue('B1');
        Check.Step('TypeB1', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(1);
        Check.Step('1', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Moved := P.First();
        Check.Step('First', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Close();
        Check.Finish('open /0:O;W:0;C:;W:0;C:; | 3 /3:V;v;R:B1;R:B2;R:B3;R:B1;R:B1;C:B1;W:3;C:; | TypeB1 B1/3: | 1 /1:V;v;R:A1;R:A1;' +
            'C:A1;W:1;C:; | First true,A1/1:R:A1;R:A1;C:A1; | Close  | stored A1=1,B1=3,B2=3,B3=3,');
    end;

    [Test]
    procedure Both_Three_TypeY1_One_First()
    var
        P: TestPage "NLS Both";
        Moved: Boolean;
    begin
        Check.Start();
        P.OpenEdit();
        Check.Step('open', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(3);
        Check.Step('3', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.NoCtl.SetValue('Y1');
        Check.Step('TypeY1', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(1);
        Check.Step('1', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Moved := P.First();
        Check.Step('First', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Close();
        Check.Finish('open /0:O;W:0;C:;W:0;C:; | 3 /3:V;v;R:B1;R:B2;R:B3;R:B1;R:B1;C:B1;W:3;C:; | TypeY1 Y1/3: | 1 A1/1:V;v;R:A1;R:A' +
            '1;C:A1; | First true,A1/1: | Close  | stored A1=1,B1=3,B2=3,B3=3,Y1=3,');
    end;

    [Test]
    procedure RecNew_Three_First_Next()
    var
        P: TestPage "NLS RecNew";
        Moved: Boolean;
    begin
        Check.Start();
        P.OpenEdit();
        Check.Step('open', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(3);
        Check.Step('3', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Moved := P.First();
        Check.Step('First', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Moved := P.Next();
        Check.Step('Next', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Close();
        Check.Finish('open /0:O;W:0;W:0; | 3 /3:V;v;R:B1;R:B2;R:B3;R:B1;W:3; | First true,B1/3: | Next true,B2/3: | Close R:B2; | st' +
            'ored A1=1,B1=3,B2=3,B3=3,');
    end;

    [Test]
    procedure RecNewExtCurr_Three_First_Next()
    var
        P: TestPage "NLS RecNewExtCurr";
        Moved: Boolean;
    begin
        Check.Start();
        P.OpenEdit();
        Check.Step('open', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(3);
        Check.Step('3', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Moved := P.First();
        Check.Step('First', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Moved := P.Next();
        Check.Step('Next', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Close();
        Check.Finish('open /0:O;W:0;xC:;W:0;xC:; | 3 /3:V;v;R:B1;R:B2;R:B3;R:B1;R:B1;xC:B1;W:3;xC:; | First true,B1/3:R:B1;R:B1;xC:B' +
            '1; | Next true,B2/3:R:B2;R:B2;xC:B2; | Close  | stored A1=1,B1=3,B2=3,B3=3,');
    end;

    [Test]
    procedure Both_Three_Plain_One()
    var
        P: TestPage "NLS Both";
    begin
        Check.Start();
        P.OpenEdit();
        Check.Step('open', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(3);
        Check.Step('3', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.PlainCtl.SetValue(7);
        Check.Step('Plain', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(1);
        Check.Step('1', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Close();
        Check.Finish('open /0:O;W:0;C:;W:0;C:; | 3 /3:V;v;R:B1;R:B2;R:B3;R:B1;R:B1;C:B1;W:3;C:; | Plain /3: | 1 /1:V;v;R:A1;R:A1;C:A' +
            '1;W:1;C:; | Close  | stored A1=1,B1=3,B2=3,B3=3,');
    end;

    [Test]
    procedure Both_NoRow_Clear()
    var
        P: TestPage "NLS Both";
    begin
        Check.Start();
        P.OpenEdit();
        Check.Step('open', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(5);
        Check.Step('5', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.ClearCtl.SetValue(0);
        Check.Step('Clear', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Close();
        Check.Finish('open /0:O;W:0;C:;W:0;C:; | 5 /5:V;v;W:5;C:;W:5;C:; | Clear /0:V;v;R:A1;R:B1;R:B2;R:B3;R:C1;R:C2;R:C3;R:F2001;R' +
            ':F2002;R:F2003;R:F2004;R:F2005;R:F2006;R:F2007;R:F2008;R:F2009;R:F2010;R:F2011;R:F2012;R:F2013;R:A1;R:F2013;R:' +
            'F2014;R:F2015;R:F2016;R:F2017;R:F2018;R:F2019;R:F2020;R:A1;R:A1;C:A1;W:0;C:; | Close  | stored A1=1,B1=3,B2=3,' +
            'B3=3,');
    end;

    [Test]
    procedure RecNew_NoRow_Plain_Three()
    var
        P: TestPage "NLS RecNew";
    begin
        Check.Start();
        P.OpenEdit();
        Check.Step('open', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(5);
        Check.Step('5', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.PlainCtl.SetValue(7);
        Check.Step('Plain', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(3);
        Check.Step('3', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Close();
        Check.Finish('open /0:O;W:0;W:0; | 5 /5:V;v;W:5;W:5; | Plain /5: | 3 /3:V;v;R:B1;R:B2;R:B3;R:B1;W:3; | Close  | stored A1=1,' +
            'B1=3,B2=3,B3=3,');
    end;
}

codeunit 78760 "NLS Typed Steps"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NLS Log";
        Check: Codeunit "NLS Check";

    [Test]
    procedure Both_Three_TypeNote_Three_First()
    var
        P: TestPage "NLS Both";
        Moved: Boolean;
    begin
        Check.Start();
        P.OpenEdit();
        P.BatchCtl.SetValue(3);
        P.NoteCtl.SetValue('zz');
        Check.Step('Note', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(3);
        Check.Step('Batch', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Moved := P.First();
        Check.Step('First', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Close();
        Check.Finish('?');
    end;

    [Test]
    procedure Both_Three_TypeRowBatch_Three_First()
    var
        P: TestPage "NLS Both";
        Moved: Boolean;
    begin
        Check.Start();
        P.OpenEdit();
        P.BatchCtl.SetValue(3);
        P.RowBatchCtl.SetValue(2);
        Check.Step('RowBatch', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(3);
        Check.Step('Batch', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Moved := P.First();
        Check.Step('First', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Close();
        Check.Finish('?');
    end;

    [Test]
    procedure Both_Three_TypeY1Note_Three_First()
    var
        P: TestPage "NLS Both";
        Moved: Boolean;
    begin
        Check.Start();
        P.OpenEdit();
        P.BatchCtl.SetValue(3);
        P.NoCtl.SetValue('Y1');
        Check.Step('No', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.NoteCtl.SetValue('zz');
        Check.Step('Note', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(3);
        Check.Step('Batch', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Moved := P.First();
        Check.Step('First', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Close();
        Check.Finish('?');
    end;

    [Test]
    procedure Both_Three_TypeNote_One_First()
    var
        P: TestPage "NLS Both";
        Moved: Boolean;
    begin
        Check.Start();
        P.OpenEdit();
        P.BatchCtl.SetValue(3);
        P.NoteCtl.SetValue('zz');
        Check.Step('Note', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(1);
        Check.Step('Batch', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Moved := P.First();
        Check.Step('First', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Close();
        Check.Finish('?');
    end;

    [Test]
    procedure Both_Three_NoRow_Nothing()
    var
        P: TestPage "NLS Both";
        Moved: Boolean;
    begin
        Check.Start();
        P.OpenEdit();
        P.BatchCtl.SetValue(3);
        P.BatchCtl.SetValue(7);
        Check.Step('Batch', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Nothing.Invoke();
        Check.Step('Nothing', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Close();
        Check.Finish('?');
    end;
}

// Actions that save, move the record or assign a field on the line, and a row the test adds before the first one. Answers of a Business
// Central container of the 28 series, minor 5.
codeunit 78761 "NLS Action Steps"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NLS Log";
        Check: Codeunit "NLS Check";

    [Test]
    procedure Both_Three_UpdTrue_First_Next()
    var
        P: TestPage "NLS Both";
        Moved: Boolean;
    begin
        Check.Start();
        P.OpenEdit();
        Check.Step('open', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(3);
        Check.Step('3', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.UpdTrue.Invoke();
        Check.Step('UpdTrue', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Moved := P.First();
        Check.Step('First', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Moved := P.Next();
        Check.Step('Next', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Close();
        Check.Finish('open /0:O;W:0;C:;W:0;C:; | 3 /3:V;v;R:B1;R:B2;R:B3;R:B1;R:B1;C:B1;W:3;C:; | UpdTrue B1/3:R:;A:;a:;R:B1;R:B2;R:B3' +
            ';R:B1;R:B1;C:B1; | First true,B1/3: | Next true,B2/3:R:B2;R:B2;C:B2; | Close  | stored A1=1,B1=3,B2=3,B3=3,');
    end;

    [Test]
    procedure Both_Three_SaveRecUpd_First_Next()
    var
        P: TestPage "NLS Both";
        Moved: Boolean;
    begin
        Check.Start();
        P.OpenEdit();
        Check.Step('open', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(3);
        Check.Step('3', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.SaveRecUpd.Invoke();
        Check.Step('SaveRecUpd', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Moved := P.First();
        Check.Step('First', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Moved := P.Next();
        Check.Step('Next', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Close();
        Check.Finish('open /0:O;W:0;C:;W:0;C:; | 3 /3:V;v;R:B1;R:B2;R:B3;R:B1;R:B1;C:B1;W:3;C:; | SaveRecUpd B1/3:R:;A:;a:;R:B1;R:B2;R' +
            ':B3;R:B1;R:B1;C:B1; | First true,B1/3: | Next true,B2/3:R:B2;R:B2;C:B2; | Close  | stored A1=1,B1=3,B2=3,B3=3,');
    end;

    [Test]
    procedure Both_Three_SaveRec_First_Next()
    var
        P: TestPage "NLS Both";
        Moved: Boolean;
    begin
        Check.Start();
        P.OpenEdit();
        Check.Step('open', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(3);
        Check.Step('3', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.SaveRec.Invoke();
        Check.Step('SaveRec', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Moved := P.First();
        Check.Step('First', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Moved := P.Next();
        Check.Step('Next', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Close();
        Check.Finish('open /0:O;W:0;C:;W:0;C:; | 3 /3:V;v;R:B1;R:B2;R:B3;R:B1;R:B1;C:B1;W:3;C:; | SaveRec /3:R:;A:;a:; | First true,B1' +
            '/3:R:B1;R:B1;C:B1; | Next true,B2/3:R:B2;R:B2;C:B2; | Close  | stored A1=1,B1=3,B2=3,B3=3,');
    end;

    [Test]
    procedure Both_Three_FindLast_First_Next()
    var
        P: TestPage "NLS Both";
        Moved: Boolean;
    begin
        Check.Start();
        P.OpenEdit();
        Check.Step('open', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(3);
        Check.Step('3', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.FindLast.Invoke();
        Check.Step('FindLast', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Moved := P.First();
        Check.Step('First', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Moved := P.Next();
        Check.Step('Next', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Close();
        Check.Finish('open /0:O;W:0;C:;W:0;C:; | 3 /3:V;v;R:B1;R:B2;R:B3;R:B1;R:B1;C:B1;W:3;C:; | FindLast B3/3:R:;A:;a:B3;R:B3;R:B3;R' +
            ':B2;R:B1;R:B3;R:B3;C:B3; | First true,B1/3:R:B1;R:B1;C:B1; | Next true,B2/3:R:B2;R:B2;C:B2; | Close  | stored A1' +
            '=1,B1=3,B2=3,B3=3,');
    end;

    [Test]
    procedure Both_Three_FindLastUpd_First_Next()
    var
        P: TestPage "NLS Both";
        Moved: Boolean;
    begin
        Check.Start();
        P.OpenEdit();
        Check.Step('open', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(3);
        Check.Step('3', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.FindLastUpd.Invoke();
        Check.Step('FindLastUpd', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Moved := P.First();
        Check.Step('First', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Moved := P.Next();
        Check.Step('Next', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Close();
        Check.Finish('open /0:O;W:0;C:;W:0;C:; | 3 /3:V;v;R:B1;R:B2;R:B3;R:B1;R:B1;C:B1;W:3;C:; | FindLastUpd B3/3:R:;A:;a:B3;R:B3;R:B' +
            '3;R:B2;R:B1;R:B3;R:B3;C:B3; | First true,B1/3:R:B1;R:B1;C:B1; | Next true,B2/3:R:B2;R:B2;C:B2; | Close  | stored' +
            ' A1=1,B1=3,B2=3,B3=3,');
    end;

    [Test]
    procedure Both_Three_SetNote_First_Next()
    var
        P: TestPage "NLS Both";
        Moved: Boolean;
    begin
        Check.Start();
        P.OpenEdit();
        Check.Step('open', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(3);
        Check.Step('3', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.SetNote.Invoke();
        Check.Step('SetNote', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Moved := P.First();
        Check.Step('First', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Moved := P.Next();
        Check.Step('Next', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Close();
        Check.Finish('open /0:O;W:0;C:;W:0;C:; | 3 /3:V;v;R:B1;R:B2;R:B3;R:B1;R:B1;C:B1;W:3;C:; | SetNote x/3:R:;A:;a:;R:x;R:B1;R:B2;R' +
            ':B3;R:x;R:x;C:x; | First true,x/3: | Next true,B1/3:R:B1;R:B1;C:B1; | Close  | stored x=3,A1=1,B1=3,B2=3,B3=3,');
    end;

    [Test]
    procedure Both_Three_SetNoteUpd_First_Next()
    var
        P: TestPage "NLS Both";
        Moved: Boolean;
    begin
        Check.Start();
        P.OpenEdit();
        Check.Step('open', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(3);
        Check.Step('3', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.SetNoteUpd.Invoke();
        Check.Step('SetNoteUpd', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Moved := P.First();
        Check.Step('First', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Moved := P.Next();
        Check.Step('Next', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Close();
        Check.Finish('open /0:O;W:0;C:;W:0;C:; | 3 /3:V;v;R:B1;R:B2;R:B3;R:B1;R:B1;C:B1;W:3;C:; | SetNoteUpd /3:R:;A:;a:;R:B1;R:B1;R:B' +
            '2;R:B3;R:B1;R:B1;C:B1;W:3;C:; | First true,B1/3:R:B1;R:B1;C:B1; | Next true,B2/3:R:B2;R:B2;C:B2; | Close  | stor' +
            'ed A1=1,B1=3,B2=3,B3=3,');
    end;

    [Test]
    procedure Both_Three_TestAddA0_First_Next()
    var
        P: TestPage "NLS Both";
        Moved: Boolean;
    begin
        Check.Start();
        P.OpenEdit();
        Check.Step('open', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.BatchCtl.SetValue(3);
        Check.Step('3', P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Log.AddRow('A0', 3);
        Moved := P.First();
        Check.Step('First', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        Moved := P.Next();
        Check.Step('Next', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + P.NoteCtl.Value() + '/' + P.RowBatchCtl.Value());
        P.Close();
        Check.Finish('open /0:O;W:0;C:;W:0;C:; | 3 /3:V;v;R:B1;R:B2;R:B3;R:B1;R:B1;C:B1;W:3;C:; | First true,B1/3:R:B1;R:B1;C:B1; | Ne' +
            'xt true,B2/3:R:B2;R:B2;C:B2; | Close  | stored A0=3,A1=1,B1=3,B2=3,B3=3,');
    end;
}
