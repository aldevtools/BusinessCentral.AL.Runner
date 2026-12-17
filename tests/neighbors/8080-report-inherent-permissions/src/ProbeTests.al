// The cases of corpus PR 2075 (ReportInherentExecute.al, codeunit "LT RI Report Execute"), under the probe's case names. Each
// test sets one permission set, runs the four reports through one entry point and compares the error text, the error code and
// the rows OnPreReport wrote with what BC gave on 27.5, 28.5 and 29.0. The result of a SaveAs that ran is not compared: on 29.0
// it is false for the Company Information read of corpus "LT Y24 Perm Object Reads"/Y24_P17_ReportNoRequestPage, a table this app
// does not have.
codeunit 50812 "RIP Probe Cases"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lower: Codeunit "RIP Lower";
        Row: Record "RIP Row" temporary;
        Log: Record "RIP Log";
        OutS: OutStream;

    [Test]
    procedure Report_NoAssignment_Baseline()
    begin
        Check(Observe('', 1), 'RIP no error No|Dialog|1');
        Check(Observe('', 2), 'RIP no error No|Dialog|1');
        Check(Observe('', 3), 'RIP no error Yes|Dialog|1');
    end;

    [Test]
    procedure Report_Run_ExactSetWithoutExecute()
    begin
        Check(Observe('RIP A', 11), Denied('RIP AN'));
        Check(Observe('RIP A', 21), 'RIP no error No|Dialog|1');
        Check(Observe('RIP A', 31), Denied('RIP AE'));
        Check(Observe('RIP A', 41), 'RIP no error No|Dialog|1');
    end;

    [Test]
    procedure Report_Modal_ExactSetWithoutExecute()
    begin
        Check(Observe('RIP A', 12), Denied('RIP AN'));
        Check(Observe('RIP A', 22), 'RIP no error No|Dialog|1');
        Check(Observe('RIP A', 32), Denied('RIP AE'));
        Check(Observe('RIP A', 42), 'RIP no error No|Dialog|1');
    end;

    [Test]
    procedure Report_Save_ExactSetWithoutExecute()
    begin
        Check(Observe('RIP A', 13), 'RIP no error No|Dialog|0');
        CheckRan(Observe('RIP A', 23));
        Check(Observe('RIP A', 33), 'RIP no error No|Dialog|0');
        CheckRan(Observe('RIP A', 43));
    end;

    [Test]
    procedure Report_Run_ExactSetWithExecute()
    begin
        Check(Observe('RIP C', 11), 'RIP no error No|Dialog|1');
        Check(Observe('RIP C', 21), 'RIP no error No|Dialog|1');
        Check(Observe('RIP C', 31), 'RIP no error No|Dialog|1');
        Check(Observe('RIP C', 41), 'RIP no error No|Dialog|1');
    end;

    [Test]
    procedure Report_Modal_ExactSetWithExecute()
    begin
        Check(Observe('RIP C', 12), 'RIP no error No|Dialog|1');
        Check(Observe('RIP C', 22), 'RIP no error No|Dialog|1');
        Check(Observe('RIP C', 32), 'RIP no error No|Dialog|1');
        Check(Observe('RIP C', 42), 'RIP no error No|Dialog|1');
    end;

    [Test]
    procedure Report_Save_ExactSetWithExecute()
    begin
        CheckRan(Observe('RIP C', 13));
        CheckRan(Observe('RIP C', 23));
        CheckRan(Observe('RIP C', 33));
        CheckRan(Observe('RIP C', 43));
    end;

    local procedure Denied(Name: Text): Text
    begin
        exit(StrSubstNo('Sorry, the current permissions prevented the action. (Report %1 %2 Execute: Neighbors report InherentPermissions)|DB:ExecuteObjDenied|0', ReportId(Name), Name));
    end;

    local procedure ReportId(Name: Text): Integer
    begin
        case Name of
            'RIP AN':
                exit(50820);
            'RIP AE':
                exit(50822);
        end;
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got %1, want %2', Got, Want);
    end;

    // A SaveAs that ran: OnPreReport wrote its row.
    local procedure CheckRan(Got: Text)
    begin
        if not (Got.StartsWith('RIP no error ') and Got.EndsWith('|Dialog|1')) then
            Error('got %1, want a SaveAs that ran', Got);
    end;

    // The set is assigned before the call and cleared after it; the observation is the error text, the code and the rows.
    local procedure Observe(Role: Code[20]; Which: Integer): Text
    var
        Seeded: Record "RIP Row";
        ErrorText: Text;
        ErrorCode: Text;
    begin
        Seeded.DeleteAll();
        Log.DeleteAll();
        Seeded.Id := 1;
        Seeded.Insert();
        Commit();
        Row.Data.CreateOutStream(OutS);
        if Role <> '' then
            Lower.SetExact(Role);
        asserterror Op(Which);
        ErrorText := GetLastErrorText();
        ErrorCode := GetLastErrorCode();
        if Role <> '' then
            Lower.Restore();
        ClearLastError();
        exit(ErrorText + '|' + ErrorCode + '|' + Format(Log.Count()));
    end;

    // Which: tens digit the report (1 none, 2 InherentPermissions, 3 InherentEntitlements, 4 both), unit the entry point (1 Run,
    // 2 RunModal, 3 SaveAs).
    local procedure Op(Which: Integer)
    var
        Result: Boolean;
    begin
        case Which of
            1:
                Report.Run(Report::"RIP AN");
            2:
                Report.RunModal(Report::"RIP AN");
            3:
                Result := Report.SaveAs(Report::"RIP AN", '', ReportFormat::Xml, OutS);
            11:
                Report.Run(Report::"RIP AN");
            12:
                Report.RunModal(Report::"RIP AN");
            13:
                Result := Report.SaveAs(Report::"RIP AN", '', ReportFormat::Xml, OutS);
            21:
                Report.Run(Report::"RIP AP");
            22:
                Report.RunModal(Report::"RIP AP");
            23:
                Result := Report.SaveAs(Report::"RIP AP", '', ReportFormat::Xml, OutS);
            31:
                Report.Run(Report::"RIP AE");
            32:
                Report.RunModal(Report::"RIP AE");
            33:
                Result := Report.SaveAs(Report::"RIP AE", '', ReportFormat::Xml, OutS);
            41:
                Report.Run(Report::"RIP AB");
            42:
                Report.RunModal(Report::"RIP AB");
            43:
                Result := Report.SaveAs(Report::"RIP AB", '', ReportFormat::Xml, OutS);
        end;
        Commit();
        Error('RIP no error %1', Result);
    end;
}

// The variable of the retained cells is a global, made with the codeunit before the set is lowered; main refuses the declaring
// report as a global of any codeunit, so these cells live in a codeunit of their own.
codeunit 50913 "RIP Cells R"
{
    var
        Lower: Codeunit "RIP Lower";
        Held: Report "RIP Self";

    procedure Observe(Role: Code[20]; Which: Integer): Text
    var
        Seeded: Record "RIP Row";
        Log: Record "RIP Log";
        ErrorText: Text;
        ErrorCode: Text;
    begin
        Seeded.DeleteAll();
        Log.DeleteAll();
        Seeded.Id := 1;
        Seeded.Insert();
        Commit();
        Held.Touch();
        Lower.SetExact(Role);
        asserterror Op(Which);
        ErrorText := GetLastErrorText();
        ErrorCode := GetLastErrorCode();
        Lower.Restore();
        ClearLastError();
        exit(ErrorText + '|' + ErrorCode + '|' + Format(Log.Count()));
    end;

    local procedure Op(Which: Integer)
    var
        Fresh: Report "RIP Self";
        Answer: Text;
    begin
        case Which of
            107:
                Answer := Held.ObjectId(false);
            109:
                Held.Run();
        end;
        Error('RIP no error %1', Answer);
    end;
}

codeunit 50851 "RIP Cells X"
{
    var
        Lower: Codeunit "RIP Lower";
        Row: Record "RIP Row" temporary;
        Log: Record "RIP Log";
        OutS: OutStream;

    procedure Observe(Role: Code[20]; Other: Code[20]; Which: Integer): Text
    var
        Seeded: Record "RIP Row";
        ErrorText: Text;
        ErrorCode: Text;
    begin
        Seeded.DeleteAll();
        Log.DeleteAll();
        Seeded.Id := 1;
        Seeded.Insert();
        Commit();
        Row.Data.CreateOutStream(OutS);
        // Role '-': unrestricted, no permission set is lowered.
        if Role <> '-' then
            if Other = '' then
                Lower.SetExact(Role)
            else
                Lower.SetTwo(Role, Other);
        asserterror Op(Which);
        ErrorText := GetLastErrorText();
        ErrorCode := GetLastErrorCode();
        Lower.Restore();
        ClearLastError();
        exit(ErrorText + '|' + ErrorCode + '|' + Format(Log.Count()));
    end;

    local procedure Op(Which: Integer)
    var
        Result: Boolean;
        RunReport: Report "RIP AP";
        ProcVar: Report "RIP Proc";
        Answer: Text;
        BareReport: Report "RIP BX";
        EntVar: Report "RIP EN";
        Fresh: Report "RIP Self";
        Ref: RecordRef;
        ExecuteVar: Report "RIP AP";
        InitLogVar: Report "RIP Init Log X";
        P1Var: Report "RIP P1 X";
        P2Var: Report "RIP P2 X";
        C1Var: Report "RIP C1 X";
        Saver: Codeunit "RIP Saver";
        Pub: Codeunit "RIP Pub";
    begin
        case Which of
            128:
                Result := Report.SaveAs(Report::"RIP R1 X", '', ReportFormat::Xml, OutS);
            131:
                Result := Report.SaveAs(Report::"RIP R4 X", '', ReportFormat::Xml, OutS);
            132:
                begin Ref.Open(Database::"RIP Row"); Ref.Field(1).SetRange(1); Result := Report.SaveAs(Report::"RIP R4 X", '', ReportFormat::Xml, OutS, Ref); end;
            133:
                Report.Run(Report::"RIP P1 X", false);
            134:
                begin P2Var.SetGlobal('G'); P2Var.UseRequestPage(false); P2Var.Run(); end;
            135:
                Report.Run(Report::"RIP P4 X", false);
            136:
                Report.Run(Report::"RIP P5 X", false);
            137:
                Report.Run(Report::"RIP R4 X", false);
            138:
                Result := Report.SaveAs(Report::"RIP R4 X", '', ReportFormat::Pdf, OutS);
            139:
                P1Var.Run();
            140:
                Report.Run(Report::"RIP P2 X", false);
            141:
                Report.Run(Report::"RIP C1 X", false);
            142:
                begin C1Var.SetGuard(false); C1Var.UseRequestPage(false); C1Var.Run(); end;
            143:
                Result := Report.SaveAs(Report::"RIP C2 X", '', ReportFormat::Xml, OutS);
            145:
                Result := Saver.SaveUsed(Report::"RIP C2 X", OutS, Row);
            146:
                Report.SaveAs(Report::"RIP C2 X", '', ReportFormat::Xml, OutS);
            147:
                Result := Report.SaveAs(Report::"RIP Grants Let X", '', ReportFormat::Xml, OutS);
            149:
                Result := Report.SaveAs(Report::"RIP C1 X", '', ReportFormat::Xml, OutS);
            150:
                Report.Run(Report::"RIP C2 X", false);
            152:
                begin Ref.GetTable(Row); Report.SaveAs(Report::"RIP AP", '', ReportFormat::Xml, OutS, Ref); end;
            153:
                Answer := Report.RunRequestPage(Report::"RIP AP", '');
            154:
                Report.Run(Report::"RIP PP D", false, false);
            158:
                Report.RunModal(Report::"RIP P4 X", false);
            160:
                begin P2Var.UseRequestPage(false); P2Var.Run(); end;
            161:
                Report.RunModal(Report::"RIP C1 X", false);
            162:
                Report.Run(Report::"RIP Quit RDLC X", false);
            163:
                Report.Run(Report::"RIP Starter", false);
            164:
                Pub.OnGo();
            165:
                begin P2Var.SetGlobal('G'); P2Var.UseRequestPage(false); P2Var.Run(); P2Var.SetGlobal('H'); P2Var.UseRequestPage(false); P2Var.Run(); end;
            124:
                Report.Run(Report::"RIP Perm X");
            126:
                Report.Run(Report::"RIP Labels X");
            127:
                Report.Run(Report::"RIP Def Layout X");
            122:
                InitLogVar.Run();
            123:
                Report.Run(Report::"RIP Self Helper");
            105:
                Report.Run(Report::"RIP Init Quit B");
            111:
                Fresh.Again();
            115:
                Report.Run(Report::"RIP Col Call");
            116:
                Report.Run(Report::"RIP Log Other X");
            117:
                Report.Run(Report::"RIP Row Other X");
            119:
                begin
                    Ref.GetTable(Row);
                    Report.Execute(Report::"RIP AP", '', Ref);
                end;
            60:
                Answer := Report.RunRequestPage(Report::"RIP AP");
            63:
                Answer := RunReport.ObjectId(false);
            70:
                RunReport.SetTableView(Row);
            71:
                Result := RunReport.UseRequestPage();
            72:
                RunReport.Print('');
            73:
                Answer := RunReport.WordXmlPart(false);
            75:
                Report.Print(Report::"RIP AP", '');
            76:
                Report.Run(Report::"RIP Curr");
            2:
                Report.Run(Report::"RIP AP", false);
            91:
                Report.Run(Report::"RIP AP", true);
            92:
                Report.Execute(Report::"RIP AP", '<?xml version="1.0" standalone="yes"?><ReportParameters name="RIP AP" id="50821"><Options /><DataItems /></ReportParameters>');
            94:
                Result := Report.SaveAs(Report::"RIP AP", '<?xml version="1.0" standalone="yes"?><ReportParameters name="RIP AP" id="50821"><Options /><DataItems /></ReportParameters>', ReportFormat::Pdf, OutS);
            95:
                Answer := Format(RunReport.DefaultLayout());
            3:
                Report.Execute(Report::"RIP AP", '');
            16:
                Report.Run(Report::"RIP PP");
            21:
                Report.Run(Report::"RIP LX");
            30:
                Report.Run(Report::"RIP IX");
            43:
                Report.Run(Report::"RIP AE");
            171:
                begin Ref.GetTable(Row); Report.SaveAs(Report::"RIP S1 X", '', ReportFormat::Xml, OutS, Ref); end;
            172:
                begin Ref.GetTable(Log); Report.SaveAs(Report::"RIP S1 X", '', ReportFormat::Xml, OutS, Ref); end;
            173:
                begin Ref.GetTable(Row); Report.SaveAs(Report::"RIP S1V X", '', ReportFormat::Xml, OutS, Ref); end;
            174:
                Report.SaveAs(Report::"RIP R9 X", '', ReportFormat::Xml, OutS);
            175:
                begin Ref.GetTable(Row); Report.SaveAs(Report::"RIP T1 X", '', ReportFormat::Xml, OutS, Ref); end;
            201:
                Result := Report.SaveAs(Report::"RIP H1 X", '', ReportFormat::Xml, OutS);
            202:
                Result := Report.SaveAs(Report::"RIP H2 X", '', ReportFormat::Xml, OutS);
            203:
                Result := Report.SaveAs(Report::"RIP H3 X", '', ReportFormat::Xml, OutS);
            204:
                Result := Report.SaveAs(Report::"RIP H4 X", '', ReportFormat::Xml, OutS);
            205:
                Result := Report.SaveAs(Report::"RIP H5 X", '', ReportFormat::Xml, OutS);
            206:
                Result := Report.SaveAs(Report::"RIP H6 X", '', ReportFormat::Xml, OutS);
            207:
                Result := Report.SaveAs(Report::"RIP H7 X", '', ReportFormat::Xml, OutS);
            208:
                Result := Report.SaveAs(Report::"RIP H8 X", '', ReportFormat::Xml, OutS);
            209:
                Result := Report.SaveAs(Report::"RIP H9 X", '', ReportFormat::Xml, OutS);
            210:
                Result := Report.SaveAs(Report::"RIP H10 X", '', ReportFormat::Xml, OutS);
            176:
                begin P2Var.SetGlobal('G'); P2Var.UseRequestPage(true); P2Var.Run(); end;
            177:
                begin P2Var.SetGlobal('G'); Result := P2Var.UseRequestPage(); end;

        end;
        Commit();
        Error('RIP no error %1', Result);
    end;
}

codeunit 50898 "RIP NC 39"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run_Entitlements_TwoSets()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('RIP A', 'RIP A2', 43));
    end;
}

codeunit 50806 "RIP NC 42"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // A start form the probe did not measure (Report.Execute with parameters) of a report declaring InherentPermissions = X, under one
    // set that grants Execute: refused, as main refuses every such report.
    [Test]
    procedure Execute_X_SetGrantsExecute()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('RIP C', '', 3));
    end;
}

codeunit 50807 "RIP NC 43"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // RunRequestPage of a report that declares the property: main refuses the report, so does the head, under any set.
    [Test]
    procedure RunRequestPage_Static_X_SetGrantsExecute()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('RIP C', '', 60));
    end;
}

codeunit 50816 "RIP NC 52"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // A use of a declaring report that is no start: main refuses the report (ObjectId) or reads no schema (RdlcLayout); so does the head.
    [Test]
    procedure ObjectId_Variable_X_SetGrantsExecute()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('RIP C', '', 63));
    end;
}

codeunit 50818 "RIP NC 54"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Round 17: SetTableView of a declaring report is refused for the property only in a restricted session, and never for the report that runs.
    [Test]
    procedure SetTableView_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 70));
    end;
}

codeunit 50819 "RIP NC 55"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Round 17: UseRequestPageGetter of a declaring report is refused for the property only in a restricted session, and never for the report that runs.
    [Test]
    procedure UseRequestPageGetter_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 71));
    end;
}

codeunit 50820 "RIP NC 56"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Round 17: PrintVariable of a declaring report is refused for the property only in a restricted session, and never for the report that runs.
    [Test]
    procedure PrintVariable_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 72));
    end;
}

codeunit 50821 "RIP NC 57"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Round 17: WordXmlPartVariable of a declaring report is refused for the property only in a restricted session, and never for the report that runs.
    [Test]
    procedure WordXmlPartVariable_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 73));
    end;
}

codeunit 50823 "RIP NC 59"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Round 17: PrintStatic of a declaring report is refused for the property only in a restricted session, and never for the report that runs.
    [Test]
    procedure PrintStatic_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 75));
    end;
}

codeunit 50824 "RIP NC 60"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Round 17: CurrReportObjectId_Running of a declaring report is refused for the property only in a restricted session, and never for the report that runs.
    [Test]
    procedure CurrReportObjectId_Running()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('RIP C', '', 76));
    end;
}

codeunit 50834 "RIP NC 67"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // An unrestricted session: the twin cells of corpus PR 2136 (a declaring report equals its twin without the property) are served
    // under the assumption; a shape they do not measure keeps main's refusal.
    [Test]
    procedure Execute_X_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 3));
    end;
}

codeunit 50835 "RIP NC 68"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // An unrestricted session: the twin cells of corpus PR 2136 (a declaring report equals its twin without the property) are served
    // under the assumption; a shape they do not measure keeps main's refusal.
    [Test]
    procedure Run_LowerCaseX_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 21));
    end;
}

codeunit 50836 "RIP NC 69"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // An unrestricted session: the twin cells of corpus PR 2136 (a declaring report equals its twin without the property) are served
    // under the assumption; a shape they do not measure keeps main's refusal.
    [Test]
    procedure Run_InitReport_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 30));
    end;
}

codeunit 50837 "RIP NC 70"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // An unrestricted session: the twin cells of corpus PR 2136 (a declaring report equals its twin without the property) are served
    // under the assumption; a shape they do not measure keeps main's refusal.
    [Test]
    procedure Run_ProcessingOnly_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 16));
    end;
}

codeunit 50838 "RIP NC 71"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // An unrestricted session: the argument cells of corpus PR 2136 (:3953-4253) are served under the assumption; a form they do
    // not measure keeps main's refusal.
    [Test]
    procedure Run_IdFalse_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 2));
    end;
}

codeunit 50840 "RIP NC 73"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // An unrestricted session: the argument cells of corpus PR 2136 (:3953-4253) are served under the assumption; a form they do
    // not measure keeps main's refusal.
    [Test]
    procedure Run_IdTrue_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 91));
    end;
}

codeunit 50841 "RIP NC 74"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // An unrestricted session: the argument cells of corpus PR 2136 (:3953-4253) are served under the assumption; a form they do
    // not measure keeps main's refusal.
    [Test]
    procedure Execute_Parameters_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 92));
    end;
}

codeunit 50843 "RIP NC 76"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // An unrestricted session: the argument cells of corpus PR 2136 (:3953-4253) are served under the assumption; a form they do
    // not measure keeps main's refusal.
    [Test]
    procedure SaveAsPdf_Parameters_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 94));
    end;
}

codeunit 50844 "RIP NC 77"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // An unrestricted session: the argument cells of corpus PR 2136 (:3953-4253) are served under the assumption; a form they do
    // not measure keeps main's refusal.
    [Test]
    procedure DefaultLayout_Variable_Unrestricted()
    var
        Cells: Codeunit "RIP Layout Cells";
    begin
        Error(Cells.DefaultLayoutOf());
    end;
}

codeunit 50924 "RIP NC 88"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Round 24: the review of 54a731bfba (docs: PR body, "Round 24").
    [Test]
    procedure OnInitQuit_B_Run_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 105));
    end;
}

codeunit 50926 "RIP NC 90"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Round 24: the review of 54a731bfba (docs: PR body, "Round 24").
    [Test]
    procedure RetainedVariable_ObjectId_Lowered()
    var
        Cells: Codeunit "RIP Cells R";
    begin
        Error(Cells.Observe('RIP A', 107));
    end;
}

codeunit 50928 "RIP NC 92"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Round 24: the review of 54a731bfba (docs: PR body, "Round 24").
    [Test]
    procedure RetainedVariable_Run_Lowered()
    var
        Cells: Codeunit "RIP Cells R";
    begin
        Error(Cells.Observe('RIP A', 109));
    end;
}

codeunit 50930 "RIP NC 94"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Round 24: the review of 54a731bfba (docs: PR body, "Round 24").
    [Test]
    procedure OwnProcedureStart_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 111));
    end;
}

codeunit 50936 "RIP NC 100"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Round 24: the review of 54a731bfba (docs: PR body, "Round 24").
    [Test]
    procedure ColumnCallsCodeunit_Granted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('RIP C', '', 115));
    end;
}

codeunit 50937 "RIP NC 101"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Round 24: the review of 54a731bfba (docs: PR body, "Round 24").
    [Test]
    procedure LogIntoOtherTable_Granted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('RIP C', '', 116));
    end;
}

codeunit 50938 "RIP NC 102"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Round 24: the review of 54a731bfba (docs: PR body, "Round 24").
    [Test]
    procedure DataItemOverOtherTable_Granted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('RIP C', '', 117));
    end;
}

codeunit 50940 "RIP NC 104"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Round 24: the review of 54a731bfba (docs: PR body, "Round 24").
    [Test]
    procedure Execute_RecordRef_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 119));
    end;
}

codeunit 50943 "RIP NC 107"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Round 25: a variable start is admitted before its OnInitReport, with the Run cell's gate and mark.
    [Test]
    procedure VariableRun_InitLog_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 122));
    end;
}

codeunit 50944 "RIP NC 108"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Round 25: the report's own trigger starts the report through a helper codeunit.
    [Test]
    procedure OwnTriggerStartThroughHelper_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 123));
    end;
}

codeunit 50947 "RIP NC 109"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Round 25: a report feature no cell of corpus PR 2136 measured is main's refusal.
    [Test]
    procedure ReportPermissions_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 124));
    end;
}

codeunit 50949 "RIP NC 111"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Round 25: a report feature no cell of corpus PR 2136 measured is main's refusal.
    [Test]
    procedure Labels_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 126));
    end;
}

codeunit 50950 "RIP NC 112"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Round 25: a report feature no cell of corpus PR 2136 measured is main's refusal.
    [Test]
    procedure DefaultLayoutProperty_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 127));
    end;
}

codeunit 50951 "RIP NC 113"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Round 26: a start of a feature cell of corpus PR 2136 (ReportInherentTwins.al:9172-11030).
    [Test]
    procedure R1_SaveXml_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 128));
    end;
}

codeunit 50954 "RIP NC 116"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Round 26: a start of a feature cell of corpus PR 2136 (ReportInherentTwins.al:9172-11030).
    [Test]
    procedure R4_SaveXml_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 131));
    end;
}

codeunit 50955 "RIP NC 117"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Round 26: a start of a feature cell of corpus PR 2136 (ReportInherentTwins.al:9172-11030).
    [Test]
    procedure R4_SaveXmlRecordRef_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 132));
    end;
}

codeunit 50956 "RIP NC 118"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Round 26: a start of a feature cell of corpus PR 2136 (ReportInherentTwins.al:9172-11030).
    [Test]
    procedure P1_RunIdFalse_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 133));
    end;
}

codeunit 50957 "RIP NC 119"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Round 26: a start of a feature cell of corpus PR 2136 (ReportInherentTwins.al:9172-11030).
    [Test]
    procedure P2_VariableProcedureThenRun_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 134));
    end;
}

codeunit 50958 "RIP NC 120"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Round 26: a start of a feature cell of corpus PR 2136 (ReportInherentTwins.al:9172-11030).
    [Test]
    procedure P4_RunIdFalse_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 135));
    end;
}

codeunit 50959 "RIP NC 121"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Round 26: a start of a feature cell of corpus PR 2136 (ReportInherentTwins.al:9172-11030).
    [Test]
    procedure P5_RunIdFalse_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 136));
    end;
}

codeunit 50960 "RIP NC 122"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Round 26: a start no cell of that feature made: main refusal.
    [Test]
    procedure R4_RunStatic_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 137));
    end;
}

codeunit 50961 "RIP NC 123"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Round 26: a start no cell of that feature made: main refusal.
    [Test]
    procedure R4_SavePdf_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 138));
    end;
}

codeunit 50962 "RIP NC 124"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Round 26: a start no cell of that feature made: main refusal.
    [Test]
    procedure P1_VariableRun_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 139));
    end;
}

codeunit 50963 "RIP NC 125"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Round 26: a start no cell of that feature made: main refusal.
    [Test]
    procedure P2_StaticRun_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 140));
    end;
}

codeunit 50964 "RIP NC 126"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Round 27: a whole report and start of corpus PR 2136 round 7 (C1_RunIdFalse :12359).
    [Test]
    procedure C1_RunIdFalse_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 141));
    end;
}

codeunit 50965 "RIP NC 127"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Round 27: a whole report and start of corpus PR 2136 round 7 (C1_Var_ConfirmYes :12392 (the Confirm of the cell is not part of this shape)).
    [Test]
    procedure C1_VariableSetterThenRun_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 142));
    end;
}

codeunit 50966 "RIP NC 128"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Round 27: a whole report and start of corpus PR 2136 round 7 (C2_SaveAs_XmlNoRef :12457).
    [Test]
    procedure C2_SaveXml_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 143));
    end;
}

codeunit 50968 "RIP NC 130"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Round 27: a whole report and start of corpus PR 2136 round 7 (S1_Plain_ResultUsed :12607).
    [Test]
    procedure S1_UsedHelperRecordRef_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 145));
    end;
}

codeunit 50969 "RIP NC 131"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Round 27: a start or fact no cell of round 7 made: main refusal.
    [Test]
    procedure S1_DroppedNoRecordRef_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 146));
    end;
}

codeunit 50970 "RIP NC 132"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Round 27: a start or fact no cell of round 7 made: main refusal.
    [Test]
    procedure Grants_OtherLetter_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 147));
    end;
}

codeunit 50972 "RIP NC 134"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Round 27: a start or fact no cell of round 7 made: main refusal.
    [Test]
    procedure C1_SaveXml_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 149));
    end;
}

codeunit 50973 "RIP NC 135"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Round 27: a start or fact no cell of round 7 made: main refusal.
    [Test]
    procedure C2_RunStatic_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 150));
    end;
}

codeunit 50975 "RIP NC 137"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Round 28: a start form no cell of that kind of report ran (ReportInherentTwins.al): main refusal.
    [Test]
    procedure RDLC_SaveXmlRefDropped_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 152));
    end;
}

codeunit 50976 "RIP NC 138"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Round 28: a start form no cell of that kind of report ran (ReportInherentTwins.al): main refusal.
    [Test]
    procedure RDLC_RunRequestPageStaticWithParameters_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 153));
    end;
}

codeunit 50977 "RIP NC 139"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Round 28: a start form no cell of that kind of report ran (ReportInherentTwins.al): main refusal.
    [Test]
    procedure PO_RunIdFalseFalse_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 154));
    end;
}

codeunit 50981 "RIP NC 143"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Round 28: a start form no cell of that kind of report ran (ReportInherentTwins.al): main refusal.
    [Test]
    procedure StaticRun_RunModalIdFalse_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 158));
    end;
}

codeunit 50983 "RIP NC 145"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Round 28: a start form no cell of that kind of report ran (ReportInherentTwins.al): main refusal.
    [Test]
    procedure VariableRun_NoProcedureBefore_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 160));
    end;
}

codeunit 50984 "RIP NC 146"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Round 28: a start form no cell of that kind of report ran (ReportInherentTwins.al): main refusal.
    [Test]
    procedure StaticAndVariableRun_RunModalIdFalse_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 161));
    end;
}

codeunit 50985 "RIP NC 147"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Round 29: CurrReport.Quit anywhere on an RDLC report is no cell: main refusal.
    [Test]
    procedure RDLC_QuitInOnPreReport_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 162));
    end;
}

codeunit 50986 "RIP NC 148"
{
    Subtype = Test;
    TestPermissions = Restrictive;

    // Round 29: the cells ran in a test codeunit with TestPermissions = Disabled: another value keeps main refusal.
    [Test]
    procedure P1_RunIdFalse_TestPermissionsRestrictive()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 133));
    end;
}

codeunit 50987 "RIP NC 149"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Round 29: a start with an event subscriber on the call stack: main refusal.
    [Test]
    procedure StartBelowSubscriber_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 164));
    end;
}

codeunit 50988 "RIP NC 150"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Round 29: a start by the code of another report: main refusal.
    [Test]
    procedure StartByTheCodeOfAnotherReport_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 163));
    end;
}

codeunit 50989 "RIP NC 151"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Round 29: a second start of the same variable is no cell: main refusal.
    [Test]
    procedure VariableRun_SecondStart_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 165));
    end;
}

codeunit 50993 "RIP NC 152"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // A routine that holds a variable of a declaring report: main refuses it at lowering ("report property inherentpermissions is not supported yet"), and so does head.
    [Test]
    procedure RdlcLayout_Variable_Unrestricted()
    var
        Cells: Codeunit "RIP Layout Cells";
    begin
        Error(Cells.RdlcLayoutOf());
    end;
}

codeunit 50994 "RIP NC 153"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // A routine that holds a variable of a declaring report: main refuses it at lowering ("report property inherentpermissions is not supported yet"), and so does head.
    [Test]
    procedure WordLayout_Variable_Unrestricted()
    var
        Cells: Codeunit "RIP Layout Cells";
    begin
        Error(Cells.WordLayoutOf());
    end;
}

codeunit 50995 "RIP NC 154"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // A routine that holds a variable of a declaring report: main refuses it at lowering ("report property inherentpermissions is not supported yet"), and so does head.
    [Test]
    procedure ExcelLayout_Variable_Unrestricted()
    var
        Cells: Codeunit "RIP Layout Cells";
    begin
        Error(Cells.ExcelLayoutOf());
    end;
}

codeunit 50996 "RIP NC 155"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // A routine that holds a variable of a declaring report: main refuses it at lowering ("report property inherentpermissions is not supported yet"), and so does head.
    [Test]
    procedure Language_Variable_Unrestricted()
    var
        Cells: Codeunit "RIP Layout Cells";
    begin
        Error(Cells.LanguageOf());
    end;
}

codeunit 50997 "RIP NC 156"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // A routine that holds a variable of a declaring report: main refuses it at lowering ("report property inherentpermissions is not supported yet"), and so does head.
    [Test]
    procedure FormatRegion_Variable_Unrestricted()
    var
        Cells: Codeunit "RIP Layout Cells";
    begin
        Error(Cells.FormatRegionOf());
    end;
}

codeunit 50998 "RIP NC 157"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // the report of S1 (no trigger, one item, plain field columns) with the result dropped and a RecordRef of its table: measured (corpus PR 2136, S1_Plain_ResultDropped :12577).
    [Test]
    procedure S1_DroppedRecordRefOfItemTable_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 171));
    end;
}

codeunit 50999 "RIP NC 158"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // the same with a RecordRef of a table no data item reads: no cell ran it, main refusal.
    [Test]
    procedure S1_DroppedRecordRefOfOtherTable_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 172));
    end;
}

codeunit 51000 "RIP NC 159"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // the same report with a column over a variable: served like the used form (corpus PR 2136, C2 :13344-:13434).
    [Test]
    procedure S1Variable_DroppedRecordRef_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 173));
    end;
}

codeunit 51010 "RIP NC 160"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // A builtin on a variable of a declaring report: main refuses the routine at lowering, head refuses the builtin with main's reason.
    [Test]
    procedure Break_Variable_Unrestricted()
    var
        Cells: Codeunit "RIP Layout Cells";
    begin
        Error(Cells.BreakOf());
    end;
}

codeunit 51011 "RIP NC 161"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // A builtin on a variable of a declaring report: main refuses the routine at lowering, head refuses the builtin with main's reason.
    [Test]
    procedure Skip_Variable_Unrestricted()
    var
        Cells: Codeunit "RIP Layout Cells";
    begin
        Error(Cells.SkipOf());
    end;
}

codeunit 51012 "RIP NC 162"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // A builtin on a variable of a declaring report: main refuses the routine at lowering, head refuses the builtin with main's reason.
    [Test]
    procedure Quit_Variable_Unrestricted()
    var
        Cells: Codeunit "RIP Layout Cells";
    begin
        Error(Cells.QuitOf());
    end;
}

codeunit 51013 "RIP NC 163"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // A builtin on a variable of a declaring report: main refuses the routine at lowering, head refuses the builtin with main's reason.
    [Test]
    procedure PageNo_Variable_Unrestricted()
    var
        Cells: Codeunit "RIP Layout Cells";
    begin
        Error(Cells.PageNoOf());
    end;
}

codeunit 51014 "RIP NC 164"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // A builtin on a variable of a declaring report: main refuses the routine at lowering, head refuses the builtin with main's reason.
    [Test]
    procedure NewPage_Variable_Unrestricted()
    var
        Cells: Codeunit "RIP Layout Cells";
    begin
        Error(Cells.NewPageOf());
    end;
}

codeunit 51015 "RIP NC 165"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // A builtin on a variable of a declaring report: main refuses the routine at lowering, head refuses the builtin with main's reason.
    [Test]
    procedure ShowOutput_Variable_Unrestricted()
    var
        Cells: Codeunit "RIP Layout Cells";
    begin
        Error(Cells.ShowOutputOf());
    end;
}

codeunit 51016 "RIP NC 166"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // A builtin on a variable of a declaring report: main refuses the routine at lowering, head refuses the builtin with main's reason.
    [Test]
    procedure CreateTotals_Variable_Unrestricted()
    var
        Cells: Codeunit "RIP Layout Cells";
    begin
        Error(Cells.CreateTotalsOf());
    end;
}

codeunit 51017 "RIP NC 167"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // A builtin on a variable of a declaring report: main refuses the routine at lowering, head refuses the builtin with main's reason.
    [Test]
    procedure TotalsCausedBy_Variable_Unrestricted()
    var
        Cells: Codeunit "RIP Layout Cells";
    begin
        Error(Cells.TotalsCausedByOf());
    end;
}

codeunit 51018 "RIP NC 168"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // A builtin on a variable of a declaring report: main refuses the routine at lowering, head refuses the builtin with main's reason.
    [Test]
    procedure PrintOnlyIfDetail_Variable_Unrestricted()
    var
        Cells: Codeunit "RIP Layout Cells";
    begin
        Error(Cells.PrintOnlyIfDetailOf());
    end;
}

codeunit 51019 "RIP NC 169"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // A builtin on a variable of a declaring report: main refuses the routine at lowering, head refuses the builtin with main's reason.
    [Test]
    procedure IsReadOnly_Variable_Unrestricted()
    var
        Cells: Codeunit "RIP Layout Cells";
    begin
        Error(Cells.IsReadOnlyOf());
    end;
}

codeunit 51020 "RIP NC 170"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // A builtin on a variable of a declaring report: main refuses the routine at lowering, head refuses the builtin with main's reason.
    [Test]
    procedure Preview_Variable_Unrestricted()
    var
        Cells: Codeunit "RIP Layout Cells";
    begin
        Error(Cells.PreviewOf());
    end;
}

codeunit 51021 "RIP NC 171"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // A builtin on a variable of a declaring report: main refuses the routine at lowering, head refuses the builtin with main's reason.
    [Test]
    procedure PaperSource_Variable_Unrestricted()
    var
        Cells: Codeunit "RIP Layout Cells";
    begin
        Error(Cells.PaperSourceOf());
    end;
}

codeunit 51030 "RIP NC 172"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // A report with OnPreReport, SaveAs to Xml without a RecordRef and the result dropped: measured (corpus PR 2136, R9 :13871).
    [Test]
    procedure R9_DroppedNoRecordRef_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 174));
    end;
}

codeunit 51031 "RIP NC 173"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // R8 ran a temporary item over another table (corpus PR 2136, R8 :13644); over the table of the first item no cell ran it.
    [Test]
    procedure TemporaryItemOverTheSameTable_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 175));
    end;
}

codeunit 51032 "RIP NC 174"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // UseRequestPage(true) on a variable: only UseRequestPage(false) after a procedure is served (P2 :10801).
    [Test]
    procedure UseRequestPageTrue_Variable_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 176));
    end;
}

codeunit 51033 "RIP NC 175"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // The getter form UseRequestPage() on a variable: no cell ran it.
    [Test]
    procedure UseRequestPageGetter_Variable_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 177));
    end;
}

codeunit 51041 "RIP NC 176"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // The item structure of cell 1 of the probe round ordered with the review of round 14 (no cell measured it yet): refused.
    [Test]
    procedure Structure1_SaveAs_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 201));
    end;
}

codeunit 51042 "RIP NC 177"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // The item structure of cell 2 of the probe round ordered with the review of round 14 (no cell measured it yet): refused.
    [Test]
    procedure Structure2_SaveAs_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 202));
    end;
}

codeunit 51043 "RIP NC 178"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // The item structure of cell 3 of the probe round ordered with the review of round 14 (no cell measured it yet): refused.
    [Test]
    procedure Structure3_SaveAs_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 203));
    end;
}

codeunit 51044 "RIP NC 179"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // The item structure of cell 4 of the probe round ordered with the review of round 14 (no cell measured it yet): refused.
    [Test]
    procedure Structure4_SaveAs_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 204));
    end;
}

codeunit 51045 "RIP NC 180"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // The item structure of cell 5 of the probe round ordered with the review of round 14 (no cell measured it yet): refused.
    [Test]
    procedure Structure5_SaveAs_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 205));
    end;
}

codeunit 51046 "RIP NC 181"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // The item structure of cell 6 of the probe round ordered with the review of round 14 (no cell measured it yet): refused.
    [Test]
    procedure Structure6_SaveAs_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 206));
    end;
}

codeunit 51047 "RIP NC 182"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // The item structure of cell 7 of the probe round ordered with the review of round 14 (no cell measured it yet): refused.
    [Test]
    procedure Structure7_SaveAs_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 207));
    end;
}

codeunit 51048 "RIP NC 183"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // The item structure of cell 8 of the probe round ordered with the review of round 14 (no cell measured it yet): refused.
    [Test]
    procedure Structure8_SaveAs_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 208));
    end;
}

codeunit 51049 "RIP NC 184"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // The item structure of cell 9 of the probe round ordered with the review of round 14 (no cell measured it yet): refused.
    [Test]
    procedure Structure9_SaveAs_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 209));
    end;
}

codeunit 51050 "RIP NC 185"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // The item structure of cell 10 of the probe round ordered with the review of round 14 (no cell measured it yet): refused.
    [Test]
    procedure Structure10_SaveAs_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 210));
    end;
}

// Each form in a routine of its own: a routine with a declaring report variable and nothing else.
codeunit 51001 "RIP Layout Cells"
{
    procedure DefaultLayoutOf(): Text
    var
        V: Report "RIP AP";
    begin
        exit(Format(V.DefaultLayout()));
    end;

    procedure RdlcLayoutOf(): Text
    var
        V: Report "RIP AP";
        Ins: InStream;
    begin
        V.RdlcLayout(Ins);
        exit('read');
    end;

    procedure WordLayoutOf(): Text
    var
        V: Report "RIP AP";
        Ins: InStream;
    begin
        V.WordLayout(Ins);
        exit('read');
    end;

    procedure ExcelLayoutOf(): Text
    var
        V: Report "RIP AP";
        Ins: InStream;
    begin
        V.ExcelLayout(Ins);
        exit('read');
    end;

    procedure LanguageOf(): Text
    var
        V: Report "RIP AP";
    begin
        V.Language(1031);
        exit(Format(V.Language()));
    end;

    procedure FormatRegionOf(): Text
    var
        V: Report "RIP AP";
    begin
        V.FormatRegion('de-DE');
        exit(V.FormatRegion());
    end;

    procedure BreakOf(): Text
    var
        V: Report "RIP AP";
        Ans: Text;
    begin
        V.Break();
        exit(Ans);
    end;

    procedure SkipOf(): Text
    var
        V: Report "RIP AP";
        Ans: Text;
    begin
        V.Skip();
        exit(Ans);
    end;

    procedure QuitOf(): Text
    var
        V: Report "RIP AP";
        Ans: Text;
    begin
        V.Quit();
        exit(Ans);
    end;

    procedure PageNoOf(): Text
    var
        V: Report "RIP AP";
        Ans: Text;
    begin
        Ans := Format(V.PageNo());
        exit(Ans);
    end;

    procedure NewPageOf(): Text
    var
        V: Report "RIP AP";
        Ans: Text;
    begin
        V.NewPage();
        exit(Ans);
    end;

    procedure ShowOutputOf(): Text
    var
        V: Report "RIP AP";
        Ans: Text;
    begin
        Ans := Format(V.ShowOutput());
        exit(Ans);
    end;

    procedure CreateTotalsOf(): Text
    var
        V: Report "RIP AP";
        Ans: Text;
    begin
        V.CreateTotals(1);
        exit(Ans);
    end;

    procedure TotalsCausedByOf(): Text
    var
        V: Report "RIP AP";
        Ans: Text;
    begin
        Ans := Format(V.TotalsCausedBy());
        exit(Ans);
    end;

    procedure PrintOnlyIfDetailOf(): Text
    var
        V: Report "RIP AP";
        Ans: Text;
    begin
        Ans := Format(V.PrintOnlyIfDetail());
        exit(Ans);
    end;

    procedure IsReadOnlyOf(): Text
    var
        V: Report "RIP AP";
        Ans: Text;
    begin
        Ans := Format(V.IsReadOnly());
        exit(Ans);
    end;

    procedure PreviewOf(): Text
    var
        V: Report "RIP AP";
        Ans: Text;
    begin
        Ans := Format(V.Preview());
        exit(Ans);
    end;

    procedure PaperSourceOf(): Text
    var
        V: Report "RIP AP";
        Ans: Text;
    begin
        Ans := Format(V.PaperSource(1));
        exit(Ans);
    end;
}
