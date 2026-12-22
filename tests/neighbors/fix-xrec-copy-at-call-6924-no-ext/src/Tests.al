codeunit 52803 "NXE Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NXE Log";

    local procedure Check(Exp: Text)
    begin
        if Log.Get() <> Exp then
            Error('%1', Log.Get());
    end;

    local procedure Stored(var R: Record "NXE Row"; Mode: Text)
    begin
        R.DeleteAll();
        Log.Reset(false);
        R.Init();
        R.K := 'A';
        R.V := 'sto';
        R.Insert();
        R.V := 'buf';
        R.Mode := Mode;
    end;

    local procedure Fresh(var R: Record "NXE Row"; Mode: Text)
    begin
        R.DeleteAll();
        Log.Reset(false);
        R.Init();
        R.K := 'A';
        R.V := 'buf';
        R.Mode := Mode;
    end;

    // The fixed shape: Delete(true) of the variable's own row, OnDelete -> unqualified procedure -> Rec.ReadXRec.
    [Test]
    procedure NoExt_Delete_OwnTrigger_Proc()
    var
        R: Record "NXE Row";
    begin
        Stored(R, 'proc');
        R.Delete(true);
        Check('T.D p=buf;');
    end;

    // OnDelete -> unqualified procedure -> Rec.Validate: the OnValidate's xRec.
    [Test]
    procedure NoExt_Delete_OwnTrigger_Validate()
    var
        R: Record "NXE Row";
    begin
        Stored(R, 'validate');
        R.Delete(true);
        Check('W x=buf;');
    end;

    // Insert(true): OnInsert -> unqualified procedure -> Rec.ReadXRec.
    [Test]
    procedure NoExt_Insert_OwnTrigger_Proc()
    var
        R: Record "NXE Row";
    begin
        Fresh(R, 'proc');
        R.Insert(true);
        Check('T.I p=buf;');
    end;

    // Insert(true): OnInsert -> unqualified procedure -> Rec.Validate.
    [Test]
    procedure NoExt_Insert_OwnTrigger_Validate()
    var
        R: Record "NXE Row";
    begin
        Fresh(R, 'validate');
        R.Insert(true);
        Check('W x=buf;');
    end;

    // Modify in a procedure OnInsert called, on a fresh record (no own Insert before): main's answer.
    [Test]
    procedure NoExt_Insert_ModifyInTrigger_Fresh()
    var
        R: Record "NXE Row";
    begin
        Fresh(R, 'modify');
        asserterror R.Insert(true);
        Check('');
        Log.Add(GetLastErrorText());
        if StrPos(Log.Get(), 'does not exist') = 0 then
            Error('%1', Log.Get());
    end;

    // Modify in a procedure OnInsert called, after the variable's own Insert and Init: main's answer.
    [Test]
    procedure NoExt_Insert_ModifyInProc_AfterOwnInsert()
    var
        R: Record "NXE Row";
    begin
        Stored(R, '');
        R.Init();
        R.K := 'B';
        R.V := 'buf';
        R.Mode := 'modify';
        asserterror R.Insert(true);
        Log.Add(GetLastErrorText());
        if StrPos(Log.Get(), 'SystemId') = 0 then
            Error('%1', Log.Get());
    end;

    // Modify in OnInsert itself after the variable's own Insert and Init: the SystemId error.
    [Test]
    procedure NoExt_Insert_ModifyInTrigger_AfterOwnInsert()
    var
        R: Record "NXE Row";
    begin
        Stored(R, '');
        R.Init();
        R.K := 'B';
        R.V := 'buf';
        R.Mode := 'modifyhere';
        asserterror R.Insert(true);
        Log.Add(GetLastErrorText());
        if StrPos(Log.Get(), 'SystemId') = 0 then
            Error('%1', Log.Get());
    end;

    // An OnBeforeDeleteEvent subscriber -> Rec.ReadXRec: main's answer.
    [Test]
    procedure NoExt_Delete_Subscriber()
    var
        R: Record "NXE Row";
    begin
        Stored(R, '');
        Log.Reset(true);
        R.Delete(true);
        Check('S.BD p=;');
    end;

    // DeleteAll(true): a row's OnDelete -> procedure -> Rec.ReadXRec: main's answer.
    [Test]
    procedure NoExt_DeleteAll_OwnTrigger_Proc()
    var
        R: Record "NXE Row";
    begin
        Stored(R, 'proc');
        R.Modify();
        R.DeleteAll(true);
        Check('T.D p=;');
    end;
}
