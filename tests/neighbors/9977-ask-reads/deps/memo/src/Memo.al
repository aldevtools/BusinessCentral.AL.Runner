// The lower app of the neighbor (9977-ask-reads): its login subscriber fills a SingleInstance Dictionary cache (the reporter's
// shape, al-runner issue 9977), and its setup subscriber of Global Triggers asks it for every table.
// The setup ask of every table reads the kept Dictionary with ContainsKey, Get and Count, and a Dictionary and a List of a
// codeunit instance that is not SingleInstance with ContainsKey, Count, Get and Contains: each builtin hands its receiver
// back as the same handle and changes no item.
codeunit 72110 "NBA1 Memo"
{
    SingleInstance = true;

    var
        Cache: Dictionary of [Integer, Boolean];
        Last: Boolean;

    procedure Fill(): Boolean
    begin
        if not Cache.ContainsKey(1) then
            Cache.Add(1, true);
        exit(true);
    end;

    procedure Peek(): Boolean
    begin
        if Cache.ContainsKey(1) then
            exit(Cache.Get(1) and (Cache.Count() = 1));
    end;

    procedure PeekInto(): Boolean
    begin
        exit(Cache.Get(1, Last));
    end;

    procedure Note(TableId: Integer)
    begin
        if not Cache.ContainsKey(TableId) then
            Cache.Add(TableId, true);
    end;

    procedure Raw(): Text
    begin
        exit(Format(Cache.Count()) + ':' + Format(Last));
    end;
}

codeunit 72112 "NBA1 Fresh"
{
    var
        Noted: Dictionary of [Integer, Boolean];
        Seen: List of [Integer];

    procedure Has(TableId: Integer): Boolean
    begin
        if Seen.Count() > 0 then
            if Seen.Get(1) = TableId then
                exit(true);
        exit(Noted.ContainsKey(TableId) or Seen.Contains(TableId));
    end;
}

codeunit 72113 "NBA1 Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', true, true)]
    local procedure FillOnAfterLogin()
    var
        Memo: Codeunit "NBA1 Memo";
    begin
        Memo.Fill();
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::GlobalTriggerManagement, 'OnAfterGetDatabaseTableTriggerSetup', '', true, false)]
    local procedure ReadOnTriggerSetup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var
        Memo: Codeunit "NBA1 Memo";
        Fresh: Codeunit "NBA1 Fresh";
    begin
        if Memo.Peek() then
            OnDatabaseInsert := OnDatabaseInsert;
        if Fresh.Has(TableId) then;
    end;
}
