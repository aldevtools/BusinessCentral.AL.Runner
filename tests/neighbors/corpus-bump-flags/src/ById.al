// A subscriber written with the bare id of the publisher (assumption subscriber-publisher-by-id). The cells the pinned corpus
// asserts mark nothing (SbiSubscriberByIdTests.al:23 own codeunit, :47 manual binding to an own codeunit's event, :78 own table
// with the Skip flags false, false); the same subscriber with other Skip flags, or a manual one to a table, is not asserted
// and marks.
table 52980 "NF By Id Row"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 52981 "NF By Id Pub"
{
    [IntegrationEvent(false, false)]
    procedure Raise()
    begin
    end;
}

codeunit 52982 "NF By Id Log"
{
    SingleInstance = true;

    var
        Text: Text;

    procedure Note(What: Text)
    begin
        Text += What + ';';
    end;

    procedure Get(): Text
    begin
        exit(Text);
    end;

    procedure Reset()
    begin
        Clear(Text);
    end;
}

codeunit 52983 "NF By Id Subs"
{
    [EventSubscriber(ObjectType::Codeunit, 52981, 'Raise', '', false, false)]
    local procedure OwnCodeunit()
    var
        Log: Codeunit "NF By Id Log";
    begin
        Log.Note('codeunit');
    end;

    [EventSubscriber(ObjectType::Table, 52980, 'OnAfterInsertEvent', '', false, false)]
    local procedure OwnTable(var Rec: Record "NF By Id Row")
    var
        Log: Codeunit "NF By Id Log";
    begin
        Log.Note('table');
    end;
}

codeunit 52984 "NF By Id Other Flags Subs"
{
    [EventSubscriber(ObjectType::Table, 52980, 'OnAfterModifyEvent', '', true, true)]
    local procedure OwnTableTrueTrue(var Rec: Record "NF By Id Row")
    var
        Log: Codeunit "NF By Id Log";
    begin
        Log.Note('modify true,true');
    end;
}

codeunit 52985 "NF By Id Manual Subs"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Table, 52980, 'OnAfterDeleteEvent', '', false, false)]
    local procedure OwnTableManual(var Rec: Record "NF By Id Row")
    var
        Log: Codeunit "NF By Id Log";
    begin
        Log.Note('delete manual');
    end;

    [EventSubscriber(ObjectType::Codeunit, 52981, 'Raise', '', false, false)]
    local procedure OwnCodeunitManual()
    var
        Log: Codeunit "NF By Id Log";
    begin
        Log.Note('codeunit manual');
    end;
}

codeunit 52986 "NF By Id Tests"
{
    Subtype = Test;

    [Test]
    procedure ById_OwnCodeunit_Pinned()
    var
        Pub: Codeunit "NF By Id Pub";
        Log: Codeunit "NF By Id Log";
    begin
        Log.Reset();
        Pub.Raise();
        if Log.Get() <> 'codeunit;' then
            Error('got %1', Log.Get());
    end;

    [Test]
    procedure ById_OwnTable_FlagsFalseFalse_Pinned()
    var
        Row: Record "NF By Id Row";
        Log: Codeunit "NF By Id Log";
    begin
        Log.Reset();
        Row.Id := 1;
        Row.Insert(true);
        if Log.Get() <> 'table;' then
            Error('got %1', Log.Get());
    end;

    [Test]
    procedure ById_OwnTable_FlagsTrueTrue_Assumed()
    var
        Row: Record "NF By Id Row";
        Log: Codeunit "NF By Id Log";
    begin
        Log.Reset();
        Row.Id := 2;
        Row.Insert();
        Row.Modify(true);
        if Log.Get() <> 'table;modify true,true;' then
            Error('got %1', Log.Get());
    end;

    [Test]
    procedure ById_OwnTable_ManualSubscriber_Assumed()
    var
        Row: Record "NF By Id Row";
        Manual: Codeunit "NF By Id Manual Subs";
        Log: Codeunit "NF By Id Log";
    begin
        Log.Reset();
        Row.Id := 3;
        Row.Insert();
        BindSubscription(Manual);
        Row.Delete(true);
        UnbindSubscription(Manual);
        if Log.Get() <> 'table;delete manual;' then
            Error('got %1', Log.Get());
    end;

    [Test]
    procedure ById_OwnCodeunit_ManualSubscriber_Pinned()
    var
        Pub: Codeunit "NF By Id Pub";
        Manual: Codeunit "NF By Id Manual Subs";
        Log: Codeunit "NF By Id Log";
    begin
        Log.Reset();
        BindSubscription(Manual);
        Pub.Raise();
        UnbindSubscription(Manual);
        if Log.Get() <> 'codeunit;codeunit manual;' then
            Error('got %1', Log.Get());
    end;
}
