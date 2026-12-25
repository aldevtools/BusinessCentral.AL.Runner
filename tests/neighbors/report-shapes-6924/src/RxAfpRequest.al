// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/testrequestpage/testrequestpage-saveasxml-method
// Scope: in-scope, but ONLY for a Target = OnPrem app (TestRequestPage.SaveAsXml, TemporaryPath)
// Objects: a dataset column whose AutoFormatExpression calls a procedure, saved from the request page. The other save routes are in
//   "RX AFP Tests" of the Cloud app. The log: `src<x>` is the source procedure of column x, `fmt<x>` the procedure its
//   AutoFormatExpression calls.
report 98722 "RX AFP Request"
{
    UsageCategory = None;

    dataset
    {
        dataitem(Head; Integer)
        {
            DataItemTableView = where(Number = filter(1 .. 2));
            column(FromVar; DecValue) { AutoFormatType = 1; AutoFormatExpression = Fmt('FromVar', 'EUR'); }
            column(FromProc; Src('FromProc')) { AutoFormatType = 10; AutoFormatExpression = Fmt('FromProc', '1,EUR'); }
            column(Whole; Head.Number) { AutoFormatType = 1; AutoFormatExpression = Fmt('Whole', 'EUR'); }
            column(Type0; DecValue) { AutoFormatType = 0; AutoFormatExpression = Fmt('Type0', 'EUR'); }

            trigger OnAfterGetRecord()
            begin
                Log.Add('rec' + Format(Head.Number));
                DecValue := 5.25;
            end;
        }
    }

    var
        Log: Codeunit "RX AFP Request Log";
        DecValue: Decimal;

    local procedure Src(C: Text): Decimal
    begin
        Log.Add('src' + C);
        exit(1234.5);
    end;

    local procedure Fmt(C: Text; Result: Text): Text
    begin
        Log.AddCall(C);
        exit(Result);
    end;
}

codeunit 98722 "RX AFP Request Log"
{
    SingleInstance = true;

    var
        All: TextBuilder;
        FailAt: Text;

    procedure Reset(NewFailAt: Text)
    begin
        All.Clear();
        FailAt := NewFailAt;
    end;

    procedure Add(T: Text)
    begin
        All.Append(T + ';');
    end;

    procedure AddCall(Tag: Text)
    begin
        Add('fmt' + Tag);
        if Tag = FailAt then
            Error('FMT ERR ' + Tag);
    end;

    procedure Get(): Text
    begin
        exit(All.ToText());
    end;
}

codeunit 98723 "RX AFP Request Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Assert: Codeunit "RX AFP Assert";
        Log: Codeunit "RX AFP Request Log";

    [Test]
    [HandlerFunctions('SaveXml')]
    procedure SaveAsXml_CallsTwicePerDecimalValue()
    begin
        // CLAIM: Report.SaveAs calls the procedure once per Decimal value, TestRequestPage.SaveAsXml twice in a row.
        Log.Reset('');
        Report.Run(Report::"RX AFP Request", true);
        Assert.AreEqual('rec1;fmtFromVar;fmtFromVar;srcFromProc;fmtFromProc;fmtFromProc;rec2;fmtFromVar;fmtFromVar;srcFromProc;fmtFromProc;fmtFromProc;', Log.Get(), 'calls');
    end;

    [Test]
    [HandlerFunctions('SaveXml')]
    procedure SaveAsXml_FirstCallFails_NoSecondCall()
    begin
        Log.Reset('FromVar');
        asserterror Report.Run(Report::"RX AFP Request", true);
        Assert.ExpectedError('The SourceExpr for report control ''FromVar'' is not valid. The following error occurred: FMT ERR FromVar');
        Assert.AreEqual('rec1;fmtFromVar;', Log.Get(), 'calls');
    end;

    [RequestPageHandler]
    procedure SaveXml(var RequestPage: TestRequestPage "RX AFP Request")
    begin
        RequestPage.SaveAsXml(TemporaryPath() + 'rxafpp.xml', TemporaryPath() + 'rxafpd.xml');
    end;
}
