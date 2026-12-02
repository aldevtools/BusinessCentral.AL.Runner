// Neighbors of assumption sequence-committed-before-failure (al-testrun isolation/failed_test.rs committed_after_insert):
// a number sequence inserted in a test method body, a Record write after the insert, then an AL Commit() in the same body,
// then a test of the codeunit fails. The last test of each codeunit reads the sequence and fails with what it saw.
table 52700 "N94 Row"
{
    fields
    {
        field(1; K; Code[30]) { }
    }
    keys
    {
        key(PK; K) { Clustered = true; }
    }
}

page 52700 "N94 Page"
{
    PageType = Card;
    SourceTable = "N94 Row";
}

codeunit 52700 "N94 Fx"
{
    procedure Put(K: Text)
    var
        R: Record "N94 Row";
    begin
        R.K := CopyStr(K, 1, 30);
        R.Insert();
    end;

    procedure Has(K: Text): Boolean
    var
        R: Record "N94 Row";
    begin
        exit(R.Get(K));
    end;

    procedure PutRef(K: Text)
    var
        Ref: RecordRef;
    begin
        Ref.Open(Database::"N94 Row");
        Ref.Field(1).Value := CopyStr(K, 1, 30);
        Ref.Insert();
        Ref.Close();
    end;

    procedure PutTemp(K: Text)
    var
        T: Record "N94 Row" temporary;
    begin
        T.K := CopyStr(K, 1, 30);
        T.Insert();
    end;

    // The stretch of the probe cells: a Record write and a temporary Record.
    procedure Mixed(K: Text)
    begin
        Put(K);
        PutTemp(K);
    end;

    procedure State(Name: Text): Text
    begin
        if not NumberSequence.Exists(Name) then
            exit('missing');
        exit(StrSubstNo('cur=%1 next=%2', NumberSequence.Current(Name), NumberSequence.Next(Name)));
    end;
}

codeunit 52701 "N94 Writer"
{
    trigger OnRun()
    var
        Fx: Codeunit "N94 Fx";
    begin
        Fx.Put('GUARDED');
    end;
}

// The measured shape (EC): kept.
codeunit 52710 "N94 Earlier Commit"
{
    Subtype = Test;
    var Fx: Codeunit "N94 Fx";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('N94EC', 1, 1); NumberSequence.Next('N94EC'); Fx.Mixed('EC-B1'); Commit(); end;
    [Test] procedure B_Fails() begin Fx.Put('EC-C1'); Error('B deliberate'); end;
    [Test] procedure C_Reads() begin Error('OBS %1', Fx.State('N94EC')); end;
}

// Two failed tests after the Commit() (EF): kept.
codeunit 52711 "N94 Two Failures"
{
    Subtype = Test;
    var Fx: Codeunit "N94 Fx";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('N94TF', 1, 1); NumberSequence.Next('N94TF'); Fx.Mixed('TF-B1'); Commit(); end;
    [Test] procedure B_TakesFails() begin Fx.Put('TF-C1'); NumberSequence.Next('N94TF'); Error('B deliberate'); end;
    [Test] procedure C_CommitsTakesFails() begin Fx.Put('TF-D1'); Commit(); NumberSequence.Next('N94TF'); Fx.Put('TF-D2'); Error('C deliberate'); end;
    [Test] procedure D_Reads() begin Error('OBS %1', Fx.State('N94TF')); end;
}

// Rollbacks after the Commit() (EB, EE): an asserterror in the failed test after its own Commit().
codeunit 52712 "N94 Asserterror After"
{
    Subtype = Test;
    var Fx: Codeunit "N94 Fx";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('N94AA', 1, 1); Fx.Mixed('AA-B1'); Commit(); end;
    [Test] procedure B_Fails() begin Fx.Put('AA-C1'); Commit(); asserterror Error('inner'); Fx.Put('AA-C2'); Error('B deliberate'); end;
    [Test] procedure C_Reads() begin Error('OBS %1', Fx.State('N94AA')); end;
}

// The Record write in a codeunit the test calls counts like one in the test: kept.
codeunit 52713 "N94 Write In Codeunit"
{
    Subtype = Test;
    var Fx: Codeunit "N94 Fx";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('N94WC', 1, 1); Fx.Put('WC-B1'); Commit(); end;
    [Test] procedure B_Fails() begin Fx.Put('WC-C1'); Error('B deliberate'); end;
    [Test] procedure C_Reads() begin Error('OBS %1', Fx.State('N94WC')); end;
}

// The insert, the stretch, the Commit() and a Record write in the failed test itself (MA): kept.
codeunit 52714 "N94 Same Test"
{
    Subtype = Test;
    var Fx: Codeunit "N94 Fx";
    [Test] procedure A_InsertsCommitsFails() begin NumberSequence.Insert('N94ST', 1, 1); Fx.Mixed('ST-B1'); Commit(); Fx.Put('ST-B2'); Error('A deliberate'); end;
    [Test] procedure B_Reads() begin Error('OBS %1', Fx.State('N94ST')); end;
}

// Neighbors: main's result.
// The Record write is before the insert, not after it.
codeunit 52720 "N94 Write Before Insert"
{
    Subtype = Test;
    var Fx: Codeunit "N94 Fx";
    [Test] procedure A_InsertsCommits() begin Fx.Put('WB-B1'); NumberSequence.Insert('N94WB', 1, 1); Fx.PutTemp('WB-T'); Commit(); end;
    [Test] procedure B_Fails() begin Fx.Put('WB-C1'); Error('B deliberate'); end;
    [Test] procedure C_Reads() begin Error('OBS %1', Fx.State('N94WB')); end;
}

// A RecordRef write after the insert, no Record write.
codeunit 52721 "N94 RecordRef Write"
{
    Subtype = Test;
    var Fx: Codeunit "N94 Fx";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('N94RW', 1, 1); Fx.PutRef('RW-B1'); Fx.PutTemp('RW-T'); Commit(); end;
    [Test] procedure B_Fails() begin Fx.Put('RW-C1'); Error('B deliberate'); end;
    [Test] procedure C_Reads() begin Error('OBS %1', Fx.State('N94RW')); end;
}

// A temporary Record write alone after the insert.
codeunit 52722 "N94 Temporary Only"
{
    Subtype = Test;
    var Fx: Codeunit "N94 Fx";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('N94TO', 1, 1); Fx.PutTemp('TO-T'); Commit(); end;
    [Test] procedure B_Fails() begin Fx.Put('TO-C1'); Error('B deliberate'); end;
    [Test] procedure C_Reads() begin Error('OBS %1', Fx.State('N94TO')); end;
}

// A guarded Codeunit.Run commits after the insert, not an AL Commit().
codeunit 52723 "N94 Guarded Run"
{
    Subtype = Test;
    var Fx: Codeunit "N94 Fx";
    [Test] procedure A_InsertsRuns() begin NumberSequence.Insert('N94GR', 1, 1); Fx.PutTemp('GR-T'); if Codeunit.Run(Codeunit::"N94 Writer") then; end;
    [Test] procedure B_Fails() begin Fx.Put('GR-C1'); Error('B deliberate'); end;
    [Test] procedure C_Reads() begin Error('OBS %1', Fx.State('N94GR')); end;
}

// No Commit() after the insert in its body: the body ends first.
codeunit 52724 "N94 Body Ends"
{
    Subtype = Test;
    var Fx: Codeunit "N94 Fx";
    [Test] procedure A_Inserts() begin NumberSequence.Insert('N94BE', 1, 1); Fx.Mixed('BE-B1'); end;
    [Test] procedure B_CommitsFails() begin Fx.Put('BE-C1'); Commit(); Fx.PutTemp('BE-T'); Error('B deliberate'); end;
    [Test] procedure C_Reads() begin Error('OBS %1', Fx.State('N94BE')); end;
}

// An asserterror rolls back between the insert and the Commit().
codeunit 52725 "N94 Rollback Before Commit"
{
    Subtype = Test;
    var Fx: Codeunit "N94 Fx";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('N94RB', 1, 1); Fx.Mixed('RB-B1'); asserterror Error('inner'); Fx.Put('RB-B2'); Commit(); end;
    [Test] procedure B_Fails() begin Fx.Put('RB-C1'); Error('B deliberate'); end;
    [Test] procedure C_Reads() begin Error('OBS %1', Fx.State('N94RB')); end;
}

// A Page call after the Commit(), before the failure (EG): kept.
codeunit 52726 "N94 Page After"
{
    Subtype = Test;
    var Fx: Codeunit "N94 Fx";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('N94PA', 1, 1); Fx.Mixed('PA-B1'); Commit(); end;
    [Test] [HandlerFunctions('PageClose')] procedure B_Fails() begin Fx.Put('PA-C1'); Page.Run(Page::"N94 Page"); Fx.Put('PA-C2'); Error('B deliberate'); end;
    [PageHandler] procedure PageClose(var P: TestPage "N94 Page") begin P.Close(); end;
    [Test] procedure C_Reads() begin Error('OBS %1', Fx.State('N94PA')); end;
}

// The new sequence is restarted after its insert.
codeunit 52727 "N94 Restart After"
{
    Subtype = Test;
    var Fx: Codeunit "N94 Fx";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('N94RA', 1, 1); Fx.Mixed('RA-B1'); Commit(); NumberSequence.Restart('N94RA', 50); end;
    [Test] procedure B_Fails() begin Fx.Put('RA-C1'); Error('B deliberate'); end;
    [Test] procedure C_Reads() begin Error('OBS %1', Fx.State('N94RA')); end;
}

// A sequence that existed when the tests began is restarted.
codeunit 52728 "N94 Existing Changed"
{
    Subtype = Test;
    var Fx: Codeunit "N94 Fx";
    trigger OnRun() begin if not NumberSequence.Exists('N94EX') then NumberSequence.Insert('N94EX', 1, 1); end;
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('N94EN', 1, 1); Fx.Mixed('EN-B1'); Commit(); NumberSequence.Restart('N94EX', 50); end;
    [Test] procedure B_Fails() begin Fx.Put('EN-C1'); Error('B deliberate'); end;
    [Test] procedure C_Reads() begin Error('OBS %1', Fx.State('N94EN')); end;
}

// Two new sequences, one kept by a Commit(), one inserted in the failed test without a Commit().
codeunit 52729 "N94 One Not Committed"
{
    Subtype = Test;
    var Fx: Codeunit "N94 Fx";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('N94O1', 1, 1); Fx.Mixed('O1-B1'); Commit(); end;
    [Test] procedure B_InsertsFails() begin Fx.Put('O1-C1'); NumberSequence.Insert('N94O2', 1, 1); Fx.Put('O1-C2'); Error('B deliberate'); end;
    [Test] procedure C_Reads() begin Error('OBS %1', Fx.State('N94O1')); end;
}

// An AutoRollback test inserts the sequence.
codeunit 52730 "N94 AutoRollback Insert"
{
    Subtype = Test;
    var Fx: Codeunit "N94 Fx";
    [Test] [TransactionModel(TransactionModel::AutoRollback)] procedure A_Inserts() begin NumberSequence.Insert('N94AR', 1, 1); Fx.Put('AR-B1'); end;
    [Test] procedure B_InsertsCommits() begin NumberSequence.Insert('N94AS', 1, 1); Fx.Mixed('AS-B1'); Commit(); end;
    [Test] procedure C_Fails() begin Fx.Put('AS-C1'); Error('C deliberate'); end;
    [Test] procedure D_Reads() begin Error('OBS %1', Fx.State('N94AS')); end;
}

// Reader of the mark: a second failure that the new path does not answer (a Page call), on a sequence the first left.
codeunit 52731 "N94 Second Failure Page"
{
    Subtype = Test;
    var Fx: Codeunit "N94 Fx";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('N94SP', 1, 1); Fx.Mixed('SP-B1'); Commit(); end;
    [Test] procedure B_Fails() begin Fx.Put('SP-C1'); Error('B deliberate'); end;
    [Test] procedure C_PageFails() var P: Page "N94 Page"; begin Fx.Put('SP-D1'); P.Run(); Error('C deliberate'); end;
    [Test] procedure D_Reads() begin Error('OBS %1', Fx.State('N94SP')); end;
}

// A Page call between the insert and the Commit().
codeunit 52732 "N94 Page Between"
{
    Subtype = Test;
    var Fx: Codeunit "N94 Fx";
    [Test] [HandlerFunctions('PageClose')] procedure A_InsertsCommits() var P: Page "N94 Page"; begin NumberSequence.Insert('N94PB', 1, 1); Fx.Mixed('PB-B1'); P.Run(); Commit(); end;
    [Test] procedure B_Fails() begin Fx.Put('PB-C1'); Error('B deliberate'); end;
    [Test] procedure C_Reads() begin Error('OBS %1', Fx.State('N94PB')); end;
    [PageHandler] procedure PageClose(var P: TestPage "N94 Page") begin P.Close(); end;
}

codeunit 52702 "N94 Committer"
{
    trigger OnRun()
    var
        Fx: Codeunit "N94 Fx";
    begin
        NumberSequence.Insert('N94CR', 1, 1);
        Fx.Mixed('CR-B1');
        Commit();
    end;
}

// The insert and the AL Commit() inside a guarded Codeunit.Run begun in the body itself: the Commit() at frame depth 2
// and the run's end at 1, which no cell has (SqCalledCommit.al CP: 7 then 3): main's answer since fix round 6.
codeunit 52733 "N94 Commit In Guarded Run"
{
    Subtype = Test;
    var Fx: Codeunit "N94 Fx";
    [Test] procedure A_RunsCommitter() begin if Codeunit.Run(Codeunit::"N94 Committer") then; end;
    [Test] procedure B_Fails() begin Fx.Put('CR-C1'); Error('B deliberate'); end;
    [Test] procedure C_Reads() begin Error('OBS %1', Fx.State('N94CR')); end;
}

codeunit 52703 "N94 Pub"
{
    procedure Raise() begin OnCommitHere(); end;
    [IntegrationEvent(false, false)] local procedure OnCommitHere() begin end;
}

codeunit 52704 "N94 Sub"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"N94 Pub", 'OnCommitHere', '', false, false)]
    local procedure CommitHere() begin Commit(); end;
}

// The AL Commit() inside an event subscriber the body raises.
codeunit 52734 "N94 Commit In Subscriber"
{
    Subtype = Test;
    var Fx: Codeunit "N94 Fx"; Pub: Codeunit "N94 Pub";
    [Test] procedure A_InsertsRaises() begin NumberSequence.Insert('N94CS', 1, 1); Fx.Mixed('CS-B1'); Pub.Raise(); end;
    [Test] procedure B_Fails() begin Fx.Put('CS-C1'); Error('B deliberate'); end;
    [Test] procedure C_Reads() begin Error('OBS %1', Fx.State('N94CS')); end;
}

// The AL Commit() in a procedure the body calls (the Initialize shape): served since fix round 5 (SqCalledCommit.al CA).
codeunit 52735 "N94 Commit In Called"
{
    Subtype = Test;
    var Fx: Codeunit "N94 Fx";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('N94CC', 1, 1); Fx.Mixed('CC-B1'); CommitHere(); end;
    [Test] procedure B_Fails() begin Fx.Put('CC-C1'); Error('B deliberate'); end;
    [Test] procedure C_Reads() begin Error('OBS %1', Fx.State('N94CC')); end;
    local procedure CommitHere() begin Commit(); end;
}

// The failed test writes no row after the Commit() (every cell writes one).
codeunit 52736 "N94 Same Test No Write"
{
    Subtype = Test;
    var Fx: Codeunit "N94 Fx";
    [Test] procedure A_InsertsCommitsFails() begin NumberSequence.Insert('N94SN', 1, 1); Fx.Mixed('SN-B1'); Commit(); Error('A deliberate'); end;
    [Test] procedure B_Reads() begin Error('OBS %1', Fx.State('N94SN')); end;
}

// The failed test opens a TestPage after the Commit() (EG runs its page by Page.Run and a handler).
codeunit 52737 "N94 TestPage After"
{
    Subtype = Test;
    var Fx: Codeunit "N94 Fx";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('N94TA', 1, 1); Fx.Mixed('TA-B1'); Commit(); end;
    [Test] procedure B_Fails() var P: TestPage "N94 Page"; begin Fx.Put('TA-C1'); P.OpenView(); P.Close(); Fx.Put('TA-C2'); Error('B deliberate'); end;
    [Test] procedure C_Reads() begin Error('OBS %1', Fx.State('N94TA')); end;
}
