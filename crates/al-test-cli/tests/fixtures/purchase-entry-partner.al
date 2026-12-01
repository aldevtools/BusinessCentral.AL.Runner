// The partner app of the stand-in tests of guarded-run-consistent-preview-purchase (al-vm consistent_marks/preview_args.rs,
// posting_entry.rs; run by al-test-cli tests/suite/purchase_entries.rs). The dependency purchase-entry-standin.al runs with
// the Base Application's app id and publisher Microsoft, so codeunits 19, 90, 91 and table 38 there are the purchase entry
// points and its code is Microsoft's code. This app holds the tests and a subscriber to OnAfterPostInvoiceLines of the
// stand-in codeunit 90.
//   - Served: the deep cells of corpus PR 1709 run from the stand-in entries (Doc_*_DeepHolders,
//     Post_InvoiceCard_DeepHoldersCommitsThenFieldError), and with a partner subscriber that runs no record method.
//   - Refused, as on main: a partner subscriber that reads a record while a mark is held, Modify on the marking global
//     after its Consistent, a lift by another variable, the Post shape with one or three Commits.
// The values each test expects are those of the deep cells; the refused shapes are not measured.

// The tests that bind the subscriber and are refused run in a codeunit of their own: a refused test is not run to its
// UnbindSubscription, and a session whose subscriber stays bound would fail the next BindSubscription (al-test-cli
// tests/suite/purchase_entries.rs runs each codeunit in a session of its own).
// CopyLinks (the step 'lu=...+cl') reads this table, which the program holds only when the app under test declares it (not the Base Application stand-in).
table 2000000068 "Record Link"
{
    fields
    {
        field(1; "Link ID"; Integer) { }
        field(2; "Record ID"; RecordID) { }
        field(3; URL1; Text[250]) { }
        field(7; Type; Option) { OptionMembers = Link,Note; }
        field(8; Description; Text[250]) { }
        field(9; Note; Blob) { }
        field(10; "User ID"; Code[132]) { }
        field(11; Created; DateTime) { }
        field(12; Company; Text[30]) { }
        field(13; Notify; Boolean) { }
        field(14; "To User ID"; Code[132]) { }
    }

    keys
    {
        key(PK; "Link ID") { }
    }
}

// The partner subscriber: with ReadRecord it reads GRV Y row 1 through a local, else it only counts.
codeunit 88490 "Partner Post Subscriber"
{
    EventSubscriberInstance = Manual;

    var
        ReadRecord: Boolean;
        ReadHeader: Boolean;
        ReadFields: Boolean;
        Calls: Integer;

    procedure SetReadRecord(NewReadRecord: Boolean)
    begin
        ReadRecord := NewReadRecord;
    end;

    // With ReadHeader it reads the run's own record, which the event hands it, through a measured read (Count).
    procedure SetReadHeader(NewReadHeader: Boolean)
    begin
        ReadHeader := NewReadHeader;
    end;

    // With ReadFields it reads a field of the run's own record and takes a RecordRef of it: reads, no use.
    procedure SetReadFields(NewReadFields: Boolean)
    begin
        ReadFields := NewReadFields;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Purch.-Post", 'OnAfterPostInvoiceLines', '', false, false)]
    local procedure OnAfterPostInvoiceLines()
    var
        Y: Record "GRV Y";
    begin
        Calls += 1;
        if ReadRecord then
            Y.Get(1);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Purch.-Post", 'OnAfterPostInvoiceLinesHeader', '', false, false)]
    local procedure OnAfterPostInvoiceLinesHeader(var PurchHeader: Record "Purchase Header")
    var
        RecRef: RecordRef;
        ReadName: Text;
    begin
        Calls += 1;
        if ReadFields then begin
            ReadName := PurchHeader.Name;
            RecRef.GetTable(PurchHeader);
            if RecRef.IsTemporary() or (ReadName = 'no header') then
                Error('no header');
        end;
        if ReadHeader then
            if PurchHeader.Count() = 0 then
                Error('no header');
    end;
}

codeunit 88491 "Partner Purchase Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Mode: Codeunit "GRV Mode";
        Subscriber: Codeunit "Partner Post Subscriber";

    [Test]
    procedure Standin_Doc_Order_DeepHolders()
    var
        Observer: Codeunit "Probe Observer";
    begin
        DeepCell(Observer, 'Order', 'seqactive,seqstart,pcloc,item,deferred,blf,bl,err');
        ExpectDeepPreview(Observer, 'Order', 1, 'o1');
    end;

    [Test]
    procedure Standin_Doc_Invoice_DeepHolders()
    var
        Observer: Codeunit "Probe Observer";
    begin
        DeepCell(Observer, 'Invoice', 'seqactive,seqstart,pcloc,item,deferred,blf,bl,err');
        ExpectDeepPreview(Observer, 'Invoice', 2, 'i1');
    end;

    [Test]
    procedure Standin_Post_DeepHoldersTwoCommitsThenFieldError()
    var
        Observer: Codeunit "Probe Observer";
    begin
        DeepCell(Observer, 'PostDeepInvoice', 'seqstop,commit,commit,deferred,blf,ferr');
        ExpectDeepPost(Observer);
    end;

    [Test]
    procedure Standin_Doc_Invoice_PartnerSubscriberNoRecord()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Subscriber.SetReadRecord(false);
        BindSubscription(Subscriber);
        DeepCell(Observer, 'Invoice', 'seqactive,seqstart,pcloc,item,deferred,blf,evt,bl,err');
        UnbindSubscription(Subscriber);
        ExpectDeepPreview(Observer, 'Invoice', 2, 'i1');
    end;

    // The variable that sets a mark of another table than the lifted one (GRV Y, marked while GRV X's mark is held) runs
    // Modify, Insert or Get before its own mark: refused, as on main; its Init() alone is the deep cell above.
    [Test]
    procedure Standin_Doc_Invoice_OtherSetterModifyBeforeMark()
    var
        Observer: Codeunit "Probe Observer";
    begin
        DeepCell(Observer, 'Invoice', 'seqactive,seqstart,ymod,pcloc,item,deferred,blf,bl,err');
        ExpectDeepPreview(Observer, 'Invoice', 2, 'i1');
    end;

    [Test]
    procedure Standin_Doc_Invoice_OtherSetterInsertBeforeMark()
    var
        Observer: Codeunit "Probe Observer";
    begin
        DeepCell(Observer, 'Invoice', 'seqactive,seqstart,yins,pcloc,item,deferred,blf,bl,err');
        ExpectDeepPreview(Observer, 'Invoice', 2, 'i1');
    end;

    [Test]
    procedure Standin_Doc_Invoice_OtherSetterGetBeforeMark()
    var
        Observer: Codeunit "Probe Observer";
    begin
        DeepCell(Observer, 'Invoice', 'seqactive,seqstart,yget,pcloc,item,deferred,blf,bl,err');
        ExpectDeepPreview(Observer, 'Invoice', 2, 'i1');
    end;

    // Only the second PreventCommit instance's local, which marks GRV Y again, runs Modify before its own mark: refused.
    [Test]
    procedure Standin_Doc_Invoice_AgainSetterModifyBeforeMark()
    var
        Observer: Codeunit "Probe Observer";
    begin
        DeepCell(Observer, 'Invoice', 'seqactive,seqstart,y2mod,pcloc,item,deferred,blf,bl,err');
        ExpectDeepPreview(Observer, 'Invoice', 2, 'i1');
    end;

    // Only the second PreventCommit instance's local, which marks GRV Y again, runs Insert before its own mark: refused.
    [Test]
    procedure Standin_Doc_Invoice_AgainSetterInsertBeforeMark()
    var
        Observer: Codeunit "Probe Observer";
    begin
        DeepCell(Observer, 'Invoice', 'seqactive,seqstart,y2ins,pcloc,item,deferred,blf,bl,err');
        ExpectDeepPreview(Observer, 'Invoice', 2, 'i1');
    end;

    // Only the second PreventCommit instance's local, which marks GRV Y again, runs Get before its own mark: refused.
    [Test]
    procedure Standin_Doc_Invoice_AgainSetterGetBeforeMark()
    var
        Observer: Codeunit "Probe Observer";
    begin
        DeepCell(Observer, 'Invoice', 'seqactive,seqstart,y2get,pcloc,item,deferred,blf,bl,err');
        ExpectDeepPreview(Observer, 'Invoice', 2, 'i1');
    end;

    // A third local releases GRV Y's mark before the second instance's local marks it again: refused.
    [Test]
    procedure Standin_Doc_Invoice_YReleasedByAnother()
    var
        Observer: Codeunit "Probe Observer";
    begin
        DeepCell(Observer, 'Invoice', 'seqactive,seqstart,y2rel,pcloc,item,deferred,blf,bl,err');
        ExpectDeepPreview(Observer, 'Invoice', 2, 'i1');
    end;

    // The local that marked GRV Y again releases it (Consistent(true) after its Consistent(false)), or a third local does: a
    // release of a mark of the run by a variable that did not set it, refused.
    [Test]
    procedure Standin_Doc_Invoice_YMarkedAgainThenLiftedByMarker()
    var
        Observer: Codeunit "Probe Observer";
    begin
        DeepCell(Observer, 'Invoice', 'seqactive,seqstart,yagainlift,pcloc,item,deferred,blf,bl,err');
        ExpectDeepPreview(Observer, 'Invoice', 2, 'i1');
    end;

    [Test]
    procedure Standin_Doc_Invoice_YMarkedAgainThenLiftedByThird()
    var
        Observer: Codeunit "Probe Observer";
    begin
        DeepCell(Observer, 'Invoice', 'seqactive,seqstart,yagainthird,pcloc,item,deferred,blf,bl,err');
        ExpectDeepPreview(Observer, 'Invoice', 2, 'i1');
    end;

    // A partner subscriber reads a field of the run's own record and takes a RecordRef of it while a mark is held: a read is no
    // use, so the run is served, flagged.
    [Test]
    procedure Standin_Doc_Invoice_PartnerSubscriberReadsFields()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Subscriber.SetReadFields(true);
        BindSubscription(Subscriber);
        DeepCell(Observer, 'Invoice', 'seqactive,seqstart,pcloc,item,deferred,blf,evh,bl,err');
        UnbindSubscription(Subscriber);
        Subscriber.SetReadFields(false);
        ExpectDeepPreview(Observer, 'Invoice', 2, 'i1');
    end;

    [Test]
    procedure Standin_Post_PartnerSubscriberReadsFields()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Subscriber.SetReadFields(true);
        BindSubscription(Subscriber);
        DeepCell(Observer, 'PostDeepInvoice', 'direct,seqstop,commit,commit,deferred,blf,evh,ferr');
        UnbindSubscription(Subscriber);
        Subscriber.SetReadFields(false);
        ExpectDeepPost(Observer);
    end;

    // The two exact sets of record methods and buffer writes of the marking variable that the Microsoft tests measure (the preview
    // set has IsTemporary, the Post set has not): served, flagged.
    [Test]
    procedure Standin_Doc_Invoice_LedgerUsesPreviewSet()
    var
        Observer: Codeunit "Probe Observer";
    begin
        DeepCell(Observer, 'Invoice', 'seqactive,seqstart,pcloc,item,lu=id+name+ins1+tmp+rid+tf1+cl+ra,err');
        ExpectDeepPreview(Observer, 'Invoice', 2, 'i1');
    end;

    [Test]
    procedure Standin_Post_LedgerUsesPostSet()
    var
        Observer: Codeunit "Probe Observer";
    begin
        DeepCell(Observer, 'PostDeepInvoice', 'seqstop,commit,commit,lu=id+name+ins1+rid+tf1+cl+ra,hu=,ferr');
        ExpectDeepPost(Observer);
    end;

    [Test]
    procedure Standin_Doc_Invoice_ModifyAfterConsistent()
    var
        Observer: Codeunit "Probe Observer";
    begin
        DeepCell(Observer, 'Invoice', 'seqactive,seqstart,pcloc,item,deferred,blf,wmod,bl,err');
        ExpectDeepPreview(Observer, 'Invoice', 2, 'i1');
    end;

    [Test]
    procedure Standin_Post_ModifyAfterConsistent()
    var
        Observer: Codeunit "Probe Observer";
    begin
        DeepCell(Observer, 'PostDeepInvoice', 'seqstop,commit,commit,deferred,blf,wmod,ferr');
        ExpectDeepPost(Observer);
    end;

    [Test]
    procedure Standin_Doc_Invoice_LiftByOtherVariable()
    var
        Observer: Codeunit "Probe Observer";
    begin
        DeepCell(Observer, 'Invoice', 'seqactive,seqstart,pcloc,item,deferred,blf,wlift,err');
        ExpectDeepPreview(Observer, 'Invoice', 2, 'i1');
    end;

    [Test]
    procedure Standin_Post_DeepHoldersOneCommitThenFieldError()
    var
        Observer: Codeunit "Probe Observer";
    begin
        DeepCell(Observer, 'PostDeepInvoice', 'seqstop,commit,deferred,blf,ferr');
        ExpectDeepPost(Observer);
    end;

    [Test]
    procedure Standin_Post_DeepHoldersThreeCommitsThenFieldError()
    var
        Observer: Codeunit "Probe Observer";
    begin
        DeepCell(Observer, 'PostDeepInvoice', 'seqstop,commit,commit,commit,deferred,blf,ferr');
        ExpectDeepPost(Observer);
    end;

    // The order of the Commits against the marks: the deep Post cell has both before any mark; these two have a holder that marked,
    // inserted and lifted before a Commit, so the Commit persists its rows.
    [Test]
    procedure Standin_Post_DeferredBeforeTwoCommits()
    var
        Observer: Codeunit "Probe Observer";
    begin
        DeepCell(Observer, 'PostDeepInvoice', 'seqstop,deferred,commit,commit,blf,ferr');
        ExpectDeepPost(Observer);
    end;

    [Test]
    procedure Standin_Post_DeferredBetweenTwoCommits()
    var
        Observer: Codeunit "Probe Observer";
    begin
        DeepCell(Observer, 'PostDeepInvoice', 'seqstop,commit,deferred,commit,blf,ferr');
        ExpectDeepPost(Observer);
    end;

    // A stream made on the Blob of the marking record before the run's first mark, written while a mark is held.
    [Test]
    procedure Standin_Doc_Invoice_StreamWriteWhileMarked()
    var
        Observer: Codeunit "Probe Observer";
    begin
        DeepCell(Observer, 'Invoice', 'seqactive,seqstart,pcloc,item,sopen,deferred,blf,swrite,bl,err');
        ExpectDeepPreview(Observer, 'Invoice', 2, 'i1');
    end;

    [Test]
    procedure Standin_Post_StreamWriteWhileMarked()
    var
        Observer: Codeunit "Probe Observer";
    begin
        DeepCell(Observer, 'PostDeepInvoice', 'seqstop,commit,commit,sopen,deferred,blf,swrite,ferr');
        ExpectDeepPost(Observer);
    end;

    // One use more or less than an exact set, or another argument count: refused (the marker uses are an exact set).
    [Test]
    procedure Standin_Doc_Invoice_LedgerUsesPreviewSetAndModify()
    var
        Observer: Codeunit "Probe Observer";
    begin
        DeepCell(Observer, 'Invoice', 'seqactive,seqstart,pcloc,item,lu=id+name+ins1+tmp+rid+tf1+cl+mod+ra,err');
        ExpectDeepPreview(Observer, 'Invoice', 2, 'i1');
    end;

    [Test]
    procedure Standin_Doc_Invoice_LedgerUsesPostSetInPreview()
    var
        Observer: Codeunit "Probe Observer";
    begin
        DeepCell(Observer, 'Invoice', 'seqactive,seqstart,pcloc,item,lu=id+name+ins1+rid+tf1+cl+ra,err');
        ExpectDeepPreview(Observer, 'Invoice', 2, 'i1');
    end;

    [Test]
    procedure Standin_Doc_Invoice_LedgerUsesInsertFalse()
    var
        Observer: Codeunit "Probe Observer";
    begin
        DeepCell(Observer, 'Invoice', 'seqactive,seqstart,pcloc,item,lu=id+name+ins0+tmp+rid+tf1+cl+ra,err');
        ExpectDeepPreview(Observer, 'Invoice', 2, 'i1');
    end;

    [Test]
    procedure Standin_Doc_Invoice_LedgerUsesInsertNoArgument()
    var
        Observer: Codeunit "Probe Observer";
    begin
        DeepCell(Observer, 'Invoice', 'seqactive,seqstart,pcloc,item,lu=id+name+ins+tmp+rid+tf1+cl+ra,err');
        ExpectDeepPreview(Observer, 'Invoice', 2, 'i1');
    end;

    [Test]
    procedure Standin_Doc_Invoice_LedgerUsesInsertTwoArguments()
    var
        Observer: Codeunit "Probe Observer";
    begin
        DeepCell(Observer, 'Invoice', 'seqactive,seqstart,pcloc,item,lu=id+name+ins2+tmp+rid+tf1+cl+ra,err');
        ExpectDeepPreview(Observer, 'Invoice', 2, 'i1');
    end;

    [Test]
    procedure Standin_Doc_Invoice_LedgerUsesTestFieldValue()
    var
        Observer: Codeunit "Probe Observer";
    begin
        DeepCell(Observer, 'Invoice', 'seqactive,seqstart,pcloc,item,lu=id+name+ins1+tmp+rid+tf2+cl+ra,err');
        ExpectDeepPreview(Observer, 'Invoice', 2, 'i1');
    end;

    [Test]
    procedure Standin_Post_LedgerUsesPostSetAndModify()
    var
        Observer: Codeunit "Probe Observer";
    begin
        DeepCell(Observer, 'PostDeepInvoice', 'seqstop,commit,commit,lu=id+name+ins1+rid+tf1+cl+mod+ra,hu=,ferr');
        ExpectDeepPost(Observer);
    end;

    [Test]
    procedure Standin_Post_LedgerUsesPreviewSetInPost()
    var
        Observer: Codeunit "Probe Observer";
    begin
        DeepCell(Observer, 'PostDeepInvoice', 'seqstop,commit,commit,lu=id+name+ins1+tmp+rid+tf1+cl+ra,hu=,ferr');
        ExpectDeepPost(Observer);
    end;

    [Test]
    procedure Standin_Post_LedgerUsesInsertFalse()
    var
        Observer: Codeunit "Probe Observer";
    begin
        DeepCell(Observer, 'PostDeepInvoice', 'seqstop,commit,commit,lu=id+name+ins0+rid+tf1+cl+ra,hu=,ferr');
        ExpectDeepPost(Observer);
    end;

    [Test]
    procedure Standin_Post_LedgerUsesInsertTwoArguments()
    var
        Observer: Codeunit "Probe Observer";
    begin
        DeepCell(Observer, 'PostDeepInvoice', 'seqstop,commit,commit,lu=id+name+ins2+rid+tf1+cl+ra,hu=,ferr');
        ExpectDeepPost(Observer);
    end;

    [Test]
    procedure Standin_Post_LedgerUsesTestFieldValue()
    var
        Observer: Codeunit "Probe Observer";
    begin
        DeepCell(Observer, 'PostDeepInvoice', 'seqstop,commit,commit,lu=id+name+ins1+rid+tf2+cl+ra,hu=,ferr');
        ExpectDeepPost(Observer);
    end;

    // Variables that never mark, after the run's first mark: a field assignment is a use the text names (served, flagged);
    // a record assignment, SetTable, Evaluate, a var argument's write-back are write kinds it does not
    // name (refused). A later setter's Modify before its own first mark, while an earlier setter's mark is held, is a use of
    // a variable that marks: no cell measures it (refused).
    [Test]
    procedure Standin_Doc_Invoice_OtherFieldAssign()
    var
        Observer: Codeunit "Probe Observer";
    begin
        DeepCell(Observer, 'Invoice', 'seqactive,seqstart,pcloc,item,deferred,blf,ofa,bl,err');
        ExpectDeepPreview(Observer, 'Invoice', 2, 'i1');
    end;

    [Test]
    procedure Standin_Post_OtherFieldAssign()
    var
        Observer: Codeunit "Probe Observer";
    begin
        DeepCell(Observer, 'PostDeepInvoice', 'seqstop,commit,commit,deferred,blf,ofa,ferr');
        ExpectDeepPost(Observer);
    end;

    [Test]
    procedure Standin_Doc_Invoice_OtherRecordAssign()
    var
        Observer: Codeunit "Probe Observer";
    begin
        DeepCell(Observer, 'Invoice', 'seqactive,seqstart,pcloc,item,deferred,blf,ora,bl,err');
        ExpectDeepPreview(Observer, 'Invoice', 2, 'i1');
    end;

    [Test]
    procedure Standin_Post_OtherRecordAssign()
    var
        Observer: Codeunit "Probe Observer";
    begin
        DeepCell(Observer, 'PostDeepInvoice', 'seqstop,commit,commit,deferred,blf,ora,ferr');
        ExpectDeepPost(Observer);
    end;

    [Test]
    procedure Standin_Doc_Invoice_OtherSetTable()
    var
        Observer: Codeunit "Probe Observer";
    begin
        DeepCell(Observer, 'Invoice', 'seqactive,seqstart,pcloc,item,deferred,blf,ost,bl,err');
        ExpectDeepPreview(Observer, 'Invoice', 2, 'i1');
    end;

    [Test]
    procedure Standin_Post_OtherSetTable()
    var
        Observer: Codeunit "Probe Observer";
    begin
        DeepCell(Observer, 'PostDeepInvoice', 'seqstop,commit,commit,deferred,blf,ost,ferr');
        ExpectDeepPost(Observer);
    end;

    [Test]
    procedure Standin_Doc_Invoice_OtherEvaluate()
    var
        Observer: Codeunit "Probe Observer";
    begin
        DeepCell(Observer, 'Invoice', 'seqactive,seqstart,pcloc,item,deferred,blf,oev,bl,err');
        ExpectDeepPreview(Observer, 'Invoice', 2, 'i1');
    end;

    [Test]
    procedure Standin_Doc_Invoice_OtherWriteBack()
    var
        Observer: Codeunit "Probe Observer";
    begin
        DeepCell(Observer, 'Invoice', 'seqactive,seqstart,pcloc,item,deferred,blf,ovr,bl,err');
        ExpectDeepPreview(Observer, 'Invoice', 2, 'i1');
    end;

    // The run's own record argument gets Evaluate, a record assignment or a var argument's write-back after the run's first
    // mark: write kinds the text does not name, refused as on any other variable that never marks. The Post shapes hand the
    // guarded run's own record to codeunit 90 (step 'direct'), the one form in which the record is the run's argument.
    [Test]
    procedure Standin_Doc_Invoice_ArgumentEvaluate()
    var
        Observer: Codeunit "Probe Observer";
    begin
        DeepCell(Observer, 'Invoice', 'seqactive,seqstart,pcloc,item,deferred,blf,aev,bl,err');
        ExpectDeepPreview(Observer, 'Invoice', 2, 'i1');
    end;

    [Test]
    procedure Standin_Post_ArgumentEvaluate()
    var
        Observer: Codeunit "Probe Observer";
    begin
        DeepCell(Observer, 'PostDeepInvoice', 'direct,seqstop,commit,commit,deferred,blf,aev,ferr');
        ExpectDeepPost(Observer);
    end;

    [Test]
    procedure Standin_Post_ArgumentRecordAssign()
    var
        Observer: Codeunit "Probe Observer";
    begin
        DeepCell(Observer, 'PostDeepInvoice', 'direct,seqstop,commit,commit,deferred,blf,ara,ferr');
        ExpectDeepPost(Observer);
    end;

    [Test]
    procedure Standin_Post_ArgumentWriteBack()
    var
        Observer: Codeunit "Probe Observer";
    begin
        DeepCell(Observer, 'PostDeepInvoice', 'direct,seqstop,commit,commit,deferred,blf,avr,ferr');
        ExpectDeepPost(Observer);
    end;

    [Test]
    procedure Standin_Doc_Invoice_ArgumentRecordAssign()
    var
        Observer: Codeunit "Probe Observer";
    begin
        DeepCell(Observer, 'Invoice', 'seqactive,seqstart,pcloc,item,deferred,blf,ara,bl,err');
        ExpectDeepPreview(Observer, 'Invoice', 2, 'i1');
    end;

    [Test]
    procedure Standin_Doc_Invoice_ArgumentWriteBack()
    var
        Observer: Codeunit "Probe Observer";
    begin
        DeepCell(Observer, 'Invoice', 'seqactive,seqstart,pcloc,item,deferred,blf,avr,bl,err');
        ExpectDeepPreview(Observer, 'Invoice', 2, 'i1');
    end;

    [Test]
    procedure Standin_Doc_Invoice_SetterModifyBeforeMark()
    var
        Observer: Codeunit "Probe Observer";
    begin
        DeepCell(Observer, 'Invoice', 'seqactive,seqstart,pcloc,item,deferred,wpre,blf,bl,err');
        ExpectDeepPreview(Observer, 'Invoice', 2, 'i1');
    end;

    [Test]
    procedure Standin_Post_SetterModifyBeforeMark()
    var
        Observer: Codeunit "Probe Observer";
    begin
        DeepCell(Observer, 'PostDeepInvoice', 'seqstop,commit,commit,deferred,wpre,blf,ferr');
        ExpectDeepPost(Observer);
    end;

    // The values of the deep preview cells of corpus PR 1709 (Doc_*_DeepHolders).
    procedure ExpectDeepPreview(var Observer: Codeunit "Probe Observer"; Member: Text; Count: Integer; RowName: Text)
    var
        Arg: Text;
    begin
        Arg := StrSubstNo('fg=0 g0=[Date Filter: ''''..WORKDATE] g1=[] g2=[Doc Kind: %1] g4=[] g6=[] count=%2 name=%3', Member, Count, RowName);
        Observer.Expect('run end|text', 'END');
        Observer.Expect('run end|code', 'TestWrapped:Dialog');
        Observer.Expect('log', 'inner ' + Arg + ';arg ' + Arg + ';run=No;text=inner failed;code=Dialog;');
        Observer.Expect('commit|text', 'END');
        Observer.Expect('commit|code', 'Dialog');
        Observer.Expect('durable rows', 'x=0 y=1 w=0 d=5 a3=6 s2=3');
        Observer.Expect('durable e', 'e=0');
        Observer.Verify();
    end;

    // The values of the deep Post cell of corpus PR 1709 (Post_InvoiceCard_DeepHoldersCommitsThenFieldError).
    procedure ExpectDeepPost(var Observer: Codeunit "Probe Observer")
    begin
        Observer.Expect('run end|text', 'END');
        Observer.Expect('run end|code', 'TestWrapped:Dialog');
        Observer.Expect('log', 'inner fg=0 g0=[Date Filter: ''''..WORKDATE] g1=[] g2=[Doc Kind: Invoice] g4=[] g6=[] count=2 name=i1;run=No;text=Name must not be y1 in GRV Y Id=''1''.;code=NCLCSRTS:TableErrorStr;arg fg=0 g0=[Date Filter: ''''..WORKDATE] g1=[] g2=[Doc Kind: Invoice] g4=[] g6=[] count=2 name=i1;');
        Observer.Expect('commit|text', 'END');
        Observer.Expect('commit|code', 'Dialog');
        Observer.Expect('durable rows', 'x=0 y=1 w=0 d=5 a3=6 s2=3');
        Observer.Expect('durable e', 'e=0');
        Observer.Verify();
    end;

    // The rows every cell starts with, committed (GRV Tests.Initialize of corpus PR 1709).
    local procedure Initialize(Steps: Text)
    var
        X: Record "GRV X";
        Y: Record "GRV Y";
        W: Record "GRV W";
        D: Record "Purchase Header";
        A3: Record "GRV A3";
        S2: Record "GRV S2";
        E: Record "GRV E";
        SeqMgt: Codeunit "GRV Seq Mgt";
        LookAlike: Codeunit "LA Flag";
    begin
        SeqMgt.Reset();
        X.Consistent(true);
        Y.Consistent(true);
        W.Consistent(true);
        X.DeleteAll();
        Y.DeleteAll();
        W.DeleteAll();
        D.DeleteAll();
        A3.DeleteAll();
        S2.DeleteAll();
        E.DeleteAll();
        InsertD(D."Doc Kind"::Order, '1', 'o1');
        InsertD(D."Doc Kind"::Invoice, '1', 'i1');
        InsertD(D."Doc Kind"::Invoice, '2', 'i2');
        InsertD(D."Doc Kind"::"Credit Memo", '1', 'c1');
        InsertD(D."Doc Kind"::"Return Order", '1', 'r1');
        InsertA3(A3."Activity Type"::"Put-away", '1', 10000, 'caller');
        InsertA3(A3."Activity Type"::"Put-away", '1', 20000, 'line2');
        InsertA3(A3."Activity Type"::Pick, '1', 10000, 'twin');
        InsertA3(A3."Activity Type"::"Put-away", '2', 10000, 'other');
        InsertA3(A3."Activity Type"::"Invt. Put-away", '1', 10000, 'invt');
        InsertA3(A3."Activity Type"::"Invt. Put-away", '1', 20000, 'invt2');
        InsertS2('1', 10000, 'caller');
        InsertS2('1', 20000, 'line2');
        InsertS2('2', 10000, 'other');
        Y.Init();
        Y.Id := 1;
        Y.Name := 'y1';
        Y.Insert();
        Commit();
        ClearLastError();
        Mode.Set(Steps, 'dd');
        LookAlike.Set(true);
    end;

    local procedure InsertD(DocKind: Enum "GRV Kind"; No: Code[20]; NewName: Text[30])
    var
        D: Record "Purchase Header";
    begin
        D.Init();
        D."Doc Kind" := DocKind;
        D."No." := No;
        D.Name := NewName;
        D.Insert();
    end;

    local procedure InsertA3(ActivityType: Enum "GRV Act Type"; No: Code[20]; LineNo: Integer; NewName: Text[30])
    var
        A3: Record "GRV A3";
    begin
        A3.Init();
        A3."Activity Type" := ActivityType;
        A3."No." := No;
        A3."Line No." := LineNo;
        A3."Source Type" := 39;
        A3."Source No." := 'S1';
        if No = '2' then
            A3."Source No." := 'S2';
        A3.Name := NewName;
        A3.Insert();
    end;

    local procedure InsertS2(No: Code[20]; LineNo: Integer; NewName: Text[30])
    var
        S2: Record "GRV S2";
    begin
        S2.Init();
        S2."No." := No;
        S2."Line No." := LineNo;
        S2.Name := NewName;
        S2.Insert();
    end;

    // The deep cell from the stand-in entries: the Document page's Preview, or the Invoice card's PostDeep action.
    procedure DeepCell(var Observer: Codeunit "Probe Observer"; Shape: Text; Steps: Text)
    var
        SeqMgt: Codeunit "GRV Seq Mgt";
    begin
        Initialize(Steps);
        asserterror DocThenEnd(Shape);
        Observer.ObserveError('run end');
        Observer.Observe('log', Mode.GetLog());
        asserterror CommitThenEnd();
        Observer.ObserveError('commit');
        Observer.Observe('durable rows', DurableRows());
        Observer.Observe('durable e', DurableE());
        SeqMgt.Reset();
    end;

    local procedure DocThenEnd(Shape: Text)
    var
        D: Record "Purchase Header";
        OrderCard: TestPage "GRV Order Card";
        InvoiceCard: TestPage "GRV Invoice Card";
    begin
        case Shape of
            'Order':
                begin
                    D.Get(D."Doc Kind"::Order, '1');
                    OrderCard.Trap();
                    Page.Run(Page::"GRV Order Card", D);
                    OrderCard.Preview.Invoke();
                end;
            'Invoice':
                begin
                    D.Get(D."Doc Kind"::Invoice, '1');
                    InvoiceCard.Trap();
                    Page.Run(Page::"GRV Invoice Card", D);
                    InvoiceCard.Preview.Invoke();
                end;
            'PostDeepInvoice':
                begin
                    D.Get(D."Doc Kind"::Invoice, '1');
                    InvoiceCard.OpenEdit();
                    InvoiceCard.GoToRecord(D);
                    InvoiceCard.PostDeep.Invoke();
                end;
        end;
        Error('NOT REACHED');
    end;

    local procedure CommitThenEnd()
    begin
        Commit();
        Error('END');
    end;

    local procedure DurableRows(): Text
    var
        X: Record "GRV X";
        Y: Record "GRV Y";
        W: Record "GRV W";
        D: Record "Purchase Header";
        A3: Record "GRV A3";
        S2: Record "GRV S2";
    begin
        asserterror Error('unrelated');
        ClearLastError();
        exit(StrSubstNo('x=%1 y=%2 w=%3 d=%4 a3=%5 s2=%6', X.Count(), Y.Count(), W.Count(), D.Count(), A3.Count(), S2.Count()));
    end;

    local procedure DurableE(): Text
    var
        E: Record "GRV E";
    begin
        asserterror Error('unrelated');
        ClearLastError();
        exit(StrSubstNo('e=%1', E.Count()));
    end;
}
// The observe-only helper of the probe workflow: a probe test calls Observe / ObserveError for every question and Finish() at the end;
// Finish raises Error('OBSERVE:' + name, value pairs) so the failure message carries the values BC produced. A script then turns each test's
// Finish() into Assert.AreEqual on the observed values.
//   pair separator: U+241E, name/value separator: U+241F (printable, so the failure message stays valid XML)
//   a value is the text as given with CR, LF and TAB written as \r, \n and \t and the two separators as ?
//   ObserveError(Name) records GetLastErrorText() as Name|text and GetLastErrorCode() as Name|code, then clears the last error.
// A failure message keeps about 2000 characters: Finish() raises at most 1800 characters of pairs, ends a cut message with the marker
// <MORE> and keeps the rest in the Observer variable of the test codeunit; a test named <Test>_More1, _More2 ... that calls More() raises the next
// piece (the tests of a codeunit run in one session, in declaration order). Not a test codeunit.
codeunit 69160 "Probe Observer"
{
    var
        Pairs: Text;
        Expected: Text;
        Ignored: List of [Text];
        Remaining: Text;

    procedure Observe(ObservedName: Text; ObservedValue: Text)
    var
        Rs: Text[1];
        Us: Text[1];
        Cr: Text[1];
        Lf: Text[1];
        Tab: Text[1];
        Escaped: Text;
    begin
        Rs[1] := 9246;
        Us[1] := 9247;
        Cr[1] := 13;
        Lf[1] := 10;
        Tab[1] := 9;
        Escaped := Scrub(ObservedValue).Replace(Rs, '?').Replace(Us, '?').Replace(Cr, '\r').Replace(Lf, '\n').Replace(Tab, '\t');
        Escaped := EscapeControl(Escaped);
        Pairs += ObservedName + Us + Escaped + Rs;
    end;

    // Control characters (and the non characters U+FFFE / U+FFFF) are not valid in the junit XML the runner writes: show them as \uXXXX.
    local procedure EscapeControl(Value: Text): Text
    var
        i: Integer;
        Code: Integer;
        Result: Text;
        Hex: Text;
    begin
        Hex := '0123456789ABCDEF';
        for i := 1 to StrLen(Value) do begin
            Code := Value[i];
            if (Code < 32) or (Code = 65534) or (Code = 65535) or ((Code >= 55296) and (Code <= 57343)) then
                Result += '\u' + CopyStr(Hex, (Code div 4096) + 1, 1) + CopyStr(Hex, ((Code div 256) mod 16) + 1, 1) + CopyStr(Hex, ((Code div 16) mod 16) + 1, 1) + CopyStr(Hex, (Code mod 16) + 1, 1)
            else
                Result += CopyStr(Value, i, 1);
        end;
        exit(Result);
    end;

    // Replaces what changes from run to run (the app version, the run time, the company id, the runner) by a fixed placeholder, so an
    // observed text can be asserted: <ExtensionVersion>, <DateAndTime>, <CompanyId>, <Year>, <MonthNumber>, <DayNumber>, <Hour>, <Minute>,
    // <UserName>, <TenantEntraId>, <EnvironmentName>, <EnvironmentType>, <CompanyName> and <CompanyDisplayName> elements of a report dataset header, and the app version at the end of a call stack frame.
    local procedure Scrub(Value: Text): Text
    begin
        Value := ReplaceBetween(Value, '<ExtensionVersion>', '</ExtensionVersion>', 'x');
        Value := ReplaceBetween(Value, '<DateAndTime>', '</DateAndTime>', 'x');
        Value := ReplaceBetween(Value, '<CompanyId>', '</CompanyId>', 'x');
        Value := ReplaceBetween(Value, '<Year>', '</Year>', 'x');
        Value := ReplaceBetween(Value, '<MonthNumber>', '</MonthNumber>', 'x');
        Value := ReplaceBetween(Value, '<DayNumber>', '</DayNumber>', 'x');
        Value := ReplaceBetween(Value, '<Hour>', '</Hour>', 'x');
        Value := ReplaceBetween(Value, '<Minute>', '</Minute>', 'x');
        Value := ReplaceBetween(Value, '<UserName>', '</UserName>', 'x');
        Value := ReplaceBetween(Value, '<TenantEntraId>', '</TenantEntraId>', 'x');
        Value := ReplaceBetween(Value, '<EnvironmentName>', '</EnvironmentName>', 'x');
        Value := ReplaceBetween(Value, '<EnvironmentType>', '</EnvironmentType>', 'x');
        Value := ReplaceBetween(Value, '<CompanyName>', '</CompanyName>', 'x');
        Value := ReplaceBetween(Value, '<CompanyDisplayName>', '</CompanyDisplayName>', 'x');
        Value := ReplaceBetween(Value, 'AL Language Coverage Tests by AL Language version ', '\', 'x');
        Value := ReplaceBetween(Value, '<BCReportInformation>', '</BCReportInformation>', 'x');
        Value := ReplaceBetween(Value, 'Correlation ID: ', '\', 'x');
        Value := ReplaceBetween(Value, 'with ID = ', ' ', 'n');
        Value := ReplaceBetween(Value, 'compiled with emit version ', '.', 'n');
        Value := ReplaceBetween(Value, 'could not be found in app ''AL Language Coverage Tests by AL Language ', '''', 'x');
        if CompanyName() <> '' then begin
            Value := Value.Replace(CompanyName(), '<Company>');
            Value := Value.Replace(CompanyName().Replace(' ', '%20'), '<Company>');
        end;
        Value := ReplaceBetween(Value, 'Identification fields and values: {', '}', 'x');
        Value := ReplaceBetween(Value, 'App Package ID={', '}', 'x');
        Value := ReplaceBetween(Value, 'App Runtime Package ID={', '}', 'x');
        Value := ReplaceBetween(Value, 'Originating Package ID={', '}', 'x');
        Value := ReplaceBetween(Value, 'Link ID=', ' |', 'x');
        Value := ReplaceBetween(Value, 'Created=', ' |', 'x');
        exit(Value);
    end;

    // Every occurrence of Start ... End becomes Start + With + End (End = '\' also matches the end of the text).
    local procedure ReplaceBetween(Value: Text; StartTag: Text; EndTag: Text; Replacement: Text): Text
    var
        Result: Text;
        Rest: Text;
        StartAt: Integer;
        EndAt: Integer;
    begin
        Rest := Value;
        while true do begin
            StartAt := Rest.IndexOf(StartTag);
            if StartAt = 0 then
                break;
            Result += Rest.Substring(1, StartAt + StrLen(StartTag) - 1);
            Rest := Rest.Substring(StartAt + StrLen(StartTag));
            EndAt := Rest.IndexOf(EndTag);
            if EndAt = 0 then begin
                Result += Replacement;
                Rest := '';
                break;
            end;
            Result += Replacement;
            Rest := Rest.Substring(EndAt);
        end;
        exit(Result + Rest);
    end;

    procedure ObserveError(ObservedName: Text)
    begin
        Observe(ObservedName + '|text', GetLastErrorText());
        Observe(ObservedName + '|code', GetLastErrorCode());
        ClearLastError();
    end;

    // The final form of an observed test: the script that turns Finish() into Expect(...) calls and Verify() writes the values BC produced.
    procedure Expect(ExpectedName: Text; ExpectedValue: Text)
    var
        Rs: Text[1];
        Us: Text[1];
    begin
        Rs[1] := 9246;
        Us[1] := 9247;
        Expected += ExpectedName + Us + ExpectedValue + Rs;
    end;

    local procedure KeepAsserted(All: List of [Text]) Kept: List of [Text]
    var
        Pair: Text;
        Us: Text[1];
    begin
        Us[1] := 9247;
        foreach Pair in All do
            if not Ignored.Contains(CopyStr(Pair, 1, StrPos(Pair + Us, Us) - 1)) then
                Kept.Add(Pair);
    end;

    // Names of observations that are computed but not asserted (a dump, environment data).
    procedure Ignore(IgnoredName: Text)
    begin
        Ignored.Add(IgnoredName);
    end;

    procedure Verify()
    var
        Rs: Text[1];
        Us: Text[1];
        Got: Text;
        Want: Text;
        GotPair: Text;
        WantPair: Text;
        GotList: List of [Text];
        WantList: List of [Text];
        Index: Integer;
    begin
        Rs[1] := 9246;
        Us[1] := 9247;
        Got := Pairs;
        Want := Expected;
        Pairs := '';
        Expected := '';
        if (Ignored.Count() = 0) and (Got = Want) then
            exit;
        GotList := KeepAsserted(Got.Split(Rs));
        Clear(Ignored);
        WantList := Want.Split(Rs);
        for Index := 1 to WantList.Count() do begin
            WantPair := WantList.Get(Index);
            if Index > GotList.Count() then
                Error('observation %1 missing: expected [%2]', Index, WantPair.Replace(Us, ' = '));
            GotPair := GotList.Get(Index);
            if GotPair <> WantPair then
                Error('observation %1: expected [%2] but was [%3]', Index, Around(WantPair.Replace(Us, ' = '), GotPair.Replace(Us, ' = ')), Around(GotPair.Replace(Us, ' = '), WantPair.Replace(Us, ' = ')));
        end;
        if GotList.Count() > WantList.Count() then
            Error('%1 more observation(s) than expected, the first [%2]', GotList.Count() - WantList.Count(), GotList.Get(WantList.Count() + 1).Replace(Us, ' = '));
    end;

    // The part of Value around the first character that differs from Other (a long observation would be cut by the message limit).
    local procedure Around(Value: Text; Other: Text): Text
    var
        At: Integer;
    begin
        if (StrLen(Value) <= 300) and (StrLen(Other) <= 300) then
            exit(Value);
        At := 1;
        while (At <= StrLen(Value)) and (At <= StrLen(Other)) and (Value[At] = Other[At]) do
            At += 1;
        exit('(at ' + Format(At) + ') ' + CopyStr(Value, Maximum(1, At - 100), 300));
    end;

    local procedure Maximum(A: Integer; B: Integer): Integer
    begin
        if A > B then
            exit(A);
        exit(B);
    end;

    // For a test whose values depend on the tier (they are recorded, not asserted).
    procedure Discard()
    begin
        Clear(Ignored);
        Pairs := '';
        Expected := '';
    end;

    procedure Finish()
    var
        State: Codeunit "Probe Observer State";
    begin
        Remaining := Pairs;
        Pairs := '';
        State.Raise('OBSERVE', Remaining);
    end;

    procedure More()
    var
        State: Codeunit "Probe Observer State";
    begin
        State.Raise('OBSERVEMORE', Remaining);
    end;
}

// Plain helper (not SingleInstance: the rest of a long observation lives in the Observer variable of the test codeunit, so no state is shared
// between test codeunits).
codeunit 69163 "Probe Observer State"
{
    procedure Raise(Prefix: Text; var Rest: Text)
    var
        Piece: Text;
    begin
        Piece := CopyStr(Rest, 1, 1800);
        Rest := CopyStr(Rest, 1801);
        if Rest <> '' then
            Error('%1:%2<MORE>', Prefix, Piece);
        Error('%1:%2', Prefix, Piece);
    end;
}

// Kept from an earlier version of Finish() that stored the text here (a test run rolls the rows back, so it never worked); removing it
// would be a destructive schema change for databases that have the earlier app version.
table 69162 "Probe Observer Entry"
{
    DataClassification = SystemMetadata;
    ObsoleteState = Pending;
    ObsoleteReason = 'Not used.';
    ObsoleteTag = '1.0';

    fields
    {
        field(1; "Entry No."; Integer) { AutoIncrement = true; }
        field(2; Content; Blob) { }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

codeunit 88492 "Partner Purchase Reads Doc Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Cells: Codeunit "Partner Purchase Tests";
        Subscriber: Codeunit "Partner Post Subscriber";

    [Test]
    procedure Standin_Doc_Invoice_PartnerSubscriberReadsRecord()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Subscriber.SetReadRecord(true);
        BindSubscription(Subscriber);
        Cells.DeepCell(Observer, 'Invoice', 'seqactive,seqstart,pcloc,item,deferred,blf,evt,bl,err');
        UnbindSubscription(Subscriber);
        Cells.ExpectDeepPreview(Observer, 'Invoice', 2, 'i1');
    end;
}

codeunit 88493 "Partner Purchase Reads Post Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Cells: Codeunit "Partner Purchase Tests";
        Subscriber: Codeunit "Partner Post Subscriber";

    [Test]
    procedure Standin_Post_PartnerSubscriberReadsRecord()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Subscriber.SetReadRecord(true);
        BindSubscription(Subscriber);
        Cells.DeepCell(Observer, 'PostDeepInvoice', 'seqstop,commit,commit,deferred,blf,evt,ferr');
        UnbindSubscription(Subscriber);
        Cells.ExpectDeepPost(Observer);
    end;
}

codeunit 88494 "Partner Purchase Reads No Lift Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Cells: Codeunit "Partner Purchase Tests";
        Subscriber: Codeunit "Partner Post Subscriber";

    [Test]
    procedure Standin_Doc_Invoice_PartnerSubscriberReadsRecordNoLift()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Subscriber.SetReadRecord(true);
        BindSubscription(Subscriber);
        Cells.DeepCell(Observer, 'Invoice', 'seqactive,seqstart,pcloc,item,deferred,blf,evt,err');
        UnbindSubscription(Subscriber);
        Cells.ExpectDeepPreview(Observer, 'Invoice', 2, 'i1');
    end;
}

codeunit 88495 "Partner Purchase Header Doc Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Cells: Codeunit "Partner Purchase Tests";
        Subscriber: Codeunit "Partner Post Subscriber";

    // A partner subscriber reads the run's own record (the argument of the run) while a mark is held. The Preview arm's run
    // takes a copy of it through a codeunit variable, so this one is refused there already, as on main.
    [Test]
    procedure Standin_Doc_Invoice_PartnerSubscriberReadsArgument()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Subscriber.SetReadHeader(true);
        BindSubscription(Subscriber);
        Cells.DeepCell(Observer, 'Invoice', 'seqactive,seqstart,pcloc,item,deferred,blf,evh,bl,err');
        UnbindSubscription(Subscriber);
        Cells.ExpectDeepPreview(Observer, 'Invoice', 2, 'i1');
    end;
}

codeunit 88496 "Partner Purchase Header Post Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Cells: Codeunit "Partner Purchase Tests";
        Subscriber: Codeunit "Partner Post Subscriber";

    // The Post arm's run is `Codeunit.Run(Id, Rec)` of the table: with the step 'direct' the posting codeunits work on the run's
    // own record, which the subscriber reads while a mark is held.
    [Test]
    procedure Standin_Post_PartnerSubscriberReadsArgument()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Subscriber.SetReadHeader(true);
        BindSubscription(Subscriber);
        Cells.DeepCell(Observer, 'PostDeepInvoice', 'direct,seqstop,commit,commit,deferred,blf,evh,ferr');
        UnbindSubscription(Subscriber);
        Cells.ExpectDeepPost(Observer);
    end;
}
