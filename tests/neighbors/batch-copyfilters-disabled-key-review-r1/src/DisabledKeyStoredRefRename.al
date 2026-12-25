// RecordRef.Rename and Record.Rename onto a duplicate of an enabled unique key, stored records, result used and not. Only Record.Rename runs with OnRename.
// Values measured on BC 28.5.
// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/recordref/recordref-rename-method
// Scope: in-scope
// Fixtures used: Assert; own tables; support table 60704
// local object: the unique key and the OnRename trigger are what the tests check; the rows are committed
table 73734 "LT DKS Own Ref Ena"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Code[20]) { }
        field(3; Mode; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(K; Name) { Unique = true; }
    }
}

table 73735 "LT DKS Trg Ena"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Code[20]) { }
        field(3; Mode; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(K; Name) { Unique = true; }
    }

    trigger OnRename()
    var
        Log: Record "LT DKS Ref Log";
    begin
        Log.Id := 0;
        if Rec.Mode = 1 then
            Log.Insert()
        else
            if Log.Insert() then;
    end;
}

table 73736 "LT DKS Ref Log"
{
    fields { field(1; Id; Integer) { AutoIncrement = true; } }
    keys { key(PK; Id) { } }
}

codeunit 73721 "LT DKS Stored Ref Rename"
{
    Subtype = Test;

    var
        L: Text;
        Assert: Codeunit Assert;

    [Test]
    procedure Own_Open_Used()
    var
        R: RecordRef;
        Row: Record "LT DKS Own Ref Ena";
    begin
        L := '';
        Row.DeleteAll();
        Row.Id := 1; Row.Name := 'SAME'; Row.Mode := 0; Row.Insert();
        Row.Id := 2; Row.Name := 'OTHER'; Row.Mode := 0; Row.Insert();
        Commit();
        R.Open(Database::"LT DKS Own Ref Ena");
        R.Field(1).Value := 2;
        R.Find('=');
        R.Field(2).Value := 'SAME';
        asserterror RefUsed(R);
        L += GetLastErrorCode() + ': ' + GetLastErrorText();
        Row.Reset();
        L += ' count ' + Format(Row.Count()) + ' old id ' + Format(Row.Get(2)) + ' new id ' + Format(Row.Get(9));
        Row.DeleteAll();
        Commit();
        Assert.AreEqual('DB:RecordExists: There is already a record in table LT DKS Own Ref Ena that has the same values in a unique index for the following fields: Name=''SAME'' count 2 old id Yes new id No', L, 'Own_Open_Used');
    end;

    [Test]
    procedure Own_Open_If()
    var
        R: RecordRef;
        Row: Record "LT DKS Own Ref Ena";
    begin
        L := '';
        Row.DeleteAll();
        Row.Id := 1; Row.Name := 'SAME'; Row.Mode := 0; Row.Insert();
        Row.Id := 2; Row.Name := 'OTHER'; Row.Mode := 0; Row.Insert();
        Commit();
        R.Open(Database::"LT DKS Own Ref Ena");
        R.Field(1).Value := 2;
        R.Find('=');
        R.Field(2).Value := 'SAME';
        asserterror RefIf(R);
        L += GetLastErrorCode() + ': ' + GetLastErrorText();
        Row.Reset();
        L += ' count ' + Format(Row.Count()) + ' old id ' + Format(Row.Get(2)) + ' new id ' + Format(Row.Get(9));
        Row.DeleteAll();
        Commit();
        Assert.AreEqual('DB:RecordExists: There is already a record in table LT DKS Own Ref Ena that has the same values in a unique index for the following fields: Name=''SAME'' count 2 old id Yes new id No', L, 'Own_Open_If');
    end;

    [Test]
    procedure Own_Open_Statement()
    var
        R: RecordRef;
        Row: Record "LT DKS Own Ref Ena";
    begin
        L := '';
        Row.DeleteAll();
        Row.Id := 1; Row.Name := 'SAME'; Row.Mode := 0; Row.Insert();
        Row.Id := 2; Row.Name := 'OTHER'; Row.Mode := 0; Row.Insert();
        Commit();
        R.Open(Database::"LT DKS Own Ref Ena");
        R.Field(1).Value := 2;
        R.Find('=');
        R.Field(2).Value := 'SAME';
        asserterror RefStatement(R);
        L += GetLastErrorCode() + ': ' + GetLastErrorText();
        Row.Reset();
        L += ' count ' + Format(Row.Count()) + ' old id ' + Format(Row.Get(2)) + ' new id ' + Format(Row.Get(9));
        Row.DeleteAll();
        Commit();
        Assert.AreEqual('DB:RecordExists: There is already a record in table LT DKS Own Ref Ena that has the same values in a unique index for the following fields: Name=''SAME'' count 2 old id Yes new id No', L, 'Own_Open_Statement');
    end;

    [Test]
    procedure Own_GetTable_Used()
    var
        R: RecordRef;
        Row: Record "LT DKS Own Ref Ena";
    begin
        L := '';
        Row.DeleteAll();
        Row.Id := 1; Row.Name := 'SAME'; Row.Mode := 0; Row.Insert();
        Row.Id := 2; Row.Name := 'OTHER'; Row.Mode := 0; Row.Insert();
        Commit();
        Row.Get(2);
        R.GetTable(Row);
        R.Field(2).Value := 'SAME';
        asserterror RefUsed(R);
        L += GetLastErrorCode() + ': ' + GetLastErrorText();
        Row.Reset();
        L += ' count ' + Format(Row.Count()) + ' old id ' + Format(Row.Get(2)) + ' new id ' + Format(Row.Get(9));
        Row.DeleteAll();
        Commit();
        Assert.AreEqual('DB:RecordExists: There is already a record in table LT DKS Own Ref Ena that has the same values in a unique index for the following fields: Name=''SAME'' count 2 old id Yes new id No', L, 'Own_GetTable_Used');
    end;

    [Test]
    procedure Own_GetTable_If()
    var
        R: RecordRef;
        Row: Record "LT DKS Own Ref Ena";
    begin
        L := '';
        Row.DeleteAll();
        Row.Id := 1; Row.Name := 'SAME'; Row.Mode := 0; Row.Insert();
        Row.Id := 2; Row.Name := 'OTHER'; Row.Mode := 0; Row.Insert();
        Commit();
        Row.Get(2);
        R.GetTable(Row);
        R.Field(2).Value := 'SAME';
        asserterror RefIf(R);
        L += GetLastErrorCode() + ': ' + GetLastErrorText();
        Row.Reset();
        L += ' count ' + Format(Row.Count()) + ' old id ' + Format(Row.Get(2)) + ' new id ' + Format(Row.Get(9));
        Row.DeleteAll();
        Commit();
        Assert.AreEqual('DB:RecordExists: There is already a record in table LT DKS Own Ref Ena that has the same values in a unique index for the following fields: Name=''SAME'' count 2 old id Yes new id No', L, 'Own_GetTable_If');
    end;

    [Test]
    procedure Own_GetTable_Statement()
    var
        R: RecordRef;
        Row: Record "LT DKS Own Ref Ena";
    begin
        L := '';
        Row.DeleteAll();
        Row.Id := 1; Row.Name := 'SAME'; Row.Mode := 0; Row.Insert();
        Row.Id := 2; Row.Name := 'OTHER'; Row.Mode := 0; Row.Insert();
        Commit();
        Row.Get(2);
        R.GetTable(Row);
        R.Field(2).Value := 'SAME';
        asserterror RefStatement(R);
        L += GetLastErrorCode() + ': ' + GetLastErrorText();
        Row.Reset();
        L += ' count ' + Format(Row.Count()) + ' old id ' + Format(Row.Get(2)) + ' new id ' + Format(Row.Get(9));
        Row.DeleteAll();
        Commit();
        Assert.AreEqual('DB:RecordExists: There is already a record in table LT DKS Own Ref Ena that has the same values in a unique index for the following fields: Name=''SAME'' count 2 old id Yes new id No', L, 'Own_GetTable_Statement');
    end;

    [Test]
    procedure Own_RecordUsed()
    var
        Row: Record "LT DKS Own Ref Ena";
        Ok: Boolean;
    begin
        L := '';
        Row.DeleteAll();
        Row.Id := 1; Row.Name := 'SAME'; Row.Mode := 0; Row.Insert();
        Row.Id := 2; Row.Name := 'OTHER'; Row.Mode := 0; Row.Insert();
        Commit();
        Row.Get(2);
        Row.Name := 'SAME';
        asserterror Ok := Row.Rename(9);
        L += GetLastErrorCode() + ': ' + GetLastErrorText();
        Row.Reset();
        L += ' count ' + Format(Row.Count()) + ' old id ' + Format(Row.Get(2)) + ' new id ' + Format(Row.Get(9));
        Row.DeleteAll();
        Commit();
        Assert.AreEqual('DB:RecordExists: There is already a record in table LT DKS Own Ref Ena that has the same values in a unique index for the following fields: Name=''SAME'' count 2 old id Yes new id No', L, 'Own_RecordUsed');
    end;

    [Test]
    procedure Own_RecordStatement()
    var
        Row: Record "LT DKS Own Ref Ena";
    begin
        L := '';
        Row.DeleteAll();
        Row.Id := 1; Row.Name := 'SAME'; Row.Mode := 0; Row.Insert();
        Row.Id := 2; Row.Name := 'OTHER'; Row.Mode := 0; Row.Insert();
        Commit();
        Row.Get(2);
        Row.Name := 'SAME';
        asserterror Row.Rename(9);
        L += GetLastErrorCode() + ': ' + GetLastErrorText();
        Row.Reset();
        L += ' count ' + Format(Row.Count()) + ' old id ' + Format(Row.Get(2)) + ' new id ' + Format(Row.Get(9));
        Row.DeleteAll();
        Commit();
        Assert.AreEqual('DB:RecordExists: There is already a record in table LT DKS Own Ref Ena that has the same values in a unique index for the following fields: Name=''SAME'' count 2 old id Yes new id No', L, 'Own_RecordStatement');
    end;

    [Test]
    procedure Own_Ref_InsertModify()
    var
        R: RecordRef;
        Row: Record "LT DKS Own Ref Ena";
        Ok: Boolean;
    begin
        L := '';
        Row.DeleteAll();
        Row.Id := 1; Row.Name := 'SAME'; Row.Mode := 0; Row.Insert();
        Row.Id := 2; Row.Name := 'OTHER'; Row.Mode := 0; Row.Insert();
        Commit();
        R.Open(Database::"LT DKS Own Ref Ena");
        R.Field(1).Value := 2;
        R.Find('=');
        R.Field(2).Value := 'SAME';
        Ok := R.Modify();
        L += 'modify ' + Format(Ok);
        R.Field(1).Value := 3;
        Ok := R.Insert();
        L += ' insert ' + Format(Ok) + ' count ' + Format(Row.Count());
        Row.DeleteAll();
        Commit();
        Assert.AreEqual('modify No insert No count 2', L, 'Own_Ref_InsertModify');
    end;

    [Test]
    procedure Dep_Open_Used()
    var
        R: RecordRef;
        Row: Record "LT DKS Dep Ref Ena";
    begin
        L := '';
        Row.DeleteAll();
        Row.Id := 1; Row.Name := 'SAME'; Row.Mode := 0; Row.Insert();
        Row.Id := 2; Row.Name := 'OTHER'; Row.Mode := 0; Row.Insert();
        Commit();
        R.Open(Database::"LT DKS Dep Ref Ena");
        R.Field(1).Value := 2;
        R.Find('=');
        R.Field(2).Value := 'SAME';
        asserterror RefUsed(R);
        L += GetLastErrorCode() + ': ' + GetLastErrorText();
        Row.Reset();
        L += ' count ' + Format(Row.Count()) + ' old id ' + Format(Row.Get(2)) + ' new id ' + Format(Row.Get(9));
        Row.DeleteAll();
        Commit();
        Assert.AreEqual('DB:RecordExists: There is already a record in table LT DKS Dep Ref Ena that has the same values in a unique index for the following fields: Name=''SAME'' count 2 old id Yes new id No', L, 'Dep_Open_Used');
    end;

    [Test]
    procedure Dep_Open_If()
    var
        R: RecordRef;
        Row: Record "LT DKS Dep Ref Ena";
    begin
        L := '';
        Row.DeleteAll();
        Row.Id := 1; Row.Name := 'SAME'; Row.Mode := 0; Row.Insert();
        Row.Id := 2; Row.Name := 'OTHER'; Row.Mode := 0; Row.Insert();
        Commit();
        R.Open(Database::"LT DKS Dep Ref Ena");
        R.Field(1).Value := 2;
        R.Find('=');
        R.Field(2).Value := 'SAME';
        asserterror RefIf(R);
        L += GetLastErrorCode() + ': ' + GetLastErrorText();
        Row.Reset();
        L += ' count ' + Format(Row.Count()) + ' old id ' + Format(Row.Get(2)) + ' new id ' + Format(Row.Get(9));
        Row.DeleteAll();
        Commit();
        Assert.AreEqual('DB:RecordExists: There is already a record in table LT DKS Dep Ref Ena that has the same values in a unique index for the following fields: Name=''SAME'' count 2 old id Yes new id No', L, 'Dep_Open_If');
    end;

    [Test]
    procedure Dep_Open_Statement()
    var
        R: RecordRef;
        Row: Record "LT DKS Dep Ref Ena";
    begin
        L := '';
        Row.DeleteAll();
        Row.Id := 1; Row.Name := 'SAME'; Row.Mode := 0; Row.Insert();
        Row.Id := 2; Row.Name := 'OTHER'; Row.Mode := 0; Row.Insert();
        Commit();
        R.Open(Database::"LT DKS Dep Ref Ena");
        R.Field(1).Value := 2;
        R.Find('=');
        R.Field(2).Value := 'SAME';
        asserterror RefStatement(R);
        L += GetLastErrorCode() + ': ' + GetLastErrorText();
        Row.Reset();
        L += ' count ' + Format(Row.Count()) + ' old id ' + Format(Row.Get(2)) + ' new id ' + Format(Row.Get(9));
        Row.DeleteAll();
        Commit();
        Assert.AreEqual('DB:RecordExists: There is already a record in table LT DKS Dep Ref Ena that has the same values in a unique index for the following fields: Name=''SAME'' count 2 old id Yes new id No', L, 'Dep_Open_Statement');
    end;

    [Test]
    procedure Dep_GetTable_Used()
    var
        R: RecordRef;
        Row: Record "LT DKS Dep Ref Ena";
    begin
        L := '';
        Row.DeleteAll();
        Row.Id := 1; Row.Name := 'SAME'; Row.Mode := 0; Row.Insert();
        Row.Id := 2; Row.Name := 'OTHER'; Row.Mode := 0; Row.Insert();
        Commit();
        Row.Get(2);
        R.GetTable(Row);
        R.Field(2).Value := 'SAME';
        asserterror RefUsed(R);
        L += GetLastErrorCode() + ': ' + GetLastErrorText();
        Row.Reset();
        L += ' count ' + Format(Row.Count()) + ' old id ' + Format(Row.Get(2)) + ' new id ' + Format(Row.Get(9));
        Row.DeleteAll();
        Commit();
        Assert.AreEqual('DB:RecordExists: There is already a record in table LT DKS Dep Ref Ena that has the same values in a unique index for the following fields: Name=''SAME'' count 2 old id Yes new id No', L, 'Dep_GetTable_Used');
    end;

    [Test]
    procedure Dep_GetTable_If()
    var
        R: RecordRef;
        Row: Record "LT DKS Dep Ref Ena";
    begin
        L := '';
        Row.DeleteAll();
        Row.Id := 1; Row.Name := 'SAME'; Row.Mode := 0; Row.Insert();
        Row.Id := 2; Row.Name := 'OTHER'; Row.Mode := 0; Row.Insert();
        Commit();
        Row.Get(2);
        R.GetTable(Row);
        R.Field(2).Value := 'SAME';
        asserterror RefIf(R);
        L += GetLastErrorCode() + ': ' + GetLastErrorText();
        Row.Reset();
        L += ' count ' + Format(Row.Count()) + ' old id ' + Format(Row.Get(2)) + ' new id ' + Format(Row.Get(9));
        Row.DeleteAll();
        Commit();
        Assert.AreEqual('DB:RecordExists: There is already a record in table LT DKS Dep Ref Ena that has the same values in a unique index for the following fields: Name=''SAME'' count 2 old id Yes new id No', L, 'Dep_GetTable_If');
    end;

    [Test]
    procedure Dep_GetTable_Statement()
    var
        R: RecordRef;
        Row: Record "LT DKS Dep Ref Ena";
    begin
        L := '';
        Row.DeleteAll();
        Row.Id := 1; Row.Name := 'SAME'; Row.Mode := 0; Row.Insert();
        Row.Id := 2; Row.Name := 'OTHER'; Row.Mode := 0; Row.Insert();
        Commit();
        Row.Get(2);
        R.GetTable(Row);
        R.Field(2).Value := 'SAME';
        asserterror RefStatement(R);
        L += GetLastErrorCode() + ': ' + GetLastErrorText();
        Row.Reset();
        L += ' count ' + Format(Row.Count()) + ' old id ' + Format(Row.Get(2)) + ' new id ' + Format(Row.Get(9));
        Row.DeleteAll();
        Commit();
        Assert.AreEqual('DB:RecordExists: There is already a record in table LT DKS Dep Ref Ena that has the same values in a unique index for the following fields: Name=''SAME'' count 2 old id Yes new id No', L, 'Dep_GetTable_Statement');
    end;

    [Test]
    procedure Dep_RecordUsed()
    var
        Row: Record "LT DKS Dep Ref Ena";
        Ok: Boolean;
    begin
        L := '';
        Row.DeleteAll();
        Row.Id := 1; Row.Name := 'SAME'; Row.Mode := 0; Row.Insert();
        Row.Id := 2; Row.Name := 'OTHER'; Row.Mode := 0; Row.Insert();
        Commit();
        Row.Get(2);
        Row.Name := 'SAME';
        asserterror Ok := Row.Rename(9);
        L += GetLastErrorCode() + ': ' + GetLastErrorText();
        Row.Reset();
        L += ' count ' + Format(Row.Count()) + ' old id ' + Format(Row.Get(2)) + ' new id ' + Format(Row.Get(9));
        Row.DeleteAll();
        Commit();
        Assert.AreEqual('DB:RecordExists: There is already a record in table LT DKS Dep Ref Ena that has the same values in a unique index for the following fields: Name=''SAME'' count 2 old id Yes new id No', L, 'Dep_RecordUsed');
    end;

    [Test]
    procedure Dep_RecordStatement()
    var
        Row: Record "LT DKS Dep Ref Ena";
    begin
        L := '';
        Row.DeleteAll();
        Row.Id := 1; Row.Name := 'SAME'; Row.Mode := 0; Row.Insert();
        Row.Id := 2; Row.Name := 'OTHER'; Row.Mode := 0; Row.Insert();
        Commit();
        Row.Get(2);
        Row.Name := 'SAME';
        asserterror Row.Rename(9);
        L += GetLastErrorCode() + ': ' + GetLastErrorText();
        Row.Reset();
        L += ' count ' + Format(Row.Count()) + ' old id ' + Format(Row.Get(2)) + ' new id ' + Format(Row.Get(9));
        Row.DeleteAll();
        Commit();
        Assert.AreEqual('DB:RecordExists: There is already a record in table LT DKS Dep Ref Ena that has the same values in a unique index for the following fields: Name=''SAME'' count 2 old id Yes new id No', L, 'Dep_RecordStatement');
    end;

    [Test]
    procedure Dep_Ref_InsertModify()
    var
        R: RecordRef;
        Row: Record "LT DKS Dep Ref Ena";
        Ok: Boolean;
    begin
        L := '';
        Row.DeleteAll();
        Row.Id := 1; Row.Name := 'SAME'; Row.Mode := 0; Row.Insert();
        Row.Id := 2; Row.Name := 'OTHER'; Row.Mode := 0; Row.Insert();
        Commit();
        R.Open(Database::"LT DKS Dep Ref Ena");
        R.Field(1).Value := 2;
        R.Find('=');
        R.Field(2).Value := 'SAME';
        Ok := R.Modify();
        L += 'modify ' + Format(Ok);
        R.Field(1).Value := 3;
        Ok := R.Insert();
        L += ' insert ' + Format(Ok) + ' count ' + Format(Row.Count());
        Row.DeleteAll();
        Commit();
        Assert.AreEqual('modify No insert No count 2', L, 'Dep_Ref_InsertModify');
    end;

    [Test]
    procedure TriggerStatement_RenameUsed()
    var
        Row: Record "LT DKS Trg Ena";
    begin
        L := '';
        Row.DeleteAll();
        Row.Id := 1; Row.Name := 'SAME'; Row.Mode := 1; Row.Insert();
        Row.Id := 2; Row.Name := 'OTHER'; Row.Mode := 1; Row.Insert();
        Commit();
        Row.Get(2);
        Row.Name := 'SAME';
        asserterror if Row.Rename(9) then;
        L += GetLastErrorCode() + ': ' + GetLastErrorText();
        Row.Reset();
        L += ' count ' + Format(Row.Count()) + ' old id ' + Format(Row.Get(2)) + ' new id ' + Format(Row.Get(9));
        Row.DeleteAll();
        Commit();
        Assert.AreEqual('DB:RecordExists: There is already a record in table LT DKS Trg Ena that has the same values in a unique index for the following fields: Name=''SAME'' count 2 old id Yes new id No', L, 'TriggerStatement_RenameUsed');
    end;

    [Test]
    procedure TriggerStatement_RenameStatement()
    var
        Row: Record "LT DKS Trg Ena";
    begin
        L := '';
        Row.DeleteAll();
        Row.Id := 1; Row.Name := 'SAME'; Row.Mode := 1; Row.Insert();
        Row.Id := 2; Row.Name := 'OTHER'; Row.Mode := 1; Row.Insert();
        Commit();
        Row.Get(2);
        Row.Name := 'SAME';
        asserterror Row.Rename(9);
        L += GetLastErrorCode() + ': ' + GetLastErrorText();
        Row.Reset();
        L += ' count ' + Format(Row.Count()) + ' old id ' + Format(Row.Get(2)) + ' new id ' + Format(Row.Get(9));
        Row.DeleteAll();
        Commit();
        Assert.AreEqual('DB:RecordExists: There is already a record in table LT DKS Trg Ena that has the same values in a unique index for the following fields: Name=''SAME'' count 2 old id Yes new id No', L, 'TriggerStatement_RenameStatement');
    end;

    [Test]
    procedure TriggerUsed_RenameUsed()
    var
        Row: Record "LT DKS Trg Ena";
    begin
        L := '';
        Row.DeleteAll();
        Row.Id := 1; Row.Name := 'SAME'; Row.Mode := 2; Row.Insert();
        Row.Id := 2; Row.Name := 'OTHER'; Row.Mode := 2; Row.Insert();
        Commit();
        Row.Get(2);
        Row.Name := 'SAME';
        asserterror if Row.Rename(9) then;
        L += GetLastErrorCode() + ': ' + GetLastErrorText();
        Row.Reset();
        L += ' count ' + Format(Row.Count()) + ' old id ' + Format(Row.Get(2)) + ' new id ' + Format(Row.Get(9));
        Row.DeleteAll();
        Commit();
        Assert.AreEqual('DB:RecordExists: There is already a record in table LT DKS Trg Ena that has the same values in a unique index for the following fields: Name=''SAME'' count 2 old id Yes new id No', L, 'TriggerUsed_RenameUsed');
    end;

    [Test]
    procedure TriggerUsed_RenameStatement()
    var
        Row: Record "LT DKS Trg Ena";
    begin
        L := '';
        Row.DeleteAll();
        Row.Id := 1; Row.Name := 'SAME'; Row.Mode := 2; Row.Insert();
        Row.Id := 2; Row.Name := 'OTHER'; Row.Mode := 2; Row.Insert();
        Commit();
        Row.Get(2);
        Row.Name := 'SAME';
        asserterror Row.Rename(9);
        L += GetLastErrorCode() + ': ' + GetLastErrorText();
        Row.Reset();
        L += ' count ' + Format(Row.Count()) + ' old id ' + Format(Row.Get(2)) + ' new id ' + Format(Row.Get(9));
        Row.DeleteAll();
        Commit();
        Assert.AreEqual('DB:RecordExists: There is already a record in table LT DKS Trg Ena that has the same values in a unique index for the following fields: Name=''SAME'' count 2 old id Yes new id No', L, 'TriggerUsed_RenameStatement');
    end;

    local procedure RefUsed(var R: RecordRef)
    var
        Ok: Boolean;
    begin
        Ok := R.Rename(9);
        Error('answered %1', Ok);
    end;

    local procedure RefIf(var R: RecordRef)
    begin
        if R.Rename(9) then;
        Error('answered');
    end;

    local procedure RefStatement(var R: RecordRef)
    begin
        R.Rename(9);
        Error('no error');
    end;
}
