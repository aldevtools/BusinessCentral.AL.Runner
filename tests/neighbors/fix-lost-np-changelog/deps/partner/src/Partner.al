// Partner app (publisher NW Partner Co) of the change log neighbor: its login subscriber adds a row to a log table whose
// key is an AutoIncrement field, as a change log a partner login turns on does, and rows to two other tables.
table 61800 "NC Log"
{
    fields
    {
        field(1; "Entry No."; Integer) { AutoIncrement = true; }
        field(2; Note; Text[30]) { }
    }
    keys { key(PK; "Entry No.") { Clustered = true; } }
}

table 61801 "NC Unique Log"
{
    fields
    {
        field(1; "Entry No."; Integer) { AutoIncrement = true; }
        field(2; Note; Text[30]) { }
    }
    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
        key(Note; Note) { Unique = true; }
    }
}

table 61802 "NC Keyed"
{
    fields { field(1; K; Code[20]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

table 61803 "NC Watched"
{
    fields { field(1; K; Code[20]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

codeunit 61804 "NC Login"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure Login()
    var
        L: Record "NC Log";
        U: Record "NC Unique Log";
        K: Record "NC Keyed";
    begin
        L.Note := 'login';
        L.Insert();
        U.Note := 'login' + Format(U.Count());
        if U.Insert() then;
        K.K := Format(K.Count());
        if K.Insert() then;
    end;
}

// Logs every insert of "NC Watched" into "NC Log", as a change log does from the database events.
codeunit 61805 "NC Logger"
{
    [EventSubscriber(ObjectType::Table, Database::"NC Watched", 'OnAfterInsertEvent', '', false, false)]
    local procedure Logged(var Rec: Record "NC Watched"; RunTrigger: Boolean)
    var
        L: Record "NC Log";
    begin
        L.Note := Rec.K;
        L.Insert(true);
    end;
}

table 61806 "NC Watched Key"
{
    fields { field(1; K; Code[20]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

// Reads the key of the log row it appended, as a change log that links its entries does.
codeunit 61807 "NC Key Logger"
{
    [EventSubscriber(ObjectType::Table, Database::"NC Watched Key", 'OnAfterInsertEvent', '', false, false)]
    local procedure Logged(var Rec: Record "NC Watched Key"; RunTrigger: Boolean)
    var
        L: Record "NC Log";
    begin
        L.Note := Rec.K;
        L.Insert(true);
        if L."Entry No." = 0 then
            Error('no key');
    end;
}
