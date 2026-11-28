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
// spelling leaves bytes the own write did not write, so the first spelling reads as main does (review of draft PR 9561,
// round 2).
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
// same bytes: an own file never starts with a whole placeholder image, and the read refuses as on main.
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

// The same page written and read under one spelling, no save: main refuses it, and so does head now.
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
