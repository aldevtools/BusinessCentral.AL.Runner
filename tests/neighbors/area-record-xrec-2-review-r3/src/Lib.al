// Shared setup and checks. Each test is a codeunit of its own, so a refusal or a Commit in one cannot reach another.
codeunit 50409 "XR2 Lib"
{
    procedure AfterInsert(var Item: Record "XR2 Item"; Mode: Integer)
    begin
        Item.DeleteAll();
        Item.Init();
        Item."No." := 'T1';
        Item.Value := 10;
        Item.Mode := Mode;
        Item.Insert(false);
    end;

    procedure AfterGet(var Item: Record "XR2 Item"; Mode: Integer)
    begin
        AfterInsert(Item, Mode);
        Clear(Item);
        Item.Get('T1');
    end;

    // The value a corpus cell pins.
    procedure Expect(Seen: Integer; Want: Integer)
    begin
        if Seen <> Want then
        Error('seen=%1', Seen);
    end;

    // What the test saw, as its failure message.
    procedure Report(Item: Record "XR2 Item")
    begin
        Error('seen=%1 after=%2', Item.Seen, Item.After);
    end;
}


codeunit 50460 "XR2 R50460"
{
    Subtype = Test;
    TestPermissions = Disabled;

}
