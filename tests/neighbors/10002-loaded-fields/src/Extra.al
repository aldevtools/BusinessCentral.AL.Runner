// Neighbor rows the pins do not measure: each keeps main's answer.

table 50120 "OVN Init"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Qty; Integer)
        {
            InitValue = 7;
        }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

codeunit 50125 "OVN Extra Tests"
{
    Subtype = Test;

    local procedure Seed()
    var
        Init: Record "OVN Init";
        Item: Record "OVN Item";
    begin
        Init.DeleteAll();
        Init."No." := 'A';
        Init.Insert();
        Item.DeleteAll();
        Item."No." := 'A';
        Item.Tag := 'T1';
        Item.Insert();
    end;

    local procedure Loaded(var Item: Record "OVN Item"): Text
    begin
        exit(Format(Item.AreFieldsLoaded(Item."No.")) + Format(Item.AreFieldsLoaded(Item.Tag)));
    end;

    local procedure ClearedItem(var Item: Record "OVN Item")
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
    end;

    [Test]
    procedure ClearAlone()
    var
        Item: Record "OVN Item";
    begin
        ClearedItem(Item);
        Check(Loaded(Item), 'NoNo');
    end;

    [Test]
    procedure ClearThenModifyAll()
    var
        Item: Record "OVN Item";
    begin
        ClearedItem(Item);
        Item.ModifyAll(Amount, 1);
        Check(Loaded(Item), 'NoNo');
    end;

    [Test]
    procedure ClearThenDeleteAll()
    var
        Item: Record "OVN Item";
    begin
        ClearedItem(Item);
        Item.DeleteAll();
        Check(Loaded(Item), 'NoNo');
    end;

    [Test]
    procedure ClearThenDelete()
    var
        Item: Record "OVN Item";
    begin
        ClearedItem(Item);
        if Item.Delete() then;
        Check(Loaded(Item), 'NoNo');
    end;

    [Test]
    procedure ClearThenFailedRename()
    var
        Item: Record "OVN Item";
    begin
        ClearedItem(Item);
        if Item.Rename('Z') then;
        Check(Loaded(Item), 'NoNo');
    end;

    [Test]
    procedure ClearThenInitWithInitValue()
    var
        Init: Record "OVN Init";
    begin
        Seed();
        Init.Get('A');
        Clear(Init);
        Init.Init();
        Check(Format(Init.AreFieldsLoaded(Init.Qty)), 'No');
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got %1', Got);
    end;
}
