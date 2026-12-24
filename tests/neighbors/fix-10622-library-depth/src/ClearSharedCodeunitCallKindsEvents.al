// The subscriber objects of "CNP Call More Test" (84859): platform events on the path to the holder. A subscriber acts only
// when the test armed its name in "CNP Call Switch", once.

codeunit 84864 "CNP Call Sub Runs Local"
{
    [EventSubscriber(ObjectType::Table, Database::"CNP Call Trigger", 'OnAfterInsertEvent', '', false, false)]
    local procedure OnAfterInsert(var Rec: Record "CNP Call Trigger"; RunTrigger: Boolean)
    var
        Row: Record "CKK Row" temporary;
        Holder: Codeunit "CNC Holder Real";
        Spy: Codeunit "CNP Call Spy";
        Switch: Codeunit "CNP Call Switch";
    begin
        if not Switch.At('SubRunsHolderLocal') then
            exit;
        Row."No." := 1;
        Row.Insert();
        Clear(Holder);
        Holder.SetMode(Spy.Mode(), false);
        Commit();
        Spy.Put('result', Format(Holder.Run(Row), 0, 9));
        Spy.Put('owner', Holder.OwnerState());
        Spy.Put('end', Holder.EndState());
        Spy.Put('after', Holder.State());
        if Spy.After() then begin
            Holder.RunReg();
            Spy.Put('second', Holder.State());
        end;
        Clear(Holder);
        Spy.Put('cleared', Holder.State());
    end;
}

codeunit 84865 "CNP Call Sub Runs Public"
{
    [EventSubscriber(ObjectType::Table, Database::"CNP Call Trigger", 'OnAfterInsertEvent', '', false, false)]
    procedure OnAfterInsert(var Rec: Record "CNP Call Trigger"; RunTrigger: Boolean)
    var
        Row: Record "CKK Row" temporary;
        Holder: Codeunit "CNC Holder Real";
        Spy: Codeunit "CNP Call Spy";
        Switch: Codeunit "CNP Call Switch";
    begin
        if not Switch.At('SubRunsHolderPublic') then
            exit;
        Row."No." := 1;
        Row.Insert();
        Clear(Holder);
        Holder.SetMode(Spy.Mode(), false);
        Commit();
        Spy.Put('result', Format(Holder.Run(Row), 0, 9));
        Spy.Put('owner', Holder.OwnerState());
        Spy.Put('end', Holder.EndState());
        Spy.Put('after', Holder.State());
        if Spy.After() then begin
            Holder.RunReg();
            Spy.Put('second', Holder.State());
        end;
        Clear(Holder);
        Spy.Put('cleared', Holder.State());
    end;
}

codeunit 84866 "CNP Call Sub Public"
{
    [EventSubscriber(ObjectType::Table, Database::"CNP Call Trigger", 'OnAfterInsertEvent', '', false, false)]
    procedure OnAfterInsert(var Rec: Record "CNP Call Trigger"; RunTrigger: Boolean)
    var
        Library: Codeunit "CNP Call Library";
        Switch: Codeunit "CNP Call Switch";
    begin
        if not Switch.At('SubPublicCalls') then
            exit;
        Library.PostPick();
    end;
}

codeunit 84867 "CNP Call Sub Chain"
{
    [EventSubscriber(ObjectType::Table, Database::"CNP Call Trigger", 'OnAfterInsertEvent', '', false, false)]
    local procedure OnAfterInsert(var Rec: Record "CNP Call Trigger"; RunTrigger: Boolean)
    var
        Inserted: Record "CNP Call Trigger";
        Switch: Codeunit "CNP Call Switch";
    begin
        if not Switch.At('SubChain') then
            exit;
        Switch.Arm('SubChainSecond');
        Inserted."No." := 3;
        Inserted.Insert();
    end;
}

codeunit 84868 "CNP Call Sub Chain End"
{
    [EventSubscriber(ObjectType::Table, Database::"CNP Call Trigger", 'OnAfterInsertEvent', '', false, false)]
    local procedure OnAfterInsert(var Rec: Record "CNP Call Trigger"; RunTrigger: Boolean)
    var
        Library: Codeunit "CNP Call Library";
        Switch: Codeunit "CNP Call Switch";
    begin
        if not Switch.At('SubChainSecond') then
            exit;
        Library.PostPick();
    end;
}

codeunit 84869 "CNP Call Sub Page Runs"
{
    [EventSubscriber(ObjectType::Page, Page::"CNP Call Page", 'OnOpenPageEvent', '', false, false)]
    local procedure OnOpen(var Rec: Record "CNP Call Journal")
    var
        Row: Record "CKK Row" temporary;
        Holder: Codeunit "CNC Holder Real";
        Spy: Codeunit "CNP Call Spy";
        Switch: Codeunit "CNP Call Switch";
    begin
        if not Switch.At('PageSubRunsHolder') then
            exit;
        Row."No." := 1;
        Row.Insert();
        Clear(Holder);
        Holder.SetMode(Spy.Mode(), false);
        Commit();
        Spy.Put('result', Format(Holder.Run(Row), 0, 9));
        Spy.Put('owner', Holder.OwnerState());
        Spy.Put('end', Holder.EndState());
        Spy.Put('after', Holder.State());
        if Spy.After() then begin
            Holder.RunReg();
            Spy.Put('second', Holder.State());
        end;
        Clear(Holder);
        Spy.Put('cleared', Holder.State());
    end;
}

codeunit 84870 "CNP Call Insert Library"
{
    procedure Post()
    var
        Row: Record "CNP Call Trigger";
    begin
        Row."No." := 2;
        Row.Insert();
    end;
}
