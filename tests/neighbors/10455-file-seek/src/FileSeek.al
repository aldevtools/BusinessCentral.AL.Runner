// The shapes next to the one al-runner issue 10455 measures: a text-mode append after Seek(File.Len()) is the measured
// write; a seek moves the position the file's streams share (an OutStream created after Seek(0) writes over the start, an
// InStream always reads from the start); the seek's positions, its negative code and the closed-file error are pinned by
// the corpus; a write after a seek to any other position refuses on purpose.

codeunit 78610 "Neighbors File Seek Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [TryFunction]
    local procedure TrySeek(var F: File; Pos: Integer)
    begin
        F.Seek(Pos);
    end;

    [TryFunction]
    local procedure TrySeekAndWrite(var F: File; Pos: Integer)
    begin
        F.Seek(Pos);
        F.Write('x');
    end;

    [TryFunction]
    local procedure TryCreateOutStream(var F: File; var O: OutStream)
    begin
        F.CreateOutStream(O);
    end;

    local procedure FileHex(Name: Text; var H: Text)
    var
        F: File;
        I: InStream;
        B: Byte;
        J: Integer;
        D: Text;
    begin
        H := '';
        D := '0123456789ABCDEF';
        F.Open(Name);
        F.CreateInStream(I);
        while not I.EOS() do begin
            I.Read(B);
            J := B;
            H := H + CopyStr(D, J div 16 + 1, 1) + CopyStr(D, J mod 16 + 1, 1);
        end;
        F.Close();
    end;

    // A write on a File that never sought lands where the buffer position is: after the OutStream's bytes and terminator,
    // not over them from zero.
    [Test]
    procedure FileWriteAfterOutStreamKeepsCursor()
    var
        F: File;
        O: OutStream;
        H: Text;
    begin
        F.Create('neighbor-seek-h.bin');
        F.TextMode(true);
        F.CreateOutStream(O);
        O.Write('AB');
        F.Write('Z');
        F.Close();
        FileHex('neighbor-seek-h.bin', H);
        if H <> '4142005A0D0A' then
            Error('bytes %1', H);
    end;

    // Two OutStreams created before any write and without a seek both write in turn, as on main.
    [Test]
    procedure TwoOutStreamsWithoutSeekBothWrite()
    var
        F: File;
        O: OutStream;
        O2: OutStream;
        H: Text;
    begin
        F.Create('neighbor-seek-f.bin');
        F.CreateOutStream(O);
        F.CreateOutStream(O2);
        O.Write('AB');
        O2.Write('CD');
        if F.Len() <> 6 then
            Error('Len %1', F.Len());
        F.Close();
        FileHex('neighbor-seek-f.bin', H);
        if H <> '414200434400' then
            Error('bytes %1', H);
    end;

    [Test]
    procedure SeekAppendTextMode()
    var
        F: File;
    begin
        F.Create('neighbor-seek-append.txt');
        F.TextMode(true);
        F.Write('a');
        F.Close();
        F.WriteMode(true);
        F.Open('neighbor-seek-append.txt');
        F.Seek(F.Len());
        F.Write('b');
        if F.Len() <> 6 then
            Error('Len %1', F.Len());
        F.Close();
    end;

    [Test]
    procedure SeekNegativeCode()
    var
        F: File;
        Code: Text;
    begin
        F.CreateTempFile();
        if TrySeek(F, -1) then
            Error('negative seek did not fail');
        Code := GetLastErrorCode();
        if Code <> 'StreamIO:IO' then
            Error('code %1', Code);
        F.Close();
    end;

    [Test]
    procedure SeekClosedFileError()
    var
        F: File;
    begin
        F.CreateTempFile();
        F.Close();
        if TrySeek(F, 0) then
            Error('seek on a closed file did not fail');
        if GetLastErrorText() <> 'The file is not open.' then
            Error('text %1', GetLastErrorText());
        if GetLastErrorCode() <> 'FileNotOpened' then
            Error('code %1', GetLastErrorCode());
    end;

    [Test]
    procedure SeekBeyondEndKeepsLength()
    var
        F: File;
        Len: Integer;
    begin
        F.CreateTempFile();
        F.TextMode(true);
        F.Write('a');
        Len := F.Len();
        F.Seek(Len + 10);
        if F.Len() <> Len then
            Error('Len %1', F.Len());
        F.Close();
    end;

    // An OutStream created after Seek(0) writes over the start of the content, terminator included.
    [Test]
    procedure SeekThenOutStreamWritesAtStart()
    var
        F: File;
        O: OutStream;
        H: Text;
    begin
        F.Create('neighbor-seek-a.bin');
        F.CreateOutStream(O);
        O.Write('AB');
        F.Seek(0);
        F.CreateOutStream(O);
        O.Write('CD');
        if F.Len() <> 3 then
            Error('Len %1', F.Len());
        F.Close();
        FileHex('neighbor-seek-a.bin', H);
        if H <> '434400' then
            Error('bytes %1', H);
    end;

    // An OutStream created after Seek(0) on a fresh file writes the text and its terminator at the start.
    [Test]
    procedure SeekBeforeOutStreamWritesText()
    var
        F: File;
        O: OutStream;
        H: Text;
    begin
        F.Create('neighbor-seek-b.bin');
        F.Seek(0);
        F.CreateOutStream(O);
        O.Write('XY');
        if F.Len() <> 3 then
            Error('Len %1', F.Len());
        F.Close();
        FileHex('neighbor-seek-b.bin', H);
        if H <> '585900' then
            Error('bytes %1', H);
    end;

    // An OutStream that existed before the Seek keeps its own position and appends after its earlier write.
    [Test]
    procedure SeekThenSameOutStreamAppends()
    var
        F: File;
        O: OutStream;
        H: Text;
    begin
        F.Create('neighbor-seek-e.bin');
        F.CreateOutStream(O);
        O.Write('AB');
        F.Seek(0);
        O.Write('CD');
        if F.Len() <> 6 then
            Error('Len %1', F.Len());
        F.Close();
        FileHex('neighbor-seek-e.bin', H);
        if H <> '414200434400' then
            Error('bytes %1', H);
    end;

    // An InStream created after a Seek reads from the start, not from the position the seek set.
    [Test]
    procedure InStreamAfterSeekReadsFromStart()
    var
        F: File;
        O: OutStream;
        I: InStream;
        V: Text;
    begin
        F.Create('neighbor-seek-c.bin');
        F.CreateOutStream(O);
        O.Write('ABCDEFGH');
        F.Close();
        F.Open('neighbor-seek-c.bin');
        F.Seek(4);
        F.CreateInStream(I);
        V := '';
        I.ReadText(V, 20);
        F.Close();
        if V <> 'ABCDEFGH' then
            Error('read %1', V);
    end;

    // An InStream created before a Seek reads from the start as well.
    [Test]
    procedure InStreamBeforeSeekReadsFromStart()
    var
        F: File;
        O: OutStream;
        I: InStream;
        V: Text;
    begin
        F.Create('neighbor-seek-d.bin');
        F.CreateOutStream(O);
        O.Write('ABCDEFGH');
        F.Close();
        F.Open('neighbor-seek-d.bin');
        F.CreateInStream(I);
        F.Seek(4);
        V := '';
        I.ReadText(V, 20);
        F.Close();
        if V <> 'ABCDEFGH' then
            Error('read %1', V);
    end;

    // A second OutStream after a write keeps the first stream's cursor: it refuses instead of rewinding the shared position.
    [Test]
    procedure SecondOutStreamAfterWriteKeepsFirstCursor()
    var
        F: File;
        O: OutStream;
        O2: OutStream;
        H: Text;
    begin
        F.Create('neighbor-seek-g.bin');
        F.TextMode(true);
        F.CreateOutStream(O);
        O.Write('AB');
        if TryCreateOutStream(F, O2) then
            Error('a second OutStream after a write did not fail');
        F.Close();
        FileHex('neighbor-seek-g.bin', H);
        if H <> '414200' then
            Error('bytes %1', H);
    end;

    // A write after a seek to the start refuses.
    [Test]
    procedure SeekThenWriteAtStartRefuses()
    var
        F: File;
    begin
        F.Create('neighbor-seek-refuse-start.txt');
        F.TextMode(true);
        F.Write('a');
        if TrySeekAndWrite(F, 0) then
            Error('a write after Seek(0) did not fail');
        F.Close();
    end;

    // A write after a seek to a middle offset refuses.
    [Test]
    procedure SeekThenWriteAtMiddleRefuses()
    var
        F: File;
    begin
        F.Create('neighbor-seek-refuse-middle.txt');
        F.TextMode(true);
        F.Write('a');
        if TrySeekAndWrite(F, 2) then
            Error('a write after Seek(2) did not fail');
        F.Close();
    end;

    // A write after a seek past the end refuses.
    [Test]
    procedure SeekThenWritePastEndRefuses()
    var
        F: File;
    begin
        F.Create('neighbor-seek-refuse-past.txt');
        F.TextMode(true);
        F.Write('a');
        if TrySeekAndWrite(F, F.Len() + 10) then
            Error('a write after Seek(Len+10) did not fail');
        F.Close();
    end;

    // A further OutStream after a stream wrote since Seek(0) writes from the start and keeps its terminator there.
    [Test]
    procedure FurtherOutStreamAfterSeekStreamWrote()
    var
        F: File;
        O: OutStream;
        O2: OutStream;
        H: Text;
    begin
        F.Create('neighbor-seek-i.bin');
        F.Seek(0);
        F.CreateOutStream(O);
        O.Write('AB');
        F.CreateOutStream(O2);
        O2.Write('CD');
        if F.Len() <> 3 then
            Error('Len %1', F.Len());
        F.Close();
        FileHex('neighbor-seek-i.bin', H);
        if H <> '434400' then
            Error('bytes %1', H);
    end;

    // A third OutStream after the measured overwrite case writes from the start and keeps its terminator there.
    [Test]
    procedure ThirdOutStreamAfterSeekOverwriteWritesAtStart()
    var
        F: File;
        O: OutStream;
        O2: OutStream;
        H: Text;
    begin
        F.Create('neighbor-seek-j.bin');
        F.CreateOutStream(O);
        O.Write('AB');
        F.Seek(0);
        F.CreateOutStream(O);
        O.Write('CD');
        F.CreateOutStream(O2);
        O2.Write('EF');
        if F.Len() <> 3 then
            Error('Len %1', F.Len());
        F.Close();
        FileHex('neighbor-seek-j.bin', H);
        if H <> '454600' then
            Error('bytes %1', H);
    end;

    // A shorter OutStream write after Seek(0) overwrites the start and keeps the old tail.
    [Test]
    procedure SeekThenShorterOutStreamKeepsTail()
    var
        F: File;
        O: OutStream;
        H: Text;
    begin
        F.Create('neighbor-seek-l.bin');
        F.CreateOutStream(O);
        O.Write('ABCDEFGH');
        F.Seek(0);
        F.CreateOutStream(O);
        O.Write('XY');
        if F.Len() <> 9 then
            Error('Len %1', F.Len());
        F.Close();
        FileHex('neighbor-seek-l.bin', H);
        if H <> '585900444546474800' then
            Error('bytes %1', H);
    end;

    // The same on a file opened with WriteMode that already holds longer content.
    [Test]
    procedure WriteModeOpenSeekThenShorterOutStreamKeepsTail()
    var
        F: File;
        O, O2: OutStream;
        H: Text;
    begin
        F.Create('neighbor-seek-m.bin');
        F.CreateOutStream(O);
        O.Write('ABCDEFGH');
        F.Close();
        F.WriteMode(true);
        F.Open('neighbor-seek-m.bin');
        F.Seek(0);
        F.CreateOutStream(O2);
        O2.Write('XY');
        if F.Len() <> 9 then
            Error('Len %1', F.Len());
        F.Close();
        F.WriteMode(false);
        FileHex('neighbor-seek-m.bin', H);
        if H <> '585900444546474800' then
            Error('bytes %1', H);
    end;

    // A further OutStream that writes less than the stream before it keeps the tail of the longer write.
    [Test]
    procedure FurtherOutStreamShorterThanFirstKeepsTail()
    var
        F: File;
        O, O2: OutStream;
        H: Text;
    begin
        F.Create('neighbor-seek-n.bin');
        F.Seek(0);
        F.CreateOutStream(O);
        O.Write('ABCD');
        F.CreateOutStream(O2);
        O2.Write('E');
        if F.Len() <> 5 then
            Error('Len %1', F.Len());
        F.Close();
        FileHex('neighbor-seek-n.bin', H);
        if H <> '4500434400' then
            Error('bytes %1', H);
    end;

    // Seek(0) and CreateOutStream with no write keeps the content and the length.
    [Test]
    procedure SeekThenCreateOutStreamWithoutWriteKeepsLength()
    var
        F: File;
        O, O2: OutStream;
        H: Text;
    begin
        F.Create('neighbor-seek-o.bin');
        F.CreateOutStream(O);
        O.Write('ABCDEFGH');
        F.Seek(0);
        F.CreateOutStream(O2);
        if F.Len() <> 9 then
            Error('Len %1', F.Len());
        F.Close();
        FileHex('neighbor-seek-o.bin', H);
        if H <> '414243444546474800' then
            Error('bytes %1', H);
    end;
}
