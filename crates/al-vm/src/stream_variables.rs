//! The InStream variables whose kept Unicode decoder the runner follows (al-builtins `stream_text_reader`, assumption
//! `instream-unicode-reader-kept`). Each is known by its cell from the moment it is declared:
//!
//! - a local variable of a codeunit procedure (`blob_transfer::measured_local`), also where a parameter hands it on, as the
//!   cell is the same (corpus-pr3271:"LT ISR Tests"/EncodingPairs_FirstStreamRead, corpus-pr3271:"LT ISR Tests"/Parameters);
//! - the only InStream global of the test codeunit that the runner starts, when nothing in that codeunit calls ClearAll
//!   (corpus-pr3271:"LT ISR Tests"/GlobalVariable_2_CreatesUtf16). Whether several globals share a decoder, and what
//!   ClearAll does to them, is not measured (issue 12981).
//!
//! Every other InStream (a local of a trigger or of a page, table or report, another global, an array element, a named return
//! value) is not in the list, and each of its streams decodes as it says. A variable leaves the list when `:=`, a return value
//! or a Variant parameter hands it out (`handed_out`). A cell that ClearAll puts in the place of a global is a new one, so it
//! is not in the list either.

use std::cell::RefCell;
use std::rc::{Rc, Weak};

use al_builtins::library_kind::LibraryKind;
use al_builtins::stream_text_reader;
use al_builtins::value::{LibraryValue, RtType, Value};
use al_ir as ir;

use crate::{Frame, Session};

const IN_STREAM: RtType = RtType::Library(LibraryKind::InStream);

/// The cells of the followed variables.
#[derive(Default)]
pub(crate) struct StreamVariables(Vec<Weak<RefCell<LibraryValue>>>);

impl StreamVariables {
    /// A followed variable starts with `v`. A value that is no InStream is not listed.
    pub(crate) fn declared(&mut self, v: &Value) {
        let Value::Library(LibraryKind::InStream, cell) = v else {
            return;
        };
        // The variables of ended calls go when the list would grow.
        if self.0.len() == self.0.capacity() {
            self.0.retain(|c| c.strong_count() > 0);
        }
        self.0.push(Rc::downgrade(cell));
    }

    /// `v` is the source of an assignment, the value a procedure returns, or the argument of a Variant parameter. The variable
    /// it comes from and whatever gets it are no longer followed, and the stream in it decodes as it says.
    pub(crate) fn handed_out(&mut self, v: &Value) {
        if let Value::Library(LibraryKind::InStream, cell) = v {
            self.0.retain(|c| !std::ptr::eq(c.as_ptr(), Rc::as_ptr(cell)));
            stream_text_reader::stop_following(v);
        }
    }

    pub(crate) fn follows(&self, v: &Value) -> bool {
        matches!(v, Value::Library(LibraryKind::InStream, cell)
            if self.0.iter().rev().any(|c| std::ptr::eq(c.as_ptr(), Rc::as_ptr(cell))))
    }
}

impl Session {
    /// Before a builtin runs on `receiver` with the by-reference argument `target`, which holds `value`: an InStream learns
    /// whether it reads into a Text. A Code that a `var` parameter of type Text hands on counts as a Code while it holds one.
    pub(crate) fn note_read_target(
        &self,
        receiver: Option<&Value>,
        target: Option<&ir::Arg>,
        value: Option<&Value>,
        f: &Frame,
    ) {
        if let Some(Value::Text(_) | Value::Code(_)) = value
            && let (Some(stream @ Value::Library(LibraryKind::InStream, _)), Some(ir::Arg::Ref(p))) = (receiver, target)
        {
            let text = matches!(value, Some(Value::Text(_))) && matches!(self.place_type(p, f), RtType::Text(_));
            stream_text_reader::note_target(stream, text);
        }
    }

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
            self.stream_variables.declared(&globals[only]);
        }
    }
}
