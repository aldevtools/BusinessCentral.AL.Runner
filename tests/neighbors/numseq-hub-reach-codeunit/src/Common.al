// Shared by numseq-hub-reach and numseq-hub-reach-beside (the same file in both). The shapes are cell X3 of corpus PR 2429
// (SeqLaterCodeunitCodeunit.al) and cells S05 to S07 of corpus PR 2405 (BgSessionBoundaries.al) and what lies next to them.
table 50100 "HR Row"
{
    fields
    {
        field(1; Id; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

// No subscriber acts on this table.
table 50101 "HR Quiet Row"
{
    fields
    {
        field(1; Id; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

// A subscriber calls UserId() inside the writes of this table.
table 50102 "HR User Row"
{
    fields
    {
        field(1; Id; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

table 50103 "HR Ses Row"
{
    fields
    {
        field(1; "Key"; Code[30]) { }
    }
    keys
    {
        key(PK; "Key") { Clustered = true; }
    }
}

// The app's own subscriber runs inside the first write of a table and calls a session function there.
codeunit 50100 "HR Setup Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var
        Seen: Text;
    begin
        case TableId of
            Database::"HR Row":
                Seen := CompanyName();
            Database::"HR User Row":
                Seen := UserId();
        end;
    end;
}

codeunit 50101 "HR Probe"
{
    procedure State(Name: Text; CompanySpecific: Boolean): Text
    begin
        if NumberSequence.Exists(Name, CompanySpecific) then
            exit('exists/' + Format(NumberSequence.Current(Name, CompanySpecific), 0, 9));
        exit('missing');
    end;

    procedure State(Name: Text): Text
    begin
        exit(State(Name, true));
    end;

    procedure TakeNext(Name: Text)
    begin
        if NumberSequence.Next(Name, true) = 0 then
            Error('no number');
    end;

    procedure Fresh(Name: Text; CompanySpecific: Boolean)
    begin
        if NumberSequence.Exists(Name, CompanySpecific) then
            NumberSequence.Delete(Name, CompanySpecific);
        NumberSequence.Insert(Name, 1, 1, CompanySpecific);
    end;

    procedure Seed()
    var
        Row: Record "HR Row";
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert(false);
        Commit();
    end;

    procedure Write()
    var
        Row: Record "HR Row";
    begin
        Row.Id := 2;
        Row.Insert(false);
    end;

    procedure SeedQuiet()
    var
        Row: Record "HR Quiet Row";
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert(false);
        Commit();
    end;

    procedure WriteQuiet()
    var
        Row: Record "HR Quiet Row";
    begin
        Row.Id := 2;
        Row.Insert(false);
    end;

    procedure Check(Got: Text; Expected: Text)
    begin
        if Got <> Expected then
            Error('got %1, expected %2', Got, Expected);
    end;
}

// Runs in the session StartSession started; the record's Key names the scenario.
codeunit 50102 "HR Worker"
{
    TableNo = "HR Ses Row";

    trigger OnRun()
    var
        Name: Text;
        Taken: BigInteger;
    begin
        Name := 'HR-' + Rec."Key";
        case Rec."Key" of
            'S01':
                begin
                    Put('S01-A');
                    Taken := NumberSequence.Next(Name, true);
                end;
            'S02':
                begin
                    Commit();
                    Put('S02-A');
                    Taken := NumberSequence.Next(Name, true);
                    Taken := NumberSequence.Next(Name, true);
                end;
            'S03':
                Taken := NumberSequence.Next(Name, true);
            'S04':
                begin
                    Put('S04-A');
                    Taken := NumberSequence.Next(Name, true);
                    Commit();
                end;
            'S05':
                begin
                    Put('S05-A');
                    Taken := NumberSequence.Range(Name, 3, true);
                end;
            'S06':
                begin
                    Put('S06-A');
                    if NumberSequence.Exists(Name, true) then
                        Put('S06-B');
                end;
            'S07':
                begin
                    Put('S07-A');
                    Taken := NumberSequence.Next(Name, false);
                end;
            'S08':
                begin
                    Put('S08-A');
                    Taken := NumberSequence.Next(Name, true);
                    Commit();
                    Put('S08-B');
                    Taken := NumberSequence.Next(Name, true);
                end;
        end;
        Error('hr session fails');
    end;

    local procedure Put(RowKey: Code[30])
    var
        Row: Record "HR Ses Row";
    begin
        Row."Key" := RowKey;
        Row.Insert();
    end;
}

codeunit 50103 "HR Starter"
{
    // The rows the failed session left and the starter's next number.
    procedure StartAndRead(Scenario: Code[30]; CompanySpecific: Boolean): Text
    var
        Row: Record "HR Ses Row";
        Probe: Codeunit "HR Probe";
        SessionId: Integer;
        Tries: Integer;
    begin
        Row.DeleteAll();
        Probe.Fresh('HR-' + Scenario, CompanySpecific);
        Commit();
        Row."Key" := Scenario;
        Session.StartSession(SessionId, Codeunit::"HR Worker", CompanyName(), Row);
        while Session.IsSessionActive(SessionId) and (Tries < 300) do begin
            Sleep(100);
            Tries += 1;
        end;
        exit('rows ' + Format(Row.Count()) + ', next ' + Format(NumberSequence.Next('HR-' + Scenario, CompanySpecific), 0, 9));
    end;
}
