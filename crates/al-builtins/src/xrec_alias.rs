//! What a record buffer remembers of an xRec shared through a var parameter (assumption `xrec-var-param-alias`, al-vm
//! `records/write_call_xrec.rs` `Session::write_call_var_param_xrec`): a procedure on Rec that gets the xRec of a trigger bound
//! to a var parameter shares it as its own, so a write through the parameter shows in the procedure's xRec (corpus PR 1912
//! XRecParam*.al). Only a value that came from such a write differs from main's answer, so only a read of one marks the id.
//!
//! The mark rides on the buffer ([`AliasWatch`]). While the procedure runs, the shared xRec watches its fields against the
//! call's copy; a copy taken from it (`RecordState::copy_as_new_variable`, an assignment, `Copy`, a page that takes the
//! record) decides at the copy whether it holds such a value and keeps that answer, so a later write of the copy's own code
//! does not mark it, and a copy that is never read marks nothing.

use crate::value::Value;
use std::rc::Rc;

/// The alias state of a record buffer ([`crate::value::RecordState::alias_watch`]).
#[derive(Clone, Debug, Default)]
pub enum AliasWatch {
    /// No alias: the buffer is not a shared xRec and holds nothing a shared xRec wrote.
    #[default]
    None,
    /// The buffer is an xRec a procedure on Rec shares while it runs; `base` holds the fields of the call's copy.
    Window {
        base: Rc<[Value]>,
        /// The procedure named its xRec (a read or a write by its name) while it ran: only then a value that differs from the
        /// call's copy is a read main answers differently, for a read of the parameter alone sees what main gives.
        named: bool,
    },
    /// The buffer is a copy that holds a value written through a shared xRec.
    Carried,
}

impl AliasWatch {
    /// Whether a read of a buffer with `fields` shows a value a write through the shared xRec put there.
    pub fn written(&self, fields: &[Value]) -> bool {
        match self {
            AliasWatch::None => false,
            AliasWatch::Window { base, named } => *named && !Self::same(base, fields),
            AliasWatch::Carried => true,
        }
    }

    /// The state of a copy of a buffer with this state and `fields`: [`AliasWatch::Carried`] when the buffer shows such a
    /// value now, else none.
    pub fn copied(&self, fields: &[Value]) -> AliasWatch {
        if self.written(fields) {
            AliasWatch::Carried
        } else {
            AliasWatch::None
        }
    }

    /// A copy or an assignment into a buffer with this state brings `copied` (from [`AliasWatch::copied`]): a shared xRec keeps
    /// watching its own fields (a record assigned to it differs from the call's copy, so a read of it marks); every other
    /// buffer takes the copy's answer.
    pub fn take_over(&mut self, copied: AliasWatch) {
        if !matches!(self, AliasWatch::Window { .. }) {
            *self = copied;
        }
    }

    /// Some of the fields of a buffer with state `copied` (from [`AliasWatch::copied`]) went into this one: it holds such a
    /// value from now on, whatever it held before.
    pub fn add_fields_from(&mut self, copied: AliasWatch) {
        if matches!(copied, AliasWatch::Carried) && !matches!(self, AliasWatch::Window { .. }) {
            *self = AliasWatch::Carried;
        }
    }

    /// The procedure that shares this xRec named it: from now on a differing value is one main answers differently.
    pub fn name(&mut self) {
        if let AliasWatch::Window { named, .. } = self {
            *named = true;
        }
    }

    /// Whether this is [`AliasWatch::None`].
    pub fn is_none(&self) -> bool {
        matches!(self, AliasWatch::None)
    }

    fn same(a: &[Value], b: &[Value]) -> bool {
        a.len() == b.len() && a.iter().zip(b).all(|(x, y)| x.identical(y))
    }
}
