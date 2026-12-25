// Review round 8: row triggers on a list, the first call on a part, and New() on a page that denies it.
// Every expected text is the BC 28.5 result of the same steps on a standalone probe app.

// An entry the page itself holds on a List or Card with OnFindRecord/OnNextRecord: the rows the triggers serve decide.
codeunit 78657 "NB OVR Row Trigger Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Text;

    local procedure Data(Rows: Integer)
    var
        H: Record "NB OVO Head";
        L: Record "NB OVO Line";
        N: Integer;
        M: Integer;
    begin
        H.DeleteAll();
        L.DeleteAll();
        for N := 1 to Rows do begin
            H."No." := 'H' + Format(N);
            H.Note := '';
            H.Insert();
            for M := 1 to 3 + N mod 2 do begin
                L.Doc := H."No.";
                L.LineNo := M;
                L.T := Format(N) + Format(M);
                L.Insert();
            end;
        end;
        Log := '';
        Commit();
    end;

    local procedure Err(Tag: Text)
    var
        T: Text;
    begin
        case GetLastErrorCode() of
            '':
                T := CopyStr(GetLastErrorText(), 1, 60);
            'StringLengthExceeded':
                T := 'LEN';
            'DB:ClientInsertDenied':
                T := 'NOINS';
            'TestRowNotFound':
                T := 'ROW';
            else
                T := GetLastErrorCode() + '|' + CopyStr(GetLastErrorText(), 1, 70);
        end;
        Log += Tag + '{' + T + '} ';
        ClearLastError();
    end;

    local procedure Stored(Tag: Text)
    var
        H: Record "NB OVO Head";
    begin
        Log += Tag;
        if H.FindSet() then
            repeat
                Log += H."No." + '(' + H.Note + ')';
            until H.Next() = 0;
        Log += ' ';
    end;

    local procedure Expect(Expected: Text)
    begin
        if Log.TrimEnd() <> Expected then
            Error('what the test saw: <%1> expected <%2>', Log, Expected);
    end;

    [Test]
    procedure TrgBuf1_Next_long()
    var
        P: TestPage "NB OVR Buf1";
    begin
        Data(3);
        P.OpenEdit();
        Log += 'at=' + P."No.".Value() + ' ';
        ClearLastError();
        P.Note.SetValue('abcdefghijk');
        ClearLastError();
        Log += 'ret=' + Format(P.Next()) + ' ';
        Err('m');
        Stored('db=');
        Log += 'host=' + P."No.".Value() + '/' + P.Note.Value() + ' ';
        Err('h');
        asserterror begin
            P.Close;
            Error('P7OK');
        end;
        Err('close');
        Stored('end=');
        Expect('at=H1 ret=No m{LEN} db=H1()H2()H3() host=H1/abcdefghijk h{} close{Dialog|P7OK} end=H1()H2()H3()');
    end;

    [Test]
    procedure TrgBuf1_KeyOth_long()
    var
        P: TestPage "NB OVR Buf1";
    begin
        Data(3);
        P.OpenEdit();
        Log += 'at=' + P."No.".Value() + ' ';
        ClearLastError();
        P.Note.SetValue('abcdefghijk');
        ClearLastError();
        Log += 'ret=' + Format(P.GoToKey('H2')) + ' ';
        Err('m');
        Stored('db=');
        Log += 'host=' + P."No.".Value() + '/' + P.Note.Value() + ' ';
        Err('h');
        asserterror begin
            P.Close;
            Error('P7OK');
        end;
        Err('close');
        Stored('end=');
        Expect('at=H1 ret=No m{LEN} db=H1()H2()H3() host=H1/abcdefghijk h{} close{Dialog|P7OK} end=H1()H2()H3()');
    end;

    [Test]
    procedure TrgBufM_Next_long()
    var
        P: TestPage "NB OVR BufM";
    begin
        Data(1);
        P.OpenEdit();
        Log += 'at=' + P."No.".Value() + ' ';
        ClearLastError();
        P.Note.SetValue('abcdefghijk');
        ClearLastError();
        Log += 'ret=' + Format(P.Next()) + ' ';
        Err('m');
        Stored('db=');
        Log += 'host=' + P."No.".Value() + '/' + P.Note.Value() + ' ';
        Err('h');
        asserterror begin
            P.Close;
            Error('P7OK');
        end;
        Err('close');
        Stored('end=');
        Expect('at=H1 ret=No m{LEN} db=H1() host=H1/abcdefghijk h{} close{Dialog|P7OK} end=H1()');
    end;

    [Test]
    procedure TrgBufM_FFoth_long()
    var
        P: TestPage "NB OVR BufM";
    begin
        Data(1);
        P.OpenEdit();
        Log += 'at=' + P."No.".Value() + ' ';
        ClearLastError();
        P.Note.SetValue('abcdefghijk');
        ClearLastError();
        Log += 'ret=' + Format(P.FindFirstField(P."No.", 'H2')) + ' ';
        Err('m');
        Stored('db=');
        Log += 'host=' + P."No.".Value() + '/' + P.Note.Value() + ' ';
        Err('h');
        asserterror begin
            P.Close;
            Error('P7OK');
        end;
        Err('close');
        Stored('end=');
        Expect('at=H1 ret=No m{LEN} db=H1() host=H1/abcdefghijk h{} close{Dialog|P7OK} end=H1()');
    end;

    [Test]
    procedure TrgEndN_Next_long()
    var
        P: TestPage "NB OVR EndN";
    begin
        Data(3);
        P.OpenEdit();
        Log += 'at=' + P."No.".Value() + ' ';
        ClearLastError();
        P.Note.SetValue('abcdefghijk');
        ClearLastError();
        Log += 'ret=' + Format(P.Next()) + ' ';
        Err('m');
        Stored('db=');
        Log += 'host=' + P."No.".Value() + '/' + P.Note.Value() + ' ';
        Err('h');
        asserterror begin
            P.Close;
            Error('P7OK');
        end;
        Err('close');
        Stored('end=');
        Expect('at=H1 ret=No m{LEN} db=H1()H2()H3() host=H1/abcdefghijk h{} close{Dialog|P7OK} end=H1()H2()H3()');
    end;

    [Test]
    procedure TrgEndN_KeyOth_long()
    var
        P: TestPage "NB OVR EndN";
    begin
        Data(3);
        P.OpenEdit();
        Log += 'at=' + P."No.".Value() + ' ';
        ClearLastError();
        P.Note.SetValue('abcdefghijk');
        ClearLastError();
        Log += 'ret=' + Format(P.GoToKey('H2')) + ' ';
        Err('m');
        Stored('db=');
        Log += 'host=' + P."No.".Value() + '/' + P.Note.Value() + ' ';
        Err('h');
        asserterror begin
            P.Close;
            Error('P7OK');
        end;
        Err('close');
        Stored('end=');
        Expect('at=H1 ret=No m{LEN} db=H1()H2()H3() host=H1/abcdefghijk h{} close{Dialog|P7OK} end=H1()H2()H3()');
    end;

    [Test]
    procedure TrgSkip_Next_long()
    var
        P: TestPage "NB OVR Skip";
    begin
        Data(3);
        P.OpenEdit();
        Log += 'at=' + P."No.".Value() + ' ';
        ClearLastError();
        P.Note.SetValue('abcdefghijk');
        ClearLastError();
        Log += 'ret=' + Format(P.Next()) + ' ';
        Err('m');
        Stored('db=');
        Log += 'host=' + P."No.".Value() + '/' + P.Note.Value() + ' ';
        Err('h');
        asserterror begin
            P.Close;
            Error('P7OK');
        end;
        Err('close');
        Stored('end=');
        Expect('at=H1 ret=No m{LEN} db=H1()H2()H3() host=H1/abcdefghijk h{} close{Dialog|P7OK} end=H1()H2()H3()');
    end;

    [Test]
    procedure TrgBuf1NI_Next_long()
    var
        P: TestPage "NB OVR Buf1NI";
    begin
        Data(3);
        P.OpenEdit();
        Log += 'at=' + P."No.".Value() + ' ';
        ClearLastError();
        P.Note.SetValue('abcdefghijk');
        ClearLastError();
        Log += 'ret=' + Format(P.Next()) + ' ';
        Err('m');
        Stored('db=');
        Log += 'host=' + P."No.".Value() + '/' + P.Note.Value() + ' ';
        Err('h');
        asserterror begin
            P.Close;
            Error('P7OK');
        end;
        Err('close');
        Stored('end=');
        Expect('at=H1 ret=No m{} db=H1()H2()H3() host=H1/abcdefghijk h{} close{TestWrapped|The length of the string is 11, but it must be less than or equal to 1} end=H1()H2()H3()');
    end;

    [Test]
    procedure TrgBuf1NI_KeyOth_long()
    var
        P: TestPage "NB OVR Buf1NI";
    begin
        Data(3);
        P.OpenEdit();
        Log += 'at=' + P."No.".Value() + ' ';
        ClearLastError();
        P.Note.SetValue('abcdefghijk');
        ClearLastError();
        Log += 'ret=' + Format(P.GoToKey('H2')) + ' ';
        Err('m');
        Stored('db=');
        Log += 'host=' + P."No.".Value() + '/' + P.Note.Value() + ' ';
        Err('h');
        asserterror begin
            P.Close;
            Error('P7OK');
        end;
        Err('close');
        Stored('end=');
        Expect('at=H1 ret=No m{} db=H1()H2()H3() host=H1/abcdefghijk h{} close{TestWrapped|The length of the string is 11, but it must be less than or equal to 1} end=H1()H2()H3()');
    end;

    [Test]
    procedure TrgBufMNI_Next_long()
    var
        P: TestPage "NB OVR BufMNI";
    begin
        Data(1);
        P.OpenEdit();
        Log += 'at=' + P."No.".Value() + ' ';
        ClearLastError();
        P.Note.SetValue('abcdefghijk');
        ClearLastError();
        Log += 'ret=' + Format(P.Next()) + ' ';
        Err('m');
        Stored('db=');
        Log += 'host=' + P."No.".Value() + '/' + P.Note.Value() + ' ';
        Err('h');
        asserterror begin
            P.Close;
            Error('P7OK');
        end;
        Err('close');
        Stored('end=');
        Expect('at=H1 ret=No m{LEN} db=H1() host=H1/abcdefghijk h{} close{Dialog|P7OK} end=H1()');
    end;

    [Test]
    procedure TrgBufMNI_Last_long()
    var
        P: TestPage "NB OVR BufMNI";
    begin
        Data(1);
        P.OpenEdit();
        Log += 'at=' + P."No.".Value() + ' ';
        ClearLastError();
        P.Note.SetValue('abcdefghijk');
        ClearLastError();
        Log += 'ret=' + Format(P.Last()) + ' ';
        Err('m');
        Stored('db=');
        Log += 'host=' + P."No.".Value() + '/' + P.Note.Value() + ' ';
        Err('h');
        asserterror begin
            P.Close;
            Error('P7OK');
        end;
        Err('close');
        Stored('end=');
        Expect('at=H1 ret=Yes m{LEN} db=H1() host=H1/abcdefghijk h{} close{Dialog|P7OK} end=H1()');
    end;

    [Test]
    procedure TrgBuf1C_Next_long()
    var
        P: TestPage "NB OVR Buf1C";
    begin
        Data(3);
        P.OpenEdit();
        Log += 'at=' + P."No.".Value() + ' ';
        ClearLastError();
        P.Note.SetValue('abcdefghijk');
        ClearLastError();
        Log += 'ret=' + Format(P.Next()) + ' ';
        Err('m');
        Stored('db=');
        Log += 'host=' + P."No.".Value() + '/' + P.Note.Value() + ' ';
        Err('h');
        asserterror begin
            P.Close;
            Error('P7OK');
        end;
        Err('close');
        Stored('end=');
        Expect('at=H1 ret=No m{LEN} db=H1()H2()H3() host=H1/abcdefghijk h{} close{Dialog|P7OK} end=H1()H2()H3()');
    end;

    [Test]
    procedure TrgBuf1C_KeyOth_long()
    var
        P: TestPage "NB OVR Buf1C";
    begin
        Data(3);
        P.OpenEdit();
        Log += 'at=' + P."No.".Value() + ' ';
        ClearLastError();
        P.Note.SetValue('abcdefghijk');
        ClearLastError();
        Log += 'ret=' + Format(P.GoToKey('H2')) + ' ';
        Err('m');
        Stored('db=');
        Log += 'host=' + P."No.".Value() + '/' + P.Note.Value() + ' ';
        Err('h');
        asserterror begin
            P.Close;
            Error('P7OK');
        end;
        Err('close');
        Stored('end=');
        Expect('at=H1 ret=No m{LEN} db=H1()H2()H3() host=H1/abcdefghijk h{} close{Dialog|P7OK} end=H1()H2()H3()');
    end;
}

// The first call on a part while the host holds an entry: every link, several page types, a second part; a ConfirmationDialog keeps the entry.
codeunit 78658 "NB OVR Part Call Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Text;

    local procedure Data(Rows: Integer)
    var
        H: Record "NB OVO Head";
        L: Record "NB OVO Line";
        N: Integer;
        M: Integer;
    begin
        H.DeleteAll();
        L.DeleteAll();
        for N := 1 to Rows do begin
            H."No." := 'H' + Format(N);
            H.Note := '';
            H.Insert();
            for M := 1 to 3 + N mod 2 do begin
                L.Doc := H."No.";
                L.LineNo := M;
                L.T := Format(N) + Format(M);
                L.Insert();
            end;
        end;
        Log := '';
        Commit();
    end;

    local procedure Err(Tag: Text)
    var
        T: Text;
    begin
        case GetLastErrorCode() of
            '':
                T := CopyStr(GetLastErrorText(), 1, 60);
            'StringLengthExceeded':
                T := 'LEN';
            'DB:ClientInsertDenied':
                T := 'NOINS';
            'TestRowNotFound':
                T := 'ROW';
            else
                T := GetLastErrorCode() + '|' + CopyStr(GetLastErrorText(), 1, 70);
        end;
        Log += Tag + '{' + T + '} ';
        ClearLastError();
    end;

    local procedure Stored(Tag: Text)
    var
        H: Record "NB OVO Head";
    begin
        Log += Tag;
        if H.FindSet() then
            repeat
                Log += H."No." + '(' + H.Note + ')';
            until H.Next() = 0;
        Log += ' ';
    end;

    local procedure Expect(Expected: Text)
    begin
        if Log.TrimEnd() <> Expected then
            Error('what the test saw: <%1> expected <%2>', Log, Expected);
    end;

    [Test]
    procedure PartLC_FldL_Val_long()
    var
        P: TestPage "NB OVR FldL";
    begin
        Data(3);
        P.OpenEdit();
        Log += 'at=' + P."No.".Value() + ' ';
        ClearLastError();
        P.Note.SetValue('abcdefghijk');
        ClearLastError();
        Log += 'ret=' + Format(P.Lines.LineNo.Value()) + ' ';
        Err('m');
        Stored('db=');
        Log += 'host=' + P."No.".Value() + '/' + P.Note.Value() + ' ';
        Err('h');
        Log += 'line=' + P.Lines.LineNo.Value() + ' ';
        Err('r');
        asserterror begin
            P.Close;
            Error('P7OK');
        end;
        Err('close');
        Stored('end=');
        Expect('at=H1 ret=1 m{LEN} db=H1()H2()H3() host=H1/abcdefghijk h{} line=1 r{} close{Dialog|P7OK} end=H1()H2()H3()');
    end;

    [Test]
    procedure PartLC_FldL_Next_long()
    var
        P: TestPage "NB OVR FldL";
    begin
        Data(3);
        P.OpenEdit();
        Log += 'at=' + P."No.".Value() + ' ';
        ClearLastError();
        P.Note.SetValue('abcdefghijk');
        ClearLastError();
        Log += 'ret=' + Format(P.Lines.Next()) + ' ';
        Err('m');
        Stored('db=');
        Log += 'host=' + P."No.".Value() + '/' + P.Note.Value() + ' ';
        Err('h');
        Log += 'line=' + P.Lines.LineNo.Value() + ' ';
        Err('r');
        asserterror begin
            P.Close;
            Error('P7OK');
        end;
        Err('close');
        Stored('end=');
        Expect('at=H1 ret=Yes m{LEN} db=H1()H2()H3() host=H1/abcdefghijk h{} line=2 r{} close{Dialog|P7OK} end=H1()H2()H3()');
    end;

    [Test]
    procedure PartLC_NoLL_Val_long()
    var
        P: TestPage "NB OVR NoLL";
    begin
        Data(3);
        P.OpenEdit();
        Log += 'at=' + P."No.".Value() + ' ';
        ClearLastError();
        P.Note.SetValue('abcdefghijk');
        ClearLastError();
        Log += 'ret=' + Format(P.Lines.LineNo.Value()) + ' ';
        Err('m');
        Stored('db=');
        Log += 'host=' + P."No.".Value() + '/' + P.Note.Value() + ' ';
        Err('h');
        Log += 'line=' + P.Lines.LineNo.Value() + ' ';
        Err('r');
        asserterror begin
            P.Close;
            Error('P7OK');
        end;
        Err('close');
        Stored('end=');
        Expect('at=H1 ret=1 m{LEN} db=H1()H2()H3() host=H1/abcdefghijk h{} line=1 r{} close{Dialog|P7OK} end=H1()H2()H3()');
    end;

    [Test]
    procedure PartLC_CstL_Val_long()
    var
        P: TestPage "NB OVR CstL";
    begin
        Data(3);
        P.OpenEdit();
        Log += 'at=' + P."No.".Value() + ' ';
        ClearLastError();
        P.Note.SetValue('abcdefghijk');
        ClearLastError();
        Log += 'ret=' + Format(P.Lines.LineNo.Value()) + ' ';
        Err('m');
        Stored('db=');
        Log += 'host=' + P."No.".Value() + '/' + P.Note.Value() + ' ';
        Err('h');
        Log += 'line=' + P.Lines.LineNo.Value() + ' ';
        Err('r');
        asserterror begin
            P.Close;
            Error('P7OK');
        end;
        Err('close');
        Stored('end=');
        Expect('at=H1 ret=1 m{LEN} db=H1()H2()H3() host=H1/abcdefghijk h{} line=1 r{} close{Dialog|P7OK} end=H1()H2()H3()');
    end;

    [Test]
    procedure PartLC_FldC_Val_long()
    var
        P: TestPage "NB OVR FldC";
    begin
        Data(3);
        P.OpenEdit();
        Log += 'at=' + P."No.".Value() + ' ';
        ClearLastError();
        P.Note.SetValue('abcdefghijk');
        ClearLastError();
        Log += 'ret=' + Format(P.Lines.LineNo.Value()) + ' ';
        Err('m');
        Stored('db=');
        Log += 'host=' + P."No.".Value() + '/' + P.Note.Value() + ' ';
        Err('h');
        Log += 'line=' + P.Lines.LineNo.Value() + ' ';
        Err('r');
        asserterror begin
            P.Close;
            Error('P7OK');
        end;
        Err('close');
        Stored('end=');
        Expect('at=H1 ret=1 m{LEN} db=H1()H2()H3() host=H1/abcdefghijk h{} line=1 r{} close{Dialog|P7OK} end=H1()H2()H3()');
    end;

    [Test]
    procedure PartOth_FldD_Next_long()
    var
        P: TestPage "NB OVR FldD";
    begin
        Data(3);
        P.OpenEdit();
        Log += 'at=' + P."No.".Value() + ' ';
        ClearLastError();
        P.Note.SetValue('abcdefghijk');
        ClearLastError();
        Log += 'ret=' + Format(P.Lines.Next()) + ' ';
        Err('m');
        Stored('db=');
        Log += 'host=' + P."No.".Value() + '/' + P.Note.Value() + ' ';
        Err('h');
        Log += 'line=' + P.Lines.LineNo.Value() + ' ';
        Err('r');
        asserterror begin
            P.Close;
            Error('P7OK');
        end;
        Err('close');
        Stored('end=');
        Expect('at=H1 ret=Yes m{LEN} db=H1()H2()H3() host=H1/abcdefghijk h{} line=2 r{} close{Dialog|P7OK} end=H1()H2()H3()');
    end;

    [Test]
    procedure PartOth_FldSD_Val_long()
    var
        P: TestPage "NB OVR FldSD";
    begin
        Data(3);
        P.OpenEdit();
        Log += 'at=' + P."No.".Value() + ' ';
        ClearLastError();
        P.Note.SetValue('abcdefghijk');
        ClearLastError();
        Log += 'ret=' + Format(P.Lines.LineNo.Value()) + ' ';
        Err('m');
        Stored('db=');
        Log += 'host=' + P."No.".Value() + '/' + P.Note.Value() + ' ';
        Err('h');
        Log += 'line=' + P.Lines.LineNo.Value() + ' ';
        Err('r');
        asserterror begin
            P.Close;
            Error('P7OK');
        end;
        Err('close');
        Stored('end=');
        Expect('at=H1 ret=1 m{LEN} db=H1()H2()H3() host=H1/abcdefghijk h{} line=1 r{} close{Dialog|P7OK} end=H1()H2()H3()');
    end;

    [Test]
    procedure PartOth_FldNP_New_long()
    var
        P: TestPage "NB OVR FldNP";
    begin
        Data(3);
        P.OpenEdit();
        Log += 'at=' + P."No.".Value() + ' ';
        ClearLastError();
        P.Note.SetValue('abcdefghijk');
        ClearLastError();
        P.Lines.New();
        Err('m');
        Stored('db=');
        Log += 'host=' + P."No.".Value() + '/' + P.Note.Value() + ' ';
        Err('h');
        Log += 'line=' + P.Lines.LineNo.Value() + ' ';
        Err('r');
        asserterror begin
            P.Close;
            Error('P7OK');
        end;
        Err('close');
        Stored('end=');
        Expect('at=H1 m{LEN} db=H1()H2()H3() host=H1/abcdefghijk h{} line=0 r{} close{Dialog|P7OK} end=H1()H2()H3()');
    end;

    [Test]
    procedure PartOth_FldCD_Val_long()
    var
        P: TestPage "NB OVR FldCD";
    begin
        Data(3);
        P.OpenEdit();
        Log += 'at=' + P."No.".Value() + ' ';
        ClearLastError();
        P.Note.SetValue('abcdefghijk');
        ClearLastError();
        Log += 'ret=' + Format(P.Lines.LineNo.Value()) + ' ';
        Err('m');
        Stored('db=');
        Log += 'host=' + P."No.".Value() + '/' + P.Note.Value() + ' ';
        Err('h');
        Log += 'line=' + P.Lines.LineNo.Value() + ' ';
        Err('r');
        asserterror begin
            P.Close;
            Error('P7OK');
        end;
        Err('close');
        Stored('end=');
        Expect('at=H1 ret=1 m{} db=H1()H2()H3() host=H1/abcdefghijk h{} line=1 r{} close{TestWrapped|One or more errors occurred while closing the page.\\The length of the} end=H1()H2()H3()');
    end;

    [Test]
    procedure PartTmp_TmpL_Val_long()
    var
        P: TestPage "NB OVR TmpL";
    begin
        Data(3);
        P.OpenEdit();
        Log += 'at=' + P."No.".Value() + ' ';
        ClearLastError();
        P.Note.SetValue('abcdefghijk');
        ClearLastError();
        Log += 'ret=' + Format(P.Lines.LineNo.Value()) + ' ';
        Err('m');
        Stored('db=');
        Log += 'host=' + P."No.".Value() + '/' + P.Note.Value() + ' ';
        Err('h');
        Log += 'line=' + P.Lines.LineNo.Value() + ' ';
        Err('r');
        asserterror begin
            P.Close;
            Error('P7OK');
        end;
        Err('close');
        Stored('end=');
        Expect('at=H1 ret=1 m{LEN} db=H1()H2()H3() host=H1/abcdefghijk h{} line=1 r{} close{Dialog|P7OK} end=H1()H2()H3()');
    end;

    [Test]
    procedure TwoLC_L_V1SV2_long()
    var
        P: TestPage "NB OVR TwoL";
    begin
        Data(3);
        P.OpenEdit();
        Log += 'at=' + P."No.".Value() + ' ';
        ClearLastError();
        Log += 'ret=' + Format(P.Lines.LineNo.Value()) + ' ';
        Err('m');
        P.Note.SetValue('abcdefghijk');
        ClearLastError();
        Log += 'ret=' + Format(P.Lines2.LineNo.Value()) + ' ';
        Err('m');
        Stored('db=');
        Log += 'host=' + P."No.".Value() + '/' + P.Note.Value() + ' ';
        Err('h');
        asserterror begin
            P.Close;
            Error('P7OK');
        end;
        Err('close');
        Stored('end=');
        Expect('at=H1 ret=1 m{} ret=1 m{LEN} db=H1()H2()H3() host=H1/abcdefghijk h{} close{Dialog|P7OK} end=H1()H2()H3()');
    end;
}

// New() where InsertAllowed is false with an entry held: the denial, and the entry stays.
codeunit 78659 "NB OVR New Denied Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Text;

    local procedure Data(Rows: Integer)
    var
        H: Record "NB OVO Head";
        L: Record "NB OVO Line";
        N: Integer;
        M: Integer;
    begin
        H.DeleteAll();
        L.DeleteAll();
        for N := 1 to Rows do begin
            H."No." := 'H' + Format(N);
            H.Note := '';
            H.Insert();
            for M := 1 to 3 + N mod 2 do begin
                L.Doc := H."No.";
                L.LineNo := M;
                L.T := Format(N) + Format(M);
                L.Insert();
            end;
        end;
        Log := '';
        Commit();
    end;

    local procedure Err(Tag: Text)
    var
        T: Text;
    begin
        case GetLastErrorCode() of
            '':
                T := CopyStr(GetLastErrorText(), 1, 60);
            'StringLengthExceeded':
                T := 'LEN';
            'DB:ClientInsertDenied':
                T := 'NOINS';
            'TestRowNotFound':
                T := 'ROW';
            else
                T := GetLastErrorCode() + '|' + CopyStr(GetLastErrorText(), 1, 70);
        end;
        Log += Tag + '{' + T + '} ';
        ClearLastError();
    end;

    local procedure Lines(Tag: Text)
    var
        L: Record "NB OVO Line";
    begin
        Log += Tag;
        L.SetRange(Doc, 'H1');
        if L.FindSet() then
            repeat
                Log += Format(L.LineNo) + '(' + L.T + ')';
            until L.Next() = 0;
        Log += ' ';
    end;

    local procedure Stored(Tag: Text)
    var
        H: Record "NB OVO Head";
    begin
        Log += Tag;
        if H.FindSet() then
            repeat
                Log += H."No." + '(' + H.Note + ')';
            until H.Next() = 0;
        Log += ' ';
    end;

    local procedure Expect(Expected: Text)
    begin
        if Log.TrimEnd() <> Expected then
            Error('what the test saw: <%1> expected <%2>', Log, Expected);
    end;

    [Test]
    procedure NiLC_L3_New_long()
    var
        P: TestPage "NB OVR NIL";
    begin
        Data(3);
        P.OpenEdit();
        Log += 'at=' + P."No.".Value() + ' ';
        ClearLastError();
        asserterror begin
            P.Note.SetValue('abcdefghijk');
            Err('Long');
            Error('P7OK');
        end;
        Err('r');
        asserterror begin
            P.New();
            Err('New');
            Error('P7OK');
        end;
        Err('r');
        Stored('db=');
        asserterror begin
            Log += 'host=' + P."No.".Value() + '/' + P.Note.Value() + ' ';
            Error('P7OK');
        end;
        Err('h');
        asserterror begin
            P.Close();
            Error('P7OK');
        end;
        Err('close');
        Stored('end=');
        Expect('at=H1 Long{} r{Dialog|P7OK} r{NOINS} db=H1()H2()H3() host=H1/abcdefghijk h{Dialog|P7OK} close{TestWrapped|The length of the string is 11, but it must be less than or equal to 1} end=H1()H2()H3()');
    end;

    [Test]
    procedure NiLC_C3_New_long()
    var
        P: TestPage "NB OVR NIC";
    begin
        Data(3);
        P.OpenEdit();
        Log += 'at=' + P."No.".Value() + ' ';
        ClearLastError();
        asserterror begin
            P.Note.SetValue('abcdefghijk');
            Err('Long');
            Error('P7OK');
        end;
        Err('r');
        asserterror begin
            P.New();
            Err('New');
            Error('P7OK');
        end;
        Err('r');
        Stored('db=');
        asserterror begin
            Log += 'host=' + P."No.".Value() + '/' + P.Note.Value() + ' ';
            Error('P7OK');
        end;
        Err('h');
        asserterror begin
            P.Close();
            Error('P7OK');
        end;
        Err('close');
        Stored('end=');
        Expect('at=H1 Long{} r{Dialog|P7OK} r{NOINS} db=H1()H2()H3() host=H1/abcdefghijk h{Dialog|P7OK} close{TestWrapped|The length of the string is 11, but it must be less than or equal to 1} end=H1()H2()H3()');
    end;

    [Test]
    procedure NiLC_CD3_New_long()
    var
        P: TestPage "NB OVR NICD";
    begin
        Data(3);
        P.OpenEdit();
        Log += 'at=' + P."No.".Value() + ' ';
        ClearLastError();
        asserterror begin
            P.Note.SetValue('abcdefghijk');
            Err('Long');
            Error('P7OK');
        end;
        Err('r');
        asserterror begin
            P.New();
            Err('New');
            Error('P7OK');
        end;
        Err('r');
        Stored('db=');
        asserterror begin
            Log += 'host=' + P."No.".Value() + '/' + P.Note.Value() + ' ';
            Error('P7OK');
        end;
        Err('h');
        asserterror begin
            P.Close();
            Error('P7OK');
        end;
        Err('close');
        Stored('end=');
        Expect('at=H1 Long{} r{Dialog|P7OK} r{NOINS} db=H1()H2()H3() host=H1/abcdefghijk h{Dialog|P7OK} close{TestWrapped|One or more errors occurred while closing the page.\\The length of the} end=H1()H2()H3()');
    end;

    [Test]
    procedure PartOwn_PNI_PNew_plong_none()
    var
        P: TestPage "NB OVR PNI";
    begin
        Data(3);
        P.OpenEdit();
        Log += 'at=' + P."No.".Value() + ' ';
        ClearLastError();
        asserterror begin
            P.Lines.T.SetValue('abc');
            Err('PLong');
            Error('P7OK');
        end;
        Err('r');
        asserterror begin
            P.Lines.New();
            Err('PNew');
            Error('P7OK');
        end;
        Err('r');
        Stored('db=');
        Lines('lines=');
        asserterror begin
            Log += 'host=' + P."No.".Value() + '/' + P.Note.Value() + ' ';
            Error('P7OK');
        end;
        Err('h');
        asserterror begin
            P.Close();
            Error('P7OK');
        end;
        Err('close');
        Stored('end=');
        Lines('lines=');
        Expect('at=H1 PLong{} r{Dialog|P7OK} r{NOINS} db=H1()H2()H3() lines=1(11)2(12)3(13)4(14) host=H1/ h{Dialog|P7OK} close{TestWrapped|The length of the string is 3, but it must be less than or equal to 2 } end=H1()H2()H3() lines=1(11)2(12)3(13)4(14)');
    end;
}

page 78660 "NB OVR Buf1"
{
    PageType = List;
    SourceTable = "NB OVO Head";
    ApplicationArea = All;
    
    layout { area(Content) { repeater(G) { field("No."; Rec."No.") { ApplicationArea = All; } field(Note; Rec.Note) { ApplicationArea = All; } }  } }

    trigger OnOpenPage()
    var
        N: Integer;
    begin
        for N := 1 to 1 do begin
            Buf."No." := 'H' + Format(N);
            Buf.Note := 'b' + Format(N);
            Buf.Insert();
        end;
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        Buf.Copy(Rec);
        if not Buf.Find(Which) then
            exit(false);
        Rec := Buf;
        exit(true);
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        N: Integer;
        I: Integer;
        C: Record "NB OVO Head";
    begin
        Buf.Copy(Rec);
        N := Buf.Next(Steps);
        if N <> 0 then
            Rec := Buf;
        exit(N);
    end;

    var
        Buf: Record "NB OVO Head" temporary;
}

page 78661 "NB OVR BufM"
{
    PageType = List;
    SourceTable = "NB OVO Head";
    ApplicationArea = All;
    
    layout { area(Content) { repeater(G) { field("No."; Rec."No.") { ApplicationArea = All; } field(Note; Rec.Note) { ApplicationArea = All; } }  } }

    trigger OnOpenPage()
    var
        N: Integer;
    begin
        for N := 1 to 3 do begin
            Buf."No." := 'H' + Format(N);
            Buf.Note := 'b' + Format(N);
            Buf.Insert();
        end;
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        Buf.Copy(Rec);
        if not Buf.Find(Which) then
            exit(false);
        Rec := Buf;
        exit(true);
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        N: Integer;
        I: Integer;
        C: Record "NB OVO Head";
    begin
        Buf.Copy(Rec);
        N := Buf.Next(Steps);
        if N <> 0 then
            Rec := Buf;
        exit(N);
    end;

    var
        Buf: Record "NB OVO Head" temporary;
}

page 78662 "NB OVR EndN"
{
    PageType = List;
    SourceTable = "NB OVO Head";
    ApplicationArea = All;
    
    layout { area(Content) { repeater(G) { field("No."; Rec."No.") { ApplicationArea = All; } field(Note; Rec.Note) { ApplicationArea = All; } }  } }

    trigger OnNextRecord(Steps: Integer): Integer
    var
        N: Integer;
        I: Integer;
        C: Record "NB OVO Head";
    begin
        exit(0);
    end;
}

page 78663 "NB OVR Skip"
{
    PageType = List;
    SourceTable = "NB OVO Head";
    ApplicationArea = All;
    
    layout { area(Content) { repeater(G) { field("No."; Rec."No.") { ApplicationArea = All; } field(Note; Rec.Note) { ApplicationArea = All; } }  } }

    trigger OnNextRecord(Steps: Integer): Integer
    var
        N: Integer;
        I: Integer;
        C: Record "NB OVO Head";
    begin
        C.Copy(Rec);
        for I := 1 to Abs(Steps) do begin
            if Abs(C.Next(2 * Steps div Abs(Steps))) <> 2 then
                exit(N);
            Rec := C;
            N += Steps div Abs(Steps);
        end;
        exit(N);
    end;
}

page 78664 "NB OVR Buf1NI"
{
    PageType = List;
    SourceTable = "NB OVO Head";
    ApplicationArea = All;
    InsertAllowed = false;
    layout { area(Content) { repeater(G) { field("No."; Rec."No.") { ApplicationArea = All; } field(Note; Rec.Note) { ApplicationArea = All; } }  } }

    trigger OnOpenPage()
    var
        N: Integer;
    begin
        for N := 1 to 1 do begin
            Buf."No." := 'H' + Format(N);
            Buf.Note := 'b' + Format(N);
            Buf.Insert();
        end;
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        Buf.Copy(Rec);
        if not Buf.Find(Which) then
            exit(false);
        Rec := Buf;
        exit(true);
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        N: Integer;
        I: Integer;
        C: Record "NB OVO Head";
    begin
        Buf.Copy(Rec);
        N := Buf.Next(Steps);
        if N <> 0 then
            Rec := Buf;
        exit(N);
    end;

    var
        Buf: Record "NB OVO Head" temporary;
}

page 78665 "NB OVR BufMNI"
{
    PageType = List;
    SourceTable = "NB OVO Head";
    ApplicationArea = All;
    InsertAllowed = false;
    layout { area(Content) { repeater(G) { field("No."; Rec."No.") { ApplicationArea = All; } field(Note; Rec.Note) { ApplicationArea = All; } }  } }

    trigger OnOpenPage()
    var
        N: Integer;
    begin
        for N := 1 to 3 do begin
            Buf."No." := 'H' + Format(N);
            Buf.Note := 'b' + Format(N);
            Buf.Insert();
        end;
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        Buf.Copy(Rec);
        if not Buf.Find(Which) then
            exit(false);
        Rec := Buf;
        exit(true);
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        N: Integer;
        I: Integer;
        C: Record "NB OVO Head";
    begin
        Buf.Copy(Rec);
        N := Buf.Next(Steps);
        if N <> 0 then
            Rec := Buf;
        exit(N);
    end;

    var
        Buf: Record "NB OVO Head" temporary;
}

page 78666 "NB OVR Buf1C"
{
    PageType = Card;
    SourceTable = "NB OVO Head";
    ApplicationArea = All;
    
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } field(Note; Rec.Note) { ApplicationArea = All; }  } }

    trigger OnOpenPage()
    var
        N: Integer;
    begin
        for N := 1 to 1 do begin
            Buf."No." := 'H' + Format(N);
            Buf.Note := 'b' + Format(N);
            Buf.Insert();
        end;
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        Buf.Copy(Rec);
        if not Buf.Find(Which) then
            exit(false);
        Rec := Buf;
        exit(true);
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        N: Integer;
        I: Integer;
        C: Record "NB OVO Head";
    begin
        Buf.Copy(Rec);
        N := Buf.Next(Steps);
        if N <> 0 then
            Rec := Buf;
        exit(N);
    end;

    var
        Buf: Record "NB OVO Head" temporary;
}

page 78667 "NB OVR FldL"
{
    PageType = List;
    SourceTable = "NB OVO Head";
    ApplicationArea = All;
    
    layout { area(Content) { repeater(G) { field("No."; Rec."No.") { ApplicationArea = All; } field(Note; Rec.Note) { ApplicationArea = All; } } part(Lines; "NB OVO Lines") { ApplicationArea = All; SubPageLink = Doc = field("No."); }  } }
}

page 78668 "NB OVR NoLL"
{
    PageType = List;
    SourceTable = "NB OVO Head";
    ApplicationArea = All;
    
    layout { area(Content) { repeater(G) { field("No."; Rec."No.") { ApplicationArea = All; } field(Note; Rec.Note) { ApplicationArea = All; } } part(Lines; "NB OVO Lines") { ApplicationArea = All;  }  } }
}

page 78669 "NB OVR CstL"
{
    PageType = List;
    SourceTable = "NB OVO Head";
    ApplicationArea = All;
    
    layout { area(Content) { repeater(G) { field("No."; Rec."No.") { ApplicationArea = All; } field(Note; Rec.Note) { ApplicationArea = All; } } part(Lines; "NB OVO Lines") { ApplicationArea = All; SubPageLink = Doc = const('H1'); }  } }
}

page 78670 "NB OVR FldC"
{
    PageType = Card;
    SourceTable = "NB OVO Head";
    ApplicationArea = All;
    
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } field(Note; Rec.Note) { ApplicationArea = All; } part(Lines; "NB OVO Lines") { ApplicationArea = All; SubPageLink = Doc = field("No."); }  } }
}

page 78671 "NB OVR FldD"
{
    PageType = Document;
    SourceTable = "NB OVO Head";
    ApplicationArea = All;
    
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } field(Note; Rec.Note) { ApplicationArea = All; } part(Lines; "NB OVO Lines") { ApplicationArea = All; SubPageLink = Doc = field("No."); }  } }
}

page 78672 "NB OVR FldSD"
{
    PageType = StandardDialog;
    SourceTable = "NB OVO Head";
    ApplicationArea = All;
    
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } field(Note; Rec.Note) { ApplicationArea = All; } part(Lines; "NB OVO Lines") { ApplicationArea = All; SubPageLink = Doc = field("No."); }  } }
}

page 78673 "NB OVR FldNP"
{
    PageType = NavigatePage;
    SourceTable = "NB OVO Head";
    ApplicationArea = All;
    
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } field(Note; Rec.Note) { ApplicationArea = All; } part(Lines; "NB OVO Lines") { ApplicationArea = All; SubPageLink = Doc = field("No."); }  } }
}

page 78674 "NB OVR FldCD"
{
    PageType = ConfirmationDialog;
    SourceTable = "NB OVO Head";
    ApplicationArea = All;
    
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } field(Note; Rec.Note) { ApplicationArea = All; } part(Lines; "NB OVO Lines") { ApplicationArea = All; SubPageLink = Doc = field("No."); }  } }
}

page 78675 "NB OVR TmpL"
{
    PageType = List;
    SourceTable = "NB OVO Head";
    ApplicationArea = All;
    SourceTableTemporary = true;
    layout { area(Content) { repeater(G) { field("No."; Rec."No.") { ApplicationArea = All; } field(Note; Rec.Note) { ApplicationArea = All; } } part(Lines; "NB OVO Lines") { ApplicationArea = All; SubPageLink = Doc = field("No."); }  } }

    trigger OnOpenPage()
    var
        N: Integer;
    begin
        for N := 1 to 3 do begin
            Rec."No." := 'H' + Format(N);
            Rec.Insert();
        end;
        Rec.FindFirst();
    end;
}

page 78676 "NB OVR TwoL"
{
    PageType = List;
    SourceTable = "NB OVO Head";
    ApplicationArea = All;
    
    layout { area(Content) { repeater(G) { field("No."; Rec."No.") { ApplicationArea = All; } field(Note; Rec.Note) { ApplicationArea = All; } } part(Lines; "NB OVO Lines") { ApplicationArea = All; SubPageLink = Doc = field("No."); } part(Lines2; "NB OVO Lines") { ApplicationArea = All; SubPageLink = Doc = field("No."); }  } }
}

page 78677 "NB OVR NIL"
{
    PageType = List;
    SourceTable = "NB OVO Head";
    ApplicationArea = All;
    InsertAllowed = false;
    layout { area(Content) { repeater(G) { field("No."; Rec."No.") { ApplicationArea = All; } field(Note; Rec.Note) { ApplicationArea = All; } }  } }
}

page 78678 "NB OVR NIC"
{
    PageType = Card;
    SourceTable = "NB OVO Head";
    ApplicationArea = All;
    InsertAllowed = false;
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } field(Note; Rec.Note) { ApplicationArea = All; }  } }
}

page 78679 "NB OVR NICD"
{
    PageType = ConfirmationDialog;
    SourceTable = "NB OVO Head";
    ApplicationArea = All;
    InsertAllowed = false;
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } field(Note; Rec.Note) { ApplicationArea = All; }  } }
}

page 78680 "NB OVR PNI"
{
    PageType = Card;
    SourceTable = "NB OVO Head";
    ApplicationArea = All;
    
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } field(Note; Rec.Note) { ApplicationArea = All; } part(Lines; "NB OVR LinesNI") { ApplicationArea = All; SubPageLink = Doc = field("No."); } } }
}

page 78681 "NB OVR LinesNI"
{
    PageType = ListPart;
    SourceTable = "NB OVO Line";
    InsertAllowed = false;
    ApplicationArea = All;
    layout { area(Content) { repeater(G) { field(LineNo; Rec.LineNo) { ApplicationArea = All; } field(T; Rec.T) { ApplicationArea = All; } } } }
}
