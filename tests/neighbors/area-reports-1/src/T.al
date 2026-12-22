// One test codeunit per test: each runs in a session of its own, in id order, and a refusal ends its codeunit.
// 509x0-509x9: one session (al-runner issue 9139). 50910-50914: a later session reads what 50910 wrote (issue 9138).
// 50915-50916: a file another process wrote (issue 8474). 50920-50921: two paths that differ only in case are two files
// on the host (review of draft PR 9561, HIGH-1).

codeunit 50900 "AR1 Own Html Test"
{
    Subtype = Test;

    [Test]
    procedure OwnHtmlHead_ReadBack()
    var
        F: Codeunit "AR1 Files";
    begin
        F.WriteText('own.html', F.HtmlHead());
        if F.ReadText('own.html') <> F.HtmlHead() then
            Error('other text');
    end;
}

codeunit 50901 "AR1 Own Copy Test"
{
    Subtype = Test;

    [Test]
    procedure OwnHtmlHead_CopyReadBack()
    var
        F: Codeunit "AR1 Files";
    begin
        F.WriteText('own-c.html', F.HtmlHead());
        File.Copy('own-c.html', 'own-c2.html');
        if F.ReadText('own-c2.html') <> F.HtmlHead() then
            Error('other text');
    end;
}

codeunit 50902 "AR1 Own Rename Test"
{
    Subtype = Test;

    [Test]
    procedure OwnHtmlHead_RenameReadBack()
    var
        F: Codeunit "AR1 Files";
    begin
        F.WriteText('own-r.html', F.HtmlHead());
        File.Rename('own-r.html', 'own-r2.html');
        if F.ReadText('own-r2.html') <> F.HtmlHead() then
            Error('other text');
    end;
}

codeunit 50903 "AR1 Own Overwrite Test"
{
    Subtype = Test;

    [Test]
    procedure OwnHtmlHead_OverwriteReadBack()
    var
        F: Codeunit "AR1 Files";
    begin
        F.WriteText('own-o.html', F.HtmlHead());
        F.OverwriteStart('own-o.html', '<!DOC');
        if F.ReadText('own-o.html') <> F.HtmlHead() then
            Error('other text');
    end;
}

codeunit 50904 "AR1 Own Byte Test"
{
    Subtype = Test;

    [Test]
    procedure OwnHtmlHead_FirstByte()
    var
        F: Codeunit "AR1 Files";
    begin
        F.WriteText('own-b.html', F.HtmlHead());
        if F.FirstByte('own-b.html') <> 60 then
            Error('other byte');
    end;
}

codeunit 50905 "AR1 Fixture Test"
{
    Subtype = Test;

    [Test]
    procedure Fixture_Read()
    var
        F: Codeunit "AR1 Files";
    begin
        Error('len %1', StrLen(F.ReadText('placeholder.html')));
    end;
}

codeunit 50906 "AR1 Fixture Copy Test"
{
    Subtype = Test;

    [Test]
    procedure Fixture_CopyRead()
    var
        F: Codeunit "AR1 Files";
    begin
        File.Copy('placeholder.html', 'fx-c.html');
        Error('len %1', StrLen(F.ReadText('fx-c.html')));
    end;
}

codeunit 50907 "AR1 Fixture Rename Test"
{
    Subtype = Test;

    [Test]
    procedure Fixture_CopyRenameRead()
    var
        F: Codeunit "AR1 Files";
    begin
        File.Copy('placeholder.html', 'fx-r.html');
        File.Rename('fx-r.html', 'fx-r2.html');
        Error('len %1', StrLen(F.ReadText('fx-r2.html')));
    end;
}

codeunit 50908 "AR1 Fixture Open Test"
{
    Subtype = Test;

    [Test]
    procedure Fixture_OpenWriteClose_Read()
    var
        F: Codeunit "AR1 Files";
    begin
        F.OpenWriteClose('placeholder.html');
        Error('len %1', StrLen(F.ReadText('placeholder.html')));
    end;
}

codeunit 50909 "AR1 Own Erased Test"
{
    Subtype = Test;

    [Test]
    procedure OwnErased_FixtureCopy_Read()
    var
        F: Codeunit "AR1 Files";
    begin
        F.WriteText('reuse.html', F.HtmlHead());
        File.Erase('reuse.html');
        File.Copy('placeholder.html', 'reuse.html');
        Error('len %1', StrLen(F.ReadText('reuse.html')));
    end;
}

codeunit 50910 "AR1 Over Writer Test"
{
    Subtype = Test;

    [Test]
    procedure Over_Write()
    var
        F: Codeunit "AR1 Files";
    begin
        F.WriteText('over.txt', F.Rendered());
        F.OverwriteStart('over.txt', 'ABCDEFG');
        F.SavePdf('over.pdf');
        F.OverwriteStart('over.pdf', 'XXXXX');
        F.WriteText('whole.txt', F.Rendered());
    end;
}

codeunit 50911 "AR1 Over Text Test"
{
    Subtype = Test;

    [Test]
    procedure Over_LaterSession_Read()
    var
        F: Codeunit "AR1 Files";
    begin
        Error('len %1', StrLen(F.ReadText('over.txt')));
    end;
}

codeunit 50912 "AR1 Over Pdf Test"
{
    Subtype = Test;

    [Test]
    procedure OverPdf_LaterSession_FirstByte()
    var
        F: Codeunit "AR1 Files";
    begin
        Error('byte %1', F.FirstByte('over.pdf'));
    end;
}

codeunit 50913 "AR1 Whole Text Test"
{
    Subtype = Test;

    [Test]
    procedure Whole_LaterSession_Read()
    var
        F: Codeunit "AR1 Files";
    begin
        Error('len %1', StrLen(F.ReadText('whole.txt')));
    end;
}

codeunit 50914 "AR1 Over Exists Test"
{
    Subtype = Test;

    [Test]
    procedure Over_LaterSession_Exists()
    var
        F: Codeunit "AR1 Files";
    begin
        if not File.Exists('over.txt') then
            Error('missing');
    end;
}

codeunit 50915 "AR1 Mark Save Test"
{
    Subtype = Test;

    [Test]
    procedure Mark_SaveThenReplace()
    var
        F: Codeunit "AR1 Files";
    begin
        F.Rendered();
        if F.Replaced(F.ReadText('marked-utf8.txt')) = '' then
            Error('empty');
    end;
}

codeunit 50916 "AR1 Mark NoSave Test"
{
    Subtype = Test;

    [Test]
    procedure Mark_NoSaveThenReplace()
    var
        F: Codeunit "AR1 Files";
    begin
        if F.Replaced(F.ReadText('marked-utf8.txt')) = '' then
            Error('empty');
    end;
}

// The writing session itself: its mark holds, whatever the bytes are (issue 9138).
codeunit 50917 "AR1 Over Same Test"
{
    Subtype = Test;

    [Test]
    procedure Over_SameSession_Read()
    var
        F: Codeunit "AR1 Files";
    begin
        F.WriteText('same.txt', F.Rendered());
        F.OverwriteStart('same.txt', 'ABCDEFG');
        Error('len %1', StrLen(F.ReadText('same.txt')));
    end;
}

codeunit 50918 "AR1 Over Same Len Test"
{
    Subtype = Test;

    [Test]
    procedure OverPdf_SameSession_Len()
    var
        F: Codeunit "AR1 Files";
        Fl: File;
    begin
        F.SavePdf('same.pdf');
        F.OverwriteStart('same.pdf', 'XXXXX');
        Fl.Open('same.pdf');
        if Fl.Len() <= 0 then
            Error('empty');
        Fl.Close();
    end;
}

// A file 50900 wrote, read in a later session: the session that wrote it knew it as its own; this one does not.
codeunit 50919 "AR1 Own Later Test"
{
    Subtype = Test;

    [Test]
    procedure OwnHtmlHead_LaterSession_Read()
    var
        F: Codeunit "AR1 Files";
    begin
        Error('len %1', StrLen(F.ReadText('own.html')));
    end;
}

// An own write to ALIAS.HTML makes no other file the session's own: alias.html still holds this session's Html output.
codeunit 50920 "AR1 Alias Save Test"
{
    Subtype = Test;

    [Test]
    procedure Alias_OwnUpperCase_ReadSavedLower()
    var
        F: Codeunit "AR1 Files";
    begin
        F.SaveHtml('alias.html');
        F.WriteText('ALIAS.HTML', F.HtmlHead());
        Error('len %1', StrLen(F.ReadText('alias.html')));
    end;
}

// The same against a file another process wrote.
codeunit 50921 "AR1 Alias Fixture Test"
{
    Subtype = Test;

    [Test]
    procedure Alias_OwnUpperCase_ReadFixtureLower()
    var
        F: Codeunit "AR1 Files";
    begin
        F.WriteText('ALIAS-FIXTURE.HTML', F.HtmlHead());
        Error('len %1', StrLen(F.ReadText('alias-fixture.html')));
    end;
}

// DirFileSystem strips a leading '\': \TEMP\lead.html and TEMP\lead.html are one disk file. The save under the second
// spelling ends own for the file name, so the first spelling reads as main does (review of draft PR 9561, round 2).
codeunit 50922 "AR1 Alias Lead Test"
{
    Subtype = Test;

    [Test]
    procedure Alias_OwnLeadingBackslash_SaveNoLead_Read()
    var
        F: Codeunit "AR1 Files";
    begin
        F.WriteText('\TEMP\lead.html', F.HtmlHead());
        F.SaveHtml('TEMP\lead.html');
        Error('len %1', StrLen(F.ReadText('\TEMP\lead.html')));
    end;
}

// DirFileSystem drops '.' parts: ./dot.html and dot.html are one disk file.
codeunit 50923 "AR1 Alias Dot Test"
{
    Subtype = Test;

    [Test]
    procedure Alias_OwnDotSlash_SavePlain_Read()
    var
        F: Codeunit "AR1 Files";
    begin
        F.WriteText('./dot.html', F.HtmlHead());
        F.SaveHtml('dot.html');
        Error('len %1', StrLen(F.ReadText('./dot.html')));
    end;
}

// The own write is the runtime's whole placeholder page, byte for byte, so the save under the other spelling leaves the
// same bytes: the save ends own for the file name, and the read refuses as on main.
codeunit 50924 "AR1 Alias Image Test"
{
    Subtype = Test;

    [Test]
    procedure Alias_OwnWholeImage_SaveNoLead_Read()
    var
        F: Codeunit "AR1 Files";
    begin
        F.WriteText('\TEMP\img.html', F.HtmlImage());
        F.SaveHtml('TEMP\img.html');
        Error('len %1', StrLen(F.ReadText('\TEMP\img.html')));
    end;
}

// The same page written and read under one spelling, no save: main refuses it; head reads back what AL wrote.
codeunit 50925 "AR1 Own Image Test"
{
    Subtype = Test;

    [Test]
    procedure OwnWholeImage_ReadBack()
    var
        F: Codeunit "AR1 Files";
    begin
        F.WriteText('img2.html', F.HtmlImage());
        Error('len %1', StrLen(F.ReadText('img2.html')));
    end;
}

// Review round 3 of draft PR 9561: own text A under one spelling, a placeholder Html save under another spelling of the
// same disk file, then A written over that file from its first byte through the save's spelling. The disk holds A again,
// but BC holds its rendering with its first bytes written over: main refuses the read, and so must head.
codeunit 50926 "AR1 Hybrid Lead Test"
{
    Subtype = Test;

    [Test]
    procedure Hybrid_OwnLead_SaveNoLead_OverwriteSame_Read()
    var
        F: Codeunit "AR1 Files";
    begin
        F.WriteText('\TEMP\hyb.html', F.HtmlLong());
        F.SaveHtml('TEMP\hyb.html');
        F.OverwriteStart('TEMP\hyb.html', F.HtmlLong());
        Error('len %1', StrLen(F.ReadText('\TEMP\hyb.html')));
    end;
}

codeunit 50927 "AR1 Hybrid Dot Test"
{
    Subtype = Test;

    [Test]
    procedure Hybrid_OwnDot_SavePlain_OverwriteSame_Read()
    var
        F: Codeunit "AR1 Files";
    begin
        F.WriteText('./hybd.html', F.HtmlLong());
        F.SaveHtml('hybd.html');
        F.OverwriteStart('hybd.html', F.HtmlLong());
        Error('len %1', StrLen(F.ReadText('./hybd.html')));
    end;
}

// Redesign round: the other spellings the files directory gives one file (repeated separators, a `.` part inside the
// path, `/` against `\`), and the ones BC on Windows gives one file while the Linux disk keeps two (case, a trailing dot,
// a short 8.3 name, a drive letter). Each refuses, as on main.
codeunit 50928 "AR1 Hybrid Sep Test"
{
    Subtype = Test;

    [Test]
    procedure Hybrid_OwnDoubleSep_SaveSingle_OverwriteSame_Read()
    var
        F: Codeunit "AR1 Files";
    begin
        F.WriteText('TEMP\\hyb2.html', F.HtmlLong());
        F.SaveHtml('TEMP\hyb2.html');
        F.OverwriteStart('TEMP\hyb2.html', F.HtmlLong());
        Error('len %1', StrLen(F.ReadText('TEMP\\hyb2.html')));
    end;
}

codeunit 50929 "AR1 Hybrid Inner Dot Test"
{
    Subtype = Test;

    [Test]
    procedure Hybrid_OwnInnerDot_SavePlain_OverwriteSame_Read()
    var
        F: Codeunit "AR1 Files";
    begin
        F.WriteText('TEMP\.\hyb3.html', F.HtmlLong());
        F.SaveHtml('TEMP\hyb3.html');
        F.OverwriteStart('TEMP\hyb3.html', F.HtmlLong());
        Error('len %1', StrLen(F.ReadText('TEMP\.\hyb3.html')));
    end;
}

codeunit 50930 "AR1 Hybrid Slash Test"
{
    Subtype = Test;

    [Test]
    procedure Hybrid_OwnSlash_SaveBackslash_OverwriteSame_Read()
    var
        F: Codeunit "AR1 Files";
    begin
        F.WriteText('\TEMP/hyb4.html', F.HtmlLong());
        F.SaveHtml('TEMP\hyb4.html');
        F.OverwriteStart('TEMP\hyb4.html', F.HtmlLong());
        Error('len %1', StrLen(F.ReadText('\TEMP/hyb4.html')));
    end;
}

codeunit 50931 "AR1 Hybrid Case Test"
{
    Subtype = Test;

    [Test]
    procedure Hybrid_OwnUpper_SaveLower_OverwriteSame_Read()
    var
        F: Codeunit "AR1 Files";
    begin
        F.WriteText('HYBC.HTML', F.HtmlLong());
        F.SaveHtml('hybc.html');
        F.OverwriteStart('hybc.html', F.HtmlLong());
        Error('len %1', StrLen(F.ReadText('HYBC.HTML')));
    end;
}

codeunit 50932 "AR1 Alias Trailing Dot Test"
{
    Subtype = Test;

    [Test]
    procedure Alias_OwnPlain_SaveTrailingDot_Read()
    var
        F: Codeunit "AR1 Files";
    begin
        F.WriteText('hybt.html', F.HtmlLong());
        F.SaveHtml('hybt.html.');
        Error('len %1', StrLen(F.ReadText('hybt.html')));
    end;
}

codeunit 50933 "AR1 Alias Short Name Test"
{
    Subtype = Test;

    [Test]
    procedure Alias_OwnLong_SaveShortName_Read()
    var
        F: Codeunit "AR1 Files";
    begin
        F.WriteText('longfilename.html', F.HtmlLong());
        F.SaveHtml('LONGFI~1.HTM');
        Error('len %1', StrLen(F.ReadText('longfilename.html')));
    end;
}

codeunit 50934 "AR1 Alias Drive Test"
{
    Subtype = Test;

    [Test]
    procedure Alias_OwnDrive_SaveNoDrive_Read()
    var
        F: Codeunit "AR1 Files";
    begin
        F.WriteText('C:\TEMP\drv.html', F.HtmlLong());
        F.SaveHtml('\TEMP\drv.html');
        Error('len %1', StrLen(F.ReadText('C:\TEMP\drv.html')));
    end;
}

// Two own files of one name in two folders: only the later write is own, so the first reads as on main (refused).
codeunit 50935 "AR1 Own Same Name Test"
{
    Subtype = Test;

    [Test]
    procedure Own_SameNameTwoFolders_ReadFirst()
    var
        F: Codeunit "AR1 Files";
    begin
        F.WriteText('samea\same.html', F.HtmlLong());
        F.WriteText('sameb\same.html', F.HtmlLong());
        Error('len %1', StrLen(F.ReadText('samea\same.html')));
    end;
}

// Review round 4 of draft PR 9561: a File opened on an own file is own only while no write of its file name came after its
// Open. Every cell refuses, as on main.
codeunit 50936 "AR1 Stale Save Test"
{
    Subtype = Test;

    [Test]
    procedure Stale_OwnOpenWrite_SaveHtml_Close_Read()
    var
        F: Codeunit "AR1 Files";
        H: File;
    begin
        F.WriteText('stale.html', F.HtmlHead());
        H.WriteMode(true);
        H.Open('stale.html');
        F.SaveHtml('stale.html');
        H.Close();
        Error('len %1', StrLen(F.ReadText('stale.html')));
    end;
}

codeunit 50937 "AR1 Stale Save Dot Test"
{
    Subtype = Test;

    [Test]
    procedure Stale_OwnOpenWrite_SaveHtmlDot_Close_Read()
    var
        F: Codeunit "AR1 Files";
        H: File;
    begin
        F.WriteText('stale3.html', F.HtmlHead());
        H.WriteMode(true);
        H.Open('stale3.html');
        F.SaveHtml('./stale3.html');
        H.Close();
        Error('len %1', StrLen(F.ReadText('stale3.html')));
    end;
}

codeunit 50938 "AR1 Stale Own Test"
{
    Subtype = Test;

    [Test]
    procedure Stale_OwnOpenWrite_OwnLonger_Close_Read()
    var
        F: Codeunit "AR1 Files";
        H: File;
    begin
        F.WriteText('stale2.html', F.HtmlHead());
        H.WriteMode(true);
        H.Open('stale2.html');
        F.WriteText('stale2.html', F.HtmlLong());
        H.Close();
        Error('len %1', StrLen(F.ReadText('stale2.html')));
    end;
}

codeunit 50939 "AR1 Snapshot Save Test"
{
    Subtype = Test;

    [Test]
    procedure Snapshot_OwnOpenRead_SaveHtml_Read()
    var
        F: Codeunit "AR1 Files";
        H: File;
        InS: InStream;
        T: Text;
    begin
        F.WriteText('snap.html', F.HtmlHead());
        H.Open('snap.html', TextEncoding::UTF8);
        F.SaveHtml('snap.html');
        H.CreateInStream(InS);
        InS.Read(T);
        H.Close();
        Error('len %1', StrLen(T));
    end;
}

codeunit 50940 "AR1 Snapshot Own Test"
{
    Subtype = Test;

    [Test]
    procedure Snapshot_OwnOpenRead_OwnLonger_Read()
    var
        F: Codeunit "AR1 Files";
        H: File;
        InS: InStream;
        T: Text;
    begin
        F.WriteText('snap2.html', F.HtmlHead());
        H.Open('snap2.html', TextEncoding::UTF8);
        F.WriteText('snap2.html', F.HtmlLong());
        H.CreateInStream(InS);
        InS.Read(T);
        H.Close();
        Error('len %1', StrLen(T));
    end;
}

// No line pins a WriteMode Close that wrote nothing: the file reads as on main.
codeunit 50941 "AR1 Untouched Close Test"
{
    Subtype = Test;

    [Test]
    procedure Control_OwnOpenWrite_Close_Read()
    var
        F: Codeunit "AR1 Files";
    begin
        F.WriteText('ctl.html', F.HtmlHead());
        F.OpenWriteClose('ctl.html');
        Error('len %1', StrLen(F.ReadText('ctl.html')));
    end;
}

// Two Files on one own file: the Close of the second ends own for the first.
codeunit 50942 "AR1 Two Files Close Test"
{
    Subtype = Test;

    [Test]
    procedure Two_OwnOpenRead_OwnOpenWrite_Close_ReadFirst()
    var
        F: Codeunit "AR1 Files";
        H1: File;
        H2: File;
        InS: InStream;
        T: Text;
    begin
        F.WriteText('two.html', F.HtmlHead());
        H1.Open('two.html', TextEncoding::UTF8);
        H2.WriteMode(true);
        H2.Open('two.html');
        H2.Close();
        H1.CreateInStream(InS);
        InS.Read(T);
        H1.Close();
        Error('len %1', StrLen(T));
    end;
}

codeunit 50943 "AR1 Two Files Save Test"
{
    Subtype = Test;

    [Test]
    procedure Two_OwnOpenWrite_SaveHtml_CloseBoth_Read()
    var
        F: Codeunit "AR1 Files";
        H1: File;
        H2: File;
    begin
        F.WriteText('two2.html', F.HtmlHead());
        H1.WriteMode(true);
        H1.Open('two2.html');
        H2.WriteMode(true);
        H2.Open('two2.html');
        F.SaveHtml('two2.html');
        H1.Close();
        H2.Close();
        Error('len %1', StrLen(F.ReadText('two2.html')));
    end;
}
