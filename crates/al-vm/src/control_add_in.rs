//! Control add-ins (ADR-027 section 3 row 18). A test session has no client, so BC never creates the add-in of a
//! `usercontrol`: every call of one of its procedures raises an error, and its event triggers never run (the runtime has no
//! path that raises them). The page itself works as usual.

use crate::Session;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::{AlError, Signal};
use unicode_general_category::{GeneralCategory as G, get_general_category};

/// The error code of a call of a control add-in procedure.
pub(crate) const NOT_CREATED: &str = "DotNetControlAddInNotCreated";

/// The name the error shows for usercontrol `control`: BC shows the name of the compiled metadata, not the declared one
/// (corpus-pr3167:"LT CQN Tests", assumption `usercontrol-quoted-name`). `None`: the name holds a character, or starts
/// with a kind of character, whose conversion nobody measured. Each arm below is a measured kind, by its Unicode general
/// category.
fn converted_name(control: &str) -> Option<String> {
    let mut shown = String::new();
    let code = |shown: &mut String, unit: u32| shown.push_str(&format!("a{unit}"));
    for (at, c) in control.chars().enumerate() {
        let category = get_general_category(c);
        if at == 0 {
            match category {
                // A leading digit, ASCII or not.
                G::DecimalNumber => shown.push('_'),
                G::LetterNumber | G::NonspacingMark | G::SpacingMark => return None,
                _ => {}
            }
        }
        match c {
            ' ' | '"' => shown.push('_'),
            '_' => shown.push(c),
            c if c.is_ascii_punctuation() => code(&mut shown, u32::from(c)),
            c if c.is_ascii_alphanumeric() => shown.push(c),
            c if c.is_ascii() => return None,
            // Outside the basic plane BC converts each of the two UTF-16 units of a letter.
            c if u32::from(c) > 0xFFFF => match category {
                G::LowercaseLetter | G::UppercaseLetter | G::OtherLetter => {
                    for unit in c.encode_utf16(&mut [0; 2]) {
                        code(&mut shown, u32::from(*unit));
                    }
                }
                _ => return None,
            },
            c => match category {
                G::LowercaseLetter
                | G::UppercaseLetter
                | G::OtherLetter
                | G::LetterNumber
                | G::NonspacingMark
                | G::SpacingMark
                | G::DecimalNumber => shown.push(c),
                G::CurrencySymbol | G::DashPunctuation | G::OtherPunctuation | G::OtherNumber => {
                    code(&mut shown, u32::from(c))
                }
                _ => return None,
            },
        }
    }
    Some(shown)
}

/// What al-sema decided about one call (`ir::Expr::ControlAddInCall`).
pub(crate) struct Call {
    pub control: String,
    pub page: String,
    /// The call keeps the declared name.
    pub as_declared: bool,
    /// The call had arguments, and they ran before it.
    pub evaluated: bool,
}

impl Session {
    /// A call of a procedure of the add-in of a usercontrol (`ir::Expr::ControlAddInCall`).
    ///
    /// From BC 28 it raises 'The control add-in on control <control> on page <page> has not been instantiated.' with code
    /// DotNetControlAddInNotCreated, wherever the call is made: in OnOpenPage, OnAfterGetRecord, OnClosePage, an action and a
    /// TryFunction (corpus:"LT AC ControlAddIn" TZ_* tests, corpus master 01d7177f, BC28PLUS), on a usercontrol with
    /// Visible = false and on one a page extension adds (same file), from a field's OnValidate
    /// (corpus:"LT AC ControlAddIn"/AC_ControlAddIn_ProcedureCallFromFieldTrigger), and on a page variable never opened
    /// (corpus:"LT F3 Addin Calls"/Addin_PageVariableNeverOpened_Calls). How each caller wraps the code
    /// is the caller's (actions, validation, closing the page).
    ///
    /// BC 27 is not pinned: Windows BC 27.5 gave a client callback error through the test runner hub
    /// (corpus:"LT AO TestPage Probes"/AddinProcedureFromAction), so the call refuses there.
    pub(crate) fn control_add_in_call(&mut self, call: &Call) -> Signal {
        let Call {
            control,
            page,
            as_declared,
            evaluated,
        } = call;
        if !self.has(al_version::Gate::ControlAddInNotInstantiatedErrorFrom28) {
            return Signal::unsupported(format!(
                "a call of a procedure of control add-in `{control}` on page `{page}`: what BC does with it before the major the gate names is not pinned"
            ));
        }
        let shown = if *as_declared {
            control.clone()
        } else {
            let Some(shown) = converted_name(control) else {
                return Signal::unsupported(format!(
                    "a call of a procedure of control add-in `{control}` on page `{page}`: which name BC shows for it is not measured"
                ));
            };
            if shown != *control || *evaluated {
                assume(Assumption::UsercontrolQuotedName);
            }
            shown
        };
        Signal::Error(Box::new(AlError {
            message: format!("The control add-in on control {shown} on page {page} has not been instantiated."),
            code: NOT_CREATED.into(),
            ..Default::default()
        }))
    }
}
