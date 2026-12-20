// Neighbors of the round 4 fix of al-runner PR 11000: a column whose source is a call of a procedure of the report, of a global
// Record variable (a table procedure) or of a global Codeunit variable. The head serves an error only from a raise site that the
// cells measure (a positive mark on the error: the builtin call that raised it, or the operator mark). Every other raise
// keeps main's refusal: TestField and FieldError with an ErrorInfo (collectible or not), Modify of a missing row, FindFirst of an empty
// range, and Error with a local Text variable. Each test raises one kind at one site and saves the report as Xml.
table 64300 "RC4 Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Site; Integer) { }
        field(3; Mode; Integer) { }
        field(4; Name; Text[30]) { }
        field(5; Num; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }

    procedure TblTake(ForSite: Integer; ForMode: Integer): Text
    var
        Info: ErrorInfo;
        Other: Record "RC4 Row";
        Temp: Record "RC4 Row" temporary;
        Msg: Text;
    begin
        if ForSite <> 2 then
            exit('ok');
        case ForMode of
            1, 2:
                begin
                    Info.Message := 'info message';
                    Info.Collectible := ForMode = 1;
                    Rec.TestField(Num, Info);
                end;
            3, 4:
                begin
                    Info.Message := 'info message';
                    Info.Collectible := ForMode = 3;
                    Rec.FieldError(Name, Info);
                end;
            5:
                begin
                    Other.Id := 999;
                    Other.Modify();
                end;
            6:
                begin
                    Other.SetRange(Id, 12345);
                    Other.FindFirst();
                end;
            7:
                begin
                    Msg := 'local text';
                    Error(Msg);
                end;
            8:
                begin
                    Info.Message := 'internal message';
                    Info.ErrorType := ErrorType::Internal;
                    Error(Info);
                end;
            9:
                begin
                    Temp.Id := 5;
                    Temp.Insert();
                    Temp.TestField(Num);
                end;
        end;
        exit('ok');
    end;
}

codeunit 64301 "RC4 Meth"
{
    procedure CuTake(var Row: Record "RC4 Row"; ForSite: Integer; ForMode: Integer): Text
    var
        Info: ErrorInfo;
        Other: Record "RC4 Row";
        Temp: Record "RC4 Row" temporary;
        Msg: Text;
    begin
        if ForSite <> 3 then
            exit('ok');
        case ForMode of
            1, 2:
                begin
                    Info.Message := 'info message';
                    Info.Collectible := ForMode = 1;
                    Row.TestField(Num, Info);
                end;
            3, 4:
                begin
                    Info.Message := 'info message';
                    Info.Collectible := ForMode = 3;
                    Row.FieldError(Name, Info);
                end;
            5:
                begin
                    Other.Id := 999;
                    Other.Modify();
                end;
            6:
                begin
                    Other.SetRange(Id, 12345);
                    Other.FindFirst();
                end;
            7:
                begin
                    Msg := 'local text';
                    Error(Msg);
                end;
            8:
                begin
                    Info.Message := 'internal message';
                    Info.ErrorType := ErrorType::Internal;
                    Error(Info);
                end;
            9:
                begin
                    Temp.Id := 5;
                    Temp.Insert();
                    Temp.TestField(Num);
                end;
        end;
        exit('ok');
    end;
}

report 64302 "RC4 Report"
{
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; "RC4 Row")
        {
            column(Id; Row.Id) { }
            column(Rep; RepTake(Row.Site, Row.Mode)) { }
            column(Tbl; Tbl.TblTake(Row.Site, Row.Mode)) { }
            column(Cu; Meth.CuTake(Row, Row.Site, Row.Mode)) { }
        }
    }

    var
        Tbl: Record "RC4 Row";
        Meth: Codeunit "RC4 Meth";

    procedure RepTake(ForSite: Integer; ForMode: Integer): Text
    var
        Info: ErrorInfo;
        Other: Record "RC4 Row";
        Temp: Record "RC4 Row" temporary;
        Msg: Text;
    begin
        if ForSite <> 1 then
            exit('ok');
        case ForMode of
            1, 2:
                begin
                    Info.Message := 'info message';
                    Info.Collectible := ForMode = 1;
                    Row.TestField(Num, Info);
                end;
            3, 4:
                begin
                    Info.Message := 'info message';
                    Info.Collectible := ForMode = 3;
                    Row.FieldError(Name, Info);
                end;
            5:
                begin
                    Other.Id := 999;
                    Other.Modify();
                end;
            6:
                begin
                    Other.SetRange(Id, 12345);
                    Other.FindFirst();
                end;
            7:
                begin
                    Msg := 'local text';
                    Error(Msg);
                end;
            8:
                begin
                    Info.Message := 'internal message';
                    Info.ErrorType := ErrorType::Internal;
                    Error(Info);
                end;
            9:
                begin
                    Temp.Id := 5;
                    Temp.Insert();
                    Temp.TestField(Num);
                end;
        end;
        exit('ok');
    end;
}

codeunit 64303 "RC4 Tests"
{
    Subtype = Test;

    [Test]
    procedure Report_TestFieldInfo_Collectible()
    begin
        Check(1, 1);
    end;

    [Test]
    procedure Report_TestFieldInfo_NotCollectible()
    begin
        Check(1, 2);
    end;

    [Test]
    procedure Report_FieldErrorInfo_Collectible()
    begin
        Check(1, 3);
    end;

    [Test]
    procedure Report_FieldErrorInfo_NotCollectible()
    begin
        Check(1, 4);
    end;

    [Test]
    procedure Report_ModifyMissing()
    begin
        Check(1, 5);
    end;

    [Test]
    procedure Report_FindFirstEmpty()
    begin
        Check(1, 6);
    end;

    [Test]
    procedure Report_ErrorLocalText()
    begin
        Check(1, 7);
    end;

    [Test]
    procedure Table_TestFieldInfo_Collectible()
    begin
        Check(2, 1);
    end;

    [Test]
    procedure Table_TestFieldInfo_NotCollectible()
    begin
        Check(2, 2);
    end;

    [Test]
    procedure Table_FieldErrorInfo_Collectible()
    begin
        Check(2, 3);
    end;

    [Test]
    procedure Table_FieldErrorInfo_NotCollectible()
    begin
        Check(2, 4);
    end;

    [Test]
    procedure Table_ModifyMissing()
    begin
        Check(2, 5);
    end;

    [Test]
    procedure Table_FindFirstEmpty()
    begin
        Check(2, 6);
    end;

    [Test]
    procedure Table_ErrorLocalText()
    begin
        Check(2, 7);
    end;

    [Test]
    procedure Codeunit_TestFieldInfo_Collectible()
    begin
        Check(3, 1);
    end;

    [Test]
    procedure Codeunit_TestFieldInfo_NotCollectible()
    begin
        Check(3, 2);
    end;

    [Test]
    procedure Codeunit_FieldErrorInfo_Collectible()
    begin
        Check(3, 3);
    end;

    [Test]
    procedure Codeunit_FieldErrorInfo_NotCollectible()
    begin
        Check(3, 4);
    end;

    [Test]
    procedure Codeunit_ModifyMissing()
    begin
        Check(3, 5);
    end;

    [Test]
    procedure Codeunit_FindFirstEmpty()
    begin
        Check(3, 6);
    end;

    [Test]
    procedure Codeunit_ErrorLocalText()
    begin
        Check(3, 7);
    end;

    [Test]
    procedure Report_ErrorInfoInternal()
    begin
        Check(1, 8);
    end;

    [Test]
    procedure Report_TestFieldTemporaryRecord()
    begin
        Check(1, 9);
    end;

    [Test]
    procedure Table_ErrorInfoInternal()
    begin
        Check(2, 8);
    end;

    [Test]
    procedure Table_TestFieldTemporaryRecord()
    begin
        Check(2, 9);
    end;

    [Test]
    procedure Codeunit_ErrorInfoInternal()
    begin
        Check(3, 8);
    end;

    [Test]
    procedure Codeunit_TestFieldTemporaryRecord()
    begin
        Check(3, 9);
    end;

    // The control: no column raises, so the report saves and the test runs on main and on head alike.
    [Test]
    procedure Control_NoError_SavesXml()
    var
        Row: Record "RC4 Row";
        TempBlob: Codeunit "Temp Blob";
        OutStr: OutStream;
    begin
        Row.DeleteAll();
        Row.Init();
        Row.Id := 1;
        Row.Insert();
        TempBlob.CreateOutStream(OutStr);
        Report.SaveAs(Report::"RC4 Report", '', ReportFormat::Xml, OutStr);
    end;

    // Site: 1 the report, 2 a table procedure, 3 a codeunit procedure. Mode: 1 TestField with a collectible ErrorInfo, 2 with one
    // that is not collectible, 3 and 4 the same for FieldError, 5 Modify of a row that does not exist, 6 FindFirst of an empty
    // range, 7 Error with a local Text variable, 8 Error with an Internal ErrorInfo, 9 TestField on a temporary record.
    local procedure Check(Site: Integer; Mode: Integer)
    var
        Row: Record "RC4 Row";
        TempBlob: Codeunit "Temp Blob";
        OutStr: OutStream;
    begin
        Row.DeleteAll();
        Row.Init();
        Row.Id := 1;
        Row.Site := Site;
        Row.Mode := Mode;
        Row.Name := 'abc';
        Row.Insert();
        TempBlob.CreateOutStream(OutStr);
        asserterror Report.SaveAs(Report::"RC4 Report", '', ReportFormat::Xml, OutStr);
        if StrPos(GetLastErrorText(), 'The SourceExpr for report control') <> 1 then
            Error('the error is "%1", expected the wrapped column error (site %2, mode %3)', GetLastErrorText(), Site, Mode);
    end;
}
