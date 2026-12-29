// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/record/record-calcfields-method
// Scope: in-scope
// A List opened with OpenEdit on a view without rows is filtered to three rows by a header field and then stands on its new,
//   empty line. An action there calculates or assigns a FlowField or a FlowFilter field of Rec, alone or with a stored field.
// Test names: <page>_<action>[_In][_<move>]. In = the filter is ..1, so the view has a row with Batch 0; else it is 1.
//   Next = P.Next() after the action. Twice = the action Nothing after the action: it logs Rec as the next call finds it.
// Actions: Calc = CalcFields of a FlowField, CalcF = of a FlowField that reads a FlowFilter, AsgFlow / AsgFilt = assigns the
//   FlowField / the FlowFilter field, Note / Key = assigns Note / No., Same = assigns Note to itself, Ins = Rec.Insert(true), Find =
//   Rec.FindLast(), UT / UF / SR = CurrPage.Update(true) / Update(false) / SaveRecord().
// Observed: filter, act, next, close = NoCtl/NoteCtl:what ran (R, C, W = OnAfterGetRecord, OnAfterGetCurrRecord, OnNewRecord;
//   A or a = in the action; I, M = OnInsert, OnModify of the table), each with No/Note#Total,Batch Total,Batch Filter of Rec;
//   db = row count;No/Batch/Note of each row.
// Fixtures: ListHeaderFilterNewLineFlowFieldObjects.al. Observed texts: ListHeaderFilterNewLineFlowFieldExpected.al.
// Measured on BC 28.5.
// BC versions: 27-29

codeunit 53067 "NLF FlowField Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NLF FF Log";
        Seen: Text;

    // No row triggers.
    [Test] procedure N_Nothing() var P: TestPage "NLF N"; begin ToN(P, '1'); P.Nothing.Invoke(); EndN(P, 'N_Nothing'); end;
    [Test] procedure N_Calc() var P: TestPage "NLF N"; begin ToN(P, '1'); P.Calc.Invoke(); EndN(P, 'N_Calc'); end;
    [Test] procedure N_CalcF() var P: TestPage "NLF N"; begin ToN(P, '1'); P.CalcF.Invoke(); EndN(P, 'N_CalcF'); end;
    [Test] procedure N_AsgFlow() var P: TestPage "NLF N"; begin ToN(P, '1'); P.AsgFlow.Invoke(); EndN(P, 'N_AsgFlow'); end;
    [Test] procedure N_AsgFilt() var P: TestPage "NLF N"; begin ToN(P, '1'); P.AsgFilt.Invoke(); EndN(P, 'N_AsgFilt'); end;
    [Test] procedure N_CalcNote() var P: TestPage "NLF N"; begin ToN(P, '1'); P.CalcNote.Invoke(); EndN(P, 'N_CalcNote'); end;
    [Test] procedure N_NoteCalc() var P: TestPage "NLF N"; begin ToN(P, '1'); P.NoteCalc.Invoke(); EndN(P, 'N_NoteCalc'); end;
    [Test] procedure N_Same() var P: TestPage "NLF N"; begin ToN(P, '1'); P.Same.Invoke(); EndN(P, 'N_Same'); end;
    [Test] procedure N_CalcUT() var P: TestPage "NLF N"; begin ToN(P, '1'); P.CalcUT.Invoke(); EndN(P, 'N_CalcUT'); end;
    [Test] procedure N_CalcUF() var P: TestPage "NLF N"; begin ToN(P, '1'); P.CalcUF.Invoke(); EndN(P, 'N_CalcUF'); end;
    [Test] procedure N_CalcSR() var P: TestPage "NLF N"; begin ToN(P, '1'); P.CalcSR.Invoke(); EndN(P, 'N_CalcSR'); end;
    [Test] procedure N_InsCalc() var P: TestPage "NLF N"; begin ToN(P, '1'); P.InsCalc.Invoke(); EndN(P, 'N_InsCalc'); end;
    [Test] procedure N_NoteSRCalc() var P: TestPage "NLF N"; begin ToN(P, '1'); P.NoteSRCalc.Invoke(); EndN(P, 'N_NoteSRCalc'); end;
    [Test] procedure N_Calc_In() var P: TestPage "NLF N"; begin ToN(P, '..1'); P.Calc.Invoke(); EndN(P, 'N_Calc_In'); end;
    [Test] procedure N_Calc_Next() var P: TestPage "NLF N"; begin ToN(P, '1'); P.Calc.Invoke(); ShowN(P, 'act'); P.Next(); EndN(P, 'N_Calc_Next'); end;
    [Test] procedure N_Calc_Twice() var P: TestPage "NLF N"; begin ToN(P, '1'); P.Calc.Invoke(); ShowN(P, 'act'); P.Nothing.Invoke(); EndN(P, 'N_Calc_Twice'); end;

    // Empty row triggers.
    [Test] procedure E_Nothing() var P: TestPage "NLF E"; begin ToE(P); P.Nothing.Invoke(); EndE(P, 'E_Nothing'); end;
    [Test] procedure E_Calc() var P: TestPage "NLF E"; begin ToE(P); P.Calc.Invoke(); EndE(P, 'E_Calc'); end;
    [Test] procedure E_CalcF() var P: TestPage "NLF E"; begin ToE(P); P.CalcF.Invoke(); EndE(P, 'E_CalcF'); end;
    [Test] procedure E_AsgFlow() var P: TestPage "NLF E"; begin ToE(P); P.AsgFlow.Invoke(); EndE(P, 'E_AsgFlow'); end;
    [Test] procedure E_AsgFilt() var P: TestPage "NLF E"; begin ToE(P); P.AsgFilt.Invoke(); EndE(P, 'E_AsgFilt'); end;
    [Test] procedure E_CalcNote() var P: TestPage "NLF E"; begin ToE(P); P.CalcNote.Invoke(); EndE(P, 'E_CalcNote'); end;

    // OnAfterGetRecord and OnAfterGetCurrRecord.
    [Test] procedure B_Nothing() var P: TestPage "NLF B"; begin ToB(P, '1'); P.Nothing.Invoke(); EndB(P, 'B_Nothing'); end;
    [Test] procedure B_Calc() var P: TestPage "NLF B"; begin ToB(P, '1'); P.Calc.Invoke(); EndB(P, 'B_Calc'); end;
    [Test] procedure B_CalcF() var P: TestPage "NLF B"; begin ToB(P, '1'); P.CalcF.Invoke(); EndB(P, 'B_CalcF'); end;
    [Test] procedure B_AsgFlow() var P: TestPage "NLF B"; begin ToB(P, '1'); P.AsgFlow.Invoke(); EndB(P, 'B_AsgFlow'); end;
    [Test] procedure B_AsgFilt() var P: TestPage "NLF B"; begin ToB(P, '1'); P.AsgFilt.Invoke(); EndB(P, 'B_AsgFilt'); end;
    [Test] procedure B_CalcNote() var P: TestPage "NLF B"; begin ToB(P, '1'); P.CalcNote.Invoke(); EndB(P, 'B_CalcNote'); end;
    [Test] procedure B_NoteCalc() var P: TestPage "NLF B"; begin ToB(P, '1'); P.NoteCalc.Invoke(); EndB(P, 'B_NoteCalc'); end;
    [Test] procedure B_Same() var P: TestPage "NLF B"; begin ToB(P, '1'); P.Same.Invoke(); EndB(P, 'B_Same'); end;
    [Test] procedure B_CalcUT() var P: TestPage "NLF B"; begin ToB(P, '1'); P.CalcUT.Invoke(); EndB(P, 'B_CalcUT'); end;
    [Test] procedure B_CalcUF() var P: TestPage "NLF B"; begin ToB(P, '1'); P.CalcUF.Invoke(); EndB(P, 'B_CalcUF'); end;
    [Test] procedure B_CalcSR() var P: TestPage "NLF B"; begin ToB(P, '1'); P.CalcSR.Invoke(); EndB(P, 'B_CalcSR'); end;
    [Test] procedure B_InsCalc() var P: TestPage "NLF B"; begin ToB(P, '1'); P.InsCalc.Invoke(); EndB(P, 'B_InsCalc'); end;
    [Test] procedure B_NoteSRCalc() var P: TestPage "NLF B"; begin ToB(P, '1'); P.NoteSRCalc.Invoke(); EndB(P, 'B_NoteSRCalc'); end;
    [Test] procedure B_FindCalc() var P: TestPage "NLF B"; begin ToB(P, '1'); P.FindCalc.Invoke(); EndB(P, 'B_FindCalc'); end;
    [Test] procedure B_KeyCalc() var P: TestPage "NLF B"; begin ToB(P, '1'); P.KeyCalc.Invoke(); EndB(P, 'B_KeyCalc'); end;
    [Test] procedure B_KeyCalcUT() var P: TestPage "NLF B"; begin ToB(P, '1'); P.KeyCalcUT.Invoke(); EndB(P, 'B_KeyCalcUT'); end;
    [Test] procedure B_KeyCalcSR() var P: TestPage "NLF B"; begin ToB(P, '1'); P.KeyCalcSR.Invoke(); EndB(P, 'B_KeyCalcSR'); end;
    [Test] procedure B_Calc_In() var P: TestPage "NLF B"; begin ToB(P, '..1'); P.Calc.Invoke(); EndB(P, 'B_Calc_In'); end;
    [Test] procedure B_NoteCalc_In() var P: TestPage "NLF B"; begin ToB(P, '..1'); P.NoteCalc.Invoke(); EndB(P, 'B_NoteCalc_In'); end;
    [Test] procedure B_Calc_Next() var P: TestPage "NLF B"; begin ToB(P, '1'); P.Calc.Invoke(); ShowB(P, 'act'); P.Next(); EndB(P, 'B_Calc_Next'); end;
    [Test] procedure B_Calc_Twice() var P: TestPage "NLF B"; begin ToB(P, '1'); P.Calc.Invoke(); ShowB(P, 'act'); P.Nothing.Invoke(); EndB(P, 'B_Calc_Twice'); end;

    // Both and OnNewRecord.
    [Test] procedure W_Nothing() var P: TestPage "NLF W"; begin ToW(P, '1'); P.Nothing.Invoke(); EndW(P, 'W_Nothing'); end;
    [Test] procedure W_Calc() var P: TestPage "NLF W"; begin ToW(P, '1'); P.Calc.Invoke(); EndW(P, 'W_Calc'); end;
    [Test] procedure W_CalcF() var P: TestPage "NLF W"; begin ToW(P, '1'); P.CalcF.Invoke(); EndW(P, 'W_CalcF'); end;
    [Test] procedure W_AsgFlow() var P: TestPage "NLF W"; begin ToW(P, '1'); P.AsgFlow.Invoke(); EndW(P, 'W_AsgFlow'); end;
    [Test] procedure W_AsgFilt() var P: TestPage "NLF W"; begin ToW(P, '1'); P.AsgFilt.Invoke(); EndW(P, 'W_AsgFilt'); end;
    [Test] procedure W_CalcNote() var P: TestPage "NLF W"; begin ToW(P, '1'); P.CalcNote.Invoke(); EndW(P, 'W_CalcNote'); end;
    [Test] procedure W_NoteCalc() var P: TestPage "NLF W"; begin ToW(P, '1'); P.NoteCalc.Invoke(); EndW(P, 'W_NoteCalc'); end;
    [Test] procedure W_Same() var P: TestPage "NLF W"; begin ToW(P, '1'); P.Same.Invoke(); EndW(P, 'W_Same'); end;
    [Test] procedure W_CalcUT() var P: TestPage "NLF W"; begin ToW(P, '1'); P.CalcUT.Invoke(); EndW(P, 'W_CalcUT'); end;
    [Test] procedure W_CalcUF() var P: TestPage "NLF W"; begin ToW(P, '1'); P.CalcUF.Invoke(); EndW(P, 'W_CalcUF'); end;
    [Test] procedure W_CalcSR() var P: TestPage "NLF W"; begin ToW(P, '1'); P.CalcSR.Invoke(); EndW(P, 'W_CalcSR'); end;
    [Test] procedure W_KeyCalc() var P: TestPage "NLF W"; begin ToW(P, '1'); P.KeyCalc.Invoke(); EndW(P, 'W_KeyCalc'); end;
    [Test] procedure W_Calc_In() var P: TestPage "NLF W"; begin ToW(P, '..1'); P.Calc.Invoke(); EndW(P, 'W_Calc_In'); end;

    // A control shows the FlowField.
    [Test] procedure S_Nothing() var P: TestPage "NLF S"; begin ToS(P); P.Nothing.Invoke(); EndS(P, 'S_Nothing'); end;
    [Test] procedure S_Calc() var P: TestPage "NLF S"; begin ToS(P); P.Calc.Invoke(); EndS(P, 'S_Calc'); end;
    [Test] procedure S_AsgFlow() var P: TestPage "NLF S"; begin ToS(P); P.AsgFlow.Invoke(); EndS(P, 'S_AsgFlow'); end;
    [Test] procedure S_CalcNote() var P: TestPage "NLF S"; begin ToS(P); P.CalcNote.Invoke(); EndS(P, 'S_CalcNote'); end;

    local procedure Initialize()
    var
        NlfRow: Record "NLF Row";
    begin
        NlfRow.DeleteAll();
        Log.Seed('K001');
        Log.Seed('K002');
        Log.Seed('K003');
        Log.Start();
        Seen := '';
    end;

    local procedure AddStep(Name: Text; Shown: Text)
    begin
        Seen += Name + '=' + Shown + ':' + Log.Take() + '|';
    end;

    local procedure Finish(Name: Text)
    var
        Expected: Codeunit "NLF Expected";
        Wanted: Text;
    begin
        Seen += 'close=' + Log.Take() + '|db=' + Log.Stored();
        Wanted := Expected.Cell(Name);
        if Seen <> Wanted then
            Error('SEEN<%1> WANTED<%2>', Seen, Wanted);
    end;

    local procedure ToN(var P: TestPage "NLF N"; View: Text)
    begin
        Initialize();
        P.OpenEdit();
        P.BatchCtl.SetValue(View);
        ShowN(P, 'filter');
    end;

    local procedure ShowN(var P: TestPage "NLF N"; Name: Text)
    begin
        AddStep(Name, P.NoCtl.Value() + '/' + P.NoteCtl.Value());
    end;

    local procedure EndN(var P: TestPage "NLF N"; Name: Text)
    begin
        ShowN(P, 'last');
        P.Close();
        Finish(Name);
    end;

    local procedure ToE(var P: TestPage "NLF E")
    begin
        Initialize();
        P.OpenEdit();
        P.BatchCtl.SetValue('1');
        AddStep('filter', P.NoCtl.Value() + '/' + P.NoteCtl.Value());
    end;

    local procedure EndE(var P: TestPage "NLF E"; Name: Text)
    begin
        AddStep('last', P.NoCtl.Value() + '/' + P.NoteCtl.Value());
        P.Close();
        Finish(Name);
    end;

    local procedure ToB(var P: TestPage "NLF B"; View: Text)
    begin
        Initialize();
        P.OpenEdit();
        P.BatchCtl.SetValue(View);
        ShowB(P, 'filter');
    end;

    local procedure ShowB(var P: TestPage "NLF B"; Name: Text)
    begin
        AddStep(Name, P.NoCtl.Value() + '/' + P.NoteCtl.Value());
    end;

    local procedure EndB(var P: TestPage "NLF B"; Name: Text)
    begin
        ShowB(P, 'last');
        P.Close();
        Finish(Name);
    end;

    local procedure ToW(var P: TestPage "NLF W"; View: Text)
    begin
        Initialize();
        P.OpenEdit();
        P.BatchCtl.SetValue(View);
        AddStep('filter', P.NoCtl.Value() + '/' + P.NoteCtl.Value());
    end;

    local procedure EndW(var P: TestPage "NLF W"; Name: Text)
    begin
        AddStep('last', P.NoCtl.Value() + '/' + P.NoteCtl.Value());
        P.Close();
        Finish(Name);
    end;

    local procedure ToS(var P: TestPage "NLF S")
    begin
        Initialize();
        P.OpenEdit();
        P.BatchCtl.SetValue('1');
        AddStep('filter', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + '/' + P.TotalCtl.Value());
    end;

    local procedure EndS(var P: TestPage "NLF S"; Name: Text)
    begin
        AddStep('last', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + '/' + P.TotalCtl.Value());
        P.Close();
        Finish(Name);
    end;
}
