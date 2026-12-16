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

// The shapes next to the probe's. "RIP Cells" runs the shapes of reports without the property, "RIP Cells X" those of reports
// with it, so a test of the first kind does not touch a report main refuses. One test codeunit per shape, so a shape the runner
// refuses leaves no lowered session to the next one. Each test fails with what it observed, so a change of the answer shows in
// the table.
codeunit 50850 "RIP Cells"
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
        SaveReport: Report "RIP AN";
    begin
        case Which of
            6:
                Report.Execute(Report::"RIP AN", '');
            7:
                Report.SaveAs(Report::"RIP AN", '', ReportFormat::Xml, OutS);
            8:
                Result := Report.SaveAs(Report::"RIP AN", '', ReportFormat::Xml, OutS);
            9:
                Result := Report.SaveAs(Report::"RIP AN", '', ReportFormat::Xml, OutS);
            10:
                Result := SaveReport.SaveAs('', ReportFormat::Xml, OutS);
            11:
                Result := Report.SaveAs(Report::"RIP PN", '', ReportFormat::Xml, OutS);
            13:
                Result := Report.SaveAs(Report::"RIP AN", '<?xml version="1.0" standalone="yes"?><ReportParameters />', ReportFormat::Xml, OutS);
            14:
                Result := Report.SaveAs(Report::"RIP AN", '', ReportFormat::Html, OutS);
            15:
                Report.Run(Report::"RIP AN");
        end;
        Commit();
        Error('RIP no error %1', Result);
    end;
}

// The static readers, in a codeunit that declares no variable of a declaring report: main answers them, so main and head can be compared
// (every other cell here is refused by main for the locals of its codeunit).
codeunit 50914 "RIP Cells S"
{
    var
        Lower: Codeunit "RIP Lower";
        OutS: OutStream;
        Row: Record "RIP Row" temporary;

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
        Row.Data.CreateOutStream(OutS);
        if Role <> '-' then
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
        Result: Boolean;
        Answer: Text;
    begin
        case Which of
            113:
                Answer := Format(Report.GetSubstituteReportId(Report::"RIP AP"));
            114:
                Result := Report.RdlcLayout(Report::"RIP AP", OutS);
        end;
        Error('RIP no error %1 %2', Answer, Result);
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
            108:
                Answer := Fresh.ObjectId(false);
            109:
                Held.Run();
            110:
                Fresh.Run();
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
            129:
                Result := Report.SaveAs(Report::"RIP R2 X", '', ReportFormat::Xml, OutS);
            130:
                Result := Report.SaveAs(Report::"RIP R3 X", '', ReportFormat::Xml, OutS);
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
            144:
                Saver.SaveDropped(Report::"RIP C2 X", OutS, Row);
            145:
                Result := Saver.SaveUsed(Report::"RIP C2 X", OutS, Row);
            146:
                Report.SaveAs(Report::"RIP C2 X", '', ReportFormat::Xml, OutS);
            147:
                Result := Report.SaveAs(Report::"RIP Grants Let X", '', ReportFormat::Xml, OutS);
            148:
                Result := Report.SaveAs(Report::"RIP Grants Up X", '', ReportFormat::Xml, OutS);
            149:
                Result := Report.SaveAs(Report::"RIP C1 X", '', ReportFormat::Xml, OutS);
            150:
                Report.Run(Report::"RIP C2 X", false);
            151:
                begin Ref.GetTable(Row); Result := Report.SaveAs(Report::"RIP AE", '', ReportFormat::Xml, OutS, Ref); end;
            152:
                begin Ref.GetTable(Row); Report.SaveAs(Report::"RIP AP", '', ReportFormat::Xml, OutS, Ref); end;
            153:
                Answer := Report.RunRequestPage(Report::"RIP AP", '');
            154:
                Report.Run(Report::"RIP PP D", false, false);
            155:
                begin Ref.GetTable(Row); Report.Execute(Report::"RIP PP D", '<?xml version="1.0" standalone="yes"?><ReportParameters name="RIP PP D" id="50911"><Options /><DataItems /></ReportParameters>', Ref); end;
            156:
                Report.Run(Report::"RIP PP", false, false);
            157:
                Report.Run(Report::"RIP PP", false, false, Row);
            158:
                Report.RunModal(Report::"RIP P4 X", false);
            159:
                Report.Run(Report::"RIP P4 X", false, false);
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
            125:
                Report.Run(Report::"RIP Pin Init X", false);
            126:
                Report.Run(Report::"RIP Labels X");
            127:
                Report.Run(Report::"RIP Def Layout X");
            122:
                InitLogVar.Run();
            123:
                Report.Run(Report::"RIP Self Helper");
            101:
                Report.Run(Report::"RIP Init Log X");
            102:
                Report.Execute(Report::"RIP Init Log X", '');
            103:
                Report.Run(Report::"RIP Init Quit E");
            104:
                Report.Execute(Report::"RIP Init Quit E", '');
            105:
                Report.Run(Report::"RIP Init Quit B");
            106:
                Report.Execute(Report::"RIP Init Quit B", '');
            111:
                Fresh.Again();
            112:
                Report.Run(Report::"RIP AP");
            115:
                Report.Run(Report::"RIP Col Call");
            116:
                Report.Run(Report::"RIP Log Other X");
            117:
                Report.Run(Report::"RIP Row Other X");
            118:
                Report.Execute(Report::"RIP AP", 'plain text');
            119:
                begin
                    Ref.GetTable(Row);
                    Report.Execute(Report::"RIP AP", '', Ref);
                end;
            120:
                begin
                    Ref.GetTable(Row);
                    Report.Execute(Report::"RIP AP", '<?xml version="1.0" standalone="yes"?><ReportParameters name="RIP AP" id="50821"><Options /><DataItems /></ReportParameters>', Ref);
                end;
            121:
                ExecuteVar.Execute('plain text');
            60:
                Answer := Report.RunRequestPage(Report::"RIP AP");
            61:
                Answer := RunReport.RunRequestPage();
            62:
                Answer := Report.RunRequestPage(Report::"RIP AE");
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
            74:
                Answer := Report.WordXmlPart(Report::"RIP AP");
            75:
                Report.Print(Report::"RIP AP", '');
            76:
                Report.Run(Report::"RIP Curr");
            82:
                Answer := ProcVar.ObjId();
            83:
                ProcVar.View(Row);
            84:
                Result := ProcVar.UseRp();
            64:
                Result := Report.RdlcLayout(Report::"RIP AP", OutS);
            1:
                Report.Run(Report::"RIP AP");
            2:
                Report.Run(Report::"RIP AP", false);
            90:
                Report.Run(Report::"RIP AP", false, false, Row);
            91:
                Report.Run(Report::"RIP AP", true);
            92:
                Report.Execute(Report::"RIP AP", '<?xml version="1.0" standalone="yes"?><ReportParameters name="RIP AP" id="50821"><Options /><DataItems /></ReportParameters>');
            93:
                RunReport.Execute('');
            94:
                Result := Report.SaveAs(Report::"RIP AP", '<?xml version="1.0" standalone="yes"?><ReportParameters name="RIP AP" id="50821"><Options /><DataItems /></ReportParameters>', ReportFormat::Pdf, OutS);
            95:
                Answer := Format(RunReport.DefaultLayout());
            96:
                Result := Report.SaveAs(Report::"RIP PP", '', ReportFormat::Xml, OutS);
            97:
                Report.Execute(Report::"RIP PP", '');
            98:
                Report.Execute(Report::"RIP PP D", '<?xml version="1.0" standalone="yes"?><ReportParameters name="RIP PP D" id="50911"><Options /><DataItems /></ReportParameters>');
            99:
                Report.RunModal(Report::"RIP PP D", false);
            100:
                Report.Run(Report::"RIP PR D");
            3:
                Report.Execute(Report::"RIP AP", '');
            4:
                begin
                    RunReport.UseRequestPage(false);
                    RunReport.Run();
                end;
            5:
                Report.Run(Report::"RIP AP");
            12:
                Result := Report.SaveAs(Report::"RIP AP", '', ReportFormat::Xml, OutS);
            16:
                Report.Run(Report::"RIP PP");
            21:
                Report.Run(Report::"RIP LX");
            22:
                Report.Run(Report::"RIP RX");
            23:
                Report.Run(Report::"RIP RR");
            24:
                Report.SaveAs(Report::"RIP BX", '', ReportFormat::Xml, OutS);
            25:
                Result := BareReport.SaveAs('', ReportFormat::Xml, OutS);
            26:
                Result := Report.SaveAs(Report::"RIP BX", '', ReportFormat::Html, OutS);
            27:
                Result := Report.SaveAs(Report::"RIP BX", '', ReportFormat::Xml, OutS);
            28:
                Report.Run(Report::"RIP ED");
            29:
                Report.Run(Report::"RIP EB");
            30:
                Report.Run(Report::"RIP IX");
            31:
                Report.RunModal(Report::"RIP IX");
            32:
                Result := Report.SaveAs(Report::"RIP IX", '', ReportFormat::Xml, OutS);
            33:
                Result := Report.SaveAs(Report::"RIP EN", '', ReportFormat::Xml, OutS);
            34:
                Report.SaveAs(Report::"RIP EN", '', ReportFormat::Xml, OutS);
            35:
                Result := EntVar.SaveAs('', ReportFormat::Xml, OutS);
            36:
                Report.Run(Report::"RIP EN");
            37:
                Report.Run(Report::"RIP XL");
            38:
                Report.Run(Report::"RIP XR");
            39:
                Result := Report.SaveAs(Report::"RIP XL", '', ReportFormat::Xml, OutS);
            40:
                Report.Run(Report::"RIP PX");
            41:
                Report.Run(Report::"RIP IT");
            42:
                Report.RunModal(Report::"RIP EN");
            43:
                Report.Run(Report::"RIP AE");
            44:
                Report.RunModal(Report::"RIP AE");
            45:
                Result := Report.SaveAs(Report::"RIP AE", '', ReportFormat::Xml, OutS);
        end;
        Commit();
        Error('RIP no error %1', Result);
    end;
}

codeunit 50860 "RIP NC 01"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run_X_TwoSetsWithoutExecute()
    var
        Cells: Codeunit "RIP Cells X";
        Observed: Text;
    begin
        Observed := Cells.Observe('RIP A', 'RIP A2', 1);
        Error(Observed);
    end;
}

codeunit 50861 "RIP NC 02"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run_X_RequestWindowArgument()
    var
        Cells: Codeunit "RIP Cells X";
        Observed: Text;
    begin
        Observed := Cells.Observe('RIP A', '', 2);
        Error(Observed);
    end;
}

codeunit 50862 "RIP NC 03"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Execute_X_ExactSetWithoutExecute()
    var
        Cells: Codeunit "RIP Cells X";
        Observed: Text;
    begin
        Observed := Cells.Observe('RIP A', '', 3);
        Error(Observed);
    end;
}

codeunit 50863 "RIP NC 04"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run_X_Variable()
    var
        Cells: Codeunit "RIP Cells X";
        Observed: Text;
    begin
        Observed := Cells.Observe('RIP A', '', 4);
        Error(Observed);
    end;
}

codeunit 50864 "RIP NC 05"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run_X_SetWithAllObjects()
    var
        Cells: Codeunit "RIP Cells X";
        Observed: Text;
    begin
        Observed := Cells.Observe('RIP A', 'All Objects', 5);
        Error(Observed);
    end;
}

codeunit 50865 "RIP NC 06"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Execute_Plain_ExactSetWithoutExecute()
    var
        Cells: Codeunit "RIP Cells";
        Observed: Text;
    begin
        Observed := Cells.Observe('RIP A', '', 6);
        Error(Observed);
    end;
}

codeunit 50866 "RIP NC 07"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Save_Plain_ResultDropped()
    var
        Cells: Codeunit "RIP Cells";
        Observed: Text;
    begin
        Observed := Cells.Observe('RIP A', '', 7);
        Error(Observed);
    end;
}

codeunit 50867 "RIP NC 08"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Save_Plain_TwoSetsWithoutExecute()
    var
        Cells: Codeunit "RIP Cells";
        Observed: Text;
    begin
        Observed := Cells.Observe('RIP A', 'RIP A2', 8);
        Error(Observed);
    end;
}

codeunit 50868 "RIP NC 09"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Save_Plain_SetWithAllObjects()
    var
        Cells: Codeunit "RIP Cells";
        Observed: Text;
    begin
        Observed := Cells.Observe('RIP A', 'All Objects', 9);
        Error(Observed);
    end;
}

codeunit 50869 "RIP NC 10"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Save_Plain_ReportVariable()
    var
        Cells: Codeunit "RIP Cells";
        Observed: Text;
    begin
        Observed := Cells.Observe('RIP A', '', 10);
        Error(Observed);
    end;
}

codeunit 50870 "RIP NC 11"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Save_Plain_ProcessingOnly()
    var
        Cells: Codeunit "RIP Cells";
        Observed: Text;
    begin
        Observed := Cells.Observe('RIP A', '', 11);
        Error(Observed);
    end;
}

codeunit 50871 "RIP NC 12"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Save_X_TwoSetsWithoutExecute()
    var
        Cells: Codeunit "RIP Cells X";
        Observed: Text;
    begin
        Observed := Cells.Observe('RIP A', 'RIP A2', 12);
        Error(Observed);
    end;
}

codeunit 50872 "RIP NC 13"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Save_Plain_WithParameters()
    var
        Cells: Codeunit "RIP Cells";
        Observed: Text;
    begin
        Observed := Cells.Observe('RIP A', '', 13);
        Error(Observed);
    end;
}

codeunit 50873 "RIP NC 14"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Save_Plain_Html()
    var
        Cells: Codeunit "RIP Cells";
        Observed: Text;
    begin
        Observed := Cells.Observe('RIP A', '', 14);
        Error(Observed);
    end;
}

codeunit 50874 "RIP NC 15"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run_Plain_ExactSetWithoutExecute()
    var
        Cells: Codeunit "RIP Cells";
        Observed: Text;
    begin
        Observed := Cells.Observe('RIP A', '', 15);
        Error(Observed);
    end;
}

codeunit 50875 "RIP NC 16"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run_ProcessingOnlyX_ExactSetWithoutExecute()
    var
        Cells: Codeunit "RIP Cells X";
        Observed: Text;
    begin
        Observed := Cells.Observe('RIP A', '', 16);
        Error(Observed);
    end;
}

codeunit 50876 "RIP NC 17"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run_LowerCaseX()
    var
        Cells: Codeunit "RIP Cells X";
        Observed: Text;
    begin
        Observed := Cells.Observe('RIP A', '', 21);
        Error(Observed);
    end;
}

codeunit 50877 "RIP NC 18"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run_InherentRX()
    var
        Cells: Codeunit "RIP Cells X";
        Observed: Text;
    begin
        Observed := Cells.Observe('RIP A', '', 22);
        Error(Observed);
    end;
}

codeunit 50878 "RIP NC 19"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run_InherentR()
    var
        Cells: Codeunit "RIP Cells X";
        Observed: Text;
    begin
        Observed := Cells.Observe('RIP A', '', 23);
        Error(Observed);
    end;
}

codeunit 50879 "RIP NC 20"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Save_BareX_ResultDropped()
    var
        Cells: Codeunit "RIP Cells X";
        Observed: Text;
    begin
        Observed := Cells.Observe('RIP A', '', 24);
        Error(Observed);
    end;
}

codeunit 50880 "RIP NC 21"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Save_BareX_ReportVariable()
    var
        Cells: Codeunit "RIP Cells X";
        Observed: Text;
    begin
        Observed := Cells.Observe('RIP A', '', 25);
        Error(Observed);
    end;
}

codeunit 50881 "RIP NC 22"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Save_BareX_Html()
    var
        Cells: Codeunit "RIP Cells X";
        Observed: Text;
    begin
        Observed := Cells.Observe('RIP A', '', 26);
        Error(Observed);
    end;
}

codeunit 50882 "RIP NC 23"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Save_BareX_TwoSets()
    var
        Cells: Codeunit "RIP Cells X";
        Observed: Text;
    begin
        Observed := Cells.Observe('RIP A', 'RIP A2', 27);
        Error(Observed);
    end;
}

codeunit 50883 "RIP NC 24"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run_X_EmptyDataset()
    var
        Cells: Codeunit "RIP Cells X";
        Observed: Text;
    begin
        Observed := Cells.Observe('RIP A', '', 28);
        Error(Observed);
    end;
}

codeunit 50884 "RIP NC 25"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run_X_WithReportExtension()
    var
        Cells: Codeunit "RIP Cells X";
        Observed: Text;
    begin
        Observed := Cells.Observe('RIP A', '', 29);
        Error(Observed);
    end;
}

codeunit 50885 "RIP NC 26"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run_X_InitReport()
    var
        Cells: Codeunit "RIP Cells X";
        Observed: Text;
    begin
        Observed := Cells.Observe('RIP A', '', 30);
        Error(Observed);
    end;
}

codeunit 50886 "RIP NC 27"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure RunModal_X_InitReport()
    var
        Cells: Codeunit "RIP Cells X";
        Observed: Text;
    begin
        Observed := Cells.Observe('RIP A', '', 31);
        Error(Observed);
    end;
}

codeunit 50887 "RIP NC 28"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure SaveAs_X_InitReport()
    var
        Cells: Codeunit "RIP Cells X";
        Observed: Text;
    begin
        Observed := Cells.Observe('RIP A', '', 32);
        Error(Observed);
    end;
}

codeunit 50888 "RIP NC 29"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure SaveAs_Entitlements_NoTrigger()
    var
        Cells: Codeunit "RIP Cells X";
        Observed: Text;
    begin
        Observed := Cells.Observe('RIP A', '', 33);
        Error(Observed);
    end;
}

codeunit 50889 "RIP NC 30"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure SaveAs_Entitlements_NoTrigger_Dropped()
    var
        Cells: Codeunit "RIP Cells X";
        Observed: Text;
    begin
        Observed := Cells.Observe('RIP A', '', 34);
        Error(Observed);
    end;
}

codeunit 50890 "RIP NC 31"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure SaveAs_Entitlements_NoTrigger_Variable()
    var
        Cells: Codeunit "RIP Cells X";
        Observed: Text;
    begin
        Observed := Cells.Observe('RIP A', '', 35);
        Error(Observed);
    end;
}

codeunit 50891 "RIP NC 32"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run_Entitlements_NoTrigger()
    var
        Cells: Codeunit "RIP Cells X";
        Observed: Text;
    begin
        Observed := Cells.Observe('RIP A', '', 36);
        Error(Observed);
    end;
}

codeunit 50892 "RIP NC 33"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run_X_EntitlementsLowerX()
    var
        Cells: Codeunit "RIP Cells X";
        Observed: Text;
    begin
        Observed := Cells.Observe('RIP A', '', 37);
        Error(Observed);
    end;
}

codeunit 50893 "RIP NC 34"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run_X_EntitlementsR()
    var
        Cells: Codeunit "RIP Cells X";
        Observed: Text;
    begin
        Observed := Cells.Observe('RIP A', '', 38);
        Error(Observed);
    end;
}

codeunit 50894 "RIP NC 35"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure SaveAs_X_EntitlementsLowerX()
    var
        Cells: Codeunit "RIP Cells X";
        Observed: Text;
    begin
        Observed := Cells.Observe('RIP A', '', 39);
        Error(Observed);
    end;
}

codeunit 50895 "RIP NC 36"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run_X_OnPostReport()
    var
        Cells: Codeunit "RIP Cells X";
        Observed: Text;
    begin
        Observed := Cells.Observe('RIP A', '', 40);
        Error(Observed);
    end;
}

codeunit 50896 "RIP NC 37"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run_X_DataItemTrigger()
    var
        Cells: Codeunit "RIP Cells X";
        Observed: Text;
    begin
        Observed := Cells.Observe('RIP A', '', 41);
        Error(Observed);
    end;
}

codeunit 50897 "RIP NC 38"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure RunModal_Entitlements_NoTrigger()
    var
        Cells: Codeunit "RIP Cells X";
        Observed: Text;
    begin
        Observed := Cells.Observe('RIP A', '', 42);
        Error(Observed);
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

codeunit 50899 "RIP NC 40"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure RunModal_Entitlements_TwoSets()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('RIP A', 'RIP A2', 44));
    end;
}

codeunit 50900 "RIP NC 41"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure SaveAs_Entitlements_TwoSets()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('RIP A', 'RIP A2', 45));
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

codeunit 50808 "RIP NC 44"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // RunRequestPage of a report that declares the property: main refuses the report, so does the head, under any set.
    [Test]
    procedure RunRequestPage_Static_X_SetWithoutExecute()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('RIP A', '', 60));
    end;
}

codeunit 50809 "RIP NC 45"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // RunRequestPage of a report that declares the property: main refuses the report, so does the head, under any set.
    [Test]
    procedure RunRequestPage_Variable_X_SetGrantsExecute()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('RIP C', '', 61));
    end;
}

codeunit 50813 "RIP NC 49"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // RunRequestPage of a report that declares the property: main refuses the report, so does the head, under any set.
    [Test]
    procedure RunRequestPage_Variable_X_SetWithoutExecute()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('RIP A', '', 61));
    end;
}

codeunit 50814 "RIP NC 50"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // RunRequestPage of a report that declares the property: main refuses the report, so does the head, under any set.
    [Test]
    procedure RunRequestPage_Static_Entitlements_SetGrantsExecute()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('RIP C', '', 62));
    end;
}

codeunit 50815 "RIP NC 51"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // RunRequestPage of a report that declares the property: main refuses the report, so does the head, under any set.
    [Test]
    procedure RunRequestPage_Static_Entitlements_SetWithoutExecute()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('RIP A', '', 62));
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

codeunit 50817 "RIP NC 53"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // A use of a declaring report that is no start: main refuses the report (ObjectId) or reads no schema (RdlcLayout); so does the head.
    [Test]
    procedure RdlcLayout_Static_X_SetGrantsExecute()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('RIP C', '', 64));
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

codeunit 50822 "RIP NC 58"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Round 17: WordXmlPartStatic of a declaring report is refused for the property only in a restricted session, and never for the report that runs.
    [Test]
    procedure WordXmlPartStatic_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 74));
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

codeunit 50825 "RIP NC 61"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // A procedure of a declaring report called on a variable is a use that is no start: main refuses the report, so does the head.
    [Test]
    procedure ProcObjectId_Restricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('RIP C', '', 82));
    end;
}

codeunit 50826 "RIP NC 62"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // A procedure of a declaring report called on a variable is a use that is no start: main refuses the report, so does the head.
    [Test]
    procedure ProcObjectId_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 82));
    end;
}

codeunit 50827 "RIP NC 63"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // A procedure of a declaring report called on a variable is a use that is no start: main refuses the report, so does the head.
    [Test]
    procedure ProcSetTableView_Restricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('RIP C', '', 83));
    end;
}

codeunit 50828 "RIP NC 64"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // A procedure of a declaring report called on a variable is a use that is no start: main refuses the report, so does the head.
    [Test]
    procedure ProcSetTableView_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 83));
    end;
}

codeunit 50829 "RIP NC 65"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // A procedure of a declaring report called on a variable is a use that is no start: main refuses the report, so does the head.
    [Test]
    procedure ProcUseRequestPage_Restricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('RIP C', '', 84));
    end;
}

codeunit 50830 "RIP NC 66"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // A procedure of a declaring report called on a variable is a use that is no start: main refuses the report, so does the head.
    [Test]
    procedure ProcUseRequestPage_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 84));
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

codeunit 50839 "RIP NC 72"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // An unrestricted session: the argument cells of corpus PR 2136 (:3953-4253) are served under the assumption; a form they do
    // not measure keeps main's refusal.
    [Test]
    procedure Run_IdFalseFalseRecord_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 90));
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

codeunit 50842 "RIP NC 75"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // An unrestricted session: the argument cells of corpus PR 2136 (:3953-4253) are served under the assumption; a form they do
    // not measure keeps main's refusal.
    [Test]
    procedure Execute_VariableEmpty_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 93));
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
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 95));
    end;
}

codeunit 50845 "RIP NC 78"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // A ProcessingOnly report, unrestricted: the cells of corpus PR 2136 (:4747-5138) are served; SaveAs, Print and Execute
    // without parameters or of a variable keep main's refusal.
    [Test]
    procedure ProcessingOnly_SaveAs_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 96));
    end;
}

codeunit 50847 "RIP NC 79"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // A ProcessingOnly report, unrestricted: the cells of corpus PR 2136 (:4747-5138) are served; SaveAs, Print and Execute
    // without parameters or of a variable keep main's refusal.
    [Test]
    procedure ProcessingOnly_ExecuteEmpty_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 97));
    end;
}

codeunit 50848 "RIP NC 80"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // A ProcessingOnly report, unrestricted: the cells of corpus PR 2136 (:4747-5138) are served; SaveAs, Print and Execute
    // without parameters or of a variable keep main's refusal.
    [Test]
    procedure ProcessingOnly_ExecuteParameters_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 98));
    end;
}

codeunit 50849 "RIP NC 81"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // A ProcessingOnly report, unrestricted: the cells of corpus PR 2136 (:4747-5138) are served; SaveAs, Print and Execute
    // without parameters or of a variable keep main's refusal.
    [Test]
    procedure ProcessingOnly_RunModalIdFalse_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 99));
    end;
}

codeunit 50901 "RIP NC 82"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // A ProcessingOnly report with a request page, unrestricted: a handler that sets the field and invokes OK is the measured cell
    // (corpus PR 2136, ReportInherentTwins.al:4747).
    [Test]
    [HandlerFunctions('SetAndOk')]
    procedure ProcessingOnly_RequestPageOk_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 100));
    end;

    [RequestPageHandler]
    procedure SetAndOk(var Req: TestRequestPage "RIP PR D")
    begin
        Req.ReqText.SetValue('H');
        Req.OK().Invoke();
    end;
}

codeunit 50902 "RIP NC 83"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // The same report, a handler that only returns: not closed by OK or Cancel, kept as main.
    [Test]
    [HandlerFunctions('Returns')]
    procedure ProcessingOnly_RequestPageHandlerReturns_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 100));
    end;

    [RequestPageHandler]
    procedure Returns(var Req: TestRequestPage "RIP PR D")
    begin
    end;
}

codeunit 50920 "RIP NC 84"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Round 24: the review of 54a731bfba (docs: PR body, "Round 24").
    [Test]
    procedure OnInit_X_Run_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 101));
    end;
}

codeunit 50921 "RIP NC 85"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Round 24: the review of 54a731bfba (docs: PR body, "Round 24").
    [Test]
    procedure OnInit_X_Execute_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 102));
    end;
}

codeunit 50922 "RIP NC 86"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Round 24: the review of 54a731bfba (docs: PR body, "Round 24").
    [Test]
    procedure OnInitQuit_E_Run_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 103));
    end;
}

codeunit 50923 "RIP NC 87"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Round 24: the review of 54a731bfba (docs: PR body, "Round 24").
    [Test]
    procedure OnInitQuit_E_Execute_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 104));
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

codeunit 50925 "RIP NC 89"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Round 24: the review of 54a731bfba (docs: PR body, "Round 24").
    [Test]
    procedure OnInitQuit_B_Execute_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 106));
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

codeunit 50927 "RIP NC 91"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Round 24: the review of 54a731bfba (docs: PR body, "Round 24").
    [Test]
    procedure FreshVariable_ObjectId_Lowered()
    var
        Cells: Codeunit "RIP Cells R";
    begin
        Error(Cells.Observe('RIP A', 108));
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

codeunit 50929 "RIP NC 93"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Round 24: the review of 54a731bfba (docs: PR body, "Round 24").
    [Test]
    procedure FreshVariable_Run_Lowered()
    var
        Cells: Codeunit "RIP Cells R";
    begin
        Error(Cells.Observe('RIP A', 110));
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

codeunit 50931 "RIP NC 95"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Round 24: the review of 54a731bfba (docs: PR body, "Round 24").
    [Test]
    procedure StartFromTestCode_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 112));
    end;
}

codeunit 50932 "RIP NC 96"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Round 24: the review of 54a731bfba (docs: PR body, "Round 24").
    [Test]
    procedure GetSubstituteReportId_Unrestricted()
    var
        Cells: Codeunit "RIP Cells S";
    begin
        Error(Cells.Observe('-', 113));
    end;
}

codeunit 50933 "RIP NC 97"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Round 24: the review of 54a731bfba (docs: PR body, "Round 24").
    [Test]
    procedure GetSubstituteReportId_Lowered()
    var
        Cells: Codeunit "RIP Cells S";
    begin
        Error(Cells.Observe('RIP A', 113));
    end;
}

codeunit 50934 "RIP NC 98"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Round 24: the review of 54a731bfba (docs: PR body, "Round 24").
    [Test]
    procedure RdlcLayoutStatic_Unrestricted()
    var
        Cells: Codeunit "RIP Cells S";
    begin
        Error(Cells.Observe('-', 114));
    end;
}

codeunit 50935 "RIP NC 99"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Round 24: the review of 54a731bfba (docs: PR body, "Round 24").
    [Test]
    procedure RdlcLayoutStatic_Lowered()
    var
        Cells: Codeunit "RIP Cells S";
    begin
        Error(Cells.Observe('RIP A', 114));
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

codeunit 50939 "RIP NC 103"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Round 24: the review of 54a731bfba (docs: PR body, "Round 24").
    [Test]
    procedure Execute_PlainText_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 118));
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

codeunit 50941 "RIP NC 105"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Round 24: the review of 54a731bfba (docs: PR body, "Round 24").
    [Test]
    procedure Execute_XmlAndRecordRef_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 120));
    end;
}

codeunit 50942 "RIP NC 106"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Round 24: the review of 54a731bfba (docs: PR body, "Round 24").
    [Test]
    procedure ExecuteVariable_PlainText_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 121));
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

codeunit 50948 "RIP NC 110"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Round 25: a ProcessingOnly report without a data item and with an OnInitReport has no cell (the Pin cells have an OnPreReport only): main's refusal.
    [Test]
    procedure NoDataItem_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 125));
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

codeunit 50952 "RIP NC 114"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Round 26: a start of a feature cell of corpus PR 2136 (ReportInherentTwins.al:9172-11030).
    [Test]
    procedure R2_SaveXml_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 129));
    end;
}

codeunit 50953 "RIP NC 115"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Round 26: a start of a feature cell of corpus PR 2136 (ReportInherentTwins.al:9172-11030).
    [Test]
    procedure R3_SaveXml_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 130));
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

codeunit 50967 "RIP NC 129"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Round 27: a whole report and start of corpus PR 2136 round 7 (S1_Plain_ResultDropped :12577).
    [Test]
    procedure S1_DroppedHelperRecordRef_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 144));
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

codeunit 50971 "RIP NC 133"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Round 27: a start or fact no cell of round 7 made: main refusal.
    [Test]
    procedure Grants_Uppercase_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 148));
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

codeunit 50974 "RIP NC 136"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Round 28: a start form no cell of that kind of report ran (ReportInherentTwins.al): main refusal.
    [Test]
    procedure RDLC_SaveXmlRef_Entitlements_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 151));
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

codeunit 50978 "RIP NC 140"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Round 28: a start form no cell of that kind of report ran (ReportInherentTwins.al): main refusal.
    [Test]
    procedure PO_ExecuteParamsRecordRef_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 155));
    end;
}

codeunit 50979 "RIP NC 141"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Round 28: a start form no cell of that kind of report ran (ReportInherentTwins.al): main refusal.
    [Test]
    procedure Pin_RunIdFalseFalse_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 156));
    end;
}

codeunit 50980 "RIP NC 142"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Round 28: a start form no cell of that kind of report ran (ReportInherentTwins.al): main refusal.
    [Test]
    procedure Pin_RunIdFalseFalseRecord_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 157));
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

codeunit 50982 "RIP NC 144"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Round 28: a start form no cell of that kind of report ran (ReportInherentTwins.al): main refusal.
    [Test]
    procedure StaticRun_RunIdFalseFalse_Unrestricted()
    var
        Cells: Codeunit "RIP Cells X";
    begin
        Error(Cells.Observe('-', '', 159));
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
