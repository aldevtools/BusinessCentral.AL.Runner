codeunit 78962 "NBF Find List View"
{
    Subtype = Test;

    local procedure Setup(var P: TestPage "NBF List"; Codes: Text; Stand: Code[10])
    var
        Row: Record "NBF Row";
        C: Text;
    begin
        Row.DeleteAll();
        foreach C in Codes.Split(',') do begin
            Row."Code" := CopyStr(C, 1, 10);
            Row.Descr := CopyStr(LowerCase(C), 1, 30);
            Row.Insert();
        end;
        Commit();
        P.OpenView();
        P.GoToKey(Stand);
        Row.Get(Stand);
        Row.Delete();
        Commit();
        ClearLastError();
    end;

    [TryFunction]
    local procedure Cur(var P: TestPage "NBF List"; var V: Text)
    begin
        V := P."Code".Value() + '/' + P.Descr.Value();
    end;

    local procedure Report(var P: TestPage "NBF List"; Expected: Text)
    var
        T: Text;
        C: Text;
        V: Text;
    begin
        T := GetLastErrorText();
        C := GetLastErrorCode();
        if not Cur(P, V) then
            V := 'unreadable:' + GetLastErrorText();
        if StrSubstNo('OBS|%1|%2|cur=%3', T, C, V) <> Expected then
            Error('OBS|%1|%2|cur=%3', T, C, V);
    end;

    [Test]
    procedure FindFirstField_Hit_Used()
    var
        P: TestPage "NBF List";
    begin
        Setup(P, 'A,B,C', 'B');
        asserterror
        begin
            Error('ret=%1', P.FindFirstField(P.Descr, 'c'));
        end;
        Report(P, 'OBS|ret=Yes|Dialog|cur=C/c');
    end;

    [Test]
    procedure FindFirstField_Hit_Stmt()
    var
        P: TestPage "NBF List";
    begin
        Setup(P, 'A,B,C', 'B');
        asserterror
        begin
            P.FindFirstField(P.Descr, 'c');
            Error('noerr');
        end;
        Report(P, 'OBS|noerr|Dialog|cur=C/c');
    end;

    [Test]
    procedure FindFirstField_Miss_Used()
    var
        P: TestPage "NBF List";
    begin
        Setup(P, 'A,B,C', 'B');
        asserterror
        begin
            Error('ret=%1', P.FindFirstField(P.Descr, 'z'));
        end;
        Report(P, 'OBS|ret=No|Dialog|cur=B/b');
    end;

    [Test]
    procedure FindFirstField_Miss_Stmt()
    var
        P: TestPage "NBF List";
    begin
        Setup(P, 'A,B,C', 'B');
        asserterror
        begin
            P.FindFirstField(P.Descr, 'z');
            Error('noerr');
        end;
        Report(P, 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=B/b');
    end;

    [Test]
    procedure FindFirstField_Nothing_Used()
    var
        P: TestPage "NBF List";
    begin
        Setup(P, 'A', 'A');
        asserterror
        begin
            Error('ret=%1', P.FindFirstField(P.Descr, 'z'));
        end;
        Report(P, 'OBS|ret=No|Dialog|cur=A/a');
    end;

    [Test]
    procedure FindFirstField_Nothing_Stmt()
    var
        P: TestPage "NBF List";
    begin
        Setup(P, 'A', 'A');
        asserterror
        begin
            P.FindFirstField(P.Descr, 'z');
            Error('noerr');
        end;
        Report(P, 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=A/a');
    end;

    [Test]
    procedure FindNextField_Hit_Used()
    var
        P: TestPage "NBF List";
    begin
        Setup(P, 'A,B,C', 'A');
        asserterror
        begin
            Error('ret=%1', P.FindNextField(P.Descr, 'c'));
        end;
        Report(P, 'OBS|ret=Yes|Dialog|cur=C/c');
    end;

    [Test]
    procedure FindNextField_Hit_Stmt()
    var
        P: TestPage "NBF List";
    begin
        Setup(P, 'A,B,C', 'A');
        asserterror
        begin
            P.FindNextField(P.Descr, 'c');
            Error('noerr');
        end;
        Report(P, 'OBS|noerr|Dialog|cur=C/c');
    end;

    [Test]
    procedure FindNextField_Miss_Used()
    var
        P: TestPage "NBF List";
    begin
        Setup(P, 'A,B,C', 'A');
        asserterror
        begin
            Error('ret=%1', P.FindNextField(P.Descr, 'z'));
        end;
        Report(P, 'OBS|ret=No|Dialog|cur=A/a');
    end;

    [Test]
    procedure FindNextField_Miss_Stmt()
    var
        P: TestPage "NBF List";
    begin
        Setup(P, 'A,B,C', 'A');
        asserterror
        begin
            P.FindNextField(P.Descr, 'z');
            Error('noerr');
        end;
        Report(P, 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=A/a');
    end;

    [Test]
    procedure FindNextField_Nothing_Used()
    var
        P: TestPage "NBF List";
    begin
        Setup(P, 'A,B,C', 'C');
        asserterror
        begin
            Error('ret=%1', P.FindNextField(P.Descr, 'z'));
        end;
        Report(P, 'OBS|ret=No|Dialog|cur=C/c');
    end;

    [Test]
    procedure FindNextField_Nothing_Stmt()
    var
        P: TestPage "NBF List";
    begin
        Setup(P, 'A,B,C', 'C');
        asserterror
        begin
            P.FindNextField(P.Descr, 'z');
            Error('noerr');
        end;
        Report(P, 'OBS|noerr|Dialog|cur=C/c');
    end;

    [Test]
    procedure FindPreviousField_Hit_Used()
    var
        P: TestPage "NBF List";
    begin
        Setup(P, 'A,B,C', 'C');
        asserterror
        begin
            Error('ret=%1', P.FindPreviousField(P.Descr, 'a'));
        end;
        Report(P, 'OBS|ret=Yes|Dialog|cur=A/a');
    end;

    [Test]
    procedure FindPreviousField_Hit_Stmt()
    var
        P: TestPage "NBF List";
    begin
        Setup(P, 'A,B,C', 'C');
        asserterror
        begin
            P.FindPreviousField(P.Descr, 'a');
            Error('noerr');
        end;
        Report(P, 'OBS|noerr|Dialog|cur=A/a');
    end;

    [Test]
    procedure FindPreviousField_Miss_Used()
    var
        P: TestPage "NBF List";
    begin
        Setup(P, 'A,B,C', 'C');
        asserterror
        begin
            Error('ret=%1', P.FindPreviousField(P.Descr, 'z'));
        end;
        Report(P, 'OBS|ret=No|Dialog|cur=C/c');
    end;

    [Test]
    procedure FindPreviousField_Miss_Stmt()
    var
        P: TestPage "NBF List";
    begin
        Setup(P, 'A,B,C', 'C');
        asserterror
        begin
            P.FindPreviousField(P.Descr, 'z');
            Error('noerr');
        end;
        Report(P, 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=C/c');
    end;

    [Test]
    procedure FindPreviousField_Nothing_Used()
    var
        P: TestPage "NBF List";
    begin
        Setup(P, 'A,B,C', 'A');
        asserterror
        begin
            Error('ret=%1', P.FindPreviousField(P.Descr, 'z'));
        end;
        Report(P, 'OBS|ret=No|Dialog|cur=A/a');
    end;

    [Test]
    procedure FindPreviousField_Nothing_Stmt()
    var
        P: TestPage "NBF List";
    begin
        Setup(P, 'A,B,C', 'A');
        asserterror
        begin
            P.FindPreviousField(P.Descr, 'z');
            Error('noerr');
        end;
        Report(P, 'OBS|noerr|Dialog|cur=A/a');
    end;
}

codeunit 78963 "NBF Find Card View"
{
    Subtype = Test;

    local procedure Setup(var P: TestPage "NBF Card"; Codes: Text; Stand: Code[10])
    var
        Row: Record "NBF Row";
        C: Text;
    begin
        Row.DeleteAll();
        foreach C in Codes.Split(',') do begin
            Row."Code" := CopyStr(C, 1, 10);
            Row.Descr := CopyStr(LowerCase(C), 1, 30);
            Row.Insert();
        end;
        Commit();
        P.OpenView();
        P.GoToKey(Stand);
        Row.Get(Stand);
        Row.Delete();
        Commit();
        ClearLastError();
    end;

    [TryFunction]
    local procedure Cur(var P: TestPage "NBF Card"; var V: Text)
    begin
        V := P."Code".Value() + '/' + P.Descr.Value();
    end;

    local procedure Report(var P: TestPage "NBF Card"; Expected: Text)
    var
        T: Text;
        C: Text;
        V: Text;
    begin
        T := GetLastErrorText();
        C := GetLastErrorCode();
        if not Cur(P, V) then
            V := 'unreadable:' + GetLastErrorText();
        if StrSubstNo('OBS|%1|%2|cur=%3', T, C, V) <> Expected then
            Error('OBS|%1|%2|cur=%3', T, C, V);
    end;

    [Test]
    procedure FindFirstField_Hit_Used()
    var
        P: TestPage "NBF Card";
    begin
        Setup(P, 'A,B,C', 'B');
        asserterror
        begin
            Error('ret=%1', P.FindFirstField(P.Descr, 'c'));
        end;
        Report(P, 'OBS|ret=Yes|Dialog|cur=C/c');
    end;

    [Test]
    procedure FindFirstField_Hit_Stmt()
    var
        P: TestPage "NBF Card";
    begin
        Setup(P, 'A,B,C', 'B');
        asserterror
        begin
            P.FindFirstField(P.Descr, 'c');
            Error('noerr');
        end;
        Report(P, 'OBS|noerr|Dialog|cur=C/c');
    end;

    [Test]
    procedure FindFirstField_Miss_Used()
    var
        P: TestPage "NBF Card";
    begin
        Setup(P, 'A,B,C', 'B');
        asserterror
        begin
            Error('ret=%1', P.FindFirstField(P.Descr, 'z'));
        end;
        Report(P, 'OBS|ret=No|Dialog|cur=C/c');
    end;

    [Test]
    procedure FindFirstField_Miss_Stmt()
    var
        P: TestPage "NBF Card";
    begin
        Setup(P, 'A,B,C', 'B');
        asserterror
        begin
            P.FindFirstField(P.Descr, 'z');
            Error('noerr');
        end;
        Report(P, 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=C/c');
    end;

    [Test]
    procedure FindFirstField_Nothing_Used()
    var
        P: TestPage "NBF Card";
    begin
        Setup(P, 'A', 'A');
        asserterror
        begin
            Error('ret=%1', P.FindFirstField(P.Descr, 'z'));
        end;
        Report(P, 'OBS|ret=No|Dialog|cur=/');
    end;

    [Test]
    procedure FindFirstField_Nothing_Stmt()
    var
        P: TestPage "NBF Card";
    begin
        Setup(P, 'A', 'A');
        asserterror
        begin
            P.FindFirstField(P.Descr, 'z');
            Error('noerr');
        end;
        Report(P, 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=/');
    end;

    [Test]
    procedure FindNextField_Hit_Used()
    var
        P: TestPage "NBF Card";
    begin
        Setup(P, 'A,B,C', 'A');
        asserterror
        begin
            Error('ret=%1', P.FindNextField(P.Descr, 'c'));
        end;
        Report(P, 'OBS|ret=Yes|Dialog|cur=C/c');
    end;

    [Test]
    procedure FindNextField_Hit_Stmt()
    var
        P: TestPage "NBF Card";
    begin
        Setup(P, 'A,B,C', 'A');
        asserterror
        begin
            P.FindNextField(P.Descr, 'c');
            Error('noerr');
        end;
        Report(P, 'OBS|noerr|Dialog|cur=C/c');
    end;

    [Test]
    procedure FindNextField_Miss_Used()
    var
        P: TestPage "NBF Card";
    begin
        Setup(P, 'A,B,C', 'A');
        asserterror
        begin
            Error('ret=%1', P.FindNextField(P.Descr, 'z'));
        end;
        Report(P, 'OBS|ret=No|Dialog|cur=C/c');
    end;

    [Test]
    procedure FindNextField_Miss_Stmt()
    var
        P: TestPage "NBF Card";
    begin
        Setup(P, 'A,B,C', 'A');
        asserterror
        begin
            P.FindNextField(P.Descr, 'z');
            Error('noerr');
        end;
        Report(P, 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=C/c');
    end;

    [Test]
    procedure FindNextField_Nothing_Used()
    var
        P: TestPage "NBF Card";
    begin
        Setup(P, 'A,B,C', 'C');
        asserterror
        begin
            Error('ret=%1', P.FindNextField(P.Descr, 'z'));
        end;
        Report(P, 'OBS|ret=No|Dialog|cur=C/c');
    end;

    [Test]
    procedure FindNextField_Nothing_Stmt()
    var
        P: TestPage "NBF Card";
    begin
        Setup(P, 'A,B,C', 'C');
        asserterror
        begin
            P.FindNextField(P.Descr, 'z');
            Error('noerr');
        end;
        Report(P, 'OBS|noerr|Dialog|cur=C/c');
    end;

    [Test]
    procedure FindPreviousField_Hit_Used()
    var
        P: TestPage "NBF Card";
    begin
        Setup(P, 'A,B,C', 'C');
        asserterror
        begin
            Error('ret=%1', P.FindPreviousField(P.Descr, 'a'));
        end;
        Report(P, 'OBS|ret=Yes|Dialog|cur=A/a');
    end;

    [Test]
    procedure FindPreviousField_Hit_Stmt()
    var
        P: TestPage "NBF Card";
    begin
        Setup(P, 'A,B,C', 'C');
        asserterror
        begin
            P.FindPreviousField(P.Descr, 'a');
            Error('noerr');
        end;
        Report(P, 'OBS|noerr|Dialog|cur=A/a');
    end;

    [Test]
    procedure FindPreviousField_Miss_Used()
    var
        P: TestPage "NBF Card";
    begin
        Setup(P, 'A,B,C', 'C');
        asserterror
        begin
            Error('ret=%1', P.FindPreviousField(P.Descr, 'z'));
        end;
        Report(P, 'OBS|ret=No|Dialog|cur=B/b');
    end;

    [Test]
    procedure FindPreviousField_Miss_Stmt()
    var
        P: TestPage "NBF Card";
    begin
        Setup(P, 'A,B,C', 'C');
        asserterror
        begin
            P.FindPreviousField(P.Descr, 'z');
            Error('noerr');
        end;
        Report(P, 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=B/b');
    end;

    [Test]
    procedure FindPreviousField_Nothing_Used()
    var
        P: TestPage "NBF Card";
    begin
        Setup(P, 'A,B,C', 'A');
        asserterror
        begin
            Error('ret=%1', P.FindPreviousField(P.Descr, 'z'));
        end;
        Report(P, 'OBS|ret=No|Dialog|cur=A/a');
    end;

    [Test]
    procedure FindPreviousField_Nothing_Stmt()
    var
        P: TestPage "NBF Card";
    begin
        Setup(P, 'A,B,C', 'A');
        asserterror
        begin
            P.FindPreviousField(P.Descr, 'z');
            Error('noerr');
        end;
        Report(P, 'OBS|noerr|Dialog|cur=A/a');
    end;
}

codeunit 78964 "NBF Find List Edit"
{
    Subtype = Test;

    local procedure Setup(var P: TestPage "NBF List"; Codes: Text; Stand: Code[10])
    var
        Row: Record "NBF Row";
        C: Text;
    begin
        Row.DeleteAll();
        foreach C in Codes.Split(',') do begin
            Row."Code" := CopyStr(C, 1, 10);
            Row.Descr := CopyStr(LowerCase(C), 1, 30);
            Row.Insert();
        end;
        Commit();
        P.OpenEdit();
        P.GoToKey(Stand);
        Row.Get(Stand);
        Row.Delete();
        Commit();
        ClearLastError();
    end;

    [TryFunction]
    local procedure Cur(var P: TestPage "NBF List"; var V: Text)
    begin
        V := P."Code".Value() + '/' + P.Descr.Value();
    end;

    local procedure Report(var P: TestPage "NBF List"; Expected: Text)
    var
        T: Text;
        C: Text;
        V: Text;
    begin
        T := GetLastErrorText();
        C := GetLastErrorCode();
        if not Cur(P, V) then
            V := 'unreadable:' + GetLastErrorText();
        if StrSubstNo('OBS|%1|%2|cur=%3', T, C, V) <> Expected then
            Error('OBS|%1|%2|cur=%3', T, C, V);
    end;

    [Test]
    procedure FindFirstField_Hit_Used()
    var
        P: TestPage "NBF List";
    begin
        Setup(P, 'A,B,C', 'B');
        asserterror
        begin
            Error('ret=%1', P.FindFirstField(P.Descr, 'c'));
        end;
        Report(P, 'OBS|ret=Yes|Dialog|cur=C/c');
    end;

    [Test]
    procedure FindFirstField_Hit_Stmt()
    var
        P: TestPage "NBF List";
    begin
        Setup(P, 'A,B,C', 'B');
        asserterror
        begin
            P.FindFirstField(P.Descr, 'c');
            Error('noerr');
        end;
        Report(P, 'OBS|noerr|Dialog|cur=C/c');
    end;

    [Test]
    procedure FindFirstField_Miss_Used()
    var
        P: TestPage "NBF List";
    begin
        Setup(P, 'A,B,C', 'B');
        asserterror
        begin
            Error('ret=%1', P.FindFirstField(P.Descr, 'z'));
        end;
        Report(P, 'OBS|ret=No|Dialog|cur=/');
    end;

    [Test]
    procedure FindFirstField_Miss_Stmt()
    var
        P: TestPage "NBF List";
    begin
        Setup(P, 'A,B,C', 'B');
        asserterror
        begin
            P.FindFirstField(P.Descr, 'z');
            Error('noerr');
        end;
        Report(P, 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=/');
    end;

    [Test]
    procedure FindFirstField_Nothing_Used()
    var
        P: TestPage "NBF List";
    begin
        Setup(P, 'A', 'A');
        asserterror
        begin
            Error('ret=%1', P.FindFirstField(P.Descr, 'z'));
        end;
        Report(P, 'OBS|ret=No|Dialog|cur=/');
    end;

    [Test]
    procedure FindFirstField_Nothing_Stmt()
    var
        P: TestPage "NBF List";
    begin
        Setup(P, 'A', 'A');
        asserterror
        begin
            P.FindFirstField(P.Descr, 'z');
            Error('noerr');
        end;
        Report(P, 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=/');
    end;

    [Test]
    procedure FindNextField_Hit_Used()
    var
        P: TestPage "NBF List";
    begin
        Setup(P, 'A,B,C', 'A');
        asserterror
        begin
            Error('ret=%1', P.FindNextField(P.Descr, 'c'));
        end;
        Report(P, 'OBS|ret=Yes|Dialog|cur=C/c');
    end;

    [Test]
    procedure FindNextField_Hit_Stmt()
    var
        P: TestPage "NBF List";
    begin
        Setup(P, 'A,B,C', 'A');
        asserterror
        begin
            P.FindNextField(P.Descr, 'c');
            Error('noerr');
        end;
        Report(P, 'OBS|noerr|Dialog|cur=C/c');
    end;

    [Test]
    procedure FindNextField_Miss_Used()
    var
        P: TestPage "NBF List";
    begin
        Setup(P, 'A,B,C', 'A');
        asserterror
        begin
            Error('ret=%1', P.FindNextField(P.Descr, 'z'));
        end;
        Report(P, 'OBS|ret=No|Dialog|cur=/');
    end;

    [Test]
    procedure FindNextField_Miss_Stmt()
    var
        P: TestPage "NBF List";
    begin
        Setup(P, 'A,B,C', 'A');
        asserterror
        begin
            P.FindNextField(P.Descr, 'z');
            Error('noerr');
        end;
        Report(P, 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=/');
    end;

    [Test]
    procedure FindNextField_Nothing_Used()
    var
        P: TestPage "NBF List";
    begin
        Setup(P, 'A,B,C', 'C');
        asserterror
        begin
            Error('ret=%1', P.FindNextField(P.Descr, 'z'));
        end;
        Report(P, 'OBS|ret=No|Dialog|cur=/');
    end;

    [Test]
    procedure FindNextField_Nothing_Stmt()
    var
        P: TestPage "NBF List";
    begin
        Setup(P, 'A,B,C', 'C');
        asserterror
        begin
            P.FindNextField(P.Descr, 'z');
            Error('noerr');
        end;
        Report(P, 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=/');
    end;

    [Test]
    procedure FindPreviousField_Hit_Used()
    var
        P: TestPage "NBF List";
    begin
        Setup(P, 'A,B,C', 'C');
        asserterror
        begin
            Error('ret=%1', P.FindPreviousField(P.Descr, 'a'));
        end;
        Report(P, 'OBS|ret=Yes|Dialog|cur=A/a');
    end;

    [Test]
    procedure FindPreviousField_Hit_Stmt()
    var
        P: TestPage "NBF List";
    begin
        Setup(P, 'A,B,C', 'C');
        asserterror
        begin
            P.FindPreviousField(P.Descr, 'a');
            Error('noerr');
        end;
        Report(P, 'OBS|noerr|Dialog|cur=A/a');
    end;

    [Test]
    procedure FindPreviousField_Miss_Used()
    var
        P: TestPage "NBF List";
    begin
        Setup(P, 'A,B,C', 'C');
        asserterror
        begin
            Error('ret=%1', P.FindPreviousField(P.Descr, 'z'));
        end;
        Report(P, 'OBS|ret=No|Dialog|cur=C/c');
    end;

    [Test]
    procedure FindPreviousField_Miss_Stmt()
    var
        P: TestPage "NBF List";
    begin
        Setup(P, 'A,B,C', 'C');
        asserterror
        begin
            P.FindPreviousField(P.Descr, 'z');
            Error('noerr');
        end;
        Report(P, 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=C/c');
    end;

    [Test]
    procedure FindPreviousField_Nothing_Used()
    var
        P: TestPage "NBF List";
    begin
        Setup(P, 'A,B,C', 'A');
        asserterror
        begin
            Error('ret=%1', P.FindPreviousField(P.Descr, 'z'));
        end;
        Report(P, 'OBS|ret=No|Dialog|cur=A/a');
    end;

    [Test]
    procedure FindPreviousField_Nothing_Stmt()
    var
        P: TestPage "NBF List";
    begin
        Setup(P, 'A,B,C', 'A');
        asserterror
        begin
            P.FindPreviousField(P.Descr, 'z');
            Error('noerr');
        end;
        Report(P, 'OBS|noerr|Dialog|cur=A/a');
    end;
}

codeunit 78965 "NBF Find Card Edit"
{
    Subtype = Test;

    local procedure Setup(var P: TestPage "NBF Card"; Codes: Text; Stand: Code[10])
    var
        Row: Record "NBF Row";
        C: Text;
    begin
        Row.DeleteAll();
        foreach C in Codes.Split(',') do begin
            Row."Code" := CopyStr(C, 1, 10);
            Row.Descr := CopyStr(LowerCase(C), 1, 30);
            Row.Insert();
        end;
        Commit();
        P.OpenEdit();
        P.GoToKey(Stand);
        Row.Get(Stand);
        Row.Delete();
        Commit();
        ClearLastError();
    end;

    [TryFunction]
    local procedure Cur(var P: TestPage "NBF Card"; var V: Text)
    begin
        V := P."Code".Value() + '/' + P.Descr.Value();
    end;

    local procedure Report(var P: TestPage "NBF Card"; Expected: Text)
    var
        T: Text;
        C: Text;
        V: Text;
    begin
        T := GetLastErrorText();
        C := GetLastErrorCode();
        if not Cur(P, V) then
            V := 'unreadable:' + GetLastErrorText();
        if StrSubstNo('OBS|%1|%2|cur=%3', T, C, V) <> Expected then
            Error('OBS|%1|%2|cur=%3', T, C, V);
    end;

    [Test]
    procedure FindFirstField_Hit_Used()
    var
        P: TestPage "NBF Card";
    begin
        Setup(P, 'A,B,C', 'B');
        asserterror
        begin
            Error('ret=%1', P.FindFirstField(P.Descr, 'c'));
        end;
        Report(P, 'OBS|ret=Yes|Dialog|cur=C/c');
    end;

    [Test]
    procedure FindFirstField_Hit_Stmt()
    var
        P: TestPage "NBF Card";
    begin
        Setup(P, 'A,B,C', 'B');
        asserterror
        begin
            P.FindFirstField(P.Descr, 'c');
            Error('noerr');
        end;
        Report(P, 'OBS|noerr|Dialog|cur=C/c');
    end;

    [Test]
    procedure FindFirstField_Miss_Used()
    var
        P: TestPage "NBF Card";
    begin
        Setup(P, 'A,B,C', 'B');
        asserterror
        begin
            Error('ret=%1', P.FindFirstField(P.Descr, 'z'));
        end;
        Report(P, 'OBS|ret=No|Dialog|cur=C/c');
    end;

    [Test]
    procedure FindFirstField_Miss_Stmt()
    var
        P: TestPage "NBF Card";
    begin
        Setup(P, 'A,B,C', 'B');
        asserterror
        begin
            P.FindFirstField(P.Descr, 'z');
            Error('noerr');
        end;
        Report(P, 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=C/c');
    end;

    [Test]
    procedure FindFirstField_Nothing_Used()
    var
        P: TestPage "NBF Card";
    begin
        Setup(P, 'A', 'A');
        asserterror
        begin
            Error('ret=%1', P.FindFirstField(P.Descr, 'z'));
        end;
        Report(P, 'OBS|ret=No|Dialog|cur=/');
    end;

    [Test]
    procedure FindFirstField_Nothing_Stmt()
    var
        P: TestPage "NBF Card";
    begin
        Setup(P, 'A', 'A');
        asserterror
        begin
            P.FindFirstField(P.Descr, 'z');
            Error('noerr');
        end;
        Report(P, 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=/');
    end;

    [Test]
    procedure FindNextField_Hit_Used()
    var
        P: TestPage "NBF Card";
    begin
        Setup(P, 'A,B,C', 'A');
        asserterror
        begin
            Error('ret=%1', P.FindNextField(P.Descr, 'c'));
        end;
        Report(P, 'OBS|ret=Yes|Dialog|cur=C/c');
    end;

    [Test]
    procedure FindNextField_Hit_Stmt()
    var
        P: TestPage "NBF Card";
    begin
        Setup(P, 'A,B,C', 'A');
        asserterror
        begin
            P.FindNextField(P.Descr, 'c');
            Error('noerr');
        end;
        Report(P, 'OBS|noerr|Dialog|cur=C/c');
    end;

    [Test]
    procedure FindNextField_Miss_Used()
    var
        P: TestPage "NBF Card";
    begin
        Setup(P, 'A,B,C', 'A');
        asserterror
        begin
            Error('ret=%1', P.FindNextField(P.Descr, 'z'));
        end;
        Report(P, 'OBS|ret=No|Dialog|cur=C/c');
    end;

    [Test]
    procedure FindNextField_Miss_Stmt()
    var
        P: TestPage "NBF Card";
    begin
        Setup(P, 'A,B,C', 'A');
        asserterror
        begin
            P.FindNextField(P.Descr, 'z');
            Error('noerr');
        end;
        Report(P, 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=C/c');
    end;

    [Test]
    procedure FindNextField_Nothing_Used()
    var
        P: TestPage "NBF Card";
    begin
        Setup(P, 'A,B,C', 'C');
        asserterror
        begin
            Error('ret=%1', P.FindNextField(P.Descr, 'z'));
        end;
        Report(P, 'OBS|ret=No|Dialog|cur=C/c');
    end;

    [Test]
    procedure FindNextField_Nothing_Stmt()
    var
        P: TestPage "NBF Card";
    begin
        Setup(P, 'A,B,C', 'C');
        asserterror
        begin
            P.FindNextField(P.Descr, 'z');
            Error('noerr');
        end;
        Report(P, 'OBS|noerr|Dialog|cur=C/c');
    end;

    [Test]
    procedure FindPreviousField_Hit_Used()
    var
        P: TestPage "NBF Card";
    begin
        Setup(P, 'A,B,C', 'C');
        asserterror
        begin
            Error('ret=%1', P.FindPreviousField(P.Descr, 'a'));
        end;
        Report(P, 'OBS|ret=Yes|Dialog|cur=A/a');
    end;

    [Test]
    procedure FindPreviousField_Hit_Stmt()
    var
        P: TestPage "NBF Card";
    begin
        Setup(P, 'A,B,C', 'C');
        asserterror
        begin
            P.FindPreviousField(P.Descr, 'a');
            Error('noerr');
        end;
        Report(P, 'OBS|noerr|Dialog|cur=A/a');
    end;

    [Test]
    procedure FindPreviousField_Miss_Used()
    var
        P: TestPage "NBF Card";
    begin
        Setup(P, 'A,B,C', 'C');
        asserterror
        begin
            Error('ret=%1', P.FindPreviousField(P.Descr, 'z'));
        end;
        Report(P, 'OBS|ret=No|Dialog|cur=B/b');
    end;

    [Test]
    procedure FindPreviousField_Miss_Stmt()
    var
        P: TestPage "NBF Card";
    begin
        Setup(P, 'A,B,C', 'C');
        asserterror
        begin
            P.FindPreviousField(P.Descr, 'z');
            Error('noerr');
        end;
        Report(P, 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=B/b');
    end;

    [Test]
    procedure FindPreviousField_Nothing_Used()
    var
        P: TestPage "NBF Card";
    begin
        Setup(P, 'A,B,C', 'A');
        asserterror
        begin
            Error('ret=%1', P.FindPreviousField(P.Descr, 'z'));
        end;
        Report(P, 'OBS|ret=No|Dialog|cur=A/a');
    end;

    [Test]
    procedure FindPreviousField_Nothing_Stmt()
    var
        P: TestPage "NBF Card";
    begin
        Setup(P, 'A,B,C', 'A');
        asserterror
        begin
            P.FindPreviousField(P.Descr, 'z');
            Error('noerr');
        end;
        Report(P, 'OBS|noerr|Dialog|cur=A/a');
    end;
}

