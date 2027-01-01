table 77170 "NB RT Setup"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; At; Time) { }
        field(3; Num; Integer) { }
        field(4; Cde; Code[10]) { }
    }
    keys { key(PK; Id) { } }
}

report 77171 "NB RT Report"
{
    ProcessingOnly = true;
    requestpage
    {
        SaveValues = true;
        layout
        {
            area(Content)
            {
                field(FieldAt; Setup.At) { ApplicationArea = All; }
                field(ElemAt; Ats[2]) { ApplicationArea = All; }
                field(SectionAt; At) { ApplicationArea = All; }
                field(FieldCode; Setup.Cde) { ApplicationArea = All; }
                field(ElemCode; Codes[2]) { ApplicationArea = All; }
                field(SectionCode; Cde) { ApplicationArea = All; }
                field(GlobalCode; GlobalCde) { ApplicationArea = All; }
                field(FieldNum; Setup.Num) { ApplicationArea = All; }
                field(ElemNum; Nums[2]) { ApplicationArea = All; }
                field(SectionNum; Num) { ApplicationArea = All; }
            }
        }

        var
            At: Time;
            Cde: Code[10];
            Num: Integer;
    }

    var
        Setup: Record "NB RT Setup";
        Ats: array[2] of Time;
        Codes: array[2] of Code[10];
        Nums: array[2] of Integer;
        GlobalCde: Code[10];
}

report 77172 "NB RT Captioned"
{
    ProcessingOnly = true;
    requestpage
    {
        layout
        {
            area(Content)
            {
                field(FieldAt; Setup.At) { ApplicationArea = All; Caption = 'At'; }
            }
        }
    }

    var
        Setup: Record "NB RT Setup";
}

report 77173 "NB RT Captioned Section"
{
    ProcessingOnly = true;
    requestpage
    {
        layout
        {
            area(Content)
            {
                field(SectionAt; At) { ApplicationArea = All; Caption = 'At'; }
            }
        }

        var
            At: Time;
    }
}

codeunit 77174 "NB RT Tests"
{
    Subtype = Test;

    var
        Again: Boolean;

    [Test]
    [HandlerFunctions('TimeHandler')]
    procedure TimeOnEveryBinding()
    begin
        Report.RunModal(Report::"NB RT Report");
    end;

    [Test]
    [HandlerFunctions('FieldCodeHandler')]
    procedure FieldCodeInAnotherCase()
    begin
        Report.RunModal(Report::"NB RT Report");
    end;

    [Test]
    [HandlerFunctions('ElementCodeHandler')]
    procedure ElementCodeInAnotherCase()
    begin
        Report.RunModal(Report::"NB RT Report");
    end;

    [Test]
    [HandlerFunctions('SectionCodeHandler')]
    procedure SectionCodeInAnotherCase()
    begin
        Report.RunModal(Report::"NB RT Report");
    end;

    [Test]
    [HandlerFunctions('GlobalCodeHandler')]
    procedure GlobalCodeInAnotherCase()
    begin
        Report.RunModal(Report::"NB RT Report");
    end;

    [Test]
    [HandlerFunctions('SetHandler')]
    procedure SavedValues()
    begin
        Report.RunModal(Report::"NB RT Report");
        Again := true;
        Report.RunModal(Report::"NB RT Report");
    end;

    [Test]
    [HandlerFunctions('CaptionedHandler')]
    procedure CaptionedRecordField()
    begin
        Report.RunModal(Report::"NB RT Captioned");
    end;

    [Test]
    [HandlerFunctions('CaptionedSectionHandler')]
    procedure CaptionedSectionVariable()
    begin
        Report.RunModal(Report::"NB RT Captioned Section");
    end;

    [RequestPageHandler]
    procedure TimeHandler(var P: TestRequestPage "NB RT Report")
    begin
        P.FieldAt.SetValue(101500T);
        P.ElemAt.SetValue(101500T);
        P.SectionAt.SetValue(101500T);
        P.FieldAt.AssertEquals(101500T);
        P.ElemAt.AssertEquals(101500T);
        P.SectionAt.AssertEquals(101500T);
        P.Cancel().Invoke();
    end;

    [RequestPageHandler]
    procedure FieldCodeHandler(var P: TestRequestPage "NB RT Report")
    begin
        P.FieldCode.SetValue('abc');
        asserterror P.FieldCode.AssertEquals('abc');
        P.Cancel().Invoke();
    end;

    [RequestPageHandler]
    procedure ElementCodeHandler(var P: TestRequestPage "NB RT Report")
    begin
        P.ElemCode.SetValue('abc');
        asserterror P.ElemCode.AssertEquals('abc');
        P.Cancel().Invoke();
    end;

    [RequestPageHandler]
    procedure SectionCodeHandler(var P: TestRequestPage "NB RT Report")
    begin
        P.SectionCode.SetValue('abc');
        asserterror P.SectionCode.AssertEquals('abc');
        P.Cancel().Invoke();
    end;

    [RequestPageHandler]
    procedure GlobalCodeHandler(var P: TestRequestPage "NB RT Report")
    begin
        P.GlobalCode.SetValue('abc');
        asserterror P.GlobalCode.AssertEquals('abc');
        P.Cancel().Invoke();
    end;

    [RequestPageHandler]
    procedure SetHandler(var P: TestRequestPage "NB RT Report")
    begin
        if not Again then begin
            P.FieldNum.SetValue(12);
            P.ElemNum.SetValue(13);
            P.SectionNum.SetValue(14);
        end else begin
            P.FieldNum.AssertEquals(12);
            P.ElemNum.AssertEquals(13);
            P.SectionNum.AssertEquals(14);
        end;
        P.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure CaptionedHandler(var P: TestRequestPage "NB RT Captioned")
    begin
        P.FieldAt.SetValue(101500T);
        P.Cancel().Invoke();
    end;

    [RequestPageHandler]
    procedure CaptionedSectionHandler(var P: TestRequestPage "NB RT Captioned Section")
    begin
        P.SectionAt.SetValue(101500T);
        P.Cancel().Invoke();
    end;
}
