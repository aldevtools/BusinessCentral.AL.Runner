// The lower app of the neighbor (9977-ask-getvar): its login subscriber fills a SingleInstance Dictionary cache (the reporter's
// shape, al-runner issue 9977), and its setup subscriber of Global Triggers asks it for every table.
// The setup ask of every table reads the kept Dictionary with Get into a Boolean global of the memo that the login left
// false: the write-back of an argument that changes the global, a write.
codeunit 72130 "NBA3 Memo"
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

codeunit 72132 "NBA3 Fresh"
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

codeunit 72133 "NBA3 Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', true, true)]
    local procedure FillOnAfterLogin()
    var
        Memo: Codeunit "NBA3 Memo";
    begin
        Memo.Fill();
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::GlobalTriggerManagement, 'OnAfterGetDatabaseTableTriggerSetup', '', true, false)]
    local procedure ReadOnTriggerSetup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var
        Memo: Codeunit "NBA3 Memo";
        Fresh: Codeunit "NBA3 Fresh";
    begin
        if Memo.PeekInto() then;
    end;
}
