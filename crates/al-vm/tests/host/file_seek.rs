//! `File.Seek` (al-runner issue 10455, corpus:"LT P110 File Read Seek"/P110_Seek): the position is set from the start, a
//! position at or beyond the length is accepted, a negative one raises the pinned code, and a file that is not open raises
//! the pinned FileNotOpened error. The corpus cell reads after the seek; the one write at a position a seek set that the
//! evidence measures is the append a test framework's log makes (`Seek(File.Len())` then the line, assumption
//! `file-seek-write-lands`).

use super::files::{refused, run_on, text};
use al_builtins::assumptions::{self, Assumption};
use al_builtins::native::Signal;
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
#[test]
fn a_write_after_a_seek_to_a_position_that_is_not_the_end_refuses() {
    for body in [
        "F.TextMode := true; F.WriteMode := true; F.Create('p.txt'); F.Write('abc'); F.Seek(0); F.Write('X');",
        "F.TextMode := true; F.WriteMode := true; F.Create('g.txt'); F.Write('ab'); F.Seek(F.Len() + 10); F.Write('x');",
    ] {
        let r = refused("F: File;", body);
        assert!(r.contains("File.Write after File.Seek"), "{r}");
    }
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
        "F.TextMode := true; F.WriteMode := true; F.Create('r.txt'); F.Write('abc');
         F.Seek(0); F.Seek(F.Len()); F.Write('Z'); F.Close();",
    );
    assert!(r.is_ok(), "{r:?}");
    assert_eq!(s.files().read("r.txt").unwrap(), b"abc\r\nZ\r\n");
}
