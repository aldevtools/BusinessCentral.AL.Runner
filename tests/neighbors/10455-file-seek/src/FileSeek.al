// The shapes next to the one al-runner issue 10455 measures: a text-mode append after Seek(File.Len()) is the measured
// write; the seek's positions, its negative code and the closed-file error are pinned by the corpus; a write after a
// seek to any other position refuses on purpose.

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

    [Test]
    procedure SeekAppendTextMode()
    var
        F: File;
    begin
        F.CreateTempFile();
        F.TextMode(true);
        F.Write('a');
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

    // A write after a seek to any position but the end refuses, also where a fresh stream would write there.
    [Test]
    procedure SeekThenWriteBeforeEndRefuses()
    var
        F: File;
    begin
        F.CreateTempFile();
        F.TextMode(true);
        F.Write('a');
        if TrySeekAndWrite(F, 0) then
            Error('a write after Seek(0) did not fail');
        F.Close();
    end;
}
