//! A request page control bound to a record field, an array element or a variable of the `requestpage` section takes a
//! member name by SetValue (al-runner issues 12637 and 12638; corpus pull request 3108). The served shape and its
//! owner are `pages/request_binding.rs`; every other row keeps the base answer.

use al_testrun::Outcome;

const SRC: &str = r#"
enum 69900 "RB Kind" { Extensible = true; value(0; " ") { Caption = ' '; } value(1; First) { } value(2; Second) { Caption = 'Other'; } }
table 69901 "RB Setup"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Choice; Enum "RB Kind") { }
        field(3; Checked; Enum "RB Kind") { trigger OnValidate() begin end; }
    }
    keys { key(PK; Id) { } }
}
report 69902 "RB Report"
{
    ProcessingOnly = true;
    requestpage
    {
        layout
        {
            area(Content)
            {
                field(NoGroup; Setup.Choice) { ApplicationArea = All; trigger OnValidate() begin end; }
                group(Grp)
                {
                    field(FieldCtl; Setup.Choice)
                    {
                        ApplicationArea = All;
                        trigger OnValidate()
                        begin
                            Seen := Setup.Choice.AsInteger();
                        end;
                    }
                    field(ElemCtl; Arr[2])
                    {
                        ApplicationArea = All;
                        trigger OnValidate()
                        begin
                            Seen := Arr[2].AsInteger();
                        end;
                    }
                    field(SectionCtl; SectionVar)
                    {
                        ApplicationArea = All;
                        trigger OnValidate()
                        begin
                            Seen := SectionVar.AsInteger();
                        end;
                    }
                    field(NoValidate; Setup.Choice) { ApplicationArea = All; }
                    field(ExtraProperty; Setup.Choice)
                    {
                        ApplicationArea = All;
                        Caption = 'Extra';
                        trigger OnValidate() begin end;
                    }
                    field(TableValidate; Setup.Checked) { ApplicationArea = All; trigger OnValidate() begin end; }
                    field(TempCtl; TempSetup.Choice) { ApplicationArea = All; trigger OnValidate() begin end; }
                    field(SeenCtl; Seen) { ApplicationArea = All; }
                }
            }
        }
        var
            SectionVar: Enum "RB Kind";
    }
    var
        Setup: Record "RB Setup";
        TempSetup: Record "RB Setup" temporary;
        Arr: array[2] of Enum "RB Kind";
        Seen: Integer;
}
report 69905 "RB No Validate"
{
    ProcessingOnly = true;
    requestpage
    {
        layout { area(Content) { group(Grp) { field(SectionCtl; SectionVar) { ApplicationArea = All; } } } }
        var
            SectionVar: Enum "RB Kind";
    }
}
codeunit 69903 "RB Mode"
{
    SingleInstance = true;
    var
        M: Integer;
    procedure SetMode(N: Integer) begin M := N; end;
    procedure Mode(): Integer begin exit(M); end;
}
codeunit 69904 "RB Tests"
{
    Subtype = Test;

    local procedure RunWith(N: Integer)
    var
        M: Codeunit "RB Mode";
    begin
        M.SetMode(N);
        Report.Run(Report::"RB Report", true);
    end;

    [Test] [HandlerFunctions('Handler')] procedure FieldName() begin RunWith(1); end;
    [Test] [HandlerFunctions('Handler')] procedure ElementName() begin RunWith(2); end;
    [Test] [HandlerFunctions('Handler')] procedure SectionName() begin RunWith(3); end;
    [Test] [HandlerFunctions('Handler')] procedure NoGroup() begin RunWith(4); end;
    [Test] [HandlerFunctions('Handler')] procedure NoValidate() begin RunWith(5); end;
    [Test] [HandlerFunctions('Handler')] procedure ExtraProperty() begin RunWith(6); end;
    [Test] [HandlerFunctions('Handler')] procedure TableValidate() begin RunWith(7); end;
    [Test] [HandlerFunctions('Handler')] procedure TemporaryRecord() begin RunWith(8); end;
    [Test] [HandlerFunctions('Handler')] procedure SectionInVariant() begin RunWith(9); end;
    [Test] [HandlerFunctions('Handler')] procedure SectionOrdinal() begin RunWith(10); end;
    [Test] [HandlerFunctions('Handler')] procedure SectionSpaces() begin RunWith(11); end;
    [Test] [HandlerFunctions('Handler')] procedure FieldSpaces() begin RunWith(12); end;
    [Test] [HandlerFunctions('NoValidateHandler')] procedure SectionWithoutValidate()
    begin
        Report.Run(Report::"RB No Validate", true);
    end;

    [RequestPageHandler]
    procedure NoValidateHandler(var RP: TestRequestPage "RB No Validate")
    begin
        RP.OK().Invoke();
    end;

    [Test] [HandlerFunctions('Handler')] procedure CaptionedMember() begin RunWith(14); end;
    [Test] [HandlerFunctions('Handler')] procedure SectionRead() begin RunWith(15); end;

    [RequestPageHandler]
    procedure Handler(var RP: TestRequestPage "RB Report")
    var
        M: Codeunit "RB Mode";
        V: Variant;
    begin
        case M.Mode() of
            1:
                begin
                    RP.FieldCtl.SetValue('First');
                    Check(RP.SeenCtl.AsInteger(), 1);
                end;
            2:
                begin
                    RP.ElemCtl.SetValue('First');
                    Check(RP.SeenCtl.AsInteger(), 1);
                end;
            3:
                begin
                    RP.SectionCtl.SetValue('First');
                    Check(RP.SeenCtl.AsInteger(), 1);
                end;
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
                begin
                    V := 'Second';
                    asserterror RP.SectionCtl.SetValue(V);
                    CheckError('The value "Second" can''t be evaluated into type Option.');
                end;
            10:
                RP.SectionCtl.SetValue(1);
            11:
                RP.SectionCtl.SetValue(' ');
            12:
                RP.FieldCtl.SetValue(' ');
            14:
                begin
                    RP.SectionCtl.SetValue('Other');
                    Check(RP.SeenCtl.AsInteger(), 2);
                    RP.FieldCtl.SetValue('Other');
                    asserterror RP.FieldCtl.SetValue('Second');
                    CheckError('Your entry of ''Second'' is not an acceptable value for ''FieldCtl''.');
                    asserterror RP.SectionCtl.SetValue('Second');
                    CheckError('Your entry of ''Second'' is not an acceptable value for ''SectionCtl''.');
                end;
            15:
                begin
                    RP.SectionCtl.SetValue(1);
                    RP.SectionCtl.AssertEquals('First');
                    if RP.SectionCtl.Value <> 'First' then
                        Error('value %1', RP.SectionCtl.Value);
                end;
        end;
        RP.OK().Invoke();
    end;

    local procedure CheckError(Part: Text)
    begin
        if StrPos(GetLastErrorText(), Part) = 0 then
            Error('text: %1', GetLastErrorText());
    end;

    local procedure Check(Actual: Integer; Expected: Integer)
    begin
        if Actual <> Expected then
            Error('OnValidate read %1, expected %2', Actual, Expected);
    end;
}
"#;

fn outcomes() -> Vec<(String, Outcome)> {
    al_testkit::outcomes_in(SRC, "RB Tests")
}

fn outcome(all: &[(String, Outcome)], name: &str) -> Outcome {
    all.iter()
        .find(|(n, _)| n == name)
        .map(|(_, o)| o.clone())
        .expect("the test ran")
}

#[test]
fn a_member_name_reaches_the_variable_behind_the_control() {
    let all = outcomes();
    for name in [
        "FieldName",
        "ElementName",
        "SectionName",
        "NoGroup",
        "NoValidate",
        "TableValidate",
        "TemporaryRecord",
        "SectionInVariant",
        "SectionOrdinal",
        "SectionWithoutValidate",
        "CaptionedMember",
        "SectionRead",
    ] {
        assert_eq!(outcome(&all, name), Outcome::Pass, "{name}");
    }
    // A control with a Caption over a record field is not measured.
    assert!(matches!(outcome(&all, "ExtraProperty"), Outcome::NotRun(_)));
}

/// Corpus pull request 3134, codeunit "LT RqM Tests": R08Time, A08Time, S08Time (the declared type), S02Code
/// (`AssertEquals` of a Code control) and M3SaveValues.
#[test]
fn the_control_has_the_declared_type_whatever_the_binding() {
    let all = al_testkit::outcomes_in(TYPES, "RT Tests");
    for name in ["TimeOnEveryBinding", "CodeInAnotherCase", "SavedValues"] {
        assert_eq!(outcome(&all, name), Outcome::Pass, "{name}");
    }
}

const TYPES: &str = r#"
table 69910 "RT Setup"
{
    fields { field(1; Id; Integer) { } field(2; At; Time) { } field(3; Num; Integer) { } }
    keys { key(PK; Id) { } }
}
report 69911 "RT Report"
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
                field(SectionCode; Cde) { ApplicationArea = All; }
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
        Setup: Record "RT Setup";
        Ats: array[2] of Time;
        Nums: array[2] of Integer;
}
codeunit 69912 "RT Tests"
{
    Subtype = Test;

    [Test] [HandlerFunctions('TimeHandler')] procedure TimeOnEveryBinding() begin Report.RunModal(Report::"RT Report"); end;
    [Test] [HandlerFunctions('CodeHandler')] procedure CodeInAnotherCase() begin Report.RunModal(Report::"RT Report"); end;
    [Test]
    [HandlerFunctions('SetHandler')]
    procedure SavedValues()
    begin
        Report.RunModal(Report::"RT Report");
        Again := true;
        Report.RunModal(Report::"RT Report");
    end;

    [RequestPageHandler]
    procedure TimeHandler(var P: TestRequestPage "RT Report")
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
    procedure CodeHandler(var P: TestRequestPage "RT Report")
    begin
        P.SectionCode.SetValue('abc');
        P.SectionCode.AssertEquals('ABC');
        asserterror P.SectionCode.AssertEquals('abc');
        if StrPos(GetLastErrorText(), 'Expected = ''abc'', Actual = ''ABC''') = 0 then
            Error('text: %1', GetLastErrorText());
        P.Cancel().Invoke();
    end;

    [RequestPageHandler]
    procedure SetHandler(var P: TestRequestPage "RT Report")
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

    var
        Again: Boolean;
}
"#;

/// Spaces on an Enum control are not measured on these bindings (al-runner issue 12585).
#[test]
fn spaces_are_not_run() {
    let all = outcomes();
    for name in ["SectionSpaces", "FieldSpaces"] {
        match outcome(&all, name) {
            Outcome::NotRun(_) => {}
            other => panic!("{name}: expected not run, got {other:?}"),
        }
    }
}
