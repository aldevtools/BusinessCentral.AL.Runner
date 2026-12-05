//! The end of a resource or report layout stream that the ImageHandler constructor read at its start, after the copy that takes the
//! whole content (assumption `image-handler-measured-images`). Corpus PR 1978 ImageHandlerResourceStreams.al measured, on BC 27.5,
//! 28.5 and 29.0, the streams of `NavApp.GetResource` (a text, a binary file, a Word document) and of `Report.RdlcLayout` and
//! `Report.WordLayout`: at Position 1 the stream gives the constructor's size, and the next whole `CopyStream` then leaves `EOS` No
//! (:95-96, :129-130, :155-156, :181-182, :207-208), while the copy of what is left after a read of 2 leaves `EOS` Yes (:103-104,
//! :137-138, :163-164, :189-190, :215-216). No cell copies such a stream without the constructor, so the answer is served only after
//! it, and only to the next use of the stream: the cells read `EOS` once. A later use is refused (not measured).
//!
//! Entry points: [`mark_read_at_start`] (the constructor), [`after_whole_copy`] (`CopyStream`), [`eos_after_copy`] (`EOS`),
//! [`refuse_later_use`].

use crate::assumptions::{Assumption, hit};
use crate::native::{Signal, unsupported};
use crate::stream::{InState, Made};
use crate::value::{LibraryValue, Value};

/// What the constructor and the copy that followed it did to a stream.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub enum CtorRead {
    /// No constructor read the stream at its start.
    #[default]
    Unseen,
    /// The constructor read a resource or layout stream that stood at its start.
    AtStart,
    /// The next whole copy took all of it: the use count then; the use right after it is the one that is served.
    Copied(u32),
}

/// The ImageHandler constructor read the stream of `v`: a resource or report layout stream that stands at its start is marked.
pub fn mark_read_at_start(v: &Value) {
    let Value::Library(_, h) = v else {
        return;
    };
    if let LibraryValue::InStream(s) = &mut *h.borrow_mut()
        && matches!(s.made, Made::Resource | Made::ReportLayout)
        && s.pos == 0
    {
        s.ctor_read = CtorRead::AtStart;
    }
}

/// A `CopyStream` took the rest of `s`, which stood at `from`.
pub(crate) fn after_whole_copy(s: &mut InState, from: usize) {
    if s.ctor_read == CtorRead::AtStart && from == 0 {
        s.ctor_read = CtorRead::Copied(s.uses);
    }
}

/// `EOS` of `s`: No for the use right after the copy that followed the constructor, `None` for every other stream.
pub(crate) fn eos_after_copy(s: &InState) -> Option<bool> {
    match s.ctor_read {
        CtorRead::Copied(n) if s.uses == n + 1 => {
            hit(Assumption::ImageHandlerMeasuredImages);
            Some(false)
        }
        _ => None,
    }
}

/// A use of `s` after the one [`eos_after_copy`] answers.
pub(crate) fn refuse_later_use(s: &InState) -> Result<(), Signal> {
    match s.ctor_read {
        CtorRead::Copied(n) if s.uses > n + 1 => unsupported(
            "use of a resource or report layout stream after the copy that followed the ImageHandler constructor and one use more (not measured)",
        ),
        _ => Ok(()),
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::library_kind::LibraryKind;
    use crate::stream::{create_in_of, peek_whole};
    use std::{cell::RefCell, rc::Rc};

    fn empty_in() -> Value {
        Value::Library(LibraryKind::InStream, Rc::new(RefCell::new(LibraryValue::Empty)))
    }

    #[test]
    fn peek_whole_serves_the_measured_makers_and_refuses_made_other() {
        for made in [Made::Resource, Made::ReportLayout, Made::HttpContent] {
            let mut v = empty_in();
            assert!(create_in_of(&v, b"abc".to_vec(), made));
            let (bytes, got) = peek_whole(&mut v).expect("a measured maker is served");
            assert_eq!((bytes.as_slice(), got), (&b"abc"[..], made));
        }
        let mut v = empty_in();
        assert!(create_in_of(&v, b"abc".to_vec(), Made::Other));
        assert!(peek_whole(&mut v).is_err(), "a snapshot of another maker is refused");
    }
}
