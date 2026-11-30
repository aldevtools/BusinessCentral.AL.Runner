// Neighbors of fix round 3 of assumption sequence-committed-before-failure (al-testrun isolation/failed_test.rs
// committed_after_insert): the shapes review round 2 named (X1-X8) and the shapes next to the PageHandler of SqEarlierCommit.al
// EG (H1-H3, M1-M2). Every one is refused, as on main. The last test of each codeunit reads the sequence and fails with
// what it saw.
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

table 52850 "X Raise Row"
{
    fields
    {
        field(1; K; Code[30]) { }
        field(2; Description; Text[50]) { trigger OnValidate() begin Error('table says no'); end; }
    }
    keys { key(PK; K) { Clustered = true; } }
}

table 52851 "X Commit Row"
{
    fields
    {
        field(1; K; Code[30]) { }
        field(2; Description; Text[50]) { trigger OnValidate() begin Commit(); end; }
    }
    keys { key(PK; K) { Clustered = true; } }
}

page 52850 "X Raise Card"
{
    PageType = Card;
    SourceTable = "X Raise Row";
    layout { area(Content) { field(K; Rec.K) { } field(Description; Rec.Description) { } } }
}

page 52851 "X Commit Card"
{
    PageType = Card;
    SourceTable = "X Commit Row";
    layout { area(Content) { field(K; Rec.K) { } field(Description; Rec.Description) { } } }
}

page 52852 "X Sub Card"
{
    PageType = Card;
    SourceTable = "N95 Row";
    layout { area(Content) { field(K; Rec.K) { } field(Description; Rec.Description) { } } }
}

page 52853 "X Ext Card"
{
    PageType = Card;
    SourceTable = "N95 Row";
    layout { area(Content) { field(K; Rec.K) { } field(Description; Rec.Description) { } } }
}

pageextension 52854 "X Ext Card Ext" extends "X Ext Card"
{
    trigger OnOpenPage()
    var
        R: Record "N95 Row";
    begin
        R.K := 'EXT-W';
        if R.Insert() then;
        Commit();
    end;
}

codeunit 52850 "X Subscriber"
{
    [EventSubscriber(ObjectType::Page, Page::"X Sub Card", 'OnOpenPageEvent', '', false, false)]
    local procedure CommitOnOpen()
    begin
        Commit();
    end;
}

codeunit 52851 "X Fx"
{
    procedure PutRaise(K: Text)
    var
        R: Record "X Raise Row";
    begin
        R.K := CopyStr(K, 1, 30);
        R.Insert();
    end;

    procedure PutCommit(K: Text)
    var
        R: Record "X Commit Row";
    begin
        R.K := CopyStr(K, 1, 30);
        R.Insert();
    end;

    procedure RunList()
    begin
        Page.Run(Page::"N95 List");
    end;
}

// X1: the failure is raised by the source table's field OnValidate during SetValue (no page code).
codeunit 52860 "X1 Table Trigger Raises"
{
    Subtype = Test;
    var Fx: Codeunit "N95 Fx"; X: Codeunit "X Fx";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('X1S', 1, 1); NumberSequence.Next('X1S'); Fx.Mixed('X1-B1'); X.PutRaise('X1-R'); Commit(); end;
    [Test] procedure B_Fails() var P: TestPage "X Raise Card"; begin Fx.Put('X1-C1'); P.OpenEdit(); P.GoToKey('X1-R'); P.Description.SetValue('x'); end;
    [Test] procedure C_Reads() begin Error('OBS %1', Fx.State('X1S')); end;
}

// X2: the source table's field OnValidate commits during SetValue in the failed test.
codeunit 52861 "X2 Table Trigger Commits"
{
    Subtype = Test;
    var Fx: Codeunit "N95 Fx"; X: Codeunit "X Fx";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('X2S', 1, 1); NumberSequence.Next('X2S'); Fx.Mixed('X2-B1'); X.PutCommit('X2-R'); Commit(); end;
    [Test] procedure B_Fails() var P: TestPage "X Commit Card"; begin Fx.Put('X2-C1'); P.OpenEdit(); P.GoToKey('X2-R'); P.Description.SetValue('x'); P.Close(); Fx.Put('X2-C2'); Error('B deliberate'); end;
    [Test] procedure C_Reads() begin Error('OBS %1 kept=%2', Fx.State('X2S'), Fx.Has('X2-C1')); end;
}

// X3: an event subscriber of the page's OnOpenPageEvent commits.
codeunit 52862 "X3 Page Subscriber Commits"
{
    Subtype = Test;
    var Fx: Codeunit "N95 Fx";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('X3S', 1, 1); NumberSequence.Next('X3S'); Fx.Mixed('X3-B1'); Commit(); end;
    [Test] procedure B_Fails() var P: TestPage "X Sub Card"; begin Fx.Put('X3-C1'); P.OpenView(); P.Close(); Fx.Put('X3-C2'); Error('B deliberate'); end;
    [Test] procedure C_Reads() begin Error('OBS %1 kept=%2', Fx.State('X3S'), Fx.Has('X3-C1')); end;
}

// X4: a page extension's OnOpenPage writes and commits.
codeunit 52863 "X4 Page Ext Commits"
{
    Subtype = Test;
    var Fx: Codeunit "N95 Fx";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('X4S', 1, 1); NumberSequence.Next('X4S'); Fx.Mixed('X4-B1'); Commit(); end;
    [Test] procedure B_Fails() var P: TestPage "X Ext Card"; begin Fx.Put('X4-C1'); P.OpenView(); P.Close(); Fx.Put('X4-C2'); Error('B deliberate'); end;
    [Test] procedure C_Reads() begin Error('OBS %1 kept=%2', Fx.State('X4S'), Fx.Has('EXT-W')); end;
}

// X5: Trap and Page.Run of a List page (TL traps a card).
codeunit 52864 "X5 List Trap Run"
{
    Subtype = Test;
    var Fx: Codeunit "N95 Fx"; X: Codeunit "X Fx";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('X5S', 1, 1); NumberSequence.Next('X5S'); Fx.Mixed('X5-B1'); Commit(); end;
    [Test] procedure B_Fails() var L: TestPage "N95 List"; begin Fx.Put('X5-C1'); L.Trap(); X.RunList(); L.Close(); Fx.Put('X5-C2'); Error('B deliberate'); end;
    [Test] procedure C_Reads() begin Error('OBS %1', Fx.State('X5S')); end;
}

// X6: Page.Run with a PageHandler that commits and writes (EG's handler only closes).
codeunit 52865 "X6 Handler Commits"
{
    Subtype = Test;
    var Fx: Codeunit "N95 Fx";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('X6S', 1, 1); NumberSequence.Next('X6S'); Fx.Mixed('X6-B1'); Commit(); end;
    [Test] [HandlerFunctions('CardCommit')] procedure B_Fails() begin Fx.Put('X6-C1'); Fx.RunCard('X6-B1'); Fx.Put('X6-C2'); Error('B deliberate'); end;
    [Test] procedure C_Reads() begin Error('OBS %1 kept=%2', Fx.State('X6S'), Fx.Has('X6-H')); end;
    [PageHandler] procedure CardCommit(var P: TestPage "N95 Card") begin Fx.Put('X6-H'); Commit(); P.Close(); end;
}

// X7: AssertEquals on a Card (TF asserts on a list).
codeunit 52866 "X7 Card Assert"
{
    Subtype = Test;
    var Fx: Codeunit "N95 Fx";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('X7S', 1, 1); NumberSequence.Next('X7S'); Fx.Mixed('X7-B1'); Commit(); end;
    [Test] procedure B_Fails() var P: TestPage "N95 Card"; begin Fx.Put('X7-C1'); P.OpenView(); P.GoToKey('X7-B1'); P.Description.AssertEquals('nope'); end;
    [Test] procedure C_Reads() begin Error('OBS %1', Fx.State('X7S')); end;
}

// X8: a MessageHandler that commits after the Commit(), in the failed test (no page).
codeunit 52867 "X8 Message Handler Commits"
{
    Subtype = Test;
    var Fx: Codeunit "N95 Fx";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('X8S', 1, 1); NumberSequence.Next('X8S'); Fx.Mixed('X8-B1'); Commit(); end;
    [Test] [HandlerFunctions('CommitOnMessage')] procedure B_Fails() begin Fx.Put('X8-C1'); Message('m'); Fx.Put('X8-C2'); Error('B deliberate'); end;
    [Test] procedure C_Reads() begin Error('OBS %1 kept=%2', Fx.State('X8S'), Fx.Has('X8-C1')); end;
    [MessageHandler] procedure CommitOnMessage(Msg: Text[1024]) begin Commit(); end;
}

table 52852 "X Trigger Row"
{
    fields
    {
        field(1; K; Code[30]) { }
        field(2; Description; Text[50]) { }
    }
    keys { key(PK; K) { Clustered = true; } }
    trigger OnInsert() begin Description := 'set by OnInsert'; end;
}

codeunit 52852 "X Handler Fx"
{
    procedure Nothing()
    begin
    end;

    procedure PutTriggered(K: Text)
    var
        R: Record "X Trigger Row";
    begin
        R.K := CopyStr(K, 1, 30);
        R.Insert(true);
    end;
}

codeunit 52853 "X Insert Subscriber"
{
    [EventSubscriber(ObjectType::Table, Database::"N95 Row", 'OnAfterInsertEvent', '', false, false)]
    local procedure OnAfterInsertRow(var Rec: Record "N95 Row")
    begin
        if Rec.K = 'M2-S' then
            Rec.Description := 'seen';
    end;
}

// H1: EG's PageHandler, but it calls a procedure before it closes the page.
codeunit 52870 "H1 Handler Calls Procedure"
{
    Subtype = Test;
    var Fx: Codeunit "N95 Fx"; H: Codeunit "X Handler Fx";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('H1S', 1, 1); NumberSequence.Next('H1S'); Fx.Mixed('H1-B1'); Commit(); end;
    [Test] [HandlerFunctions('CardCallClose')] procedure B_Fails() begin Fx.Put('H1-C1'); Fx.RunCard('H1-B1'); Fx.Put('H1-C2'); Error('B deliberate'); end;
    [Test] procedure C_Reads() begin Error('OBS %1', Fx.State('H1S')); end;
    [PageHandler] procedure CardCallClose(var P: TestPage "N95 Card") begin H.Nothing(); P.Close(); end;
}

// H2: EG's PageHandler, but it sets a field value before it closes the page.
codeunit 52871 "H2 Handler Sets Value"
{
    Subtype = Test;
    var Fx: Codeunit "N95 Fx";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('H2S', 1, 1); NumberSequence.Next('H2S'); Fx.Mixed('H2-B1'); Commit(); end;
    [Test] [HandlerFunctions('CardSetClose')] procedure B_Fails() begin Fx.Put('H2-C1'); Fx.RunCard('H2-B1'); Fx.Put('H2-C2'); Error('B deliberate'); end;
    [Test] procedure C_Reads() begin Error('OBS %1', Fx.State('H2S')); end;
    [PageHandler] procedure CardSetClose(var P: TestPage "N95 Card") begin P.Description.SetValue('H2h'); P.Close(); end;
}

// H3: the failure is raised in the PageHandler.
codeunit 52872 "H3 Handler Raises"
{
    Subtype = Test;
    var Fx: Codeunit "N95 Fx";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('H3S', 1, 1); NumberSequence.Next('H3S'); Fx.Mixed('H3-B1'); Commit(); end;
    [Test] [HandlerFunctions('CardRaise')] procedure B_Fails() begin Fx.Put('H3-C1'); Fx.RunCard('H3-B1'); end;
    [Test] procedure C_Reads() begin Error('OBS %1', Fx.State('H3S')); end;
    [PageHandler] procedure CardRaise(var P: TestPage "N95 Card") begin Error('handler says no'); end;
}

// M1: a table's OnInsert trigger runs between the insert and the Commit().
codeunit 52873 "M1 Table Trigger In Stretch"
{
    Subtype = Test;
    var Fx: Codeunit "N95 Fx"; H: Codeunit "X Handler Fx";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('M1S', 1, 1); NumberSequence.Next('M1S'); Fx.Mixed('M1-B1'); H.PutTriggered('M1-T'); Commit(); end;
    [Test] procedure B_Fails() begin Fx.Put('M1-C1'); Error('B deliberate'); end;
    [Test] procedure C_Reads() begin Error('OBS %1', Fx.State('M1S')); end;
}

// M2: an event subscriber of the table's OnAfterInsertEvent runs between the insert and the Commit().
codeunit 52874 "M2 Subscriber In Stretch"
{
    Subtype = Test;
    var Fx: Codeunit "N95 Fx";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('M2S', 1, 1); NumberSequence.Next('M2S'); Fx.Mixed('M2-B1'); Fx.Put('M2-S'); Commit(); end;
    [Test] procedure B_Fails() begin Fx.Put('M2-C1'); Error('B deliberate'); end;
    [Test] procedure C_Reads() begin Error('OBS %1', Fx.State('M2S')); end;
}

// M3: a passing test between the Commit() and the failed test runs a table trigger.
codeunit 52875 "M3 Trigger In Middle Test"
{
    Subtype = Test;
    var Fx: Codeunit "N95 Fx"; H: Codeunit "X Handler Fx";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('M3S', 1, 1); NumberSequence.Next('M3S'); Fx.Mixed('M3-B1'); Commit(); end;
    [Test] procedure B_Triggers() begin H.PutTriggered('M3-T'); end;
    [Test] procedure C_Fails() begin Fx.Put('M3-C1'); Error('C deliberate'); end;
    [Test] procedure D_Reads() begin Error('OBS %1', Fx.State('M3S')); end;
}
