//! `File.Seek` (al-runner issue 10455, corpus:"LT P110 File Read Seek"/P110_Seek): the position is set from the start, a
//! position at or beyond the length is accepted, a negative one raises the pinned code, and a file that is not open raises
//! the pinned FileNotOpened error. The corpus cell reads after the seek; the one write at a position a seek set that the
//! evidence measures is the append a test framework's log makes (`Seek(File.Len())` then the line, assumption
//! `file-seek-write-lands`). A seek moves the position the file's streams share: an `OutStream` created after a
//! `Seek(0)` writes over the start, an `OutStream` that existed before the seek keeps its own position and appends, and an
//! `InStream` always reads from the start (measured on Business Central, probe `P48FileSeekStreams` and
//! `P51FileSameOutStreamSeek`).

use super::files::{refused, run_on, text};
use al_builtins::assumptions::{self, Assumption, clear_hits, take_hits};
use al_builtins::native::Signal;
use al_builtins::value::Value;
use al_host::MemFileSystem;

/// The logging shape of the issue: an existing text file is opened, its length is read and the next line is written from
/// the end.
#[test]
fn seek_to_the_length_then_a_text_write_appends_the_next_log_line() {
    let (r, s) = run_on(
        MemFileSystem::default(),
        "F: File;",
        "F.TextMode := true; F.WriteMode := true; F.Create('log.txt', TextEncoding::UTF8);
         F.Write('first'); F.Close();
         F.Open('log.txt');
         if F.Len() > 0 then F.Seek(F.Len());
         F.Write('second'); F.Close();",
    );
    assert!(r.is_ok(), "{r:?}");
    assert_eq!(s.files().read("log.txt").unwrap(), b"first\r\nsecond\r\n");
    assert!(assumptions::hit(Assumption::FileSeekWriteLands));
}

/// A write at any other position a seek set is not measured: overwriting content and the gap past the end both refuse.
/// Each refused clause has its own test: a seek to the start, to a middle offset and past the end.
#[test]
fn a_write_after_a_seek_to_the_start_refuses() {
    let r = refused(
        "F: File;",
        "F.TextMode := true; F.WriteMode := true; F.Create('p.txt'); F.Write('abc'); F.Seek(0); F.Write('X');",
    );
    assert!(r.contains("File.Write after File.Seek"), "{r}");
}

#[test]
fn a_write_after_a_seek_to_a_middle_offset_refuses() {
    let r = refused(
        "F: File;",
        "F.TextMode := true; F.WriteMode := true; F.Create('m.txt'); F.Write('abc'); F.Seek(2); F.Write('X');",
    );
    assert!(r.contains("File.Write after File.Seek"), "{r}");
}

#[test]
fn a_write_after_a_seek_past_the_end_refuses() {
    let r = refused(
        "F: File;",
        "F.TextMode := true; F.WriteMode := true; F.Create('g.txt'); F.Write('ab'); F.Seek(F.Len() + 10); F.Write('x');",
    );
    assert!(r.contains("File.Write after File.Seek"), "{r}");
}

#[test]
fn a_negative_seek_raises_the_pinned_code_and_its_text_is_unpinned() {
    assert_eq!(
        text(
            "F: File; R: Text;",
            "F.TextMode := true; F.WriteMode := true; F.Create('n.txt');
             if not TrySeek(F, -1) then R := GetLastErrorCode();
             exit(R);
             end;
             [TryFunction] local procedure TrySeek(var F: File; P: Integer) begin F.Seek(P);",
        ),
        "StreamIO:IO"
    );
    let r = run_on(
        MemFileSystem::default(),
        "F: File;",
        "F.Create('n.txt');
         if not TrySeek(F, -1) then exit(GetLastErrorText());
         end;
         [TryFunction] local procedure TrySeek(var F: File; P: Integer) begin F.Seek(P);",
    )
    .0;
    assert!(
        matches!(r, Err(Signal::Unsupported(ref why)) if why.contains("not pinned")),
        "{r:?}"
    );
}

#[test]
fn a_seek_beyond_the_end_is_accepted_and_changes_no_length() {
    assert_eq!(
        text(
            "F: File;",
            "F.TextMode := true; F.WriteMode := true; F.Create('g.txt'); F.Write('ab');
             F.Seek(F.Len() + 10); exit(Format(F.Len()));",
        ),
        "4"
    );
}

#[test]
fn a_seek_on_a_file_that_is_not_open_raises_the_pinned_error() {
    assert_eq!(
        text(
            "F: File; R: Text;",
            "if not TrySeek(F, 0) then R := GetLastErrorText() + '|' + GetLastErrorCode();
             exit(R);
             end;
             [TryFunction] local procedure TrySeek(var F: File; P: Integer) begin F.Seek(P);",
        ),
        "The file is not open.|FileNotOpened"
    );
}

/// The position a seek set is the position a later seek replaces.
#[test]
fn a_later_seek_replaces_the_position() {
    let (r, s) = run_on(
        MemFileSystem::default(),
        "F: File;",
        "F.TextMode := true; F.WriteMode := true; F.Create('r.txt'); F.Write('abc'); F.Close();
         F.WriteMode := true; F.Open('r.txt');
         F.Seek(0); F.Seek(F.Len()); F.Write('Z'); F.Close();",
    );
    assert!(r.is_ok(), "{r:?}");
    assert_eq!(s.files().read("r.txt").unwrap(), b"abc\r\nZ\r\n");
}

/// A write on a handle that never sought lands where `main` writes: at the buffer position an `OutStream` wrote on, so the
/// text follows the stream's bytes and terminator instead of overwriting them from zero.
#[test]
fn a_file_write_after_an_outstream_write_keeps_the_buffer_position() {
    let (r, s) = run_on(
        MemFileSystem::default(),
        "F: File; O: OutStream;",
        "F.TextMode := true; F.Create('h.bin'); F.CreateOutStream(O); O.Write('AB'); F.Write('Z'); F.Close();",
    );
    assert!(r.is_ok(), "{r:?}");
    assert_eq!(s.files().read("h.bin").unwrap(), b"AB\0Z\r\n");
}

/// A second `OutStream` on a file a first stream wrote to keeps `main`'s guard: it refuses, leaving the first stream's
/// position where it was, instead of rewinding the shared cursor to zero.
#[test]
fn a_second_outstream_after_a_write_refuses() {
    let r = refused(
        "F: File; O: OutStream; O2: OutStream;",
        "F.TextMode := true; F.Create('i.bin'); F.CreateOutStream(O); O.Write('AB'); F.CreateOutStream(O2);",
    );
    assert!(r.contains("File.CreateOutStream after the file was written"), "{r}");
}

/// A seek moves the position a file's streams share: an `OutStream` created after a `Seek(0)` writes over the start, and
/// `OutStream.Write(Text)` keeps its terminator there (measured on Business Central, probe `P48FileSeekStreams`).
#[test]
fn an_outstream_created_after_a_seek_to_the_start_writes_over_the_content() {
    let (r, s) = run_on(
        MemFileSystem::default(),
        "F: File; O: OutStream;",
        "F.Create('a.bin'); F.CreateOutStream(O); O.Write('AB'); F.Seek(0); F.CreateOutStream(O); O.Write('CD');
         F.Close();",
    );
    assert!(r.is_ok(), "{r:?}");
    assert_eq!(s.files().read("a.bin").unwrap(), b"CD\0");
}

/// A `Seek(0)` before the first `OutStream` write leaves the text and its terminator alone (measured on Business Central,
/// probe `P48FileSeekStreams`).
#[test]
fn a_seek_to_the_start_before_the_first_outstream_write_writes_the_text_and_terminator() {
    let (r, s) = run_on(
        MemFileSystem::default(),
        "F: File; O: OutStream;",
        "F.Create('b.bin'); F.Seek(0); F.CreateOutStream(O); O.Write('XY'); F.Close();",
    );
    assert!(r.is_ok(), "{r:?}");
    assert_eq!(s.files().read("b.bin").unwrap(), b"XY\0");
}

/// An `InStream` on a file always reads from the start, whether it was created after or before a `Seek` (measured on BC
/// probe `P48FileSeekStreams`).
#[test]
fn an_instream_created_after_a_seek_reads_from_the_start() {
    assert_eq!(
        text(
            "F: File; O: OutStream; I: InStream; T: Text;",
            "F.Create('c.bin'); F.CreateOutStream(O); O.Write('ABCDEFGH'); F.Close();
             F.Open('c.bin'); F.Seek(4); F.CreateInStream(I); I.ReadText(T); F.Close(); exit(T);",
        ),
        "ABCDEFGH"
    );
}

#[test]
fn an_instream_created_before_a_seek_reads_from_the_start() {
    assert_eq!(
        text(
            "F: File; O: OutStream; I: InStream; T: Text;",
            "F.Create('d.bin'); F.CreateOutStream(O); O.Write('ABCDEFGH'); F.Close();
             F.Open('d.bin'); F.CreateInStream(I); F.Seek(4); I.ReadText(T); F.Close(); exit(T);",
        ),
        "ABCDEFGH"
    );
}

/// The same OutStream keeps its own position across a `Seek`: it appends after its earlier write instead of writing at the
/// start the seek set (measured on Business Central, probe `P51FileSameOutStreamSeek`).
#[test]
fn the_same_outstream_appends_after_a_seek_to_the_start() {
    let (r, s) = run_on(
        MemFileSystem::default(),
        "F: File; O: OutStream;",
        "F.Create('e.bin'); F.CreateOutStream(O); O.Write('AB'); F.Seek(0); O.Write('CD'); F.Close();",
    );
    assert!(r.is_ok(), "{r:?}");
    assert_eq!(s.files().read("e.bin").unwrap(), b"AB\0CD\0");
}

#[test]
fn the_same_outstream_appends_writetext_after_a_seek_to_the_start() {
    let (r, s) = run_on(
        MemFileSystem::default(),
        "F: File; O: OutStream;",
        "F.Create('f.bin'); F.CreateOutStream(O); O.WriteText('AB'); F.Seek(0); O.WriteText('CD'); F.Close();",
    );
    assert!(r.is_ok(), "{r:?}");
    assert_eq!(s.files().read("f.bin").unwrap(), b"ABCD");
}

/// Two `OutStream`s created before anything was written and without a seek both write in turn, as on main: the second
/// stream does not make the first refuse.
#[test]
fn two_outstreams_without_a_seek_both_write() {
    let (r, s) = run_on(
        MemFileSystem::default(),
        "F: File; O: OutStream; O2: OutStream;",
        "F.Create('j.bin'); F.CreateOutStream(O); F.CreateOutStream(O2); O.Write('AB'); O2.Write('CD'); F.Close();",
    );
    assert!(r.is_ok(), "{r:?}");
    assert_eq!(s.files().read("j.bin").unwrap(), b"AB\0CD\0");
}

/// An `OutStream` created before a seek still refuses after a newer stream was created after the seek.
#[test]
fn an_older_outstream_refuses_after_a_newer_stream_was_created_after_a_seek() {
    let r = refused(
        "F: File; O: OutStream; O2: OutStream;",
        "F.Create('k.bin'); F.CreateOutStream(O); F.Seek(0); F.CreateOutStream(O2); O.Write('AB');",
    );
    assert!(
        r.contains("OutStream.Write on a file after a newer OutStream was created on it"),
        "{r}"
    );
}

/// A binary `Create` file with no bytes is not the P110_Seek cell, which writes bytes first: its seek runs through the
/// assumption and changes no length.
#[test]
fn a_seek_on_an_empty_binary_created_file_is_flagged() {
    clear_hits();
    let (r, _) = run_on(
        MemFileSystem::default(),
        "F: File;",
        "F.Create('empty.bin'); F.Seek(10); exit(Format(F.Len()));",
    );
    assert!(matches!(r, Ok(Value::Text(ref t)) if t == "0"), "{r:?}");
    assert!(take_hits().contains(&Assumption::FileSeekWriteLands));
}

/// A seek after closing a text-mode `Create` file raises the pinned error and runs through the assumption, as the probe
/// measures only the binary `Create` file closed.
#[test]
fn a_seek_after_closing_a_text_mode_created_file_is_flagged() {
    clear_hits();
    let (r, _) = run_on(
        MemFileSystem::default(),
        "F: File; R: Text;",
        "F.TextMode := true; F.Create('closed.txt'); F.Close();
         if not TrySeek(F, 0) then R := GetLastErrorText() + '|' + GetLastErrorCode();
         exit(R);
         end;
         [TryFunction] local procedure TrySeek(var F: File; P: Integer) begin F.Seek(P);",
    );
    assert!(
        matches!(r, Ok(Value::Text(ref t)) if t == "The file is not open.|FileNotOpened"),
        "{r:?}"
    );
    assert!(take_hits().contains(&Assumption::FileSeekWriteLands));
}

/// A seek after closing a binary `Create` file (default modes, the P110_ClosedFileUse shape) raises the pinned error
/// without an assumption flag.
#[test]
fn a_seek_after_closing_a_binary_created_file_is_not_flagged() {
    clear_hits();
    let (r, _) = run_on(
        MemFileSystem::default(),
        "F: File; R: Text;",
        "F.Create('closed.bin'); F.Close();
         if not TrySeek(F, 0) then R := GetLastErrorText() + '|' + GetLastErrorCode();
         exit(R);
         end;
         [TryFunction] local procedure TrySeek(var F: File; P: Integer) begin F.Seek(P);",
    );
    assert!(
        matches!(r, Ok(Value::Text(ref t)) if t == "The file is not open.|FileNotOpened"),
        "{r:?}"
    );
    assert!(!take_hits().contains(&Assumption::FileSeekWriteLands));
}

/// A further `OutStream` after a stream wrote since a `Seek(0)` writes from the start and keeps its terminator there
/// (measured on Business Central, probe `P52FileSeekFurtherStreams`).
#[test]
fn a_further_outstream_after_a_stream_wrote_since_a_seek_writes_from_the_start() {
    let (r, s) = run_on(
        MemFileSystem::default(),
        "F: File; O: OutStream; O2: OutStream; L: Integer;",
        "F.Create('l.bin'); F.Seek(0); F.CreateOutStream(O); O.Write('AB'); F.CreateOutStream(O2); O2.Write('CD');
         L := F.Len(); F.Close(); exit(Format(L));",
    );
    assert!(matches!(r, Ok(Value::Text(ref t)) if t == "3"), "{r:?}");
    assert_eq!(s.files().read("l.bin").unwrap(), b"CD\0");
}

/// A third `OutStream` after the measured overwrite case writes from the start too (measured on Business Central, probe
/// `P52FileSeekFurtherStreams`).
#[test]
fn a_third_outstream_after_the_measured_overwrite_writes_from_the_start() {
    let (r, s) = run_on(
        MemFileSystem::default(),
        "F: File; O: OutStream; O2: OutStream; L: Integer;",
        "F.Create('m.bin'); F.CreateOutStream(O); O.Write('AB'); F.Seek(0); F.CreateOutStream(O); O.Write('CD');
         F.CreateOutStream(O2); O2.Write('EF'); L := F.Len(); F.Close(); exit(Format(L));",
    );
    assert!(matches!(r, Ok(Value::Text(ref t)) if t == "3"), "{r:?}");
    assert_eq!(s.files().read("m.bin").unwrap(), b"EF\0");
}

/// A shorter `OutStream` write after `Seek(0)` overwrites the start and keeps the old tail (measured on Business
/// Central, probe `P53FileSeekShorterWrites`).
#[test]
fn a_shorter_outstream_write_after_a_seek_keeps_the_tail() {
    let (r, s) = run_on(
        MemFileSystem::default(),
        "F: File; O: OutStream; O2: OutStream; L: Integer;",
        "F.Create('shorter.bin'); F.CreateOutStream(O); O.Write('ABCDEFGH'); F.Seek(0);
         F.CreateOutStream(O2); O2.Write('XY'); L := F.Len(); F.Close(); exit(Format(L));",
    );
    assert!(matches!(r, Ok(Value::Text(ref t)) if t == "9"), "{r:?}");
    assert_eq!(s.files().read("shorter.bin").unwrap(), b"XY\0DEFGH\0");
}

/// The same on a file opened with `WriteMode` that already holds longer content (measured on Business Central, probe
/// `P53FileSeekShorterWrites`).
#[test]
fn a_shorter_outstream_write_after_a_seek_on_a_write_mode_file_keeps_the_tail() {
    let (r, s) = run_on(
        MemFileSystem::default(),
        "F: File; O: OutStream; O2: OutStream; L: Integer;",
        "F.Create('wmode.bin'); F.CreateOutStream(O); O.Write('ABCDEFGH'); F.Close();
         F.WriteMode(true); F.Open('wmode.bin'); F.Seek(0); F.CreateOutStream(O2); O2.Write('XY');
         L := F.Len(); F.Close(); exit(Format(L));",
    );
    assert!(matches!(r, Ok(Value::Text(ref t)) if t == "9"), "{r:?}");
    assert_eq!(s.files().read("wmode.bin").unwrap(), b"XY\0DEFGH\0");
}

/// A further `OutStream` that writes less than the stream before it keeps the tail of the longer write (measured on
/// Business Central, probe `P53FileSeekShorterWrites`).
#[test]
fn a_further_outstream_writing_less_than_the_stream_before_keeps_the_tail() {
    let (r, s) = run_on(
        MemFileSystem::default(),
        "F: File; O: OutStream; O2: OutStream; L: Integer;",
        "F.Create('less.bin'); F.Seek(0); F.CreateOutStream(O); O.Write('ABCD');
         F.CreateOutStream(O2); O2.Write('E'); L := F.Len(); F.Close(); exit(Format(L));",
    );
    assert!(matches!(r, Ok(Value::Text(ref t)) if t == "5"), "{r:?}");
    assert_eq!(s.files().read("less.bin").unwrap(), b"E\0CD\0");
}

/// `Seek(0)` and `CreateOutStream` with no write keeps the content and the length (measured on Business Central,
/// probe `P53FileSeekShorterWrites`).
#[test]
fn a_create_outstream_without_a_write_after_a_seek_keeps_the_length() {
    let (r, s) = run_on(
        MemFileSystem::default(),
        "F: File; O: OutStream; O2: OutStream; L: Integer;",
        "F.Create('nowrite.bin'); F.CreateOutStream(O); O.Write('ABCDEFGH'); F.Seek(0);
         F.CreateOutStream(O2); L := F.Len(); F.Close(); exit(Format(L));",
    );
    assert!(matches!(r, Ok(Value::Text(ref t)) if t == "9"), "{r:?}");
    assert_eq!(s.files().read("nowrite.bin").unwrap(), b"ABCDEFGH\0");
}
