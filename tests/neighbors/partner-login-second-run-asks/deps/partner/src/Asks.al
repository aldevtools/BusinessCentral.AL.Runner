// What a setup subscriber does inside an ask of BC's login (invented code). Each holder has a record global, so the first
// run refuses it and the second run serves it. The login subscriber changes every holder.
table 60900 "PQ Other"
{
    fields { field(1; No; Integer) { } }
}

table 60901 "PQ Written In Ask"
{
    fields { field(1; No; Integer) { } }
}

table 60902 "PQ Written By Test"
{
    fields { field(1; No; Integer) { } }
}

codeunit 60903 "PQ Work Date"
{
    SingleInstance = true;

    var
        Value: Text;
        O: Record "PQ Other";

    procedure Add(At: Text)
    begin
        Value += At + Format(WorkDate() - Today()) + ';';
    end;

    procedure Get(): Text
    begin
        exit(Value);
    end;
}

codeunit 60904 "PQ Nested"
{
    SingleInstance = true;

    var
        Value: Text;
        O: Record "PQ Other";

    procedure Add(NewValue: Text)
    begin
        Value += NewValue + ';';
    end;

    procedure Get(): Text
    begin
        exit(Value);
    end;
}

codeunit 60905 "PQ Bound Asks"
{
    SingleInstance = true;

    var
        Value: Text;
        O: Record "PQ Other";
        Bound: Codeunit "PQ Manual";

    procedure Bind()
    begin
        if BindSubscription(Bound) then
            Add('bind');
    end;

    procedure Add(NewValue: Text)
    begin
        Value += NewValue + ';';
    end;

    procedure Get(): Text
    begin
        exit(Value);
    end;
}

codeunit 60906 "PQ Manual"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var
        Asks: Codeunit "PQ Bound Asks";
    begin
        if TableId in [9008, Database::"PQ Written By Test"] then
            Asks.Add(Format(TableId, 0, 9));
    end;
}

codeunit 60907 "PQ Asks"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var
        Day: Codeunit "PQ Work Date";
        Nested: Codeunit "PQ Nested";
        Asks: Codeunit "PQ Bound Asks";
        R: Record "PQ Written In Ask";
    begin
        if TableId = Database::"PQ Written In Ask" then
            Nested.Add('nested');
        if TableId <> 2000000073 then
            exit;
        Day.Add('ask');
        WorkDate(Today() + 100);
        R.No := 1;
        if R.Insert() then
            Nested.Add('insert');
        Asks.Bind();
    end;
}

codeunit 60908 "PQ Login"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure Login()
    var
        Day: Codeunit "PQ Work Date";
        Nested: Codeunit "PQ Nested";
        Asks: Codeunit "PQ Bound Asks";
    begin
        Day.Add('login');
        Nested.Add('login');
        Asks.Add('login');
    end;
}
