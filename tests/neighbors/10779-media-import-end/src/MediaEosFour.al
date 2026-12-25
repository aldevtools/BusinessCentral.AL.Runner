// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/
//   dev-itpro/developer/methods-auto/media/media-importstream-method
// Scope: in-scope (OnPrem app: the four-argument ImportStream does not compile in the Cloud app, AL0126)
// Fixtures used: Assert (60021), table "REC MediaEos Row" (97700)
// BC versions: 27.5+ (the cells that expect the picture load error: 27 and 28)
//
// Media.ImportStream(InStream, description, MIME type, file name) of a stream read to the end (AL Runner pull request 10779),
// with a MIME type and a file name extension of different kinds: the MIME type decides. ME: empty field; MF: the field already
// holds a media. Used: the result is assigned; Drop: the call is a statement.
codeunit 97762 "REC MediaEos Four Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Row: Record "REC MediaEos Row";
        Src: Record "REC MediaEos Row";
        Cut: Record "REC MediaEos Row";
        Old: Record "REC MediaEos Row";
        Assert: Codeunit Assert;
        DocxMimeTxt: Label 'application/vnd.openxmlformats-officedocument.wordprocessingml.document', Locked = true;

    [Test]
    procedure Four_OfficeTxt_ME_Used()
    // CLAIM: what the four-argument ImportStream (description, MIME type, file name) does with a stream read to the end.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Obs: Text;
    begin
        Initialize();
        PrepareReadToEnd(InS);
        ClearLastError();
        Result := Row.Pic.ImportStream(InS, 'new', DocxMimeTxt, 'a.txt');
        Obs := 'ret=' + IdKind(Result, Row.Pic.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText() + ' | field ' + MediaState(OldId);
        Assert.AreEqual(
            'ret=null err=MediaUnsupportedFormat/Microsoft Office document cannot be imported. File header is cor'
            + 'rupt (MIME type: application/vnd.openxmlformats-officedocument.wordprocessingml.document. | field ha'
            + 'svalue=0 id=null', Obs, 'Result, error and field after ImportStream');
    end;

    [Test]
    procedure Four_OfficeTxt_ME_Drop()
    // CLAIM: what the four-argument ImportStream (description, MIME type, file name) does with a stream read to the end.
    var
        InS: InStream;
        OldId: Guid;
    begin
        Initialize();
        PrepareReadToEnd(InS);
        ClearLastError();
        asserterror Row.Pic.ImportStream(InS, 'new', DocxMimeTxt, 'a.txt');

        Assert.AreEqual(
            'Microsoft Office document cannot be imported. File header is corrupt (MIME type: application/vnd.ope'
            + 'nxmlformats-officedocument.wordprocessingml.document.', GetLastErrorText(), 'Error of ImportStream');
    end;

    [Test]
    procedure Four_OfficeTxt_MF_Used()
    // CLAIM: what the four-argument ImportStream (description, MIME type, file name) does with a stream read to the end.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Obs: Text;
    begin
        Initialize();
        Row.Pic.ImportStream(OldStream(), 'old', 'text/plain');
        OldId := Row.Pic.MediaId();
        PrepareReadToEnd(InS);
        ClearLastError();
        Result := Row.Pic.ImportStream(InS, 'new', DocxMimeTxt, 'a.txt');
        Obs := 'ret=' + IdKind(Result, Row.Pic.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText() + ' | field ' + MediaState(OldId);
        Assert.AreEqual(
            'ret=null err=MediaUnsupportedFormat/Microsoft Office document cannot be imported. File header is cor'
            + 'rupt (MIME type: application/vnd.openxmlformats-officedocument.wordprocessingml.document. | field ha'
            + 'svalue=1 id=old (size=14,text=old-content-12,mime=text/plain,desc=old)', Obs, 'Result, error and field after ImportStream');
    end;

    [Test]
    procedure Four_OfficeTxt_MF_Drop()
    // CLAIM: what the four-argument ImportStream (description, MIME type, file name) does with a stream read to the end.
    var
        InS: InStream;
        OldId: Guid;
    begin
        Initialize();
        Row.Pic.ImportStream(OldStream(), 'old', 'text/plain');
        OldId := Row.Pic.MediaId();
        PrepareReadToEnd(InS);
        ClearLastError();
        asserterror Row.Pic.ImportStream(InS, 'new', DocxMimeTxt, 'a.txt');

        Assert.AreEqual(
            'Microsoft Office document cannot be imported. File header is corrupt (MIME type: application/vnd.ope'
            + 'nxmlformats-officedocument.wordprocessingml.document.', GetLastErrorText(), 'Error of ImportStream');
    end;

    [Test]
    procedure Four_TxtDocx_ME_Used()
    // CLAIM: what the four-argument ImportStream (description, MIME type, file name) does with a stream read to the end.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Obs: Text;
    begin
        Initialize();
        PrepareReadToEnd(InS);
        ClearLastError();
        Result := Row.Pic.ImportStream(InS, 'new', 'text/plain', 'a.docx');
        Obs := 'ret=' + IdKind(Result, Row.Pic.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText() + ' | field ' + MediaState(OldId);
        Assert.AreEqual(
            'ret=field-id err=/ | field hasvalue=1 id=field-id (size=0,text=,mime=text/plain,desc=new)', Obs, 'Result, error and field after ImportStream');
    end;

    [Test]
    procedure Four_TxtDocx_ME_Drop()
    // CLAIM: what the four-argument ImportStream (description, MIME type, file name) does with a stream read to the end.
    var
        InS: InStream;
        OldId: Guid;
        Obs: Text;
    begin
        Initialize();
        PrepareReadToEnd(InS);
        ClearLastError();
        Row.Pic.ImportStream(InS, 'new', 'text/plain', 'a.docx');
        Obs := 'ret=dropped';
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText() + ' | field ' + MediaState(OldId);
        Assert.AreEqual(
            'ret=dropped err=/ | field hasvalue=1 id=field-id (size=0,text=,mime=text/plain,desc=new)', Obs, 'Result, error and field after ImportStream');
    end;

    [Test]
    procedure Four_TxtDocx_MF_Used()
    // CLAIM: what the four-argument ImportStream (description, MIME type, file name) does with a stream read to the end.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Obs: Text;
    begin
        Initialize();
        Row.Pic.ImportStream(OldStream(), 'old', 'text/plain');
        OldId := Row.Pic.MediaId();
        PrepareReadToEnd(InS);
        ClearLastError();
        Result := Row.Pic.ImportStream(InS, 'new', 'text/plain', 'a.docx');
        Obs := 'ret=' + IdKind(Result, Row.Pic.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText() + ' | field ' + MediaState(OldId);
        Assert.AreEqual(
            'ret=field-id err=/ | field hasvalue=1 id=field-id (size=0,text=,mime=text/plain,desc=new)', Obs, 'Result, error and field after ImportStream');
    end;

    [Test]
    procedure Four_TxtDocx_MF_Drop()
    // CLAIM: what the four-argument ImportStream (description, MIME type, file name) does with a stream read to the end.
    var
        InS: InStream;
        OldId: Guid;
        Obs: Text;
    begin
        Initialize();
        Row.Pic.ImportStream(OldStream(), 'old', 'text/plain');
        OldId := Row.Pic.MediaId();
        PrepareReadToEnd(InS);
        ClearLastError();
        Row.Pic.ImportStream(InS, 'new', 'text/plain', 'a.docx');
        Obs := 'ret=dropped';
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText() + ' | field ' + MediaState(OldId);
        Assert.AreEqual(
            'ret=dropped err=/ | field hasvalue=1 id=field-id (size=0,text=,mime=text/plain,desc=new)', Obs, 'Result, error and field after ImportStream');
    end;

#if not BC29PLUS
    [Test]
    procedure Four_PngTxt_ME_Used()
    // CLAIM: what the four-argument ImportStream (description, MIME type, file name) does with a stream read to the end.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Obs: Text;
    begin
        Initialize();
        PrepareReadToEnd(InS);
        ClearLastError();
        Result := Row.Pic.ImportStream(InS, 'new', 'image/png', 'a.txt');
        Obs := 'ret=' + IdKind(Result, Row.Pic.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText() + ' | field ' + MediaState(OldId);
        Assert.AreEqual(
            'ret=null err=ImageLoadError:Argument/The media object could not be loaded because it is not a valid '
            + 'image type, such as JPEG, GIF, or PNG. | field hasvalue=0 id=null', Obs, 'Result, error and field after ImportStream');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Four_PngTxt_ME_Drop()
    // CLAIM: what the four-argument ImportStream (description, MIME type, file name) does with a stream read to the end.
    var
        InS: InStream;
        OldId: Guid;
    begin
        Initialize();
        PrepareReadToEnd(InS);
        ClearLastError();
        asserterror Row.Pic.ImportStream(InS, 'new', 'image/png', 'a.txt');

        Assert.AreEqual(
            'The media object could not be loaded because it is not a valid image type, such as JPEG, GIF, or PNG'
            + '.', GetLastErrorText(), 'Error of ImportStream');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Four_PngTxt_MF_Used()
    // CLAIM: what the four-argument ImportStream (description, MIME type, file name) does with a stream read to the end.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Obs: Text;
    begin
        Initialize();
        Row.Pic.ImportStream(OldStream(), 'old', 'text/plain');
        OldId := Row.Pic.MediaId();
        PrepareReadToEnd(InS);
        ClearLastError();
        Result := Row.Pic.ImportStream(InS, 'new', 'image/png', 'a.txt');
        Obs := 'ret=' + IdKind(Result, Row.Pic.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText() + ' | field ' + MediaState(OldId);
        Assert.AreEqual(
            'ret=null err=ImageLoadError:Argument/The media object could not be loaded because it is not a valid '
            + 'image type, such as JPEG, GIF, or PNG. | field hasvalue=1 id=old (size=14,text=old-content-12,mime=t'
            + 'ext/plain,desc=old)', Obs, 'Result, error and field after ImportStream');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Four_PngTxt_MF_Drop()
    // CLAIM: what the four-argument ImportStream (description, MIME type, file name) does with a stream read to the end.
    var
        InS: InStream;
        OldId: Guid;
    begin
        Initialize();
        Row.Pic.ImportStream(OldStream(), 'old', 'text/plain');
        OldId := Row.Pic.MediaId();
        PrepareReadToEnd(InS);
        ClearLastError();
        asserterror Row.Pic.ImportStream(InS, 'new', 'image/png', 'a.txt');

        Assert.AreEqual(
            'The media object could not be loaded because it is not a valid image type, such as JPEG, GIF, or PNG'
            + '.', GetLastErrorText(), 'Error of ImportStream');
    end;
#endif

    [Test]
    procedure Four_TxtPng_ME_Used()
    // CLAIM: what the four-argument ImportStream (description, MIME type, file name) does with a stream read to the end.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Obs: Text;
    begin
        Initialize();
        PrepareReadToEnd(InS);
        ClearLastError();
        Result := Row.Pic.ImportStream(InS, 'new', 'text/plain', 'a.png');
        Obs := 'ret=' + IdKind(Result, Row.Pic.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText() + ' | field ' + MediaState(OldId);
        Assert.AreEqual(
            'ret=field-id err=/ | field hasvalue=1 id=field-id (size=0,text=,mime=text/plain,desc=new)', Obs, 'Result, error and field after ImportStream');
    end;

    [Test]
    procedure Four_TxtPng_ME_Drop()
    // CLAIM: what the four-argument ImportStream (description, MIME type, file name) does with a stream read to the end.
    var
        InS: InStream;
        OldId: Guid;
        Obs: Text;
    begin
        Initialize();
        PrepareReadToEnd(InS);
        ClearLastError();
        Row.Pic.ImportStream(InS, 'new', 'text/plain', 'a.png');
        Obs := 'ret=dropped';
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText() + ' | field ' + MediaState(OldId);
        Assert.AreEqual(
            'ret=dropped err=/ | field hasvalue=1 id=field-id (size=0,text=,mime=text/plain,desc=new)', Obs, 'Result, error and field after ImportStream');
    end;

    [Test]
    procedure Four_TxtPng_MF_Used()
    // CLAIM: what the four-argument ImportStream (description, MIME type, file name) does with a stream read to the end.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Obs: Text;
    begin
        Initialize();
        Row.Pic.ImportStream(OldStream(), 'old', 'text/plain');
        OldId := Row.Pic.MediaId();
        PrepareReadToEnd(InS);
        ClearLastError();
        Result := Row.Pic.ImportStream(InS, 'new', 'text/plain', 'a.png');
        Obs := 'ret=' + IdKind(Result, Row.Pic.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText() + ' | field ' + MediaState(OldId);
        Assert.AreEqual(
            'ret=field-id err=/ | field hasvalue=1 id=field-id (size=0,text=,mime=text/plain,desc=new)', Obs, 'Result, error and field after ImportStream');
    end;

    [Test]
    procedure Four_TxtPng_MF_Drop()
    // CLAIM: what the four-argument ImportStream (description, MIME type, file name) does with a stream read to the end.
    var
        InS: InStream;
        OldId: Guid;
        Obs: Text;
    begin
        Initialize();
        Row.Pic.ImportStream(OldStream(), 'old', 'text/plain');
        OldId := Row.Pic.MediaId();
        PrepareReadToEnd(InS);
        ClearLastError();
        Row.Pic.ImportStream(InS, 'new', 'text/plain', 'a.png');
        Obs := 'ret=dropped';
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText() + ' | field ' + MediaState(OldId);
        Assert.AreEqual(
            'ret=dropped err=/ | field hasvalue=1 id=field-id (size=0,text=,mime=text/plain,desc=new)', Obs, 'Result, error and field after ImportStream');
    end;

    [Test]
    procedure Four_OfficePng_ME_Used()
    // CLAIM: what the four-argument ImportStream (description, MIME type, file name) does with a stream read to the end.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Obs: Text;
    begin
        Initialize();
        PrepareReadToEnd(InS);
        ClearLastError();
        Result := Row.Pic.ImportStream(InS, 'new', DocxMimeTxt, 'a.png');
        Obs := 'ret=' + IdKind(Result, Row.Pic.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText() + ' | field ' + MediaState(OldId);
        Assert.AreEqual(
            'ret=null err=MediaUnsupportedFormat/Microsoft Office document cannot be imported. File header is cor'
            + 'rupt (MIME type: application/vnd.openxmlformats-officedocument.wordprocessingml.document. | field ha'
            + 'svalue=0 id=null', Obs, 'Result, error and field after ImportStream');
    end;

    [Test]
    procedure Four_OfficePng_ME_Drop()
    // CLAIM: what the four-argument ImportStream (description, MIME type, file name) does with a stream read to the end.
    var
        InS: InStream;
        OldId: Guid;
    begin
        Initialize();
        PrepareReadToEnd(InS);
        ClearLastError();
        asserterror Row.Pic.ImportStream(InS, 'new', DocxMimeTxt, 'a.png');

        Assert.AreEqual(
            'Microsoft Office document cannot be imported. File header is corrupt (MIME type: application/vnd.ope'
            + 'nxmlformats-officedocument.wordprocessingml.document.', GetLastErrorText(), 'Error of ImportStream');
    end;

    [Test]
    procedure Four_OfficePng_MF_Used()
    // CLAIM: what the four-argument ImportStream (description, MIME type, file name) does with a stream read to the end.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Obs: Text;
    begin
        Initialize();
        Row.Pic.ImportStream(OldStream(), 'old', 'text/plain');
        OldId := Row.Pic.MediaId();
        PrepareReadToEnd(InS);
        ClearLastError();
        Result := Row.Pic.ImportStream(InS, 'new', DocxMimeTxt, 'a.png');
        Obs := 'ret=' + IdKind(Result, Row.Pic.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText() + ' | field ' + MediaState(OldId);
        Assert.AreEqual(
            'ret=null err=MediaUnsupportedFormat/Microsoft Office document cannot be imported. File header is cor'
            + 'rupt (MIME type: application/vnd.openxmlformats-officedocument.wordprocessingml.document. | field ha'
            + 'svalue=1 id=old (size=14,text=old-content-12,mime=text/plain,desc=old)', Obs, 'Result, error and field after ImportStream');
    end;

    [Test]
    procedure Four_OfficePng_MF_Drop()
    // CLAIM: what the four-argument ImportStream (description, MIME type, file name) does with a stream read to the end.
    var
        InS: InStream;
        OldId: Guid;
    begin
        Initialize();
        Row.Pic.ImportStream(OldStream(), 'old', 'text/plain');
        OldId := Row.Pic.MediaId();
        PrepareReadToEnd(InS);
        ClearLastError();
        asserterror Row.Pic.ImportStream(InS, 'new', DocxMimeTxt, 'a.png');

        Assert.AreEqual(
            'Microsoft Office document cannot be imported. File header is corrupt (MIME type: application/vnd.ope'
            + 'nxmlformats-officedocument.wordprocessingml.document.', GetLastErrorText(), 'Error of ImportStream');
    end;

#if not BC29PLUS
    [Test]
    procedure Four_PngDocx_ME_Used()
    // CLAIM: what the four-argument ImportStream (description, MIME type, file name) does with a stream read to the end.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Obs: Text;
    begin
        Initialize();
        PrepareReadToEnd(InS);
        ClearLastError();
        Result := Row.Pic.ImportStream(InS, 'new', 'image/png', 'a.docx');
        Obs := 'ret=' + IdKind(Result, Row.Pic.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText() + ' | field ' + MediaState(OldId);
        Assert.AreEqual(
            'ret=null err=ImageLoadError:Argument/The media object could not be loaded because it is not a valid '
            + 'image type, such as JPEG, GIF, or PNG. | field hasvalue=0 id=null', Obs, 'Result, error and field after ImportStream');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Four_PngDocx_ME_Drop()
    // CLAIM: what the four-argument ImportStream (description, MIME type, file name) does with a stream read to the end.
    var
        InS: InStream;
        OldId: Guid;
    begin
        Initialize();
        PrepareReadToEnd(InS);
        ClearLastError();
        asserterror Row.Pic.ImportStream(InS, 'new', 'image/png', 'a.docx');

        Assert.AreEqual(
            'The media object could not be loaded because it is not a valid image type, such as JPEG, GIF, or PNG'
            + '.', GetLastErrorText(), 'Error of ImportStream');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Four_PngDocx_MF_Used()
    // CLAIM: what the four-argument ImportStream (description, MIME type, file name) does with a stream read to the end.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Obs: Text;
    begin
        Initialize();
        Row.Pic.ImportStream(OldStream(), 'old', 'text/plain');
        OldId := Row.Pic.MediaId();
        PrepareReadToEnd(InS);
        ClearLastError();
        Result := Row.Pic.ImportStream(InS, 'new', 'image/png', 'a.docx');
        Obs := 'ret=' + IdKind(Result, Row.Pic.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText() + ' | field ' + MediaState(OldId);
        Assert.AreEqual(
            'ret=null err=ImageLoadError:Argument/The media object could not be loaded because it is not a valid '
            + 'image type, such as JPEG, GIF, or PNG. | field hasvalue=1 id=old (size=14,text=old-content-12,mime=t'
            + 'ext/plain,desc=old)', Obs, 'Result, error and field after ImportStream');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Four_PngDocx_MF_Drop()
    // CLAIM: what the four-argument ImportStream (description, MIME type, file name) does with a stream read to the end.
    var
        InS: InStream;
        OldId: Guid;
    begin
        Initialize();
        Row.Pic.ImportStream(OldStream(), 'old', 'text/plain');
        OldId := Row.Pic.MediaId();
        PrepareReadToEnd(InS);
        ClearLastError();
        asserterror Row.Pic.ImportStream(InS, 'new', 'image/png', 'a.docx');

        Assert.AreEqual(
            'The media object could not be loaded because it is not a valid image type, such as JPEG, GIF, or PNG'
            + '.', GetLastErrorText(), 'Error of ImportStream');
    end;
#endif

    local procedure Initialize()
    begin
        Row.Reset();
        Row.DeleteAll();
        Clear(Row);
        Clear(Src);
        Clear(Cut);
        Clear(Old);
        Row.Id := 1;
        Row.Insert();
    end;

    local procedure OldStream() Result: InStream
    var
        Out: OutStream;
    begin
        Old.Source.CreateOutStream(Out);
        Out.WriteText('old-content-12');
        Old.Source.CreateInStream(Result);
    end;

    local procedure IdKind(Id: Guid; Current: Guid; OldId: Guid): Text
    begin
        if IsNullGuid(Id) then
            exit('null');
        if Id = OldId then
            exit('old');
        if Id = Current then
            exit('field-id');
        exit('other-id');
    end;

    local procedure MediaState(OldId: Guid): Text
    begin
        exit('hasvalue=' + Format(Row.Pic.HasValue(), 0, 2) + ' id=' + IdKind(Row.Pic.MediaId(), Row.Pic.MediaId(), OldId) + Content(Row.Pic.MediaId()));
    end;

    local procedure Content(Id: Guid): Text
    var
        TenantMedia: Record "Tenant Media";
        InS: InStream;
        Part: Text;
    begin
        if IsNullGuid(Id) then
            exit('');
        if not TenantMedia.Get(Id) then
            exit(' (no Tenant Media row)');
        TenantMedia.CalcFields(Content);
        TenantMedia.Content.CreateInStream(InS);
        if TenantMedia.Content.HasValue() then
            InS.ReadText(Part);
        exit(' (size=' + Format(TenantMedia.Content.Length()) + ',text=' + Part + ',mime=' + TenantMedia."Mime Type" + ',desc=' + TenantMedia.Description + ')');
    end;

    local procedure PrepareUnread(var InS: InStream)
    var
        Out: OutStream;
    begin
        Src.Source.CreateOutStream(Out);
        Out.WriteText('0123456789');
        Src.Source.CreateInStream(InS);
    end;

    local procedure PrepareReadToEnd(var InS: InStream)
    var
        Part: Text;
    begin
        PrepareUnread(InS);
        InS.ReadText(Part);
    end;
}
