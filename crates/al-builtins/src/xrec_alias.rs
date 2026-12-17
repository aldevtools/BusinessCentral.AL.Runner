//! What a record buffer remembers of an xRec shared through a var parameter (assumption `xrec-var-param-alias`, al-vm
//! `records/write_call_xrec.rs` `Session::write_call_var_param_xrec`): a procedure on Rec that gets the xRec of a trigger bound
//! to a var parameter shares it as its own, so a write through the parameter shows in the procedure's xRec (corpus PR 1912
//! XRecParam*.al). Only a value that came from such a write differs from main's answer, so only a read of one marks the id.
//!
//! The mark rides on the buffer ([`SharedXrecWatch`]). While the procedure runs, the shared xRec watches its fields against the
//! call's copy; a copy taken from it (`RecordState::copy_as_new_variable`, an assignment, `Copy`, a page that takes the
//! record) decides at the copy whether it holds such a value and keeps that answer, so a later write of the copy's own code
//! does not mark it, and a copy that is never read marks nothing.

use crate::value::Value;
use std::rc::Rc;

/// The alias state of a record buffer ([`crate::value::RecordState::alias_watch`]).
#[derive(Clone, Debug, Default)]
pub enum SharedXrecWatch {
    /// No alias: the buffer is not a shared xRec and holds nothing a shared xRec wrote.
    #[default]
    None,
    /// The buffer is an xRec a procedure on Rec shares while it runs; `base` holds the fields of the call's copy.
    Window {
        base: Rc<[Value]>,
        /// The procedure named its xRec (a read or a write by its name) while it ran: only then a value that differs from the
        /// call's copy is a read main answers differently, for a read of the parameter alone sees what main gives.
        named: bool,
        /// The route measures what a sink does with the buffer (corpus PR 2360 `XRecVarSinksTests.al`): a table procedure of a
        /// normal record called from the table's own trigger or from an extension's OnBefore or OnAfter trigger. A copy taken
        /// on another route that holds a written value is [`SharedXrecWatch::Unmeasured`].
        sinks: bool,
    },
    /// The buffer is a copy that holds a value written through a shared xRec, taken on a route whose sinks the cells measure.
    Carried,
    /// The buffer is a copy that holds such a value, taken on a route whose sinks no cell measures: a read of it refuses.
    Unmeasured,
}

impl SharedXrecWatch {
    /// Whether a read of a buffer with `fields` shows a value a write through the shared xRec put there.
    pub fn written(&self, fields: &[Value]) -> bool {
        match self {
            SharedXrecWatch::None => false,
            SharedXrecWatch::Window { base, named, .. } => *named && !Self::same(base, fields),
            SharedXrecWatch::Carried | SharedXrecWatch::Unmeasured => true,
        }
    }

    /// Whether the procedure named its xRec and the buffer still holds the call's copy: a read answers as main's copy does, and
    /// flags as the read of that copy does.
    pub fn named_unchanged(&self, fields: &[Value]) -> bool {
        matches!(self, SharedXrecWatch::Window { base, named: true, .. } if Self::same(base, fields))
    }

    /// Whether a read of the fields at `positions` (the primary key) shows a value a write through the shared xRec put there.
    /// A copy that holds such a value no longer knows which fields it changed: it counts as written.
    pub fn written_at(&self, fields: &[Value], positions: &[usize]) -> bool {
        match self {
            SharedXrecWatch::None => false,
            SharedXrecWatch::Window { base, named, .. } => {
                *named
                    && positions
                        .iter()
                        .any(|&i| !matches!((base.get(i), fields.get(i)), (Some(a), Some(b)) if a.identical(b)))
            }
            SharedXrecWatch::Carried | SharedXrecWatch::Unmeasured => true,
        }
    }

    /// The state of a copy of a buffer with this state and `fields`: [`SharedXrecWatch::Carried`] (or
    /// [`SharedXrecWatch::Unmeasured`], when the buffer's route measures no sink) when the buffer shows such a value now, else
    /// none.
    pub fn copied(&self, fields: &[Value]) -> SharedXrecWatch {
        match self {
            _ if !self.written(fields) => SharedXrecWatch::None,
            SharedXrecWatch::Window { sinks: true, .. } | SharedXrecWatch::Carried => SharedXrecWatch::Carried,
            _ => SharedXrecWatch::Unmeasured,
        }
    }

    /// Whether the buffer shows a written value that a sink has no cell for: `measured` false for a kind of sink no cell
    /// measures (an opened page, RunModal, a handler), else a buffer of a route without measured sinks.
    pub fn unmeasured_sink(&self, fields: &[Value], measured: bool) -> bool {
        self.written(fields) && (!measured || matches!(self.copied(fields), SharedXrecWatch::Unmeasured))
    }

    /// A copy or an assignment into a buffer with this state brings `copied` (from [`SharedXrecWatch::copied`]): a shared xRec keeps
    /// watching its own fields (a record assigned to it differs from the call's copy, so a read of it marks); every other
    /// buffer takes the copy's answer.
    pub fn take_over(&mut self, copied: SharedXrecWatch) {
        if !matches!(self, SharedXrecWatch::Window { .. }) {
            *self = copied;
        }
    }

    /// Some of the fields of a buffer with state `copied` (from [`SharedXrecWatch::copied`]) went into this one: it holds such a
    /// value from now on, whatever it held before.
    pub fn add_fields_from(&mut self, copied: SharedXrecWatch) {
        if !matches!(copied, SharedXrecWatch::None) && !matches!(self, SharedXrecWatch::Window { .. }) {
            *self = copied;
        }
    }

    /// The procedure that shares this xRec named it: from now on a differing value is one main answers differently.
    pub fn name(&mut self) {
        if let SharedXrecWatch::Window { named, .. } = self {
            *named = true;
        }
    }

    /// Whether this is [`SharedXrecWatch::Unmeasured`].
    pub fn is_unmeasured(&self) -> bool {
        matches!(self, SharedXrecWatch::Unmeasured)
    }

    /// Whether this is [`SharedXrecWatch::None`].
    pub fn is_none(&self) -> bool {
        matches!(self, SharedXrecWatch::None)
    }

    fn same(a: &[Value], b: &[Value]) -> bool {
        a.len() == b.len() && a.iter().zip(b).all(|(x, y)| x.identical(y))
    }
}
