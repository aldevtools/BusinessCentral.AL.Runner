// One test codeunit per test: each runs in a session of its own, in id order.

// `\TEMP\x.html` and `/TEMP/x.html` are two files in memory: an own write to one makes the other no own file
// (review of draft PR 9561, HIGH-1).
codeunit 50970 "AR1M Alias Sep Test"
{
    Subtype = Test;

    [Test]
    procedure Mem_Alias_OwnBackslash_ReadSavedSlash()
    var
        F: Codeunit "AR1M Files";
    begin
        F.SaveHtml('/TEMP/x.html');
        F.WriteText('\TEMP\x.html', F.HtmlHead());
        Error('len %1', StrLen(F.ReadText('/TEMP/x.html')));
    end;
}

// A file whose content was never produced (a workbook writer left open), read in a later session: the in-memory file
// system is the session's own, so the later session finds no file on either binary. No later session reads the mark
// fs_write_unproduced now writes (follow-up 1 of the review of draft PR 9561).
codeunit 50971 "AR1M Unproduced Writer Test"
{
    Subtype = Test;

    [Test]
    procedure Unproduced_Write()
    var
        F: Codeunit "AR1M Files";
    begin
        F.OpenWorkbook('\TEMP\open.xlsx');
    end;
}

codeunit 50972 "AR1M Unproduced Read Test"
{
    Subtype = Test;

    [Test]
    procedure Unproduced_LaterSession_Read()
    var
        F: Codeunit "AR1M Files";
    begin
        Error('len %1', StrLen(F.ReadText('\TEMP\open.xlsx')));
    end;
}
