use super::*;
#[test]
fn the_table_finds_what_the_scan_found_for_every_id_and_nothing_for_other_text() {
    let mut ids = registered_ids();
    ids.extend(crate::platform_native::entries().map(|(i, _)| i));
    assert!(ids.len() > 500, "{}", ids.len());
    for id in ids {
        let (a, b) = (source_in_table(id), source_by_scan(id));
        assert!(a.is_some() && b.is_some() && lookup(id).is_some(), "{id}");
        assert_eq!(a, b, "{id}");
    }
    for id in ["", "Nope.Nothing#9", "System.StrLen", "system.strlen#1"] {
        assert!(lookup(id).is_none() && source_by_scan(id).is_none(), "{id}");
    }
}

// TestField with an ErrorInfo is implemented (issue 41): a check that holds raises nothing, a failing one
// is refused at run time (al-vm recmeta.rs `test_field`, al-vm/tests/store/scm_service_41.rs). Issue 42 refused
// it at lowering; that entry is gone because `lookup` now finds the ids.
#[test]
fn test_field_with_an_error_info_is_implemented_not_refused_at_lowering() {
    for id in ["Record.TestField#2", "Record.TestField#4"] {
        assert!(lookup(id).is_some(), "{id}");
    }
}

// GetDotNetType is pinned by the OnPrem DotNet corpus app (tests/al-language-onprem-dotnet/dotnet/dotnet-interop,
// DotNetType*.al); the VM runs it through `Ctx::session_op`.
#[test]
fn get_dot_net_type_is_implemented_not_refused_at_lowering() {
    assert!(lookup("System.GetDotNetType#1").is_some());
}

#[derive(Default)]
pub(crate) struct TestCtx {
    err: AlError,
    install: bool,
    in_test: bool,
    pub(crate) result_ignored: bool,
    /// What `held_by_temp_blob_impl` answers for every buffer.
    pub(crate) temp_blob_impl: bool,
    /// What `held_by_temporary_table_test_local` answers for every buffer.
    pub(crate) temporary_table_local: bool,
    /// The run's target: `gate` and `http_probe_1424_measured` read it.
    pub(crate) target: Option<al_version::Target>,
    /// What `format_composite` answers for a Record or a RecordRef: `None` as without a table schema.
    pub(crate) composite: Option<String>,
    /// What `codeunit_shape` answers for every id: `None` as the default of a session without a program.
    pub(crate) codeunit_shape: Option<super::CodeunitShape>,
    /// What `codeunit_procedure` answers: the procedures every codeunit declares and whether it is of the app under test;
    /// `None` as for a codeunit that was not compiled.
    pub(crate) procedures: Option<(&'static [&'static str], bool)>,
    /// What `language` answers: `None` as before any `GlobalLanguage` (1033).
    pub(crate) language: Option<i32>,
}
impl FormatCtx for TestCtx {
    fn enum_name(&self, _id: u32, o: i32) -> String {
        format!("E{o}")
    }
    fn language(&self) -> i32 {
        self.language.unwrap_or(1033)
    }
}
impl Ctx for TestCtx {
    fn gate(&self, gate: al_version::Gate) -> bool {
        al_version::gate_on(self.target.as_ref(), gate)
    }

    fn http_probe_1424_measured(&self) -> bool {
        crate::assumptions::measured_in(
            self.target.as_ref(),
            al_version::http_probe_1424_measured(self.target.as_ref()),
        )
    }

    fn format_composite(&mut self, _v: &Value) -> Option<Result<String, Signal>> {
        self.composite.clone().map(Ok)
    }
    fn held_by_temp_blob_impl(&self, _b: &crate::stream::BlobRef) -> bool {
        self.temp_blob_impl
    }
    fn held_by_temporary_table_test_local(&self, _b: &crate::stream::BlobRef) -> bool {
        self.temporary_table_local
    }
    fn temporary_table_blob_line_breaks_measured(&self) -> bool {
        let target = self.target.as_ref();
        crate::assumptions::measured_in(target, al_version::temporary_table_blob_line_breaks_measured(target))
    }
    fn codeunit_shape(&self, _id: u32) -> super::CodeunitShape {
        self.codeunit_shape.unwrap_or(super::CodeunitShape::UNKNOWN)
    }
    fn codeunit_procedure(&self, _id: u32, name: &str) -> super::ProcedureLookup {
        match self.procedures {
            None => super::ProcedureLookup::Unknown,
            Some((p, _)) if p.iter().any(|n| n.eq_ignore_ascii_case(name)) => super::ProcedureLookup::Declared,
            Some((_, own_app)) => super::ProcedureLookup::NotDeclared { own_app },
        }
    }
    fn last_error(&self) -> AlError {
        self.err.clone()
    }
    fn set_last_error(&mut self, e: AlError) {
        self.err = e;
    }
    fn record(&mut self, m: RecordOp, _: Option<&mut Value>, _: &mut [Value]) -> Result<Value, Signal> {
        Err(Signal::Unsupported(m.name().into()))
    }
    fn commit(&mut self) -> Result<(), Signal> {
        Ok(())
    }
    fn new_guid(&mut self) -> [u8; 16] {
        [1; 16]
    }
    fn install_scope(&self) -> bool {
        self.install
    }
    fn in_test_run(&self) -> bool {
        self.in_test
    }
    fn ret_used(&self) -> bool {
        !self.result_ignored
    }
}

#[test]
fn variant_conversions_and_log_message() {
    assert!(matches!(
        call("System.Variant2Date#1", vec![Value::Date(5, false)]),
        Ok(Value::Date(5, false))
    ));
    assert!(matches!(
        call("System.Variant2Time#1", vec![Value::Time(7)]),
        Ok(Value::Time(7))
    ));
    assert!(matches!(
        call("System.Variant2Date#1", vec![Value::Integer(1)]),
        Err(Signal::Unsupported(_))
    ));
    assert!(matches!(
        call("Session.LogMessage#2", vec![t("E"), t("m")]),
        Ok(Value::Null)
    ));
    // The security audit log has no effect AL can see, like LogSecurityAudit.
    assert!(matches!(
        call(
            "Session.LogAuditMessage#1",
            vec![
                t("D"),
                Value::Integer(0),
                Value::Integer(0),
                Value::Integer(1),
                Value::Integer(0)
            ]
        ),
        Ok(Value::Null)
    ));
}

#[test]
fn start_session_answers_false_in_install_and_is_refused_in_a_test_run() {
    let run = |ctx: &mut TestCtx| {
        let mut args = vec![Value::Integer(777), Value::Integer(60448)];
        lookup("Session.StartSession#1").unwrap()(ctx, None, &mut args)
    };
    // corpus:"Test Install StartSession"/TestInstall_StartSessionReturnsFalseAndLeavesSessionId, corpus:"Test Install StartSession"/TestInstall_StartSessionWithoutReturnValueRaisesNoError
    let mut install = TestCtx {
        install: true,
        ..Default::default()
    };
    assert!(matches!(run(&mut install), Ok(Value::Boolean(false))));
    let mut plain = TestCtx {
        install: true,
        result_ignored: true,
        ..Default::default()
    };
    assert!(matches!(run(&mut plain), Ok(Value::Null)));
    // corpus:"Test StartSession Record"/StartSession_FromATestCodeunit_IsRefusedUnderCodeunitIsolation
    let mut test = TestCtx {
        in_test: true,
        ..Default::default()
    };
    assert!(matches!(run(&mut test), Err(Signal::Error(e)) if e.message.contains(
        "can only be started in tests that are run by a TestRunner that has TestIsolation set to Disabled")));
    assert!(matches!(run(&mut TestCtx::default()), Err(Signal::Unsupported(_))));
}

pub(crate) fn call(id: &str, args: Vec<Value>) -> Result<Value, Signal> {
    let f = lookup(id).unwrap_or_else(|| panic!("{id} not registered"));
    let mut args = args;
    f(&mut TestCtx::default(), None, &mut args)
}
pub(crate) fn t(s: &str) -> Value {
    Value::Text(s.into())
}
fn text(r: Result<Value, Signal>) -> String {
    match r {
        Ok(Value::Text(s)) => s.to_string(),
        other => panic!("{other:?}"),
    }
}
fn int(r: Result<Value, Signal>) -> i32 {
    match r {
        Ok(Value::Integer(i)) => i,
        other => panic!("{other:?}"),
    }
}

#[test]
fn every_registered_id_is_in_the_catalog() {
    let cat = crate::catalog::Catalog::load();
    let ids: Vec<String> = cat.signatures.iter().map(|s| cat.id(s)).collect();
    // Ids lowering picks for a call of a catalog overload that needs another implementation (`Evaluate` into an Option variable).
    let derived = [
        "System.EvaluateVariableOption#1",
        "System.EvaluateMemberlessVarOption#1",
        "System.EvaluateMemberlessVarOptionElement#1",
        "System.EvaluateBounded#1",
        "System.EvaluateDateVariable#1",
        "System.EvaluateEnumField#1",
        "System.EvaluateEnumVariable#1",
        "System.EvaluateOptionField#1",
        "System.EvaluateIsolationLevelVariable#1",
        "System.EvaluateLocalVariable#1",
        "System.FormatVariant#1",
        "TextBuilder.AppendVariant#1",
        "RecordRef.GetTableVariant#1",
        "FieldRef.SetRangeTyped#1",
        "FieldRef.SetRangeVariant#1",
        "FieldRef.SetRangeMixed#1",
        "FieldRef.SetFilterTyped#1",
        "FieldRef.SetFilterVariant#1",
        "FieldRef.SetFilterLabel#1",
        "FieldRef.SetRangeFieldRefValue#1",
        "FieldRef.ValueInteger#1",
        "Record.SetRangeVariant#1",
        "Record.SetRangeFieldRefValue#1",
        "Record.SetRangeVariantFieldRefValue#1",
        "Record.SetFilterVariant#1",
        "Record.SetRangeText#1",
        "Record.SetFilterText#1",
        "Record.SetFilterFieldRefValue#1",
        "FieldRef.SetFilterFieldRefValue#1",
        "TestField.SetValueVariant#1",
        "Record.ValidateVariant#1",
        "System.FormatDecimalField#1",
        "System.FormatAutoFormatField#1",
        "System.AutoFormatWriterGuard#1",
        "System.FormatOptionColumn#1",
        "System.FormatRecordId#1",
        "System.FromIsolationLevel#1",
        "System.ClearWithEventsTimer#1",
        "System.OptionCaptionML#1",
        "Dialog.ErrorNotLiteral#1",
        "Dialog.ErrorConstant#1",
        "Dialog.ErrorComputed#1",
        "Record.FieldErrorConstant#1",
        "Record.FieldErrorComputed#1",
        "ErrorInfo.CreateLiteral#1",
        "TextBuilder.AppendFieldValue#1",
        "Media.ToVariant#1",
        "Interface.AssertAssigned#1",
        "Variant.FromOptionField#1",
        "Variant.FromTextConstant#1",
        "Variant.FromTransactionType#1",
        "Variant.IntoInteger#1",
        "Variant.IntoOption#1",
        "Variant.Into#1",
        "InStream.OwnerOutOfScope#1",
        "System.TranslatedText#1",
        "System.TextConstText#1",
        "Blob.LengthSign#1",
        "System.AbsFieldValue#1",
    ];
    for id in registered_ids().into_iter().filter(|id| !derived.contains(id)) {
        assert!(ids.iter().any(|i| i == id), "{id} is not a catalog overload id");
    }
}

#[test]
fn format_with_length_and_standard_format() {
    assert_eq!(text(call("System.Format#1", vec![Value::Integer(42)])), "42");
    assert_eq!(
        text(call("System.Format#1", vec![Value::Integer(42), Value::Integer(5)])),
        "   42"
    );
    assert_eq!(
        text(call(
            "System.Format#1",
            vec![Value::Boolean(true), Value::Integer(0), Value::Integer(2)]
        )),
        "1"
    );
}

// A standard format number a type does not have raises the pinned error, not a panic that takes the whole codeunit down
// (text/TestProbeTextDateFormatContracts.al:Dates_Format_Time, Dates_Format_DateTime, Dates_Format_Duration).
#[test]
fn format_number_a_type_does_not_have_raises_the_pinned_error() {
    for (v, ty) in [
        (Value::Duration(3_600_000), "Duration"),
        (Value::Time(43_200_001), "Time"),
        (Value::DateTime(5), "DateTime"),
    ] {
        let args = vec![v, Value::Integer(0), Value::Integer(7)];
        let Err(Signal::Error(e)) = call("System.Format#1", args) else {
            panic!("{ty}: format 7 must raise");
        };
        assert_eq!(
            (e.message.as_str(), e.code.as_str()),
            (
                format!("Standard format number 7 does not exist for the type '{ty}'.").as_str(),
                "InvalidStandardFormat"
            )
        );
    }
}

#[test]
fn a_duration_format_number_that_does_not_exist_raises() {
    // text/TestProbeTextDateFormatContracts.al:Dates_Format_Duration, `duration_fmt_5`.
    let Err(Signal::Error(e)) = call(
        "System.Format#1",
        vec![Value::Duration(86_400_000), Value::Integer(0), Value::Integer(5)],
    ) else {
        panic!("format 5 of a Duration must raise");
    };
    assert_eq!(e.code, "InvalidStandardFormat");
}

#[test]
fn the_call_stack_of_a_recorded_error_is_refused_not_invented() {
    // corpus:"Test Codeunit Al Call Stack" expects AL frames such as `(CodeUnit 60211)`. The VM
    // fills them in (al-vm/tests/language/call_stack.rs); an error that has no frame gets a marker no text function reads.
    let mut ctx = TestCtx::default();
    let f = lookup("System.GetLastErrorCallStack#1").unwrap();
    assert!(matches!(f(&mut ctx, None, &mut []), Ok(Value::Text(ref s)) if s.is_empty()));
    ctx.set_last_error(AlError {
        message: "boom".into(),
        code: "Dialog".into(),
        call_stack: String::new(),
        ..Default::default()
    });
    let Ok(stack @ Value::Text(_)) = f(&mut ctx, None, &mut []) else {
        panic!("a call stack is returned after an error")
    };
    assert!(matches!(&stack, Value::Text(s) if !s.is_empty()));
    assert!(text_of(&stack).is_none(), "its content cannot be inspected");
}

// corpus:"Test System Extended"/StrCheckSum_DefaultParameters_ReturnsNonNegative, corpus:"Test System Extended"/StrCheckSum_WithWeightString_ReturnsNonNegative, corpus:"Test System Extended"/StrCheckSum_WithModulus_ReturnsWithinRange, corpus:"Test System Extended"/StrCheckSum_NonZeroString_ReturnsNonZero pins the range; the values are the documentation's formula.
#[test]
fn strchecksum_follows_the_documented_formula() {
    let n = |v: Result<Value, Signal>| int(v);
    assert_eq!(n(call("Text.StrCheckSum#1", vec![t("12345")])), 5);
    assert_eq!(n(call("Text.StrCheckSum#1", vec![t("12345"), t("5432")])), 5); // weights 54321: 35 mod 10 = 5
    assert_eq!(
        n(call(
            "Text.StrCheckSum#1",
            vec![t("12345"), t("5432"), Value::Integer(10)]
        )),
        5
    );
    // The example of the documentation: (7 - (4*1 + 3*2 + 7*3 + 8*4) mod 7) mod 7 = 0.
    assert_eq!(
        n(call(
            "Text.StrCheckSum#1",
            vec![t("4378"), t("1234"), Value::Integer(7)]
        )),
        0
    );
    assert_eq!(n(call("Text.StrCheckSum#1", vec![t("")])), 0);
    // corpus:"PA Scalar Contracts"/StrCheckSum_NonDigitSource and the StrCheckSum tests after it.
    for (args, message) in [
        (vec![t("12a")], "The value string must be numeric."),
        (
            vec![t("12"), t("123")],
            "The weight parameter cannot be longer than the value string.",
        ),
    ] {
        let Err(Signal::Error(e)) = call("Text.StrCheckSum#1", args) else {
            panic!("{message}");
        };
        assert_eq!((e.message.as_str(), e.code.as_str()), (message, "ALSystemString"));
    }
}

#[test]
fn strlen_counts_utf16() {
    assert_eq!(int(call("Text.StrLen#1", vec![t("abc")])), 3);
    assert_eq!(int(call("Text.StrLen#1", vec![t("😀")])), 2);
}

#[test]
fn strpos_is_one_based_and_zero_when_absent() {
    assert_eq!(int(call("Text.StrPos#1", vec![t("hello"), t("ll")])), 3);
    assert_eq!(int(call("Text.StrPos#1", vec![t("hello"), t("x")])), 0);
}

#[test]
fn copystr() {
    assert_eq!(
        text(call(
            "Text.CopyStr#1",
            vec![t("Hello World"), Value::Integer(1), Value::Integer(5)]
        )),
        "Hello"
    );
    assert_eq!(text(call("Text.CopyStr#1", vec![t("Hello"), Value::Integer(3)])), "llo");
    assert_eq!(
        text(call(
            "Text.CopyStr#1",
            vec![t("Hello"), Value::Integer(4), Value::Integer(10)]
        )),
        "lo"
    );
    // corpus:"PA Text Date Format"/Text_SubstringBounds, `copystr_start0`.
    let Err(Signal::Error(e)) = call("Text.CopyStr#1", vec![t("Hello"), Value::Integer(0)]) else {
        panic!("CopyStr from position 0 must raise");
    };
    assert_eq!(e.code, "OutsidePermittedRange");
}

#[test]
fn strsubstno_formats_its_arguments() {
    assert_eq!(
        text(call(
            "Text.StrSubstNo#1",
            vec![t("%1 and %2"), Value::Integer(7), Value::Boolean(true)]
        )),
        "7 and Yes"
    );
    assert_eq!(text(call("Text.StrSubstNo#1", vec![t("no args")])), "no args");
}

#[test]
fn case_conversion() {
    assert_eq!(text(call("Text.UpperCase#1", vec![t("abc")])), "ABC");
    assert_eq!(text(call("Text.LowerCase#1", vec![t("ABC")])), "abc");
}

// corpus:"LT P86 StrSubstNo"/Sub_FieldWidth and
// corpus:"LT TxB StrSubstNo"/SubstNoHash.
#[test]
fn strsubstno_fills_hash_fields_to_their_width() {
    let sub = |f: &str, a: Vec<Value>| {
        let mut args = vec![t(f)];
        args.extend(a);
        text(call("Text.StrSubstNo#1", args))
    };
    let a = || vec![t("a")];
    assert_eq!(sub("#1####", a()), "a     ");
    assert_eq!(sub("#1#", a()), "a  ");
    assert_eq!(sub("#1", a()), "a ");
    assert_eq!(sub("#####", a()), "#####");
    assert_eq!(sub("#1####x#2####", vec![t("a"), t("b")]), "a     xb     ");
    assert_eq!(sub("#2####", a()), "#2####");
    assert_eq!(sub("#1####%1", a()), "a     a");
    assert_eq!(sub("%1#1####", a()), "aa     ");
    assert_eq!(sub("#1####", vec![]), "#1####");
    assert_eq!(sub("# 1###", a()), "# 1###");
    assert_eq!(sub("#0###", a()), "#0###");
    assert_eq!(sub("##1##", a()), "a    ");
    assert_eq!(sub("#####1", a()), "a     ");
    assert_eq!(sub("#1#1", a()), "a  1");
    assert_eq!(sub("#1", vec![t("abcdef")]), "**");
    assert_eq!(sub("#1###", vec![t("abcdef")]), "*****");
    assert_eq!(sub("#1####", vec![Value::Integer(12)]), "12    ");
    assert_eq!(sub("#1", vec![t("")]), "  ");
    assert_eq!(sub("#1###", vec![Value::Boolean(true)]), "Yes  ");
}

#[test]
fn error_substitutes_and_raises() {
    let Err(Signal::Error(e)) = call("Dialog.Error#2", vec![t("bad %1"), Value::Integer(3)]) else {
        panic!()
    };
    assert_eq!(e.message, "bad 3");
}

#[test]
fn last_error_round_trip() {
    let mut ctx = TestCtx::default();
    ctx.set_last_error(AlError {
        message: "boom".into(),
        code: "Dialog".into(),
        call_stack: String::new(),
        ..Default::default()
    });
    let get = lookup("System.GetLastErrorText#1").unwrap();
    assert!(matches!(get(&mut ctx, None, &mut []), Ok(Value::Text(ref s)) if s == "boom"));
    let code = lookup("System.GetLastErrorCode#1").unwrap();
    assert!(matches!(code(&mut ctx, None, &mut []), Ok(Value::Text(ref s)) if s == "Dialog"));
    lookup("System.ClearLastError#1").unwrap()(&mut ctx, None, &mut []).unwrap();
    assert_eq!(ctx.last_error().message, "");
    assert_eq!(ctx.last_error().exception, ExceptionKind::Cleared);
}

/// The marks an error carries for its readers (`AlError::read_hits`) are set by each reader of the last error and by
/// nothing else: a test that only holds the error stays clean (runner PR 10155 review round 1).
#[test]
fn last_error_readers_mark_read_hits() {
    use crate::assumptions::{Assumption, HitBits, clear_hits, take_hit_bits};
    let a = Assumption::EvaluateRecordIdTableNumber;
    let mut ctx = TestCtx::default();
    for reader in [
        "System.GetLastErrorText#1",
        "System.GetLastErrorText#2",
        "System.GetLastErrorCode#1",
        "System.GetLastErrorCallStack#1",
        "System.GetLastErrorObject#1",
    ] {
        clear_hits();
        ctx.set_last_error(AlError {
            message: "boom".into(),
            code: "Evaluate".into(),
            read_hits: HitBits::EMPTY.with(a),
            ..Default::default()
        });
        assert!(!take_hit_bits().has(a), "{reader}: set_last_error marked");
        let _ = lookup(reader).unwrap()(&mut ctx, None, &mut [Value::Boolean(true)]);
        assert!(take_hit_bits().has(a), "{reader}: not marked");
    }
}

#[test]
fn abs() {
    let r = call("System.Abs#1", vec![Value::Decimal((-2).into())]);
    assert!(matches!(r, Ok(Value::Decimal(d)) if d == 2.into()));
}

#[test]
fn variant_type_tests_use_the_receiver() {
    let f = lookup("Variant.IsInteger#1").unwrap();
    let mut v = Value::Integer(1);
    assert!(matches!(
        f(&mut TestCtx::default(), Some(&mut v), &mut []),
        Ok(Value::Boolean(true))
    ));
    let mut v = Value::Option(0, std::sync::Arc::from(vec![]));
    let f = lookup("Variant.IsOption#1").unwrap();
    assert!(matches!(
        f(&mut TestCtx::default(), Some(&mut v), &mut []),
        Ok(Value::Boolean(true))
    ));
}

// ADR-071 step 1 pins: the refusal payload must not make `Signal` (and so every interpreter step's
// `Result<Value, Signal>`) larger.
const SIGNAL_SIZE: usize = 40;
const RESULT_VALUE_SIGNAL_SIZE: usize = 48;
const RESULT_UNIT_SIGNAL_SIZE: usize = 40;

#[test]
fn the_size_of_a_signal_is_pinned() {
    use std::mem::size_of;
    // Not larger than on main before ADR-071 step 1 (40, 48, 40 bytes); the Refusal payload is the size of a String.
    let now = (
        size_of::<Signal>(),
        size_of::<Result<Value, Signal>>(),
        size_of::<Result<(), Signal>>(),
    );
    assert!(
        now.0 <= SIGNAL_SIZE && now.1 <= RESULT_VALUE_SIGNAL_SIZE && now.2 <= RESULT_UNIT_SIGNAL_SIZE,
        "{now:?}"
    );
}

#[test]
fn an_unsupported_signal_prints_as_its_text() {
    assert_eq!(
        format!("{:?}", Signal::Unsupported("a \"b\"".into())),
        "Unsupported(\"a \\\"b\\\"\")"
    );
}

#[test]
fn an_unsupported_signal_describes_as_its_text() {
    use crate::describe::Describe;
    let s = Signal::Unsupported("not pinned: X".into());
    assert_eq!(s.describe(), "not pinned: X");
    assert_eq!(s.clone().describe(), "not pinned: X");
}

// Code sweep issue 7647 item 1: an id listed twice in the registry lists is dead in all but its first row (`by_name`), and a
// caller that reaches the second answers by an older rule.
#[test]
fn no_builtin_id_is_registered_twice_in_the_registry_lists() {
    let mut seen = std::collections::HashSet::new();
    let twice: Vec<&str> = super::registry::all()
        .map(|(id, _)| *id)
        .filter(|id| !seen.insert(*id))
        .collect();
    assert!(twice.is_empty(), "registered twice: {twice:?}");
}

// `Clear` of a WithEvents Timer (al-runner issue 7832): an unassigned variable stays null; anything that is not a Timer the host
// holds is refused (only the Timer is measured, corpus:"N4 WE Elapsed Only"/ClearIt).
#[test]
fn clear_of_a_with_events_timer_unassigns_only_a_timer() {
    let mut ctx = TestCtx::default();
    let mut args = [Value::Null];
    assert!(matches!(
        super::values::clear_with_events_timer(&mut ctx, None, &mut args),
        Ok(Value::Null)
    ));
    assert!(matches!(args[0], Value::Null));
    let mut args = [Value::Text("x".to_string().into())];
    match super::values::clear_with_events_timer(&mut ctx, None, &mut args) {
        Err(Signal::Unsupported(why)) => assert!(why.contains("WithEvents Timer"), "{why}"),
        other => panic!("{other:?}"),
    }
}

/// The lowest Integer as the dimension raises the out-of-range error like any other dimension outside the array; it does
/// not overflow when the native subtracts 1 (debug builds panicked).
#[test]
fn array_len_with_the_lowest_integer_dimension_raises_out_of_range() {
    let r = call(
        "System.ArrayLen#1",
        vec![Value::Integer(i32::MIN), Value::Integer(3), Value::Integer(4)],
    );
    let Err(Signal::Error(e)) = r else { panic!("{r:?}") };
    assert!(
        e.message
            .contains("The current value is: -2147483648. The permitted range is: from 1 to 2."),
        "{}",
        e.message
    );
}

/// A Decimal dimension that holds a whole number picks that dimension; one with a fraction raises ConversionCast with the
/// Decimal18 text, no rounding (collections/ArrayLenShapes.al ArrayLen_DimType_Decimal `v2`, `v2.5`, `v-0.5` on corpus PR
/// 1881); a BigInteger beyond Integer raises with the Int64 text (ArrayLen_DimType_BigInteger).
#[test]
fn array_len_takes_a_whole_decimal_dimension_and_raises_for_a_fraction_or_a_far_biginteger() {
    let lens = |d: Value| vec![d, Value::Integer(3), Value::Integer(4)];
    let Ok(Value::Integer(4)) = call("System.ArrayLen#1", lens(Value::Decimal(2.into()))) else {
        panic!("a whole Decimal 2 picks dimension 2")
    };
    for (d, shown) in [
        (
            Value::Decimal(rust_decimal::Decimal::new(25, 1)),
            "Microsoft.Dynamics.Nav.Runtime.Decimal18 value 2.5",
        ),
        (
            Value::Decimal(rust_decimal::Decimal::new(-5, 1)),
            "Microsoft.Dynamics.Nav.Runtime.Decimal18 value -0.5",
        ),
        (Value::BigInteger(4_294_967_298), "System.Int64 value 4294967298"),
    ] {
        let r = call("System.ArrayLen#1", lens(d));
        let Err(Signal::Error(e)) = r else { panic!("{r:?}") };
        assert_eq!(
            e.message,
            format!("Overflow under conversion of {shown} to System.Int32.")
        );
    }
}

/// The arguments of `ArrayLen` of a parameter declared `array[3, 4]`: whether the dimension is a constant, the dimension, the
/// array it holds and the declared lengths.
fn parameter_call(constant: bool, dim: i32, held: Value) -> Result<Value, Signal> {
    call(
        "System.ArrayLen#1",
        vec![
            Value::Boolean(constant),
            Value::Integer(dim),
            held,
            Value::Integer(3),
            Value::Integer(4),
        ],
    )
}

/// A parameter that holds an array of the same number of dimensions and cells answers the array's own shape, for a constant
/// dimension and for another (ArrayLenShapes.al ArrayLen_Param2D_Var_Transposed `const d1`: a parameter `array[3, 4]` holding
/// an `array[4, 3]` gives 4).
#[test]
fn array_len_of_a_parameter_answers_the_shape_of_the_array_it_holds() {
    for constant in [true, false] {
        let r = parameter_call(constant, 1, array_of_shape(&[4, 3]));
        assert!(matches!(r, Ok(Value::Integer(4))), "{r:?}");
    }
}

/// A parameter that holds an array of another number of dimensions, of another number of cells, or whose elements no longer
/// fill its shape has no measured answer: a constant dimension folds the declared length as main does, and another
/// dimension is refused as main refuses it (al-runner issue 10152 round 1 of the review).
#[test]
fn array_len_of_a_parameter_keeps_main_for_a_shape_that_is_not_measured() {
    let mut unfilled = array_of_shape(&[4, 3]);
    if let Value::Array(a) = &mut unfilled {
        a.borrow_mut().pop();
    }
    for held in [
        array_of_shape(&[12]),
        array_of_shape(&[2, 3]),
        array_of_shape(&[4, 4]),
        unfilled,
    ] {
        let folded = parameter_call(true, 1, held.clone());
        assert!(matches!(folded, Ok(Value::Integer(3))), "{folded:?}");
        let refused = parameter_call(false, 1, held);
        assert!(matches!(refused, Err(Signal::Unsupported(_))), "{refused:?}");
    }
}

/// The caller's shape answers for every rank from two: the rule reads no rank (the cells of 2 and 3 dimensions follow it
/// alike; no cell measures four, owner rule no-count-caps), for a constant dimension and for another one.
#[test]
fn array_len_of_a_parameter_answers_the_caller_shape_for_any_rank() {
    let declared = [2, 3, 2, 2];
    let call_four = |constant: bool, dim: i32| {
        call(
            "System.ArrayLen#1",
            std::iter::once(Value::Boolean(constant))
                .chain([Value::Integer(dim), array_of_shape(&[3, 2, 2, 2])])
                .chain(declared.iter().map(|n| Value::Integer(*n)))
                .collect(),
        )
    };
    for constant in [true, false] {
        let r = call_four(constant, 1);
        assert!(matches!(r, Ok(Value::Integer(3))), "{r:?}");
    }
}

/// A one-dimensional parameter holds the caller's length for a dimension that is not a constant (ArrayLenShapes.al
/// ArrayLen_OneDimParam_SmallerArgument); a constant dimension folds the declared length, as on main.
#[test]
fn array_len_of_a_one_dimensional_parameter_answers_the_caller_length_for_a_runtime_dimension() {
    let call_one = |constant: bool, held: Value| {
        call(
            "System.ArrayLen#1",
            vec![Value::Boolean(constant), Value::Integer(1), held, Value::Integer(3)],
        )
    };
    for len in [2, 5] {
        let r = call_one(false, array_of_shape(&[len]));
        assert!(matches!(r, Ok(Value::Integer(n)) if n == len as i32), "{r:?}");
        let r = call_one(true, array_of_shape(&[len]));
        assert!(matches!(r, Ok(Value::Integer(3))), "{r:?}");
    }
}

/// A procedure result: the array it returned is evaluated, and the declared shape answers (ArrayLenShapes.al ArrayLen_Result2D).
#[test]
fn array_len_of_a_procedure_result_answers_the_declared_shape() {
    let r = call(
        "System.ArrayLen#1",
        vec![
            Value::Integer(1),
            array_of_shape(&[4, 3]),
            Value::Integer(3),
            Value::Integer(4),
        ],
    );
    assert!(matches!(r, Ok(Value::Integer(3))), "{r:?}");
}

/// A whole Decimal outside the Integer range as the dimension is not measured: refused.
#[test]
fn array_len_refuses_a_whole_decimal_dimension_beyond_integer() {
    let r = call(
        "System.ArrayLen#1",
        vec![
            Value::Decimal(3_000_000_000_i64.into()),
            Value::Integer(3),
            Value::Integer(4),
        ],
    );
    assert!(matches!(r, Err(Signal::Unsupported(_))), "{r:?}");
}

fn array_of_shape(dims: &[u32]) -> Value {
    Value::default_for(&crate::value::RtType::Array(
        dims.to_vec(),
        Box::new(crate::value::RtType::Integer),
    ))
}

/// The translated Label cut (`registry::label_within_max_length`), as UTF-16 units: a text longer than MaxLength units reads
/// its first MaxLength units (corpus PR 1880 LabelMaxLengthShapesDa.al:281-307, corpus PR 1896 at 425afaf5
/// LabelMaxLengthGeneralDa.al:759-789); a text within MaxLength stays whole.
fn label_cut(text: &str, max: usize) -> Vec<u16> {
    super::registry::label_within_max_length(text.to_string(), max).units()
}

fn units(s: &str) -> Vec<u16> {
    s.encode_utf16().collect()
}

#[test]
fn label_cut_reads_the_first_max_length_units() {
    assert_eq!(label_cut("Abcdef", 3), units("Abc"));
    assert_eq!(label_cut("Abcdefgh", 6), units("Abcdef"));
    // A pair split by the cut keeps its high half; a pair before the cut stays whole.
    assert_eq!(label_cut("Ab\u{1F600}cd", 3), vec![65, 98, 0xD83D]);
    assert_eq!(label_cut("Ab\u{1F600}", 3), vec![65, 98, 0xD83D]);
    assert_eq!(label_cut("\u{1F600}abcd", 3), vec![0xD83D, 0xDE00, 97]);
}

#[test]
fn label_cut_keeps_a_text_within_max_length() {
    assert_eq!(label_cut("Abc", 3), units("Abc"));
    assert_eq!(label_cut("Ab\u{1F600}", 4), units("Ab\u{1F600}"));
}
