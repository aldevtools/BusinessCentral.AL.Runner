// Look-alikes of the purchase entry points of guarded-run-consistent-preview-purchase (al-vm consistent_marks/posting_entry.rs):
// codeunit 19 "Gen. Jnl.-Post Preview", codeunit 91 "Purch.-Post (Yes/No)", codeunit 90 "Purch.-Post" and (in
// ConsistentGuardedRunPreviewArgs.al) table 38 "Purchase Header" with its procedure SendToPosting, with the ids, names and
// procedure names of the Base Application. They belong to this app, not to Microsoft's Base Application, so the purchase
// entries do not serve them. Codeunit 90 runs the deep steps of "GRV Inner Post".

// Whether the deep cells run from the look-alikes (a SingleInstance flag; Initialize clears it).
codeunit 88481 "LA Flag"
{
    SingleInstance = true;

    var
        FromLookAlike: Boolean;

    procedure Set(Value: Boolean)
    begin
        FromLookAlike := Value;
    end;

    procedure Get(): Boolean
    begin
        exit(FromLookAlike);
    end;
}

codeunit 19 "Gen. Jnl.-Post Preview"
{
    var
        PreviewHandler: Codeunit "GRV Preview Handler";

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
        BindSubscription(PreviewHandler);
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

codeunit 91 "Purch.-Post (Yes/No)"
{
    TableNo = "Purchase Header";
    EventSubscriberInstance = Manual;

    // The Post action's run (SendToPosting): finds its record, copies it and runs codeunit 90 unguarded on the copy.
    trigger OnRun()
    var
        D: Record "Purchase Header";
        Mode: Codeunit "GRV Mode";
    begin
        if not Rec.Find() then
            Error('nothing to post');
        // The step 'direct' (first step): the posting codeunits get the run's own record, not a copy of it.
        if Mode.GetSteps().StartsWith('direct,') then begin
            Code(Rec);
            exit;
        end;
        D.Copy(Rec);
        Code(D);
        Rec := D;
    end;

    local procedure Code(var D: Record "Purchase Header")
    begin
        Codeunit.Run(Codeunit::"Purch.-Post", D);
    end;

    procedure Preview(var D: Record "Purchase Header")
    var
        GenJnlPostPreview: Codeunit "Gen. Jnl.-Post Preview";
        PurchPostYesNo: Codeunit "Purch.-Post (Yes/No)";
    begin
        BindSubscription(PurchPostYesNo);
        GenJnlPostPreview.Preview(PurchPostYesNo, D);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Gen. Jnl.-Post Preview", 'OnRunPreview', '', false, false)]
    local procedure OnRunPreview(var Result: Boolean; Subscriber: Variant; RecVar: Variant)
    var
        D: Record "Purchase Header";
        PurchPost: Codeunit "Purch.-Post";
        Mode: Codeunit "GRV Mode";
        RecRef: RecordRef;
    begin
        D.Copy(RecVar);
        Result := PurchPost.Run(D);
        RecRef.GetTable(D);
        Mode.Log('arg ' + Mode.Describe(RecRef, D.FilterGroup()) + ' name=' + D.Name);
    end;
}

codeunit 90 "Purch.-Post"
{
    TableNo = "Purchase Header";

    var
        GLPost: Codeunit "GRV GL Post";
        ItemPost: Codeunit "GRV Item Post";
        InvoicePosting: Interface "GRV Invoice Posting";

    trigger OnRun()
    var
        Mode: Codeunit "GRV Mode";
        RecRef: RecordRef;
    begin
        RecRef.GetTable(Rec);
        Mode.Log('inner ' + Mode.Describe(RecRef, Rec.FilterGroup()) + ' name=' + Rec.Name);
        RunWithCheck(Rec);
    end;

    local procedure RunWithCheck(var D: Record "Purchase Header")
    var
        SeqMgt: Codeunit "GRV Seq Mgt";
        Mode: Codeunit "GRV Mode";
        YA: Record "GRV Y";
        WA: Record "GRV W";
        WB: Record "GRV W";
        WRef: RecordRef;
        Step: Text;
    begin
        InvoicePosting := Enum::"GRV Inv Posting"::Default;
        foreach Step in Mode.GetSteps().Split(',') do
            case Step of
                'seqactive':
                    SeqMgt.SetActive();
                'seqstart':
                    SeqMgt.SetPreviewMode(true);
                'seqstop':
                    SeqMgt.SetPreviewMode(false);
                'pcloc':
                    CheckAndUpdate();
                'item':
                    PostItemLine();
                'deferred':
                    PostDeferred();
                'blf':
                    PostInvoiceLines();
                'bl':
                    PostLedgerEntry();
                'evh':
                    OnAfterPostInvoiceLinesHeader(D);
                'wpre':
                    GLPost.ModifyBeforeMark();
                'ora':
                    WB := WA;
                'ost':
                    begin
                        WRef.GetTable(WA);
                        WRef.SetTable(WB);
                    end;
                'oev':
                    Evaluate(WB.Name, 'evaluated');
                'ovr':
                    WriteBack(WB.Name);
                'ofa':
                    WB.Name := 'field';
                'sopen':
                    GLPost.OpenStream();
                'swrite':
                    GLPost.WriteStream();
                'commit':
                    Commit();
                'err':
                    Error('inner failed');
                'ferr':
                    begin
                        YA.Get(1);
                        YA.FieldError(Name);
                    end;
                else
                    if Step.StartsWith('lu=') then
                        GLPost.UseEntry(CopyStr(Step, 4), true)
                    else
                        if Step.StartsWith('hu=') then
                            GLPost.UseEntry(CopyStr(Step, 4), false);
            end;
    end;

    local procedure WriteBack(var NewName: Text[30])
    begin
        NewName := 'written back';
    end;

    local procedure CheckAndUpdate()
    begin
        InsertPostedHeaders();
    end;

    local procedure InsertPostedHeaders()
    var
        PreviewHandler: Codeunit "GRV Preview Handler";
    begin
        PreviewHandler.PreventCommit();
    end;

    local procedure PostItemLine()
    begin
        ItemPost.RunWithCheck();
    end;

    local procedure PostDeferred()
    begin
        ItemPost.PostDeferredToGL();
    end;

    local procedure PostInvoiceLines()
    begin
        InvoicePosting.PostLines(GLPost, false);
    end;

    local procedure PostLedgerEntry()
    begin
        InvoicePosting.PostLedgerEntry(GLPost);
    end;
    // The step 'evh': an event that hands the run's own record to its subscribers.
    [IntegrationEvent(false, false)]
    local procedure OnAfterPostInvoiceLinesHeader(var PurchHeader: Record "Purchase Header")
    begin
    end;
}

// A reader of the record the look-alike codeunit 90 raises OnAfterPostInvoiceLinesHeader with, while a mark is held: reads it
// only when a test asked for it (SingleInstance flag; the test clears it again).
codeunit 88482 "LA Header Reader"
{
    SingleInstance = true;

    var
        ReadHeader: Boolean;

    procedure Set(Value: Boolean)
    begin
        ReadHeader := Value;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Purch.-Post", 'OnAfterPostInvoiceLinesHeader', '', false, false)]
    local procedure OnAfterPostInvoiceLinesHeader(var PurchHeader: Record "Purchase Header")
    begin
        if ReadHeader then
            if PurchHeader.Count() = 0 then
                Error('no header');
    end;
}
