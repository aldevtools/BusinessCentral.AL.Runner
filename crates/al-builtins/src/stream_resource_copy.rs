//! A whole `CopyStream` of a resource or legacy report layout stream does not move the stream (assumption
//! `image-handler-measured-images`). Corpus PR 1978 ImageHandlerResourceStreamsEos.al measured, on each major the corpus CI runs, with and
//! without the ImageHandler constructor first, the streams of `NavApp.GetResource` without an encoding (a text :168-368, a binary
//! file :370-570, a Word document :572-768) and of `Report.RdlcLayout` :770-966 and `Report.WordLayout` :968-1164, each at its start:
//! after one whole copy `EOS` is No however often it is asked, `Position` is still 1, a second whole copy copies the whole file
//! again, and a read starts at the beginning. The copy of what is left after a read (`ImageHandlerResourceStreams.al` :103-104 and
//! its likes: `EOS` Yes) is not this rule: the stream is then not at its start and keeps the end-of-stream position of main.
//!
//! The pin names the stream's maker, its encoding argument, its position and its use. An image resource is not in it
//! ([`starts_as_image`]): a PNG or JPEG resource, and an `HttpContent` stream of a PNG, a JPEG or bytes with the ZIP signature, at their start
//! stay there under `Assumption::CopyStreamResourceContentStays` (corpus PR 2770). A stream that does not match keeps main's
//! result: the copy drains it.
//!
//! Entry point: [`stays_after_whole_copy`] (`CopyStream` of two streams, `stream_copy`).

use crate::assumptions::{Assumption, assume, hit};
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

/// Whether `s` is a stream whose return to its start the cells measured: a text resource (`greeting.txt`, printable ASCII) and the
/// legacy RDLC layout stream (ImageHandlerResourceStreamsEos.al H1_Text_* :1385-1600 and H1_Rdlc_* :1605-1820). A binary file, a Word
/// document and the Word layout stream are measured at their start only: after a `ResetPosition` or `Position :=` they keep main's result.
fn restart_measured(s: &InState) -> bool {
    match s.made {
        Made::Resource => s.with_data(|d| d.iter().all(|b| matches!(b, b'\t' | b'\n' | b'\r' | 0x20..=0x7E))),
        Made::RdlcLayout => true,
        Made::WordLayout | Made::Other | Made::HttpContent => false,
    }
}

/// Whether the whole copy of `s`, which stands at `s.pos()`, leaves it there. True for a resource (no encoding argument, no image
/// file) or a legacy layout stream at its start that no other use marked (`hit_end`, a hand to `HttpContent`, an owner out of
/// scope, a stream never created, a `:=` share, a call-stack mark and the line-break call of `Base64Convert` are not measured here).
/// A stream a `ResetPosition` or `Position := 1` brought back to its start is a fresh one (H1 cells: after a read of 2, a whole
/// `ReadText`, a count copy, or no read at all), for the kinds of [`restart_measured`].
pub(crate) fn stays_after_whole_copy(s: &InState) -> bool {
    let assumption = match s.made {
        Made::Resource if s.enc != Encoding::MsDos => return false,
        Made::Resource if !s.with_data(starts_as_image) => Assumption::ImageHandlerMeasuredImages,
        Made::Resource if s.with_data(starts_as_png_or_jpeg) => Assumption::CopyStreamResourceContentStays,
        Made::HttpContent if s.with_data(|d| starts_as_png_or_jpeg(d) || d.starts_with(b"PK\x03\x04")) => {
            Assumption::CopyStreamResourceContentStays
        }
        Made::RdlcLayout | Made::WordLayout => Assumption::ImageHandlerMeasuredImages,
        Made::Resource | Made::HttpContent | Made::Other => return false,
    };
    let stays = s.cursor() == 0
        && (!s.moved_by_call || restart_measured(s))
        && !(s.hit_end || s.shared_by_assign || s.marked_by_other_use());
    if stays {
        match assumption {
            Assumption::ImageHandlerMeasuredImages => {
                hit(assumption);
            }
            _ => assume(assumption),
        }
    }
    stays
}

fn starts_as_png_or_jpeg(b: &[u8]) -> bool {
    b.starts_with(b"\x89PNG") || b.starts_with(&[0xFF, 0xD8])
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
            &InState::snapshot(b"<r/>".to_vec(), Encoding::MsDos).made_by(Made::RdlcLayout)
        ));
        let mut read = resource(b"hello");
        read.set_pos(2);
        assert!(!stays_after_whole_copy(&read));
        let mut ended = resource(b"hello");
        ended.hit_end = true;
        assert!(!stays_after_whole_copy(&ended));
    }

    #[test]
    fn another_maker_another_encoding_or_an_unmeasured_image_keeps_main() {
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
        assert!(!stays_after_whole_copy(&resource(b"GIF89a")));
        // A PNG resource stays (corpus PR 2770 MediaImportStreamSources.al RES_PNG_NO_IMPORT).
        assert!(stays_after_whole_copy(&resource(b"\x89PNG\r\n")));
    }

    #[test]
    fn a_stream_back_at_its_start_is_fresh_only_for_the_kinds_the_cells_measured() {
        let back = |mut s: InState| {
            s.moved_by_call = true;
            stays_after_whole_copy(&s)
        };
        assert!(back(resource(b"hello")));
        assert!(back(
            InState::snapshot(b"<r/>".to_vec(), Encoding::MsDos).made_by(Made::RdlcLayout)
        ));
        assert!(
            !back(resource(b"PK\x03\x04\x80")),
            "a binary file or a Word document keeps main's drain"
        );
        assert!(!back(
            InState::snapshot(b"<r/>".to_vec(), Encoding::MsDos).made_by(Made::WordLayout)
        ));
        let mut ended = resource(b"hello");
        ended.hit_end = true;
        assert!(!stays_after_whole_copy(&ended), "an end another read set still drains");
    }
}
