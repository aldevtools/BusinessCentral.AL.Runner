// Neighbors of fix round 2 of assumption sequence-committed-before-failure (al-testrun isolation/failed_test.rs
// committed_after_insert): the shapes review round 1 named, and the TestPage cells of corpus PR 1713 (open, commit
// f9d58561f, SqTestPageAfterCommit.al TA-TM) with the page shapes next to them. The last test of each
// codeunit reads the sequence and fails with what it saw.
table 52800 "N95 Row"
{
    fields
    {
        field(1; K; Code[30]) { }
        field(2; Description; Text[50]) { }
    }
    keys
    {
        key(PK; K) { Clustered = true; }
    }
}

page 52800 "N95 Card"
{
    PageType = Card;
    SourceTable = "N95 Row";
    layout { area(Content) { field(K; Rec.K) { } field(Description; Rec.Description) { } } }
}

page 52801 "N95 List"
{
    PageType = List;
    SourceTable = "N95 Row";
    layout { area(Content) { repeater(R) { field(K; Rec.K) { } field(Description; Rec.Description) { } } } }
}

page 52802 "N95 Part"
{
    PageType = ListPart;
    SourceTable = "N95 Row";
    layout { area(Content) { repeater(R) { field(K; Rec.K) { } } } }
}

page 52803 "N95 Worksheet"
{
    PageType = Worksheet;
    SourceTable = "N95 Row";
    layout { area(Content) { repeater(R) { field(K; Rec.K) { } } } }
}

page 52804 "N95 Document"
{
    PageType = Document;
    SourceTable = "N95 Row";
    layout { area(Content) { field(K; Rec.K) { } } }
}

page 52805 "N95 Action Card"
{
    PageType = Card;
    SourceTable = "N95 Row";
    layout { area(Content) { field(K; Rec.K) { } } }
    actions { area(Processing) { action(Act) { trigger OnAction() begin end; } } }
}

page 52806 "N95 Writing Card"
{
    PageType = Card;
    SourceTable = "N95 Row";
    layout { area(Content) { field(K; Rec.K) { } } }
    trigger OnOpenPage()
    var
        R: Record "N95 Row";
    begin
        R.K := 'PAGE-W';
        R.Insert();
    end;
}

page 52807 "N95 Committing Card"
{
    PageType = Card;
    SourceTable = "N95 Row";
    layout { area(Content) { field(K; Rec.K) { } } }
    trigger OnOpenPage()
    begin
        Commit();
    end;
}

page 52808 "N95 Raising Card"
{
    PageType = Card;
    SourceTable = "N95 Row";
    layout { area(Content) { field(K; Rec.K) { } field(Description; Rec.Description) { trigger OnValidate() begin Error('page says no'); end; } } }
}

page 52809 "N95 Reading Card"
{
    PageType = Card;
    SourceTable = "N95 Row";
    layout { area(Content) { field(K; Rec.K) { } } }
    trigger OnOpenPage()
    var
        R: Record "N95 Row";
    begin
        if R.FindFirst() then;
    end;
}

codeunit 52800 "N95 Fx"
{
    procedure Put(K: Text)
    var
        R: Record "N95 Row";
    begin
        R.K := CopyStr(K, 1, 30);
        R.Insert();
    end;

    procedure Has(K: Text): Boolean
    var
        R: Record "N95 Row";
    begin
        exit(R.Get(K));
    end;

    procedure PutTemp(K: Text)
    var
        T: Record "N95 Row" temporary;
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

    procedure CommitHere()
    begin
        Commit();
    end;

    procedure RunCard(K: Text)
    var
        R: Record "N95 Row";
    begin
        R.K := CopyStr(K, 1, 30);
        R.SetRecFilter();
        Page.Run(Page::"N95 Card", R);
    end;

    procedure State(Name: Text): Text
    begin
        if not NumberSequence.Exists(Name) then
            exit('missing');
        exit(StrSubstNo('cur=%1 next=%2', NumberSequence.Current(Name), NumberSequence.Next(Name)));
    end;
}

codeunit 52801 "N95 Commit OnRun"
{
    trigger OnRun()
    begin
        Commit();
    end;
}

// Review round 1: a Commit() in a procedure the body calls (served since fix round 5, SqCalledCommit.al CA).
codeunit 52810 "N95 Commit In Called"
{
    Subtype = Test;
    var Fx: Codeunit "N95 Fx";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('N95CC', 1, 1); NumberSequence.Next('N95CC'); Fx.Mixed('CC-B1'); Fx.CommitHere(); end;
    [Test] procedure B_Fails() begin Fx.Put('CC-C1'); Error('B deliberate'); end;
    [Test] procedure C_Reads() begin Error('OBS %1', Fx.State('N95CC')); end;
}

// Review round 1: a Commit() in the OnRun of a codeunit the body runs without a guard (main's answer since fix round 7: depth 2 with one run frame;
// SqCalledCommit.al CL runs by id, CR commits directly in OnRun, both at depth 4).
codeunit 52811 "N95 Commit In Run Unguarded"
{
    Subtype = Test;
    var Fx: Codeunit "N95 Fx";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('N95UG', 1, 1); NumberSequence.Next('N95UG'); Fx.Mixed('UG-B1'); Codeunit.Run(Codeunit::"N95 Commit OnRun"); end;
    [Test] procedure B_Fails() begin Fx.Put('UG-C1'); Error('B deliberate'); end;
    [Test] procedure C_Reads() begin Error('OBS %1', Fx.State('N95UG')); end;
}

// Review round 1: a Commit() in a MessageHandler.
codeunit 52812 "N95 Commit In Handler"
{
    Subtype = Test;
    var Fx: Codeunit "N95 Fx";
    [Test] [HandlerFunctions('CommitOnMessage')] procedure A_InsertsCommits() begin NumberSequence.Insert('N95HA', 1, 1); NumberSequence.Next('N95HA'); Fx.Mixed('HA-B1'); Message('commit'); end;
    [Test] procedure B_Fails() begin Fx.Put('HA-C1'); Error('B deliberate'); end;
    [Test] procedure C_Reads() begin Error('OBS %1', Fx.State('N95HA')); end;
    [MessageHandler] procedure CommitOnMessage(Msg: Text[1024]) begin Commit(); end;
}

// Review round 1: an untrusted failure (the test before it was refused mid-run) that writes nothing on BC.
codeunit 52813 "N95 Untrusted No Write"
{
    Subtype = Test;
    var Fx: Codeunit "N95 Fx";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('N95UT', 1, 1); NumberSequence.Next('N95UT'); Fx.Mixed('UT-B1'); Commit(); end;
    [Test] procedure B_RefusedMidRun() begin Sleep(-1); Fx.Put('UT-X'); end;
    [Test] procedure C_ReadsWritesFails() begin if not Fx.Has('UT-X') then Fx.Put('UT-C1'); Error('C deliberate'); end;
    [Test] procedure D_Reads() begin Error('OBS %1', Fx.State('N95UT')); end;
}

// Review round 1: the only Record write after the Commit() is in the inserting test; the failed test writes none.
codeunit 52814 "N95 Write In Insert Test Only"
{
    Subtype = Test;
    var Fx: Codeunit "N95 Fx";
    [Test] procedure A_InsertsCommitsWrites() begin NumberSequence.Insert('N95WI', 1, 1); NumberSequence.Next('N95WI'); Fx.Mixed('WI-B1'); Commit(); Fx.Put('WI-B2'); end;
    [Test] procedure B_ReadsFails() begin if Fx.Has('WI-B1') then; Error('B deliberate'); end;
    [Test] procedure C_Reads() begin Error('OBS %1', Fx.State('N95WI')); end;
}

// Review round 1: an IsolatedStorage call between the insert and the Commit().
codeunit 52815 "N95 IsolatedStorage Between"
{
    Subtype = Test;
    var Fx: Codeunit "N95 Fx";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('N95IS', 1, 1); NumberSequence.Next('N95IS'); Fx.Mixed('IS-B1'); IsolatedStorage.Set('N95IS', 'x'); Commit(); end;
    [Test] procedure B_Fails() begin Fx.Put('IS-C1'); Error('B deliberate'); end;
    [Test] procedure C_Reads() begin Error('OBS %1', Fx.State('N95IS')); end;
}

// TA: card OpenEdit, GoToKey, SetValue, Close in the failed test.
codeunit 52820 "N95 TA Card Edit"
{
    Subtype = Test;
    var Fx: Codeunit "N95 Fx";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('N95TA', 1, 1); NumberSequence.Next('N95TA'); Fx.Mixed('TA-B1'); Commit(); Fx.Put('TA-B2'); end;
    [Test] procedure B_Fails() var P: TestPage "N95 Card"; begin Fx.Put('TA-C1'); P.OpenEdit(); P.GoToKey('TA-B1'); P.Description.SetValue('TAb'); P.Close(); Fx.Put('TA-C2'); Error('B deliberate'); end;
    [Test] procedure C_Reads() begin Error('OBS %1', Fx.State('N95TA')); end;
}

// TD: card OpenNew, key and description set, Close.
codeunit 52821 "N95 TD Card New"
{
    Subtype = Test;
    var Fx: Codeunit "N95 Fx";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('N95TD', 1, 1); NumberSequence.Next('N95TD'); Fx.Mixed('TD-B1'); Commit(); end;
    [Test] procedure B_Fails() var P: TestPage "N95 Card"; begin Fx.Put('TD-C1'); P.OpenNew(); P.K.SetValue('TD-P1'); P.Description.SetValue('TDb'); P.Close(); Fx.Put('TD-C2'); Error('B deliberate'); end;
    [Test] procedure C_Reads() begin Error('OBS %1', Fx.State('N95TD')); end;
}

// TF: list OpenView, GoToKey, the failure is a TestField AssertEquals.
codeunit 52822 "N95 TF List Assert"
{
    Subtype = Test;
    var Fx: Codeunit "N95 Fx";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('N95TF', 1, 1); NumberSequence.Next('N95TF'); Fx.Mixed('TF-B1'); Commit(); end;
    [Test] procedure B_Fails() var L: TestPage "N95 List"; begin Fx.Put('TF-C1'); L.OpenView(); L.GoToKey('TF-B1'); L.Description.AssertEquals('TFb'); end;
    [Test] procedure C_Reads() begin Error('OBS %1', Fx.State('N95TF')); end;
}

// TK: the failed test commits, edits on a card, takes the next number, fails on a list AssertEquals.
codeunit 52823 "N95 TK Own Commit"
{
    Subtype = Test;
    var Fx: Codeunit "N95 Fx";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('N95TK', 1, 1); NumberSequence.Next('N95TK'); Fx.Mixed('TK-B1'); Commit(); end;
    [Test] procedure B_Fails() var P: TestPage "N95 Card"; L: TestPage "N95 List"; begin Fx.Put('TK-C1'); Commit(); P.OpenEdit(); P.GoToKey('TK-B1'); P.Description.SetValue('TKb'); P.Close(); NumberSequence.Next('N95TK'); Fx.Put('TK-E'); L.OpenView(); L.GoToKey('TK-B1'); L.Description.AssertEquals('TKx'); end;
    [Test] procedure C_Reads() begin Error('OBS %1', Fx.State('N95TK')); end;
}

// TL: Trap and Page.Run of the card by its id.
codeunit 52824 "N95 TL Trap Run"
{
    Subtype = Test;
    var Fx: Codeunit "N95 Fx";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('N95TL', 1, 1); NumberSequence.Next('N95TL'); Fx.Mixed('TL-B1'); Commit(); end;
    [Test] procedure B_Fails() var P: TestPage "N95 Card"; begin Fx.Put('TL-C1'); P.Trap(); Fx.RunCard('TL-B1'); P.Description.SetValue('TLb'); P.Close(); Fx.Put('TL-C2'); Error('B deliberate'); end;
    [Test] procedure C_Reads() begin Error('OBS %1', Fx.State('N95TL')); end;
}

// TM: a card edit between the insert and the Commit().
codeunit 52825 "N95 TM Edit Between"
{
    Subtype = Test;
    var Fx: Codeunit "N95 Fx";
    [Test] procedure A_InsertsCommits() var P: TestPage "N95 Card"; begin NumberSequence.Insert('N95TM', 1, 1); NumberSequence.Next('N95TM'); Fx.Put('TM-B1'); P.OpenEdit(); P.GoToKey('TM-B1'); P.Description.SetValue('TMa'); P.Close(); Commit(); Fx.Put('TM-B2'); end;
    [Test] procedure B_Fails() begin Fx.Put('TM-C1'); Error('B deliberate'); end;
    [Test] procedure C_Reads() begin Error('OBS %1', Fx.State('N95TM')); end;
}

// TI: the TestPages in a passing test between the Commit() and the failed test.
codeunit 52826 "N95 TI Pages Pass"
{
    Subtype = Test;
    var Fx: Codeunit "N95 Fx";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('N95TI', 1, 1); NumberSequence.Next('N95TI'); Fx.Mixed('TI-B1'); Commit(); end;
    [Test] procedure B_Passes() var P: TestPage "N95 Card"; L: TestPage "N95 List"; begin Fx.Put('TI-C1'); P.OpenEdit(); P.GoToKey('TI-B1'); P.Description.SetValue('TIb'); P.Close(); L.OpenView(); L.Close(); end;
    [Test] procedure C_Fails() begin Fx.Put('TI-D1'); Error('C deliberate'); end;
    [Test] procedure D_Reads() begin Error('OBS %1', Fx.State('N95TI')); end;
}

// Neighbor: a ListPart opened as a TestPage (137140 opens a subform).
codeunit 52830 "N95 ListPart"
{
    Subtype = Test;
    var Fx: Codeunit "N95 Fx";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('N95LP', 1, 1); NumberSequence.Next('N95LP'); Fx.Mixed('LP-B1'); Commit(); end;
    [Test] procedure B_Fails() var P: TestPage "N95 Part"; begin Fx.Put('LP-C1'); P.OpenView(); P.Close(); Fx.Put('LP-C2'); Error('B deliberate'); end;
    [Test] procedure C_Reads() begin Error('OBS %1', Fx.State('N95LP')); end;
}

// Neighbor: a Worksheet page.
codeunit 52831 "N95 Worksheet"
{
    Subtype = Test;
    var Fx: Codeunit "N95 Fx";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('N95WS', 1, 1); NumberSequence.Next('N95WS'); Fx.Mixed('WS-B1'); Commit(); end;
    [Test] procedure B_Fails() var P: TestPage "N95 Worksheet"; begin Fx.Put('WS-C1'); P.OpenView(); P.Close(); Fx.Put('WS-C2'); Error('B deliberate'); end;
    [Test] procedure C_Reads() begin Error('OBS %1', Fx.State('N95WS')); end;
}

// Neighbor: a Document page.
codeunit 52832 "N95 Document"
{
    Subtype = Test;
    var Fx: Codeunit "N95 Fx";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('N95DO', 1, 1); NumberSequence.Next('N95DO'); Fx.Mixed('DO-B1'); Commit(); end;
    [Test] procedure B_Fails() var P: TestPage "N95 Document"; begin Fx.Put('DO-C1'); P.OpenView(); P.Close(); Fx.Put('DO-C2'); Error('B deliberate'); end;
    [Test] procedure C_Reads() begin Error('OBS %1', Fx.State('N95DO')); end;
}

// Neighbor: an action invoked.
codeunit 52833 "N95 Action Invoke"
{
    Subtype = Test;
    var Fx: Codeunit "N95 Fx";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('N95AI', 1, 1); NumberSequence.Next('N95AI'); Fx.Mixed('AI-B1'); Commit(); end;
    [Test] procedure B_Fails() var P: TestPage "N95 Action Card"; begin Fx.Put('AI-C1'); P.OpenEdit(); P.Act.Invoke(); P.Close(); Fx.Put('AI-C2'); Error('B deliberate'); end;
    [Test] procedure C_Reads() begin Error('OBS %1', Fx.State('N95AI')); end;
}

// Neighbor: Next on a TestPage.
codeunit 52834 "N95 TestPage Next"
{
    Subtype = Test;
    var Fx: Codeunit "N95 Fx";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('N95NX', 1, 1); NumberSequence.Next('N95NX'); Fx.Mixed('NX-B1'); Commit(); end;
    [Test] procedure B_Fails() var L: TestPage "N95 List"; begin Fx.Put('NX-C1'); L.OpenView(); if L.Next() then; L.Close(); Fx.Put('NX-C2'); Error('B deliberate'); end;
    [Test] procedure C_Reads() begin Error('OBS %1', Fx.State('N95NX')); end;
}

// Neighbor: GoToRecord on a TestPage.
codeunit 52835 "N95 TestPage GoToRecord"
{
    Subtype = Test;
    var Fx: Codeunit "N95 Fx";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('N95GT', 1, 1); NumberSequence.Next('N95GT'); Fx.Mixed('GT-B1'); Commit(); end;
    [Test] procedure B_Fails() var L: TestPage "N95 List"; R: Record "N95 Row"; begin Fx.Put('GT-C1'); R.Get('GT-B1'); L.OpenView(); L.GoToRecord(R); L.Close(); Fx.Put('GT-C2'); Error('B deliberate'); end;
    [Test] procedure C_Reads() begin Error('OBS %1', Fx.State('N95GT')); end;
}

// Neighbor: Run of a Page variable (TL and EG name the page by id).
codeunit 52836 "N95 Page Variable Run"
{
    Subtype = Test;
    var Fx: Codeunit "N95 Fx";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('N95PV', 1, 1); NumberSequence.Next('N95PV'); Fx.Mixed('PV-B1'); Commit(); end;
    [Test] [HandlerFunctions('CardClose')] procedure B_Fails() var P: Page "N95 Card"; begin Fx.Put('PV-C1'); P.Run(); Fx.Put('PV-C2'); Error('B deliberate'); end;
    [Test] procedure C_Reads() begin Error('OBS %1', Fx.State('N95PV')); end;
    [PageHandler] procedure CardClose(var P: TestPage "N95 Card") begin P.Close(); end;
}

// Neighbor: Page.RunModal by id with a handler.
codeunit 52837 "N95 Page RunModal"
{
    Subtype = Test;
    var Fx: Codeunit "N95 Fx";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('N95RM', 1, 1); NumberSequence.Next('N95RM'); Fx.Mixed('RM-B1'); Commit(); end;
    [Test] [HandlerFunctions('CardOK')] procedure B_Fails() begin Fx.Put('RM-C1'); Page.RunModal(Page::"N95 Card"); Fx.Put('RM-C2'); Error('B deliberate'); end;
    [Test] procedure C_Reads() begin Error('OBS %1', Fx.State('N95RM')); end;
    [ModalPageHandler] procedure CardOK(var P: TestPage "N95 Card") begin P.OK().Invoke(); end;
}

// Neighbor: the page's OnOpenPage writes a Record.
codeunit 52838 "N95 Page Trigger Writes"
{
    Subtype = Test;
    var Fx: Codeunit "N95 Fx";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('N95PW', 1, 1); NumberSequence.Next('N95PW'); Fx.Mixed('PW-B1'); Commit(); end;
    [Test] procedure B_Fails() var P: TestPage "N95 Writing Card"; begin Fx.Put('PW-C1'); P.OpenView(); P.Close(); Fx.Put('PW-C2'); Error('B deliberate'); end;
    [Test] procedure C_Reads() begin Error('OBS %1', Fx.State('N95PW')); end;
}

// Neighbor: the page's OnOpenPage commits.
codeunit 52839 "N95 Page Trigger Commits"
{
    Subtype = Test;
    var Fx: Codeunit "N95 Fx";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('N95PC', 1, 1); NumberSequence.Next('N95PC'); Fx.Mixed('PC-B1'); Commit(); end;
    [Test] procedure B_Fails() var P: TestPage "N95 Committing Card"; begin Fx.Put('PC-C1'); P.OpenView(); P.Close(); Fx.Put('PC-C2'); Error('B deliberate'); end;
    [Test] procedure C_Reads() begin Error('OBS %1', Fx.State('N95PC')); end;
}

// Neighbor: the failure is raised in a field's OnValidate during SetValue.
codeunit 52840 "N95 Page Trigger Raises"
{
    Subtype = Test;
    var Fx: Codeunit "N95 Fx";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('N95PR', 1, 1); NumberSequence.Next('N95PR'); Fx.Mixed('PR-B1'); Commit(); end;
    [Test] procedure B_Fails() var P: TestPage "N95 Raising Card"; begin Fx.Put('PR-C1'); P.OpenEdit(); P.GoToKey('PR-B1'); P.Description.SetValue('x'); end;
    [Test] procedure C_Reads() begin Error('OBS %1', Fx.State('N95PR')); end;
}

// Neighbor: the page's OnOpenPage reads a Record only (refused since review round 2: no cell has page code).
codeunit 52841 "N95 Page Trigger Reads"
{
    Subtype = Test;
    var Fx: Codeunit "N95 Fx";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('N95PD', 1, 1); NumberSequence.Next('N95PD'); Fx.Mixed('PD-B1'); Commit(); end;
    [Test] procedure B_Fails() var P: TestPage "N95 Reading Card"; begin Fx.Put('PD-C1'); P.OpenView(); P.Close(); Fx.Put('PD-C2'); Error('B deliberate'); end;
    [Test] procedure C_Reads() begin Error('OBS %1', Fx.State('N95PD')); end;
}

// Neighbor: a card OpenView between the insert and the Commit() (TM edits).
codeunit 52842 "N95 Stretch Card View"
{
    Subtype = Test;
    var Fx: Codeunit "N95 Fx";
    [Test] procedure A_InsertsCommits() var P: TestPage "N95 Card"; begin NumberSequence.Insert('N95SV', 1, 1); NumberSequence.Next('N95SV'); Fx.Put('SV-B1'); P.OpenView(); P.Close(); Commit(); end;
    [Test] procedure B_Fails() begin Fx.Put('SV-C1'); Error('B deliberate'); end;
    [Test] procedure C_Reads() begin Error('OBS %1', Fx.State('N95SV')); end;
}

// Neighbor: a list edit between the insert and the Commit() (TM edits a card).
codeunit 52843 "N95 Stretch List Edit"
{
    Subtype = Test;
    var Fx: Codeunit "N95 Fx";
    [Test] procedure A_InsertsCommits() var L: TestPage "N95 List"; begin NumberSequence.Insert('N95SL', 1, 1); NumberSequence.Next('N95SL'); Fx.Put('SL-B1'); L.OpenEdit(); L.GoToKey('SL-B1'); L.Description.SetValue('x'); L.Close(); Commit(); end;
    [Test] procedure B_Fails() begin Fx.Put('SL-C1'); Error('B deliberate'); end;
    [Test] procedure C_Reads() begin Error('OBS %1', Fx.State('N95SL')); end;
}

// Neighbor: a sequence that existed before the codeunit began, restarted (137302; UC restarts one made in the codeunit).
codeunit 52844 "N95 Restart Existing"
{
    Subtype = Test;
    var Fx: Codeunit "N95 Fx";
    trigger OnRun() begin if not NumberSequence.Exists('N95RX') then NumberSequence.Insert('N95RX', 1, 1); end;
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('N95RN', 1, 1); NumberSequence.Next('N95RN'); Fx.Mixed('RN-B1'); Commit(); end;
    [Test] procedure B_RestartsFails() begin Fx.Put('RN-C1'); NumberSequence.Restart('N95RX', 10); Error('B deliberate'); end;
    [Test] procedure C_Reads() begin Error('OBS %1', Fx.State('N95RN')); end;
}
