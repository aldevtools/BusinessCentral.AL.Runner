// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-events-in-al
// Scope: in-scope
// Fixtures used: own objects in XRecDefReadsInsertObjects.al (50123-50127), codeunit 50128
// Probe (al-runner issue 6924): does a record method on Rec that only asks about the record (TableName, TableCaption,
//   FieldNo, FieldName, FieldCaption, IsTemporary, RecordId, HasFilter, GetPosition) change what a later reader gets
//   during Insert? Every test runs the same cell with no method and with each of the nine, and expects one log for all ten.
//   The method runs at one of six places; then Rec.Val is set to 'mod', and one reader runs: xRec in the same and later
//   triggers, a table procedure on Rec, Rec.Validate(Val) (its OnValidate reads xRec), Rec.Modify() or Rec.Modify(true).
//   The Modify(true) tests (names *_ModifyTrue*) run with no method and with FieldName only.
//   The caller reads row OUT with Get, then sets K = NEW and Val = buf and inserts.
// Each log line is a tag, xRec and Rec as K/Val. Tags: EB, E, EA = the extension's OnBeforeInsert, OnInsert,
//   OnAfterInsert; T = the table's OnInsert; I = the integration event subscriber; P<tag> = the table procedure called
//   there; V<tag> = the OnValidate of a Validate made there; TM = the table's OnModify; SB, SA = the
//   OnBeforeInsertEvent and OnAfterInsertEvent subscribers, which get no xRec.
// Facts: none of the nine methods changes any reader. xRec in a trigger and in a table procedure on Rec is the buffer at
//   the Insert call (NEW/buf), also from the subscribers. In the OnValidate, xRec is that buffer from a trigger and Rec
//   itself (NEW/mod) from a subscriber. Rec.Modify() before the row is written raises the SystemId error, both after Get
//   and after the variable's own Insert; in OnAfterInsertEvent it succeeds. Rec.Modify(true) raises the same error
//   at the same places before the write; in OnAfterInsertEvent it runs OnModify, whose xRec is Rec (NEW/mod).
//   Insert(false) gives the same in its two subscribers, where no insert trigger runs.
// Not measured: record methods other than these nine; Delete, Modify and Rename of the outer call; a temporary record;
//   BC 27 and 29 until the pull request's CI run. Measured in a standalone app on BC 28.5.
// BC versions: 27, 28, 29

codeunit 50128 "LT XNM Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "LT XNM Log";
        Setup: Codeunit "LT XNM Setup";

    local procedure Prepare(var Row: Record "LT XNM Row"; Reader: Integer)
    begin
        Setup.Arm(0, 0, 0);
        Clear(Row);
        Row.DeleteAll();
        Row.Init();
        Row.K := 'OUT';
        Row.Val := 'stored';
        Row.Insert();
        Clear(Row);
        if Reader in [5, 7] then begin
            Row.K := 'FIRST';
            Row.Val := 'first';
            Row.Insert();
            Row.Init();
        end else begin
            Row.K := 'PRE';
            Row.Val := 'pre';
            Row.Get('OUT');
        end;
        Row.K := 'NEW';
        Row.Val := 'buf';
        Row.Qty := 5;
        Log.Reset();
    end;

    local procedure Check(Place: Integer; Reader: Integer; RunTrigger: Boolean; Want: Text)
    var
        Row: Record "LT XNM Row";
        Method: Integer;
    begin
        for Method := 0 to 9 do begin
            Prepare(Row, Reader);
            Setup.Arm(Place, Method, Reader);
            Row.Insert(RunTrigger);
            if Log.Dump() <> Want then
                Error('method %1: GOT %2', Method, Log.Dump());
        end;
    end;

    local procedure CheckError(Place: Integer; Reader: Integer; RunTrigger: Boolean; Want: Text)
    var
        Row: Record "LT XNM Row";
        Method: Integer;
    begin
        for Method := 0 to 9 do begin
            Prepare(Row, Reader);
            Setup.Arm(Place, Method, Reader);
            asserterror Row.Insert(RunTrigger);
            if GetLastErrorText() <> Want then
                Error('method %1: GOT %2', Method, GetLastErrorText());
        end;
    end;

    // Modify(true) was measured with no method and with FieldName (4) only.
    local procedure CheckModifyTrue(Place: Integer; Reader: Integer; RunTrigger: Boolean; Want: Text)
    var
        Row: Record "LT XNM Row";
        Method: Integer;
    begin
        foreach Method in MeasuredModifyTrueMethods() do begin
            Prepare(Row, Reader);
            Setup.Arm(Place, Method, Reader);
            Row.Insert(RunTrigger);
            if Log.Dump() <> Want then
                Error('method %1: GOT %2', Method, Log.Dump());
        end;
    end;

    local procedure CheckModifyTrueError(Place: Integer; Reader: Integer; RunTrigger: Boolean; Want: Text)
    var
        Row: Record "LT XNM Row";
        Method: Integer;
    begin
        foreach Method in MeasuredModifyTrueMethods() do begin
            Prepare(Row, Reader);
            Setup.Arm(Place, Method, Reader);
            asserterror Row.Insert(RunTrigger);
            if GetLastErrorText() <> Want then
                Error('method %1: GOT %2', Method, GetLastErrorText());
        end;
    end;

    local procedure MeasuredModifyTrueMethods() Methods: List of [Integer]
    begin
        Methods.Add(0);
        Methods.Add(4);
    end;

    [Test]
    procedure InsertTrue_BeforeSub_LaterTriggersReadCallBuffer()
    begin
        // Method in an OnBeforeInsertEvent subscriber; reader: Trigger.
        Check(1, 1, true, 'EB X=NEW/buf R=NEW/mod;T X=NEW/buf R=NEW/mod;I X=NEW/buf R=NEW/mod;E X=NEW/buf R=NEW/mod;EA X=NEW/buf R=NEW/mod;');
    end;

    [Test]
    procedure InsertTrue_BeforeSub_TableProcReadsCallBuffer()
    begin
        // Method in an OnBeforeInsertEvent subscriber; reader: Proc.
        Check(1, 2, true, 'PSB X=NEW/buf R=NEW/mod;');
    end;

    [Test]
    procedure InsertTrue_BeforeSub_ValidateXRecIsRec()
    begin
        // Method in an OnBeforeInsertEvent subscriber; reader: Validate.
        Check(1, 3, true, 'VSB X=NEW/mod R=NEW/mod;');
    end;

    [Test]
    procedure InsertTrue_BeforeSub_ModifyAfterGetRaisesSystemId()
    begin
        // Method in an OnBeforeInsertEvent subscriber; reader: Modify.
        CheckError(1, 4, true, 'You cannot change the value of the SystemId field.\\Table: LT XNM Row\\Identification fields and values:\K=''NEW''');
    end;

    [Test]
    procedure InsertTrue_BeforeSub_ModifyAfterOwnInsertRaisesSystemId()
    begin
        // Method in an OnBeforeInsertEvent subscriber; reader: ModifyOwn.
        CheckError(1, 5, true, 'You cannot change the value of the SystemId field.\\Table: LT XNM Row\\Identification fields and values:\K=''NEW''');
    end;

    [Test]
    procedure InsertTrue_ExtBefore_LaterTriggersReadCallBuffer()
    begin
        // Method in the extension's OnBeforeInsert; reader: Trigger.
        Check(2, 1, true, 'EB X=NEW/buf R=NEW/mod;T X=NEW/buf R=NEW/mod;I X=NEW/buf R=NEW/mod;E X=NEW/buf R=NEW/mod;EA X=NEW/buf R=NEW/mod;');
    end;

    [Test]
    procedure InsertTrue_ExtBefore_TableProcReadsCallBuffer()
    begin
        // Method in the extension's OnBeforeInsert; reader: Proc.
        Check(2, 2, true, 'PEB X=NEW/buf R=NEW/mod;');
    end;

    [Test]
    procedure InsertTrue_ExtBefore_ValidateXRecIsCallBuffer()
    begin
        // Method in the extension's OnBeforeInsert; reader: Validate.
        Check(2, 3, true, 'VEB X=NEW/buf R=NEW/mod;');
    end;

    [Test]
    procedure InsertTrue_ExtBefore_ModifyAfterGetRaisesSystemId()
    begin
        // Method in the extension's OnBeforeInsert; reader: Modify.
        CheckError(2, 4, true, 'You cannot change the value of the SystemId field.\\Table: LT XNM Row\\Identification fields and values:\K=''NEW''');
    end;

    [Test]
    procedure InsertTrue_ExtBefore_ModifyAfterOwnInsertRaisesSystemId()
    begin
        // Method in the extension's OnBeforeInsert; reader: ModifyOwn.
        CheckError(2, 5, true, 'You cannot change the value of the SystemId field.\\Table: LT XNM Row\\Identification fields and values:\K=''NEW''');
    end;

    [Test]
    procedure InsertTrue_TableTrg_LaterTriggersReadCallBuffer()
    begin
        // Method in the table's OnInsert; reader: Trigger.
        Check(3, 1, true, 'EB X=NEW/buf R=NEW/buf;T X=NEW/buf R=NEW/mod;I X=NEW/buf R=NEW/mod;E X=NEW/buf R=NEW/mod;EA X=NEW/buf R=NEW/mod;');
    end;

    [Test]
    procedure InsertTrue_TableTrg_TableProcReadsCallBuffer()
    begin
        // Method in the table's OnInsert; reader: Proc.
        Check(3, 2, true, 'PT X=NEW/buf R=NEW/mod;');
    end;

    [Test]
    procedure InsertTrue_TableTrg_ValidateXRecIsCallBuffer()
    begin
        // Method in the table's OnInsert; reader: Validate.
        Check(3, 3, true, 'VT X=NEW/buf R=NEW/mod;');
    end;

    [Test]
    procedure InsertTrue_TableTrg_ModifyAfterGetRaisesSystemId()
    begin
        // Method in the table's OnInsert; reader: Modify.
        CheckError(3, 4, true, 'You cannot change the value of the SystemId field.\\Table: LT XNM Row\\Identification fields and values:\K=''NEW''');
    end;

    [Test]
    procedure InsertTrue_TableTrg_ModifyAfterOwnInsertRaisesSystemId()
    begin
        // Method in the table's OnInsert; reader: ModifyOwn.
        CheckError(3, 5, true, 'You cannot change the value of the SystemId field.\\Table: LT XNM Row\\Identification fields and values:\K=''NEW''');
    end;

    [Test]
    procedure InsertTrue_IntegrSub_LaterTriggersReadCallBuffer()
    begin
        // Method in a subscriber of an integration event raised in OnInsert; reader: Trigger.
        Check(4, 1, true, 'EB X=NEW/buf R=NEW/buf;T X=NEW/buf R=NEW/buf;I X=NEW/buf R=NEW/mod;E X=NEW/buf R=NEW/mod;EA X=NEW/buf R=NEW/mod;');
    end;

    [Test]
    procedure InsertTrue_IntegrSub_TableProcReadsCallBuffer()
    begin
        // Method in a subscriber of an integration event raised in OnInsert; reader: Proc.
        Check(4, 2, true, 'PI X=NEW/buf R=NEW/mod;');
    end;

    [Test]
    procedure InsertTrue_IntegrSub_ValidateXRecIsRec()
    begin
        // Method in a subscriber of an integration event raised in OnInsert; reader: Validate.
        Check(4, 3, true, 'VI X=NEW/mod R=NEW/mod;');
    end;

    [Test]
    procedure InsertTrue_IntegrSub_ModifyAfterGetRaisesSystemId()
    begin
        // Method in a subscriber of an integration event raised in OnInsert; reader: Modify.
        CheckError(4, 4, true, 'You cannot change the value of the SystemId field.\\Table: LT XNM Row\\Identification fields and values:\K=''NEW''');
    end;

    [Test]
    procedure InsertTrue_IntegrSub_ModifyAfterOwnInsertRaisesSystemId()
    begin
        // Method in a subscriber of an integration event raised in OnInsert; reader: ModifyOwn.
        CheckError(4, 5, true, 'You cannot change the value of the SystemId field.\\Table: LT XNM Row\\Identification fields and values:\K=''NEW''');
    end;

    [Test]
    procedure InsertTrue_ExtTrg_LaterTriggersReadCallBuffer()
    begin
        // Method in the extension's OnInsert; reader: Trigger.
        Check(5, 1, true, 'EB X=NEW/buf R=NEW/buf;T X=NEW/buf R=NEW/buf;I X=NEW/buf R=NEW/buf;E X=NEW/buf R=NEW/mod;EA X=NEW/buf R=NEW/mod;');
    end;

    [Test]
    procedure InsertTrue_ExtTrg_TableProcReadsCallBuffer()
    begin
        // Method in the extension's OnInsert; reader: Proc.
        Check(5, 2, true, 'PE X=NEW/buf R=NEW/mod;');
    end;

    [Test]
    procedure InsertTrue_ExtTrg_ValidateXRecIsCallBuffer()
    begin
        // Method in the extension's OnInsert; reader: Validate.
        Check(5, 3, true, 'VE X=NEW/buf R=NEW/mod;');
    end;

    [Test]
    procedure InsertTrue_ExtTrg_ModifyAfterGetRaisesSystemId()
    begin
        // Method in the extension's OnInsert; reader: Modify.
        CheckError(5, 4, true, 'You cannot change the value of the SystemId field.\\Table: LT XNM Row\\Identification fields and values:\K=''NEW''');
    end;

    [Test]
    procedure InsertTrue_ExtTrg_ModifyAfterOwnInsertRaisesSystemId()
    begin
        // Method in the extension's OnInsert; reader: ModifyOwn.
        CheckError(5, 5, true, 'You cannot change the value of the SystemId field.\\Table: LT XNM Row\\Identification fields and values:\K=''NEW''');
    end;

    [Test]
    procedure InsertTrue_AfterSub_TableProcReadsCallBuffer()
    begin
        // Method in an OnAfterInsertEvent subscriber; reader: Proc.
        Check(7, 2, true, 'PSA X=NEW/buf R=NEW/mod;');
    end;

    [Test]
    procedure InsertTrue_AfterSub_ValidateXRecIsRec()
    begin
        // Method in an OnAfterInsertEvent subscriber; reader: Validate.
        Check(7, 3, true, 'VSA X=NEW/mod R=NEW/mod;');
    end;

    [Test]
    procedure InsertTrue_AfterSub_ModifyAfterGetSucceeds()
    begin
        // Method in an OnAfterInsertEvent subscriber; reader: Modify.
        Check(7, 4, true, 'SA modified;');
    end;

    [Test]
    procedure InsertTrue_AfterSub_ModifyAfterOwnInsertSucceeds()
    begin
        // Method in an OnAfterInsertEvent subscriber; reader: ModifyOwn.
        Check(7, 5, true, 'SA modified;');
    end;

    [Test]
    procedure InsertFalse_BeforeSub_TableProcReadsCallBuffer()
    begin
        // Method in an OnBeforeInsertEvent subscriber; reader: Proc.
        Check(1, 2, false, 'PSB X=NEW/buf R=NEW/mod;');
    end;

    [Test]
    procedure InsertFalse_BeforeSub_ValidateXRecIsRec()
    begin
        // Method in an OnBeforeInsertEvent subscriber; reader: Validate.
        Check(1, 3, false, 'VSB X=NEW/mod R=NEW/mod;');
    end;

    [Test]
    procedure InsertFalse_BeforeSub_ModifyAfterGetRaisesSystemId()
    begin
        // Method in an OnBeforeInsertEvent subscriber; reader: Modify.
        CheckError(1, 4, false, 'You cannot change the value of the SystemId field.\\Table: LT XNM Row\\Identification fields and values:\K=''NEW''');
    end;

    [Test]
    procedure InsertFalse_BeforeSub_ModifyAfterOwnInsertRaisesSystemId()
    begin
        // Method in an OnBeforeInsertEvent subscriber; reader: ModifyOwn.
        CheckError(1, 5, false, 'You cannot change the value of the SystemId field.\\Table: LT XNM Row\\Identification fields and values:\K=''NEW''');
    end;

    [Test]
    procedure InsertFalse_AfterSub_TableProcReadsCallBuffer()
    begin
        // Method in an OnAfterInsertEvent subscriber; reader: Proc.
        Check(7, 2, false, 'PSA X=NEW/buf R=NEW/mod;');
    end;

    [Test]
    procedure InsertFalse_AfterSub_ValidateXRecIsRec()
    begin
        // Method in an OnAfterInsertEvent subscriber; reader: Validate.
        Check(7, 3, false, 'VSA X=NEW/mod R=NEW/mod;');
    end;

    [Test]
    procedure InsertFalse_AfterSub_ModifyAfterGetSucceeds()
    begin
        // Method in an OnAfterInsertEvent subscriber; reader: Modify.
        Check(7, 4, false, 'SA modified;');
    end;

    [Test]
    procedure InsertFalse_AfterSub_ModifyAfterOwnInsertSucceeds()
    begin
        // Method in an OnAfterInsertEvent subscriber; reader: ModifyOwn.
        Check(7, 5, false, 'SA modified;');
    end;

    [Test]
    procedure InsertTrue_BeforeSub_ModifyTrueAfterGetRaisesSystemId()
    begin
        // Method in an OnBeforeInsertEvent subscriber; reader: Rec.Modify(true), after Get.
        CheckModifyTrueError(1, 6, true, 'You cannot change the value of the SystemId field.\\Table: LT XNM Row\\Identification fields and values:\K=''NEW''');
    end;

    [Test]
    procedure InsertTrue_BeforeSub_ModifyTrueAfterOwnInsertRaisesSystemId()
    begin
        // Method in an OnBeforeInsertEvent subscriber; reader: Rec.Modify(true), after the variable's own Insert.
        CheckModifyTrueError(1, 7, true, 'You cannot change the value of the SystemId field.\\Table: LT XNM Row\\Identification fields and values:\K=''NEW''');
    end;

    [Test]
    procedure InsertTrue_ExtBefore_ModifyTrueAfterGetRaisesSystemId()
    begin
        // Method in the extension's OnBeforeInsert; reader: Rec.Modify(true), after Get.
        CheckModifyTrueError(2, 6, true, 'You cannot change the value of the SystemId field.\\Table: LT XNM Row\\Identification fields and values:\K=''NEW''');
    end;

    [Test]
    procedure InsertTrue_ExtBefore_ModifyTrueAfterOwnInsertRaisesSystemId()
    begin
        // Method in the extension's OnBeforeInsert; reader: Rec.Modify(true), after the variable's own Insert.
        CheckModifyTrueError(2, 7, true, 'You cannot change the value of the SystemId field.\\Table: LT XNM Row\\Identification fields and values:\K=''NEW''');
    end;

    [Test]
    procedure InsertTrue_TableTrg_ModifyTrueAfterGetRaisesSystemId()
    begin
        // Method in the table's OnInsert; reader: Rec.Modify(true), after Get.
        CheckModifyTrueError(3, 6, true, 'You cannot change the value of the SystemId field.\\Table: LT XNM Row\\Identification fields and values:\K=''NEW''');
    end;

    [Test]
    procedure InsertTrue_TableTrg_ModifyTrueAfterOwnInsertRaisesSystemId()
    begin
        // Method in the table's OnInsert; reader: Rec.Modify(true), after the variable's own Insert.
        CheckModifyTrueError(3, 7, true, 'You cannot change the value of the SystemId field.\\Table: LT XNM Row\\Identification fields and values:\K=''NEW''');
    end;

    [Test]
    procedure InsertTrue_IntegrSub_ModifyTrueAfterGetRaisesSystemId()
    begin
        // Method in a subscriber of an integration event raised in OnInsert; reader: Rec.Modify(true), after Get.
        CheckModifyTrueError(4, 6, true, 'You cannot change the value of the SystemId field.\\Table: LT XNM Row\\Identification fields and values:\K=''NEW''');
    end;

    [Test]
    procedure InsertTrue_IntegrSub_ModifyTrueAfterOwnInsertRaisesSystemId()
    begin
        // Method in a subscriber of an integration event raised in OnInsert; reader: Rec.Modify(true), after the variable's own Insert.
        CheckModifyTrueError(4, 7, true, 'You cannot change the value of the SystemId field.\\Table: LT XNM Row\\Identification fields and values:\K=''NEW''');
    end;

    [Test]
    procedure InsertTrue_ExtTrg_ModifyTrueAfterGetRaisesSystemId()
    begin
        // Method in the extension's OnInsert; reader: Rec.Modify(true), after Get.
        CheckModifyTrueError(5, 6, true, 'You cannot change the value of the SystemId field.\\Table: LT XNM Row\\Identification fields and values:\K=''NEW''');
    end;

    [Test]
    procedure InsertTrue_ExtTrg_ModifyTrueAfterOwnInsertRaisesSystemId()
    begin
        // Method in the extension's OnInsert; reader: Rec.Modify(true), after the variable's own Insert.
        CheckModifyTrueError(5, 7, true, 'You cannot change the value of the SystemId field.\\Table: LT XNM Row\\Identification fields and values:\K=''NEW''');
    end;

    [Test]
    procedure InsertTrue_AfterSub_ModifyTrueAfterGetSucceeds()
    begin
        // Method in an OnAfterInsertEvent subscriber; reader: Rec.Modify(true), after Get.
        CheckModifyTrue(7, 6, true, 'TM X=NEW/mod R=NEW/mod;SA modified true;');
    end;

    [Test]
    procedure InsertTrue_AfterSub_ModifyTrueAfterOwnInsertSucceeds()
    begin
        // Method in an OnAfterInsertEvent subscriber; reader: Rec.Modify(true), after the variable's own Insert.
        CheckModifyTrue(7, 7, true, 'TM X=NEW/mod R=NEW/mod;SA modified true;');
    end;

    [Test]
    procedure InsertFalse_BeforeSub_ModifyTrueAfterGetRaisesSystemId()
    begin
        // Method in an OnBeforeInsertEvent subscriber; reader: Rec.Modify(true), after Get.
        CheckModifyTrueError(1, 6, false, 'You cannot change the value of the SystemId field.\\Table: LT XNM Row\\Identification fields and values:\K=''NEW''');
    end;

    [Test]
    procedure InsertFalse_BeforeSub_ModifyTrueAfterOwnInsertRaisesSystemId()
    begin
        // Method in an OnBeforeInsertEvent subscriber; reader: Rec.Modify(true), after the variable's own Insert.
        CheckModifyTrueError(1, 7, false, 'You cannot change the value of the SystemId field.\\Table: LT XNM Row\\Identification fields and values:\K=''NEW''');
    end;

    [Test]
    procedure InsertFalse_AfterSub_ModifyTrueAfterGetSucceeds()
    begin
        // Method in an OnAfterInsertEvent subscriber; reader: Rec.Modify(true), after Get.
        CheckModifyTrue(7, 6, false, 'TM X=NEW/mod R=NEW/mod;SA modified true;');
    end;

    [Test]
    procedure InsertFalse_AfterSub_ModifyTrueAfterOwnInsertSucceeds()
    begin
        // Method in an OnAfterInsertEvent subscriber; reader: Rec.Modify(true), after the variable's own Insert.
        CheckModifyTrue(7, 7, false, 'TM X=NEW/mod R=NEW/mod;SA modified true;');
    end;
}
