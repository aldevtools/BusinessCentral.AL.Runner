// The cells that prove the state rule of a report instance (session en-US). Each expected log is what BC 28 gave for that cell.
// Log entries: <trigger><CurrReport.Language>:<GlobalLanguage>; c<n> is the caller's language; r<n> is Rpt.Language.
codeunit 50238 "C1 Log"
{
    SingleInstance = true;

    var
        S: Text;
        VInit: Integer;
        VPre: Integer;
        VEnd: Integer;

    procedure Reset()
    begin
        S := '';
        Set(0, 0, 0);
    end;

    procedure Set(NewInit: Integer; NewPre: Integer; NewEnd: Integer)
    begin
        VInit := NewInit;
        VPre := NewPre;
        VEnd := NewEnd;
    end;

    procedure Init(): Integer
    begin
        exit(VInit);
    end;

    procedure Pre(): Integer
    begin
        exit(VPre);
    end;

    procedure Ending(): Integer
    begin
        exit(VEnd);
    end;

    procedure Add(Part: Text)
    begin
        S += Part + ';';
    end;

    procedure T(Tag: Text; Lang: Integer)
    begin
        Add(Tag + Format(Lang) + ':' + Format(GlobalLanguage()));
    end;

    procedure C(Tag: Text)
    begin
        Add(Tag + '=' + Format(GlobalLanguage()));
    end;

    procedure Get(): Text
    begin
        exit(S);
    end;
}

report 50133 "C1 Plain"
{
    ProcessingOnly = true;
    UseSystemPrinter = true;
    UseRequestPage = false;

    dataset
    {
        dataitem(I; Integer)
        {
            DataItemTableView = where(Number = const(1));

            trigger OnAfterGetRecord()
            begin
                Log.T('D', CurrReport.Language);
            end;
        }
    }

    trigger OnInitReport()
    begin
        if Log.Init() <> 0 then
            CurrReport.Language := Log.Init();
        Log.T('I', CurrReport.Language);
    end;

    trigger OnPreReport()
    begin
        if Log.Pre() <> 0 then
            CurrReport.Language := Log.Pre();
        Log.T('P', CurrReport.Language);
        if Log.Ending() = 1 then
            Error('E1');
    end;

    trigger OnPostReport()
    begin
        Log.T('O', CurrReport.Language);
    end;

    var
        Log: Codeunit "C1 Log";

    procedure Touch()
    begin
    end;
}

report 50134 "C1 Paged"
{
    ProcessingOnly = true;
    UseSystemPrinter = true;

    dataset
    {
        dataitem(I; Integer)
        {
            DataItemTableView = where(Number = const(1));

            trigger OnAfterGetRecord()
            begin
                Log.T('D', CurrReport.Language);
            end;
        }
    }

    trigger OnInitReport()
    begin
        if Log.Init() <> 0 then
            CurrReport.Language := Log.Init();
        Log.T('I', CurrReport.Language);
    end;

    trigger OnPreReport()
    begin
        Log.T('P', CurrReport.Language);
    end;

    var
        Log: Codeunit "C1 Log";
}

codeunit 50237 "C1 Cells"
{
    Subtype = Test;

    var
        Log: Codeunit "C1 Log";
        Seen: Integer;

    [Test]
    procedure A_NE0b()
    var
        R: Report "C1 Plain";
    begin
        Setup(1036, 1043, 0);
        Cell(R, 'E');
        Expect('c0=1033;I1036:1033;P1036:1033;D1036:1033;O1036:1033;c1=1033;r1=1043;E2=The object has been run. Use the function CLEAR(Report).;c2=1033;r2=1043;I1033:1033;r3=-1;c3=1033;');
    end;

    [Test]
    procedure A_NE0p()
    var
        R: Report "C1 Plain";
    begin
        Setup(0, 1043, 0);
        Cell(R, 'E');
        Expect('c0=1033;I1033:1033;P1043:1033;D1043:1033;O1043:1033;c1=1033;r1=1043;E2=The object has been run. Use the function CLEAR(Report).;c2=1033;r2=1043;I1033:1033;r3=-1;c3=1033;');
    end;

    [Test]
    procedure A_NE1p()
    var
        R: Report "C1 Plain";
    begin
        Setup(0, 1043, 1);
        Cell(R, 'E');
        Expect('c0=1033;I1033:1033;P1043:1033;E1=E1;c1=1033;r1=1043;E2=The object has been run. Use the function CLEAR(Report).;c2=1033;r2=1043;I1033:1033;r3=-1;c3=1033;');
    end;

    [Test]
    procedure A_NE0n()
    var
        R: Report "C1 Plain";
    begin
        Setup(0, 0, 0);
        Cell(R, 'E');
        Expect('c0=1033;I1033:1033;P1033:1033;D1033:1033;O1033:1033;c1=1033;r1=-1;E2=The object has been run. Use the function CLEAR(Report).;c2=1033;r2=-1;I1033:1033;r3=-1;c3=1033;');
    end;

    [Test]
    procedure A_NM0p()
    var
        R: Report "C1 Plain";
    begin
        Setup(0, 1043, 0);
        Cell(R, 'M');
        Expect('c0=1033;I1033:1033;P1043:1033;D1043:1033;O1043:1033;c1=1033;r1=1043;E2=The object has been run. Use the function CLEAR(Report).;c2=1033;I1033:1033;r2=-1;I1033:1033;r3=-1;c3=1033;');
    end;

    [Test]
    procedure A_NM1p()
    var
        R: Report "C1 Plain";
    begin
        Setup(0, 1043, 1);
        Cell(R, 'M');
        // BC runs OnInitReport again after the raise (I1033 before r1, and the second run goes through). The runner keeps the
        // variable's other state, as main does: only its Language is that of a new instance.
        Expect('c0=1033;I1033:1033;P1043:1033;E1=E1;c1=1033;r1=-1;P1033:1033;D1033:1033;O1033:1033;c2=1033;r2=-1;I1033:1033;r3=-1;c3=1033;');
    end;

    [Test]
    [HandlerFunctions('CancelPage')]
    procedure A_NM4i()
    var
        R: Report "C1 Paged";
    begin
        Setup(1036, 0, 0);
        PagedCell(R, 'M');
        Expect('c0=1033;I1036:1033;c1=1033;r1=1036;E2=The object has been run. Use the function CLEAR(Report).;c2=1033;I1033:1033;r2=-1;I1033:1033;r3=-1;c3=1033;');
    end;

    [Test]
    procedure A_NR0i()
    var
        R: Report "C1 Plain";
    begin
        Setup(1036, 0, 0);
        Cell(R, 'R');
        Expect('c0=1033;I1036:1033;P1036:1033;D1036:1033;O1036:1033;c1=1033;I1033:1033;r1=-1;P1033:1033;D1033:1033;O1033:1033;c2=1033;I1033:1033;r2=-1;I1033:1033;r3=-1;c3=1033;');
    end;

    [Test]
    procedure A_NR1p()
    var
        R: Report "C1 Plain";
    begin
        Setup(0, 1043, 1);
        Cell(R, 'R');
        Expect('c0=1033;I1033:1033;P1043:1033;E1=E1;c1=1033;I1033:1033;r1=-1;P1033:1033;D1033:1033;O1033:1033;c2=1033;I1033:1033;r2=-1;I1033:1033;r3=-1;c3=1033;');
    end;

    [Test]
    procedure A_SE0i()
    var
        R: Report "C1 Plain";
    begin
        Setup(1036, 0, 0);
        R.Language := 1031;
        Cell(R, 'E');
        Expect('I1036:1033;c0=1033;P1031:1033;D1031:1033;O1031:1033;c1=1033;r1=1031;E2=The object has been run. Use the function CLEAR(Report).;c2=1033;r2=1031;I1033:1033;r3=-1;c3=1033;');
    end;

    [Test]
    procedure A_SE0p()
    var
        R: Report "C1 Plain";
    begin
        Setup(0, 1043, 0);
        R.Language := 1031;
        Cell(R, 'E');
        Expect('I1033:1033;c0=1033;P1031:1033;D1031:1033;O1031:1033;c1=1033;r1=1043;E2=The object has been run. Use the function CLEAR(Report).;c2=1033;r2=1043;I1033:1033;r3=-1;c3=1033;');
    end;

    [Test]
    procedure A_SM1i()
    var
        R: Report "C1 Plain";
    begin
        Setup(1036, 0, 1);
        R.Language := 1031;
        Cell(R, 'M');
        // As A_NM1p: OnInitReport does not run again, so the Language is the one its only run left. BC runs it again, and
        // here that second run sets nothing: BC reads -1 at r1 and r2 and runs the second RunModal in 1033.
        Expect('I1036:1033;c0=1033;P1031:1033;E1=E1;c1=1033;r1=1036;P1036:1033;D1036:1033;O1036:1033;c2=1033;r2=1036;I1033:1033;r3=-1;c3=1033;');
    end;

    [Test]
    [HandlerFunctions('CancelPage')]
    procedure A_SR4i()
    var
        R: Report "C1 Paged";
    begin
        Setup(1036, 0, 0);
        R.Language := 1031;
        PagedCell(R, 'R');
        Expect('I1036:1033;c0=1033;c1=1033;I1033:1033;r1=-1;c2=1033;I1033:1033;r2=-1;I1033:1033;r3=-1;c3=1033;');
    end;

    [Test]
    procedure A_BM0p()
    var
        R: Report "C1 Plain";
    begin
        Setup(0, 1043, 0);
        Log.Add('b=' + Format(R.Language));
        Cell(R, 'M');
        Expect('I1033:1033;b=-1;c0=1033;P1043:1033;D1043:1033;O1043:1033;c1=1033;r1=1043;E2=The object has been run. Use the function CLEAR(Report).;c2=1033;I1033:1033;r2=-1;I1033:1033;r3=-1;c3=1033;');
    end;

    [Test]
    procedure A_BM0n()
    var
        R: Report "C1 Plain";
    begin
        Setup(0, 0, 0);
        Log.Add('b=' + Format(R.Language));
        Cell(R, 'M');
        Expect('I1033:1033;b=-1;c0=1033;P1033:1033;D1033:1033;O1033:1033;c1=1033;r1=-1;E2=The object has been run. Use the function CLEAR(Report).;c2=1033;I1033:1033;r2=-1;I1033:1033;r3=-1;c3=1033;');
    end;

    [Test]
    procedure B_SRSRz()
    begin
        Setup(1036, 0, 0);
        Report.Run(Report::"C1 Plain", false);
        Log.C('c1');
        Log.Set(0, 0, 0);
        Report.Run(Report::"C1 Plain", false);
        Log.C('c2');
        Expect('I1036:1033;P1036:1033;D1036:1033;O1036:1033;c1=1033;I1033:1033;P1033:1033;D1033:1033;O1033:1033;c2=1033;');
    end;

    [Test]
    procedure B_SRSRn()
    begin
        Setup(1036, 0, 0);
        Report.Run(Report::"C1 Plain", false);
        Log.C('c1');
        Log.Set(1043, 0, 0);
        Report.Run(Report::"C1 Plain", false);
        Log.C('c2');
        Expect('I1036:1033;P1036:1033;D1036:1033;O1036:1033;c1=1033;I1043:1033;P1043:1033;D1043:1033;O1043:1033;c2=1033;');
    end;

    [Test]
    procedure B_UESRz()
    var
        V1: Report "C1 Plain";
    begin
        Setup(1036, 0, 0);
        V1.Execute('');
        Log.C('c1');
        Log.Set(0, 0, 0);
        Report.Run(Report::"C1 Plain", false);
        Log.C('c2');
        Expect('I1036:1033;P1036:1033;D1036:1033;O1036:1033;c1=1033;I1033:1033;P1033:1033;D1033:1033;O1033:1033;c2=1033;');
    end;

    [Test]
    procedure B_UPURn()
    var
        V1: Report "C1 Plain";
        V2: Report "C1 Plain";
    begin
        Setup(1036, 0, 0);
        V1.Touch();
        Log.C('c1');
        Log.Set(1043, 0, 0);
        V2.Run();
        Log.C('c2');
        Expect('I1036:1033;c1=1033;I1043:1033;P1043:1033;D1043:1033;O1043:1033;c2=1033;');
    end;

    [Test]
    procedure B_LRSRz()
    var
        V1: Report "C1 Plain";
    begin
        Setup(1036, 0, 0);
        V1.Language := 1031;
        V1.Run();
        Log.C('c1');
        Log.Set(0, 0, 0);
        Report.Run(Report::"C1 Plain", false);
        Log.C('c2');
        Expect('I1036:1033;P1031:1033;D1031:1033;O1031:1033;c1=1033;I1033:1033;P1033:1033;D1033:1033;O1033:1033;c2=1033;');
    end;

    [Test]
    procedure T_00()
    var
        V1: Report "C1 Plain";
        V2: Report "C1 Plain";
    begin
        Setup(1036, 0, 0);
        V1.RunModal();
        Log.C('c1');
        Log.Set(0, 0, 0);
        V2.Execute('');
        Log.C('c2');
        Log.Set(0, 0, 0);
        Report.RunModal(Report::"C1 Plain", false);
        Log.C('c3');
        Expect('I1036:1033;P1036:1033;D1036:1033;O1036:1033;c1=1033;I1033:1033;P1033:1033;D1033:1033;O1033:1033;c2=1033;I1033:1033;P1033:1033;D1033:1033;O1033:1033;c3=1033;');
    end;

    local procedure Setup(Init: Integer; Pre: Integer; Ending: Integer)
    begin
        GlobalLanguage(1033);
        Log.Reset();
        Log.Set(Init, Pre, Ending);
    end;

    local procedure Expect(Want: Text)
    begin
        if Log.Get() <> Want then
            Error('got %1', Log.Get());
    end;

    // start, read, start again, read, Clear, read
    local procedure Cell(var R: Report "C1 Plain"; How: Text)
    begin
        Log.C('c0');
        if not Go(R, How) then
            Log.Add('E1=' + GetLastErrorText());
        Log.C('c1');
        Log.Set(0, 0, 0);
        ReadLog(R, '1');
        if not Go(R, How) then
            Log.Add('E2=' + GetLastErrorText());
        Log.C('c2');
        ReadLog(R, '2');
        Clear(R);
        ReadLog(R, '3');
        Log.C('c3');
    end;

    local procedure PagedCell(var R: Report "C1 Paged"; How: Text)
    begin
        Log.C('c0');
        if not GoPaged(R, How) then
            Log.Add('E1=' + GetLastErrorText());
        Log.C('c1');
        Log.Set(0, 0, 0);
        ReadPaged(R, '1');
        if not GoPaged(R, How) then
            Log.Add('E2=' + GetLastErrorText());
        Log.C('c2');
        ReadPaged(R, '2');
        Clear(R);
        ReadPaged(R, '3');
        Log.C('c3');
    end;

    local procedure ReadLog(var R: Report "C1 Plain"; N: Text)
    begin
        if ReadA(R) then
            Log.Add('r' + N + '=' + Format(Seen))
        else
            Log.Add('r' + N + 'ERR ' + GetLastErrorText());
    end;

    local procedure ReadPaged(var R: Report "C1 Paged"; N: Text)
    begin
        if ReadB(R) then
            Log.Add('r' + N + '=' + Format(Seen))
        else
            Log.Add('r' + N + 'ERR ' + GetLastErrorText());
    end;

    [TryFunction]
    local procedure Go(var R: Report "C1 Plain"; How: Text)
    begin
        case How of
            'R':
                R.Run();
            'M':
                R.RunModal();
            'E':
                R.Execute('');
        end;
    end;

    [TryFunction]
    local procedure GoPaged(var R: Report "C1 Paged"; How: Text)
    begin
        case How of
            'R':
                R.Run();
            'M':
                R.RunModal();
            'E':
                R.Execute('');
        end;
    end;

    [TryFunction]
    local procedure ReadA(var R: Report "C1 Plain")
    begin
        Seen := R.Language;
    end;

    [TryFunction]
    local procedure ReadB(var R: Report "C1 Paged")
    begin
        Seen := R.Language;
    end;

    [RequestPageHandler]
    procedure CancelPage(var P: TestRequestPage "C1 Paged")
    begin
        P.Cancel().Invoke();
    end;
}
