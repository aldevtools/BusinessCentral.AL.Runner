// Writes and setups the probe does not make under the mask 4: refused, as on main.
codeunit 50112 "DN Mask Writes"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "DN Lib";
        Mode: Codeunit "DN Mode";

    [Test]
    procedure Mask4_RecordInsertFalse()
    var
        Row: Record "DN Mask Row";
    begin
        Row.Id := 1;
        Row.Insert(false);
    end;

    [Test]
    procedure Mask4_RecordInsertTrue()
    var
        Row: Record "DN Mask Row";
    begin
        Row.Id := 1;
        Row.Insert(true);
    end;

    [Test]
    procedure Mask4_RecordRefInsertTrue()
    var
        RecRef: RecordRef;
    begin
        RecRef.Open(Database::"DN Mask Row");
        RecRef.Field(1).Value := 1;
        RecRef.Insert(true);
    end;

    [Test]
    procedure Mask4_Modify()
    var
        Row: Record "DN Mask Row";
    begin
        Lib.Seed(Database::"DN Mask Row", 1);
        Row.Get(1);
        Row.Modify(false);
    end;

    [Test]
    procedure Mask4_ModifyAll()
    var
        Row: Record "DN Mask Row";
    begin
        Lib.Seed(Database::"DN Mask Row", 1);
        Row.ModifyAll(Info, 'x');
    end;

    [Test]
    procedure Mask4_Rename()
    var
        Row: Record "DN Mask Row";
    begin
        Lib.Seed(Database::"DN Mask Row", 1);
        Row.Get(1);
        Row.Rename(2);
    end;

    [Test]
    procedure Mask4_RecordRefDelete()
    var
        RecRef: RecordRef;
    begin
        Lib.Seed(Database::"DN Mask Row", 1);
        RecRef.Open(Database::"DN Mask Row");
        RecRef.FindFirst();
        RecRef.Delete(true);
    end;

    [Test]
    procedure Mask4_Truncate()
    var
        Row: Record "DN Mask Row";
    begin
        Lib.Seed(Database::"DN Mask Row", 1);
        Row.Truncate();
    end;

    [Test]
    procedure Mask4_NoDatabaseEvent()
    var
        Row: Record "DN Mask Alone Row";
    begin
        Row.DeleteAll(true);
    end;

    [Test]
    procedure Mask4_DatabaseInsertToo()
    var
        Row: Record "DN Mask Insert Row";
    begin
        Row.DeleteAll(true);
    end;

    [Test]
    procedure Mask20()
    var
        Row: Record "DN Mask 20 Row";
    begin
        Row.DeleteAll(true);
    end;

    [Test]
    procedure Mask4_RecordRefInsertKeepsSystemId()
    var
        RecRef: RecordRef;
    begin
        RecRef.Open(Database::"DN Mask Row");
        RecRef.Field(1).Value := 1;
        RecRef.Insert(false, true);
    end;

    // A refused write runs none of its row code, so an asserterror cannot take that code's error for the write's own.
    [Test]
    procedure Mask4_RecordRefDelete_SubscriberRaises()
    begin
        RefDeleteRaising('error');
    end;

    [Test]
    procedure Mask4_RecordRefDelete_OnDeleteRaises()
    begin
        RefDeleteRaising('error in trigger');
    end;

    [Test]
    procedure Mask4_ChangeCompany_Delete()
    var
        Row: Record "DN Mask Row";
    begin
        Lib.Seed(Database::"DN Mask Row", 1);
        Row.ChangeCompany(CompanyName());
        Row.Get(1);
        Row.Delete(true);
    end;

    [Test]
    procedure Mask4_ChangeCompany_DeleteAll()
    var
        Row: Record "DN Mask Row";
    begin
        Lib.Seed(Database::"DN Mask Row", 2);
        Row.ChangeCompany(CompanyName());
        Row.DeleteAll(true);
    end;

    [Test]
    procedure Mask4_PlatformTable()
    var
        Webhook: Record "API Webhook Subscription";
    begin
        Mode.Set('platform');
        Webhook.DeleteAll(true);
    end;

    local procedure RefDeleteRaising(NewMode: Text)
    var
        RecRef: RecordRef;
    begin
        Lib.Seed(Database::"DN Mask Row", 1);
        Mode.Set(NewMode);
        RecRef.Open(Database::"DN Mask Row");
        RecRef.FindFirst();
        asserterror RecRef.Delete(true);
    end;
}
