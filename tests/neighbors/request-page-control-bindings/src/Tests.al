codeunit 77168 "NB RB Tests"
{
    Subtype = Test;

    local procedure RunWith(N: Integer)
    var
        Log: Codeunit "NB RB Log";
    begin
        Log.SetMode(N);
        Report.Run(Report::"NB RB Report", true);
    end;

    [Test] [HandlerFunctions('Handler')] procedure FieldName() begin RunWith(1); end;
    [Test] [HandlerFunctions('Handler')] procedure ElementName() begin RunWith(2); end;
    [Test] [HandlerFunctions('Handler')] procedure SectionName() begin RunWith(3); end;
    [Test] [HandlerFunctions('Handler')] procedure NoGroup() begin RunWith(4); end;
    [Test] [HandlerFunctions('Handler')] procedure NoValidate() begin RunWith(5); end;
    [Test] [HandlerFunctions('Handler')] procedure ExtraProperty() begin RunWith(6); end;
    [Test] [HandlerFunctions('Handler')] procedure TableValidate() begin RunWith(7); end;
    [Test] [HandlerFunctions('Handler')] procedure TemporaryRecord() begin RunWith(8); end;
    [Test] [HandlerFunctions('Handler')] procedure DataItemField() begin RunWith(9); end;
    [Test] [HandlerFunctions('Handler')] procedure SectionInVariant() begin RunWith(10); end;
    [Test] [HandlerFunctions('Handler')] procedure SectionInteger() begin RunWith(11); end;
    [Test] [HandlerFunctions('Handler')] procedure SectionEnumValue() begin RunWith(12); end;
    [Test] [HandlerFunctions('Handler')] procedure SectionSpaces() begin RunWith(13); end;
    [Test] [HandlerFunctions('Handler')] procedure FieldSpaces() begin RunWith(14); end;
    [Test] [HandlerFunctions('Handler')] procedure ElementSpaces() begin RunWith(15); end;
    [Test]
    [HandlerFunctions('NoValidateHandler')]
    procedure SectionWithoutValidate()
    begin
        Report.Run(Report::"NB RB No Validate", true);
    end;

    [RequestPageHandler]
    procedure NoValidateHandler(var RP: TestRequestPage "NB RB No Validate")
    begin
        RP.OK().Invoke();
    end;

    [Test] [HandlerFunctions('Handler')] procedure CaptionedMember() begin RunWith(17); end;
    [Test] [HandlerFunctions('Handler')] procedure SectionReadValue() begin RunWith(18); end;
    [Test] [HandlerFunctions('Handler')] procedure SectionAssertEquals() begin RunWith(19); end;
    [Test] [HandlerFunctions('Handler')] procedure SectionAssignValue() begin RunWith(20); end;
    [Test] [HandlerFunctions('Handler')] procedure FieldNameThenRead() begin RunWith(21); end;
    [Test] [HandlerFunctions('Handler')] procedure FieldReadOnly() begin RunWith(22); end;
    [Test] [HandlerFunctions('Handler')] procedure FieldEnumValue() begin RunWith(23); end;
    [Test] [HandlerFunctions('Handler')] procedure UntouchedSectionPage() begin RunWith(0); end;

    [Test]
    [HandlerFunctions('SeedHandler')]
    procedure ParametersText()
    begin
        Report.RunRequestPage(Report::"NB RB Report");
    end;

    [Test]
    [HandlerFunctions('SeedHandler')]
    procedure SeededPage()
    var
        Log: Codeunit "NB RB Log";
    begin
        Log.SetMode(3);
        Report.RunRequestPage(
            Report::"NB RB Report",
            '<?xml version="1.0" standalone="yes"?><ReportParameters name="NB RB Report" id="77163"><Options><Field name="SectionVar">1</Field></Options><DataItems /></ReportParameters>');
    end;

    [Test]
    [HandlerFunctions('SavedFieldHandler')]
    procedure SavedValuesField()
    begin
        Report.Run(Report::"NB RB Saved", true);
    end;

    [Test]
    [HandlerFunctions('SavedSectionHandler')]
    procedure SavedValuesSection()
    begin
        Report.Run(Report::"NB RB Saved", true);
    end;

    [Test]
    [HandlerFunctions('IntegerHandler')]
    procedure IntegerSectionVariable()
    begin
        Report.Run(Report::"NB RB Integer", true);
    end;

    [Test]
    procedure PageVariable()
    var
        P: TestPage "NB RB Page";
    begin
        P.OpenEdit();
        P.VarCtl.SetValue('First');
        P.Close();
    end;

    [RequestPageHandler]
    procedure Handler(var RP: TestRequestPage "NB RB Report")
    var
        Log: Codeunit "NB RB Log";
        V: Variant;
    begin
        case Log.Mode() of
            1:
                RP.FieldCtl.SetValue('First');
            2:
                RP.ElemCtl.SetValue('First');
            3:
                RP.SectionCtl.SetValue('First');
            4:
                RP.NoGroup.SetValue('First');
            5:
                RP.NoValidate.SetValue('First');
            6:
                RP.ExtraProperty.SetValue('First');
            7:
                RP.TableValidate.SetValue('First');
            8:
                RP.TempCtl.SetValue('First');
            9:
                RP.ItemCtl.SetValue('First');
            10:
                begin
                    V := 'First';
                    RP.SectionCtl.SetValue(V);
                end;
            11:
                RP.SectionCtl.SetValue(1);
            12:
                RP.SectionCtl.SetValue("NB RB Kind"::First);
            13:
                RP.SectionCtl.SetValue(' ');
            14:
                RP.FieldCtl.SetValue(' ');
            15:
                RP.ElemCtl.SetValue(' ');
            17:
                RP.SectionCtl.SetValue('Second');
            18:
                Log.Note(RP.SectionCtl.Value);
            19:
                RP.SectionCtl.AssertEquals('');
            20:
                RP.SectionCtl.Value := 'First';
            21:
                begin
                    RP.FieldCtl.SetValue('First');
                    RP.FieldCtl.AssertEquals('First');
                end;
            22:
                Log.Note(RP.FieldCtl.Value);
            23:
                RP.FieldCtl.SetValue("NB RB Kind"::First);
        end;
        RP.OK().Invoke();
        if Log.Mode() in [1, 2, 3, 20] then
            Check(Log.Mode());
    end;

    local procedure Check(Mode: Integer)
    var
        Log: Codeunit "NB RB Log";
        Expected: Text;
    begin
        case Mode of
            1:
                Expected := 'field 1;';
            2:
                Expected := 'element 1;';
            else
                Expected := 'section 1;';
        end;
        if StrPos(Log.Noted(), Expected) <> 1 then
            Error('noted %1', Log.Noted());
    end;

    [RequestPageHandler]
    procedure SeedHandler(var RP: TestRequestPage "NB RB Report")
    var
        Log: Codeunit "NB RB Log";
    begin
        if Log.Mode() = 3 then
            RP.SectionCtl.SetValue('First');
        RP.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure SavedFieldHandler(var RP: TestRequestPage "NB RB Saved")
    begin
        RP.FieldCtl.SetValue('First');
        RP.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure SavedSectionHandler(var RP: TestRequestPage "NB RB Saved")
    begin
        RP.SectionCtl.SetValue('First');
        RP.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure IntegerHandler(var RP: TestRequestPage "NB RB Integer")
    begin
        RP.NumberCtl.SetValue(1);
        RP.OK().Invoke();
    end;
}
