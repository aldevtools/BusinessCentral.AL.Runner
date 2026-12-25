// The page itself holds the entry: the first call on its part ("LT OVN Part Call Tests"), FindFirstField on the row it stands on
// ("LT OVN Own Find Tests"), a call that finds nothing with its answer unused and Next() on the last line of the part ("LT OVN Miss Tests").

codeunit 78650 "NB OVO Own Entry Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Text;

    local procedure Data(Rows: Integer; Notes: Boolean)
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
            if Notes then
                H.Note := 'n' + Format(N);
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
    begin
        Log += Tag + '={' + GetLastErrorCode() + '|' + Short(GetLastErrorText()) + '} ';
        ClearLastError();
    end;

    local procedure Stored()
    var
        L: Record "NB OVO Line";
        H: Record "NB OVO Head";
    begin
        if H.FindSet() then
            repeat
                Log += H."No." + '(' + H.Note + ')';
            until H.Next() = 0;
        L.SetRange(Doc, 'H1');
        if L.FindSet() then
            repeat
                Log += L.Doc + '.' + Format(L.LineNo) + '=' + L.T + ';';
            until L.Next() = 0;
    end;

    local procedure Short(Message: Text): Text
    begin
        exit(Message.Replace('The length of the string is 11, but it must be less than or equal to 10 characters. Value: abcdefghijk', 'LEN')
            .Replace('The length of the string is 11, but it must be less than or equal to 10 characters. Value: 12345678901', 'LEN'));
    end;

    local procedure Expect(Expected: Text)
    begin
        if Log.TrimEnd() <> Expected then
            Error('what the test saw: <%1> expected <%2>', Log, Expected);
    end;

    [Test]
    procedure PCallL_New_R()
    var
        P: TestPage "NB OVO List";
    begin
        Data(3, false);
        P.OpenEdit();
        P.GoToKey('H1');
        P.Note.SetValue('abcdefghijk');
        ClearLastError();
        asserterror P.Lines.New();
        if (GetLastErrorCode() <> 'DB:ClientInsertDenied') or not GetLastErrorText().StartsWith('New method failed because Insert is not allowed.') then
            Error('raised: %1 %2', GetLastErrorCode(), GetLastErrorText());
    end;

    [Test]
    procedure PCallL_Last_R()
    var
        P: TestPage "NB OVO List";
    begin
        Data(3, false);
        P.OpenEdit();
        P.GoToKey('H1');
        P.Note.SetValue('abcdefghijk');
        ClearLastError();
        Log += 'ret=' + Format(P.Lines.Last()) + ' ';
        Err('move');
        Log += 'host=' + P."No.".Value() + ' note=' + P.Note.Value() + ' ';
        Err('hread');
        Log += 'line=' + P.Lines.LineNo.Value() + '/' + P.Lines.T.Value() + ' ';
        Err('read');
        asserterror begin
            P.Close();
            Error('P7OK');
        end;
        Err(' close');
        Stored();
        Expect('ret=Yes move={StringLengthExceeded|LEN} host=H1 note=abcdefghijk hread={|} line=4/14 read={|}  close={Dialog|P7OK} H1()H2()H3()H1.1=11;H1.2=12;H1.3=13;H1.4=14;');
    end;

    [Test]
    procedure PCallL_KeyHit_R()
    var
        P: TestPage "NB OVO List";
    begin
        Data(3, false);
        P.OpenEdit();
        P.GoToKey('H1');
        P.Note.SetValue('abcdefghijk');
        ClearLastError();
        Log += 'ret=' + Format(P.Lines.GoToKey('H1', 2)) + ' ';
        Err('move');
        Log += 'host=' + P."No.".Value() + ' note=' + P.Note.Value() + ' ';
        Err('hread');
        Log += 'line=' + P.Lines.LineNo.Value() + '/' + P.Lines.T.Value() + ' ';
        Err('read');
        asserterror begin
            P.Close();
            Error('P7OK');
        end;
        Err(' close');
        Stored();
        Expect('ret=Yes move={StringLengthExceeded|LEN} host=H1 note=abcdefghijk hread={|} line=2/12 read={|}  close={Dialog|P7OK} H1()H2()H3()H1.1=11;H1.2=12;H1.3=13;H1.4=14;');
    end;

    [Test]
    procedure PCallL_FF_R()
    var
        P: TestPage "NB OVO List";
    begin
        Data(3, false);
        P.OpenEdit();
        P.GoToKey('H1');
        P.Note.SetValue('abcdefghijk');
        ClearLastError();
        Log += 'ret=' + Format(P.Lines.FindFirstField(P.Lines.LineNo, 2)) + ' ';
        Err('move');
        Log += 'host=' + P."No.".Value() + ' note=' + P.Note.Value() + ' ';
        Err('hread');
        Log += 'line=' + P.Lines.LineNo.Value() + '/' + P.Lines.T.Value() + ' ';
        Err('read');
        asserterror begin
            P.Close();
            Error('P7OK');
        end;
        Err(' close');
        Stored();
        Expect('ret=Yes move={StringLengthExceeded|LEN} host=H1 note=abcdefghijk hread={|} line=2/12 read={|}  close={Dialog|P7OK} H1()H2()H3()H1.1=11;H1.2=12;H1.3=13;H1.4=14;');
    end;

    [Test]
    procedure PCallL_SetFlt_R()
    var
        P: TestPage "NB OVO List";
    begin
        Data(3, false);
        P.OpenEdit();
        P.GoToKey('H1');
        P.Note.SetValue('abcdefghijk');
        ClearLastError();
        P.Lines.Filter.SetFilter(LineNo, '2');
        Err('move');
        Log += 'host=' + P."No.".Value() + ' note=' + P.Note.Value() + ' ';
        Err('hread');
        Log += 'line=' + P.Lines.LineNo.Value() + '/' + P.Lines.T.Value() + ' ';
        Err('read');
        asserterror begin
            P.Close();
            Error('P7OK');
        end;
        Err(' close');
        Stored();
        Expect('move={StringLengthExceeded|LEN} host=H1 note=abcdefghijk hread={|} line=2/12 read={|}  close={Dialog|P7OK} H1()H2()H3()H1.1=11;H1.2=12;H1.3=13;H1.4=14;');
    end;

    [Test]
    procedure PCallL_fEdt_R()
    var
        P: TestPage "NB OVO List";
    begin
        Data(3, false);
        P.OpenEdit();
        P.GoToKey('H1');
        P.Note.SetValue('abcdefghijk');
        ClearLastError();
        Log += 'ret=' + Format(P.Lines.T.Editable()) + ' ';
        Err('move');
        Log += 'host=' + P."No.".Value() + ' note=' + P.Note.Value() + ' ';
        Err('hread');
        Log += 'line=' + P.Lines.LineNo.Value() + '/' + P.Lines.T.Value() + ' ';
        Err('read');
        asserterror begin
            P.Close();
            Error('P7OK');
        end;
        Err(' close');
        Stored();
        Expect('ret=No move={StringLengthExceeded|LEN} host=H1 note=abcdefghijk hread={|} line=1/11 read={|}  close={Dialog|P7OK} H1()H2()H3()H1.1=11;H1.2=12;H1.3=13;H1.4=14;');
    end;

    [Test]
    procedure PCallL_fSet_R()
    var
        P: TestPage "NB OVO List";
    begin
        Data(3, false);
        P.OpenEdit();
        P.GoToKey('H1');
        P.Note.SetValue('abcdefghijk');
        ClearLastError();
        P.Lines.T.SetValue('zz');
        Err('move');
        Log += 'host=' + P."No.".Value() + ' note=' + P.Note.Value() + ' ';
        Err('hread');
        Log += 'line=' + P.Lines.LineNo.Value() + '/' + P.Lines.T.Value() + ' ';
        Err('read');
        asserterror begin
            P.Close();
            Error('P7OK');
        end;
        Err(' close');
        Stored();
        Expect('move={StringLengthExceeded|LEN} host=H1 note=abcdefghijk hread={|} line=1/zz read={|}  close={Dialog|P7OK} H1()H2()H3()H1.1=11;H1.2=12;H1.3=13;H1.4=14;');
    end;

    [Test]
    procedure PCallL_ValSet()
    var
        P: TestPage "NB OVO List";
    begin
        Data(3, false);
        P.OpenEdit();
        P.GoToKey('H1');
        P.Note.SetValue('abcdefghijk');
        ClearLastError();
        Log += 'ret=' + Format(P.Lines.LineNo.Value()) + ' ';
        Err('move');
        P.Lines.T.SetValue('zz');
        Err('move');
        Log += 'host=' + P."No.".Value() + ' note=' + P.Note.Value() + ' ';
        Err('hread');
        Log += 'line=' + P.Lines.LineNo.Value() + '/' + P.Lines.T.Value() + ' ';
        Err('read');
        asserterror begin
            P.Close();
            Error('P7OK');
        end;
        Err(' close');
        Stored();
        Expect('ret=1 move={StringLengthExceeded|LEN} move={|} host=H1 note=abcdefghijk hread={|} line=1/zz read={|}  close={Dialog|P7OK} H1()H2()H3()H1.1=11;H1.2=12;H1.3=13;H1.4=14;');
    end;

    [Test]
    procedure PCallC_New_R()
    var
        P: TestPage "NB OVO Card";
    begin
        Data(3, false);
        P.OpenEdit();
        P.GoToKey('H1');
        P.Note.SetValue('abcdefghijk');
        ClearLastError();
        asserterror P.Lines.New();
        if (GetLastErrorCode() <> 'DB:ClientInsertDenied') or not GetLastErrorText().StartsWith('New method failed because Insert is not allowed.') then
            Error('raised: %1 %2', GetLastErrorCode(), GetLastErrorText());
    end;

    [Test]
    procedure PCallC_Next_R()
    var
        P: TestPage "NB OVO Card";
    begin
        Data(3, false);
        P.OpenEdit();
        P.GoToKey('H1');
        P.Note.SetValue('abcdefghijk');
        ClearLastError();
        Log += 'ret=' + Format(P.Lines.Next()) + ' ';
        Err('move');
        Log += 'host=' + P."No.".Value() + ' note=' + P.Note.Value() + ' ';
        Err('hread');
        Log += 'line=' + P.Lines.LineNo.Value() + '/' + P.Lines.T.Value() + ' ';
        Err('read');
        asserterror begin
            P.Close();
            Error('P7OK');
        end;
        Err(' close');
        Stored();
        Expect('ret=Yes move={StringLengthExceeded|LEN} host=H1 note=abcdefghijk hread={|} line=2/12 read={|}  close={Dialog|P7OK} H1()H2()H3()H1.1=11;H1.2=12;H1.3=13;H1.4=14;');
    end;

    [Test]
    procedure PCallC_fEdt_R()
    var
        P: TestPage "NB OVO Card";
    begin
        Data(3, false);
        P.OpenEdit();
        P.GoToKey('H1');
        P.Note.SetValue('abcdefghijk');
        ClearLastError();
        Log += 'ret=' + Format(P.Lines.T.Editable()) + ' ';
        Err('move');
        Log += 'host=' + P."No.".Value() + ' note=' + P.Note.Value() + ' ';
        Err('hread');
        Log += 'line=' + P.Lines.LineNo.Value() + '/' + P.Lines.T.Value() + ' ';
        Err('read');
        asserterror begin
            P.Close();
            Error('P7OK');
        end;
        Err(' close');
        Stored();
        Expect('ret=No move={StringLengthExceeded|LEN} host=H1 note=abcdefghijk hread={|} line=1/11 read={|}  close={Dialog|P7OK} H1()H2()H3()H1.1=11;H1.2=12;H1.3=13;H1.4=14;');
    end;

    [Test]
    procedure OwnL_Note_H1_own()
    var
        P: TestPage "NB OVO List";
    begin
        Data(3, true);
        P.OpenEdit();
        P.GoToKey('H1');
        P.Note.SetValue('abcdefghijk');
        ClearLastError();
        Log += 'ret=' + Format(P.FindFirstField(P.Note, 'abcdefghijk')) + ' ';
        Err('move');
        Log += 'host=' + P."No.".Value() + ' note=' + P.Note.Value() + ' ';
        Err('hread');
        Log += 'line=' + P.Lines.LineNo.Value() + '/' + P.Lines.T.Value() + ' ';
        Err('read');
        asserterror begin
            P.Close();
            Error('P7OK');
        end;
        Err(' close');
        Stored();
        Expect('ret=Yes move={|} host=H1 note=abcdefghijk hread={|} line=1/11 read={StringLengthExceeded|LEN}  close={Dialog|P7OK} H1(n1)H2(n2)H3(n3)H1.1=11;H1.2=12;H1.3=13;H1.4=14;');
    end;

    [Test]
    procedure OwnL_Note_H1_n3()
    var
        P: TestPage "NB OVO List";
    begin
        Data(3, true);
        P.OpenEdit();
        P.GoToKey('H1');
        P.Note.SetValue('abcdefghijk');
        ClearLastError();
        Log += 'ret=' + Format(P.FindFirstField(P.Note, 'n3')) + ' ';
        Err('move');
        Log += 'host=' + P."No.".Value() + ' note=' + P.Note.Value() + ' ';
        Err('hread');
        Log += 'line=' + P.Lines.LineNo.Value() + '/' + P.Lines.T.Value() + ' ';
        Err('read');
        asserterror begin
            P.Close();
            Error('P7OK');
        end;
        Err(' close');
        Stored();
        Expect('ret=No move={StringLengthExceeded|LEN} host=H1 note=abcdefghijk hread={|} line=1/11 read={|}  close={Dialog|P7OK} H1(n1)H2(n2)H3(n3)H1.1=11;H1.2=12;H1.3=13;H1.4=14;');
    end;

    [Test]
    procedure OwnL_Note_H2_n1()
    var
        P: TestPage "NB OVO List";
    begin
        Data(3, true);
        P.OpenEdit();
        P.GoToKey('H2');
        P.Note.SetValue('abcdefghijk');
        ClearLastError();
        Log += 'ret=' + Format(P.FindFirstField(P.Note, 'n1')) + ' ';
        Err('move');
        Log += 'host=' + P."No.".Value() + ' note=' + P.Note.Value() + ' ';
        Err('hread');
        Log += 'line=' + P.Lines.LineNo.Value() + '/' + P.Lines.T.Value() + ' ';
        Err('read');
        asserterror begin
            P.Close();
            Error('P7OK');
        end;
        Err(' close');
        Stored();
        Expect('ret=No move={StringLengthExceeded|LEN} host=H2 note=abcdefghijk hread={|} line=1/21 read={|}  close={Dialog|P7OK} H1(n1)H2(n2)H3(n3)H1.1=11;H1.2=12;H1.3=13;H1.4=14;');
    end;

    [Test]
    procedure OwnL_Expr_H2_XH1()
    var
        P: TestPage "NB OVO Find List";
    begin
        Data(3, false);
        P.OpenEdit();
        P.GoToKey('H2');
        P.Note.SetValue('abcdefghijk');
        ClearLastError();
        Log += 'ret=' + Format(P.FindFirstField(P.Expr, 'XH1')) + ' ';
        Err('move');
        Log += 'host=' + P."No.".Value() + ' note=' + P.Note.Value() + ' ';
        Err('hread');
        Log += 'line=' + P.Lines.LineNo.Value() + '/' + P.Lines.T.Value() + ' ';
        Err('read');
        asserterror begin
            P.Close();
            Error('P7OK');
        end;
        Err(' close');
        Stored();
        Expect('ret=No move={StringLengthExceeded|LEN} host=H2 note=abcdefghijk hread={|} line=1/21 read={|}  close={Dialog|P7OK} H1()H2()H3()H1.1=11;H1.2=12;H1.3=13;H1.4=14;');
    end;

    [Test]
    procedure OwnC_Note_H1_own()
    var
        P: TestPage "NB OVO Card";
    begin
        Data(3, true);
        P.OpenEdit();
        P.GoToKey('H1');
        P.Note.SetValue('abcdefghijk');
        ClearLastError();
        Log += 'ret=' + Format(P.FindFirstField(P.Note, 'abcdefghijk')) + ' ';
        Err('move');
        Log += 'host=' + P."No.".Value() + ' note=' + P.Note.Value() + ' ';
        Err('hread');
        Log += 'line=' + P.Lines.LineNo.Value() + '/' + P.Lines.T.Value() + ' ';
        Err('read');
        asserterror begin
            P.Close();
            Error('P7OK');
        end;
        Err(' close');
        Stored();
        Expect('ret=Yes move={StringLengthExceeded|LEN} host=H1 note=abcdefghijk hread={|} line=1/11 read={|}  close={Dialog|P7OK} H1(n1)H2(n2)H3(n3)H1.1=11;H1.2=12;H1.3=13;H1.4=14;');
    end;

    [Test]
    procedure OwnC_Note_H2_n1()
    var
        P: TestPage "NB OVO Card";
    begin
        Data(3, true);
        P.OpenEdit();
        P.GoToKey('H2');
        P.Note.SetValue('abcdefghijk');
        ClearLastError();
        Log += 'ret=' + Format(P.FindFirstField(P.Note, 'n1')) + ' ';
        Err('move');
        Log += 'host=' + P."No.".Value() + ' note=' + P.Note.Value() + ' ';
        Err('hread');
        Log += 'line=' + P.Lines.LineNo.Value() + '/' + P.Lines.T.Value() + ' ';
        Err('read');
        asserterror begin
            P.Close();
            Error('P7OK');
        end;
        Err(' close');
        Stored();
        Expect('ret=No move={StringLengthExceeded|LEN} host=H2 note=abcdefghijk hread={|} line=1/21 read={|}  close={Dialog|P7OK} H1(n1)H2(n2)H3(n3)H1.1=11;H1.2=12;H1.3=13;H1.4=14;');
    end;

    [Test]
    procedure Miss1_FFraw_NoIns()
    var
        P: TestPage "NB OVO NoIns List";
    begin
        Data(1, false);
        P.OpenEdit();
        P.GoToKey('H1');
        P.Note.SetValue('abcdefghijk');
        ClearLastError();
        asserterror P.FindFirstField(P."No.", 'ZZ');
        Err('move');
        Log += 'host=' + P."No.".Value() + ' note=' + P.Note.Value() + ' ';
        Err('hread');
        Log += 'line=' + P.Lines.LineNo.Value() + '/' + P.Lines.T.Value() + ' ';
        Err('read');
        asserterror begin
            P.Close();
            Error('P7OK');
        end;
        Err(' close');
        Stored();
        Expect('move={TestRowNotFound|The row does not exist on the TestPage.} host=H1 note=abcdefghijk hread={|} line=1/11 read={StringLengthExceeded|LEN}  close={Dialog|P7OK} H1()H1.1=11;H1.2=12;H1.3=13;H1.4=14;');
    end;

    [Test]
    procedure Miss1_Keyraw_NoIns()
    var
        P: TestPage "NB OVO NoIns List";
    begin
        Data(1, false);
        P.OpenEdit();
        P.GoToKey('H1');
        P.Note.SetValue('abcdefghijk');
        ClearLastError();
        asserterror P.GoToKey('ZZ');
        Err('move');
        Log += 'host=' + P."No.".Value() + ' note=' + P.Note.Value() + ' ';
        Err('hread');
        Log += 'line=' + P.Lines.LineNo.Value() + '/' + P.Lines.T.Value() + ' ';
        Err('read');
        asserterror begin
            P.Close();
            Error('P7OK');
        end;
        Err(' close');
        Stored();
        Expect('move={TestRowNotFound|The row does not exist on the TestPage.} host=H1 note=abcdefghijk hread={|} line=1/11 read={StringLengthExceeded|LEN}  close={Dialog|P7OK} H1()H1.1=11;H1.2=12;H1.3=13;H1.4=14;');
    end;

    [Test]
    procedure Miss1_FN_NoIns()
    var
        P: TestPage "NB OVO NoIns List";
    begin
        Data(1, false);
        P.OpenEdit();
        P.GoToKey('H1');
        P.Note.SetValue('abcdefghijk');
        ClearLastError();
        Log += 'ret=' + Format(P.FindNextField(P."No.", 'ZZ')) + ' ';
        Err('move');
        Log += 'host=' + P."No.".Value() + ' note=' + P.Note.Value() + ' ';
        Err('hread');
        Log += 'line=' + P.Lines.LineNo.Value() + '/' + P.Lines.T.Value() + ' ';
        Err('read');
        asserterror begin
            P.Close();
            Error('P7OK');
        end;
        Err(' close');
        Stored();
        Expect('ret=No move={|} host=H1 note=abcdefghijk hread={|} line=1/11 read={StringLengthExceeded|LEN}  close={Dialog|P7OK} H1()H1.1=11;H1.2=12;H1.3=13;H1.4=14;');
    end;

    [Test]
    procedure Miss1_FFraw_Plain()
    var
        P: TestPage "NB OVO List";
    begin
        Data(1, false);
        P.OpenEdit();
        P.GoToKey('H1');
        P.Note.SetValue('abcdefghijk');
        ClearLastError();
        asserterror P.FindFirstField(P."No.", 'ZZ');
        Err('move');
        Log += 'host=' + P."No.".Value() + ' note=' + P.Note.Value() + ' ';
        Err('hread');
        Log += 'line=' + P.Lines.LineNo.Value() + '/' + P.Lines.T.Value() + ' ';
        Err('read');
        asserterror begin
            P.Close();
            Error('P7OK');
        end;
        Err(' close');
        Stored();
        Expect('move={TestRowNotFound|The row does not exist on the TestPage.} host=H1 note=abcdefghijk hread={|} line=1/11 read={|}  close={Dialog|P7OK} H1()H1.1=11;H1.2=12;H1.3=13;H1.4=14;');
    end;

    [Test]
    procedure BigInt_Plain_First()
    var
        P: TestPage "NB OVO List";
    begin
        Data(3, false);
        P.OpenEdit();
        P.GoToKey('H1');
        P.Note.SetValue(12345678901L);
        ClearLastError();
        Log += 'ret=' + Format(P.First()) + ' ';
        Err('move');
        Log += 'host=' + P."No.".Value() + ' note=' + P.Note.Value() + ' ';
        Err('hread');
        Log += 'line=' + P.Lines.LineNo.Value() + '/' + P.Lines.T.Value() + ' ';
        Err('read');
        asserterror begin
            P.Close();
            Error('P7OK');
        end;
        Err(' close');
        Stored();
        Expect('ret=Yes move={|} host=H1 note=12345678901 hread={|} line=1/11 read={StringLengthExceeded|LEN}  close={Dialog|P7OK} H1()H2()H3()H1.1=11;H1.2=12;H1.3=13;H1.4=14;');
    end;

    [Test]
    procedure BigInt_Plain_Next()
    var
        P: TestPage "NB OVO List";
    begin
        Data(3, false);
        P.OpenEdit();
        P.GoToKey('H1');
        P.Note.SetValue(12345678901L);
        ClearLastError();
        Log += 'ret=' + Format(P.Next()) + ' ';
        Err('move');
        Log += 'host=' + P."No.".Value() + ' note=' + P.Note.Value() + ' ';
        Err('hread');
        Log += 'line=' + P.Lines.LineNo.Value() + '/' + P.Lines.T.Value() + ' ';
        Err('read');
        asserterror begin
            P.Close();
            Error('P7OK');
        end;
        Err(' close');
        Stored();
        Expect('ret=No move={StringLengthExceeded|LEN} host=H1 note=12345678901 hread={|} line=1/11 read={|}  close={Dialog|P7OK} H1()H2()H3()H1.1=11;H1.2=12;H1.3=13;H1.4=14;');
    end;

    [Test]
    procedure BigInt_Plain_Same1()
    var
        P: TestPage "NB OVO List";
    begin
        Data(3, false);
        P.OpenEdit();
        P.GoToKey('H1');
        P.Note.SetValue(12345678901L);
        ClearLastError();
        Log += 'ret=' + Format(P.GoToKey('H1')) + ' ';
        Err('move');
        Log += 'host=' + P."No.".Value() + ' note=' + P.Note.Value() + ' ';
        Err('hread');
        Log += 'line=' + P.Lines.LineNo.Value() + '/' + P.Lines.T.Value() + ' ';
        Err('read');
        asserterror begin
            P.Close();
            Error('P7OK');
        end;
        Err(' close');
        Stored();
        Expect('ret=Yes move={|} host=H1 note=12345678901 hread={|} line=1/11 read={StringLengthExceeded|LEN}  close={Dialog|P7OK} H1()H2()H3()H1.1=11;H1.2=12;H1.3=13;H1.4=14;');
    end;

    [Test]
    procedure BigInt_Card_First()
    var
        P: TestPage "NB OVO Card";
    begin
        Data(3, false);
        P.OpenEdit();
        P.GoToKey('H1');
        P.Note.SetValue(12345678901L);
        ClearLastError();
        Log += 'ret=' + Format(P.First()) + ' ';
        Err('move');
        Log += 'host=' + P."No.".Value() + ' note=' + P.Note.Value() + ' ';
        Err('hread');
        Log += 'line=' + P.Lines.LineNo.Value() + '/' + P.Lines.T.Value() + ' ';
        Err('read');
        asserterror begin
            P.Close();
            Error('P7OK');
        end;
        Err(' close');
        Stored();
        Expect('ret=Yes move={StringLengthExceeded|LEN} host=H1 note=12345678901 hread={|} line=1/11 read={|}  close={Dialog|P7OK} H1()H2()H3()H1.1=11;H1.2=12;H1.3=13;H1.4=14;');
    end;

    [Test]
    procedure BigInt_Card_Same1()
    var
        P: TestPage "NB OVO Card";
    begin
        Data(3, false);
        P.OpenEdit();
        P.GoToKey('H1');
        P.Note.SetValue(12345678901L);
        ClearLastError();
        Log += 'ret=' + Format(P.GoToKey('H1')) + ' ';
        Err('move');
        Log += 'host=' + P."No.".Value() + ' note=' + P.Note.Value() + ' ';
        Err('hread');
        Log += 'line=' + P.Lines.LineNo.Value() + '/' + P.Lines.T.Value() + ' ';
        Err('read');
        asserterror begin
            P.Close();
            Error('P7OK');
        end;
        Err(' close');
        Stored();
        Expect('ret=Yes move={StringLengthExceeded|LEN} host=H1 note=12345678901 hread={|} line=1/11 read={|}  close={Dialog|P7OK} H1()H2()H3()H1.1=11;H1.2=12;H1.3=13;H1.4=14;');
    end;

    [Test]
    procedure PartL_New_long()
    var
        P: TestPage "NB OVO List";
    begin
        Data(3, false);
        P.OpenEdit();
        P.GoToKey('H1');
        P.Note.SetValue('abcdefghijk');
        ClearLastError();
        asserterror P.Lines.New();
        if (GetLastErrorCode() <> 'DB:ClientInsertDenied') or not GetLastErrorText().StartsWith('New method failed because Insert is not allowed.') then
            Error('raised: %1 %2', GetLastErrorCode(), GetLastErrorText());
    end;

    [Test]
    procedure PartL_FEdt_long()
    var
        P: TestPage "NB OVO List";
    begin
        Data(3, false);
        P.OpenEdit();
        P.GoToKey('H1');
        P.Note.SetValue('abcdefghijk');
        ClearLastError();
        Log += 'ret=' + Format(P.Lines.T.Editable()) + ' ';
        Err('move');
        Log += 'host=' + P."No.".Value() + ' note=' + P.Note.Value() + ' ';
        Err('hread');
        asserterror begin
            P.Close();
            Error('P7OK');
        end;
        Err(' close');
        Stored();
        Expect('ret=No move={StringLengthExceeded|LEN} host=H1 note=abcdefghijk hread={|}  close={Dialog|P7OK} H1()H2()H3()H1.1=11;H1.2=12;H1.3=13;H1.4=14;');
    end;

    [Test]
    procedure PartL_PEdt_long()
    var
        P: TestPage "NB OVO List";
    begin
        Data(3, false);
        P.OpenEdit();
        P.GoToKey('H1');
        P.Note.SetValue('abcdefghijk');
        ClearLastError();
        Log += 'ret=' + Format(P.Lines.Editable()) + ' ';
        Err('move');
        Log += 'host=' + P."No.".Value() + ' note=' + P.Note.Value() + ' ';
        Err('hread');
        asserterror begin
            P.Close();
            Error('P7OK');
        end;
        Err(' close');
        Stored();
        Expect('ret=Yes move={StringLengthExceeded|LEN} host=H1 note=abcdefghijk hread={|}  close={Dialog|P7OK} H1()H2()H3()H1.1=11;H1.2=12;H1.3=13;H1.4=14;');
    end;

    [Test]
    procedure PartL_SetNext_store()
    var
        P: TestPage "NB OVO List";
    begin
        Data(3, false);
        P.OpenEdit();
        P.GoToKey('H1');
        P.Note.SetValue('abcdefghijk');
        ClearLastError();
        P.Lines.T.SetValue('zz');
        Err('move');
        Log += 'ret=' + Format(P.Lines.Next()) + ' ';
        Err('move');
        Log += 'host=' + P."No.".Value() + ' note=' + P.Note.Value() + ' ';
        Err('hread');
        P.Close();
        Err(' close');
        Stored();
        Expect('move={StringLengthExceeded|LEN} ret=Yes move={|} host=H1 note=abcdefghijk hread={|}  close={|} H1()H2()H3()H1.1=zz;H1.2=12;H1.3=13;H1.4=14;');
    end;

    [Test]
    procedure PartL_SetHost_store()
    var
        P: TestPage "NB OVO List";
    begin
        Data(3, false);
        P.OpenEdit();
        P.GoToKey('H1');
        P.Note.SetValue('abcdefghijk');
        ClearLastError();
        P.Lines.T.SetValue('zz');
        Err('move');
        Log += 'ret=' + Format(P.Next()) + ' ';
        Err('move');
        Log += 'host=' + P."No.".Value() + ' note=' + P.Note.Value() + ' ';
        Err('hread');
        P.Close();
        Err(' close');
        Stored();
        Expect('move={StringLengthExceeded|LEN} ret=No move={|} host=H1 note=abcdefghijk hread={|}  close={|} H1()H2()H3()H1.1=11;H1.2=12;H1.3=13;H1.4=14;');
    end;

    [Test]
    procedure PartC_New_long()
    var
        P: TestPage "NB OVO Card";
    begin
        Data(3, false);
        P.OpenEdit();
        P.GoToKey('H1');
        P.Note.SetValue('abcdefghijk');
        ClearLastError();
        asserterror P.Lines.New();
        if (GetLastErrorCode() <> 'DB:ClientInsertDenied') or not GetLastErrorText().StartsWith('New method failed because Insert is not allowed.') then
            Error('raised: %1 %2', GetLastErrorCode(), GetLastErrorText());
    end;

    [Test]
    procedure PartC_SetNext_store()
    var
        P: TestPage "NB OVO Card";
    begin
        Data(3, false);
        P.OpenEdit();
        P.GoToKey('H1');
        P.Note.SetValue('abcdefghijk');
        ClearLastError();
        P.Lines.T.SetValue('zz');
        Err('move');
        Log += 'ret=' + Format(P.Lines.Next()) + ' ';
        Err('move');
        Log += 'host=' + P."No.".Value() + ' note=' + P.Note.Value() + ' ';
        Err('hread');
        P.Close();
        Err(' close');
        Stored();
        Expect('move={StringLengthExceeded|LEN} ret=Yes move={|} host=H1 note=abcdefghijk hread={|}  close={|} H1()H2()H3()H1.1=zz;H1.2=12;H1.3=13;H1.4=14;');
    end;

    [Test]
    procedure RawL_Key_1()
    var
        P: TestPage "NB OVO List";
    begin
        Data(1, false);
        P.OpenEdit();
        P.GoToKey('H1');
        P.Note.SetValue('abcdefghijk');
        ClearLastError();
        asserterror P.GoToKey('ZZ');
        Err('move');
        Log += 'host=' + P."No.".Value() + ' note=' + P.Note.Value() + ' ';
        Err('hread');
        Log += 'line=' + P.Lines.LineNo.Value() + '/' + P.Lines.T.Value() + ' ';
        Err('read');
        asserterror begin
            P.Close();
            Error('P7OK');
        end;
        Err(' close');
        Stored();
        Expect('move={TestRowNotFound|The row does not exist on the TestPage.} host=H1 note=abcdefghijk hread={|} line=1/11 read={|}  close={Dialog|P7OK} H1()H1.1=11;H1.2=12;H1.3=13;H1.4=14;');
    end;

    [Test]
    procedure RawL_Key_3()
    var
        P: TestPage "NB OVO List";
    begin
        Data(3, false);
        P.OpenEdit();
        P.GoToKey('H1');
        P.Note.SetValue('abcdefghijk');
        ClearLastError();
        asserterror P.GoToKey('ZZ');
        Err('move');
        Log += 'host=' + P."No.".Value() + ' note=' + P.Note.Value() + ' ';
        Err('hread');
        Log += 'line=' + P.Lines.LineNo.Value() + '/' + P.Lines.T.Value() + ' ';
        Err('read');
        asserterror begin
            P.Close();
            Error('P7OK');
        end;
        Err(' close');
        Stored();
        Expect('move={TestRowNotFound|The row does not exist on the TestPage.} host=H1 note=abcdefghijk hread={|} line=1/11 read={|}  close={Dialog|P7OK} H1()H2()H3()H1.1=11;H1.2=12;H1.3=13;H1.4=14;');
    end;

    [Test]
    procedure RawL_FFirst_1()
    var
        P: TestPage "NB OVO List";
    begin
        Data(1, false);
        P.OpenEdit();
        P.GoToKey('H1');
        P.Note.SetValue('abcdefghijk');
        ClearLastError();
        asserterror P.FindFirstField(P."No.", 'ZZ');
        Err('move');
        Log += 'host=' + P."No.".Value() + ' note=' + P.Note.Value() + ' ';
        Err('hread');
        Log += 'line=' + P.Lines.LineNo.Value() + '/' + P.Lines.T.Value() + ' ';
        Err('read');
        asserterror begin
            P.Close();
            Error('P7OK');
        end;
        Err(' close');
        Stored();
        Expect('move={TestRowNotFound|The row does not exist on the TestPage.} host=H1 note=abcdefghijk hread={|} line=1/11 read={|}  close={Dialog|P7OK} H1()H1.1=11;H1.2=12;H1.3=13;H1.4=14;');
    end;

    [Test]
    procedure RawL_FFirst_3()
    var
        P: TestPage "NB OVO List";
    begin
        Data(3, false);
        P.OpenEdit();
        P.GoToKey('H1');
        P.Note.SetValue('abcdefghijk');
        ClearLastError();
        asserterror P.FindFirstField(P."No.", 'ZZ');
        Err('move');
        Log += 'host=' + P."No.".Value() + ' note=' + P.Note.Value() + ' ';
        Err('hread');
        Log += 'line=' + P.Lines.LineNo.Value() + '/' + P.Lines.T.Value() + ' ';
        Err('read');
        asserterror begin
            P.Close();
            Error('P7OK');
        end;
        Err(' close');
        Stored();
        Expect('move={TestRowNotFound|The row does not exist on the TestPage.} host=H1 note=abcdefghijk hread={|} line=1/11 read={|}  close={Dialog|P7OK} H1()H2()H3()H1.1=11;H1.2=12;H1.3=13;H1.4=14;');
    end;

    [Test]
    procedure RawL_FNext_3()
    var
        P: TestPage "NB OVO List";
    begin
        Data(3, false);
        P.OpenEdit();
        P.GoToKey('H1');
        P.Note.SetValue('abcdefghijk');
        ClearLastError();
        asserterror begin
            P.FindNextField(P."No.", 'ZZ');
            Error('P7OK');
        end;
        if GetLastErrorText() <> 'P7OK' then
            Error('raised: %1', GetLastErrorText());
    end;

    [Test]
    procedure RawL_FPrevious_3()
    var
        P: TestPage "NB OVO List";
    begin
        Data(3, false);
        P.OpenEdit();
        P.GoToKey('H1');
        P.Note.SetValue('abcdefghijk');
        ClearLastError();
        asserterror begin
            P.FindPreviousField(P."No.", 'ZZ');
            Error('P7OK');
        end;
        if GetLastErrorText() <> 'P7OK' then
            Error('raised: %1', GetLastErrorText());
    end;

    [Test]
    procedure RawL_Twice()
    var
        P: TestPage "NB OVO List";
    begin
        Data(1, false);
        P.OpenEdit();
        P.GoToKey('H1');
        P.Note.SetValue('abcdefghijk');
        ClearLastError();
        Log += 'ret=' + Format(P.FindFirstField(P."No.", 'ZZ')) + ' ';
        Err('move');
        asserterror P.FindFirstField(P."No.", 'ZZ');
        Err('move');
        Log += 'host=' + P."No.".Value() + ' note=' + P.Note.Value() + ' ';
        Err('hread');
        Log += 'line=' + P.Lines.LineNo.Value() + '/' + P.Lines.T.Value() + ' ';
        Err('read');
        asserterror begin
            P.Close();
            Error('P7OK');
        end;
        Err(' close');
        Stored();
        Expect('ret=No move={StringLengthExceeded|LEN} move={TestRowNotFound|The row does not exist on the TestPage.} host=H1 note=abcdefghijk hread={|} line=1/11 read={|}  close={Dialog|P7OK} H1()H1.1=11;H1.2=12;H1.3=13;H1.4=14;');
    end;

    [Test]
    procedure RawL_PLastNext()
    var
        P: TestPage "NB OVO List";
    begin
        Data(3, false);
        P.OpenEdit();
        P.GoToKey('H1');
        P.Note.SetValue('abcdefghijk');
        ClearLastError();
        Log += 'ret=' + Format(P.Lines.Last()) + ' ';
        Err('move');
        Log += 'ret=' + Format(P.Lines.Next()) + ' ';
        Err('move');
        Log += 'host=' + P."No.".Value() + ' note=' + P.Note.Value() + ' ';
        Err('hread');
        Log += 'line=' + P.Lines.LineNo.Value() + '/' + P.Lines.T.Value() + ' ';
        Err('read');
        asserterror begin
            P.Close();
            Error('P7OK');
        end;
        Err(' close');
        Stored();
        Expect('ret=Yes move={StringLengthExceeded|LEN} ret=No move={|} host=H1 note=abcdefghijk hread={|} line=4/14 read={|}  close={Dialog|P7OK} H1()H2()H3()H1.1=11;H1.2=12;H1.3=13;H1.4=14;');
    end;

    [Test]
    procedure RawL_PLastNextNext()
    var
        P: TestPage "NB OVO List";
    begin
        Data(3, false);
        P.OpenEdit();
        P.GoToKey('H1');
        P.Note.SetValue('abcdefghijk');
        ClearLastError();
        Log += 'ret=' + Format(P.Lines.Last()) + ' ';
        Err('move');
        Log += 'ret=' + Format(P.Lines.Next()) + ' ';
        Err('move');
        Log += 'ret=' + Format(P.Lines.Next()) + ' ';
        Err('move');
        Log += 'host=' + P."No.".Value() + ' note=' + P.Note.Value() + ' ';
        Err('hread');
        Log += 'line=' + P.Lines.LineNo.Value() + '/' + P.Lines.T.Value() + ' ';
        Err('read');
        asserterror begin
            P.Close();
            Error('P7OK');
        end;
        Err(' close');
        Stored();
        Expect('ret=Yes move={StringLengthExceeded|LEN} ret=No move={|} ret=No move={|} host=H1 note=abcdefghijk hread={|} line=4/14 read={|}  close={Dialog|P7OK} H1()H2()H3()H1.1=11;H1.2=12;H1.3=13;H1.4=14;');
    end;

    [Test]
    procedure RawL_PLastSetNext()
    var
        P: TestPage "NB OVO List";
    begin
        Data(3, false);
        P.OpenEdit();
        P.GoToKey('H1');
        P.Note.SetValue('abcdefghijk');
        ClearLastError();
        Log += 'ret=' + Format(P.Lines.Last()) + ' ';
        Err('move');
        P.Lines.T.SetValue('zz');
        Err('move');
        Log += 'ret=' + Format(P.Lines.Next()) + ' ';
        Err('move');
        Log += 'host=' + P."No.".Value() + ' note=' + P.Note.Value() + ' ';
        Err('hread');
        Log += 'line=' + P.Lines.LineNo.Value() + '/' + P.Lines.T.Value() + ' ';
        Err('read');
        asserterror begin
            P.Close();
            Error('P7OK');
        end;
        Err(' close');
        Stored();
        Expect('ret=Yes move={StringLengthExceeded|LEN} move={|} ret=No move={|} host=H1 note=abcdefghijk hread={|} line=4/zz read={|}  close={Dialog|P7OK} H1()H2()H3()H1.1=11;H1.2=12;H1.3=13;H1.4=14;');
    end;

    [Test]
    procedure RawL_HFailPLastNext()
    var
        P: TestPage "NB OVO List";
    begin
        Data(1, false);
        P.OpenEdit();
        P.GoToKey('H1');
        P.Note.SetValue('abcdefghijk');
        ClearLastError();
        Log += 'ret=' + Format(P.GoToKey('ZZ')) + ' ';
        Err('move');
        Log += 'ret=' + Format(P.Lines.Last()) + ' ';
        Err('move');
        Log += 'ret=' + Format(P.Lines.Next()) + ' ';
        Err('move');
        Log += 'host=' + P."No.".Value() + ' note=' + P.Note.Value() + ' ';
        Err('hread');
        Log += 'line=' + P.Lines.LineNo.Value() + '/' + P.Lines.T.Value() + ' ';
        Err('read');
        asserterror begin
            P.Close();
            Error('P7OK');
        end;
        Err(' close');
        Stored();
        Expect('ret=No move={StringLengthExceeded|LEN} ret=Yes move={|} ret=No move={|} host=H1 note=abcdefghijk hread={|} line=4/14 read={|}  close={Dialog|P7OK} H1()H1.1=11;H1.2=12;H1.3=13;H1.4=14;');
    end;

    [Test]
    procedure RawC_Key_3()
    var
        P: TestPage "NB OVO Card";
    begin
        Data(3, false);
        P.OpenEdit();
        P.GoToKey('H1');
        P.Note.SetValue('abcdefghijk');
        ClearLastError();
        asserterror P.GoToKey('ZZ');
        Err('move');
        Log += 'host=' + P."No.".Value() + ' note=' + P.Note.Value() + ' ';
        Err('hread');
        Log += 'line=' + P.Lines.LineNo.Value() + '/' + P.Lines.T.Value() + ' ';
        Err('read');
        asserterror begin
            P.Close();
            Error('P7OK');
        end;
        Err(' close');
        Stored();
        Expect('move={TestRowNotFound|The row does not exist on the TestPage.} host=H1 note=abcdefghijk hread={|} line=1/11 read={|}  close={Dialog|P7OK} H1()H2()H3()H1.1=11;H1.2=12;H1.3=13;H1.4=14;');
    end;

    [Test]
    procedure RawC_FFirst_3()
    var
        P: TestPage "NB OVO Card";
    begin
        Data(3, false);
        P.OpenEdit();
        P.GoToKey('H1');
        P.Note.SetValue('abcdefghijk');
        ClearLastError();
        asserterror P.FindFirstField(P."No.", 'ZZ');
        Err('move');
        Log += 'host=' + P."No.".Value() + ' note=' + P.Note.Value() + ' ';
        Err('hread');
        Log += 'line=' + P.Lines.LineNo.Value() + '/' + P.Lines.T.Value() + ' ';
        Err('read');
        asserterror begin
            P.Close();
            Error('P7OK');
        end;
        Err(' close');
        Stored();
        Expect('move={TestRowNotFound|The row does not exist on the TestPage.} host=H1 note=abcdefghijk hread={|} line=1/11 read={|}  close={Dialog|P7OK} H1()H2()H3()H1.1=11;H1.2=12;H1.3=13;H1.4=14;');
    end;

    [Test]
    procedure RawC_FNext_3()
    var
        P: TestPage "NB OVO Card";
    begin
        Data(3, false);
        P.OpenEdit();
        P.GoToKey('H1');
        P.Note.SetValue('abcdefghijk');
        ClearLastError();
        asserterror begin
            P.FindNextField(P."No.", 'ZZ');
            Error('P7OK');
        end;
        if GetLastErrorText() <> 'P7OK' then
            Error('raised: %1', GetLastErrorText());
    end;

    [Test]
    procedure RawC_PLastNext()
    var
        P: TestPage "NB OVO Card";
    begin
        Data(3, false);
        P.OpenEdit();
        P.GoToKey('H1');
        P.Note.SetValue('abcdefghijk');
        ClearLastError();
        Log += 'ret=' + Format(P.Lines.Last()) + ' ';
        Err('move');
        Log += 'ret=' + Format(P.Lines.Next()) + ' ';
        Err('move');
        Log += 'host=' + P."No.".Value() + ' note=' + P.Note.Value() + ' ';
        Err('hread');
        Log += 'line=' + P.Lines.LineNo.Value() + '/' + P.Lines.T.Value() + ' ';
        Err('read');
        asserterror begin
            P.Close();
            Error('P7OK');
        end;
        Err(' close');
        Stored();
        Expect('ret=Yes move={StringLengthExceeded|LEN} ret=No move={|} host=H1 note=abcdefghijk hread={|} line=4/14 read={|}  close={Dialog|P7OK} H1()H2()H3()H1.1=11;H1.2=12;H1.3=13;H1.4=14;');
    end;

    [Test]
    procedure RecL_Rec_1()
    var
        P: TestPage "NB OVO List";
        H: Record "NB OVO Head";
    begin
        Data(1, false);
        P.OpenEdit();
        P.GoToKey('H1');
        P.Note.SetValue('abcdefghijk');
        ClearLastError();
        H."No." := 'ZZ'; asserterror P.GoToRecord(H);
        Err('move');
        Log += 'host=' + P."No.".Value() + ' note=' + P.Note.Value() + ' ';
        Err('hread');
        Log += 'line=' + P.Lines.LineNo.Value() + '/' + P.Lines.T.Value() + ' ';
        Err('read');
        asserterror begin
            P.Close();
            Error('P7OK');
        end;
        Err(' close');
        Stored();
        Expect('move={TestRowNotFound|The row does not exist on the TestPage.} host=H1 note=abcdefghijk hread={|} line=1/11 read={|}  close={Dialog|P7OK} H1()H1.1=11;H1.2=12;H1.3=13;H1.4=14;');
    end;

    [Test]
    procedure RecL_Rec_3()
    var
        P: TestPage "NB OVO List";
        H: Record "NB OVO Head";
    begin
        Data(3, false);
        P.OpenEdit();
        P.GoToKey('H1');
        P.Note.SetValue('abcdefghijk');
        ClearLastError();
        H."No." := 'ZZ'; asserterror P.GoToRecord(H);
        Err('move');
        Log += 'host=' + P."No.".Value() + ' note=' + P.Note.Value() + ' ';
        Err('hread');
        Log += 'line=' + P.Lines.LineNo.Value() + '/' + P.Lines.T.Value() + ' ';
        Err('read');
        asserterror begin
            P.Close();
            Error('P7OK');
        end;
        Err(' close');
        Stored();
        Expect('move={TestRowNotFound|The row does not exist on the TestPage.} host=H1 note=abcdefghijk hread={|} line=1/11 read={|}  close={Dialog|P7OK} H1()H2()H3()H1.1=11;H1.2=12;H1.3=13;H1.4=14;');
    end;

    [Test]
    procedure RecL_RecTwice()
    var
        P: TestPage "NB OVO List";
        H: Record "NB OVO Head";
    begin
        Data(1, false);
        P.OpenEdit();
        P.GoToKey('H1');
        P.Note.SetValue('abcdefghijk');
        ClearLastError();
        H."No." := 'ZZ'; Log += 'ret=' + Format(P.GoToRecord(H)) + ' ';
        Err('move');
        asserterror P.GoToRecord(H);
        Err('move');
        Log += 'host=' + P."No.".Value() + ' note=' + P.Note.Value() + ' ';
        Err('hread');
        Log += 'line=' + P.Lines.LineNo.Value() + '/' + P.Lines.T.Value() + ' ';
        Err('read');
        asserterror begin
            P.Close();
            Error('P7OK');
        end;
        Err(' close');
        Stored();
        Expect('ret=No move={StringLengthExceeded|LEN} move={TestRowNotFound|The row does not exist on the TestPage.} host=H1 note=abcdefghijk hread={|} line=1/11 read={|}  close={Dialog|P7OK} H1()H1.1=11;H1.2=12;H1.3=13;H1.4=14;');
    end;

    [Test]
    procedure RecC_Rec_3()
    var
        P: TestPage "NB OVO Card";
        H: Record "NB OVO Head";
    begin
        Data(3, false);
        P.OpenEdit();
        P.GoToKey('H1');
        P.Note.SetValue('abcdefghijk');
        ClearLastError();
        H."No." := 'ZZ'; asserterror P.GoToRecord(H);
        Err('move');
        Log += 'host=' + P."No.".Value() + ' note=' + P.Note.Value() + ' ';
        Err('hread');
        Log += 'line=' + P.Lines.LineNo.Value() + '/' + P.Lines.T.Value() + ' ';
        Err('read');
        asserterror begin
            P.Close();
            Error('P7OK');
        end;
        Err(' close');
        Stored();
        Expect('move={TestRowNotFound|The row does not exist on the TestPage.} host=H1 note=abcdefghijk hread={|} line=1/11 read={|}  close={Dialog|P7OK} H1()H2()H3()H1.1=11;H1.2=12;H1.3=13;H1.4=14;');
    end;
}

table 78650 "NB OVO Head"
{
    fields { field(1; "No."; Code[10]) { } field(2; Note; Text[10]) { } field(3; Lns; Integer) { FieldClass = FlowField; CalcFormula = count("NB OVO Line" where(Doc = field("No."))); Editable = false; } }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 78651 "NB OVO Line"
{
    fields { field(1; Doc; Code[10]) { } field(2; LineNo; Integer) { } field(3; T; Text[2]) { } }
    keys { key(PK; Doc, LineNo) { Clustered = true; } }
}

page 78650 "NB OVO Lines"
{
    PageType = ListPart;
    SourceTable = "NB OVO Line";
    ApplicationArea = All;
    layout { area(Content) { repeater(G) { field(LineNo; Rec.LineNo) { ApplicationArea = All; } field(T; Rec.T) { ApplicationArea = All; } } } }
    actions { area(Processing) { action(Act) { ApplicationArea = All; trigger OnAction() begin end; } } }
}

page 78651 "NB OVO List"
{
    PageType = List;
    SourceTable = "NB OVO Head";
    ApplicationArea = All;
    layout { area(Content) { repeater(G) {  field("No."; Rec."No.") { ApplicationArea = All; } field(Note; Rec.Note) { ApplicationArea = All; } } part(Lines; "NB OVO Lines") { ApplicationArea = All; SubPageLink = Doc = field("No."); } } }
}

page 78652 "NB OVO Card"
{
    PageType = Card;
    SourceTable = "NB OVO Head";
    ApplicationArea = All;
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } field(Note; Rec.Note) { ApplicationArea = All; } part(Lines; "NB OVO Lines") { ApplicationArea = All; SubPageLink = Doc = field("No."); } } }
}

page 78653 "NB OVO NoIns List"
{
    PageType = List;
    SourceTable = "NB OVO Head";
    ApplicationArea = All;
    InsertAllowed = false;
    layout { area(Content) { repeater(G) {  field("No."; Rec."No.") { ApplicationArea = All; } field(Note; Rec.Note) { ApplicationArea = All; } } part(Lines; "NB OVO Lines") { ApplicationArea = All; SubPageLink = Doc = field("No."); } } }
}

page 78654 "NB OVO Find List"
{
    PageType = List;
    SourceTable = "NB OVO Head";
    ApplicationArea = All;
    layout { area(Content) { repeater(G) { field("No."; Rec."No.") { ApplicationArea = All; } field(Note; Rec.Note) { ApplicationArea = All; } field(Expr; 'X' + Rec."No.") { ApplicationArea = All; } field(Same; 'C') { ApplicationArea = All; } field(Lns; Rec.Lns) { ApplicationArea = All; } } part(Lines; "NB OVO Lines") { ApplicationArea = All; SubPageLink = Doc = field("No."); } } }
}

page 78655 "NB OVO Find Card"
{
    PageType = Card;
    SourceTable = "NB OVO Head";
    ApplicationArea = All;
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } field(Note; Rec.Note) { ApplicationArea = All; } field(Expr; 'X' + Rec."No.") { ApplicationArea = All; } field(Same; 'C') { ApplicationArea = All; } field(Lns; Rec.Lns) { ApplicationArea = All; } part(Lines; "NB OVO Lines") { ApplicationArea = All; SubPageLink = Doc = field("No."); } } }
}
