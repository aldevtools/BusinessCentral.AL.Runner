// Look-alikes of the posting entry point of the put-away previews (review round 7, LOW-2): an app of its own declares
// codeunit 19 "Gen. Jnl.-Post Preview" and codeunit 7323 "Whse.-Act.-Post (Yes/No)" with the same ids, names and procedure
// names as the Base Application. They are not Microsoft's objects, so the posting entry does not serve them.
codeunit 19 "Gen. Jnl.-Post Preview"
{
    procedure Preview(Subscriber: Variant; RecVar: Variant)
    begin
        PreviewStart(Subscriber, RecVar);
    end;

    [CommitBehavior(CommitBehavior::Error)]
    local procedure PreviewStart(Subscriber: Variant; RecVar: Variant)
    var
        Mode: Codeunit "GRV Mode";
        X: Record "GRV X";
        RunResult: Boolean;
    begin
        RunResult := RunPreview(Subscriber, RecVar);
        Mode.Log('run=' + Format(RunResult));
        Mode.Log('text=' + GetLastErrorText());
        Mode.Log('code=' + GetLastErrorCode());
        X.Consistent(true);
        ClearLastError();
        Error('END');
    end;

    local procedure RunPreview(Subscriber: Variant; RecVar: Variant): Boolean
    var
        Result: Boolean;
    begin
        OnRunPreview(Result, Subscriber, RecVar);
        exit(Result);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnRunPreview(var Result: Boolean; Subscriber: Variant; RecVar: Variant)
    begin
    end;
}

codeunit 7323 "Whse.-Act.-Post (Yes/No)"
{
    TableNo = "GRV A3";
    EventSubscriberInstance = Manual;

    trigger OnRun()
    var
        Steps: Codeunit "GRV Steps";
    begin
        Steps.DoSteps();
    end;

    procedure Preview(var A3: Record "GRV A3")
    var
        GenJnlPostPreview: Codeunit "Gen. Jnl.-Post Preview";
        WhseActPostYesNo: Codeunit "Whse.-Act.-Post (Yes/No)";
    begin
        BindSubscription(WhseActPostYesNo);
        GenJnlPostPreview.Preview(WhseActPostYesNo, A3);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Gen. Jnl.-Post Preview", 'OnRunPreview', '', false, false)]
    local procedure OnRunPreview(var Result: Boolean; Subscriber: Variant; RecVar: Variant)
    var
        A3: Record "GRV A3";
        WhseActPostYesNo: Codeunit "Whse.-Act.-Post (Yes/No)";
    begin
        A3.Copy(RecVar);
        Result := WhseActPostYesNo.Run(A3);
    end;
}
