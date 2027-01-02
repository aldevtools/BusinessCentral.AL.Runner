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
//! value) is not in the list, and each of its streams decodes as it says. A variable leaves the list when `:=`, a return value,
//! a conditional expression or a Variant parameter hands it out (`handed_out`), and when a call gets its stream that no cell
//! makes between two text reads (`keeps_decoder`). A cell that ClearAll puts in the place of a global is a new one, so it is
//! not in the list either.

use std::cell::RefCell;
use std::rc::{Rc, Weak};

use al_builtins::builtin_id::{BuiltinId, ids};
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

    /// `v` is the source of an assignment, the value of a procedure or a conditional expression, the argument of a Variant
    /// parameter, or the operand of a call that is not on the list. The variable it comes from and whatever gets it are no
    /// longer followed, and the stream in it decodes as it says.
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

/// The builtin calls that the cells make on an InStream variable between two text reads, by id, the declared type of the
/// first by-reference argument and the number of arguments. Any other call that gets the stream (a reader of XML, JSON or
/// an XMLport, `HttpContent.WriteFrom`, `CopyStream`, `Length`) is not measured there and gets main's answer for the variable
/// from then on. A DotNet member with the stream as an argument is none of these either (`Session::run_dotnet`). The data
/// and the length of a read are checked in `InState::read_text_as` (al-builtins).
fn keeps_decoder(id: BuiltinId, target: Option<&RtType>, args: usize) -> bool {
    match id {
        // corpus-pr3271:"LT ISR Tests"/EncodingPairs_FirstStreamRead
        ids::BLOB_CREATEINSTREAM_1 => true,
        // corpus-pr3271:"LT ISR Tests"/ReadTextLengths. BC does not compile it into a Code (AL0133), the runner does (issue 13040)
        ids::INSTREAM_READTEXT_1 => matches!(target, Some(RtType::Text(_))),
        // corpus-pr3271:"LT ISR Tests"/PositionAfterARaisingRead (Text), corpus-pr3271:"LT ISR Tests"/ReadIntoCode,
        // corpus-pr3271:"LT ISR Tests"/ReadFromTheMiddleOfACharacter (Byte); with a length into a Code, BC was measured to answer otherwise
        ids::INSTREAM_READ_1
        | ids::INSTREAM_READ_2
        | ids::INSTREAM_READ_3
        | ids::INSTREAM_READ_4
        | ids::INSTREAM_READ_5
        | ids::INSTREAM_READ_6
        | ids::INSTREAM_READ_7
        | ids::INSTREAM_READ_8
        | ids::INSTREAM_READ_9 => match target {
            Some(RtType::Text(_)) => true,
            Some(RtType::Code(_) | RtType::Byte) => args == 1,
            _ => false,
        },
        // corpus-pr3271:"LT ISR Tests"/EarlierStreamMoved
        ids::INSTREAM_RESETPOSITION_1 => true,
        // `Position :=`, the same case; its value: corpus:"LT StT Encodings"/PositionPerEncoding
        ids::INSTREAM_POSITION_1 => true,
        // corpus:"LT PnA Stream ReadMisc"/WriteText_ReadText_Encodings, corpus:"LT P175 Stream Written"/P175_Written_None
        ids::INSTREAM_EOS_1 => true,
        _ => false,
    }
}

impl Session {
    /// Before builtin `id` runs on `receiver` with `values`, the values of `args`: an InStream among them learns whether it
    /// reads into a Text, and a call that is not on the list of [`keeps_decoder`] ends the following of its variable.
    #[inline]
    pub(crate) fn note_stream_call(
        &mut self,
        id: BuiltinId,
        receiver: Option<&Value>,
        args: &[ir::Arg],
        values: &[Value],
        f: &Frame,
    ) {
        if self.stream_variables.0.is_empty() {
            return;
        }
        for v in receiver.into_iter().chain(values) {
            if !matches!(v, Value::Library(LibraryKind::InStream, _)) {
                continue;
            }
            let target = match args.first() {
                Some(ir::Arg::Ref(p)) => Some(self.place_type(p, f)),
                _ => None,
            };
            if keeps_decoder(id, target.as_ref(), values.len()) {
                stream_text_reader::note_target(v, matches!(target, Some(RtType::Text(_))));
            } else {
                self.stream_variables.handed_out(v);
            }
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
