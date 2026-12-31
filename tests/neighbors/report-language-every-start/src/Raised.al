// What a report variable holds after its report raised (assumption report-run-modal-raised, corpus PR 3103
// "Test Report RunModal Raised"). Each test ends with Error('R|<log>') so both binaries show what they read.
codeunit 50142 "NR Log"
{
    SingleInstance = true;

    var
        Entries: Text;
        Ending: Integer;
        Inits: Integer;

    procedure Reset(NewEnding: Integer)
    begin
        Entries := '';
        Ending := NewEnding;
        Inits := 0;
    end;

    // 1 OnPreReport, 2 data item, 3 OnPostReport, 4 OnInitReport, 5 CurrReport.Quit, 6 request page handler.
    procedure At(Place: Integer)
    begin
        if Ending = Place then
            Error('E%1', Place);
    end;

    procedure GetEnding(): Integer
    begin
        exit(Ending);
    end;

    procedure Off()
    begin
        Ending := 0;
    end;

    procedure NextInit(): Integer
    begin
        Inits += 1;
        exit(Inits);
    end;

    procedure Add(Part: Text)
    begin
        Entries += Part + ';';
    end;

    procedure Get(): Text
    begin
        exit(Entries);
    end;
}

report 50140 "NR Report"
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
                Log.At(2);
            end;
        }
    }

    trigger OnInitReport()
    begin
        ByInit := Log.NextInit();
        Log.Add('I' + Format(ByInit));
        Log.At(4);
    end;

    trigger OnPreReport()
    begin
        Log.Add('P(' + State() + ')');
        Log.At(1);
        if Log.GetEnding() = 5 then
            CurrReport.Quit();
    end;

    trigger OnPostReport()
    begin
        Log.At(3);
    end;

    var
        Log: Codeunit "NR Log";
        ByInit: Integer;
        ByProc: Integer;

    procedure SetProc(N: Integer)
    begin
        ByProc := N;
    end;

    procedure State(): Text
    begin
        exit('proc=' + Format(ByProc) + ' init=' + Format(ByInit) + ' lang=' + Format(CurrReport.Language));
    end;

    procedure Bare()
    begin
        asserterror RunModal();
    end;
}

codeunit 50143 "NR Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NR Log";

    local procedure Prepare(var Rpt: Report "NR Report")
    begin
        Rpt.Language := 1031;
        Rpt.UseRequestPage(false);
        Rpt.SetProc(5);
    end;

    local procedure After(var Rpt: Report "NR Report"; Step: Text)
    begin
        Log.Off();
        Log.Add(Step + ' e=' + GetLastErrorText() + ' ' + Rpt.State() + ' read=' + Format(Rpt.Language));
    end;

    local procedure Raise(Ending: Integer)
    var
        Rpt: Report "NR Report";
    begin
        Log.Reset(Ending);
        Prepare(Rpt);
        asserterror Rpt.RunModal();
        After(Rpt, '|');
        Error('R|%1', Log.Get());
    end;

    [Test]
    procedure RunModal_NormalEnd()
    var
        Rpt: Report "NR Report";
    begin
        Log.Reset(0);
        Prepare(Rpt);
        Rpt.RunModal();
        After(Rpt, '|');
        Error('R|%1', Log.Get());
    end;

    [Test]
    procedure RunModal_Quit()
    var
        Rpt: Report "NR Report";
    begin
        Log.Reset(5);
        Prepare(Rpt);
        Rpt.RunModal();
        After(Rpt, '|');
        Error('R|%1', Log.Get());
    end;

    [Test]
    procedure RunModal_ErrorInPreReport()
    begin
        Raise(1);
    end;

    [Test]
    procedure RunModal_ErrorInDataItem()
    begin
        Raise(2);
    end;

    [Test]
    procedure RunModal_ErrorInPostReport()
    begin
        Raise(3);
    end;

    [Test]
    procedure RunModal_FirstUse_ErrorInInitReport()
    var
        Rpt: Report "NR Report";
    begin
        Log.Reset(4);
        asserterror Rpt.RunModal();
        After(Rpt, '|');
        Error('R|%1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('Page')]
    procedure RunModal_ErrorInHandler()
    var
        Rpt: Report "NR Report";
    begin
        Log.Reset(6);
        Rpt.SetProc(5);
        asserterror Rpt.RunModal();
        After(Rpt, '|');
        Error('R|%1', Log.Get());
    end;

    [Test]
    procedure Run_ErrorInPreReport()
    var
        Rpt: Report "NR Report";
    begin
        Log.Reset(1);
        Prepare(Rpt);
        asserterror Rpt.Run();
        After(Rpt, '|');
        Error('R|%1', Log.Get());
    end;

    [Test]
    procedure Execute_ErrorInPreReport()
    var
        Rpt: Report "NR Report";
    begin
        Log.Reset(1);
        Prepare(Rpt);
        asserterror Rpt.Execute('');
        After(Rpt, '|');
        Error('R|%1', Log.Get());
    end;

    local procedure ByValueRunModal(Rpt: Report "NR Report")
    begin
        asserterror Rpt.RunModal();
    end;

    [Test]
    procedure RunModal_ByValueParameter()
    var
        Rpt: Report "NR Report";
    begin
        Log.Reset(1);
        Prepare(Rpt);
        ByValueRunModal(Rpt);
        After(Rpt, '|');
        Error('R|%1', Log.Get());
    end;

    local procedure ByValueRun(Rpt: Report "NR Report")
    begin
        asserterror Rpt.Run();
    end;

    [Test]
    procedure Run_ByValueParameter()
    var
        Rpt: Report "NR Report";
    begin
        Log.Reset(1);
        Prepare(Rpt);
        ByValueRun(Rpt);
        After(Rpt, '|');
        Rpt.RunModal();
        Log.Add('again ran');
        Error('R|%1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('Page')]
    procedure RunModal_AssignedVariable()
    var
        Rpt: Report "NR Report";
        Other: Report "NR Report";
    begin
        Log.Reset(1);
        Prepare(Rpt);
        Other := Rpt;
        asserterror Rpt.RunModal();
        After(Rpt, '|ran');
        After(Other, 'other');
        Rpt.RunModal();
        Log.Add('again ran');
        Error('R|%1', Log.Get());
    end;

    [Test]
    procedure RunModal_ArrayElement()
    var
        Rpts: array[2] of Report "NR Report";
    begin
        Log.Reset(1);
        Prepare(Rpts[1]);
        Prepare(Rpts[2]);
        asserterror Rpts[1].RunModal();
        After(Rpts[1], '|one');
        After(Rpts[2], 'two');
        Error('R|%1', Log.Get());
    end;

    [Test]
    procedure BareRunModal_Error()
    var
        Rpt: Report "NR Report";
    begin
        Log.Reset(1);
        Prepare(Rpt);
        Rpt.Bare();
        After(Rpt, '|');
        Rpt.RunModal();
        Log.Add('again ran');
        Error('R|%1', Log.Get());
    end;

    [RequestPageHandler]
    procedure Page(var RequestPage: TestRequestPage "NR Report")
    begin
        Log.At(6);
        RequestPage.OK().Invoke();
    end;
}
