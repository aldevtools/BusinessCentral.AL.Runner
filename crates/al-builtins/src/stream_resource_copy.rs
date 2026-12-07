//! A whole `CopyStream` of a resource or legacy report layout stream does not move the stream (assumption
//! `image-handler-measured-images`). Corpus PR 1978 ImageHandlerResourceStreamsEos.al measured, on each major the corpus CI runs, with and
//! without the ImageHandler constructor first, the streams of `NavApp.GetResource` without an encoding (a text :168-368, a binary
//! file :370-570, a Word document :572-768) and of `Report.RdlcLayout` :770-966 and `Report.WordLayout` :968-1164, each at its start:
//! after one whole copy `EOS` is No however often it is asked, `Position` is still 1, a second whole copy copies the whole file
//! again, and a read starts at the beginning. The copy of what is left after a read (`ImageHandlerResourceStreams.al` :103-104 and
//! its likes: `EOS` Yes) is not this rule: the stream is then not at its start and keeps the end-of-stream position of main.
//!
//! The pin names the stream's maker, its encoding argument, its position and its use; an image file as a resource is not measured
//! ([`starts_as_image`]). A stream that does not match keeps main's result: the copy drains it.
//!
//! Entry point: [`stays_after_whole_copy`] (`CopyStream` of two streams, `stream_copy`).

use crate::assumptions::{Assumption, hit};
use crate::stream::{Encoding, InState, Made};

/// The signatures of the image files the ImageHandler knows (PNG, JPEG, GIF, BMP, TIFF, ICO, WebP): a resource that starts so is
/// not a measured input (no cell copies one, and the constructor refuses it).
pub fn starts_as_image(b: &[u8]) -> bool {
    b.starts_with(b"\x89PNG")
        || b.starts_with(&[0xFF, 0xD8])
        || b.starts_with(b"GIF8")
        || b.starts_with(b"BM")
        || b.starts_with(b"II*\0")
        || b.starts_with(b"MM\0*")
        || b.starts_with(&[0, 0, 1, 0])
        || (b.starts_with(b"RIFF") && b.get(8..12) == Some(b"WEBP"))
}

/// Whether the whole copy of `s`, which stands at `s.pos`, leaves it there. True for a resource (no encoding argument, no image
/// file) or a legacy layout stream at its start that no other use marked (`hit_end`, a hand to `HttpContent`, an owner out of
/// scope, a stream never created, a `:=` share, a call-stack mark and the line-break call of `Base64Convert` are not measured here).
pub(crate) fn stays_after_whole_copy(s: &InState) -> bool {
    let maker = match s.made {
        Made::Resource => s.enc == Encoding::MsDos && !s.with_data(starts_as_image),
        Made::ReportLayout => true,
        Made::Other | Made::HttpContent => false,
    };
    let stays = maker
        && s.pos == 0
        && !(s.hit_end
            || s.handed_to_content
            || s.owner_gone
            || s.not_initialized
            || s.shared_by_assign
            || s.past_call_stack_mark
            || s.after_line_break_call);
    if stays {
        hit(Assumption::ImageHandlerMeasuredImages);
    }
    stays
}

/// `ReadText(Text)` took a resource stream from its start to its end, through a last line without a line feed (ImageHandlerResourceStreamsEos.al
/// 'LT IHE Text' S3 :234-253 and 'LT IHE Binary' S3 :436-455: Position 29 and 129, EOS Yes): the next `Read(Byte)` there raises
/// InvalidStreamData instead of answering 0, so the stream counts as having hit its end. `from` is where the read started.
pub(crate) fn after_whole_read_text(s: &mut InState, from: usize) {
    let ends_in_line_feed = s.with_data(|d| d.last() == Some(&b'\n'));
    if s.made == Made::Resource
        && s.enc == Encoding::MsDos
        && from == 0
        && s.pos >= s.len()
        && !ends_in_line_feed
        && !s.with_data(starts_as_image)
    {
        s.hit_end = true;
        hit(Assumption::ImageHandlerMeasuredImages);
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn resource(bytes: &[u8]) -> InState {
        InState::snapshot(bytes.to_vec(), Encoding::MsDos).made_by(Made::Resource)
    }

    #[test]
    fn a_stream_at_its_start_stays_and_one_that_read_or_is_marked_does_not() {
        assert!(stays_after_whole_copy(&resource(b"hello")));
        assert!(stays_after_whole_copy(
            &InState::snapshot(b"<r/>".to_vec(), Encoding::MsDos).made_by(Made::ReportLayout)
        ));
        let mut read = resource(b"hello");
        read.pos = 2;
        assert!(!stays_after_whole_copy(&read));
        let mut ended = resource(b"hello");
        ended.hit_end = true;
        assert!(!stays_after_whole_copy(&ended));
    }

    #[test]
    fn another_maker_another_encoding_or_an_image_keeps_main() {
        assert!(!stays_after_whole_copy(&InState::snapshot(
            b"hello".to_vec(),
            Encoding::MsDos
        )));
        assert!(!stays_after_whole_copy(
            &InState::snapshot(b"hello".to_vec(), Encoding::Utf8).made_by(Made::HttpContent)
        ));
        assert!(!stays_after_whole_copy(
            &InState::snapshot(b"hello".to_vec(), Encoding::Utf8).made_by(Made::Resource)
        ));
        assert!(!stays_after_whole_copy(&resource(b"\x89PNG\r\n")));
    }

    #[test]
    fn a_whole_read_text_to_the_end_of_a_resource_marks_the_end_only_without_a_line_feed() {
        let ended = |bytes: &[u8], from: usize| {
            let mut s = resource(bytes);
            s.pos = bytes.len();
            after_whole_read_text(&mut s, from);
            s.hit_end
        };
        assert!(ended(b"hello", 0));
        assert!(!ended(b"hello\n", 0), "a last line feed is not measured");
        assert!(
            !ended(b"hello", 1),
            "a read that started after the start is not measured"
        );
        let mut short = resource(b"hello");
        short.pos = 2;
        after_whole_read_text(&mut short, 0);
        assert!(!short.hit_end, "a read that stopped before the end is not at it");
    }
}
