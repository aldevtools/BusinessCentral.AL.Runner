// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/
//   dev-itpro/developer/methods-auto/media/media-importstream-method
// Scope: in-scope (Cloud-compatible)
// Fixtures used: Assert (60021)
// BC versions: 27.5+
//
// Media.ImportStream and MediaSet.ImportStream of a source with nothing left to read (AL Runner pull request 10779).
// Empty: a Blob that was never written. ReadToEnd: ten bytes, all read. AtCutEnd: four of ten bytes read, then a whole
// CopyStream of four bytes into the same Blob, so the stream stands at the new end. Unread and PartlyRead are controls.
// The Mime_ tests name a MIME type: picture types, application/pdf, application/octet-stream, three Word types and ''.
table 97700 "REC MediaEos Row"
{
    DataClassification = CustomerContent;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Pic; Media) { }
        field(3; Pics; MediaSet) { }
        field(4; Source; Blob) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

codeunit 97760 "REC MediaEos Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Row: Record "REC MediaEos Row";
        Src: Record "REC MediaEos Row";
        Cut: Record "REC MediaEos Row";
        Old: Record "REC MediaEos Row";
        Assert: Codeunit Assert;

    [Test]
    procedure Empty_Media_EmptyField_Used_TwoArgs()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        PrepareEmpty(InS);
        Before := StreamState(InS);
        ClearLastError();
        Result := Row.Pic.ImportStream(InS, 'new');
        Obs := 'ret=' + IdKind(Result, Row.Pic.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=null err=EmptyMediaStream/Media object cannot be imported because the InStream object is em'
            + 'pty. | field hasvalue=0 id=null | stream before pos=1,len=0,eos=1 after pos=1,len=0,eos=1 rest='
            + '0:', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure Empty_Media_EmptyField_Used_Mime()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        PrepareEmpty(InS);
        Before := StreamState(InS);
        ClearLastError();
        Result := Row.Pic.ImportStream(InS, 'new', 'text/plain');
        Obs := 'ret=' + IdKind(Result, Row.Pic.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=null err=EmptyMediaStream/Media object cannot be imported because the InStream object is em'
            + 'pty. | field hasvalue=0 id=null | stream before pos=1,len=0,eos=1 after pos=1,len=0,eos=1 rest='
            + '0:', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure Empty_Media_EmptyField_Dropped_TwoArgs()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        PrepareEmpty(InS);
        Before := StreamState(InS);
        ClearLastError();
        Commit();
        asserterror Row.Pic.ImportStream(InS, 'new');
        Obs := 'ret=dropped';
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=dropped err=EmptyMediaStream/Media object cannot be imported because the InStream object is'
            + ' empty. | field hasvalue=0 id=null | stream before pos=1,len=0,eos=1 after pos=1,len=0,eos=1 re'
            + 'st=0:', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure Empty_Media_EmptyField_Dropped_Mime()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        PrepareEmpty(InS);
        Before := StreamState(InS);
        ClearLastError();
        Commit();
        asserterror Row.Pic.ImportStream(InS, 'new', 'text/plain');
        Obs := 'ret=dropped';
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=dropped err=EmptyMediaStream/Media object cannot be imported because the InStream object is'
            + ' empty. | field hasvalue=0 id=null | stream before pos=1,len=0,eos=1 after pos=1,len=0,eos=1 re'
            + 'st=0:', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure Empty_Media_FilledField_Used_TwoArgs()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        Row.Pic.ImportStream(OldStream(), 'old', 'text/plain');
        OldId := Row.Pic.MediaId();
        PrepareEmpty(InS);
        Before := StreamState(InS);
        ClearLastError();
        Result := Row.Pic.ImportStream(InS, 'new');
        Obs := 'ret=' + IdKind(Result, Row.Pic.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=null err=EmptyMediaStream/Media object cannot be imported because the InStream object is em'
            + 'pty. | field hasvalue=1 id=old (size=14,text=old-content-12,mime=text/plain,desc=old) | stream '
            + 'before pos=1,len=0,eos=1 after pos=1,len=0,eos=1 rest=0:', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure Empty_Media_FilledField_Used_Mime()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        Row.Pic.ImportStream(OldStream(), 'old', 'text/plain');
        OldId := Row.Pic.MediaId();
        PrepareEmpty(InS);
        Before := StreamState(InS);
        ClearLastError();
        Result := Row.Pic.ImportStream(InS, 'new', 'text/plain');
        Obs := 'ret=' + IdKind(Result, Row.Pic.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=null err=EmptyMediaStream/Media object cannot be imported because the InStream object is em'
            + 'pty. | field hasvalue=1 id=old (size=14,text=old-content-12,mime=text/plain,desc=old) | stream '
            + 'before pos=1,len=0,eos=1 after pos=1,len=0,eos=1 rest=0:', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure Empty_Media_FilledField_Dropped_TwoArgs()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        Row.Pic.ImportStream(OldStream(), 'old', 'text/plain');
        OldId := Row.Pic.MediaId();
        PrepareEmpty(InS);
        Before := StreamState(InS);
        ClearLastError();
        Commit();
        asserterror Row.Pic.ImportStream(InS, 'new');
        Obs := 'ret=dropped';
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=dropped err=EmptyMediaStream/Media object cannot be imported because the InStream object is'
            + ' empty. | field hasvalue=1 id=old (size=14,text=old-content-12,mime=text/plain,desc=old) | stre'
            + 'am before pos=1,len=0,eos=1 after pos=1,len=0,eos=1 rest=0:', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure Empty_Media_FilledField_Dropped_Mime()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        Row.Pic.ImportStream(OldStream(), 'old', 'text/plain');
        OldId := Row.Pic.MediaId();
        PrepareEmpty(InS);
        Before := StreamState(InS);
        ClearLastError();
        Commit();
        asserterror Row.Pic.ImportStream(InS, 'new', 'text/plain');
        Obs := 'ret=dropped';
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=dropped err=EmptyMediaStream/Media object cannot be imported because the InStream object is'
            + ' empty. | field hasvalue=1 id=old (size=14,text=old-content-12,mime=text/plain,desc=old) | stre'
            + 'am before pos=1,len=0,eos=1 after pos=1,len=0,eos=1 rest=0:', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure Empty_MediaSet_EmptyField_Used_TwoArgs()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        PrepareEmpty(InS);
        Before := StreamState(InS);
        ClearLastError();
        Result := Row.Pics.ImportStream(InS, 'new');
        Obs := 'ret=' + IdKind(Result, Row.Pics.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaSetState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=null err=EmptyMediaStream/Media object cannot be imported because the InStream object is em'
            + 'pty. | field count=0 id=null | stream before pos=1,len=0,eos=1 after pos=1,len=0,eos=1 rest=0:', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure Empty_MediaSet_EmptyField_Used_Mime()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        PrepareEmpty(InS);
        Before := StreamState(InS);
        ClearLastError();
        Result := Row.Pics.ImportStream(InS, 'new', 'text/plain');
        Obs := 'ret=' + IdKind(Result, Row.Pics.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaSetState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=null err=EmptyMediaStream/Media object cannot be imported because the InStream object is em'
            + 'pty. | field count=0 id=null | stream before pos=1,len=0,eos=1 after pos=1,len=0,eos=1 rest=0:', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure Empty_MediaSet_EmptyField_Dropped_TwoArgs()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        PrepareEmpty(InS);
        Before := StreamState(InS);
        ClearLastError();
        Commit();
        asserterror Row.Pics.ImportStream(InS, 'new');
        Obs := 'ret=dropped';
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaSetState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=dropped err=EmptyMediaStream/Media object cannot be imported because the InStream object is'
            + ' empty. | field count=0 id=null | stream before pos=1,len=0,eos=1 after pos=1,len=0,eos=1 rest='
            + '0:', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure Empty_MediaSet_EmptyField_Dropped_Mime()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        PrepareEmpty(InS);
        Before := StreamState(InS);
        ClearLastError();
        Commit();
        asserterror Row.Pics.ImportStream(InS, 'new', 'text/plain');
        Obs := 'ret=dropped';
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaSetState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=dropped err=EmptyMediaStream/Media object cannot be imported because the InStream object is'
            + ' empty. | field count=0 id=null | stream before pos=1,len=0,eos=1 after pos=1,len=0,eos=1 rest='
            + '0:', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure Empty_MediaSet_FilledField_Used_TwoArgs()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        Row.Pics.ImportStream(OldStream(), 'old', 'text/plain');
        OldId := Row.Pics.MediaId();
        PrepareEmpty(InS);
        Before := StreamState(InS);
        ClearLastError();
        Result := Row.Pics.ImportStream(InS, 'new');
        Obs := 'ret=' + IdKind(Result, Row.Pics.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaSetState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=null err=EmptyMediaStream/Media object cannot be imported because the InStream object is em'
            + 'pty. | field count=1 id=old member1 (size=14,text=old-content-12,mime=text/plain,desc=old) | st'
            + 'ream before pos=1,len=0,eos=1 after pos=1,len=0,eos=1 rest=0:', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure Empty_MediaSet_FilledField_Used_Mime()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        Row.Pics.ImportStream(OldStream(), 'old', 'text/plain');
        OldId := Row.Pics.MediaId();
        PrepareEmpty(InS);
        Before := StreamState(InS);
        ClearLastError();
        Result := Row.Pics.ImportStream(InS, 'new', 'text/plain');
        Obs := 'ret=' + IdKind(Result, Row.Pics.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaSetState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=null err=EmptyMediaStream/Media object cannot be imported because the InStream object is em'
            + 'pty. | field count=1 id=old member1 (size=14,text=old-content-12,mime=text/plain,desc=old) | st'
            + 'ream before pos=1,len=0,eos=1 after pos=1,len=0,eos=1 rest=0:', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure Empty_MediaSet_FilledField_Dropped_TwoArgs()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        Row.Pics.ImportStream(OldStream(), 'old', 'text/plain');
        OldId := Row.Pics.MediaId();
        PrepareEmpty(InS);
        Before := StreamState(InS);
        ClearLastError();
        Commit();
        asserterror Row.Pics.ImportStream(InS, 'new');
        Obs := 'ret=dropped';
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaSetState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=dropped err=EmptyMediaStream/Media object cannot be imported because the InStream object is'
            + ' empty. | field count=1 id=old member1 (size=14,text=old-content-12,mime=text/plain,desc=old) |'
            + ' stream before pos=1,len=0,eos=1 after pos=1,len=0,eos=1 rest=0:', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure Empty_MediaSet_FilledField_Dropped_Mime()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        Row.Pics.ImportStream(OldStream(), 'old', 'text/plain');
        OldId := Row.Pics.MediaId();
        PrepareEmpty(InS);
        Before := StreamState(InS);
        ClearLastError();
        Commit();
        asserterror Row.Pics.ImportStream(InS, 'new', 'text/plain');
        Obs := 'ret=dropped';
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaSetState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=dropped err=EmptyMediaStream/Media object cannot be imported because the InStream object is'
            + ' empty. | field count=1 id=old member1 (size=14,text=old-content-12,mime=text/plain,desc=old) |'
            + ' stream before pos=1,len=0,eos=1 after pos=1,len=0,eos=1 rest=0:', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure ReadToEnd_Media_EmptyField_Used_TwoArgs()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        PrepareReadToEnd(InS);
        Before := StreamState(InS);
        ClearLastError();
        Result := Row.Pic.ImportStream(InS, 'new');
        Obs := 'ret=' + IdKind(Result, Row.Pic.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=field-id err=ImageLoadError:Argument/The media object could not be loaded because it is not'
            + ' a valid image type, such as JPEG, GIF, or PNG. | field hasvalue=1 id=field-id (size=0,text=,mi'
            + 'me=application/octet-stream,desc=new) | stream before pos=11,len=10,eos=1 after pos=11,len=10,e'
            + 'os=1 rest=0:', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure ReadToEnd_Media_EmptyField_Used_Mime()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        PrepareReadToEnd(InS);
        Before := StreamState(InS);
        ClearLastError();
        Result := Row.Pic.ImportStream(InS, 'new', 'text/plain');
        Obs := 'ret=' + IdKind(Result, Row.Pic.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=field-id err=/ | field hasvalue=1 id=field-id (size=0,text=,mime=text/plain,desc=new) | str'
            + 'eam before pos=11,len=10,eos=1 after pos=11,len=10,eos=1 rest=0:', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure ReadToEnd_Media_EmptyField_Dropped_TwoArgs()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        PrepareReadToEnd(InS);
        Before := StreamState(InS);
        ClearLastError();
        Row.Pic.ImportStream(InS, 'new');
        Obs := 'ret=dropped';
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=dropped err=ImageLoadError:Argument/The media object could not be loaded because it is not '
            + 'a valid image type, such as JPEG, GIF, or PNG. | field hasvalue=1 id=field-id (size=0,text=,mim'
            + 'e=application/octet-stream,desc=new) | stream before pos=11,len=10,eos=1 after pos=11,len=10,eo'
            + 's=1 rest=0:', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure ReadToEnd_Media_EmptyField_Dropped_Mime()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        PrepareReadToEnd(InS);
        Before := StreamState(InS);
        ClearLastError();
        Row.Pic.ImportStream(InS, 'new', 'text/plain');
        Obs := 'ret=dropped';
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=dropped err=/ | field hasvalue=1 id=field-id (size=0,text=,mime=text/plain,desc=new) | stre'
            + 'am before pos=11,len=10,eos=1 after pos=11,len=10,eos=1 rest=0:', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure ReadToEnd_Media_FilledField_Used_TwoArgs()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        Row.Pic.ImportStream(OldStream(), 'old', 'text/plain');
        OldId := Row.Pic.MediaId();
        PrepareReadToEnd(InS);
        Before := StreamState(InS);
        ClearLastError();
        Result := Row.Pic.ImportStream(InS, 'new');
        Obs := 'ret=' + IdKind(Result, Row.Pic.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=field-id err=ImageLoadError:Argument/The media object could not be loaded because it is not'
            + ' a valid image type, such as JPEG, GIF, or PNG. | field hasvalue=1 id=field-id (size=0,text=,mi'
            + 'me=application/octet-stream,desc=new) | stream before pos=11,len=10,eos=1 after pos=11,len=10,e'
            + 'os=1 rest=0:', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure ReadToEnd_Media_FilledField_Used_Mime()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        Row.Pic.ImportStream(OldStream(), 'old', 'text/plain');
        OldId := Row.Pic.MediaId();
        PrepareReadToEnd(InS);
        Before := StreamState(InS);
        ClearLastError();
        Result := Row.Pic.ImportStream(InS, 'new', 'text/plain');
        Obs := 'ret=' + IdKind(Result, Row.Pic.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=field-id err=/ | field hasvalue=1 id=field-id (size=0,text=,mime=text/plain,desc=new) | str'
            + 'eam before pos=11,len=10,eos=1 after pos=11,len=10,eos=1 rest=0:', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure ReadToEnd_Media_FilledField_Dropped_TwoArgs()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        Row.Pic.ImportStream(OldStream(), 'old', 'text/plain');
        OldId := Row.Pic.MediaId();
        PrepareReadToEnd(InS);
        Before := StreamState(InS);
        ClearLastError();
        Row.Pic.ImportStream(InS, 'new');
        Obs := 'ret=dropped';
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=dropped err=ImageLoadError:Argument/The media object could not be loaded because it is not '
            + 'a valid image type, such as JPEG, GIF, or PNG. | field hasvalue=1 id=field-id (size=0,text=,mim'
            + 'e=application/octet-stream,desc=new) | stream before pos=11,len=10,eos=1 after pos=11,len=10,eo'
            + 's=1 rest=0:', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure ReadToEnd_Media_FilledField_Dropped_Mime()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        Row.Pic.ImportStream(OldStream(), 'old', 'text/plain');
        OldId := Row.Pic.MediaId();
        PrepareReadToEnd(InS);
        Before := StreamState(InS);
        ClearLastError();
        Row.Pic.ImportStream(InS, 'new', 'text/plain');
        Obs := 'ret=dropped';
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=dropped err=/ | field hasvalue=1 id=field-id (size=0,text=,mime=text/plain,desc=new) | stre'
            + 'am before pos=11,len=10,eos=1 after pos=11,len=10,eos=1 rest=0:', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure ReadToEnd_MediaSet_EmptyField_Used_TwoArgs()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        PrepareReadToEnd(InS);
        Before := StreamState(InS);
        ClearLastError();
        Result := Row.Pics.ImportStream(InS, 'new');
        Obs := 'ret=' + IdKind(Result, Row.Pics.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaSetState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=field-id err=ImageLoadError:Argument/The media object could not be loaded because it is not'
            + ' a valid image type, such as JPEG, GIF, or PNG. | field count=1 id=field-id member1 (size=0,tex'
            + 't=,mime=application/octet-stream,desc=new) | stream before pos=11,len=10,eos=1 after pos=11,len'
            + '=10,eos=1 rest=0:', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure ReadToEnd_MediaSet_EmptyField_Used_Mime()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        PrepareReadToEnd(InS);
        Before := StreamState(InS);
        ClearLastError();
        Result := Row.Pics.ImportStream(InS, 'new', 'text/plain');
        Obs := 'ret=' + IdKind(Result, Row.Pics.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaSetState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=field-id err=/ | field count=1 id=field-id member1 (size=0,text=,mime=text/plain,desc=new) '
            + '| stream before pos=11,len=10,eos=1 after pos=11,len=10,eos=1 rest=0:', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure ReadToEnd_MediaSet_EmptyField_Dropped_TwoArgs()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        PrepareReadToEnd(InS);
        Before := StreamState(InS);
        ClearLastError();
        Row.Pics.ImportStream(InS, 'new');
        Obs := 'ret=dropped';
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaSetState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=dropped err=ImageLoadError:Argument/The media object could not be loaded because it is not '
            + 'a valid image type, such as JPEG, GIF, or PNG. | field count=1 id=field-id member1 (size=0,text'
            + '=,mime=application/octet-stream,desc=new) | stream before pos=11,len=10,eos=1 after pos=11,len='
            + '10,eos=1 rest=0:', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure ReadToEnd_MediaSet_EmptyField_Dropped_Mime()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        PrepareReadToEnd(InS);
        Before := StreamState(InS);
        ClearLastError();
        Row.Pics.ImportStream(InS, 'new', 'text/plain');
        Obs := 'ret=dropped';
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaSetState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=dropped err=/ | field count=1 id=field-id member1 (size=0,text=,mime=text/plain,desc=new) |'
            + ' stream before pos=11,len=10,eos=1 after pos=11,len=10,eos=1 rest=0:', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure ReadToEnd_MediaSet_FilledField_Used_TwoArgs()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        Row.Pics.ImportStream(OldStream(), 'old', 'text/plain');
        OldId := Row.Pics.MediaId();
        PrepareReadToEnd(InS);
        Before := StreamState(InS);
        ClearLastError();
        Result := Row.Pics.ImportStream(InS, 'new');
        Obs := 'ret=' + IdKind(Result, Row.Pics.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaSetState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=old err=ImageLoadError:Argument/The media object could not be loaded because it is not a va'
            + 'lid image type, such as JPEG, GIF, or PNG. | field count=2 id=old member1 (size=14,text=old-con'
            + 'tent-12,mime=text/plain,desc=old) member2 (size=0,text=,mime=application/octet-stream,desc=new)'
            + ' | stream before pos=11,len=10,eos=1 after pos=11,len=10,eos=1 rest=0:', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure ReadToEnd_MediaSet_FilledField_Used_Mime()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        Row.Pics.ImportStream(OldStream(), 'old', 'text/plain');
        OldId := Row.Pics.MediaId();
        PrepareReadToEnd(InS);
        Before := StreamState(InS);
        ClearLastError();
        Result := Row.Pics.ImportStream(InS, 'new', 'text/plain');
        Obs := 'ret=' + IdKind(Result, Row.Pics.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaSetState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=old err=/ | field count=2 id=old member1 (size=14,text=old-content-12,mime=text/plain,desc='
            + 'old) member2 (size=0,text=,mime=text/plain,desc=new) | stream before pos=11,len=10,eos=1 after '
            + 'pos=11,len=10,eos=1 rest=0:', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure ReadToEnd_MediaSet_FilledField_Dropped_TwoArgs()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        Row.Pics.ImportStream(OldStream(), 'old', 'text/plain');
        OldId := Row.Pics.MediaId();
        PrepareReadToEnd(InS);
        Before := StreamState(InS);
        ClearLastError();
        Row.Pics.ImportStream(InS, 'new');
        Obs := 'ret=dropped';
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaSetState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=dropped err=ImageLoadError:Argument/The media object could not be loaded because it is not '
            + 'a valid image type, such as JPEG, GIF, or PNG. | field count=2 id=old member1 (size=14,text=old'
            + '-content-12,mime=text/plain,desc=old) member2 (size=0,text=,mime=application/octet-stream,desc='
            + 'new) | stream before pos=11,len=10,eos=1 after pos=11,len=10,eos=1 rest=0:', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure ReadToEnd_MediaSet_FilledField_Dropped_Mime()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        Row.Pics.ImportStream(OldStream(), 'old', 'text/plain');
        OldId := Row.Pics.MediaId();
        PrepareReadToEnd(InS);
        Before := StreamState(InS);
        ClearLastError();
        Row.Pics.ImportStream(InS, 'new', 'text/plain');
        Obs := 'ret=dropped';
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaSetState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=dropped err=/ | field count=2 id=old member1 (size=14,text=old-content-12,mime=text/plain,d'
            + 'esc=old) member2 (size=0,text=,mime=text/plain,desc=new) | stream before pos=11,len=10,eos=1 af'
            + 'ter pos=11,len=10,eos=1 rest=0:', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure AtCutEnd_Media_EmptyField_Used_TwoArgs()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        PrepareAtCutEnd(InS);
        Before := StreamState(InS);
        ClearLastError();
        Result := Row.Pic.ImportStream(InS, 'new');
        Obs := 'ret=' + IdKind(Result, Row.Pic.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=field-id err=ImageLoadError:Argument/The media object could not be loaded because it is not'
            + ' a valid image type, such as JPEG, GIF, or PNG. | field hasvalue=1 id=field-id (size=0,text=,mi'
            + 'me=application/octet-stream,desc=new) | stream before pos=5,len=4,eos=1 after pos=5,len=4,eos=1'
            + ' rest=0:', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure AtCutEnd_Media_EmptyField_Used_Mime()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        PrepareAtCutEnd(InS);
        Before := StreamState(InS);
        ClearLastError();
        Result := Row.Pic.ImportStream(InS, 'new', 'text/plain');
        Obs := 'ret=' + IdKind(Result, Row.Pic.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=field-id err=/ | field hasvalue=1 id=field-id (size=0,text=,mime=text/plain,desc=new) | str'
            + 'eam before pos=5,len=4,eos=1 after pos=5,len=4,eos=1 rest=0:', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure AtCutEnd_Media_EmptyField_Dropped_TwoArgs()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        PrepareAtCutEnd(InS);
        Before := StreamState(InS);
        ClearLastError();
        Row.Pic.ImportStream(InS, 'new');
        Obs := 'ret=dropped';
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=dropped err=ImageLoadError:Argument/The media object could not be loaded because it is not '
            + 'a valid image type, such as JPEG, GIF, or PNG. | field hasvalue=1 id=field-id (size=0,text=,mim'
            + 'e=application/octet-stream,desc=new) | stream before pos=5,len=4,eos=1 after pos=5,len=4,eos=1 '
            + 'rest=0:', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure AtCutEnd_Media_EmptyField_Dropped_Mime()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        PrepareAtCutEnd(InS);
        Before := StreamState(InS);
        ClearLastError();
        Row.Pic.ImportStream(InS, 'new', 'text/plain');
        Obs := 'ret=dropped';
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=dropped err=/ | field hasvalue=1 id=field-id (size=0,text=,mime=text/plain,desc=new) | stre'
            + 'am before pos=5,len=4,eos=1 after pos=5,len=4,eos=1 rest=0:', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure AtCutEnd_Media_FilledField_Used_TwoArgs()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        Row.Pic.ImportStream(OldStream(), 'old', 'text/plain');
        OldId := Row.Pic.MediaId();
        PrepareAtCutEnd(InS);
        Before := StreamState(InS);
        ClearLastError();
        Result := Row.Pic.ImportStream(InS, 'new');
        Obs := 'ret=' + IdKind(Result, Row.Pic.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=field-id err=ImageLoadError:Argument/The media object could not be loaded because it is not'
            + ' a valid image type, such as JPEG, GIF, or PNG. | field hasvalue=1 id=field-id (size=0,text=,mi'
            + 'me=application/octet-stream,desc=new) | stream before pos=5,len=4,eos=1 after pos=5,len=4,eos=1'
            + ' rest=0:', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure AtCutEnd_Media_FilledField_Used_Mime()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        Row.Pic.ImportStream(OldStream(), 'old', 'text/plain');
        OldId := Row.Pic.MediaId();
        PrepareAtCutEnd(InS);
        Before := StreamState(InS);
        ClearLastError();
        Result := Row.Pic.ImportStream(InS, 'new', 'text/plain');
        Obs := 'ret=' + IdKind(Result, Row.Pic.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=field-id err=/ | field hasvalue=1 id=field-id (size=0,text=,mime=text/plain,desc=new) | str'
            + 'eam before pos=5,len=4,eos=1 after pos=5,len=4,eos=1 rest=0:', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure AtCutEnd_Media_FilledField_Dropped_TwoArgs()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        Row.Pic.ImportStream(OldStream(), 'old', 'text/plain');
        OldId := Row.Pic.MediaId();
        PrepareAtCutEnd(InS);
        Before := StreamState(InS);
        ClearLastError();
        Row.Pic.ImportStream(InS, 'new');
        Obs := 'ret=dropped';
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=dropped err=ImageLoadError:Argument/The media object could not be loaded because it is not '
            + 'a valid image type, such as JPEG, GIF, or PNG. | field hasvalue=1 id=field-id (size=0,text=,mim'
            + 'e=application/octet-stream,desc=new) | stream before pos=5,len=4,eos=1 after pos=5,len=4,eos=1 '
            + 'rest=0:', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure AtCutEnd_Media_FilledField_Dropped_Mime()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        Row.Pic.ImportStream(OldStream(), 'old', 'text/plain');
        OldId := Row.Pic.MediaId();
        PrepareAtCutEnd(InS);
        Before := StreamState(InS);
        ClearLastError();
        Row.Pic.ImportStream(InS, 'new', 'text/plain');
        Obs := 'ret=dropped';
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=dropped err=/ | field hasvalue=1 id=field-id (size=0,text=,mime=text/plain,desc=new) | stre'
            + 'am before pos=5,len=4,eos=1 after pos=5,len=4,eos=1 rest=0:', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure AtCutEnd_MediaSet_EmptyField_Used_TwoArgs()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        PrepareAtCutEnd(InS);
        Before := StreamState(InS);
        ClearLastError();
        Result := Row.Pics.ImportStream(InS, 'new');
        Obs := 'ret=' + IdKind(Result, Row.Pics.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaSetState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=field-id err=ImageLoadError:Argument/The media object could not be loaded because it is not'
            + ' a valid image type, such as JPEG, GIF, or PNG. | field count=1 id=field-id member1 (size=0,tex'
            + 't=,mime=application/octet-stream,desc=new) | stream before pos=5,len=4,eos=1 after pos=5,len=4,'
            + 'eos=1 rest=0:', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure AtCutEnd_MediaSet_EmptyField_Used_Mime()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        PrepareAtCutEnd(InS);
        Before := StreamState(InS);
        ClearLastError();
        Result := Row.Pics.ImportStream(InS, 'new', 'text/plain');
        Obs := 'ret=' + IdKind(Result, Row.Pics.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaSetState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=field-id err=/ | field count=1 id=field-id member1 (size=0,text=,mime=text/plain,desc=new) '
            + '| stream before pos=5,len=4,eos=1 after pos=5,len=4,eos=1 rest=0:', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure AtCutEnd_MediaSet_EmptyField_Dropped_TwoArgs()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        PrepareAtCutEnd(InS);
        Before := StreamState(InS);
        ClearLastError();
        Row.Pics.ImportStream(InS, 'new');
        Obs := 'ret=dropped';
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaSetState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=dropped err=ImageLoadError:Argument/The media object could not be loaded because it is not '
            + 'a valid image type, such as JPEG, GIF, or PNG. | field count=1 id=field-id member1 (size=0,text'
            + '=,mime=application/octet-stream,desc=new) | stream before pos=5,len=4,eos=1 after pos=5,len=4,e'
            + 'os=1 rest=0:', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure AtCutEnd_MediaSet_EmptyField_Dropped_Mime()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        PrepareAtCutEnd(InS);
        Before := StreamState(InS);
        ClearLastError();
        Row.Pics.ImportStream(InS, 'new', 'text/plain');
        Obs := 'ret=dropped';
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaSetState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=dropped err=/ | field count=1 id=field-id member1 (size=0,text=,mime=text/plain,desc=new) |'
            + ' stream before pos=5,len=4,eos=1 after pos=5,len=4,eos=1 rest=0:', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure AtCutEnd_MediaSet_FilledField_Used_TwoArgs()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        Row.Pics.ImportStream(OldStream(), 'old', 'text/plain');
        OldId := Row.Pics.MediaId();
        PrepareAtCutEnd(InS);
        Before := StreamState(InS);
        ClearLastError();
        Result := Row.Pics.ImportStream(InS, 'new');
        Obs := 'ret=' + IdKind(Result, Row.Pics.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaSetState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=old err=ImageLoadError:Argument/The media object could not be loaded because it is not a va'
            + 'lid image type, such as JPEG, GIF, or PNG. | field count=2 id=old member1 (size=14,text=old-con'
            + 'tent-12,mime=text/plain,desc=old) member2 (size=0,text=,mime=application/octet-stream,desc=new)'
            + ' | stream before pos=5,len=4,eos=1 after pos=5,len=4,eos=1 rest=0:', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure AtCutEnd_MediaSet_FilledField_Used_Mime()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        Row.Pics.ImportStream(OldStream(), 'old', 'text/plain');
        OldId := Row.Pics.MediaId();
        PrepareAtCutEnd(InS);
        Before := StreamState(InS);
        ClearLastError();
        Result := Row.Pics.ImportStream(InS, 'new', 'text/plain');
        Obs := 'ret=' + IdKind(Result, Row.Pics.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaSetState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=old err=/ | field count=2 id=old member1 (size=14,text=old-content-12,mime=text/plain,desc='
            + 'old) member2 (size=0,text=,mime=text/plain,desc=new) | stream before pos=5,len=4,eos=1 after po'
            + 's=5,len=4,eos=1 rest=0:', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure AtCutEnd_MediaSet_FilledField_Dropped_TwoArgs()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        Row.Pics.ImportStream(OldStream(), 'old', 'text/plain');
        OldId := Row.Pics.MediaId();
        PrepareAtCutEnd(InS);
        Before := StreamState(InS);
        ClearLastError();
        Row.Pics.ImportStream(InS, 'new');
        Obs := 'ret=dropped';
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaSetState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=dropped err=ImageLoadError:Argument/The media object could not be loaded because it is not '
            + 'a valid image type, such as JPEG, GIF, or PNG. | field count=2 id=old member1 (size=14,text=old'
            + '-content-12,mime=text/plain,desc=old) member2 (size=0,text=,mime=application/octet-stream,desc='
            + 'new) | stream before pos=5,len=4,eos=1 after pos=5,len=4,eos=1 rest=0:', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure AtCutEnd_MediaSet_FilledField_Dropped_Mime()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        Row.Pics.ImportStream(OldStream(), 'old', 'text/plain');
        OldId := Row.Pics.MediaId();
        PrepareAtCutEnd(InS);
        Before := StreamState(InS);
        ClearLastError();
        Row.Pics.ImportStream(InS, 'new', 'text/plain');
        Obs := 'ret=dropped';
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaSetState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=dropped err=/ | field count=2 id=old member1 (size=14,text=old-content-12,mime=text/plain,d'
            + 'esc=old) member2 (size=0,text=,mime=text/plain,desc=new) | stream before pos=5,len=4,eos=1 afte'
            + 'r pos=5,len=4,eos=1 rest=0:', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure Unread_Media_EmptyField_Used_TwoArgs()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        PrepareUnread(InS);
        Before := StreamState(InS);
        ClearLastError();
        Result := Row.Pic.ImportStream(InS, 'new');
        Obs := 'ret=' + IdKind(Result, Row.Pic.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=field-id err=ImageLoadError:Argument/The media object could not be loaded because it is not'
            + ' a valid image type, such as JPEG, GIF, or PNG. | field hasvalue=1 id=field-id (size=10,text=01'
            + '23456789,mime=application/octet-stream,desc=new) | stream before pos=1,len=10,eos=0 after pos=1'
            + ',len=10,eos=0 rest=10:0123456789', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure Unread_Media_EmptyField_Used_Mime()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        PrepareUnread(InS);
        Before := StreamState(InS);
        ClearLastError();
        Result := Row.Pic.ImportStream(InS, 'new', 'text/plain');
        Obs := 'ret=' + IdKind(Result, Row.Pic.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=field-id err=/ | field hasvalue=1 id=field-id (size=10,text=0123456789,mime=text/plain,desc'
            + '=new) | stream before pos=1,len=10,eos=0 after pos=1,len=10,eos=0 rest=10:0123456789', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure Unread_Media_EmptyField_Dropped_TwoArgs()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        PrepareUnread(InS);
        Before := StreamState(InS);
        ClearLastError();
        Row.Pic.ImportStream(InS, 'new');
        Obs := 'ret=dropped';
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=dropped err=ImageLoadError:Argument/The media object could not be loaded because it is not '
            + 'a valid image type, such as JPEG, GIF, or PNG. | field hasvalue=1 id=field-id (size=10,text=012'
            + '3456789,mime=application/octet-stream,desc=new) | stream before pos=1,len=10,eos=0 after pos=1,'
            + 'len=10,eos=0 rest=10:0123456789', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure Unread_Media_EmptyField_Dropped_Mime()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        PrepareUnread(InS);
        Before := StreamState(InS);
        ClearLastError();
        Row.Pic.ImportStream(InS, 'new', 'text/plain');
        Obs := 'ret=dropped';
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=dropped err=/ | field hasvalue=1 id=field-id (size=10,text=0123456789,mime=text/plain,desc='
            + 'new) | stream before pos=1,len=10,eos=0 after pos=1,len=10,eos=0 rest=10:0123456789', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure Unread_Media_FilledField_Used_TwoArgs()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        Row.Pic.ImportStream(OldStream(), 'old', 'text/plain');
        OldId := Row.Pic.MediaId();
        PrepareUnread(InS);
        Before := StreamState(InS);
        ClearLastError();
        Result := Row.Pic.ImportStream(InS, 'new');
        Obs := 'ret=' + IdKind(Result, Row.Pic.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=field-id err=ImageLoadError:Argument/The media object could not be loaded because it is not'
            + ' a valid image type, such as JPEG, GIF, or PNG. | field hasvalue=1 id=field-id (size=10,text=01'
            + '23456789,mime=application/octet-stream,desc=new) | stream before pos=1,len=10,eos=0 after pos=1'
            + ',len=10,eos=0 rest=10:0123456789', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure Unread_Media_FilledField_Used_Mime()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        Row.Pic.ImportStream(OldStream(), 'old', 'text/plain');
        OldId := Row.Pic.MediaId();
        PrepareUnread(InS);
        Before := StreamState(InS);
        ClearLastError();
        Result := Row.Pic.ImportStream(InS, 'new', 'text/plain');
        Obs := 'ret=' + IdKind(Result, Row.Pic.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=field-id err=/ | field hasvalue=1 id=field-id (size=10,text=0123456789,mime=text/plain,desc'
            + '=new) | stream before pos=1,len=10,eos=0 after pos=1,len=10,eos=0 rest=10:0123456789', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure Unread_Media_FilledField_Dropped_TwoArgs()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        Row.Pic.ImportStream(OldStream(), 'old', 'text/plain');
        OldId := Row.Pic.MediaId();
        PrepareUnread(InS);
        Before := StreamState(InS);
        ClearLastError();
        Row.Pic.ImportStream(InS, 'new');
        Obs := 'ret=dropped';
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=dropped err=ImageLoadError:Argument/The media object could not be loaded because it is not '
            + 'a valid image type, such as JPEG, GIF, or PNG. | field hasvalue=1 id=field-id (size=10,text=012'
            + '3456789,mime=application/octet-stream,desc=new) | stream before pos=1,len=10,eos=0 after pos=1,'
            + 'len=10,eos=0 rest=10:0123456789', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure Unread_Media_FilledField_Dropped_Mime()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        Row.Pic.ImportStream(OldStream(), 'old', 'text/plain');
        OldId := Row.Pic.MediaId();
        PrepareUnread(InS);
        Before := StreamState(InS);
        ClearLastError();
        Row.Pic.ImportStream(InS, 'new', 'text/plain');
        Obs := 'ret=dropped';
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=dropped err=/ | field hasvalue=1 id=field-id (size=10,text=0123456789,mime=text/plain,desc='
            + 'new) | stream before pos=1,len=10,eos=0 after pos=1,len=10,eos=0 rest=10:0123456789', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure Unread_MediaSet_EmptyField_Used_TwoArgs()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        PrepareUnread(InS);
        Before := StreamState(InS);
        ClearLastError();
        Result := Row.Pics.ImportStream(InS, 'new');
        Obs := 'ret=' + IdKind(Result, Row.Pics.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaSetState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=field-id err=ImageLoadError:Argument/The media object could not be loaded because it is not'
            + ' a valid image type, such as JPEG, GIF, or PNG. | field count=1 id=field-id member1 (size=10,te'
            + 'xt=0123456789,mime=application/octet-stream,desc=new) | stream before pos=1,len=10,eos=0 after '
            + 'pos=1,len=10,eos=0 rest=10:0123456789', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure Unread_MediaSet_EmptyField_Used_Mime()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        PrepareUnread(InS);
        Before := StreamState(InS);
        ClearLastError();
        Result := Row.Pics.ImportStream(InS, 'new', 'text/plain');
        Obs := 'ret=' + IdKind(Result, Row.Pics.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaSetState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=field-id err=/ | field count=1 id=field-id member1 (size=10,text=0123456789,mime=text/plain'
            + ',desc=new) | stream before pos=1,len=10,eos=0 after pos=1,len=10,eos=0 rest=10:0123456789', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure Unread_MediaSet_EmptyField_Dropped_TwoArgs()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        PrepareUnread(InS);
        Before := StreamState(InS);
        ClearLastError();
        Row.Pics.ImportStream(InS, 'new');
        Obs := 'ret=dropped';
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaSetState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=dropped err=ImageLoadError:Argument/The media object could not be loaded because it is not '
            + 'a valid image type, such as JPEG, GIF, or PNG. | field count=1 id=field-id member1 (size=10,tex'
            + 't=0123456789,mime=application/octet-stream,desc=new) | stream before pos=1,len=10,eos=0 after p'
            + 'os=1,len=10,eos=0 rest=10:0123456789', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure Unread_MediaSet_EmptyField_Dropped_Mime()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        PrepareUnread(InS);
        Before := StreamState(InS);
        ClearLastError();
        Row.Pics.ImportStream(InS, 'new', 'text/plain');
        Obs := 'ret=dropped';
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaSetState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=dropped err=/ | field count=1 id=field-id member1 (size=10,text=0123456789,mime=text/plain,'
            + 'desc=new) | stream before pos=1,len=10,eos=0 after pos=1,len=10,eos=0 rest=10:0123456789', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure Unread_MediaSet_FilledField_Used_TwoArgs()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        Row.Pics.ImportStream(OldStream(), 'old', 'text/plain');
        OldId := Row.Pics.MediaId();
        PrepareUnread(InS);
        Before := StreamState(InS);
        ClearLastError();
        Result := Row.Pics.ImportStream(InS, 'new');
        Obs := 'ret=' + IdKind(Result, Row.Pics.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaSetState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=old err=ImageLoadError:Argument/The media object could not be loaded because it is not a va'
            + 'lid image type, such as JPEG, GIF, or PNG. | field count=2 id=old member1 (size=14,text=old-con'
            + 'tent-12,mime=text/plain,desc=old) member2 (size=10,text=0123456789,mime=application/octet-strea'
            + 'm,desc=new) | stream before pos=1,len=10,eos=0 after pos=1,len=10,eos=0 rest=10:0123456789', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure Unread_MediaSet_FilledField_Used_Mime()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        Row.Pics.ImportStream(OldStream(), 'old', 'text/plain');
        OldId := Row.Pics.MediaId();
        PrepareUnread(InS);
        Before := StreamState(InS);
        ClearLastError();
        Result := Row.Pics.ImportStream(InS, 'new', 'text/plain');
        Obs := 'ret=' + IdKind(Result, Row.Pics.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaSetState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=old err=/ | field count=2 id=old member1 (size=14,text=old-content-12,mime=text/plain,desc='
            + 'old) member2 (size=10,text=0123456789,mime=text/plain,desc=new) | stream before pos=1,len=10,eo'
            + 's=0 after pos=1,len=10,eos=0 rest=10:0123456789', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure Unread_MediaSet_FilledField_Dropped_TwoArgs()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        Row.Pics.ImportStream(OldStream(), 'old', 'text/plain');
        OldId := Row.Pics.MediaId();
        PrepareUnread(InS);
        Before := StreamState(InS);
        ClearLastError();
        Row.Pics.ImportStream(InS, 'new');
        Obs := 'ret=dropped';
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaSetState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=dropped err=ImageLoadError:Argument/The media object could not be loaded because it is not '
            + 'a valid image type, such as JPEG, GIF, or PNG. | field count=2 id=old member1 (size=14,text=old'
            + '-content-12,mime=text/plain,desc=old) member2 (size=10,text=0123456789,mime=application/octet-s'
            + 'tream,desc=new) | stream before pos=1,len=10,eos=0 after pos=1,len=10,eos=0 rest=10:0123456789', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure Unread_MediaSet_FilledField_Dropped_Mime()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        Row.Pics.ImportStream(OldStream(), 'old', 'text/plain');
        OldId := Row.Pics.MediaId();
        PrepareUnread(InS);
        Before := StreamState(InS);
        ClearLastError();
        Row.Pics.ImportStream(InS, 'new', 'text/plain');
        Obs := 'ret=dropped';
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaSetState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=dropped err=/ | field count=2 id=old member1 (size=14,text=old-content-12,mime=text/plain,d'
            + 'esc=old) member2 (size=10,text=0123456789,mime=text/plain,desc=new) | stream before pos=1,len=1'
            + '0,eos=0 after pos=1,len=10,eos=0 rest=10:0123456789', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure PartlyRead_Media_EmptyField_Used_TwoArgs()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        PreparePartlyRead(InS);
        Before := StreamState(InS);
        ClearLastError();
        Result := Row.Pic.ImportStream(InS, 'new');
        Obs := 'ret=' + IdKind(Result, Row.Pic.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=field-id err=ImageLoadError:Argument/The media object could not be loaded because it is not'
            + ' a valid image type, such as JPEG, GIF, or PNG. | field hasvalue=1 id=field-id (size=6,text=456'
            + '789,mime=application/octet-stream,desc=new) | stream before pos=5,len=10,eos=0 after pos=5,len='
            + '10,eos=0 rest=6:456789', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure PartlyRead_Media_EmptyField_Used_Mime()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        PreparePartlyRead(InS);
        Before := StreamState(InS);
        ClearLastError();
        Result := Row.Pic.ImportStream(InS, 'new', 'text/plain');
        Obs := 'ret=' + IdKind(Result, Row.Pic.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=field-id err=/ | field hasvalue=1 id=field-id (size=6,text=456789,mime=text/plain,desc=new)'
            + ' | stream before pos=5,len=10,eos=0 after pos=5,len=10,eos=0 rest=6:456789', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure PartlyRead_Media_EmptyField_Dropped_TwoArgs()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        PreparePartlyRead(InS);
        Before := StreamState(InS);
        ClearLastError();
        Row.Pic.ImportStream(InS, 'new');
        Obs := 'ret=dropped';
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=dropped err=ImageLoadError:Argument/The media object could not be loaded because it is not '
            + 'a valid image type, such as JPEG, GIF, or PNG. | field hasvalue=1 id=field-id (size=6,text=4567'
            + '89,mime=application/octet-stream,desc=new) | stream before pos=5,len=10,eos=0 after pos=5,len=1'
            + '0,eos=0 rest=6:456789', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure PartlyRead_Media_EmptyField_Dropped_Mime()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        PreparePartlyRead(InS);
        Before := StreamState(InS);
        ClearLastError();
        Row.Pic.ImportStream(InS, 'new', 'text/plain');
        Obs := 'ret=dropped';
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=dropped err=/ | field hasvalue=1 id=field-id (size=6,text=456789,mime=text/plain,desc=new) '
            + '| stream before pos=5,len=10,eos=0 after pos=5,len=10,eos=0 rest=6:456789', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure PartlyRead_Media_FilledField_Used_TwoArgs()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        Row.Pic.ImportStream(OldStream(), 'old', 'text/plain');
        OldId := Row.Pic.MediaId();
        PreparePartlyRead(InS);
        Before := StreamState(InS);
        ClearLastError();
        Result := Row.Pic.ImportStream(InS, 'new');
        Obs := 'ret=' + IdKind(Result, Row.Pic.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=field-id err=ImageLoadError:Argument/The media object could not be loaded because it is not'
            + ' a valid image type, such as JPEG, GIF, or PNG. | field hasvalue=1 id=field-id (size=6,text=456'
            + '789,mime=application/octet-stream,desc=new) | stream before pos=5,len=10,eos=0 after pos=5,len='
            + '10,eos=0 rest=6:456789', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure PartlyRead_Media_FilledField_Used_Mime()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        Row.Pic.ImportStream(OldStream(), 'old', 'text/plain');
        OldId := Row.Pic.MediaId();
        PreparePartlyRead(InS);
        Before := StreamState(InS);
        ClearLastError();
        Result := Row.Pic.ImportStream(InS, 'new', 'text/plain');
        Obs := 'ret=' + IdKind(Result, Row.Pic.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=field-id err=/ | field hasvalue=1 id=field-id (size=6,text=456789,mime=text/plain,desc=new)'
            + ' | stream before pos=5,len=10,eos=0 after pos=5,len=10,eos=0 rest=6:456789', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure PartlyRead_Media_FilledField_Dropped_TwoArgs()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        Row.Pic.ImportStream(OldStream(), 'old', 'text/plain');
        OldId := Row.Pic.MediaId();
        PreparePartlyRead(InS);
        Before := StreamState(InS);
        ClearLastError();
        Row.Pic.ImportStream(InS, 'new');
        Obs := 'ret=dropped';
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=dropped err=ImageLoadError:Argument/The media object could not be loaded because it is not '
            + 'a valid image type, such as JPEG, GIF, or PNG. | field hasvalue=1 id=field-id (size=6,text=4567'
            + '89,mime=application/octet-stream,desc=new) | stream before pos=5,len=10,eos=0 after pos=5,len=1'
            + '0,eos=0 rest=6:456789', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure PartlyRead_Media_FilledField_Dropped_Mime()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        Row.Pic.ImportStream(OldStream(), 'old', 'text/plain');
        OldId := Row.Pic.MediaId();
        PreparePartlyRead(InS);
        Before := StreamState(InS);
        ClearLastError();
        Row.Pic.ImportStream(InS, 'new', 'text/plain');
        Obs := 'ret=dropped';
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=dropped err=/ | field hasvalue=1 id=field-id (size=6,text=456789,mime=text/plain,desc=new) '
            + '| stream before pos=5,len=10,eos=0 after pos=5,len=10,eos=0 rest=6:456789', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure PartlyRead_MediaSet_EmptyField_Used_TwoArgs()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        PreparePartlyRead(InS);
        Before := StreamState(InS);
        ClearLastError();
        Result := Row.Pics.ImportStream(InS, 'new');
        Obs := 'ret=' + IdKind(Result, Row.Pics.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaSetState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=field-id err=ImageLoadError:Argument/The media object could not be loaded because it is not'
            + ' a valid image type, such as JPEG, GIF, or PNG. | field count=1 id=field-id member1 (size=6,tex'
            + 't=456789,mime=application/octet-stream,desc=new) | stream before pos=5,len=10,eos=0 after pos=5'
            + ',len=10,eos=0 rest=6:456789', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure PartlyRead_MediaSet_EmptyField_Used_Mime()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        PreparePartlyRead(InS);
        Before := StreamState(InS);
        ClearLastError();
        Result := Row.Pics.ImportStream(InS, 'new', 'text/plain');
        Obs := 'ret=' + IdKind(Result, Row.Pics.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaSetState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=field-id err=/ | field count=1 id=field-id member1 (size=6,text=456789,mime=text/plain,desc'
            + '=new) | stream before pos=5,len=10,eos=0 after pos=5,len=10,eos=0 rest=6:456789', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure PartlyRead_MediaSet_EmptyField_Dropped_TwoArgs()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        PreparePartlyRead(InS);
        Before := StreamState(InS);
        ClearLastError();
        Row.Pics.ImportStream(InS, 'new');
        Obs := 'ret=dropped';
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaSetState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=dropped err=ImageLoadError:Argument/The media object could not be loaded because it is not '
            + 'a valid image type, such as JPEG, GIF, or PNG. | field count=1 id=field-id member1 (size=6,text'
            + '=456789,mime=application/octet-stream,desc=new) | stream before pos=5,len=10,eos=0 after pos=5,'
            + 'len=10,eos=0 rest=6:456789', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure PartlyRead_MediaSet_EmptyField_Dropped_Mime()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        PreparePartlyRead(InS);
        Before := StreamState(InS);
        ClearLastError();
        Row.Pics.ImportStream(InS, 'new', 'text/plain');
        Obs := 'ret=dropped';
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaSetState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=dropped err=/ | field count=1 id=field-id member1 (size=6,text=456789,mime=text/plain,desc='
            + 'new) | stream before pos=5,len=10,eos=0 after pos=5,len=10,eos=0 rest=6:456789', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure PartlyRead_MediaSet_FilledField_Used_TwoArgs()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        Row.Pics.ImportStream(OldStream(), 'old', 'text/plain');
        OldId := Row.Pics.MediaId();
        PreparePartlyRead(InS);
        Before := StreamState(InS);
        ClearLastError();
        Result := Row.Pics.ImportStream(InS, 'new');
        Obs := 'ret=' + IdKind(Result, Row.Pics.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaSetState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=old err=ImageLoadError:Argument/The media object could not be loaded because it is not a va'
            + 'lid image type, such as JPEG, GIF, or PNG. | field count=2 id=old member1 (size=14,text=old-con'
            + 'tent-12,mime=text/plain,desc=old) member2 (size=6,text=456789,mime=application/octet-stream,des'
            + 'c=new) | stream before pos=5,len=10,eos=0 after pos=5,len=10,eos=0 rest=6:456789', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure PartlyRead_MediaSet_FilledField_Used_Mime()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        Row.Pics.ImportStream(OldStream(), 'old', 'text/plain');
        OldId := Row.Pics.MediaId();
        PreparePartlyRead(InS);
        Before := StreamState(InS);
        ClearLastError();
        Result := Row.Pics.ImportStream(InS, 'new', 'text/plain');
        Obs := 'ret=' + IdKind(Result, Row.Pics.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaSetState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=old err=/ | field count=2 id=old member1 (size=14,text=old-content-12,mime=text/plain,desc='
            + 'old) member2 (size=6,text=456789,mime=text/plain,desc=new) | stream before pos=5,len=10,eos=0 a'
            + 'fter pos=5,len=10,eos=0 rest=6:456789', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure PartlyRead_MediaSet_FilledField_Dropped_TwoArgs()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        Row.Pics.ImportStream(OldStream(), 'old', 'text/plain');
        OldId := Row.Pics.MediaId();
        PreparePartlyRead(InS);
        Before := StreamState(InS);
        ClearLastError();
        Row.Pics.ImportStream(InS, 'new');
        Obs := 'ret=dropped';
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaSetState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=dropped err=ImageLoadError:Argument/The media object could not be loaded because it is not '
            + 'a valid image type, such as JPEG, GIF, or PNG. | field count=2 id=old member1 (size=14,text=old'
            + '-content-12,mime=text/plain,desc=old) member2 (size=6,text=456789,mime=application/octet-stream'
            + ',desc=new) | stream before pos=5,len=10,eos=0 after pos=5,len=10,eos=0 rest=6:456789', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure PartlyRead_MediaSet_FilledField_Dropped_Mime()
    // CLAIM: what the call returns, the last error, the field and the stream after ImportStream of this source.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Before: Text;
        Obs: Text;
    begin
        Initialize();
        Row.Pics.ImportStream(OldStream(), 'old', 'text/plain');
        OldId := Row.Pics.MediaId();
        PreparePartlyRead(InS);
        Before := StreamState(InS);
        ClearLastError();
        Row.Pics.ImportStream(InS, 'new', 'text/plain');
        Obs := 'ret=dropped';
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaSetState(OldId);
        Obs += ' | stream before ' + Before + ' after ' + StreamState(InS) + ' rest=' + Rest(InS);

        Assert.AreEqual(
            'ret=dropped err=/ | field count=2 id=old member1 (size=14,text=old-content-12,mime=text/plain,d'
            + 'esc=old) member2 (size=6,text=456789,mime=text/plain,desc=new) | stream before pos=5,len=10,eos'
            + '=0 after pos=5,len=10,eos=0 rest=6:456789', Obs, 'Result, error, field and stream after ImportStream');
    end;

    [Test]
    procedure Mime_Unread_Media_Empty_NoMime()
    // CLAIM: what the call returns, the last error and the field after ImportStream with this MIME type.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Obs: Text;
    begin
        Initialize();
        PrepareUnread(InS);
        ClearLastError();
        Result := Row.Pic.ImportStream(InS, 'new', '');
        Obs := 'ret=' + IdKind(Result, Row.Pic.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaState(OldId);

        Assert.AreEqual(
            'ret=field-id err=ImageLoadError:Argument/The media object could not be loaded because it is not'
            + ' a valid image type, such as JPEG, GIF, or PNG. | field hasvalue=1 id=field-id (size=10,text=01'
            + '23456789,mime=application/octet-stream,desc=new)',
            Obs, 'Result, error and field after ImportStream');
    end;

    [Test]
    procedure Mime_Unread_MediaSet_Filled_NoMime()
    // CLAIM: what the call returns, the last error and the field after ImportStream with this MIME type.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Obs: Text;
    begin
        Initialize();
        Row.Pics.ImportStream(OldStream(), 'old', 'text/plain');
        OldId := Row.Pics.MediaId();
        PrepareUnread(InS);
        ClearLastError();
        Result := Row.Pics.ImportStream(InS, 'new', '');
        Obs := 'ret=' + IdKind(Result, Row.Pics.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaSetState(OldId);

        Assert.AreEqual(
            'ret=old err=ImageLoadError:Argument/The media object could not be loaded because it is not a va'
            + 'lid image type, such as JPEG, GIF, or PNG. | field count=2 id=old member1 (size=14,text=old-con'
            + 'tent-12,mime=text/plain,desc=old) member2 (size=10,text=0123456789,mime=application/octet-strea'
            + 'm,desc=new)',
            Obs, 'Result, error and field after ImportStream');
    end;

    [Test]
    procedure Mime_End_Media_Empty_Png()
    // CLAIM: what the call returns, the last error and the field after ImportStream with this MIME type.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Obs: Text;
    begin
        Initialize();
        PrepareReadToEnd(InS);
        ClearLastError();
        Result := Row.Pic.ImportStream(InS, 'new', 'image/png');
        Obs := 'ret=' + IdKind(Result, Row.Pic.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaState(OldId);

        Assert.AreEqual(
            'ret=null err=ImageLoadError:Argument/The media object could not be loaded because it is not a v'
            + 'alid image type, such as JPEG, GIF, or PNG. | field hasvalue=0 id=null',
            Obs, 'Result, error and field after ImportStream');
    end;

    [Test]
    procedure Mime_End_MediaSet_Filled_Png()
    // CLAIM: what the call returns, the last error and the field after ImportStream with this MIME type.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Obs: Text;
    begin
        Initialize();
        Row.Pics.ImportStream(OldStream(), 'old', 'text/plain');
        OldId := Row.Pics.MediaId();
        PrepareReadToEnd(InS);
        ClearLastError();
        Result := Row.Pics.ImportStream(InS, 'new', 'image/png');
        Obs := 'ret=' + IdKind(Result, Row.Pics.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaSetState(OldId);

        Assert.AreEqual(
            'ret=null err=ImageLoadError:Argument/The media object could not be loaded because it is not a v'
            + 'alid image type, such as JPEG, GIF, or PNG. | field count=1 id=old member1 (size=14,text=old-co'
            + 'ntent-12,mime=text/plain,desc=old)',
            Obs, 'Result, error and field after ImportStream');
    end;

    [Test]
    procedure Mime_End_Media_Empty_Jpeg()
    // CLAIM: what the call returns, the last error and the field after ImportStream with this MIME type.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Obs: Text;
    begin
        Initialize();
        PrepareReadToEnd(InS);
        ClearLastError();
        Result := Row.Pic.ImportStream(InS, 'new', 'image/jpeg');
        Obs := 'ret=' + IdKind(Result, Row.Pic.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaState(OldId);

        Assert.AreEqual(
            'ret=null err=ImageLoadError:Argument/The media object could not be loaded because it is not a v'
            + 'alid image type, such as JPEG, GIF, or PNG. | field hasvalue=0 id=null',
            Obs, 'Result, error and field after ImportStream');
    end;

    [Test]
    procedure Mime_End_MediaSet_Filled_Jpeg()
    // CLAIM: what the call returns, the last error and the field after ImportStream with this MIME type.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Obs: Text;
    begin
        Initialize();
        Row.Pics.ImportStream(OldStream(), 'old', 'text/plain');
        OldId := Row.Pics.MediaId();
        PrepareReadToEnd(InS);
        ClearLastError();
        Result := Row.Pics.ImportStream(InS, 'new', 'image/jpeg');
        Obs := 'ret=' + IdKind(Result, Row.Pics.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaSetState(OldId);

        Assert.AreEqual(
            'ret=null err=ImageLoadError:Argument/The media object could not be loaded because it is not a v'
            + 'alid image type, such as JPEG, GIF, or PNG. | field count=1 id=old member1 (size=14,text=old-co'
            + 'ntent-12,mime=text/plain,desc=old)',
            Obs, 'Result, error and field after ImportStream');
    end;

    [Test]
    procedure Mime_End_Media_Empty_Gif()
    // CLAIM: what the call returns, the last error and the field after ImportStream with this MIME type.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Obs: Text;
    begin
        Initialize();
        PrepareReadToEnd(InS);
        ClearLastError();
        Result := Row.Pic.ImportStream(InS, 'new', 'image/gif');
        Obs := 'ret=' + IdKind(Result, Row.Pic.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaState(OldId);

        Assert.AreEqual(
            'ret=null err=ImageLoadError:Argument/The media object could not be loaded because it is not a v'
            + 'alid image type, such as JPEG, GIF, or PNG. | field hasvalue=0 id=null',
            Obs, 'Result, error and field after ImportStream');
    end;

    [Test]
    procedure Mime_End_MediaSet_Filled_Gif()
    // CLAIM: what the call returns, the last error and the field after ImportStream with this MIME type.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Obs: Text;
    begin
        Initialize();
        Row.Pics.ImportStream(OldStream(), 'old', 'text/plain');
        OldId := Row.Pics.MediaId();
        PrepareReadToEnd(InS);
        ClearLastError();
        Result := Row.Pics.ImportStream(InS, 'new', 'image/gif');
        Obs := 'ret=' + IdKind(Result, Row.Pics.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaSetState(OldId);

        Assert.AreEqual(
            'ret=null err=ImageLoadError:Argument/The media object could not be loaded because it is not a v'
            + 'alid image type, such as JPEG, GIF, or PNG. | field count=1 id=old member1 (size=14,text=old-co'
            + 'ntent-12,mime=text/plain,desc=old)',
            Obs, 'Result, error and field after ImportStream');
    end;

    [Test]
    procedure Mime_End_Media_Empty_Webp()
    // CLAIM: what the call returns, the last error and the field after ImportStream with this MIME type.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Obs: Text;
    begin
        Initialize();
        PrepareReadToEnd(InS);
        ClearLastError();
        Result := Row.Pic.ImportStream(InS, 'new', 'image/webp');
        Obs := 'ret=' + IdKind(Result, Row.Pic.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaState(OldId);

        Assert.AreEqual(
            'ret=null err=ImageLoadError:Argument/The media object could not be loaded because it is not a v'
            + 'alid image type, such as JPEG, GIF, or PNG. | field hasvalue=0 id=null',
            Obs, 'Result, error and field after ImportStream');
    end;

    [Test]
    procedure Mime_End_MediaSet_Filled_Webp()
    // CLAIM: what the call returns, the last error and the field after ImportStream with this MIME type.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Obs: Text;
    begin
        Initialize();
        Row.Pics.ImportStream(OldStream(), 'old', 'text/plain');
        OldId := Row.Pics.MediaId();
        PrepareReadToEnd(InS);
        ClearLastError();
        Result := Row.Pics.ImportStream(InS, 'new', 'image/webp');
        Obs := 'ret=' + IdKind(Result, Row.Pics.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaSetState(OldId);

        Assert.AreEqual(
            'ret=null err=ImageLoadError:Argument/The media object could not be loaded because it is not a v'
            + 'alid image type, such as JPEG, GIF, or PNG. | field count=1 id=old member1 (size=14,text=old-co'
            + 'ntent-12,mime=text/plain,desc=old)',
            Obs, 'Result, error and field after ImportStream');
    end;

    [Test]
    procedure Mime_End_Media_Empty_Tiff()
    // CLAIM: what the call returns, the last error and the field after ImportStream with this MIME type.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Obs: Text;
    begin
        Initialize();
        PrepareReadToEnd(InS);
        ClearLastError();
        Result := Row.Pic.ImportStream(InS, 'new', 'image/tiff');
        Obs := 'ret=' + IdKind(Result, Row.Pic.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaState(OldId);

        Assert.AreEqual(
            'ret=null err=ImageLoadError:Argument/The media object could not be loaded because it is not a v'
            + 'alid image type, such as JPEG, GIF, or PNG. | field hasvalue=0 id=null',
            Obs, 'Result, error and field after ImportStream');
    end;

    [Test]
    procedure Mime_End_MediaSet_Filled_Tiff()
    // CLAIM: what the call returns, the last error and the field after ImportStream with this MIME type.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Obs: Text;
    begin
        Initialize();
        Row.Pics.ImportStream(OldStream(), 'old', 'text/plain');
        OldId := Row.Pics.MediaId();
        PrepareReadToEnd(InS);
        ClearLastError();
        Result := Row.Pics.ImportStream(InS, 'new', 'image/tiff');
        Obs := 'ret=' + IdKind(Result, Row.Pics.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaSetState(OldId);

        Assert.AreEqual(
            'ret=null err=ImageLoadError:Argument/The media object could not be loaded because it is not a v'
            + 'alid image type, such as JPEG, GIF, or PNG. | field count=1 id=old member1 (size=14,text=old-co'
            + 'ntent-12,mime=text/plain,desc=old)',
            Obs, 'Result, error and field after ImportStream');
    end;

    [Test]
    procedure Mime_End_Media_Empty_Bmp()
    // CLAIM: what the call returns, the last error and the field after ImportStream with this MIME type.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Obs: Text;
    begin
        Initialize();
        PrepareReadToEnd(InS);
        ClearLastError();
        Result := Row.Pic.ImportStream(InS, 'new', 'image/bmp');
        Obs := 'ret=' + IdKind(Result, Row.Pic.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaState(OldId);

        Assert.AreEqual(
            'ret=null err=ImageLoadError:Argument/The media object could not be loaded because it is not a v'
            + 'alid image type, such as JPEG, GIF, or PNG. | field hasvalue=0 id=null',
            Obs, 'Result, error and field after ImportStream');
    end;

    [Test]
    procedure Mime_End_MediaSet_Filled_Bmp()
    // CLAIM: what the call returns, the last error and the field after ImportStream with this MIME type.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Obs: Text;
    begin
        Initialize();
        Row.Pics.ImportStream(OldStream(), 'old', 'text/plain');
        OldId := Row.Pics.MediaId();
        PrepareReadToEnd(InS);
        ClearLastError();
        Result := Row.Pics.ImportStream(InS, 'new', 'image/bmp');
        Obs := 'ret=' + IdKind(Result, Row.Pics.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaSetState(OldId);

        Assert.AreEqual(
            'ret=null err=ImageLoadError:Argument/The media object could not be loaded because it is not a v'
            + 'alid image type, such as JPEG, GIF, or PNG. | field count=1 id=old member1 (size=14,text=old-co'
            + 'ntent-12,mime=text/plain,desc=old)',
            Obs, 'Result, error and field after ImportStream');
    end;

    [Test]
    procedure Mime_End_Media_Empty_Icon()
    // CLAIM: what the call returns, the last error and the field after ImportStream with this MIME type.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Obs: Text;
    begin
        Initialize();
        PrepareReadToEnd(InS);
        ClearLastError();
        Result := Row.Pic.ImportStream(InS, 'new', 'image/x-icon');
        Obs := 'ret=' + IdKind(Result, Row.Pic.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaState(OldId);

        Assert.AreEqual(
            'ret=null err=ImageLoadError:Argument/The media object could not be loaded because it is not a v'
            + 'alid image type, such as JPEG, GIF, or PNG. | field hasvalue=0 id=null',
            Obs, 'Result, error and field after ImportStream');
    end;

    [Test]
    procedure Mime_End_MediaSet_Filled_Icon()
    // CLAIM: what the call returns, the last error and the field after ImportStream with this MIME type.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Obs: Text;
    begin
        Initialize();
        Row.Pics.ImportStream(OldStream(), 'old', 'text/plain');
        OldId := Row.Pics.MediaId();
        PrepareReadToEnd(InS);
        ClearLastError();
        Result := Row.Pics.ImportStream(InS, 'new', 'image/x-icon');
        Obs := 'ret=' + IdKind(Result, Row.Pics.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaSetState(OldId);

        Assert.AreEqual(
            'ret=null err=ImageLoadError:Argument/The media object could not be loaded because it is not a v'
            + 'alid image type, such as JPEG, GIF, or PNG. | field count=1 id=old member1 (size=14,text=old-co'
            + 'ntent-12,mime=text/plain,desc=old)',
            Obs, 'Result, error and field after ImportStream');
    end;

    [Test]
    procedure Mime_End_Media_Empty_UpperPng()
    // CLAIM: what the call returns, the last error and the field after ImportStream with this MIME type.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Obs: Text;
    begin
        Initialize();
        PrepareReadToEnd(InS);
        ClearLastError();
        Result := Row.Pic.ImportStream(InS, 'new', 'IMAGE/PNG');
        Obs := 'ret=' + IdKind(Result, Row.Pic.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaState(OldId);

        Assert.AreEqual(
            'ret=null err=ImageLoadError:Argument/The media object could not be loaded because it is not a v'
            + 'alid image type, such as JPEG, GIF, or PNG. | field hasvalue=0 id=null',
            Obs, 'Result, error and field after ImportStream');
    end;

    [Test]
    procedure Mime_End_MediaSet_Filled_UpperPng()
    // CLAIM: what the call returns, the last error and the field after ImportStream with this MIME type.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Obs: Text;
    begin
        Initialize();
        Row.Pics.ImportStream(OldStream(), 'old', 'text/plain');
        OldId := Row.Pics.MediaId();
        PrepareReadToEnd(InS);
        ClearLastError();
        Result := Row.Pics.ImportStream(InS, 'new', 'IMAGE/PNG');
        Obs := 'ret=' + IdKind(Result, Row.Pics.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaSetState(OldId);

        Assert.AreEqual(
            'ret=null err=ImageLoadError:Argument/The media object could not be loaded because it is not a v'
            + 'alid image type, such as JPEG, GIF, or PNG. | field count=1 id=old member1 (size=14,text=old-co'
            + 'ntent-12,mime=text/plain,desc=old)',
            Obs, 'Result, error and field after ImportStream');
    end;

    [Test]
    procedure Mime_End_Media_Empty_Pdf()
    // CLAIM: what the call returns, the last error and the field after ImportStream with this MIME type.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Obs: Text;
    begin
        Initialize();
        PrepareReadToEnd(InS);
        ClearLastError();
        Result := Row.Pic.ImportStream(InS, 'new', 'application/pdf');
        Obs := 'ret=' + IdKind(Result, Row.Pic.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaState(OldId);

        Assert.AreEqual(
            'ret=field-id err=/ | field hasvalue=1 id=field-id (size=0,text=,mime=application/pdf,desc=new)',
            Obs, 'Result, error and field after ImportStream');
    end;

    [Test]
    procedure Mime_End_MediaSet_Filled_Pdf()
    // CLAIM: what the call returns, the last error and the field after ImportStream with this MIME type.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Obs: Text;
    begin
        Initialize();
        Row.Pics.ImportStream(OldStream(), 'old', 'text/plain');
        OldId := Row.Pics.MediaId();
        PrepareReadToEnd(InS);
        ClearLastError();
        Result := Row.Pics.ImportStream(InS, 'new', 'application/pdf');
        Obs := 'ret=' + IdKind(Result, Row.Pics.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaSetState(OldId);

        Assert.AreEqual(
            'ret=old err=/ | field count=2 id=old member1 (size=14,text=old-content-12,mime=text/plain,desc='
            + 'old) member2 (size=0,text=,mime=application/pdf,desc=new)',
            Obs, 'Result, error and field after ImportStream');
    end;

    [Test]
    procedure Mime_End_Media_Empty_Octet()
    // CLAIM: what the call returns, the last error and the field after ImportStream with this MIME type.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Obs: Text;
    begin
        Initialize();
        PrepareReadToEnd(InS);
        ClearLastError();
        Result := Row.Pic.ImportStream(InS, 'new', 'application/octet-stream');
        Obs := 'ret=' + IdKind(Result, Row.Pic.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaState(OldId);

        Assert.AreEqual(
            'ret=field-id err=/ | field hasvalue=1 id=field-id (size=0,text=,mime=application/octet-stream,d'
            + 'esc=new)',
            Obs, 'Result, error and field after ImportStream');
    end;

    [Test]
    procedure Mime_End_MediaSet_Filled_Octet()
    // CLAIM: what the call returns, the last error and the field after ImportStream with this MIME type.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Obs: Text;
    begin
        Initialize();
        Row.Pics.ImportStream(OldStream(), 'old', 'text/plain');
        OldId := Row.Pics.MediaId();
        PrepareReadToEnd(InS);
        ClearLastError();
        Result := Row.Pics.ImportStream(InS, 'new', 'application/octet-stream');
        Obs := 'ret=' + IdKind(Result, Row.Pics.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaSetState(OldId);

        Assert.AreEqual(
            'ret=old err=/ | field count=2 id=old member1 (size=14,text=old-content-12,mime=text/plain,desc='
            + 'old) member2 (size=0,text=,mime=application/octet-stream,desc=new)',
            Obs, 'Result, error and field after ImportStream');
    end;

    [Test]
    procedure Mime_End_Media_Empty_Docx()
    // CLAIM: what the call returns, the last error and the field after ImportStream with this MIME type.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Obs: Text;
    begin
        Initialize();
        PrepareReadToEnd(InS);
        ClearLastError();
        Result := Row.Pic.ImportStream(InS, 'new', 'application/vnd.openxmlformats-officedocument.wordprocessingml.document');
        Obs := 'ret=' + IdKind(Result, Row.Pic.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaState(OldId);

        Assert.AreEqual(
            'ret=null err=MediaUnsupportedFormat/Microsoft Office document cannot be imported. File header i'
            + 's corrupt (MIME type: application/vnd.openxmlformats-officedocument.wordprocessingml.document. '
            + '| field hasvalue=0 id=null',
            Obs, 'Result, error and field after ImportStream');
    end;

    [Test]
    procedure Mime_End_MediaSet_Filled_Docx()
    // CLAIM: what the call returns, the last error and the field after ImportStream with this MIME type.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Obs: Text;
    begin
        Initialize();
        Row.Pics.ImportStream(OldStream(), 'old', 'text/plain');
        OldId := Row.Pics.MediaId();
        PrepareReadToEnd(InS);
        ClearLastError();
        Result := Row.Pics.ImportStream(InS, 'new', 'application/vnd.openxmlformats-officedocument.wordprocessingml.document');
        Obs := 'ret=' + IdKind(Result, Row.Pics.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaSetState(OldId);

        Assert.AreEqual(
            'ret=null err=MediaUnsupportedFormat/Microsoft Office document cannot be imported. File header i'
            + 's corrupt (MIME type: application/vnd.openxmlformats-officedocument.wordprocessingml.document. '
            + '| field count=1 id=old member1 (size=14,text=old-content-12,mime=text/plain,desc=old)',
            Obs, 'Result, error and field after ImportStream');
    end;

    [Test]
    procedure Mime_End_Media_Empty_Dotx()
    // CLAIM: what the call returns, the last error and the field after ImportStream with this MIME type.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Obs: Text;
    begin
        Initialize();
        PrepareReadToEnd(InS);
        ClearLastError();
        Result := Row.Pic.ImportStream(InS, 'new', 'application/vnd.openxmlformats-officedocument.wordprocessingml.template');
        Obs := 'ret=' + IdKind(Result, Row.Pic.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaState(OldId);

        Assert.AreEqual(
            'ret=null err=MediaUnsupportedFormat/Microsoft Office document cannot be imported. File header i'
            + 's corrupt (MIME type: application/vnd.openxmlformats-officedocument.wordprocessingml.template. '
            + '| field hasvalue=0 id=null',
            Obs, 'Result, error and field after ImportStream');
    end;

    [Test]
    procedure Mime_End_MediaSet_Filled_Dotx()
    // CLAIM: what the call returns, the last error and the field after ImportStream with this MIME type.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Obs: Text;
    begin
        Initialize();
        Row.Pics.ImportStream(OldStream(), 'old', 'text/plain');
        OldId := Row.Pics.MediaId();
        PrepareReadToEnd(InS);
        ClearLastError();
        Result := Row.Pics.ImportStream(InS, 'new', 'application/vnd.openxmlformats-officedocument.wordprocessingml.template');
        Obs := 'ret=' + IdKind(Result, Row.Pics.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaSetState(OldId);

        Assert.AreEqual(
            'ret=null err=MediaUnsupportedFormat/Microsoft Office document cannot be imported. File header i'
            + 's corrupt (MIME type: application/vnd.openxmlformats-officedocument.wordprocessingml.template. '
            + '| field count=1 id=old member1 (size=14,text=old-content-12,mime=text/plain,desc=old)',
            Obs, 'Result, error and field after ImportStream');
    end;

    [Test]
    procedure Mime_End_Media_Empty_Docm()
    // CLAIM: what the call returns, the last error and the field after ImportStream with this MIME type.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Obs: Text;
    begin
        Initialize();
        PrepareReadToEnd(InS);
        ClearLastError();
        Result := Row.Pic.ImportStream(InS, 'new', 'application/vnd.ms-word.document.macroEnabled.12');
        Obs := 'ret=' + IdKind(Result, Row.Pic.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaState(OldId);

        Assert.AreEqual(
            'ret=null err=MediaUnsupportedFormat/Microsoft Office document cannot be imported. File header i'
            + 's corrupt (MIME type: application/vnd.ms-word.document.macroEnabled.12. | field hasvalue=0 id=n'
            + 'ull',
            Obs, 'Result, error and field after ImportStream');
    end;

    [Test]
    procedure Mime_End_MediaSet_Filled_Docm()
    // CLAIM: what the call returns, the last error and the field after ImportStream with this MIME type.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Obs: Text;
    begin
        Initialize();
        Row.Pics.ImportStream(OldStream(), 'old', 'text/plain');
        OldId := Row.Pics.MediaId();
        PrepareReadToEnd(InS);
        ClearLastError();
        Result := Row.Pics.ImportStream(InS, 'new', 'application/vnd.ms-word.document.macroEnabled.12');
        Obs := 'ret=' + IdKind(Result, Row.Pics.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaSetState(OldId);

        Assert.AreEqual(
            'ret=null err=MediaUnsupportedFormat/Microsoft Office document cannot be imported. File header i'
            + 's corrupt (MIME type: application/vnd.ms-word.document.macroEnabled.12. | field count=1 id=old '
            + 'member1 (size=14,text=old-content-12,mime=text/plain,desc=old)',
            Obs, 'Result, error and field after ImportStream');
    end;

    [Test]
    procedure Mime_End_Media_Empty_NoMime()
    // CLAIM: what the call returns, the last error and the field after ImportStream with this MIME type.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Obs: Text;
    begin
        Initialize();
        PrepareReadToEnd(InS);
        ClearLastError();
        Result := Row.Pic.ImportStream(InS, 'new', '');
        Obs := 'ret=' + IdKind(Result, Row.Pic.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaState(OldId);

        Assert.AreEqual(
            'ret=field-id err=ImageLoadError:Argument/The media object could not be loaded because it is not'
            + ' a valid image type, such as JPEG, GIF, or PNG. | field hasvalue=1 id=field-id (size=0,text=,mi'
            + 'me=application/octet-stream,desc=new)',
            Obs, 'Result, error and field after ImportStream');
    end;

    [Test]
    procedure Mime_End_MediaSet_Filled_NoMime()
    // CLAIM: what the call returns, the last error and the field after ImportStream with this MIME type.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Obs: Text;
    begin
        Initialize();
        Row.Pics.ImportStream(OldStream(), 'old', 'text/plain');
        OldId := Row.Pics.MediaId();
        PrepareReadToEnd(InS);
        ClearLastError();
        Result := Row.Pics.ImportStream(InS, 'new', '');
        Obs := 'ret=' + IdKind(Result, Row.Pics.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaSetState(OldId);

        Assert.AreEqual(
            'ret=old err=ImageLoadError:Argument/The media object could not be loaded because it is not a va'
            + 'lid image type, such as JPEG, GIF, or PNG. | field count=2 id=old member1 (size=14,text=old-con'
            + 'tent-12,mime=text/plain,desc=old) member2 (size=0,text=,mime=application/octet-stream,desc=new)',
            Obs, 'Result, error and field after ImportStream');
    end;

    [Test]
    procedure Mime_End_Media_Filled_PngDropped()
    // CLAIM: a statement of this MIME type raises this error when the source is read to its end.
    var
        InS: InStream;
        OldId: Guid;
    begin
        Initialize();
        Row.Pic.ImportStream(OldStream(), 'old', 'text/plain');
        OldId := Row.Pic.MediaId();
        PrepareReadToEnd(InS);
        ClearLastError();
        asserterror Row.Pic.ImportStream(InS, 'new', 'image/png');

        Assert.AreEqual(
            'The media object could not be loaded because it is not a valid image type, such as JPEG, GIF, o'
            + 'r PNG.',
            GetLastErrorText(), 'Error of ImportStream');
    end;

    [Test]
    procedure Mime_End_Media_Filled_DocxDropped()
    // CLAIM: a statement of this MIME type raises this error when the source is read to its end.
    var
        InS: InStream;
        OldId: Guid;
    begin
        Initialize();
        Row.Pic.ImportStream(OldStream(), 'old', 'text/plain');
        OldId := Row.Pic.MediaId();
        PrepareReadToEnd(InS);
        ClearLastError();
        asserterror Row.Pic.ImportStream(InS, 'new', 'application/vnd.openxmlformats-officedocument.wordprocessingml.document');

        Assert.AreEqual(
            'Microsoft Office document cannot be imported. File header is corrupt (MIME type: application/vn'
            + 'd.openxmlformats-officedocument.wordprocessingml.document.',
            GetLastErrorText(), 'Error of ImportStream');
    end;

    [Test]
    procedure Mime_End_Media_Filled_DotxDropped()
    // CLAIM: a statement of this MIME type raises this error when the source is read to its end.
    var
        InS: InStream;
        OldId: Guid;
    begin
        Initialize();
        Row.Pic.ImportStream(OldStream(), 'old', 'text/plain');
        OldId := Row.Pic.MediaId();
        PrepareReadToEnd(InS);
        ClearLastError();
        asserterror Row.Pic.ImportStream(InS, 'new', 'application/vnd.openxmlformats-officedocument.wordprocessingml.template');

        Assert.AreEqual(
            'Microsoft Office document cannot be imported. File header is corrupt (MIME type: application/vn'
            + 'd.openxmlformats-officedocument.wordprocessingml.template.',
            GetLastErrorText(), 'Error of ImportStream');
    end;

    [Test]
    procedure Mime_End_Media_Filled_DocmDropped()
    // CLAIM: a statement of this MIME type raises this error when the source is read to its end.
    var
        InS: InStream;
        OldId: Guid;
    begin
        Initialize();
        Row.Pic.ImportStream(OldStream(), 'old', 'text/plain');
        OldId := Row.Pic.MediaId();
        PrepareReadToEnd(InS);
        ClearLastError();
        asserterror Row.Pic.ImportStream(InS, 'new', 'application/vnd.ms-word.document.macroEnabled.12');

        Assert.AreEqual(
            'Microsoft Office document cannot be imported. File header is corrupt (MIME type: application/vn'
            + 'd.ms-word.document.macroEnabled.12.',
            GetLastErrorText(), 'Error of ImportStream');
    end;

    [Test]
    procedure Mime_End_Media_Filled_NoMimeDropped()
    // CLAIM: what the call returns, the last error and the field after ImportStream with this MIME type.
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
        Row.Pic.ImportStream(InS, 'new', '');
        Obs := 'ret=dropped';
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaState(OldId);

        Assert.AreEqual(
            'ret=dropped err=ImageLoadError:Argument/The media object could not be loaded because it is not '
            + 'a valid image type, such as JPEG, GIF, or PNG. | field hasvalue=1 id=field-id (size=0,text=,mim'
            + 'e=application/octet-stream,desc=new)',
            Obs, 'Result, error and field after ImportStream');
    end;

    [Test]
    procedure Mime_Empty_Media_Empty_Png()
    // CLAIM: what the call returns, the last error and the field after ImportStream with this MIME type.
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Obs: Text;
    begin
        Initialize();
        PrepareEmpty(InS);
        ClearLastError();
        Result := Row.Pic.ImportStream(InS, 'new', 'image/png');
        Obs := 'ret=' + IdKind(Result, Row.Pic.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaState(OldId);

        Assert.AreEqual(
            'ret=null err=EmptyMediaStream/Media object cannot be imported because the InStream object is em'
            + 'pty. | field hasvalue=0 id=null',
            Obs, 'Result, error and field after ImportStream');
    end;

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

    local procedure PrepareEmpty(var InS: InStream)
    begin
        Src.Source.CreateInStream(InS);
    end;

    local procedure PrepareUnread(var InS: InStream)
    var
        Out: OutStream;
    begin
        Src.Source.CreateOutStream(Out);
        Out.WriteText('0123456789');
        Src.Source.CreateInStream(InS);
    end;

    local procedure PreparePartlyRead(var InS: InStream)
    var
        Part: Text;
    begin
        PrepareUnread(InS);
        InS.ReadText(Part, 4);
    end;

    local procedure PrepareReadToEnd(var InS: InStream)
    var
        Part: Text;
    begin
        PrepareUnread(InS);
        InS.ReadText(Part);
    end;

    local procedure PrepareAtCutEnd(var InS: InStream)
    var
        Out: OutStream;
        SourceOut: OutStream;
        SourceIn: InStream;
        Part: Text;
    begin
        Cut.Source.CreateOutStream(Out);
        Out.WriteText('0123456789');
        Cut.Source.CreateInStream(InS);
        InS.ReadText(Part, 4);
        Src.Source.CreateOutStream(SourceOut);
        SourceOut.WriteText('WXYZ');
        Src.Source.CreateInStream(SourceIn);
        Cut.Source.CreateOutStream(Out);
        CopyStream(Out, SourceIn);
    end;

    local procedure StreamState(var InS: InStream): Text
    begin
        exit('pos=' + Format(InS.Position()) + ',len=' + Format(InS.Length()) + ',eos=' + Format(InS.EOS(), 0, 2));
    end;

    local procedure Rest(var InS: InStream): Text
    var
        Part: Text;
        N: Integer;
    begin
        N := InS.ReadText(Part);
        exit(Format(N) + ':' + Part);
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

    local procedure MediaSetState(OldId: Guid): Text
    var
        T: Text;
        i: Integer;
    begin
        T := 'count=' + Format(Row.Pics.Count()) + ' id=' + IdKind(Row.Pics.MediaId(), Row.Pics.MediaId(), OldId);
        for i := 1 to Row.Pics.Count() do
            T += ' member' + Format(i) + Content(Row.Pics.Item(i));
        exit(T);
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
}
