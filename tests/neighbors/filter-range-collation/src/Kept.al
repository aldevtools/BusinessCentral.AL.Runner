// Which spelling the row keeps on a Modify, by how the variable came to the row. The cells are KeptSpellingByArrival,
// KeptSpellingByStepAfterGet and KeptSpellingTrailingBlank of "Write Collation Pairs" (corpus PR 3114).
codeunit 79707 "FRC Kept Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Seed(K: Text; F: Integer)
    var
        S: Record "FRC TW";
    begin
        S.Name := CopyStr(K, 1, 50);
        S.F := F;
        S.Insert();
    end;

    local procedure Start(K: Text)
    var
        S: Record "FRC TW";
    begin
        S.DeleteAll();
        Seed('Zulu', 7);
        Seed(K, 1);
    end;

    local procedure Other(var V: Record "FRC TW"; K: Text; Want: Text)
    var
        S: Record "FRC TW";
    begin
        V.Name := CopyStr(K, 1, 50);
        V.F := 2;
        V.Modify();
        S.SetRange(F, 2);
        S.FindFirst();
        if S.Name <> Want then
            Error('got [%1], want [%2]', S.Name, Want);
    end;

    local procedure ByValue(V: Record "FRC TW")
    begin
        Other(V, 'Strasse', 'Straße');
    end;

    local procedure NewRow(var V: Record "FRC TW")
    begin
        V.DeleteAll();
        V.Name := 'Straße';
        V.F := 1;
    end;

    [Test]
    procedure Kept_Get_FilterOutside()
    var
        V: Record "FRC TW";
    begin
        Start('Straße');
        V.Get('Straße');
        V.SetRange(F, 99);
        Other(V, 'Strasse', 'Straße');
    end;

    [Test]
    procedure Kept_Get_Reset()
    var
        V: Record "FRC TW";
    begin
        Start('Straße');
        V.Get('Straße');
        V.Reset();
        Other(V, 'Strasse', 'Straße');
    end;

    [Test]
    procedure Kept_Get_Init()
    var
        V: Record "FRC TW";
    begin
        Start('Straße');
        V.Get('Straße');
        V.Init();
        Other(V, 'Strasse', 'Straße');
    end;

    [Test]
    procedure Kept_Get_FailedGet()
    var
        V: Record "FRC TW";
    begin
        Start('Straße');
        V.Get('Straße');
        if V.Get('Nope') then;
        Other(V, 'Strasse', 'Straße');
    end;

    [Test]
    procedure Kept_FilterBeforeGet()
    var
        V: Record "FRC TW";
    begin
        Start('Straße');
        V.SetRange(F, 99);
        V.Get('Straße');
        Other(V, 'Strasse', 'Straße');
    end;

    [Test]
    procedure New_FilterBeforeFind()
    var
        V: Record "FRC TW";
    begin
        Start('Straße');
        V.SetRange(F, 99);
        if V.FindFirst() then;
        Other(V, 'Strasse', 'Strasse');
    end;

    [Test]
    procedure New_Get_Clear()
    var
        V: Record "FRC TW";
    begin
        Start('Straße');
        V.Get('Straße');
        Clear(V);
        Other(V, 'Strasse', 'Strasse');
    end;

    [Test]
    procedure New_Get_OtherRow()
    var
        V: Record "FRC TW";
    begin
        Start('Straße');
        V.Get('Straße');
        V.Get('Zulu');
        Other(V, 'Strasse', 'Strasse');
    end;

    [Test]
    procedure New_Get_WrittenByOther()
    var
        V: Record "FRC TW";
        W: Record "FRC TW";
    begin
        Start('Straße');
        V.Get('Straße');
        W.Get('Straße');
        W.F := 3;
        W.Modify();
        Other(V, 'Strasse', 'Strasse');
    end;

    [Test]
    procedure Kept_Assign_Copy_ByValue_RecordRef()
    var
        V: Record "FRC TW";
        A: Record "FRC TW";
        C: Record "FRC TW";
        R: Record "FRC TW";
        Ref: RecordRef;
    begin
        Start('Straße');
        V.Get('Straße');
        A := V;
        Other(A, 'Strasse', 'Straße');
        Start('Straße');
        V.Get('Straße');
        C.Copy(V);
        Other(C, 'Strasse', 'Straße');
        Start('Straße');
        V.Get('Straße');
        ByValue(V);
        Start('Straße');
        V.Get('Straße');
        Ref.GetTable(V);
        Ref.SetTable(R);
        Other(R, 'Strasse', 'Straße');
    end;

    [Test]
    procedure New_TransferFields()
    var
        V: Record "FRC TW";
        W: Record "FRC TW";
    begin
        Start('Straße');
        W.Get('Straße');
        V.TransferFields(W);
        Other(V, 'Strasse', 'Strasse');
    end;

    [Test]
    procedure Kept_TransferFields_LockTable()
    var
        V: Record "FRC TW";
        W: Record "FRC TW";
    begin
        Start('Straße');
        W.Get('Straße');
        V.TransferFields(W);
        V.LockTable();
        Other(V, 'Strasse', 'Straße');
    end;

    [Test]
    procedure Kept_ValidateModify()
    var
        V: Record "FRC TW";
    begin
        Start('Straße');
        V.Name := 'Straße';
        V.Validate(F, 1);
        V.Modify();
        Other(V, 'Strasse', 'Straße');
    end;

    [Test]
    procedure Kept_Rename()
    var
        V: Record "FRC TW";
    begin
        Start('Other');
        V.Get('Other');
        V.Rename('Straße');
        Other(V, 'Strasse', 'Straße');
    end;

    [Test]
    procedure New_PlainInsert()
    var
        V: Record "FRC TW";
    begin
        NewRow(V);
        V.Insert();
        Other(V, 'Strasse', 'Strasse');
    end;

    [Test]
    procedure Kept_GuardedInsert()
    var
        V: Record "FRC TW";
    begin
        NewRow(V);
        if V.Insert() then;
        Other(V, 'Strasse', 'Straße');
    end;

    [Test]
    procedure Kept_InsertCount()
    var
        V: Record "FRC TW";
        W: Record "FRC TW";
    begin
        NewRow(V);
        V.Insert();
        if W.Count() = 0 then;
        Other(V, 'Strasse', 'Straße');
    end;

    // A RecordRef read gives the row's version, also to a Modify through the RecordRef: the stored spelling stays
    // (ModifyAfterARecordRefRead of "Write Collation Routes", corpus PR 3114).
    [Test]
    procedure Kept_RecordRefReadSetTable()
    var
        V: Record "FRC TW";
        R: RecordRef;
    begin
        Start('AB');
        R.Open(Database::"FRC TW");
        R.FindFirst();
        R.SetTable(V);
        Other(V, 'AB ', 'AB');
    end;

    [Test]
    procedure Kept_RecordRefModify()
    var
        S: Record "FRC TW";
        R: RecordRef;
    begin
        Start('AB');
        R.Open(Database::"FRC TW");
        R.FindFirst();
        R.Field(1).Value := 'AB ';
        R.Field(2).Value := 2;
        R.Modify();
        S.SetRange(F, 2);
        S.FindFirst();
        if S.Name <> 'AB' then
            Error('got [%1], want [AB]', S.Name);
    end;

    [Test]
    procedure Kept_InsertCommit()
    var
        V: Record "FRC TW";
    begin
        NewRow(V);
        V.Insert();
        Commit();
        Other(V, 'Strasse', 'Straße');
    end;

    [Test]
    procedure Kept_InsertGet()
    var
        V: Record "FRC TW";
    begin
        NewRow(V);
        V.Insert();
        V.Get('Straße');
        Other(V, 'Strasse', 'Straße');
    end;

    // Through a temporary record: ModifyAfterATemporaryVariable of "Write Collation Routes" (corpus PR 3114).
    local procedure Held(var T: Record "FRC TW" temporary)
    var
        W: Record "FRC TW";
    begin
        Start('Straße');
        W.Get('Straße');
        T := W;
        T.Insert();
    end;

    local procedure TempByValue(T: Record "FRC TW" temporary)
    var
        V: Record "FRC TW";
    begin
        V := T;
        Other(V, 'Strasse', 'Straße');
    end;

    local procedure TempByVar(var T: Record "FRC TW" temporary)
    var
        V: Record "FRC TW";
    begin
        V := T;
        Other(V, 'Strasse', 'Straße');
    end;

    [Test]
    procedure Kept_TempInsert_Assign()
    var
        T: Record "FRC TW" temporary;
        V: Record "FRC TW";
    begin
        Held(T);
        V := T;
        Other(V, 'Strasse', 'Straße');
    end;

    [Test]
    procedure Kept_TempGet_Assign()
    var
        T: Record "FRC TW" temporary;
        V: Record "FRC TW";
    begin
        Held(T);
        T.Get('Straße');
        V := T;
        Other(V, 'Strasse', 'Straße');
    end;

    [Test]
    procedure Kept_TempGet_ByValue_ByVar_Copy()
    var
        T: Record "FRC TW" temporary;
        V: Record "FRC TW";
    begin
        Held(T);
        T.Get('Straße');
        TempByValue(T);
        Held(T);
        T.DeleteAll();
        Held(T);
        T.Get('Straße');
        TempByVar(T);
        T.DeleteAll();
        Held(T);
        V.Copy(T);
        Other(V, 'Strasse', 'Straße');
    end;

    [Test]
    procedure Kept_TempSecondRow_Shared()
    var
        W: Record "FRC TW";
        T: Record "FRC TW" temporary;
        S: Record "FRC TW" temporary;
        V: Record "FRC TW";
    begin
        Held(T);
        W.Get('Zulu');
        T := W;
        T.Insert();
        S.Copy(T, true);
        S.Get('Straße');
        V := S;
        Other(V, 'Strasse', 'Straße');
    end;

    [Test]
    procedure Kept_TempModify_RecordRef()
    var
        T: Record "FRC TW" temporary;
        V: Record "FRC TW";
        Ref: RecordRef;
    begin
        Held(T);
        T.F := 3;
        T.Modify();
        T.Get('Straße');
        Ref.GetTable(T);
        Ref.SetTable(V);
        Other(V, 'Strasse', 'Straße');
    end;

    [Test]
    procedure New_TempUnsentInsert()
    var
        T: Record "FRC TW" temporary;
        U: Record "FRC TW";
        V: Record "FRC TW";
    begin
        NewRow(V);
        V.Insert();
        T := V;
        T.Insert();
        T.Get('Straße');
        U := T;
        Other(U, 'Strasse', 'Strasse');
    end;

    [Test]
    procedure New_TempTransferFields()
    var
        W: Record "FRC TW";
        T: Record "FRC TW" temporary;
        V: Record "FRC TW";
    begin
        Start('Straße');
        W.Get('Straße');
        T.TransferFields(W);
        T.Insert();
        T.Get('Straße');
        V := T;
        Other(V, 'Strasse', 'Strasse');
    end;

    [Test]
    procedure New_TempNeverRead()
    var
        T: Record "FRC TW" temporary;
        V: Record "FRC TW";
    begin
        Start('Straße');
        T.Name := 'Straße';
        T.Insert();
        T.Get('Straße');
        V := T;
        Other(V, 'Strasse', 'Strasse');
    end;

    [Test]
    procedure Blank_Read_Kept_Unread_New()
    var
        V: Record "FRC TW";
        U: Record "FRC TW";
    begin
        Start('AB');
        V.Get('AB');
        Other(V, 'AB ', 'AB');
        Start('AB');
        Other(U, 'AB ', 'AB ');
    end;
}
