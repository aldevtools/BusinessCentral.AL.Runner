//! `GetLastErrorText(true)` answers a text that depends on how the error was raised. Each expectation cites the corpus line
//! that pins it (corpus:"LT P86 Last Error", corpus:"LT P70 LastErr Flag Rt",
//! corpus:"LT PnF LastErr Flag"). An origin the corpus does not pin is refused.

use al_builtins::native::Signal;
use al_testkit::{run_in, text};

const SRC: &str = r#"
table 69870 "LO Row" { fields { field(1; Id; Integer) { } field(2; Name; Text[30]) { DataClassification = CustomerContent; } field(3; Amount; Decimal) { } field(4; Kind; Option) { OptionMembers = Zero,One; } } keys { key(PK; Id) { } } }
table 69872 "LO Blob" { fields { field(1; Code; Code[20]) { } field(2; Name; Text[30]) { } field(3; Data; Blob) { } } keys { key(PK; Code) { } key(Sec; Name) { Unique = true; } } }
codeunit 69871 "LO C"
{
    var Lbl: Label 'a label text', Locked = true;
        ArgLbl: Label 'label with %1';
        GlobalText: Text;

    procedure NoError(): Text begin exit(GetLastErrorText(true)); end;

    procedure Info(): Text
    var E: ErrorInfo;
    begin
        E.Message := 'secret';
        asserterror Error(E);
        exit(GetLastErrorText(true));
    end;

    procedure Literal(): Text begin asserterror Error('plain %1', 'argument'); exit(GetLastErrorText(true)); end;
    procedure EmptyLiteral(): Text begin asserterror Error(''); exit(GetLastErrorText(true)); end;
    procedure FromLabel(): Text begin asserterror Error(Lbl); exit(GetLastErrorText(true)); end;
    procedure FromLabelArgs(): Text begin asserterror Error(ArgLbl, 'x'); exit(GetLastErrorText(true)); end;
    procedure FromGlobalTextCodeOperand(): Text var Op: Code[10]; begin GlobalText := 'g %1'; Op := 'a'; asserterror Error(GlobalText, Op); exit(GetLastErrorText(true)); end;
    procedure FromLocalText(): Text var T: Text; begin T := 'v %1'; asserterror Error(T, 1); exit(GetLastErrorText(true)); end;
    procedure FromConcat(): Text var T: Text; begin T := 'v'; asserterror Error(T + ' w'); exit(GetLastErrorText(true)); end;
    procedure FromStrSubstNo(): Text begin asserterror Error(StrSubstNo(ArgLbl, 'y')); exit(GetLastErrorText(true)); end;

    procedure FieldErrLabel(): Text
    var R: Record "LO Row";
    begin
        R.Id := 1; R.Name := 'Jane';
        asserterror R.FieldError(Name, Lbl);
        exit(GetLastErrorText(true));
    end;

    procedure FieldErrLiteral(): Text
    var R: Record "LO Row";
    begin
        R.Id := 1;
        asserterror R.FieldError(Name, 'some text');
        exit(GetLastErrorText(true));
    end;

    procedure FieldErrBlank(): Text
    var R: Record "LO Row";
    begin
        R.Id := 1;
        asserterror R.FieldError(Name);
        exit(GetLastErrorText(true));
    end;

    procedure FieldErrInfoOption(): Text
    var R: Record "LO Row";
    begin
        R.Id := 1; R.Kind := R.Kind::One;
        asserterror R.FieldError(Kind, ErrorInfo.Create('not allowed'));
        exit(GetLastErrorText(true));
    end;

    procedure FieldErrInfoCollectible(): Text
    var R: Record "LO Row";
    begin
        R.Id := 1; R.Name := 'Jane';
        asserterror R.FieldError(Name, ErrorInfo.Create('not allowed', true));
        exit(GetLastErrorText(true));
    end;

    procedure FieldErrInfoBlankText(): Text
    var R: Record "LO Row";
    begin
        R.Id := 1;
        asserterror R.FieldError(Name, ErrorInfo.Create('not allowed'));
        exit(GetLastErrorText(true));
    end;

    procedure FieldErrInfoLabel(): Text
    var R: Record "LO Row";
    begin
        R.Id := 1; R.Name := 'Jane';
        asserterror R.FieldError(Name, ErrorInfo.Create(Lbl));
        exit(GetLastErrorText(true));
    end;

    procedure FieldErrInfoTextVar(): Text
    var R: Record "LO Row"; T: Text;
    begin
        R.Id := 1; R.Name := 'Jane'; T := 'not allowed';
        asserterror R.FieldError(Name, ErrorInfo.Create(T));
        exit(GetLastErrorText(true));
    end;

    procedure FieldErrInfoMessageSet(): Text
    var R: Record "LO Row"; Info: ErrorInfo;
    begin
        R.Id := 1; R.Name := 'Jane';
        Info := ErrorInfo.Create('not allowed');
        Info.Message := 'other';
        asserterror R.FieldError(Name, Info);
        exit(GetLastErrorText(true));
    end;

    procedure FieldErrInfoEmptyMessageSet(): Text
    var R: Record "LO Row"; Info: ErrorInfo;
    begin
        R.Id := 1; R.Name := 'Jane';
        Info := ErrorInfo.Create();
        Info.Message := '';
        asserterror R.FieldError(Name, Info);
        exit(GetLastErrorText(true));
    end;

    procedure FieldErrGlobalText(): Text
    var R: Record "LO Row";
    begin
        R.Id := 1; GlobalText := 'g';
        asserterror R.FieldError(Name, GlobalText);
        exit(GetLastErrorText(true));
    end;

    procedure TestFieldZeroOption(): Text
    var R: Record "LO Row";
    begin
        R.Id := 1;
        asserterror R.TestField(Kind);
        exit(GetLastErrorText(true));
    end;

    procedure InsertDuplicate(): Text
    var R: Record "LO Blob";
    begin
        R.Code := 'A'; R.Name := 'n1'; R.Insert();
        R.Name := 'n2';
        asserterror R.Insert();
        exit(GetLastErrorText(true));
    end;

    procedure InsertDuplicateUnique(): Text
    var R: Record "LO Blob";
    begin
        R.Code := 'B'; R.Name := 'same'; R.Insert();
        R.Code := 'C';
        asserterror R.Insert();
        exit(GetLastErrorText(true));
    end;

    procedure NothingInFilter(): Text
    var R: Record "LO Row";
    begin
        R.DeleteAll();
        R.Id := 1; R.Insert();
        R.SetRange(Id, 5);
        asserterror R.FindFirst();
        exit(GetLastErrorText(true));
    end;

    procedure TestFieldBlank(): Text
    var R: Record "LO Row";
    begin
        R.Id := 1;
        asserterror R.TestField(Name);
        exit(GetLastErrorText(true));
    end;

    procedure TestFieldValue(): Text
    var R: Record "LO Row";
    begin
        R.Id := 1; R.Name := 'Jane';
        asserterror R.TestField(Name, 'John');
        exit(GetLastErrorText(true));
    end;

    procedure FieldErr(): Text
    var R: Record "LO Row";
    begin
        R.Id := 1; R.Name := 'Jane';
        asserterror R.FieldError(Name);
        exit(GetLastErrorText(true));
    end;

    procedure Missing(): Text
    var R: Record "LO Row";
    begin
        R.DeleteAll();
        asserterror R.Get(99);
        exit(GetLastErrorText(true));
    end;

    procedure Divide(): Text
    var A: Integer; Z: Integer;
    begin
        A := 1;
        asserterror A := A div Z;
        exit(GetLastErrorText(true));
    end;
}
"#;

fn flag(routine: &str) -> String {
    text(run_in(SRC, "LO C", routine))
}

#[test]
fn the_pinned_origins_answer_the_pinned_texts() {
    // P86LastError.al:410 (cleared), :189/:192 (empty Error text).
    assert_eq!(flag("NoError"), "");
    assert_eq!(flag("EmptyLiteral"), "");
    // corpus:"LT P86 Last Error"/ErrorInfo_CustomerContent and the other ErrorInfo cases.
    assert_eq!(
        flag("Info"),
        "This message had personal data removed. The original may still be in transient telemetry. Find it using the transientTelemetryId."
    );
    // corpus:"LT P86 Last Error"/PlainError_Exclude, corpus:"LT PnF LastErr Flag"/Flag_ErrorWithArgument, corpus:"LT PnF LastErr Flag"/Flag_ErrorPlain.
    assert_eq!(
        flag("Literal"),
        "Use ERROR with a text constant to improve telemetry details"
    );
    // corpus:"LT P86 Last Error"/TestField_Exclude (blank), corpus:"LT P86 Last Error"/TestField_Exclude (value), corpus:"LT P70 LastErr Flag Rt"/Flag_TestFieldForms.
    assert_eq!(
        flag("TestFieldBlank"),
        "Name must have a value in LO Row: <redacted>. It cannot be zero or empty."
    );
    assert_eq!(
        flag("TestFieldValue"),
        "Name must be equal to '<redacted>'  in LO Row: <redacted>. Current value is '<redacted>'."
    );
    // corpus:"LT P86 Last Error"/FieldError_Exclude.
    assert_eq!(flag("FieldErr"), "FieldError for incorrect value of LO Row.Name");
    // corpus:"LT P86 Last Error"/RuntimeError_NotFound, corpus:"LT P70 LastErr Flag Rt"/Flag_ModifyDeleteGetMissing.
    assert_eq!(
        flag("Missing"),
        "The LO Row does not exist. Identification fields and values: <redacted>"
    );
    // corpus:"LT P86 Last Error"/RuntimeError_Other.
    assert_eq!(flag("Divide"), "Attempted to divide by zero.");
}

#[test]
fn the_text_forms_of_error_and_fielderror_answer_the_pinned_texts() {
    // corpus:"LT Err Text Exclude Label"/ExcludeFlag_LabelNoArgs, corpus:"LT Err Text Exclude Label"/ExcludeFlag_LabelWithArgs (a global Label, before substitution).
    assert_eq!(flag("FromLabel"), "a label text");
    assert_eq!(flag("FromLabelArgs"), "label with %1");
    // corpus:"LT LET TextVar"/ErrorTextVariable_Asserterror_ExcludeFlag; corpus:"LT Err Text Exclude Label"/ExcludeFlag_LabelWithArgs.
    let use_error = "Use ERROR with a text constant to improve telemetry details";
    assert_eq!(flag("FromLocalText"), use_error);
    assert_eq!(flag("FromConcat"), use_error);
    assert_eq!(flag("FromStrSubstNo"), use_error);
    // corpus:"LT Err Text Exclude Label"/ExcludeFlag_FieldErrorWithLabelAndValue; corpus:"LT P86 Last Error"/FieldError_Exclude; corpus:"LT FET FieldError Text"/FieldErrorBlank_NoMessage_ExcludeFlag.
    assert_eq!(
        flag("FieldErrLabel"),
        "FieldError on field LO Row.Name, message: a label text"
    );
    assert_eq!(
        flag("FieldErrLiteral"),
        "FieldError on field LO Row.Name, message: Use FIELDERROR with a text constant to improve Telemetry details."
    );
    assert_eq!(flag("FieldErrBlank"), "FieldError for unspecified value of LO Row.Name");
    // corpus:"LT TFE TestField Flag"/TestFieldOption_ZeroAndMismatch_ExcludeFlag.
    assert_eq!(
        flag("TestFieldZeroOption"),
        "Kind must not be Zero in LO Row: <redacted>"
    );
    // corpus:"LT DUP Insert Flag"/InsertDuplicate_SingleKey_ExcludeFlag, corpus:"LT DUP Insert Flag"/InsertDuplicate_UniqueSecondaryKey_ExcludeFlag.
    assert_eq!(
        flag("InsertDuplicate"),
        "The record in table LO Blob already exists. Identification fields and values: <redacted>"
    );
    assert_eq!(
        flag("InsertDuplicateUnique"),
        "There is already a record in table LO Blob that has the same values in a unique index for the following fields: <redacted>"
    );
    // corpus:"LT FND Find Flag"/FindNothingInFilter_NonEmptyTable_ExcludeFlag.
    assert_eq!(
        flag("NothingInFilter"),
        "There is no LO Row within the filter.\\\\Filters: <redacted>"
    );
}

#[test]
fn an_error_text_of_an_unpinned_form_is_refused() {
    // Error(<global Text variable>, <Code operand>) is unmeasured (error-global-text-forms measures Integer, Decimal, Boolean, Date and Text operands).
    // A FieldError with a global Text variable is unmeasured too.
    for routine in ["FromGlobalTextCodeOperand", "FieldErrGlobalText"] {
        match run_in(SRC, "LO C", routine) {
            Err(Signal::Unsupported(m)) => assert!(m.contains("does not pin"), "{routine}: {m}"),
            other => panic!("{routine}: {other:?}"),
        }
    }
}

#[test]
fn a_fielderror_errorinfo_answers_the_measured_fields_and_creations() {
    // corpus-pr2462:"LT EXI FieldError Info" FieldTypes, CreateLiteral, BlankRow, CreateLabel, CreateVariable, MessageProperty,
    // EmptyMessage, through assumption `last-error-flag-runtime-errors`.
    for (routine, want) in [
        ("FieldErrInfoOption", "FieldError on field LO Row.Kind"),
        ("FieldErrInfoCollectible", "FieldError on field LO Row.Name"),
        ("FieldErrInfoBlankText", "FieldError on field LO Row.Name"),
        ("FieldErrInfoLabel", "FieldError on field LO Row.Name"),
        ("FieldErrInfoTextVar", "FieldError on field LO Row.Name"),
        ("FieldErrInfoMessageSet", "FieldError on field LO Row.Name"),
        (
            "FieldErrInfoEmptyMessageSet",
            "FieldError for incorrect value of LO Row.Name",
        ),
    ] {
        match run_in(SRC, "LO C", routine) {
            Ok(v) => assert_eq!(text(Ok(v)), want, "{routine}"),
            other => panic!("{routine}: {other:?}"),
        }
    }
}

/// `FieldError(Name, Info)` on a filled Text field, with `Info` created by `create` and then `after` run on it.
fn info_after(create: &str, after: &str) -> Result<al_builtins::value::Value, Signal> {
    let src = format!(
        "table 69873 \"LO Info Row\" {{ fields {{ field(1; Id; Integer) {{ }} field(2; Name; Text[30]) {{ }} }} keys {{ key(PK; Id) {{ }} }} }}
         codeunit 69874 \"LO Info\" {{
             procedure F(): Text
             var R: Record \"LO Info Row\"; Info: ErrorInfo; D: Dictionary of [Text, Text]; T: Text;
             begin
                 R.Id := 1; R.Name := 'Jane';
                 Info := {create};
                 {after}
                 asserterror R.FieldError(Name, Info);
                 exit(GetLastErrorText(true));
             end;
         }}"
    );
    run_in(&src, "LO Info", "F")
}

#[test]
fn a_fielderror_errorinfo_answers_only_after_a_measured_write() {
    // The pin sets nothing after Create (corpus:"LT SN LET More Forms"/TryFieldErrorInfo, corpus:"LT SN LET More Forms"/FieldErrorInfoAndBlankDateTime_ExcludeFlag).
    // Writes of Message, Title, DetailedMessage, DataClassification and ErrorType go through assumption
    // `last-error-flag-runtime-errors` (corpus-pr2462:"LT EXI FieldError Info" SetAfterCreate, MessageProperty).
    let pinned = [
        (
            "ErrorInfo.Create('not allowed')",
            "FieldError on field LO Info Row.Name",
        ),
        (
            "ErrorInfo.Create()",
            "FieldError for incorrect value of LO Info Row.Name",
        ),
    ];
    for (create, want) in pinned {
        // A read changes nothing.
        for after in [
            "",
            "T := Info.Title; T := Info.Message; T := Format(Info.FieldNo);",
            "Info.DataClassification := DataClassification::SystemMetadata;",
            "Info.ErrorType := ErrorType::Internal;",
            "Info.DetailedMessage := 'd';",
            "Info.Title := 't';",
            "Info.Message := Info.Message;",
        ] {
            assert_eq!(text(info_after(create, after)), want, "{create} {after}");
        }
        for after in [
            "Info.Verbosity := Verbosity::Warning;",
            "Info.FieldNo := 2;",
            "Info.RecordId := R.RecordId;",
            "Info.PageNo := 1;",
            "Info.CustomDimensions := D;",
            "Info.CustomDimensions.Add('k', 'v');",
            "Info.AddAction('a', 50000, 'b');",
            "Info.AddNavigationAction();",
            "Info.ControlName := 'c';",
            "Info.TableId := 1;",
            "Info.SystemId := CreateGuid();",
            "Info.Collectible := Info.Collectible;",
        ] {
            match info_after(create, after) {
                Err(Signal::Unsupported(m)) => assert!(m.contains("does not pin"), "{create} {after}: {m}"),
                other => panic!("{create} {after}: {other:?}"),
            }
        }
    }
}
