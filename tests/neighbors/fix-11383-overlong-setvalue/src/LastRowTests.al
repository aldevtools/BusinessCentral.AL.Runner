// A List without the line for a new row, a host on its new line, moves after a failed Close, a missed GoToRecord
// ("LT OVN Last Row Tests").

codeunit 78642 "NB OVM Last Row Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Text;

    local procedure Seed(Rows: Integer)
    var
        H: Record "NB OVM Head";
        L: Record "NB OVM Line";
        N: Integer;
    begin
        H.DeleteAll();
        L.DeleteAll();
        for N := 1 to Rows do begin
            H."No." := 'H' + Format(N);
            H.Insert();
            L.Doc := H."No.";
            L.LineNo := 1;
            L.T := 'a' + Format(N);
            L.Insert();
        end;
        Commit();
        Log := '';
    end;

    local procedure Ret(Value: Text)
    begin
        Log += 'ret=' + Value + ' ';
    end;

    local procedure Err(Tag: Text)
    begin
        Log += Tag + '={' + GetLastErrorCode() + '|' + GetLastErrorText().Replace(LenText(), 'LEN') + '} ';
        ClearLastError();
    end;

    local procedure LenText(): Text
    begin
        exit('The length of the string is 4, but it must be less than or equal to 2 characters. Value: abcd');
    end;

    local procedure StoredLines()
    var
        L: Record "NB OVM Line";
    begin
        if L.FindSet() then
            repeat
                Log += L.Doc + '.' + Format(L.LineNo) + '=' + L.T + ';';
            until L.Next() = 0;
    end;

    local procedure Start_NoIns(var P: TestPage "NB OVM NoIns List"; Rows: Integer; From: Text)
    begin
        Seed(Rows);
        P.OpenEdit();
        P.GoToKey('H' + From);
        P.Lines.T.SetValue('abcd');
        ClearLastError();
    end;

    local procedure Look_NoIns(var P: TestPage "NB OVM NoIns List")
    begin
        Log += 'host=' + P."No.".Value() + ' line=' + P.Lines.LineNo.Value() + '/' + P.Lines.T.Value() + ' ';
        Err('read');
    end;

    local procedure Finish_NoIns(var P: TestPage "NB OVM NoIns List"; Expected: Text)
    begin
        Err('move');
        Look_NoIns(P);
        StoredLines();
        asserterror begin
            P.Close();
            Error('P7OK');
        end;
        Err(' close');
        if Log.TrimEnd() <> Expected then
            Error('what the test saw: <%1> expected <%2>', Log, Expected);
    end;

    local procedure Start_RepRO(var P: TestPage "NB OVM RepRO List"; Rows: Integer; From: Text)
    begin
        Seed(Rows);
        P.OpenEdit();
        P.GoToKey('H' + From);
        P.Lines.T.SetValue('abcd');
        ClearLastError();
    end;

    local procedure Look_RepRO(var P: TestPage "NB OVM RepRO List")
    begin
        Log += 'host=' + P."No.".Value() + ' line=' + P.Lines.LineNo.Value() + '/' + P.Lines.T.Value() + ' ';
        Err('read');
    end;

    local procedure Finish_RepRO(var P: TestPage "NB OVM RepRO List"; Expected: Text)
    begin
        Err('move');
        Look_RepRO(P);
        StoredLines();
        asserterror begin
            P.Close();
            Error('P7OK');
        end;
        Err(' close');
        if Log.TrimEnd() <> Expected then
            Error('what the test saw: <%1> expected <%2>', Log, Expected);
    end;

    local procedure Start_Plain(var P: TestPage "NB OVM List"; Rows: Integer; From: Text)
    begin
        Seed(Rows);
        P.OpenEdit();
        P.GoToKey('H' + From);
        P.Lines.T.SetValue('abcd');
        ClearLastError();
    end;

    local procedure Look_Plain(var P: TestPage "NB OVM List")
    begin
        Log += 'host=' + P."No.".Value() + ' line=' + P.Lines.LineNo.Value() + '/' + P.Lines.T.Value() + ' ';
        Err('read');
    end;

    local procedure Finish_Plain(var P: TestPage "NB OVM List"; Expected: Text)
    begin
        Err('move');
        Look_Plain(P);
        StoredLines();
        asserterror begin
            P.Close();
            Error('P7OK');
        end;
        Err(' close');
        if Log.TrimEnd() <> Expected then
            Error('what the test saw: <%1> expected <%2>', Log, Expected);
    end;

    local procedure Start_NextTrg(var P: TestPage "NB OVM NextTrg List"; Rows: Integer; From: Text)
    begin
        Seed(Rows);
        P.OpenEdit();
        P.GoToKey('H' + From);
        P.Lines.T.SetValue('abcd');
        ClearLastError();
    end;

    local procedure Look_NextTrg(var P: TestPage "NB OVM NextTrg List")
    begin
        Log += 'host=' + P."No.".Value() + ' line=' + P.Lines.LineNo.Value() + '/' + P.Lines.T.Value() + ' ';
        Err('read');
    end;

    local procedure Finish_NextTrg(var P: TestPage "NB OVM NextTrg List"; Expected: Text)
    begin
        Err('move');
        Look_NextTrg(P);
        StoredLines();
        asserterror begin
            P.Close();
            Error('P7OK');
        end;
        Err(' close');
        if Log.TrimEnd() <> Expected then
            Error('what the test saw: <%1> expected <%2>', Log, Expected);
    end;

    local procedure Start_FindTrg(var P: TestPage "NB OVM FindTrg List"; Rows: Integer; From: Text)
    begin
        Seed(Rows);
        P.OpenEdit();
        P.GoToKey('H' + From);
        P.Lines.T.SetValue('abcd');
        ClearLastError();
    end;

    local procedure Look_FindTrg(var P: TestPage "NB OVM FindTrg List")
    begin
        Log += 'host=' + P."No.".Value() + ' line=' + P.Lines.LineNo.Value() + '/' + P.Lines.T.Value() + ' ';
        Err('read');
    end;

    local procedure Finish_FindTrg(var P: TestPage "NB OVM FindTrg List"; Expected: Text)
    begin
        Err('move');
        Look_FindTrg(P);
        StoredLines();
        asserterror begin
            P.Close();
            Error('P7OK');
        end;
        Err(' close');
        if Log.TrimEnd() <> Expected then
            Error('what the test saw: <%1> expected <%2>', Log, Expected);
    end;

    local procedure Start_C(var P: TestPage "NB OVM Card"; Rows: Integer; From: Text)
    begin
        Seed(Rows);
        P.OpenEdit();
        P.GoToKey('H' + From);
        P.Lines.T.SetValue('abcd');
        ClearLastError();
    end;

    local procedure Look_C(var P: TestPage "NB OVM Card")
    begin
        Log += 'host=' + P."No.".Value() + ' line=' + P.Lines.LineNo.Value() + '/' + P.Lines.T.Value() + ' ';
        Err('read');
    end;

    local procedure Finish_C(var P: TestPage "NB OVM Card"; Expected: Text)
    begin
        Err('move');
        Look_C(P);
        StoredLines();
        asserterror begin
            P.Close();
            Error('P7OK');
        end;
        Err(' close');
        if Log.TrimEnd() <> Expected then
            Error('what the test saw: <%1> expected <%2>', Log, Expected);
    end;

    local procedure Start_L(var P: TestPage "NB OVM List"; Rows: Integer; From: Text)
    begin
        Seed(Rows);
        P.OpenEdit();
        P.GoToKey('H' + From);
        P.Lines.T.SetValue('abcd');
        ClearLastError();
    end;

    local procedure Look_L(var P: TestPage "NB OVM List")
    begin
        Log += 'host=' + P."No.".Value() + ' line=' + P.Lines.LineNo.Value() + '/' + P.Lines.T.Value() + ' ';
        Err('read');
    end;

    local procedure Finish_L(var P: TestPage "NB OVM List"; Expected: Text)
    begin
        Err('move');
        Look_L(P);
        StoredLines();
        asserterror begin
            P.Close();
            Error('P7OK');
        end;
        Err(' close');
        if Log.TrimEnd() <> Expected then
            Error('what the test saw: <%1> expected <%2>', Log, Expected);
    end;

    local procedure Start_D(var P: TestPage "NB OVM Document"; Rows: Integer; From: Text)
    begin
        Seed(Rows);
        P.OpenEdit();
        P.GoToKey('H' + From);
        P.Lines.T.SetValue('abcd');
        ClearLastError();
    end;

    local procedure Look_D(var P: TestPage "NB OVM Document")
    begin
        Log += 'host=' + P."No.".Value() + ' line=' + P.Lines.LineNo.Value() + '/' + P.Lines.T.Value() + ' ';
        Err('read');
    end;

    local procedure Finish_D(var P: TestPage "NB OVM Document"; Expected: Text)
    begin
        Err('move');
        Look_D(P);
        StoredLines();
        asserterror begin
            P.Close();
            Error('P7OK');
        end;
        Err(' close');
        if Log.TrimEnd() <> Expected then
            Error('what the test saw: <%1> expected <%2>', Log, Expected);
    end;

    [Test]
    procedure NoIns_LastNext()
    var
        P: TestPage "NB OVM NoIns List";
    begin
        Start_NoIns(P, 3, '3');
        Ret(Format(P.Next()));
        Finish_NoIns(P, 'ret=No move={|} host=H3 line=1/abcd read={|} H1.1=a1;H2.1=a2;H3.1=a3; close={TestWrapped|LEN}');
    end;

    [Test]
    procedure NoIns_LastNextNext()
    var
        P: TestPage "NB OVM NoIns List";
    begin
        Start_NoIns(P, 3, '3');
        Ret(Format(P.Next())); Err('n1'); Look_NoIns(P);
        Ret(Format(P.Next()));
        Finish_NoIns(P, 'ret=No n1={|} host=H3 line=1/abcd read={|} ret=No move={|} host=H3 line=1/abcd read={|} H1.1=a1;H2.1=a2;H3.1=a3; close={TestWrapped|LEN}');
    end;

    [Test]
    procedure RepRO_LastNext()
    var
        P: TestPage "NB OVM RepRO List";
    begin
        Start_RepRO(P, 3, '3');
        Ret(Format(P.Next()));
        Finish_RepRO(P, 'ret=No move={|} host=H3 line=1/abcd read={|} H1.1=a1;H2.1=a2;H3.1=a3; close={TestWrapped|LEN}');
    end;

    [Test]
    procedure RepRO_LastNextNext()
    var
        P: TestPage "NB OVM RepRO List";
    begin
        Start_RepRO(P, 3, '3');
        Ret(Format(P.Next())); Err('n1'); Look_RepRO(P);
        Ret(Format(P.Next()));
        Finish_RepRO(P, 'ret=No n1={|} host=H3 line=1/abcd read={|} ret=No move={|} host=H3 line=1/abcd read={|} H1.1=a1;H2.1=a2;H3.1=a3; close={TestWrapped|LEN}');
    end;

    [Test]
    procedure Plain_LastNext()
    var
        P: TestPage "NB OVM List";
    begin
        Start_Plain(P, 3, '3');
        Ret(Format(P.Next()));
        Finish_Plain(P, 'ret=Yes move={StringLengthExceeded|LEN} host=H3 line=1/abcd read={|} H1.1=a1;H2.1=a2;H3.1=a3; close={Dialog|P7OK}');
    end;

    [Test]
    procedure Plain_LastNextNext()
    var
        P: TestPage "NB OVM List";
    begin
        Start_Plain(P, 3, '3');
        Ret(Format(P.Next())); Err('n1'); Look_Plain(P);
        Ret(Format(P.Next()));
        Finish_Plain(P, 'ret=Yes n1={StringLengthExceeded|LEN} host=H3 line=1/abcd read={|} ret=No move={|} host=H3 line=1/abcd read={|} H1.1=a1;H2.1=a2;H3.1=a3; close={Dialog|P7OK}');
    end;

    [Test]
    procedure NoIns_MidNext()
    var
        P: TestPage "NB OVM NoIns List";
    begin
        Start_NoIns(P, 3, '1');
        Ret(Format(P.Next()));
        Finish_NoIns(P, 'ret=Yes move={StringLengthExceeded|LEN} host=H2 line=1/abcd read={|} H1.1=a1;H2.1=a2;H3.1=a3; close={Dialog|P7OK}');
    end;

    [Test]
    procedure NextTrg_LastNext()
    var
        P: TestPage "NB OVM NextTrg List";
    begin
        Start_NextTrg(P, 3, '3');
        Ret(Format(P.Next()));
        Finish_NextTrg(P, 'ret=Yes move={StringLengthExceeded|LEN} host=H3 line=1/abcd read={|} H1.1=a1;H2.1=a2;H3.1=a3; close={Dialog|P7OK}');
    end;

    [Test]
    procedure FindTrg_LastNext()
    var
        P: TestPage "NB OVM FindTrg List";
    begin
        Start_FindTrg(P, 3, '3');
        Ret(Format(P.Next()));
        Finish_FindTrg(P, 'ret=Yes move={StringLengthExceeded|LEN} host=H3 line=1/abcd read={|} H1.1=a1;H2.1=a2;H3.1=a3; close={Dialog|P7OK}');
    end;

    [Test]
    procedure C_C1Key1()
    var
        P: TestPage "NB OVM Card";
    begin
        Start_C(P, 3, '1');
        P.New();
        Err('new'); Look_C(P);
        Ret(Format(P.GoToKey('H1')));
        Finish_C(P, 'new={|} host= line=1/abcd read={|} ret=Yes move={|} host=H1 line=1/abcd read={|} H1.1=a1;H2.1=a2;H3.1=a3; close={TestWrapped|LEN}');
    end;

    [Test]
    procedure C_C1Key2()
    var
        P: TestPage "NB OVM Card";
    begin
        Start_C(P, 3, '1');
        P.New();
        Err('new'); Look_C(P);
        Ret(Format(P.GoToKey('H2')));
        Finish_C(P, 'new={|} host= line=1/abcd read={|} ret=Yes move={StringLengthExceeded|LEN} host=H2 line=1/abcd read={|} H1.1=a1;H2.1=a2;H3.1=a3; close={Dialog|P7OK}');
    end;

    [Test]
    procedure C_C3Key1()
    var
        P: TestPage "NB OVM Card";
    begin
        Start_C(P, 3, '3');
        P.New();
        Err('new'); Look_C(P);
        Ret(Format(P.GoToKey('H1')));
        Finish_C(P, 'new={|} host= line=1/abcd read={|} ret=Yes move={StringLengthExceeded|LEN} host=H1 line=1/abcd read={|} H1.1=a1;H2.1=a2;H3.1=a3; close={Dialog|P7OK}');
    end;

    [Test]
    procedure C_C1First()
    var
        P: TestPage "NB OVM Card";
    begin
        Start_C(P, 3, '1');
        P.New();
        Err('new'); Look_C(P);
        Ret(Format(P.First()));
        Finish_C(P, 'new={|} host= line=1/abcd read={|} ret=Yes move={|} host=H1 line=1/abcd read={|} H1.1=a1;H2.1=a2;H3.1=a3; close={TestWrapped|LEN}');
    end;

    [Test]
    procedure C_C3First()
    var
        P: TestPage "NB OVM Card";
    begin
        Start_C(P, 3, '3');
        P.New();
        Err('new'); Look_C(P);
        Ret(Format(P.First()));
        Finish_C(P, 'new={|} host= line=1/abcd read={|} ret=Yes move={StringLengthExceeded|LEN} host=H1 line=1/abcd read={|} H1.1=a1;H2.1=a2;H3.1=a3; close={Dialog|P7OK}');
    end;

    [Test]
    procedure C_C1Only()
    var
        P: TestPage "NB OVM Card";
    begin
        Start_C(P, 3, '1');
        P.New();
        Err('new'); Look_C(P);
        Finish_C(P, 'new={|} host= line=1/abcd read={|} move={|} host= line=1/abcd read={|} H1.1=a1;H2.1=a2;H3.1=a3; close={TestWrapped|LEN}');
    end;

    [Test]
    procedure L_C1Key3()
    var
        P: TestPage "NB OVM List";
    begin
        Start_L(P, 3, '1');
        P.New();
        Err('new'); Look_L(P);
        Ret(Format(P.GoToKey('H3')));
        Finish_L(P, 'new={|} host= line=1/abcd read={|} ret=Yes move={StringLengthExceeded|LEN} host=H3 line=1/abcd read={|} H1.1=a1;H2.1=a2;H3.1=a3; close={Dialog|P7OK}');
    end;

    [Test]
    procedure L_C3Key3()
    var
        P: TestPage "NB OVM List";
    begin
        Start_L(P, 3, '3');
        P.New();
        Err('new'); Look_L(P);
        Ret(Format(P.GoToKey('H3')));
        Finish_L(P, 'new={|} host= line=1/abcd read={|} ret=Yes move={StringLengthExceeded|LEN} host=H3 line=1/abcd read={|} H1.1=a1;H2.1=a2;H3.1=a3; close={Dialog|P7OK}');
    end;

    [Test]
    procedure C_C1Next()
    var
        P: TestPage "NB OVM Card";
    begin
        Start_C(P, 3, '1');
        P.New();
        Err('new'); Look_C(P);
        Ret(Format(P.Next()));
        Finish_C(P, 'new={|} host= line=1/abcd read={|} ret=Yes move={|} host=H1 line=1/abcd read={|} H1.1=a1;H2.1=a2;H3.1=a3; close={TestWrapped|LEN}');
    end;

    [Test]
    procedure L_C1Next()
    var
        P: TestPage "NB OVM List";
    begin
        Start_L(P, 3, '1');
        P.New();
        Err('new'); Look_L(P);
        Ret(Format(P.Next()));
        Finish_L(P, 'new={|} host= line=1/abcd read={|} ret=No move={StringLengthExceeded|LEN} host=H1 line=1/abcd read={|} H1.1=a1;H2.1=a2;H3.1=a3; close={Dialog|P7OK}');
    end;

    [Test]
    procedure C_D1Key1()
    var
        P: TestPage "NB OVM Card";
    begin
        Start_C(P, 3, '1');
        asserterror P.Close();
        Err('c1'); Look_C(P);
        Ret(Format(P.GoToKey('H1')));
        Finish_C(P, 'c1={TestWrapped|LEN} host=H1 line=1/abcd read={|} ret=Yes move={|} host=H1 line=1/abcd read={|} H1.1=a1;H2.1=a2;H3.1=a3; close={Dialog|P7OK}');
    end;

    [Test]
    procedure C_D1First()
    var
        P: TestPage "NB OVM Card";
    begin
        Start_C(P, 3, '1');
        asserterror P.Close();
        Err('c1'); Look_C(P);
        Ret(Format(P.First()));
        Finish_C(P, 'c1={TestWrapped|LEN} host=H1 line=1/abcd read={|} ret=Yes move={|} host=H1 line=1/abcd read={|} H1.1=a1;H2.1=a2;H3.1=a3; close={Dialog|P7OK}');
    end;

    [Test]
    procedure C_D3Key1()
    var
        P: TestPage "NB OVM Card";
    begin
        Start_C(P, 3, '3');
        asserterror P.Close();
        Err('c1'); Look_C(P);
        Ret(Format(P.GoToKey('H1')));
        Finish_C(P, 'c1={TestWrapped|LEN} host=H3 line=1/abcd read={|} ret=Yes move={|} host=H1 line=1/abcd read={|} H1.1=a1;H2.1=a2;H3.1=a3; close={Dialog|P7OK}');
    end;

    [Test]
    procedure C_D3Next()
    var
        P: TestPage "NB OVM Card";
    begin
        Start_C(P, 3, '3');
        asserterror P.Close();
        Err('c1'); Look_C(P);
        Ret(Format(P.Next()));
        Finish_C(P, 'c1={TestWrapped|LEN} host=H3 line=1/abcd read={|} ret=No move={|} host=H3 line=1/abcd read={|} H1.1=a1;H2.1=a2;H3.1=a3; close={Dialog|P7OK}');
    end;

    [Test]
    procedure C_D3First()
    var
        P: TestPage "NB OVM Card";
    begin
        Start_C(P, 3, '3');
        asserterror P.Close();
        Err('c1'); Look_C(P);
        Ret(Format(P.First()));
        Finish_C(P, 'c1={TestWrapped|LEN} host=H3 line=1/abcd read={|} ret=Yes move={|} host=H1 line=1/abcd read={|} H1.1=a1;H2.1=a2;H3.1=a3; close={Dialog|P7OK}');
    end;

    [Test]
    procedure D_D3First()
    var
        P: TestPage "NB OVM Document";
    begin
        Start_D(P, 3, '3');
        asserterror P.Close();
        Err('c1'); Look_D(P);
        Ret(Format(P.First()));
        Finish_D(P, 'c1={TestWrapped|LEN} host=H3 line=1/abcd read={|} ret=Yes move={|} host=H1 line=1/abcd read={|} H1.1=a1;H2.1=a2;H3.1=a3; close={Dialog|P7OK}');
    end;

    [Test]
    procedure L_D1Key3()
    var
        P: TestPage "NB OVM List";
    begin
        Start_L(P, 3, '1');
        asserterror P.Close();
        Err('c1'); Look_L(P);
        Ret(Format(P.GoToKey('H3')));
        Finish_L(P, 'c1={TestWrapped|LEN} host=H1 line=1/abcd read={|} ret=Yes move={|} host=H3 line=1/abcd read={|} H1.1=a1;H2.1=a2;H3.1=a3; close={Dialog|P7OK}');
    end;

    [Test]
    procedure L_D1Next()
    var
        P: TestPage "NB OVM List";
    begin
        Start_L(P, 3, '1');
        asserterror P.Close();
        Err('c1'); Look_L(P);
        Ret(Format(P.Next()));
        Finish_L(P, 'c1={TestWrapped|LEN} host=H1 line=1/abcd read={|} ret=Yes move={|} host=H2 line=1/abcd read={|} H1.1=a1;H2.1=a2;H3.1=a3; close={Dialog|P7OK}');
    end;

    [Test]
    procedure L_D3Key1()
    var
        P: TestPage "NB OVM List";
    begin
        Start_L(P, 3, '3');
        asserterror P.Close();
        Err('c1'); Look_L(P);
        Ret(Format(P.GoToKey('H1')));
        Finish_L(P, 'c1={TestWrapped|LEN} host=H3 line=1/abcd read={|} ret=Yes move={|} host=H1 line=1/abcd read={|} H1.1=a1;H2.1=a2;H3.1=a3; close={Dialog|P7OK}');
    end;

    [Test]
    procedure L_D3Next()
    var
        P: TestPage "NB OVM List";
    begin
        Start_L(P, 3, '3');
        asserterror P.Close();
        Err('c1'); Look_L(P);
        Ret(Format(P.Next()));
        Finish_L(P, 'c1={TestWrapped|LEN} host=H3 line=1/abcd read={|} ret=No move={|} host=H3 line=1/abcd read={|} H1.1=a1;H2.1=a2;H3.1=a3; close={Dialog|P7OK}');
    end;

    [Test]
    procedure L_D3First()
    var
        P: TestPage "NB OVM List";
    begin
        Start_L(P, 3, '3');
        asserterror P.Close();
        Err('c1'); Look_L(P);
        Ret(Format(P.First()));
        Finish_L(P, 'c1={TestWrapped|LEN} host=H3 line=1/abcd read={|} ret=Yes move={|} host=H1 line=1/abcd read={|} H1.1=a1;H2.1=a2;H3.1=a3; close={Dialog|P7OK}');
    end;

    [Test]
    procedure C_E1S1Miss()
    var
        P: TestPage "NB OVM Card";
        H: Record "NB OVM Head";
    begin
        Start_C(P, 1, '1');
        H."No." := 'ZZ';
        Ret(Format(P.GoToRecord(H)));
        Finish_C(P, 'ret=No move={|} host=H1 line=1/abcd read={|} H1.1=a1; close={TestWrapped|LEN}');
    end;

    [Test]
    procedure C_E2S1Miss()
    var
        P: TestPage "NB OVM Card";
        H: Record "NB OVM Head";
    begin
        Start_C(P, 2, '1');
        H."No." := 'ZZ';
        Ret(Format(P.GoToRecord(H)));
        Finish_C(P, 'ret=No move={StringLengthExceeded|LEN} host=H1 line=1/abcd read={|} H1.1=a1;H2.1=a2; close={Dialog|P7OK}');
    end;

    [Test]
    procedure D_E2S1Miss()
    var
        P: TestPage "NB OVM Document";
        H: Record "NB OVM Head";
    begin
        Start_D(P, 2, '1');
        H."No." := 'ZZ';
        Ret(Format(P.GoToRecord(H)));
        Finish_D(P, 'ret=No move={StringLengthExceeded|LEN} host=H1 line=1/abcd read={|} H1.1=a1;H2.1=a2; close={Dialog|P7OK}');
    end;

    [Test]
    procedure L_E1S1Miss()
    var
        P: TestPage "NB OVM List";
        H: Record "NB OVM Head";
    begin
        Start_L(P, 1, '1');
        H."No." := 'ZZ';
        Ret(Format(P.GoToRecord(H)));
        Finish_L(P, 'ret=No move={StringLengthExceeded|LEN} host=H1 line=1/abcd read={|} H1.1=a1; close={Dialog|P7OK}');
    end;

    [Test]
    procedure L_E3S2Miss()
    var
        P: TestPage "NB OVM List";
        H: Record "NB OVM Head";
    begin
        Start_L(P, 3, '2');
        H."No." := 'ZZ';
        Ret(Format(P.GoToRecord(H)));
        Finish_L(P, 'ret=No move={StringLengthExceeded|LEN} host=H2 line=1/abcd read={|} H1.1=a1;H2.1=a2;H3.1=a3; close={Dialog|P7OK}');
    end;
}

page 78645 "NB OVM NoIns List"
{
    PageType = List;
    SourceTable = "NB OVM Head";
    InsertAllowed = false;
    layout { area(Content) { repeater(G) { field("No."; Rec."No.") { ApplicationArea = All; } } part(Lines; "NB OVM Lines") { ApplicationArea = All; SubPageLink = Doc = field("No."); } } }
}

page 78646 "NB OVM RepRO List"
{
    PageType = List;
    SourceTable = "NB OVM Head";
    
    layout { area(Content) { repeater(G) { Editable = false; field("No."; Rec."No.") { ApplicationArea = All; } } part(Lines; "NB OVM Lines") { ApplicationArea = All; SubPageLink = Doc = field("No."); } } }
}

page 78647 "NB OVM NextTrg List"
{
    PageType = List;
    SourceTable = "NB OVM Head";
    
    layout { area(Content) { repeater(G) { field("No."; Rec."No.") { ApplicationArea = All; } } part(Lines; "NB OVM Lines") { ApplicationArea = All; SubPageLink = Doc = field("No."); } } }

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;
}

page 78648 "NB OVM FindTrg List"
{
    PageType = List;
    SourceTable = "NB OVM Head";
    
    layout { area(Content) { repeater(G) { field("No."; Rec."No.") { ApplicationArea = All; } } part(Lines; "NB OVM Lines") { ApplicationArea = All; SubPageLink = Doc = field("No."); } } }

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;
}

page 78649 "NB OVM Document"
{
    PageType = Document;
    SourceTable = "NB OVM Head";
    
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Lines; "NB OVM Lines") { ApplicationArea = All; SubPageLink = Doc = field("No."); } } }
}
