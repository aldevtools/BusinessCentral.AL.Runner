codeunit 53110 "MRK Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "MRK Log";
        Setup: Codeunit "MRK Setup";
        Try: Codeunit "MRK Try";
        Answers: Codeunit "MRK Answers";

    local procedure Start()
    var
        Row: Record "MRK Row";
    begin
        Row.DeleteAll(false);
        Row.K := 'OLD2';
        Row.V := 'stored2';
        Row.Insert(false);
        Row.K := 'OLD3';
        Row.V := 'stored3';
        Row.Insert(false);
        Log.Reset();
        Setup.Reset();
        Commit();
    end;

    local procedure Error80(): Text
    begin
        exit(GetLastErrorCode() + ' ' + CopyStr(GetLastErrorText(), 1, 60));
    end;

    // A duplicate Insert still pending is raised by the next access of the table: the rows are read in a TryFunction.
    [TryFunction]
    local procedure ReadRows(var Seen: Text)
    var
        R: Record "MRK Row";
    begin
        if R.FindSet() then
            repeat
                Seen += StrSubstNo(' %1=%2', R.K, R.V);
            until R.Next() = 0;
    end;

    // What the statement left: its last error, the pending error, the rows and the log; equal to the answer of main.
    local procedure Verify(TestName: Text; Returned: Text)
    var
        Err: Text;
        Seen: Text;
        Pending: Text;
        Got: Text;
    begin
        Err := Error80();
        if not ReadRows(Seen) then
            Pending := GetLastErrorCode();
        Got := StrSubstNo('rows%1; log%2; returned %3; error %4; pending %5', Seen, Log.Dump(), Returned, Err, Pending);
        if Got <> Answers.Answer(TestName) then
            Error('%1 differs from main: got [%2]', TestName, Got);
    end;

    [Test]
    procedure Measured_SameStep_Modify()
    var
        Row: Record "MRK Row";
        Ok: Boolean;
    begin
        Start();
        Setup.Arm('EM', 2);
        Row.Get('OLD2');
        Row.V := 'x';
        ClearLastError();
        Row.Modify(true);
        Verify('Measured_SameStep_Modify', Format(Ok));
    end;

    [Test]
    procedure Measured_DupInsertStep_Modify()
    var
        Row: Record "MRK Row";
        Ok: Boolean;
    begin
        Start();
        Setup.Arm('EM', 4);
        Row.Get('OLD2');
        Row.V := 'x';
        ClearLastError();
        Row.Modify(true);
        Verify('Measured_DupInsertStep_Modify', Format(Ok));
    end;

    [Test]
    procedure Measured_SameStep_Delete()
    var
        Row: Record "MRK Row";
        Ok: Boolean;
    begin
        Start();
        Setup.Arm('ED', 2);
        Row.Get('OLD2');
        ClearLastError();
        Row.Delete(true);
        Verify('Measured_SameStep_Delete', Format(Ok));
    end;

    [Test]
    procedure Mix_OtherStep_BodyWrite_Modify()
    var
        Row: Record "MRK Row";
        Ok: Boolean;
    begin
        Start();
        Setup.Arm('EM', 1);
        Setup.Arm('BODY', 1);
        Row.Get('OLD2');
        Row.V := 'x';
        ClearLastError();
        Row.Modify(true);
        Verify('Mix_OtherStep_BodyWrite_Modify', Format(Ok));
    end;

    [Test]
    procedure Mix_OtherStep_SubscriberWrite_Modify()
    var
        Row: Record "MRK Row";
        Ok: Boolean;
    begin
        Start();
        Setup.Arm('EBM', 1);
        Setup.Arm('SBM', 6);
        Row.Get('OLD2');
        Row.V := 'x';
        ClearLastError();
        Row.Modify(true);
        Verify('Mix_OtherStep_SubscriberWrite_Modify', Format(Ok));
    end;

    [Test]
    procedure Mix_OtherStep_ModifyAll_Modify()
    var
        Row: Record "MRK Row";
        Ok: Boolean;
    begin
        Start();
        Setup.Arm('EM', 1);
        Setup.Arm('EM2', 5);
        Row.Get('OLD2');
        Row.V := 'x';
        ClearLastError();
        Row.Modify(true);
        Verify('Mix_OtherStep_ModifyAll_Modify', Format(Ok));
    end;

    [Test]
    procedure Mix_OtherStep_ModifyFalse_Modify()
    var
        Row: Record "MRK Row";
        Ok: Boolean;
    begin
        Start();
        Setup.Arm('EM', 1);
        Setup.Arm('EM2', 6);
        Row.Get('OLD2');
        Row.V := 'x';
        ClearLastError();
        Row.Modify(true);
        Verify('Mix_OtherStep_ModifyFalse_Modify', Format(Ok));
    end;

    [Test]
    procedure Mix_NewInsertStep_DupInsertFalseSubscriber_Modify()
    var
        Row: Record "MRK Row";
        Ok: Boolean;
    begin
        Start();
        Setup.Arm('EBM', 3);
        Setup.Arm('SBM', 7);
        Row.Get('OLD2');
        Row.V := 'x';
        ClearLastError();
        Row.Modify(true);
        Verify('Mix_NewInsertStep_DupInsertFalseSubscriber_Modify', Format(Ok));
    end;

    [Test]
    procedure Mix_NewInsertStep_ModifyAll_Modify()
    var
        Row: Record "MRK Row";
        Ok: Boolean;
    begin
        Start();
        Setup.Arm('EM', 3);
        Setup.Arm('EM2', 5);
        Row.Get('OLD2');
        Row.V := 'x';
        ClearLastError();
        Row.Modify(true);
        Verify('Mix_NewInsertStep_ModifyAll_Modify', Format(Ok));
    end;

    [Test]
    procedure Mix_SameStep_BodyWrite_Modify()
    var
        Row: Record "MRK Row";
        Ok: Boolean;
    begin
        Start();
        Setup.Arm('EM', 2);
        Setup.Arm('BODY', 1);
        Row.Get('OLD2');
        Row.V := 'x';
        ClearLastError();
        Row.Modify(true);
        Verify('Mix_SameStep_BodyWrite_Modify', Format(Ok));
    end;

    [Test]
    procedure Mix_SameStep_ModifyFalse_Modify()
    var
        Row: Record "MRK Row";
        Ok: Boolean;
    begin
        Start();
        Setup.Arm('EM', 2);
        Setup.Arm('EM2', 6);
        Row.Get('OLD2');
        Row.V := 'x';
        ClearLastError();
        Row.Modify(true);
        Verify('Mix_SameStep_ModifyFalse_Modify', Format(Ok));
    end;


    [Test]
    procedure Mix_OtherStep_BodyWrite_Delete()
    var
        Row: Record "MRK Row";
        Ok: Boolean;
    begin
        Start();
        Setup.Arm('ED', 1);
        Setup.Arm('BODYD', 1);
        Row.Get('OLD2');
        ClearLastError();
        Row.Delete(true);
        Verify('Mix_OtherStep_BodyWrite_Delete', Format(Ok));
    end;

    [Test]
    procedure Try_ModifyTrue_SameStep_Used()
    var
        Row: Record "MRK Row";
        Ok: Boolean;
    begin
        Start();
        Setup.Arm('EM', 2);
        Row.Get('OLD2');
        Row.V := 'x';
        ClearLastError();
        Ok := Try.ModifyTrue(Row);
        Verify('Try_ModifyTrue_SameStep_Used', Format(Ok));
    end;

    [Test]
    procedure Try_ModifyTrue_SameStep_Statement()
    var
        Row: Record "MRK Row";
        Ok: Boolean;
    begin
        Start();
        Setup.Arm('EM', 2);
        Row.Get('OLD2');
        Row.V := 'x';
        ClearLastError();
        Try.ModifyTrue(Row);
        Verify('Try_ModifyTrue_SameStep_Statement', Format(Ok));
    end;

    [Test]
    procedure Try_ModifyTrue_DupInsertStep_Used()
    var
        Row: Record "MRK Row";
        Ok: Boolean;
    begin
        Start();
        Setup.Arm('EM', 4);
        Row.Get('OLD2');
        Row.V := 'x';
        ClearLastError();
        Ok := Try.ModifyTrue(Row);
        Verify('Try_ModifyTrue_DupInsertStep_Used', Format(Ok));
    end;

    [Test]
    procedure Try_ModifyTrue_DupInsertStep_Statement()
    var
        Row: Record "MRK Row";
        Ok: Boolean;
    begin
        Start();
        Setup.Arm('EM', 4);
        Row.Get('OLD2');
        Row.V := 'x';
        ClearLastError();
        Try.ModifyTrue(Row);
        Verify('Try_ModifyTrue_DupInsertStep_Statement', Format(Ok));
    end;

    [Test]
    procedure Try_Rename_SameStep_Used()
    var
        Row: Record "MRK Row";
        Ok: Boolean;
    begin
        Start();
        Setup.Arm('ER', 2);
        Row.Get('OLD2');
        ClearLastError();
        Ok := Try.RenameTo(Row, 'REN');
        Verify('Try_Rename_SameStep_Used', Format(Ok));
    end;

    [Test]
    procedure Try_Rename_DupInsertStep_Used()
    var
        Row: Record "MRK Row";
        Ok: Boolean;
    begin
        Start();
        Setup.Arm('ER', 4);
        Row.Get('OLD2');
        ClearLastError();
        Ok := Try.RenameTo(Row, 'REN');
        Verify('Try_Rename_DupInsertStep_Used', Format(Ok));
    end;

    [Test]
    procedure Try_DeleteTrue_SameStep_Used()
    var
        Row: Record "MRK Row";
        Ok: Boolean;
    begin
        Start();
        Setup.Arm('ED', 2);
        Row.Get('OLD2');
        ClearLastError();
        Ok := Try.DeleteTrue(Row);
        Verify('Try_DeleteTrue_SameStep_Used', Format(Ok));
    end;
}
