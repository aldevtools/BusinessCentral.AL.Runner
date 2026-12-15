// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/record/record-systemrowversion-method
// Scope: in-scope
// local object: ids 93160 to 93164 are free in the whole tree (check-object-ids and the cross-PR check).
// Probe (al-runner PR 10804, follow-up of TempRowVersionCopies.al): what Rec.SystemRowVersion (field 0) holds INSIDE the write of a
//   temporary record and in the caller after it. Every write op runs the table triggers, the table extension triggers and the
//   OnBefore/OnAfter subscribers of one table; each reading is tagged against a reference version taken right before the op:
//   `0` is zero, `same` equals the reference, `up` is above it, `down` is below it. For a row filled by TransferFields from a
//   database row the reference is that row's version, so `same` means "exactly the database row's version".
//   - A new temporary row reads 0 everywhere: table trigger, extension trigger, OnBefore and OnAfter subscribers (and xRec in the
//     subscriber), for Insert (three forms), Modify (three forms), Rename (two forms) and Delete, and in the caller after the call.
//   - A temporary row from TransferFields keeps the database row's exact version through every one of those ops and readers.
//   - A persistent control: OnBefore, table and extension trigger read the version before the write (0 for Insert), the OnAfter
//     subscriber and the caller read a higher one after Insert, Modify and Rename, xRec keeps the old one; Delete does not change it.
//   - TestField(SystemRowVersion, 0) and FieldRef.TestField(0) in an OnAfterInsert/OnAfterModify subscriber pass on a new temporary
//     row and raise " must be equal to ..." on a transferred or persistent row; TestField(SystemRowVersion) without a
//     value raises " must have a value ..." on a new temporary row; TestField with the transferred row's exact version
//     (Rec and FieldRef) passes.
//   Measured with a standalone app on local BC 27.5, 28.5 and 29.0 (Linux, W1, en-US session) on 2026-12-15: all three equal.
// BC versions: 27, 28, 29 by CI
table 93160 "Temp Row Version Plain"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[20]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "Temp Row Version Log";
    begin
        Log.Add('t-ins', Rec.SystemRowVersion);
    end;

    trigger OnModify()
    var
        Log: Codeunit "Temp Row Version Log";
    begin
        Log.Add('t-mod', Rec.SystemRowVersion);
    end;

    trigger OnRename()
    var
        Log: Codeunit "Temp Row Version Log";
    begin
        Log.Add('t-ren', Rec.SystemRowVersion);
    end;

    trigger OnDelete()
    var
        Log: Codeunit "Temp Row Version Log";
    begin
        Log.Add('t-del', Rec.SystemRowVersion);
    end;
}

tableextension 93161 "Temp Row Version Plain Ext" extends "Temp Row Version Plain"
{
    trigger OnInsert()
    var
        Log: Codeunit "Temp Row Version Log";
    begin
        Log.Add('x-ins', Rec.SystemRowVersion);
    end;

    trigger OnModify()
    var
        Log: Codeunit "Temp Row Version Log";
    begin
        Log.Add('x-mod', Rec.SystemRowVersion);
    end;

    trigger OnRename()
    var
        Log: Codeunit "Temp Row Version Log";
    begin
        Log.Add('x-ren', Rec.SystemRowVersion);
    end;

    trigger OnDelete()
    var
        Log: Codeunit "Temp Row Version Log";
    begin
        Log.Add('x-del', Rec.SystemRowVersion);
    end;
}

table 93162 "Temp Row Version Check"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[20]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

codeunit 93163 "Temp Row Version Log"
{
    SingleInstance = true;

    var
        Lines: Text;
        Ref: BigInteger;
        Mode: Integer;

    procedure Start(What: Text; Reference: BigInteger)
    begin
        Ref := Reference;
        Lines += ' | ' + What + ':';
    end;

    procedure Add(What: Text; Version: BigInteger)
    begin
        Lines += ' ' + What + '=' + Tag(Version);
    end;

    procedure AddX(What: Text; Version: BigInteger; XVersion: BigInteger)
    begin
        Lines += ' ' + What + '=' + Tag(Version) + '/x=' + Tag(XVersion);
    end;

    procedure Caller(Version: BigInteger)
    begin
        Lines += ' caller=' + Tag(Version);
    end;

    procedure Tag(Version: BigInteger): Text
    begin
        if Version = 0 then
            exit('0');
        if Version = Ref then
            exit('same');
        if Version > Ref then
            exit('up');
        exit('down');
    end;

    procedure Take(): Text
    var
        Taken: Text;
    begin
        Taken := Lines;
        Lines := '';
        exit(Taken);
    end;

    procedure SetMode(NewMode: Integer; NewRef: BigInteger)
    begin
        Mode := NewMode;
        Ref := NewRef;
    end;

    procedure CheckField(var Rec: Record "Temp Row Version Check")
    var
        RecRef: RecordRef;
        FRef: FieldRef;
    begin
        case Mode of
            1:
                Rec.TestField(SystemRowVersion, 0);
            2:
                begin
                    RecRef.GetTable(Rec);
                    FRef := RecRef.Field(0);
                    FRef.TestField(0);
                end;
            3:
                Rec.TestField(SystemRowVersion);
            4:
                Rec.TestField(SystemRowVersion, Ref);
            5:
                begin
                    RecRef.GetTable(Rec);
                    FRef := RecRef.Field(0);
                    FRef.TestField(Ref);
                end;
        end;
    end;

    [EventSubscriber(ObjectType::Table, Database::"Temp Row Version Plain", 'OnBeforeInsertEvent', '', false, false)]
    local procedure BeforeInsert(var Rec: Record "Temp Row Version Plain"; RunTrigger: Boolean)
    begin
        Add('b-ins', Rec.SystemRowVersion);
    end;

    [EventSubscriber(ObjectType::Table, Database::"Temp Row Version Plain", 'OnAfterInsertEvent', '', false, false)]
    local procedure AfterInsert(var Rec: Record "Temp Row Version Plain"; RunTrigger: Boolean)
    begin
        Add('a-ins', Rec.SystemRowVersion);
    end;

    [EventSubscriber(ObjectType::Table, Database::"Temp Row Version Plain", 'OnBeforeModifyEvent', '', false, false)]
    local procedure BeforeModify(var Rec: Record "Temp Row Version Plain"; var xRec: Record "Temp Row Version Plain"; RunTrigger: Boolean)
    begin
        AddX('b-mod', Rec.SystemRowVersion, xRec.SystemRowVersion);
    end;

    [EventSubscriber(ObjectType::Table, Database::"Temp Row Version Plain", 'OnAfterModifyEvent', '', false, false)]
    local procedure AfterModify(var Rec: Record "Temp Row Version Plain"; var xRec: Record "Temp Row Version Plain"; RunTrigger: Boolean)
    begin
        AddX('a-mod', Rec.SystemRowVersion, xRec.SystemRowVersion);
    end;

    [EventSubscriber(ObjectType::Table, Database::"Temp Row Version Plain", 'OnBeforeRenameEvent', '', false, false)]
    local procedure BeforeRename(var Rec: Record "Temp Row Version Plain"; var xRec: Record "Temp Row Version Plain"; RunTrigger: Boolean)
    begin
        AddX('b-ren', Rec.SystemRowVersion, xRec.SystemRowVersion);
    end;

    [EventSubscriber(ObjectType::Table, Database::"Temp Row Version Plain", 'OnAfterRenameEvent', '', false, false)]
    local procedure AfterRename(var Rec: Record "Temp Row Version Plain"; var xRec: Record "Temp Row Version Plain"; RunTrigger: Boolean)
    begin
        AddX('a-ren', Rec.SystemRowVersion, xRec.SystemRowVersion);
    end;

    [EventSubscriber(ObjectType::Table, Database::"Temp Row Version Plain", 'OnBeforeDeleteEvent', '', false, false)]
    local procedure BeforeDelete(var Rec: Record "Temp Row Version Plain"; RunTrigger: Boolean)
    begin
        Add('b-del', Rec.SystemRowVersion);
    end;

    [EventSubscriber(ObjectType::Table, Database::"Temp Row Version Plain", 'OnAfterDeleteEvent', '', false, false)]
    local procedure AfterDelete(var Rec: Record "Temp Row Version Plain"; RunTrigger: Boolean)
    begin
        Add('a-del', Rec.SystemRowVersion);
    end;

    [EventSubscriber(ObjectType::Table, Database::"Temp Row Version Check", 'OnAfterInsertEvent', '', false, false)]
    local procedure FieldAfterInsert(var Rec: Record "Temp Row Version Check"; RunTrigger: Boolean)
    begin
        CheckField(Rec);
    end;

    [EventSubscriber(ObjectType::Table, Database::"Temp Row Version Check", 'OnAfterModifyEvent', '', false, false)]
    local procedure FieldAfterModify(var Rec: Record "Temp Row Version Check"; var xRec: Record "Temp Row Version Check"; RunTrigger: Boolean)
    begin
        CheckField(Rec);
    end;
}

codeunit 93164 "Temp Row Version Events"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('%1', Actual);
    end;

    local procedure Shape(Text: Text): Text
    var
        Result: Text;
        i: Integer;
        LastDigit: Boolean;
        IsDigit: Boolean;
    begin
        for i := 1 to StrLen(Text) do begin
            IsDigit := Text[i] in ['0' .. '9'];
            if not (IsDigit and LastDigit) then
                if IsDigit then
                    Result += '#'
                else
                    Result += Text[i];
            LastDigit := IsDigit;
        end;
        // The text of the field's name is a separate topic (the runner writes SystemRowVersion where BC writes timestamp): compare from ' must'.
        if StrPos(Result, ' must') > 0 then
            exit(CopyStr(Result, StrPos(Result, ' must')));
        exit(Result);
    end;

    local procedure RunOps(var Rec: Record "Temp Row Version Plain"; Prefix: Text)
    var
        Log: Codeunit "Temp Row Version Log";
    begin
        Log.Start(Prefix + 'ins(true)', Rec.SystemRowVersion);
        Rec.Id := 1;
        Rec.Insert(true);
        Log.Caller(Rec.SystemRowVersion);
        Log.Start(Prefix + 'mod(true)', Rec.SystemRowVersion);
        Rec.Name := 'a';
        Rec.Modify(true);
        Log.Caller(Rec.SystemRowVersion);
        Log.Start(Prefix + 'mod(false)', Rec.SystemRowVersion);
        Rec.Name := 'b';
        Rec.Modify(false);
        Log.Caller(Rec.SystemRowVersion);
        Log.Start(Prefix + 'mod()', Rec.SystemRowVersion);
        Rec.Name := 'c';
        Rec.Modify();
        Log.Caller(Rec.SystemRowVersion);
        Log.Start(Prefix + 'ren(true)', Rec.SystemRowVersion);
        Rec.Rename(2);
        Log.Caller(Rec.SystemRowVersion);
        Log.Start(Prefix + 'ren(false)', Rec.SystemRowVersion);
        Rec.Rename(3);
        Log.Caller(Rec.SystemRowVersion);
        Log.Start(Prefix + 'del(true)', Rec.SystemRowVersion);
        Rec.Delete(true);
        Log.Caller(Rec.SystemRowVersion);
    end;

    local procedure RunOps2(var Rec: Record "Temp Row Version Plain"; Prefix: Text)
    var
        Log: Codeunit "Temp Row Version Log";
    begin
        Log.Start(Prefix + 'ins(false)', Rec.SystemRowVersion);
        Rec.Id := 11;
        Rec.Insert(false);
        Log.Caller(Rec.SystemRowVersion);
        Log.Start(Prefix + 'ins()', Rec.SystemRowVersion);
        Rec.Id := 12;
        Rec.Insert();
        Log.Caller(Rec.SystemRowVersion);
        Log.Start(Prefix + 'ren()', Rec.SystemRowVersion);
        Rec.Rename(13);
        Log.Caller(Rec.SystemRowVersion);
        Log.Start(Prefix + 'del(false)', Rec.SystemRowVersion);
        Rec.Delete(false);
        Log.Caller(Rec.SystemRowVersion);
    end;

    [Test]
    procedure Persistent_Control()
    var
        Db: Record "Temp Row Version Plain";
        Log: Codeunit "Temp Row Version Log";
    begin
        Db.DeleteAll();
        Log.Take();
        RunOps(Db, 'db-');
        Check(Log.Take(), ' | db-ins(true): b-ins=0 t-ins=0 x-ins=0 a-ins=up caller=up | db-mod(true): b-mod=same/x=same t-mod=same x-mod=same a-mod=up/x=same caller=up | db-mod(false): b-mod=same/x=same a-mod=up/x=same caller=up | db-mod(): b-mod=same/x=same a-mod=up/x=same caller=up | db-ren(true): b-ren=same/x=same t-ren=same x-ren=same a-ren=up/x=same caller=up | db-ren(false): b-ren=same/x=same t-ren=same x-ren=same a-ren=up/x=same caller=up | db-del(true): b-del=same t-del=same x-del=same a-del=same caller=same');
    end;

    [Test]
    procedure Persistent_ControlMore()
    var
        Db: Record "Temp Row Version Plain";
        Log: Codeunit "Temp Row Version Log";
    begin
        Db.DeleteAll();
        Log.Take();
        RunOps2(Db, 'db-');
        Check(Log.Take(), ' | db-ins(false): b-ins=0 a-ins=up caller=up | db-ins(): b-ins=same a-ins=up caller=up | db-ren(): b-ren=same/x=same t-ren=same x-ren=same a-ren=up/x=same caller=up | db-del(false): b-del=same a-del=same caller=same');
    end;

    [Test]
    procedure TempNew_Ops()
    var
        Tmp: Record "Temp Row Version Plain" temporary;
        Log: Codeunit "Temp Row Version Log";
    begin
        Log.Take();
        RunOps(Tmp, 'new-');
        Check(Log.Take(), ' | new-ins(true): b-ins=0 t-ins=0 x-ins=0 a-ins=0 caller=0 | new-mod(true): b-mod=0/x=0 t-mod=0 x-mod=0 a-mod=0/x=0 caller=0 | new-mod(false): b-mod=0/x=0 a-mod=0/x=0 caller=0 | new-mod(): b-mod=0/x=0 a-mod=0/x=0 caller=0 | new-ren(true): b-ren=0/x=0 t-ren=0 x-ren=0 a-ren=0/x=0 caller=0 | new-ren(false): b-ren=0/x=0 t-ren=0 x-ren=0 a-ren=0/x=0 caller=0 | new-del(true): b-del=0 t-del=0 x-del=0 a-del=0 caller=0');
    end;

    [Test]
    procedure TempNew_OpsMore()
    var
        Tmp: Record "Temp Row Version Plain" temporary;
        Log: Codeunit "Temp Row Version Log";
    begin
        Log.Take();
        RunOps2(Tmp, 'new-');
        Check(Log.Take(), ' | new-ins(false): b-ins=0 a-ins=0 caller=0 | new-ins(): b-ins=0 a-ins=0 caller=0 | new-ren(): b-ren=0/x=0 t-ren=0 x-ren=0 a-ren=0/x=0 caller=0 | new-del(false): b-del=0 a-del=0 caller=0');
    end;

    [Test]
    procedure TempTransferred_Ops()
    var
        Db: Record "Temp Row Version Plain";
        Tmp: Record "Temp Row Version Plain" temporary;
        Log: Codeunit "Temp Row Version Log";
    begin
        Db.DeleteAll();
        Db.Id := 100;
        Db.Insert(true);
        Db.Get(100);
        Tmp.TransferFields(Db, true);
        Log.Take();
        RunOps(Tmp, 'tr-');
        Check(Log.Take(), ' | tr-ins(true): b-ins=same t-ins=same x-ins=same a-ins=same caller=same | tr-mod(true): b-mod=same/x=same t-mod=same x-mod=same a-mod=same/x=same caller=same | tr-mod(false): b-mod=same/x=same a-mod=same/x=same caller=same | tr-mod(): b-mod=same/x=same a-mod=same/x=same caller=same | tr-ren(true): b-ren=same/x=same t-ren=same x-ren=same a-ren=same/x=same caller=same | tr-ren(false): b-ren=same/x=same t-ren=same x-ren=same a-ren=same/x=same caller=same | tr-del(true): b-del=same t-del=same x-del=same a-del=same caller=same');
    end;

    [Test]
    procedure TempTransferred_OpsMore()
    var
        Db: Record "Temp Row Version Plain";
        Tmp: Record "Temp Row Version Plain" temporary;
        Log: Codeunit "Temp Row Version Log";
    begin
        Db.DeleteAll();
        Db.Id := 100;
        Db.Insert(true);
        Db.Get(100);
        Tmp.TransferFields(Db, true);
        Log.Take();
        RunOps2(Tmp, 'tr-');
        Check(Log.Take(), ' | tr-ins(false): b-ins=same a-ins=same caller=same | tr-ins(): b-ins=same a-ins=same caller=same | tr-ren(): b-ren=same/x=same t-ren=same x-ren=same a-ren=same/x=same caller=same | tr-del(false): b-del=same a-del=same caller=same');
    end;

    [Test]
    procedure TempTransferred_DbVersionIsRef()
    var
        Db: Record "Temp Row Version Plain";
        Tmp: Record "Temp Row Version Plain" temporary;
        Log: Codeunit "Temp Row Version Log";
        Version: BigInteger;
    begin
        Db.DeleteAll();
        Db.Id := 100;
        Db.Insert(true);
        Db.Get(100);
        Version := Db.SystemRowVersion;
        Tmp.TransferFields(Db, true);
        Log.Take();
        Log.Start('before:', Version);
        Log.Caller(Tmp.SystemRowVersion);
        Tmp.Id := 101;
        Log.Start('ins:', Version);
        Tmp.Insert(true);
        Log.Caller(Tmp.SystemRowVersion);
        Check(Log.Take(), ' | before:: caller=same | ins:: b-ins=same t-ins=same x-ins=same a-ins=same caller=same');
    end;

    [Test]
    procedure TestField_Persistent()
    var
        Db: Record "Temp Row Version Check";
        Log: Codeunit "Temp Row Version Log";
        Result: Text;
        Mode: Integer;
    begin
        Db.DeleteAll();
        for Mode := 1 to 3 do begin
            Log.SetMode(Mode, 0);
            Db.Id := Mode;
            asserterror begin Db.Insert(true); Error('no error'); end;
            Result += Format(Mode) + ' ins: ' + Shape(GetLastErrorText()) + ' | ';
            ClearLastError();
        end;
        Log.SetMode(0, 0);
        Db.Id := 10;
        Db.Insert(true);
        for Mode := 1 to 3 do begin
            Log.SetMode(Mode, 0);
            Db.Name := 'm';
            asserterror begin Db.Modify(true); Error('no error'); end;
            Result += Format(Mode) + ' mod: ' + Shape(GetLastErrorText()) + ' | ';
            ClearLastError();
        end;
        Check(Result, '1 ins:  must be equal to ''#''  in Temp Row Version Check: Id=#. Current value is ''#''. | 2 ins:  must be equal to ''#''  in Temp Row Version Check: Id=#. Current value is ''#''. | 3 ins: no error | 1 mod:  must be equal to ''#''  in Temp Row Version Check: Id=#. Current value is ''#''. | 2 mod:  must be equal to ''#''  in Temp Row Version Check: Id=#. Current value is ''#''. | 3 mod: no error | ');
    end;

    [Test]
    procedure TestField_TempNew()
    var
        Tmp: Record "Temp Row Version Check" temporary;
        Log: Codeunit "Temp Row Version Log";
        Result: Text;
        Mode: Integer;
    begin
        for Mode := 1 to 3 do begin
            Log.SetMode(Mode, 0);
            Tmp.Id := Mode;
            asserterror begin Tmp.Insert(true); Error('no error'); end;
            Result += Format(Mode) + ' ins: ' + Shape(GetLastErrorText()) + ' | ';
            ClearLastError();
        end;
        Log.SetMode(0, 0);
        Tmp.Id := 10;
        Tmp.Insert(true);
        for Mode := 1 to 3 do begin
            Log.SetMode(Mode, 0);
            Tmp.Name := 'm';
            asserterror begin Tmp.Modify(true); Error('no error'); end;
            Result += Format(Mode) + ' mod: ' + Shape(GetLastErrorText()) + ' | ';
            ClearLastError();
        end;
        Log.SetMode(0, 0);
        Tmp.TestField(SystemRowVersion, 0);
        Result += 'caller ok';
        Check(Result, '1 ins: no error | 2 ins: no error | 3 ins:  must have a value in Temp Row Version Check: Id=#. It cannot be zero or empty. | 1 mod: no error | 2 mod: no error | 3 mod:  must have a value in Temp Row Version Check: Id=#. It cannot be zero or empty. | caller ok');
    end;

    [Test]
    procedure TestField_TempTransferred()
    var
        Db: Record "Temp Row Version Check";
        Tmp: Record "Temp Row Version Check" temporary;
        Log: Codeunit "Temp Row Version Log";
        Version: BigInteger;
        Result: Text;
        Mode: Integer;
    begin
        Db.DeleteAll();
        Db.Id := 100;
        Db.Insert(true);
        Db.Get(100);
        Version := Db.SystemRowVersion;
        Tmp.TransferFields(Db, true);
        Tmp.Id := 101;
        for Mode := 1 to 5 do begin
            Log.SetMode(Mode, Version);
            Tmp.Id := 200 + Mode;
            asserterror begin Tmp.Insert(true); Error('no error'); end;
            Result += Format(Mode) + ' ins: ' + Shape(GetLastErrorText()) + ' | ';
            ClearLastError();
        end;
        Check(Result, '1 ins:  must be equal to ''#''  in Temp Row Version Check: Id=#. Current value is ''#''. | 2 ins:  must be equal to ''#''  in Temp Row Version Check: Id=#. Current value is ''#''. | 3 ins: no error | 4 ins: no error | 5 ins: no error | ');
    end;
}
