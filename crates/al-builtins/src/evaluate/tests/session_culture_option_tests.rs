//! The de-DE Option cells of `Evaluate`, measured in a real Business Central de-DE session on 2026-12-12
//! (GlobalLanguage 1031, session locale 1031; `OptEval Probe` codeunit 51331, app 1.0.0.0, tests P80 to P84).

use super::*;
use std::sync::Arc;

fn members() -> Arc<[String]> {
    Arc::from(
        [" ", "Draft", "Active"]
            .iter()
            .map(|s| s.to_string())
            .collect::<Vec<_>>(),
    )
}

/// One `Evaluate` into an Option target with format number 0; `variable` selects the reader the caller uses
/// (`option_text::variable` for an Option variable and a FieldRef without an OptionCaption, `option_text::field`
/// for a field named directly).
fn read(
    ctx: &mut crate::native::tests::TestCtx,
    variable: bool,
    target: Value,
    text: &str,
) -> Result<(Value, Value), Signal> {
    let mut a = [target, Value::Text(text.into())];
    let call = evaluate_with_max(ctx, &mut a, variable, None, false, Place::Variable)?;
    Ok((call, a[0].clone()))
}

fn read_number(
    ctx: &mut crate::native::tests::TestCtx,
    target: Value,
    text: &str,
    number: i32,
) -> Result<(Value, Value), Signal> {
    let mut a = [target, Value::Text(text.into()), Value::Integer(number)];
    let call = evaluate_with_max(ctx, &mut a, true, None, false, Place::Variable)?;
    Ok((call, a[0].clone()))
}

/// The measured cells of both readers: the blank texts name member 0, a name in any case names its member, and
/// an ordinal below the member count names its member.
#[test]
fn a_de_de_session_reads_the_measured_option_cells() {
    let mut ctx = crate::native::tests::TestCtx::with_culture("de-DE", 1031);
    for variable in [true, false] {
        for text in ["", " ", "  "] {
            crate::assumptions::clear_hits();
            match read(&mut ctx, variable, Value::Option(2, members()), text) {
                Ok((Value::Boolean(true), Value::Option(o, _))) => assert_eq!(o, 0, "{text:?} {variable}"),
                other => panic!("{text:?} {variable}: {other:?}"),
            }
            assert!(
                crate::assumptions::take_hits()
                    .contains(&crate::assumptions::Assumption::SessionCultureDeEvaluateOption)
            );
        }
        for (text, want) in [
            ("Draft", 1),
            ("draft", 1),
            ("DRAFT", 1),
            ("Active", 2),
            ("1", 1),
            ("2", 2),
        ] {
            match read(&mut ctx, variable, Value::Option(0, members()), text) {
                Ok((Value::Boolean(true), Value::Option(o, _))) => assert_eq!(o, want, "{text:?} {variable}"),
                other => panic!("{text:?} {variable}: {other:?}"),
            }
        }
        // A text that names nothing: the variable reader answers false with the result used, the value kept and
        // no last error; the field reader refuses it.
        crate::assumptions::clear_hits();
        if variable {
            match read(&mut ctx, variable, Value::Option(2, members()), "Nope") {
                Ok((Value::Boolean(false), Value::Option(o, _))) => assert_eq!(o, 2, "{variable}"),
                other => panic!("Nope {variable}: {other:?}"),
            }
            assert!(crate::native::Ctx::last_error(&ctx).message.is_empty());
            assert!(
                crate::assumptions::take_hits()
                    .contains(&crate::assumptions::Assumption::SessionCultureDeEvaluateOption)
            );
        } else {
            assert!(matches!(
                read(&mut ctx, variable, Value::Option(2, members()), "Nope"),
                Err(Signal::Unsupported(_))
            ));
            assert!(
                !crate::assumptions::take_hits()
                    .contains(&crate::assumptions::Assumption::SessionCultureDeEvaluateOption)
            );
        }
    }
}

/// Every cell the de-DE session did not measure, and the measured statement form of a text that names nothing,
/// refuse through the culture owner.
#[test]
fn every_other_option_cell_refuses() {
    let mut ctx = crate::native::tests::TestCtx::with_culture("de-DE", 1031);
    // An ordinal at or past the member count: BC keeps it on a variable and the field reader rejects it, and
    // only the ordinals below the member count were measured for both readers, so it stays refused.
    assert!(matches!(
        read(&mut ctx, true, Value::Option(0, members()), "3"),
        Err(Signal::Unsupported(_))
    ));
    // The statement form of a text that names nothing raises the German option error in BC, which the reader
    // does not serve.
    ctx.result_ignored = true;
    assert!(matches!(
        read(&mut ctx, true, Value::Option(0, members()), "Nope"),
        Err(Signal::Unsupported(_))
    ));
    ctx.result_ignored = false;
    // Texts with blanks around them and a format number other than 0 are not measured.
    for text in [" Draft", "Draft ", " 1"] {
        assert!(
            matches!(
                read(&mut ctx, true, Value::Option(0, members()), text),
                Err(Signal::Unsupported(_)),
            ),
            "{text:?}"
        );
    }
    assert!(matches!(
        read_number(&mut ctx, Value::Option(0, members()), "Draft", 9),
        Err(Signal::Unsupported(_))
    ));
    // A blank text into an Option without a member declared " ".
    let no_blank: Arc<[String]> = Arc::from(vec!["Draft".to_string(), "Active".to_string()]);
    for text in ["", " "] {
        assert!(
            matches!(
                read(&mut ctx, true, Value::Option(0, no_blank.clone()), text),
                Err(Signal::Unsupported(_))
            ),
            "{text:?}"
        );
    }
    // A platform option keeps its refusal (ClientType).
    let client: Arc<[String]> = Arc::from(
        [
            "Current",
            "Default",
            "Windows",
            "Web",
            "SOAP",
            "OData",
            "NAS",
            "Background",
            "Management",
            "Tablet",
            "Phone",
            "Desktop",
            "Teams",
            "ODataV4",
            "Api",
            "ChildSession",
        ]
        .iter()
        .map(|s| s.to_string())
        .collect::<Vec<_>>(),
    );
    assert!(matches!(
        read(&mut ctx, false, Value::Option(0, client), "Windows"),
        Err(Signal::Unsupported(_))
    ));
}
