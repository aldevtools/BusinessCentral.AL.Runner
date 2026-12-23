// The shapes the probe measures.
codeunit 50110 "DN Served"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "DN Lib";
        Mode: Codeunit "DN Mode";

    [Test]
    procedure Mask4_TemporaryRecord()
    var
        TempRow: Record "DN Mask Row" temporary;
    begin
        Mode.Set('');
        TempRow.Id := 1;
        TempRow.Insert(true);
        TempRow.Modify(true);
        TempRow.Rename(2);
        TempRow.Delete(true);
        Lib.Expect('T2,', Mode.Take());
    end;

    [Test]
    procedure Mask4_DeleteTrue()
    var
        Row: Record "DN Mask Row";
    begin
        Lib.Seed(Database::"DN Mask Row", 3);
        Row.Get(1);
        Row.Delete(true);
        Lib.Expect('T1,d1,', Mode.Take());
    end;

    [Test]
    procedure Mask4_DeleteFalse()
    var
        Row: Record "DN Mask Row";
    begin
        Lib.Seed(Database::"DN Mask Row", 3);
        Row.Get(1);
        Row.Delete(false);
        Lib.Expect('d1,', Mode.Take());
    end;

    [Test]
    procedure Mask4_DeleteAllTrue_Ascending()
    var
        Row: Record "DN Mask Row";
    begin
        Lib.Seed(Database::"DN Mask Row", 3);
        Row.DeleteAll(true);
        Lib.Expect('T1,d1,T2,d2,T3,d3,', Mode.Take());
    end;

    [Test]
    procedure Mask4_DeleteAllTrue_Descending()
    var
        Row: Record "DN Mask Row";
    begin
        Lib.Seed(Database::"DN Mask Row", 3);
        Row.Ascending(false);
        Row.DeleteAll(true);
        Lib.Expect('T3,d3,T2,d2,T1,d1,', Mode.Take());
    end;

    [Test]
    procedure Mask4_RecordRefDeleteAllTrue_Descending()
    var
        RecRef: RecordRef;
    begin
        Lib.Seed(Database::"DN Mask Row", 3);
        RecRef.Open(Database::"DN Mask Row");
        RecRef.Ascending(false);
        RecRef.DeleteAll(true);
        Lib.Expect('T3,d3,T2,d2,T1,d1,', Mode.Take());
    end;

    [Test]
    procedure DatabaseDelete_NoRead()
    begin
        Lib.Expect('d3,d2,d1,', Lib.DeleteDescending(''));
    end;

    [Test]
    procedure DatabaseDelete_ReadsWebhookIsEmpty()
    begin
        Lib.Expect('d3,d2,d1,', Lib.DeleteDescending('webhook'));
    end;
}
