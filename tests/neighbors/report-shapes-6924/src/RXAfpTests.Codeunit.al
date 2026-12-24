// The log of a report save: `rec<n>` is the data item's OnAfterGetRecord, `src<x>` the source procedure of column x, `fmt<x>` the
// procedure its AutoFormatExpression calls. Business Central evaluates the expression once per value that is a Decimal at run time,
// right after the source, when the column itself states an AutoFormatType other than 0. An error of the expression is the error of
// the column's source expression. TestRequestPage.SaveAsXml evaluates it twice per value: "RX AFP Request Tests" in the OnPrem app.
codeunit 80410 "RX AFP Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Assert: Codeunit "RX AFP Assert";
        Log: Codeunit "RX AFP Log";

    [Test]
    procedure Kinds_Xml_WhichColumnsCallTheProcedure()
    begin
        // CLAIM: no call for no type, type 0, a type only the table field declares, an Integer value and a Text value.
        Save(Report::"RX AFP Kinds", ReportFormat::Xml, 1);
        Assert.AreEqual('rec1;fmtType1;fmtType2;fmtType4;fmtType5;fmtType10;fmtType11;fmtZero;fmtTableProc;fmtBare;fmtUnitProc;fmtInside;', Log.Get(), 'calls');
    end;

    [Test]
    procedure Order_Xml_CallFollowsTheSource()
    begin
        Save(Report::"RX AFP Order", ReportFormat::Xml, 2);
        Assert.AreEqual('rec1;srcA;fmtA;srcB;fmtB;srcK;fmtK;srcK;fmtK;rec2;srcA;fmtA;srcB;fmtB;', Log.Get(), 'order');
        Assert.AreEqual(6, Calls(), 'rows the procedure inserted');
    end;

    [Test]
    procedure Order_Html_CallFollowsTheSource()
    begin
        Save(Report::"RX AFP Order", ReportFormat::Html, 2);
        Assert.AreEqual('rec1;srcA;fmtA;srcB;fmtB;srcK;fmtK;srcK;fmtK;rec2;srcA;fmtA;srcB;fmtB;', Log.Get(), 'order');
        Assert.AreEqual(6, Calls(), 'rows the procedure inserted');
    end;

    [Test]
    procedure Order_Word_CallFollowsTheSource()
    begin
        Save(Report::"RX AFP Order", ReportFormat::Word, 2);
        Assert.AreEqual('rec1;srcA;fmtA;srcB;fmtB;srcK;fmtK;srcK;fmtK;rec2;srcA;fmtA;srcB;fmtB;', Log.Get(), 'order');
        Assert.AreEqual(6, Calls(), 'rows the procedure inserted');
    end;

    [Test]
    procedure Error_ReturnValueUsed_SaveFailsAsSourceExpr()
    begin
        SaveFails(Report::"RX AFP Order", 'A', 'The SourceExpr for report control ''ColA'' is not valid. The following error occurred: FMT ERR A');
        Assert.AreEqual('rec1;srcA;fmtA;', Log.Get(), 'order');
        Assert.AreEqual(1, Calls(), 'the row the procedure inserted stays');
    end;

    [Test]
    procedure Error_Statement_RollsBack()
    var
        TempBlob: Codeunit "Temp Blob";
        OutS: OutStream;
    begin
        Seed(2);
        Log.Reset('A', '');
        TempBlob.CreateOutStream(OutS);
        asserterror Report.SaveAs(Report::"RX AFP Order", '', ReportFormat::Xml, OutS);
        Assert.ExpectedError('The SourceExpr for report control ''ColA'' is not valid. The following error occurred: FMT ERR A');
        Assert.AreEqual(0, Calls(), 'rows after the rollback');
    end;

    [Test]
    procedure Order_Pdf_CallFollowsTheSource()
    begin
        Save(Report::"RX AFP Order", ReportFormat::Pdf, 2);
        Assert.AreEqual('rec1;srcA;fmtA;srcB;fmtB;srcK;fmtK;srcK;fmtK;rec2;srcA;fmtA;srcB;fmtB;', Log.Get(), 'order');
        Assert.AreEqual(6, Calls(), 'rows the procedure inserted');
    end;

    [Test]
    procedure Values_Xml_OnlyADecimalValueCalls()
    begin
        // CLAIM: the value decides, not the type of the expression: `Yes ? 1 : 2.5` gives an Integer value here and has no call.
        Save(Report::"RX AFP Values", ReportFormat::Xml, 1);
        Assert.AreEqual('rec1;fmtQuotient;fmtSum;fmtDecVar;fmtPickDec;fmtAmt10;fmtAmt11;', Log.Get(), 'calls');
    end;

    [Test]
    procedure Receivers_Xml_EveryReceiverIsCalled()
    begin
        Save(Report::"RX AFP Receivers", ReportFormat::Xml, 1);
        Assert.AreEqual('rec1;fmtRunUnit;fmtThis;fmtGlobalRec;fmtTempRec;fmtArrayRec;fmtArrayUnit;fmtIface;fmtIfaceList;fmtPageProc;fmtQueryProc;fmtReportProc;fmtTwo1;fmtTwo2;fmtInner;fmtNested;fmtPickYes;', Log.Get(), 'calls');
        Assert.AreEqual(16, Calls(), 'rows the procedures inserted');
    end;

    [Test]
    procedure Extension_Xml_BaseColumnsThenExtensionColumns()
    begin
        Save(Report::"RX AFP Base", ReportFormat::Xml, 1);
        Assert.AreEqual('rec1;fmtBase;fmtExtOwn;fmtExtItem;fmtExtBase;fmtExtUnit;', Log.Get(), 'calls');
    end;

    [Test]
    procedure Error_FieldSource_IsTheSourceExprError()
    begin
        SaveFails(Report::"RX AFP Fields", 'First', 'The SourceExpr for report control ''First'' is not valid. The following error occurred: FMT ERR First');
        Assert.AreEqual('rec1;fmtFirst;', Log.Get(), 'order');
    end;

    [Test]
    procedure Error_AfterCommit_CommittedRowStays()
    var
        TempBlob: Codeunit "Temp Blob";
        OutS: OutStream;
    begin
        // CLAIM: the first column's procedure commits, the second one fails: the first row stays, the second is rolled back.
        Seed(1);
        Log.Reset('Second', 'First');
        TempBlob.CreateOutStream(OutS);
        asserterror Report.SaveAs(Report::"RX AFP Fields", '', ReportFormat::Xml, OutS);
        Assert.ExpectedError('The SourceExpr for report control ''Second'' is not valid. The following error occurred: FMT ERR Second');
        Assert.AreEqual('rec1;fmtFirst;fmtSecond;', Log.Get(), 'order');
        Assert.AreEqual(1, Calls(), 'rows after the rollback');
    end;

    [Test]
    procedure Error_WithoutAProcedure_IsTheSourceExprError()
    begin
        // CLAIM: the Integer column before it has the same expression and no error.
        SaveFails(Report::"RX AFP No Procedure", '', 'The SourceExpr for report control ''Amount'' is not valid. The following error occurred: Index out of bounds.');
        Assert.AreEqual('rec1;', Log.Get(), 'order');
    end;

    [Test]
    procedure Error_ResultOver80Characters()
    begin
        SaveFails(Report::"RX AFP Long", '', 'The SourceExpr for report control ''Amount'' is not valid. The following error occurred: The length of the string is 100, but it must be less than or equal to 80 characters. Value: ' + PadStr('E', 100, 'E'));
        Assert.AreEqual('rec1;fmtAmount;', Log.Get(), 'order');
    end;

    [Test]
    procedure OtherTypes_Xml_EveryTypeButZeroCalls()
    begin
        Save(Report::"RX AFP Other Types", ReportFormat::Xml, 1);
        Assert.AreEqual('rec1;fmtType3;fmtType6;fmtType7;fmtType8;fmtType9;fmtType12;fmtType99;fmtType50000;', Log.Get(), 'calls');
    end;

    local procedure SaveFails(ReportId: Integer; FailAt: Text; Expected: Text)
    var
        TempBlob: Codeunit "Temp Blob";
        OutS: OutStream;
    begin
        Seed(1);
        Log.Reset(FailAt, '');
        TempBlob.CreateOutStream(OutS);
        Assert.IsFalse(Report.SaveAs(ReportId, '', ReportFormat::Xml, OutS), 'SaveAs');
        Assert.AreEqual(Expected, GetLastErrorText(), 'error');
    end;

    local procedure Save(ReportId: Integer; Kind: ReportFormat; Rows: Integer)
    var
        TempBlob: Codeunit "Temp Blob";
        OutS: OutStream;
    begin
        Seed(Rows);
        Log.Reset('', '');
        TempBlob.CreateOutStream(OutS);
        Assert.IsTrue(Report.SaveAs(ReportId, '', Kind, OutS), GetLastErrorText());
    end;

    local procedure Calls(): Integer
    var
        Call: Record "RX AFP Call";
    begin
        exit(Call.Count());
    end;

    local procedure Seed(Rows: Integer)
    var
        Row: Record "RX AFP Row";
        Kid: Record "RX AFP Kid";
        Call: Record "RX AFP Call";
        i: Integer;
    begin
        Row.DeleteAll();
        Kid.DeleteAll();
        Call.DeleteAll();
        for i := 1 to Rows do begin
            Row.Id := i;
            Row.Amt := 1234.5 + i;
            Row.FieldAmt := 2;
            Row.Txt := 'txt';
            Row.Big := 5000000000L;
            Row.Dur := 61000;
            Row.Day := 20260102D;
            Row.Flag := true;
            Row.Choice := Row.Choice::One;
            Row.Kind := Row.Kind::One;
            Row.Insert();
        end;
        Kid.Ref := 1;
        Kid.Id := 1;
        Kid.Insert();
        Kid.Id := 2;
        Kid.Insert();
        Commit();
    end;
}
