codeunit 53260 "NH Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NH Log";

    local procedure Start(S: Text)
    var
        Row: Record "NH Row";
    begin
        Row.DeleteAll(false);
        Put('A');
        Put('B');
        Put('C');
        Log.Reset(S);
        Commit();
    end;

    local procedure Put(K: Code[20])
    var
        Row: Record "NH Row";
    begin
        Row.K := K;
        Row.V := 'stored' + K;
        Row.Insert(false);
    end;

    // The statements end in an error of their own, so an asserterror around them always catches.
    // What the statement raised and what the hook saw in the trigger after the Rename.
    local procedure Outcome()
    begin
        Error('%1 || %2', GetLastErrorText(), Log.GetText());
    end;

    local procedure InsertNew()
    var
        Row: Record "NH Row";
    begin
        Row.K := 'NEW';
        Row.V := 'buf';
        Row.Insert(true);
        Error('statement returned');
    end;

    local procedure DeleteA()
    var
        Row: Record "NH Row";
    begin
        Row.Get('A');
        Row.Delete(true);
        Error('statement returned');
    end;

    local procedure ModifyA()
    var
        Row: Record "NH Row";
    begin
        Row.Get('A');
        Row.V := 'outer';
        Row.Modify(true);
        Error('statement returned');
    end;

    local procedure RenameA()
    var
        Row: Record "NH Row";
    begin
        Row.Get('A');
        Row.Rename('A2');
        Error('statement returned');
    end;

    [Test]
    procedure Insert_TI_RenameOther_ReadXRec()
    begin
        Start('TI');
        asserterror InsertNew();
        Outcome();
    end;

    [Test]
    procedure Insert_EBI_RenameOther_ReadXRec()
    begin
        Start('EBI');
        asserterror InsertNew();
        Outcome();
    end;

    [Test]
    procedure Insert_EI_RenameOther_ReadXRec()
    begin
        Start('EI');
        asserterror InsertNew();
        Outcome();
    end;

    [Test]
    procedure Insert_EAI_RenameOther_ReadXRec()
    begin
        Start('EAI');
        asserterror InsertNew();
        Outcome();
    end;

    [Test]
    procedure Delete_TD_RenameOther_ReadXRec()
    begin
        Start('TD');
        asserterror DeleteA();
        Outcome();
    end;

    [Test]
    procedure Delete_EBD_RenameOther_ReadXRec()
    begin
        Start('EBD');
        asserterror DeleteA();
        Outcome();
    end;

    [Test]
    procedure Delete_ED_RenameOther_ReadXRec()
    begin
        Start('ED');
        asserterror DeleteA();
        Outcome();
    end;

    [Test]
    procedure Delete_EAD_RenameOther_ReadXRec()
    begin
        Start('EAD');
        asserterror DeleteA();
        Outcome();
    end;

    [Test]
    procedure Modify_TM_RenameOther_ReadXRec()
    begin
        Start('TM');
        asserterror ModifyA();
        Outcome();
    end;

    [Test]
    procedure Modify_EBM_RenameOther_ReadXRec()
    begin
        Start('EBM');
        asserterror ModifyA();
        Outcome();
    end;

    [Test]
    procedure Modify_EM_RenameOther_ReadXRec()
    begin
        Start('EM');
        asserterror ModifyA();
        Outcome();
    end;

    [Test]
    procedure Modify_EAM_RenameOther_ReadXRec()
    begin
        Start('EAM');
        asserterror ModifyA();
        Outcome();
    end;

    [Test]
    procedure Rename_TR_RenameOther_ReadXRec()
    begin
        Start('TR');
        asserterror RenameA();
        Outcome();
    end;

    [Test]
    procedure Rename_EBR_RenameOther_ReadXRec()
    begin
        Start('EBR');
        asserterror RenameA();
        Outcome();
    end;

    [Test]
    procedure Rename_ER_RenameOther_ReadXRec()
    begin
        Start('ER');
        asserterror RenameA();
        Outcome();
    end;

    [Test]
    procedure Rename_EAR_RenameOther_ReadXRec()
    begin
        Start('EAR');
        asserterror RenameA();
        Outcome();
    end;
}
