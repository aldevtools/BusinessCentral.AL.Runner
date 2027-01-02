//! The InStream variables whose kept Unicode decoder the runner follows (al-builtins `stream_text_reader`, assumption
//! `instream-unicode-reader-kept`). Each is known by its cell from the moment it is declared:
//!
//! - a local variable of a routine, also where a parameter hands it on, as the cell is the same
//!   (corpus-pr3271:"LT ISR Tests"/EncodingPairs_FirstStreamRead, corpus-pr3271:"LT ISR Tests"/Parameters);
//! - the only InStream global of the test codeunit that the runner starts, when nothing in that codeunit calls ClearAll
//!   (corpus-pr3271:"LT ISR Tests"/GlobalVariable_2_CreatesUtf16). Whether several globals share a decoder, and what
//!   ClearAll does to them, is not measured (issue 12981).
//!
//! Every other InStream (another global, an array element, a return value, a variable after `:=`) is not in the list, and
//! each of its streams decodes as it says. A cell that ClearAll puts in the place of a global is a new one, so it is not either.

use std::cell::RefCell;
use std::rc::{Rc, Weak};

use al_builtins::library_kind::LibraryKind;
use al_builtins::value::{LibraryValue, RtType, Value};
use al_ir::Routine;

use crate::Session;

const IN_STREAM: RtType = RtType::Library(LibraryKind::InStream);

/// The cells of the followed variables.
#[derive(Default)]
pub(crate) struct StreamVariables(Vec<Weak<RefCell<LibraryValue>>>);

impl StreamVariables {
    fn add(&mut self, v: &Value) {
        let Value::Library(LibraryKind::InStream, cell) = v else {
            return;
        };
        // The variables of ended calls go when the list would grow.
        if self.0.len() == self.0.capacity() {
            self.0.retain(|c| c.strong_count() > 0);
        }
        self.0.push(Rc::downgrade(cell));
    }

    /// Slot `i` of a call of `r` starts with `v`.
    pub(crate) fn declared(&mut self, v: &Value, r: &Routine, i: usize) {
        if i >= r.params && r.ret_local != Some(i) {
            self.add(v);
        }
    }

    /// `v` is the source of an assignment: the variable and its target are no longer followed.
    pub(crate) fn assigned(&mut self, v: &Value) {
        if let Value::Library(LibraryKind::InStream, cell) = v {
            self.0.retain(|c| !std::ptr::eq(c.as_ptr(), Rc::as_ptr(cell)));
        }
    }

    pub(crate) fn follows(&self, v: &Value) -> bool {
        matches!(v, Value::Library(LibraryKind::InStream, cell)
            if self.0.iter().rev().any(|c| std::ptr::eq(c.as_ptr(), Rc::as_ptr(cell))))
    }
}

impl Session {
    /// The runner starts codeunit `object` on the new instance with `globals`.
    pub(crate) fn follow_global_stream(&mut self, object: usize, globals: &[Value]) {
        let o = &self.engine.program.objects[object];
        let streams = |t: &RtType| *t == IN_STREAM || matches!(t, RtType::Array(_, el) if **el == IN_STREAM);
        let mut slots = (o.globals.iter().enumerate()).filter(|(_, s)| streams(&s.ty));
        let (Some((only, _)), None) = (slots.next(), slots.next()) else {
            return;
        };
        if Self::is_test_codeunit(o)
            && !self.engine.object_facts[object].single_instance
            && !(o.routines.iter()).any(|r| crate::effects::calls_clear_all(r.body.stmts()))
        {
            self.stream_variables.add(&globals[only]);
        }
    }
}
