//! Control add-ins (ADR-027 section 3 row 18). A test session has no client, so BC never creates the add-in of a
//! `usercontrol`: every call of one of its procedures raises an error, and its event triggers never run (the runtime has no
//! path that raises them). The page itself works as usual.

use crate::Session;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::{AlError, Signal};

/// The error code of a call of a control add-in procedure.
pub(crate) const NOT_CREATED: &str = "DotNetControlAddInNotCreated";

/// The name the error shows for usercontrol `control`, as declared: BC shows the name of the compiled metadata, not the
/// declared one (assumption `usercontrol-quoted-name`). `None`: the name holds a character whose conversion nobody measured.
///
/// A name of only letters, digits, `_` and spaces is shown as declared, unflagged. BC converts a space and a leading digit
/// there too (al-runner issue 12773).
fn shown_name(control: &str) -> Option<String> {
    if control.chars().all(|c| c.is_alphanumeric() || c == '_' || c == ' ') {
        return Some(control.to_string());
    }
    let mut shown = String::new();
    if control.starts_with(|c: char| c.is_ascii_digit()) {
        shown.push('_');
    }
    for c in control.chars() {
        match c {
            ' ' | '"' => shown.push('_'),
            '_' => shown.push(c),
            c if c.is_ascii_punctuation() => shown.push_str(&format!("a{}", u32::from(c))),
            c if c.is_ascii_alphanumeric() || (!c.is_ascii() && c.is_alphabetic()) => shown.push(c),
            _ => return None,
        }
    }
    assume(Assumption::UsercontrolQuotedName);
    Some(shown)
}

impl Session {
    /// A call of a procedure of the add-in of usercontrol `control` on page `page` (`ir::Expr::ControlAddInCall`).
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
    pub(crate) fn control_add_in_call(&mut self, control: &str, page: &str) -> Signal {
        if !self.has(al_version::Gate::ControlAddInNotInstantiatedErrorFrom28) {
            return Signal::unsupported(format!(
                "a call of a procedure of control add-in `{control}` on page `{page}`: what BC does with it before the major the gate names is not pinned"
            ));
        }
        let Some(shown) = shown_name(control) else {
            return Signal::unsupported(format!(
                "a call of a procedure of control add-in `{control}` on page `{page}`: which name BC shows for it is not measured"
            ));
        };
        Signal::Error(Box::new(AlError {
            message: format!("The control add-in on control {shown} on page {page} has not been instantiated."),
            code: NOT_CREATED.into(),
            ..Default::default()
        }))
    }
}
