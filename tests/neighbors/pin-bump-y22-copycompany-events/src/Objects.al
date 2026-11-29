// A row table to copy, a log table, the copy helper and a manual subscriber to the Company insert events.
table 50460 "NB CY Row"
{
    fields { field(1; No; Integer) { } field(2; Name; Text[30]) { } }
    keys { key(PK; No) { } }
}

table 50461 "NB CY Log"
{
    DataPerCompany = false;
    fields { field(1; No; Integer) { AutoIncrement = true; } field(2; Line; Text[250]) { } }
    keys { key(PK; No) { } }
}

codeunit 50462 "NB CY Copy Runner"
{
    var
        Source: Text;
        Destination: Text;

    procedure Setup(NewSource: Text; NewDestination: Text)
    begin
        Source := NewSource;
        Destination := NewDestination;
    end;

    trigger OnRun()
    begin
        CopyCompany(Source, Destination);
    end;
}

codeunit 50463 "NB CY Helper"
{
    procedure DropCompany(Name: Text)
    var
        Company: Record Company;
    begin
        if Company.Get(Name) then
            Company.Delete(true);
    end;

    procedure MakeSource(Name: Text)
    var
        Company: Record Company;
        Row: Record "NB CY Row";
    begin
        DropCompany(Name);
        Company.Init();
        Company.Name := CopyStr(Name, 1, MaxStrLen(Company.Name));
        Company."Evaluation Company" := true;
        Company.Insert();
        Row.ChangeCompany(Name);
        Row.No := 1;
        Row.Name := 'row 1';
        Row.Insert();
    end;

    procedure CopyIt(Source: Text; Destination: Text): Boolean
    var
        Runner: Codeunit "NB CY Copy Runner";
    begin
        Runner.Setup(Source, Destination);
        exit(Runner.Run());
    end;

    procedure DestinationRows(Destination: Text): Integer
    var
        Row: Record "NB CY Row";
    begin
        Row.ChangeCompany(Destination);
        exit(Row.Count());
    end;
}

// Bound around the copy only. Mode: what OnBeforeInsertEvent does besides logging in memory.
codeunit 50464 "NB CY Before Subs"
{
    EventSubscriberInstance = Manual;

    var
        Mode: Text;
        EventLog: Text;

    procedure SetMode(NewMode: Text)
    begin
        Mode := NewMode;
    end;

    procedure GetLog(): Text
    begin
        exit(EventLog);
    end;

    [EventSubscriber(ObjectType::Table, Database::Company, 'OnBeforeInsertEvent', '', false, false)]
    local procedure OnBeforeInsert(var Rec: Record Company; RunTrigger: Boolean)
    var
        Row: Record "NB CY Row";
        Log: Record "NB CY Log";
        Other: Record Company;
    begin
        EventLog += 'before ' + Rec.Name + ' ' + Format(RunTrigger) + ' ' + Format(IsNullGuid(Rec.Id)) + ';';
        case Mode of
            'set':
                Rec."Display Name" := 'NB set in before';
            'before error':
                Error('NB before error');
            'read rows':
                begin
                    Row.ChangeCompany(Rec.Name);
                    EventLog += 'rows ' + Format(Row.Count()) + ';';
                end;
            'read company':
                EventLog += 'company ' + Format(Other.Get(Rec.Name)) + ';';
            'write log':
                begin
                    Log.Line := 'before';
                    Log.Insert();
                end;
            'commit':
                Commit();
            'set profile':
                Rec."Business Profile Id" := 'NB profile';
            'set name':
                Rec.Name := 'NB CY Renamed';
        end;
    end;

    [EventSubscriber(ObjectType::Table, Database::Company, 'OnAfterInsertEvent', '', false, false)]
    local procedure OnAfterInsert(var Rec: Record Company; RunTrigger: Boolean)
    begin
        EventLog += 'after ' + Rec.Name + ' ' + Format(RunTrigger) + ' ' + Format(IsNullGuid(Rec.Id)) + ';';
    end;
}

// Bound around the copy only: OnAfterInsertEvent alone. Mode: what it does.
codeunit 50465 "NB CY After Subs"
{
    EventSubscriberInstance = Manual;

    var
        Mode: Text;
        EventLog: Text;

    procedure SetMode(NewMode: Text)
    begin
        Mode := NewMode;
    end;

    procedure GetLog(): Text
    begin
        exit(EventLog);
    end;

    [EventSubscriber(ObjectType::Table, Database::Company, 'OnAfterInsertEvent', '', false, false)]
    local procedure OnAfterInsert(var Rec: Record Company; RunTrigger: Boolean)
    var
        Log: Record "NB CY Log";
        Nested: Record Company;
    begin
        case Mode of
            'name only':
                EventLog += 'after ' + Rec.Name + ';';
            'run trigger':
                EventLog += 'after ' + Rec.Name + ' ' + Format(RunTrigger) + ';';
            'write log':
                begin
                    Log.Line := 'after ' + Rec.Name;
                    Log.Insert();
                end;
            'after error':
                Error('NB after error');
            'nested':
                if Rec.Name <> 'NB CY Nested' then begin
                    Nested.Init();
                    Nested.Name := 'NB CY Nested';
                    Nested.Insert();
                end else
                    EventLog += 'nested ' + Format(RunTrigger) + ';';
        end;
    end;
}

// Bound around the copy only: OnAfterInsertEvent without a RunTrigger parameter.
codeunit 50466 "NB CY After No Param"
{
    EventSubscriberInstance = Manual;

    var
        EventLog: Text;

    procedure GetLog(): Text
    begin
        exit(EventLog);
    end;

    [EventSubscriber(ObjectType::Table, Database::Company, 'OnAfterInsertEvent', '', false, false)]
    local procedure OnAfterInsert(var Rec: Record Company)
    begin
        EventLog += 'after ' + Rec.Name + ';';
    end;
}

// The steps every test uses: a fresh source, the copy with one subscriber codeunit bound, the clean-up.
codeunit 50467 "NB CY Steps"
{
    var
        Helper: Codeunit "NB CY Helper";
        SourceTok: Label 'NB CY Src', Locked = true;
        DestinationTok: Label 'NB CY Dst', Locked = true;

    procedure Prepare()
    var
        Log: Record "NB CY Log";
    begin
        Helper.DropCompany(DestinationTok);
        Helper.DropCompany('NB CY Nested');
        Helper.MakeSource(SourceTok);
        Log.DeleteAll();
        Commit();
    end;

    procedure Finish()
    begin
        Helper.DropCompany(SourceTok);
        Helper.DropCompany(DestinationTok);
        Helper.DropCompany('NB CY Nested');
        Commit();
    end;

    procedure Check(Name: Text; Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('%1: expected [%2] but was [%3]', Name, Expected, Actual);
    end;

    procedure CopyWithBefore(Mode: Text; var Result: Text): Text
    var
        Subs: Codeunit "NB CY Before Subs";
    begin
        Prepare();
        Subs.SetMode(Mode);
        BindSubscription(Subs);
        if Helper.CopyIt(SourceTok, DestinationTok) then
            Result := 'ok'
        else
            Result := GetLastErrorText();
        UnbindSubscription(Subs);
        exit(Subs.GetLog());
    end;

    procedure CopyWithAfter(Mode: Text; var Result: Text): Text
    var
        Subs: Codeunit "NB CY After Subs";
    begin
        Prepare();
        Subs.SetMode(Mode);
        BindSubscription(Subs);
        if Helper.CopyIt(SourceTok, DestinationTok) then
            Result := 'ok'
        else
            Result := GetLastErrorText();
        UnbindSubscription(Subs);
        exit(Subs.GetLog());
    end;

    procedure CopyPlain(): Boolean
    begin
        exit(Helper.CopyIt(SourceTok, DestinationTok));
    end;

    procedure DestinationRows(): Integer
    begin
        exit(Helper.DestinationRows(DestinationTok));
    end;
}
