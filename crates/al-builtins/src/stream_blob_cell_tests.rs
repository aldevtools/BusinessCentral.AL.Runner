//! Tests of `stream::BlobCell`: readers share it, a writer excludes them.
use super::*;

#[test]
fn readers_share_and_a_writer_excludes_them_as_in_a_refcell() {
    let b = new_blob();
    let (r1, r2) = (b.borrow(), b.borrow());
    assert_eq!(r1.bytes, r2.bytes);
    drop((r1, r2));
    b.borrow_mut().bytes.push(1);
    assert_eq!(b.borrow().bytes, vec![1]);
}

#[test]
#[should_panic(expected = "already borrowed")]
fn a_writer_while_a_reader_is_held_panics() {
    let b = new_blob();
    let _r = b.borrow();
    let _w = b.borrow_mut();
}

#[test]
fn a_blob_is_read_by_two_threads() {
    let b = new_blob();
    b.borrow_mut().bytes.extend_from_slice(b"abc");
    let copies: Vec<Vec<u8>> = std::thread::scope(|scope| {
        let hs: Vec<_> = (0..2)
            .map(|_| scope.spawn(|| copy_blob(&b, false).borrow().bytes.clone()))
            .collect();
        hs.into_iter().map(|h| h.join().unwrap()).collect()
    });
    assert_eq!(copies, vec![b"abc".to_vec(), b"abc".to_vec()]);
    assert!(Value::Blob(b).is_plain());
}

// corpus:"Probe Streams Contracts"/WriteText_ExplicitEncodings_Bytes, corpus:"LT StT Encodings"/RoundTripSameEncoding and
/// π is written as `p` on an MS-DOS and a Windows stream (corpus:"LT StT Encodings"/UnmappableCharacters); a box-drawing
/// character of code page 437 is not pinned.
#[test]
fn pi_is_written_as_p() {
    assert_eq!(Encoding::MsDos.encode("aπb"), b"apb".to_vec());
    assert_eq!(Encoding::Windows.encode("aπb"), b"apb".to_vec());
    assert!(Encoding::MsDos.encode_pinned("π") && Encoding::Windows.encode_pinned("π"));
    assert!(!Encoding::MsDos.encode_pinned("\u{2500}"));
}

/// The bytes pinned earlier one by one (`CP437_AS_READ`) read as the full table says.
#[test]
fn the_earlier_pins_agree_with_the_msdos_table() {
    for (b, c) in CP437_AS_READ {
        assert_eq!(Encoding::MsDos.decode(&[b]), c.to_string(), "{b:#x}");
    }
}

/// `§` as 0x15 is measured for `OutStream.WriteText` only (`out_write_text`); the shared encoder that File.Write, the
/// XMLport writer and the Char-to-Byte conversion use keeps main's byte.
#[test]
fn the_section_sign_rule_stays_out_of_the_shared_encoder() {
    assert_eq!(Encoding::MsDos.encode("a\u{A7}b"), b"a?b".to_vec());
    assert!(!Encoding::MsDos.encode_pinned("\u{A7}"));
}

// CrossEncodingUtf8ToOthers: the default encoding is code page 437.
#[test]
fn the_default_encoding_is_code_page_437() {
    assert_eq!(Encoding::default(), Encoding::MsDos);
    assert_eq!(Encoding::MsDos.encode("hé€Ж"), vec![0x68, 0x82, 0xB1, 0x3F]);
    assert_eq!(Encoding::Windows.encode("hé"), vec![0x68, 0xE9]);
    // The euro sign comes back from its byte; the bytes whose character the Windows tier changes read as pinned.
    assert_eq!(Encoding::MsDos.decode(&[0xB1]), "€");
    assert_eq!(
        Encoding::MsDos.decode(&[0x61, 0xC3, 0xA4, 0xE2, 0x82]),
        "a\u{201C}ñË\u{e9}"
    );
    assert!(Encoding::MsDos.decode_pinned(&[0x82, 0xA4, 0xC3]));
    // A box-drawing byte nothing pins is not decoded.
    assert!(!Encoding::MsDos.decode_pinned(&[0xC4]));
    // The UTF-8 bytes of U+202F and of `年月日` in a SaveAs Xml dataset read through the default encoding
    // (corpus:"LT Y Report Props Tests"/FormatRegion_FrFR_XmlAndFormat, corpus:"LT Y Report Props Tests"/FormatRegion_JaJP_XmlAndFormat).
    let ja = "2025\u{5E74}1\u{6708}31\u{65E5} 1\u{202F}2".as_bytes();
    assert!(Encoding::MsDos.decode_pinned(ja));
    assert_eq!(
        Encoding::MsDos.decode(ja),
        "2025\u{CE}\u{2030}\u{201E}1\u{B5}\u{A3}\u{EA}31\u{B5}\u{F9}\u{D1} 1\u{CB}\u{C7}\u{BB}2"
    );
}

// al-runner issue 6853: a call stack text written to a default (code page 437) stream reads back with its mark, as it does
// from a Windows stream (corpus:"LT WD Call Stack To Blob"/WD_CallStack_Collected_ToWindowsBlob).
#[test]
fn the_call_stack_mark_round_trips_through_the_default_encoding() {
    let t = "\"C\"(CodeUnit 50100).Collect line 3\r\n\u{FDD0}";
    let bytes = Encoding::MsDos.encode(t);
    let blob = new_blob();
    write_bytes(&blob, &bytes);
    let stream = InState::live(blob, Encoding::MsDos);
    assert!(stream.decode_pinned(&bytes));
    assert_eq!(stream.decode(&bytes), t);
}

/// U+0301 through `OutStream.WriteText`: D6 on the default and MS-DOS stream, B4 on Windows (assumption
/// `write-text-accent-bytes`, probe branch probe-yaml-accent-bytes). No other mark gets a best fit, and the shared encoder keeps its byte.
#[test]
fn the_accent_is_written_as_the_acute_accent_by_write_text_only() {
    let bytes = |enc: Encoding| enc.encode(&accent_fit(enc, "e\u{301}x".to_string()));
    assert_eq!(bytes(Encoding::MsDos), vec![0x65, 0xD6, 0x78]);
    assert_eq!(bytes(Encoding::Windows), vec![0x65, 0xB4, 0x78]);
    assert_eq!(bytes(Encoding::Utf8), vec![0x65, 0xCC, 0x81, 0x78]);
    assert_eq!(bytes(Encoding::Utf16), vec![0x65, 0, 0x01, 0x03, 0x78, 0]);
    assert_eq!(accent_fit(Encoding::MsDos, "e\u{300}".to_string()), "e\u{300}");
    assert_eq!(Encoding::MsDos.encode("\u{301}"), b"?".to_vec());
}

/// A write shorter than the stored content, into the Blob a temporary record's own Get handed out: the write, a length of the
/// other holder and a copy flag nothing; a read of the content does, also through the copy a row stores, until a write reaches
/// the end of the stored content (al-runner issue 11082). The write into another holder's copy is pinned and never flagged.
#[test]
fn a_shorter_write_into_a_temporary_own_read_is_flagged_at_the_content_read() {
    use crate::assumptions::{Assumption, clear_hits, take_hits};
    let opened = |own: bool| {
        let row = new_blob();
        write_bytes(&row, b"hello");
        let b = copy_blob_temp_row(&row);
        // What `CreateOutStream` leaves behind.
        let mut buf = b.borrow_mut();
        buf.own_temp_read = own;
        buf.render_pending = Some(UNLOADED_WRITE.into());
        buf.loaded = true;
        drop(buf);
        b
    };
    let flagged = || take_hits() == vec![Assumption::BlobCompareRecordStates];
    clear_hits();
    let own = opened(true);
    write_bytes(&own, b"ab");
    let (stored, held) = (copy_blob(&own, true), copy_for_assignment(&own));
    assert_eq!(take_hits(), vec![], "no read yet");
    for b in [&own, &stored, &held] {
        assert!(b.borrow().observe().is_ok());
        assert!(flagged());
        assert_eq!(InState::live(b.clone(), Encoding::Utf8).rest(), b"ab");
        assert!(flagged());
    }
    write_bytes(&own, b"c");
    assert!(own.borrow().observe().is_ok());
    assert!(flagged(), "`abc` is shorter than the stored content too");
    write_bytes(&own, b"de");
    assert!(own.borrow().observe().is_ok());
    assert_eq!(take_hits(), vec![], "`abcde` is the content under either reading");

    let other = opened(false);
    write_bytes(&other, b"ab");
    assert!(other.borrow().observe().is_ok());
    assert_eq!((other.borrow().bytes.as_slice(), take_hits()), (&b"ab"[..], vec![]));
}

/// A copy that wrote no byte and cuts the Blob, and bytes put in the place of others, change the content like a write.
#[test]
fn a_cut_ends_the_saved_state() {
    let saved = || {
        let mut b = new_blob();
        write_bytes(&b, b"abcdef");
        b.set_saved(true);
        b.borrow_mut().write_pos = 2;
        b
    };
    let cut = saved();
    crate::stream_borrowed::cut_after_copy(&cut);
    assert_eq!((cut.borrow().bytes.as_slice(), cut.saved()), (&b"ab"[..], false));
    let put = saved();
    crate::stream_self_copy::put_bytes(&mut put.borrow_mut(), b"xy".to_vec(), None);
    assert!(!put.saved());
}

/// The MS-DOS encoding of an ASCII text is its bytes: what the loop over its characters writes, which a text with one
/// other character takes.
#[test]
fn an_ascii_text_on_an_ms_dos_stream_is_written_as_each_character_is() {
    for c in (0u8..128).map(char::from) {
        let alone = Encoding::MsDos.encode(&c.to_string());
        assert_eq!(alone, vec![c as u8]);
        assert_eq!(Encoding::MsDos.encode(&format!("{c}\u{e9}"))[..1], alone[..]);
    }
}
