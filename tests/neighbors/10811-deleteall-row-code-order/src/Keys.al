// The keys and forms of the measured writes under the mask 4: the probe deletes a stored row and inserts unused keys, both as
// statements, and its DeleteAll on a Record variable finds rows.
codeunit 50130 "DN Mask Keys"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "DN Lib";
        Mode: Codeunit "DN Mode";

    [Test]
    procedure Mask4_DeleteMissing_Statement()
    var
        Row: Record "DN Mask Row";
    begin
        Lib.Seed(Database::"DN Mask Row", 1);
        Row.Id := 9;
        asserterror Row.Delete(false);
    end;

    [Test]
    procedure Mask4_DeleteMissing_Result()
    var
        Row: Record "DN Mask Row";
    begin
        Lib.Seed(Database::"DN Mask Row", 1);
        Row.Id := 9;
        if Row.Delete(false) then
            Error('deleted');
    end;

    [Test]
    procedure Mask4_DeleteStored_Result()
    var
        Row: Record "DN Mask Row";
    begin
        Lib.Seed(Database::"DN Mask Row", 1);
        Row.Get(1);
        if not Row.Delete(false) then
            Error('not deleted');
    end;

    [Test]
    procedure Mask4_DeleteStored_NotRead()
    var
        Row: Record "DN Mask Row";
    begin
        Lib.Seed(Database::"DN Mask Row", 1);
        Row.Id := 1;
        Row.Delete(false);
    end;

    [Test]
    procedure Mask4_DeleteStored_ChangedField()
    var
        Row: Record "DN Mask Row";
    begin
        Lib.Seed(Database::"DN Mask Row", 1);
        Row.Get(1);
        Row.Info := 'x';
        Row.Delete(true);
    end;

    [Test]
    procedure Mask4_DeleteStored_SetLoadFields()
    var
        Row: Record "DN Mask Row";
    begin
        Lib.Seed(Database::"DN Mask Row", 1);
        Row.SetLoadFields(Id);
        Row.Get(1);
        Row.Delete(true);
    end;

    [Test]
    procedure Mask4_DeleteStored_ClearedBlob()
    var
        Row: Record "DN Mask Blob Row";
    begin
        Lib.Seed(Database::"DN Mask Blob Row", 1);
        Row.Get(1);
        Clear(Row.Content);
        Row.Delete(true);
    end;

    // The row code of a RecordRef write empties another table of the mask 4 through a Record variable.
    [Test]
    procedure Mask4_DeleteAllOfAnEmptyTable_InRowCodeOfARecordRef()
    var
        RecRef: RecordRef;
    begin
        Lib.Seed(Database::"DN Db Row", 1);
        Mode.Set('empty mask row');
        RecRef.Open(Database::"DN Db Row");
        RecRef.DeleteAll(true);
    end;

    [Test]
    procedure Mask4_InsertNew_Result()
    var
        RecRef: RecordRef;
    begin
        Lib.Seed(Database::"DN Mask Row", 1);
        RecRef.Open(Database::"DN Mask Row");
        RecRef.Field(1).Value := 2;
        if not RecRef.Insert(false) then
            Error('not inserted');
    end;

    [Test]
    procedure Mask4_InsertDuplicate_Statement()
    var
        RecRef: RecordRef;
    begin
        Lib.Seed(Database::"DN Mask Row", 1);
        RecRef.Open(Database::"DN Mask Row");
        RecRef.Field(1).Value := 1;
        asserterror RecRef.Insert(false);
    end;

    [Test]
    procedure Mask4_InsertDuplicate_Result()
    var
        RecRef: RecordRef;
    begin
        Lib.Seed(Database::"DN Mask Row", 1);
        RecRef.Open(Database::"DN Mask Row");
        RecRef.Field(1).Value := 1;
        if RecRef.Insert(false) then
            Error('inserted');
    end;

    [Test]
    procedure Mask4_DeleteAll_NoRowMatches()
    var
        Row: Record "DN Mask Row";
    begin
        Lib.Seed(Database::"DN Mask Row", 1);
        Row.SetRange(Id, 9);
        Row.DeleteAll(true);
    end;

    [Test]
    procedure Mask4_DeleteAll_MarkedOnly()
    var
        Row: Record "DN Mask Row";
    begin
        Lib.Seed(Database::"DN Mask Row", 2);
        Row.Get(1);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Row.DeleteAll(true);
    end;

    [Test]
    procedure Mask4_RowCodeDeletesItsOwnTable()
    var
        Row: Record "DN Mask Row";
    begin
        Lib.Seed(Database::"DN Mask Row", 2);
        Mode.Set('delete other row');
        Row.Get(1);
        Row.Delete(true);
    end;
}
