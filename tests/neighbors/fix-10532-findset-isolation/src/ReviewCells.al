table 50102 "NB Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; RowId; Integer) { }
        field(3; Qty; Integer) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

codeunit 50102 "NB Publisher"
{
    [IntegrationEvent(false, false)]
    procedure OnByValue(X: Record "NB Row"; var Obs: Text)
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure OnVariant(X: Variant; var Obs: Text)
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure OnByVar(var X: Record "NB Row"; var Obs: Text)
    begin
    end;
}

codeunit 50103 "NB Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB Publisher", 'OnByValue', '', false, false)]
    local procedure ByValue(X: Record "NB Row"; var Obs: Text)
    begin
        Obs := Format(X.ReadIsolation());
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB Publisher", 'OnVariant', '', false, false)]
    local procedure ByVariant(X: Variant; var Obs: Text)
    var
        RecRef: RecordRef;
    begin
        RecRef.GetTable(X);
        Obs := Format(RecRef.ReadIsolation());
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB Publisher", 'OnByVar', '', false, false)]
    local procedure ByVar(var X: Record "NB Row"; var Obs: Text)
    begin
        Obs := Format(X.ReadIsolation());
    end;
}

codeunit 50104 "NB Review Cell Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure RecordRefFindSetTrueThenLockTable()
    var
        RecRef: RecordRef;
        Obs: Text;
    begin
        Seed();
        RecRef.Open(Database::"NB Row");
        RecRef.FindSet(true);
        RecRef.LockTable();
        Obs := Format(RecRef.ReadIsolation());
        Check(Obs, 'Default');
    end;

    [Test]
    procedure RecordRefFindSetTrueThenReset()
    var
        RecRef: RecordRef;
        Obs: Text;
    begin
        Seed();
        RecRef.Open(Database::"NB Row");
        RecRef.FindSet(true);
        RecRef.Reset();
        Obs := Format(RecRef.ReadIsolation());
        Check(Obs, 'Default');
    end;

    [Test]
    procedure RecordRefFindSetTrueThenClear()
    var
        RecRef: RecordRef;
        Obs: Text;
    begin
        Seed();
        RecRef.Open(Database::"NB Row");
        RecRef.FindSet(true);
        Clear(RecRef);
        RecRef.Open(Database::"NB Row");
        Obs := Format(RecRef.ReadIsolation());
        Check(Obs, 'Default');
    end;

    [Test]
    procedure RecordRefFindSetTrueThenCloseOpen()
    var
        RecRef: RecordRef;
        Obs: Text;
    begin
        Seed();
        RecRef.Open(Database::"NB Row");
        RecRef.FindSet(true);
        RecRef.Close();
        RecRef.Open(Database::"NB Row");
        Obs := Format(RecRef.ReadIsolation());
        Check(Obs, 'Default');
    end;

    [Test]
    procedure RecordRefFindSetTrueThenSetReadCommitted()
    var
        RecRef: RecordRef;
        Obs: Text;
    begin
        Seed();
        RecRef.Open(Database::"NB Row");
        RecRef.FindSet(true);
        RecRef.ReadIsolation := IsolationLevel::ReadCommitted;
        Obs := Format(RecRef.ReadIsolation());
        Check(Obs, 'ReadCommitted');
    end;

    [Test]
    procedure RecordRefFindSetTrueThenSetDefault()
    var
        RecRef: RecordRef;
        Obs: Text;
    begin
        Seed();
        RecRef.Open(Database::"NB Row");
        RecRef.FindSet(true);
        RecRef.ReadIsolation := IsolationLevel::Default;
        Obs := Format(RecRef.ReadIsolation());
        Check(Obs, 'Default');
    end;

    [Test]
    procedure RecordRefSetReadCommittedThenFindSetTrue()
    var
        RecRef: RecordRef;
        Obs: Text;
    begin
        Seed();
        RecRef.Open(Database::"NB Row");
        RecRef.ReadIsolation := IsolationLevel::ReadCommitted;
        RecRef.FindSet(true);
        Obs := Format(RecRef.ReadIsolation());
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure RecordRefSetReadUncommittedThenFindSetTrue()
    var
        RecRef: RecordRef;
        Obs: Text;
    begin
        Seed();
        RecRef.Open(Database::"NB Row");
        RecRef.ReadIsolation := IsolationLevel::ReadUncommitted;
        RecRef.FindSet(true);
        Obs := Format(RecRef.ReadIsolation());
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure RecordRefLockTableThenFindSetTrue()
    var
        RecRef: RecordRef;
        Obs: Text;
    begin
        Seed();
        RecRef.Open(Database::"NB Row");
        RecRef.LockTable();
        RecRef.FindSet(true);
        Obs := Format(RecRef.ReadIsolation());
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure RecordRefLockTableThenFindSet()
    var
        RecRef: RecordRef;
        Obs: Text;
    begin
        Seed();
        RecRef.Open(Database::"NB Row");
        RecRef.LockTable();
        RecRef.FindSet();
        Obs := Format(RecRef.ReadIsolation());
        Check(Obs, 'Default');
    end;

    [Test]
    procedure RecordRefFindSetTrueLockTableFindSet()
    var
        RecRef: RecordRef;
        Obs: Text;
    begin
        Seed();
        RecRef.Open(Database::"NB Row");
        RecRef.FindSet(true);
        RecRef.LockTable();
        RecRef.FindSet();
        Obs := Format(RecRef.ReadIsolation());
        Check(Obs, 'Default');
    end;

    [Test]
    procedure RecordRefFindSetTrueThenFindSetFalse()
    var
        RecRef: RecordRef;
        Obs: Text;
    begin
        Seed();
        RecRef.Open(Database::"NB Row");
        RecRef.FindSet(true);
        RecRef.FindSet(false);
        Obs := Format(RecRef.ReadIsolation());
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure RecordRefAssignAfterFindSetTrue()
    var
        RecRef: RecordRef;
        Dup: RecordRef;
        Obs: Text;
    begin
        Seed();
        RecRef.Open(Database::"NB Row");
        RecRef.FindSet(true);
        Dup := RecRef;
        Obs := Format(Dup.ReadIsolation());
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure RecordRefVariantAfterFindSetTrue()
    var
        RecRef: RecordRef;
        Dup: RecordRef;
        V: Variant;
        Obs: Text;
    begin
        Seed();
        RecRef.Open(Database::"NB Row");
        RecRef.FindSet(true);
        V := RecRef;
        Dup := V;
        Obs := Format(Dup.ReadIsolation());
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure VariantRecordAfterFindSetTrue()
    var
        R: Record "NB Row";
        Other: Record "NB Row";
        V: Variant;
        Obs: Text;
    begin
        Seed();
        R.FindSet(true);
        V := R;
        Other := V;
        Obs := Format(Other.ReadIsolation());
        Check(Obs, 'Default');
    end;

    [Test]
    procedure VariantParamAfterFindSetTrue()
    var
        R: Record "NB Row";
        Obs: Text;
    begin
        Seed();
        R.FindSet(true);
        Obs := FromVariant(R);
        Check(Obs, 'Default');
    end;

    [Test]
    procedure VariantHeldPassedOn()
    var
        R: Record "NB Row";
        V: Variant;
        Obs: Text;
    begin
        Seed();
        R.FindSet(true);
        V := R;
        Obs := FromVariant(V);
        Check(Obs, 'Default');
    end;

    [Test]
    procedure GetTableFromVariantAfterFindSetTrue()
    var
        R: Record "NB Row";
        RecRef: RecordRef;
        V: Variant;
        Obs: Text;
    begin
        Seed();
        R.FindSet(true);
        V := R;
        RecRef.GetTable(V);
        Obs := Format(RecRef.ReadIsolation());
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure EventByValueAfterFindSetTrue()
    var
        R: Record "NB Row";
        Pub: Codeunit "NB Publisher";
        Obs: Text;
    begin
        Seed();
        R.FindSet(true);
        Pub.OnByValue(R, Obs);
        Obs += ' caller=' + Format(R.ReadIsolation());
        Check(Obs, 'Default caller=UpdLock');
    end;

    [Test]
    procedure EventByVarAfterFindSetTrue()
    var
        R: Record "NB Row";
        Pub: Codeunit "NB Publisher";
        Obs: Text;
    begin
        Seed();
        R.FindSet(true);
        Pub.OnByVar(R, Obs);
        Obs += ' caller=' + Format(R.ReadIsolation());
        Check(Obs, 'UpdLock caller=UpdLock');
    end;

    [Test]
    procedure ArrayElementAfterFindSetTrue()
    var
        R: Record "NB Row";
        Arr: array[2] of Record "NB Row";
        Obs: Text;
    begin
        Seed();
        R.FindSet(true);
        Arr[1] := R;
        Obs := Format(Arr[1].ReadIsolation());
        Check(Obs, 'Default');
    end;

    [Test]
    procedure IntegerFindSetTrue()
    var
        Int: Record Integer;
        Obs: Text;
    begin
        Int.SetRange(Number, 1, 3);
        if Int.FindSet(true) then Obs := 'found ' else Obs := 'none ';
        Obs += Format(Int.ReadIsolation());
        Check(Obs, 'found UpdLock');
    end;

    [Test]
    procedure IntegerFindSet()
    var
        Int: Record Integer;
        Obs: Text;
    begin
        Int.SetRange(Number, 1, 3);
        if Int.FindSet() then Obs := 'found ' else Obs := 'none ';
        Obs += Format(Int.ReadIsolation());
        Check(Obs, 'found Default');
    end;

    [Test]
    procedure IntegerSetReadCommittedFindSetTrue()
    var
        Int: Record Integer;
        Obs: Text;
    begin
        Int.ReadIsolation := IsolationLevel::ReadCommitted;
        Int.SetRange(Number, 1, 3);
        if Int.FindSet(true) then;
        Obs := Format(Int.ReadIsolation());
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure DateFindSetTrue()
    var
        Dt: Record Date;
        Obs: Text;
    begin
        Dt.SetRange("Period Type", Dt."Period Type"::Date);
        Dt.SetRange("Period Start", DMY2Date(1, 1, 2026), DMY2Date(3, 1, 2026));
        if Dt.FindSet(true) then Obs := 'found ' else Obs := 'none ';
        Obs += Format(Dt.ReadIsolation());
        Check(Obs, 'found UpdLock');
    end;

    [Test]
    procedure DateFindSet()
    var
        Dt: Record Date;
        Obs: Text;
    begin
        Dt.SetRange("Period Type", Dt."Period Type"::Date);
        Dt.SetRange("Period Start", DMY2Date(1, 1, 2026), DMY2Date(3, 1, 2026));
        if Dt.FindSet() then Obs := 'found ' else Obs := 'none ';
        Obs += Format(Dt.ReadIsolation());
        Check(Obs, 'found Default');
    end;

    [Test]
    procedure DateSetReadCommittedFindSetTrue()
    var
        Dt: Record Date;
        Obs: Text;
    begin
        Dt.ReadIsolation := IsolationLevel::ReadCommitted;
        Dt.SetRange("Period Type", Dt."Period Type"::Date);
        Dt.SetRange("Period Start", DMY2Date(1, 1, 2026), DMY2Date(3, 1, 2026));
        if Dt.FindSet(true) then;
        Obs := Format(Dt.ReadIsolation());
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure AllObjFindSetTrue()
    var
        AllObjRec: Record AllObj;
        Obs: Text;
    begin
        AllObjRec.SetRange("Object Type", AllObjRec."Object Type"::Table);
        AllObjRec.SetRange("Object ID", 50100);
        if AllObjRec.FindSet(true) then Obs := 'found ' else Obs := 'none ';
        Obs += Format(AllObjRec.ReadIsolation());
        Check(Obs, 'found UpdLock');
    end;

    [Test]
    procedure AllObjFindSet()
    var
        AllObjRec: Record AllObj;
        Obs: Text;
    begin
        AllObjRec.SetRange("Object Type", AllObjRec."Object Type"::Table);
        AllObjRec.SetRange("Object ID", 50100);
        if AllObjRec.FindSet() then Obs := 'found ' else Obs := 'none ';
        Obs += Format(AllObjRec.ReadIsolation());
        Check(Obs, 'found Default');
    end;

    [Test]
    procedure AllObjSetReadCommittedFindSetTrue()
    var
        AllObjRec: Record AllObj;
        Obs: Text;
    begin
        AllObjRec.ReadIsolation := IsolationLevel::ReadCommitted;
        AllObjRec.SetRange("Object Type", AllObjRec."Object Type"::Table);
        AllObjRec.SetRange("Object ID", 50100);
        if AllObjRec.FindSet(true) then;
        Obs := Format(AllObjRec.ReadIsolation());
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure FieldFindSetTrue()
    var
        Fld: Record Field;
        Obs: Text;
    begin
        Fld.SetRange(TableNo, 50100);
        if Fld.FindSet(true) then Obs := 'found ' else Obs := 'none ';
        Obs += Format(Fld.ReadIsolation());
        Check(Obs, 'found UpdLock');
    end;

    [Test]
    procedure FieldFindSet()
    var
        Fld: Record Field;
        Obs: Text;
    begin
        Fld.SetRange(TableNo, 50100);
        if Fld.FindSet() then Obs := 'found ' else Obs := 'none ';
        Obs += Format(Fld.ReadIsolation());
        Check(Obs, 'found Default');
    end;

    [Test]
    procedure FieldSetReadCommittedFindSetTrue()
    var
        Fld: Record Field;
        Obs: Text;
    begin
        Fld.ReadIsolation := IsolationLevel::ReadCommitted;
        Fld.SetRange(TableNo, 50100);
        if Fld.FindSet(true) then;
        Obs := Format(Fld.ReadIsolation());
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure UserFindSetTrue()
    var
        Usr: Record User;
        Obs: Text;
    begin
        if Usr.FindSet(true) then Obs := 'found ' else Obs := 'none ';
        Obs += Format(Usr.ReadIsolation());
        Check(Obs, 'found UpdLock');
    end;

    [Test]
    procedure UserFindSet()
    var
        Usr: Record User;
        Obs: Text;
    begin
        if Usr.FindSet() then Obs := 'found ' else Obs := 'none ';
        Obs += Format(Usr.ReadIsolation());
        Check(Obs, 'found Default');
    end;

    [Test]
    procedure UserSetReadCommittedFindSetTrue()
    var
        Usr: Record User;
        Obs: Text;
    begin
        Usr.ReadIsolation := IsolationLevel::ReadCommitted;
        if Usr.FindSet(true) then;
        Obs := Format(Usr.ReadIsolation());
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure TenantWebServiceFindSetTrue()
    var
        Tws: Record "Tenant Web Service";
        Obs: Text;
    begin
        if Tws.FindSet(true) then Obs := 'found ' else Obs := 'none ';
        Obs += Format(Tws.ReadIsolation());
        Check(Obs, 'found UpdLock');
    end;

    [Test]
    procedure TenantWebServiceFindSet()
    var
        Tws: Record "Tenant Web Service";
        Obs: Text;
    begin
        if Tws.FindSet() then Obs := 'found ' else Obs := 'none ';
        Obs += Format(Tws.ReadIsolation());
        Check(Obs, 'found Default');
    end;

    [Test]
    procedure TenantWebServiceSetReadCommittedFindSetTrue()
    var
        Tws: Record "Tenant Web Service";
        Obs: Text;
    begin
        Tws.ReadIsolation := IsolationLevel::ReadCommitted;
        if Tws.FindSet(true) then;
        Obs := Format(Tws.ReadIsolation());
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure IntegerRecordRefFindSetTrue()
    var
        RecRef: RecordRef;
        FRef: FieldRef;
        Obs: Text;
    begin
        RecRef.Open(2000000026);
        FRef := RecRef.Field(1);
        FRef.SetRange(1, 3);
        RecRef.FindSet(true);
        Obs := Format(RecRef.ReadIsolation());
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure IntegerFindSetTrueByValue()
    var
        Int: Record Integer;
        Obs: Text;
    begin
        Int.SetRange(Number, 1, 3);
        Int.FindSet(true);
        Obs := IntByValue(Int) + ' caller=' + Format(Int.ReadIsolation());
        Check(Obs, 'Default caller=UpdLock');
    end;

    [Test]
    procedure ChangeCompanySameFindSetTrue()
    var
        R: Record "NB Row";
        Obs: Text;
    begin
        Seed();
        R.ChangeCompany(CompanyName());
        R.FindSet(true);
        Obs := Format(R.ReadIsolation());
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure ChangeCompanyAfterFindSetTrue()
    var
        R: Record "NB Row";
        Obs: Text;
    begin
        Seed();
        R.FindSet(true);
        R.ChangeCompany(CompanyName());
        Obs := Format(R.ReadIsolation());
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure VariantBeforeFindSetTrue()
    var
        R: Record "NB Row";
        RecRef: RecordRef;
        V: Variant;
        Obs: Text;
    begin
        Seed();
        V := R;
        R.FindSet(true);
        RecRef.GetTable(V);
        Obs := Format(RecRef.ReadIsolation());
        Check(Obs, 'Default');
    end;

    [Test]
    procedure VariantOfVariant()
    var
        V2: Variant;
        R: Record "NB Row";
        RecRef: RecordRef;
        V: Variant;
        Obs: Text;
    begin
        Seed();
        R.FindSet(true);
        V := R;
        V2 := V;
        RecRef.GetTable(V2);
        Obs := Format(RecRef.ReadIsolation());
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure VariantThenResetSource()
    var
        R: Record "NB Row";
        RecRef: RecordRef;
        V: Variant;
        Obs: Text;
    begin
        Seed();
        R.FindSet(true);
        V := R;
        R.Reset();
        RecRef.GetTable(V);
        Obs := Format(RecRef.ReadIsolation());
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure VariantAssignedLevel()
    var
        R: Record "NB Row";
        RecRef: RecordRef;
        V: Variant;
        Obs: Text;
    begin
        Seed();
        R.ReadIsolation := IsolationLevel::ReadCommitted;
        V := R;
        RecRef.GetTable(V);
        Obs := Format(RecRef.ReadIsolation());
        Check(Obs, 'ReadCommitted');
    end;

    [Test]
    procedure VariantParamGetTable()
    var
        R: Record "NB Row";
        Obs: Text;
    begin
        Seed();
        R.FindSet(true);
        Obs := TableOfVariant(R);
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure VariantHeldParamGetTable()
    var
        R: Record "NB Row";
        V: Variant;
        Obs: Text;
    begin
        Seed();
        R.FindSet(true);
        V := R;
        Obs := TableOfVariant(V);
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure VariantVarParamGetTable()
    var
        R: Record "NB Row";
        V: Variant;
        Obs: Text;
    begin
        Seed();
        R.FindSet(true);
        V := R;
        Obs := TableOfVarVariant(V);
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure EventVariantByValue()
    var
        R: Record "NB Row";
        Pub: Codeunit "NB Publisher";
        Obs: Text;
    begin
        Seed();
        R.FindSet(true);
        Pub.OnVariant(R, Obs);
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure EventVariantHeld()
    var
        R: Record "NB Row";
        V: Variant;
        Pub: Codeunit "NB Publisher";
        Obs: Text;
    begin
        Seed();
        R.FindSet(true);
        V := R;
        Pub.OnVariant(V, Obs);
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure RecordParamGetTable()
    var
        R: Record "NB Row";
        Obs: Text;
    begin
        Seed();
        R.FindSet(true);
        Obs := TableOfRecord(R);
        Check(Obs, 'Default');
    end;

    [Test]
    procedure ArrayByValueElement()
    var
        Arr: array[2] of Record "NB Row";
        Obs: Text;
    begin
        Seed();
        Arr[1].FindSet(true);
        Obs := FirstOf(Arr) + ' caller=' + Format(Arr[1].ReadIsolation());
        Check(Obs, 'Default caller=UpdLock');
    end;

    [Test]
    procedure VariantToRecordThenGetTable()
    var
        R: Record "NB Row";
        Other: Record "NB Row";
        RecRef: RecordRef;
        V: Variant;
        Obs: Text;
    begin
        Seed();
        R.FindSet(true);
        V := R;
        Other := V;
        RecRef.GetTable(Other);
        Obs := Format(RecRef.ReadIsolation());
        Check(Obs, 'Default');
    end;

    [Test]
    procedure FlowOverflowFindSetTrue()
    var
        R: Record "NB Row";
        Obs: Text;
    begin
        Seed();
        FillLines();
        R.SetAutoCalcFields(Total);
        asserterror R.FindSet(true);
        Obs := Format(R.ReadIsolation());
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure FlowFilterOverflowFindSetTrue()
    var
        R: Record "NB Row";
        Obs: Text;
    begin
        Seed();
        FillLines();
        R.SetFilter(Total, '<>0');
        asserterror R.FindSet(true);
        Obs := Format(R.ReadIsolation());
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure FlowOverflowFindSet()
    var
        R: Record "NB Row";
        Obs: Text;
    begin
        Seed();
        FillLines();
        R.SetAutoCalcFields(Total);
        asserterror R.FindSet();
        Obs := Format(R.ReadIsolation());
        Check(Obs, 'Default');
    end;

    [Test]
    procedure FlowOverflowSetReadCommittedFindSetTrue()
    var
        R: Record "NB Row";
        Obs: Text;
    begin
        Seed();
        FillLines();
        R.ReadIsolation := IsolationLevel::ReadCommitted;
        R.SetAutoCalcFields(Total);
        asserterror R.FindSet(true);
        Obs := Format(R.ReadIsolation());
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure FlowOverflowRecordRefFindSetTrue()
    var
        RecRef: RecordRef;
        FRef: FieldRef;
        Obs: Text;
    begin
        Seed();
        FillLines();
        RecRef.Open(Database::"NB Row");
        FRef := RecRef.Field(3);
        FRef.SetFilter('<>0');
        asserterror RecRef.FindSet(true);
        Obs := Format(RecRef.ReadIsolation());
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure ChangeCompanyMissingOnly()
    var
        R: Record "NB Row";
        Obs: Text;
    begin
        Seed();
        asserterror R.ChangeCompany('NO SUCH COMPANY');
        Obs := 'changecompany raised';
        Check(Obs, 'changecompany raised');
    end;

    [Test]
    procedure ReturnedVariantGetTable()
    var
        R: Record "NB Row";
        RecRef: RecordRef;
        V: Variant;
        Obs: Text;
    begin
        Seed();
        R.FindSet(true);
        V := AsVariant(R);
        RecRef.GetTable(V);
        Obs := Format(RecRef.ReadIsolation());
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure ReturnedRecordGetTable()
    var
        R: Record "NB Row";
        RecRef: RecordRef;
        Obs: Text;
    begin
        Seed();
        R.FindSet(true);
        RecRef.GetTable(AsRecord(R));
        Obs := Format(RecRef.ReadIsolation());
        Check(Obs, 'Default');
    end;

    [Test]
    procedure VariantArrayByValue()
    var
        VArr: array[2] of Variant;
        R: Record "NB Row";
        Obs: Text;
    begin
        Seed();
        R.FindSet(true);
        VArr[1] := R;
        Obs := FirstOfVariants(VArr);
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure VariantArrayElement()
    var
        VArr: array[2] of Variant;
        R: Record "NB Row";
        RecRef: RecordRef;
        Obs: Text;
    begin
        Seed();
        R.FindSet(true);
        VArr[1] := R;
        RecRef.GetTable(VArr[1]);
        Obs := Format(RecRef.ReadIsolation());
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure NamedReturnedRecordGetTable()
    var
        R: Record "NB Row";
        RecRef: RecordRef;
        Obs: Text;
    begin
        Seed();
        R.FindSet(true);
        RecRef.GetTable(AsNamed(R));
        Obs := Format(RecRef.ReadIsolation());
        Check(Obs, 'Default');
    end;

    [Test]
    procedure LocalFindSetReturnedGetTable()
    var
        RecRef: RecordRef;
        Obs: Text;
    begin
        Seed();
        RecRef.GetTable(FoundRecord());
        Obs := Format(RecRef.ReadIsolation());
        Check(Obs, 'Default');
    end;

    [Test]
    procedure ReturnedRecordGetterDirect()
    var
        R: Record "NB Row";
        Obs: Text;
    begin
        Seed();
        R.FindSet(true);
        Obs := Format(AsRecord(R).ReadIsolation()) + ' caller=' + Format(R.ReadIsolation());
        Check(Obs, 'Default caller=UpdLock');
    end;

    [Test]
    procedure NamedReturnedVariantGetTable()
    var
        R: Record "NB Row";
        RecRef: RecordRef;
        V: Variant;
        Obs: Text;
    begin
        Seed();
        R.FindSet(true);
        V := AsNamedVariant(R);
        RecRef.GetTable(V);
        Obs := Format(RecRef.ReadIsolation());
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure RecordRefSetReadCommittedFindSetTrueLockTable()
    var
        RecRef: RecordRef;
        Obs: Text;
    begin
        Seed();
        RecRef.Open(Database::"NB Row");
        RecRef.ReadIsolation := IsolationLevel::ReadCommitted;
        RecRef.FindSet(true);
        RecRef.LockTable();
        Obs := Format(RecRef.ReadIsolation());
        Check(Obs, 'Default');
    end;

    [Test]
    procedure RecordRefSetReadCommittedThenLockTable()
    var
        RecRef: RecordRef;
        Obs: Text;
    begin
        Seed();
        RecRef.Open(Database::"NB Row");
        RecRef.ReadIsolation := IsolationLevel::ReadCommitted;
        RecRef.LockTable();
        Obs := Format(RecRef.ReadIsolation());
        Check(Obs, 'Default');
    end;

    [Test]
    procedure CompanyFindSetTrue()
    var
        Comp: Record Company;
        Obs: Text;
    begin
        if Comp.FindSet(true) then Obs := 'found ' else Obs := 'none ';
        Obs += Format(Comp.ReadIsolation());
        Check(Obs, 'found UpdLock');
    end;

    [Test]
    procedure CompanyFindSet()
    var
        Comp: Record Company;
        Obs: Text;
    begin
        if Comp.FindSet() then Obs := 'found ' else Obs := 'none ';
        Obs += Format(Comp.ReadIsolation());
        Check(Obs, 'found Default');
    end;

    [Test]
    procedure CompanySetReadCommittedFindSetTrue()
    var
        Comp: Record Company;
        Obs: Text;
    begin
        Comp.ReadIsolation := IsolationLevel::ReadCommitted;
        if Comp.FindSet(true) then;
        Obs := Format(Comp.ReadIsolation());
        Check(Obs, 'UpdLock');
    end;

    local procedure Seed()
    var
        R: Record "NB Row";
        i: Integer;
    begin
        R.DeleteAll();
        for i := 1 to 3 do begin
            R.Id := i;
            R.Name := Format(4 - i);
            R.Insert();
        end;
    end;

    local procedure FromVariant(V: Variant): Text
    var
        X: Record "NB Row";
    begin
        X := V;
        exit(Format(X.ReadIsolation()));
    end;

    local procedure FillLines()
    var
        L: Record "NB Line";
        i: Integer;
    begin
        L.DeleteAll();
        for i := 1 to 2 do begin
            L.Id := i;
            L.RowId := 1;
            L.Qty := 2000000000;
            L.Insert();
        end;
    end;

    local procedure TableOfVariant(X: Variant): Text
    var
        RecRef: RecordRef;
    begin
        RecRef.GetTable(X);
        exit(Format(RecRef.ReadIsolation()));
    end;

    local procedure TableOfVarVariant(var X: Variant): Text
    var
        RecRef: RecordRef;
    begin
        RecRef.GetTable(X);
        exit(Format(RecRef.ReadIsolation()));
    end;

    local procedure TableOfRecord(X: Record "NB Row"): Text
    var
        RecRef: RecordRef;
    begin
        RecRef.GetTable(X);
        exit(Format(RecRef.ReadIsolation()));
    end;

    local procedure FirstOf(A: array[2] of Record "NB Row"): Text
    begin
        exit(Format(A[1].ReadIsolation()));
    end;

    local procedure AsVariant(var X: Record "NB Row"): Variant
    begin
        exit(X);
    end;

    local procedure AsRecord(var X: Record "NB Row"): Record "NB Row"
    begin
        exit(X);
    end;

    local procedure FirstOfVariants(A: array[2] of Variant): Text
    var
        RecRef: RecordRef;
    begin
        RecRef.GetTable(A[1]);
        exit(Format(RecRef.ReadIsolation()));
    end;

    local procedure AsNamed(var X: Record "NB Row") Result: Record "NB Row"
    begin
        Result := X;
    end;

    local procedure AsNamedVariant(var X: Record "NB Row") Result: Variant
    begin
        Result := X;
    end;

    local procedure FoundRecord(): Record "NB Row"
    var
        X: Record "NB Row";
    begin
        X.FindSet(true);
        exit(X);
    end;

    local procedure IntByValue(X: Record Integer): Text
    begin
        exit(Format(X.ReadIsolation()));
    end;

    local procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('OBS {%1} expected {%2}', Actual, Expected);
    end;
}
