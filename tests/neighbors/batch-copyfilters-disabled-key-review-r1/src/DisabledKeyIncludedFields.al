// A disabled key with IncludedFields, unique or not: KeyRef.Active, RecordRef.CurrentKeyIndex and SetView, on own, other app and extension keys.
// Values measured on BC 28.5.
// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/keyref/keyref-active-method
// Scope: in-scope
// Fixtures used: Assert; own table and table extensions; support table 60703
// local object: the key shapes of these tables are what the tests check
table 73733 "LT DKS Own Inc"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Code[20]) { }
        field(3; Amount; Decimal) { }
        field(4; Code2; Code[20]) { }
        field(5; F3; Integer) { }
        field(6; F4; Integer) { }
        field(7; F5; Integer) { }
        field(8; F6; Integer) { }
        field(9; F7; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(K2; Name) { Enabled = false; IncludedFields = Amount; }
        key(K3; Code2) { Unique = true; Enabled = false; IncludedFields = Amount; }
        key(K4; F3) { IncludedFields = Amount; }
        key(K5; F4) { Enabled = false; }
        key(K6; F5) { Enabled = false; IncludedFields = F3; SumIndexFields = Amount; }
        key(K7; F6) { Enabled = false; IncludedFields = Amount; ObsoleteState = Pending; ObsoleteReason = 'x'; ObsoleteTag = '1'; }
        key(K8; F7) { Enabled = false; IncludedFields = Amount; MaintainSqlIndex = false; }
    }
}

tableextension 73700 "LT DKS Inc Ext 1" extends "LT DKS Own Inc"
{
    fields
    {
        field(73738; "Ext A 1"; Integer) { }
        field(73739; "Ext B 1"; Integer) { }
        field(73740; "Ext C 1"; Integer) { }
    }
    keys
    {
        key("Ext K1"; "Ext A 1") { Enabled = false; IncludedFields = "Ext B 1"; }
        key("Ext U1"; "Ext C 1") { Enabled = false; IncludedFields = "Ext B 1"; }
    }
}
tableextension 73701 "LT DKS Inc Ext 2" extends "LT DKS Dep Inc"
{
    fields
    {
        field(73748; "Ext A 2"; Integer) { }
        field(73749; "Ext B 2"; Integer) { }
        field(73750; "Ext C 2"; Integer) { }
    }
    keys
    {
        key("Ext K2"; "Ext A 2") { Enabled = false; IncludedFields = "Ext B 2"; }
        key("Ext U2"; "Ext C 2") { Enabled = false; IncludedFields = "Ext B 2"; }
    }
}

codeunit 73720 "LT DKS Included Fields"
{
    Subtype = Test;

    var
        L: Text;
        Assert: Codeunit Assert;

    [Test]
    procedure Own_Open_Active()
    var
        R: RecordRef;
    begin
        L := '';
        R.Open(Database::"LT DKS Own Inc");
        ActiveOf(R);
        Assert.AreEqual('keys 11: 1 Id Yes; 2 Name No; 3 Code2 No; 4 F3 Yes; 5 F4 No; 6 F5 No; 7 F6 No; 8 F7 No; 9 Ext A 1 No; 10 Ext C 1 No; 11 $systemId Yes; | ', L, 'Own_Open_Active');
    end;

    [Test]
    procedure Own_Open_Select()
    var
        R: RecordRef;
    begin
        L := '';
        R.Open(Database::"LT DKS Own Inc");
        SelectOf(R);
        Assert.AreEqual('1 Dialog selected 1 Id now 1; 2 DB:KeyNotFound The LT DKS Own Inc table does not have an active key at index 2. now 1; 3 DB:KeyNotFound The LT DKS Own Inc table does not have an active key at index 3. now 1; 4 Dialog selected 4 F3 now 4; 5 DB:KeyNotFound The LT DKS Own Inc table does not have an active key at index 5. now 1; 6 DB:KeyNotFound The LT DKS Own Inc table does not have an active key at index 6. now 1; 7 DB:KeyNotFound The LT DKS Own Inc table does not have an active key at index 7. now 1; 8 DB:KeyNotFound The LT DKS Own Inc table does not have an active key at index 8. now 1; 9 DB:KeyNotFound The LT DKS Own Inc table does not have an active key at index 9. now 1; 10 DB:KeyNotFound The LT DKS Own Inc table does not have an active key at index 10. now 1; 11 Dialog selected 11 System ID now 11;  | ', L, 'Own_Open_Select');
    end;

    [Test]
    procedure Own_Open_View()
    var
        R: RecordRef;
    begin
        L := '';
        R.Open(Database::"LT DKS Own Inc");
        ViewOf(R);
        Assert.AreEqual('1 1 Id; 2 -1 Name; 3 -1 Code2; 4 4 F3; 5 -1 F4; 6 -1 F5; 7 -1 F6; 8 -1 F7; 9 -1 Ext A 1; 10 -1 Ext C 1;  | ', L, 'Own_Open_View');
    end;

    [Test]
    procedure Own_TempOpen_All()
    var
        R: RecordRef;
    begin
        L := '';
        R.Open(Database::"LT DKS Own Inc", true);
        ActiveOf(R);
        SelectOf(R);
        ViewOf(R);
        Assert.AreEqual('keys 11: 1 Id Yes; 2 Name No; 3 Code2 No; 4 F3 Yes; 5 F4 No; 6 F5 No; 7 F6 No; 8 F7 No; 9 Ext A 1 No; 10 Ext C 1 No; 11 $systemId Yes; | 1 Dialog selected 1 Id now 1; 2 DB:KeyNotFound The LT DKS Own Inc table does not have an active key at index 2. now 1; 3 DB:KeyNotFound The LT DKS Own Inc table does not have an active key at index 3. now 1; 4 Dialog selected 4 F3 now 4; 5 DB:KeyNotFound The LT DKS Own Inc table does not have an active key at index 5. now 1; 6 DB:KeyNotFound The LT DKS Own Inc table does not have an active key at index 6. now 1; 7 DB:KeyNotFound The LT DKS Own Inc table does not have an active key at index 7. now 1; 8 DB:KeyNotFound The LT DKS Own Inc table does not have an active key at index 8. now 1; 9 DB:KeyNotFound The LT DKS Own Inc table does not have an active key at index 9. now 1; 10 DB:KeyNotFound The LT DKS Own Inc table does not have an active key at index 10. now 1; 11 Dialog selected 11 System ID now 11;  | 1 1 Id; 2 -1 Name; 3 -1 Code2; 4 4 F3; 5 -1 F4; 6 -1 F5; 7 -1 F6; 8 -1 F7; 9 -1 Ext A 1; 10 -1 Ext C 1;  | ', L, 'Own_TempOpen_All');
    end;

    [Test]
    procedure Own_GetTable_All()
    var
        R: RecordRef;
        Row: Record "LT DKS Own Inc";
    begin
        L := '';
        R.GetTable(Row);
        ActiveOf(R);
        SelectOf(R);
        ViewOf(R);
        Assert.AreEqual('keys 11: 1 Id Yes; 2 Name No; 3 Code2 No; 4 F3 Yes; 5 F4 No; 6 F5 No; 7 F6 No; 8 F7 No; 9 Ext A 1 No; 10 Ext C 1 No; 11 $systemId Yes; | 1 Dialog selected 1 Id now 1; 2 DB:KeyNotFound The LT DKS Own Inc table does not have an active key at index 2. now 1; 3 DB:KeyNotFound The LT DKS Own Inc table does not have an active key at index 3. now 1; 4 Dialog selected 4 F3 now 4; 5 DB:KeyNotFound The LT DKS Own Inc table does not have an active key at index 5. now 1; 6 DB:KeyNotFound The LT DKS Own Inc table does not have an active key at index 6. now 1; 7 DB:KeyNotFound The LT DKS Own Inc table does not have an active key at index 7. now 1; 8 DB:KeyNotFound The LT DKS Own Inc table does not have an active key at index 8. now 1; 9 DB:KeyNotFound The LT DKS Own Inc table does not have an active key at index 9. now 1; 10 DB:KeyNotFound The LT DKS Own Inc table does not have an active key at index 10. now 1; 11 Dialog selected 11 System ID now 11;  | 1 1 Id; 2 -1 Name; 3 -1 Code2; 4 4 F3; 5 -1 F4; 6 -1 F5; 7 -1 F6; 8 -1 F7; 9 -1 Ext A 1; 10 -1 Ext C 1;  | ', L, 'Own_GetTable_All');
    end;

    [Test]
    procedure Own_GetTableTemp_All()
    var
        R: RecordRef;
        Row: Record "LT DKS Own Inc" temporary;
    begin
        L := '';
        R.GetTable(Row);
        ActiveOf(R);
        SelectOf(R);
        ViewOf(R);
        Assert.AreEqual('keys 11: 1 Id Yes; 2 Name No; 3 Code2 No; 4 F3 Yes; 5 F4 No; 6 F5 No; 7 F6 No; 8 F7 No; 9 Ext A 1 No; 10 Ext C 1 No; 11 $systemId Yes; | 1 Dialog selected 1 Id now 1; 2 DB:KeyNotFound The LT DKS Own Inc table does not have an active key at index 2. now 1; 3 DB:KeyNotFound The LT DKS Own Inc table does not have an active key at index 3. now 1; 4 Dialog selected 4 F3 now 4; 5 DB:KeyNotFound The LT DKS Own Inc table does not have an active key at index 5. now 1; 6 DB:KeyNotFound The LT DKS Own Inc table does not have an active key at index 6. now 1; 7 DB:KeyNotFound The LT DKS Own Inc table does not have an active key at index 7. now 1; 8 DB:KeyNotFound The LT DKS Own Inc table does not have an active key at index 8. now 1; 9 DB:KeyNotFound The LT DKS Own Inc table does not have an active key at index 9. now 1; 10 DB:KeyNotFound The LT DKS Own Inc table does not have an active key at index 10. now 1; 11 Dialog selected 11 System ID now 11;  | 1 1 Id; 2 -1 Name; 3 -1 Code2; 4 4 F3; 5 -1 F4; 6 -1 F5; 7 -1 F6; 8 -1 F7; 9 -1 Ext A 1; 10 -1 Ext C 1;  | ', L, 'Own_GetTableTemp_All');
    end;

    [Test]
    procedure Own_RecordSetCurrentKey()
    var
        R: RecordRef;
        Row: Record "LT DKS Own Inc";
    begin
        L := '';
        Row.SetCurrentKey(Name);
        R.GetTable(Row);
        L += Format(R.CurrentKeyIndex()) + ' ' + R.CurrentKey();
        Row.SetCurrentKey(Code2);
        R.GetTable(Row);
        L += '; ' + Format(R.CurrentKeyIndex()) + ' ' + R.CurrentKey();
        Row.SetCurrentKey(F3);
        R.GetTable(Row);
        L += '; ' + Format(R.CurrentKeyIndex()) + ' ' + R.CurrentKey();
        Assert.AreEqual('-1 Name; -1 Code2; 4 F3', L, 'Own_RecordSetCurrentKey');
    end;

    [Test]
    procedure Dep_Open_Active()
    var
        R: RecordRef;
    begin
        L := '';
        R.Open(Database::"LT DKS Dep Inc");
        ActiveOf(R);
        Assert.AreEqual('keys 11: 1 Id Yes; 2 Name No; 3 Code2 No; 4 F3 Yes; 5 F4 No; 6 F5 No; 7 F6 No; 8 F7 No; 9 Ext A 2 No; 10 Ext C 2 No; 11 $systemId Yes; | ', L, 'Dep_Open_Active');
    end;

    [Test]
    procedure Dep_Open_Select()
    var
        R: RecordRef;
    begin
        L := '';
        R.Open(Database::"LT DKS Dep Inc");
        SelectOf(R);
        Assert.AreEqual('1 Dialog selected 1 Id now 1; 2 DB:KeyNotFound The LT DKS Dep Inc table does not have an active key at index 2. now 1; 3 DB:KeyNotFound The LT DKS Dep Inc table does not have an active key at index 3. now 1; 4 Dialog selected 4 F3 now 4; 5 DB:KeyNotFound The LT DKS Dep Inc table does not have an active key at index 5. now 1; 6 DB:KeyNotFound The LT DKS Dep Inc table does not have an active key at index 6. now 1; 7 DB:KeyNotFound The LT DKS Dep Inc table does not have an active key at index 7. now 1; 8 DB:KeyNotFound The LT DKS Dep Inc table does not have an active key at index 8. now 1; 9 DB:KeyNotFound The LT DKS Dep Inc table does not have an active key at index 9. now 1; 10 DB:KeyNotFound The LT DKS Dep Inc table does not have an active key at index 10. now 1; 11 Dialog selected 11 System ID now 11;  | ', L, 'Dep_Open_Select');
    end;

    [Test]
    procedure Dep_Open_View()
    var
        R: RecordRef;
    begin
        L := '';
        R.Open(Database::"LT DKS Dep Inc");
        ViewOf(R);
        Assert.AreEqual('1 1 Id; 2 -1 Name; 3 -1 Code2; 4 4 F3; 5 -1 F4; 6 -1 F5; 7 -1 F6; 8 -1 F7; 9 -1 Ext A 2; 10 -1 Ext C 2;  | ', L, 'Dep_Open_View');
    end;

    [Test]
    procedure Dep_TempOpen_All()
    var
        R: RecordRef;
    begin
        L := '';
        R.Open(Database::"LT DKS Dep Inc", true);
        ActiveOf(R);
        SelectOf(R);
        ViewOf(R);
        Assert.AreEqual('keys 11: 1 Id Yes; 2 Name No; 3 Code2 No; 4 F3 Yes; 5 F4 No; 6 F5 No; 7 F6 No; 8 F7 No; 9 Ext A 2 No; 10 Ext C 2 No; 11 $systemId Yes; | 1 Dialog selected 1 Id now 1; 2 DB:KeyNotFound The LT DKS Dep Inc table does not have an active key at index 2. now 1; 3 DB:KeyNotFound The LT DKS Dep Inc table does not have an active key at index 3. now 1; 4 Dialog selected 4 F3 now 4; 5 DB:KeyNotFound The LT DKS Dep Inc table does not have an active key at index 5. now 1; 6 DB:KeyNotFound The LT DKS Dep Inc table does not have an active key at index 6. now 1; 7 DB:KeyNotFound The LT DKS Dep Inc table does not have an active key at index 7. now 1; 8 DB:KeyNotFound The LT DKS Dep Inc table does not have an active key at index 8. now 1; 9 DB:KeyNotFound The LT DKS Dep Inc table does not have an active key at index 9. now 1; 10 DB:KeyNotFound The LT DKS Dep Inc table does not have an active key at index 10. now 1; 11 Dialog selected 11 System ID now 11;  | 1 1 Id; 2 -1 Name; 3 -1 Code2; 4 4 F3; 5 -1 F4; 6 -1 F5; 7 -1 F6; 8 -1 F7; 9 -1 Ext A 2; 10 -1 Ext C 2;  | ', L, 'Dep_TempOpen_All');
    end;

    [Test]
    procedure Dep_GetTable_All()
    var
        R: RecordRef;
        Row: Record "LT DKS Dep Inc";
    begin
        L := '';
        R.GetTable(Row);
        ActiveOf(R);
        SelectOf(R);
        ViewOf(R);
        Assert.AreEqual('keys 11: 1 Id Yes; 2 Name No; 3 Code2 No; 4 F3 Yes; 5 F4 No; 6 F5 No; 7 F6 No; 8 F7 No; 9 Ext A 2 No; 10 Ext C 2 No; 11 $systemId Yes; | 1 Dialog selected 1 Id now 1; 2 DB:KeyNotFound The LT DKS Dep Inc table does not have an active key at index 2. now 1; 3 DB:KeyNotFound The LT DKS Dep Inc table does not have an active key at index 3. now 1; 4 Dialog selected 4 F3 now 4; 5 DB:KeyNotFound The LT DKS Dep Inc table does not have an active key at index 5. now 1; 6 DB:KeyNotFound The LT DKS Dep Inc table does not have an active key at index 6. now 1; 7 DB:KeyNotFound The LT DKS Dep Inc table does not have an active key at index 7. now 1; 8 DB:KeyNotFound The LT DKS Dep Inc table does not have an active key at index 8. now 1; 9 DB:KeyNotFound The LT DKS Dep Inc table does not have an active key at index 9. now 1; 10 DB:KeyNotFound The LT DKS Dep Inc table does not have an active key at index 10. now 1; 11 Dialog selected 11 System ID now 11;  | 1 1 Id; 2 -1 Name; 3 -1 Code2; 4 4 F3; 5 -1 F4; 6 -1 F5; 7 -1 F6; 8 -1 F7; 9 -1 Ext A 2; 10 -1 Ext C 2;  | ', L, 'Dep_GetTable_All');
    end;

    [Test]
    procedure Dep_GetTableTemp_All()
    var
        R: RecordRef;
        Row: Record "LT DKS Dep Inc" temporary;
    begin
        L := '';
        R.GetTable(Row);
        ActiveOf(R);
        SelectOf(R);
        ViewOf(R);
        Assert.AreEqual('keys 11: 1 Id Yes; 2 Name No; 3 Code2 No; 4 F3 Yes; 5 F4 No; 6 F5 No; 7 F6 No; 8 F7 No; 9 Ext A 2 No; 10 Ext C 2 No; 11 $systemId Yes; | 1 Dialog selected 1 Id now 1; 2 DB:KeyNotFound The LT DKS Dep Inc table does not have an active key at index 2. now 1; 3 DB:KeyNotFound The LT DKS Dep Inc table does not have an active key at index 3. now 1; 4 Dialog selected 4 F3 now 4; 5 DB:KeyNotFound The LT DKS Dep Inc table does not have an active key at index 5. now 1; 6 DB:KeyNotFound The LT DKS Dep Inc table does not have an active key at index 6. now 1; 7 DB:KeyNotFound The LT DKS Dep Inc table does not have an active key at index 7. now 1; 8 DB:KeyNotFound The LT DKS Dep Inc table does not have an active key at index 8. now 1; 9 DB:KeyNotFound The LT DKS Dep Inc table does not have an active key at index 9. now 1; 10 DB:KeyNotFound The LT DKS Dep Inc table does not have an active key at index 10. now 1; 11 Dialog selected 11 System ID now 11;  | 1 1 Id; 2 -1 Name; 3 -1 Code2; 4 4 F3; 5 -1 F4; 6 -1 F5; 7 -1 F6; 8 -1 F7; 9 -1 Ext A 2; 10 -1 Ext C 2;  | ', L, 'Dep_GetTableTemp_All');
    end;

    [Test]
    procedure Dep_RecordSetCurrentKey()
    var
        R: RecordRef;
        Row: Record "LT DKS Dep Inc";
    begin
        L := '';
        Row.SetCurrentKey(Name);
        R.GetTable(Row);
        L += Format(R.CurrentKeyIndex()) + ' ' + R.CurrentKey();
        Row.SetCurrentKey(Code2);
        R.GetTable(Row);
        L += '; ' + Format(R.CurrentKeyIndex()) + ' ' + R.CurrentKey();
        Row.SetCurrentKey(F3);
        R.GetTable(Row);
        L += '; ' + Format(R.CurrentKeyIndex()) + ' ' + R.CurrentKey();
        Assert.AreEqual('-1 Name; -1 Code2; 4 F3', L, 'Dep_RecordSetCurrentKey');
    end;

    local procedure ActiveOf(var R: RecordRef)
    var
        K: KeyRef;
        I: Integer;
    begin
        L += 'keys ' + Format(R.KeyCount()) + ':';
        for I := 1 to R.KeyCount() do begin
            K := R.KeyIndex(I);
            L += ' ' + Format(I) + ' ' + K.FieldIndex(1).Name() + ' ' + Format(K.Active()) + ';';
        end;
        L += ' | ';
    end;

    local procedure SelectOf(var R: RecordRef)
    var
        I: Integer;
    begin
        for I := 1 to R.KeyCount() do begin
            R.CurrentKeyIndex(1);
            asserterror SelectOne(R, I);
            L += Format(I) + ' ' + GetLastErrorCode() + ' ' + GetLastErrorText() + ' now ' + Format(R.CurrentKeyIndex()) + '; ';
        end;
        L += ' | ';
    end;

    local procedure SelectOne(var R: RecordRef; I: Integer)
    begin
        R.CurrentKeyIndex(I);
        Error('selected %1 %2', R.CurrentKeyIndex(), R.CurrentKey());
    end;

    local procedure ViewOf(var R: RecordRef)
    var
        I: Integer;
    begin
        for I := 1 to R.KeyCount() - 1 do begin
            R.SetView('SORTING(' + R.KeyIndex(I).FieldIndex(1).Name() + ')');
            L += Format(I) + ' ' + Format(R.CurrentKeyIndex()) + ' ' + R.CurrentKey() + '; ';
        end;
        L += ' | ';
    end;
}
