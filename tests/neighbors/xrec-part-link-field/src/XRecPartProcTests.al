// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-table-ext-object
// Scope: in-scope
// Fixtures used: Probe Observer (69160); objects of XRecPartProcObjects.al and XRecPartHostMoveObjects.al.
// Probe (al-runner issue 6924): what xRec a procedure sees that the insert and modify triggers of a table extension call on a row a list part writes, once
// called as QxpXRec() and once as Rec.QxpXRec(), with the part in a Card page and in a Document page.
// Area (one test per cell):
//   call form: unqualified (ProcCall), on Rec (RecProcCall);
//   host page: Card, Document;
//   part: no property (Plain); AutoSplitKey (Split); DelayedInsert with CurrPage.Update(true) in the OnValidate of the Comment control (Update); DelayedInsert
//   with a page variable control, CurrPage.Update(true), and an OnInsertRecord that sets the line number (Var). Each part has OnInsertRecord and OnModifyRecord.
//   rows in the part: 0; 2, with New() called on the first one or on the last one.
//   Without a page: Insert(true) and Modify(true) in the test, both call forms.
//   InsertXRec_DocumentHost_*: the cells of the plain and DelayedInsert parts of XRecPartKeyLinkTests.al (corpus pull request 2769, Card host) with a Document
//   host, on the table of this file; those call the procedure unqualified.
// Observed: the log lines (l1, l2, ...) with a line #new, #line, #comment, #again, #close or #code after a step. IB, I, IA, MB, M, MA are the triggers
//   OnBeforeInsert, OnInsert, OnAfterInsert, OnBeforeModify, OnModify, OnAfterModify; IR and MR are OnInsertRecord and OnModifyRecord of the page; r= is Rec,
//   x= is xRec in the trigger, p= is xRec in the called procedure (No.|Line No.|Comment). stored: the rows in the table.
//   ModifyXRec_*: the row changed on a Card and on a List page of its own, both call forms.
//   HostWalkXRec_*: GoToKey and GoToRecord of the host over host rows with (Rows) and without (None) part rows, three part rows (10000, 20000, 25000)
//   each, from the first, the second or the last host row to a host row without part rows, or with them (ToRows); then New() on the part.
// Results (BC 28.5):
//   - After a walk to a host row without part rows, New() and the insert read the first part row of the last host row with part rows on the way.
//   - In every insert and modify trigger both call forms read the xRec that the trigger reads.
//   - A Card host and a Document host give the same log in every cell that has both.
// BC versions: 27, 28, 29

codeunit 82726 "TBL QXP Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        QxpLog: Codeunit "TBL QXP Log";

    local procedure Initialize(TwoRows: Boolean; OtherHostRow: Boolean; Qualified: Boolean)
    var
        Head: Record "TBL QXP Head";
        QxpLine: Record "TBL QXP Line";
    begin
        QxpLine.DeleteAll(false);
        Head.DeleteAll(false);
        SeedHead('XPJ');
        SeedHead('XPK');
        if TwoRows then begin
            Seed('XPK', 10000, 'ONE');
            Seed('XPK', 20000, 'TWO');
        end;
        if OtherHostRow then
            Seed('XPJ', 10000, 'OTHER');
        QxpLog.SetQualified(Qualified);
        QxpLog.Reset();
    end;

    local procedure SeedHead(CodeValue: Code[10])
    var
        Head: Record "TBL QXP Head";
    begin
        if Head.Get(CodeValue) then
            exit;
        Head.Init();
        Head.Code := CodeValue;
        Head.Insert(false);
    end;

    local procedure Seed(HeadCode: Code[10]; LineNo: Integer; CommentText: Text[80])
    var
        QxpLine: Record "TBL QXP Line";
    begin
        QxpLine.Init();
        QxpLine.Kind := QxpLine.Kind::Shown;
        QxpLine."No." := HeadCode;
        QxpLine."Line No." := LineNo;
        QxpLine.Comment := CommentText;
        QxpLine.Insert(false);
    end;

    local procedure ObserveAll(var Observer: Codeunit "Probe Observer")
    var
        QxpLine: Record "TBL QXP Line";
        Stored: Text;
        i: Integer;
    begin
        for i := 1 to QxpLog.Count() do
            Observer.Observe('l' + Format(i), QxpLog.Line(i));
        if QxpLine.FindSet() then
            repeat
                Stored += QxpLog.Row(QxpLine) + ' ';
            until QxpLine.Next() = 0;
        Observer.Observe('stored', Stored.TrimEnd());
    end;

    local procedure RunPlainCard(var Observer: Codeunit "Probe Observer"; Rows: Text; Qualified: Boolean)
    var
        Host: TestPage "TBL QXP Plain Card";
    begin
        Initialize(Rows <> '0', false, Qualified);
        Host.OpenEdit();
        Host.GoToKey('XPK');
        case Rows of
            'First':
                Host.Lines.First();
            'Last':
                Host.Lines.Last();
        end;
        QxpLog.Reset();
        Host.Lines.New();
        QxpLog.Step('new');
        Host.Lines.LineF.SetValue(30000);
        QxpLog.Step('line');
        Host.Lines.CommentF.SetValue('PAGE');
        QxpLog.Step('comment');
        Host.Lines.CommentF.SetValue('AGAIN');
        QxpLog.Step('again');
        Host.Close();
        QxpLog.Step('close');
        ObserveAll(Observer);
    end;

    local procedure RunPlainDocument(var Observer: Codeunit "Probe Observer"; Rows: Text; Qualified: Boolean)
    var
        Host: TestPage "TBL QXP Plain Document";
    begin
        Initialize(Rows <> '0', false, Qualified);
        Host.OpenEdit();
        Host.GoToKey('XPK');
        case Rows of
            'First':
                Host.Lines.First();
            'Last':
                Host.Lines.Last();
        end;
        QxpLog.Reset();
        Host.Lines.New();
        QxpLog.Step('new');
        Host.Lines.LineF.SetValue(30000);
        QxpLog.Step('line');
        Host.Lines.CommentF.SetValue('PAGE');
        QxpLog.Step('comment');
        Host.Lines.CommentF.SetValue('AGAIN');
        QxpLog.Step('again');
        Host.Close();
        QxpLog.Step('close');
        ObserveAll(Observer);
    end;

    local procedure RunSplitCard(var Observer: Codeunit "Probe Observer"; Rows: Text; Qualified: Boolean)
    var
        Host: TestPage "TBL QXP Split Card";
    begin
        Initialize(Rows <> '0', false, Qualified);
        Host.OpenEdit();
        Host.GoToKey('XPK');
        case Rows of
            'First':
                Host.Lines.First();
            'Last':
                Host.Lines.Last();
        end;
        QxpLog.Reset();
        Host.Lines.New();
        QxpLog.Step('new');
        Host.Lines.CommentF.SetValue('PAGE');
        QxpLog.Step('comment');
        Host.Lines.CommentF.SetValue('AGAIN');
        QxpLog.Step('again');
        Host.Close();
        QxpLog.Step('close');
        ObserveAll(Observer);
    end;

    local procedure RunSplitDocument(var Observer: Codeunit "Probe Observer"; Rows: Text; Qualified: Boolean)
    var
        Host: TestPage "TBL QXP Split Document";
    begin
        Initialize(Rows <> '0', false, Qualified);
        Host.OpenEdit();
        Host.GoToKey('XPK');
        case Rows of
            'First':
                Host.Lines.First();
            'Last':
                Host.Lines.Last();
        end;
        QxpLog.Reset();
        Host.Lines.New();
        QxpLog.Step('new');
        Host.Lines.CommentF.SetValue('PAGE');
        QxpLog.Step('comment');
        Host.Lines.CommentF.SetValue('AGAIN');
        QxpLog.Step('again');
        Host.Close();
        QxpLog.Step('close');
        ObserveAll(Observer);
    end;

    local procedure RunUpdateCard(var Observer: Codeunit "Probe Observer"; Rows: Text; Qualified: Boolean)
    var
        Host: TestPage "TBL QXP Update Card";
    begin
        Initialize(Rows <> '0', false, Qualified);
        Host.OpenEdit();
        Host.GoToKey('XPK');
        case Rows of
            'First':
                Host.Lines.First();
            'Last':
                Host.Lines.Last();
        end;
        QxpLog.Reset();
        Host.Lines.New();
        QxpLog.Step('new');
        Host.Lines.LineF.SetValue(30000);
        QxpLog.Step('line');
        Host.Lines.CommentF.SetValue('PAGE');
        QxpLog.Step('comment');
        Host.Lines.CommentF.SetValue('AGAIN');
        QxpLog.Step('again');
        Host.Close();
        QxpLog.Step('close');
        ObserveAll(Observer);
    end;

    local procedure RunUpdateDocument(var Observer: Codeunit "Probe Observer"; Rows: Text; Qualified: Boolean)
    var
        Host: TestPage "TBL QXP Update Document";
    begin
        Initialize(Rows <> '0', false, Qualified);
        Host.OpenEdit();
        Host.GoToKey('XPK');
        case Rows of
            'First':
                Host.Lines.First();
            'Last':
                Host.Lines.Last();
        end;
        QxpLog.Reset();
        Host.Lines.New();
        QxpLog.Step('new');
        Host.Lines.LineF.SetValue(30000);
        QxpLog.Step('line');
        Host.Lines.CommentF.SetValue('PAGE');
        QxpLog.Step('comment');
        Host.Lines.CommentF.SetValue('AGAIN');
        QxpLog.Step('again');
        Host.Close();
        QxpLog.Step('close');
        ObserveAll(Observer);
    end;

    local procedure RunVarCard(var Observer: Codeunit "Probe Observer"; Rows: Text; Qualified: Boolean)
    var
        Host: TestPage "TBL QXP Var Card";
    begin
        Initialize(Rows <> '0', false, Qualified);
        Host.OpenEdit();
        Host.GoToKey('XPK');
        case Rows of
            'First':
                Host.Lines.First();
            'Last':
                Host.Lines.Last();
        end;
        QxpLog.Reset();
        Host.Lines.New();
        QxpLog.Step('new');
        Host.Lines.CommentF.SetValue('PAGE');
        QxpLog.Step('comment');
        Host.Lines.CommentF.SetValue('AGAIN');
        QxpLog.Step('again');
        Host.Close();
        QxpLog.Step('close');
        ObserveAll(Observer);
    end;

    local procedure RunVarDocument(var Observer: Codeunit "Probe Observer"; Rows: Text; Qualified: Boolean)
    var
        Host: TestPage "TBL QXP Var Document";
    begin
        Initialize(Rows <> '0', false, Qualified);
        Host.OpenEdit();
        Host.GoToKey('XPK');
        case Rows of
            'First':
                Host.Lines.First();
            'Last':
                Host.Lines.Last();
        end;
        QxpLog.Reset();
        Host.Lines.New();
        QxpLog.Step('new');
        Host.Lines.CommentF.SetValue('PAGE');
        QxpLog.Step('comment');
        Host.Lines.CommentF.SetValue('AGAIN');
        QxpLog.Step('again');
        Host.Close();
        QxpLog.Step('close');
        ObserveAll(Observer);
    end;

    [Test]
    procedure InsertModifyXRec_ProcCall_CodeWithoutPage()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize(true, false, false);
        RunCode();
        ObserveAll(Observer);
        Observer.Expect('l1', 'IB,I,IA r=XPK|30000|CODE x=XPK|30000|CODE p=XPK|30000|CODE');
        Observer.Expect('l2', 'MB,M,MA r=XPK|30000|CODE2 x=XPK|30000|CODE2 p=XPK|30000|CODE2');
        Observer.Expect('l3', '#code');
        Observer.Expect('stored', 'XPK|10000|ONE XPK|20000|TWO XPK|30000|CODE2');
        Observer.Verify();
    end;

    [Test]
    procedure InsertModifyXRec_ProcCall_CardHost_Plain_0Rows()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunPlainCard(Observer, '0', false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IR r=XPK|30000| x=XPK|0|');
        Observer.Expect('l4', 'IB,I,IA r=XPK|30000| x=XPK|0| p=XPK|0|');
        Observer.Expect('l5', '#comment');
        Observer.Expect('l6', '#again');
        Observer.Expect('l7', 'MR r=XPK|30000|AGAIN x=XPK|30000|');
        Observer.Expect('l8', 'MB,M,MA r=XPK|30000|AGAIN x=XPK|30000| p=XPK|30000|');
        Observer.Expect('l9', '#close');
        Observer.Expect('stored', 'XPK|30000|AGAIN');
        Observer.Verify();
    end;

    [Test]
    procedure InsertModifyXRec_ProcCall_CardHost_Plain_First()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunPlainCard(Observer, 'First', false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IR r=XPK|30000| x=XPK|10000|ONE');
        Observer.Expect('l4', 'IB,I,IA r=XPK|30000| x=XPK|10000|ONE p=XPK|10000|ONE');
        Observer.Expect('l5', '#comment');
        Observer.Expect('l6', '#again');
        Observer.Expect('l7', 'MR r=XPK|30000|AGAIN x=XPK|30000|');
        Observer.Expect('l8', 'MB,M,MA r=XPK|30000|AGAIN x=XPK|30000| p=XPK|30000|');
        Observer.Expect('l9', '#close');
        Observer.Expect('stored', 'XPK|10000|ONE XPK|20000|TWO XPK|30000|AGAIN');
        Observer.Verify();
    end;

    [Test]
    procedure InsertModifyXRec_ProcCall_CardHost_Plain_Last()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunPlainCard(Observer, 'Last', false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IR r=XPK|30000| x=XPK|20000|TWO');
        Observer.Expect('l4', 'IB,I,IA r=XPK|30000| x=XPK|20000|TWO p=XPK|20000|TWO');
        Observer.Expect('l5', '#comment');
        Observer.Expect('l6', '#again');
        Observer.Expect('l7', 'MR r=XPK|30000|AGAIN x=XPK|30000|');
        Observer.Expect('l8', 'MB,M,MA r=XPK|30000|AGAIN x=XPK|30000| p=XPK|30000|');
        Observer.Expect('l9', '#close');
        Observer.Expect('stored', 'XPK|10000|ONE XPK|20000|TWO XPK|30000|AGAIN');
        Observer.Verify();
    end;

    [Test]
    procedure InsertModifyXRec_ProcCall_DocumentHost_Plain_0Rows()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunPlainDocument(Observer, '0', false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IR r=XPK|30000| x=XPK|0|');
        Observer.Expect('l4', 'IB,I,IA r=XPK|30000| x=XPK|0| p=XPK|0|');
        Observer.Expect('l5', '#comment');
        Observer.Expect('l6', '#again');
        Observer.Expect('l7', 'MR r=XPK|30000|AGAIN x=XPK|30000|');
        Observer.Expect('l8', 'MB,M,MA r=XPK|30000|AGAIN x=XPK|30000| p=XPK|30000|');
        Observer.Expect('l9', '#close');
        Observer.Expect('stored', 'XPK|30000|AGAIN');
        Observer.Verify();
    end;

    [Test]
    procedure InsertModifyXRec_ProcCall_DocumentHost_Plain_First()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunPlainDocument(Observer, 'First', false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IR r=XPK|30000| x=XPK|10000|ONE');
        Observer.Expect('l4', 'IB,I,IA r=XPK|30000| x=XPK|10000|ONE p=XPK|10000|ONE');
        Observer.Expect('l5', '#comment');
        Observer.Expect('l6', '#again');
        Observer.Expect('l7', 'MR r=XPK|30000|AGAIN x=XPK|30000|');
        Observer.Expect('l8', 'MB,M,MA r=XPK|30000|AGAIN x=XPK|30000| p=XPK|30000|');
        Observer.Expect('l9', '#close');
        Observer.Expect('stored', 'XPK|10000|ONE XPK|20000|TWO XPK|30000|AGAIN');
        Observer.Verify();
    end;

    [Test]
    procedure InsertModifyXRec_ProcCall_DocumentHost_Plain_Last()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunPlainDocument(Observer, 'Last', false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IR r=XPK|30000| x=XPK|20000|TWO');
        Observer.Expect('l4', 'IB,I,IA r=XPK|30000| x=XPK|20000|TWO p=XPK|20000|TWO');
        Observer.Expect('l5', '#comment');
        Observer.Expect('l6', '#again');
        Observer.Expect('l7', 'MR r=XPK|30000|AGAIN x=XPK|30000|');
        Observer.Expect('l8', 'MB,M,MA r=XPK|30000|AGAIN x=XPK|30000| p=XPK|30000|');
        Observer.Expect('l9', '#close');
        Observer.Expect('stored', 'XPK|10000|ONE XPK|20000|TWO XPK|30000|AGAIN');
        Observer.Verify();
    end;

    [Test]
    procedure InsertModifyXRec_ProcCall_CardHost_Split_0Rows()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunSplitCard(Observer, '0', false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#comment');
        Observer.Expect('l3', '#again');
        Observer.Expect('l4', 'IR r=XPK|20000|AGAIN x=XPK|0|');
        Observer.Expect('l5', 'IB,I,IA r=XPK|20000|AGAIN x=XPK|0| p=XPK|0|');
        Observer.Expect('l6', '#close');
        Observer.Expect('stored', 'XPK|20000|AGAIN');
        Observer.Verify();
    end;

    [Test]
    procedure InsertModifyXRec_ProcCall_CardHost_Split_First()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunSplitCard(Observer, 'First', false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#comment');
        Observer.Expect('l3', '#again');
        Observer.Expect('l4', 'IR r=XPK|15000|AGAIN x=XPK|10000|ONE');
        Observer.Expect('l5', 'IB,I,IA r=XPK|15000|AGAIN x=XPK|10000|ONE p=XPK|10000|ONE');
        Observer.Expect('l6', '#close');
        Observer.Expect('stored', 'XPK|10000|ONE XPK|15000|AGAIN XPK|20000|TWO');
        Observer.Verify();
    end;

    [Test]
    procedure InsertModifyXRec_ProcCall_CardHost_Split_Last()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunSplitCard(Observer, 'Last', false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#comment');
        Observer.Expect('l3', '#again');
        Observer.Expect('l4', 'IR r=XPK|30000|AGAIN x=XPK|20000|TWO');
        Observer.Expect('l5', 'IB,I,IA r=XPK|30000|AGAIN x=XPK|20000|TWO p=XPK|20000|TWO');
        Observer.Expect('l6', '#close');
        Observer.Expect('stored', 'XPK|10000|ONE XPK|20000|TWO XPK|30000|AGAIN');
        Observer.Verify();
    end;

    [Test]
    procedure InsertModifyXRec_ProcCall_DocumentHost_Split_0Rows()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunSplitDocument(Observer, '0', false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#comment');
        Observer.Expect('l3', '#again');
        Observer.Expect('l4', 'IR r=XPK|20000|AGAIN x=XPK|0|');
        Observer.Expect('l5', 'IB,I,IA r=XPK|20000|AGAIN x=XPK|0| p=XPK|0|');
        Observer.Expect('l6', '#close');
        Observer.Expect('stored', 'XPK|20000|AGAIN');
        Observer.Verify();
    end;

    [Test]
    procedure InsertModifyXRec_ProcCall_DocumentHost_Split_First()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunSplitDocument(Observer, 'First', false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#comment');
        Observer.Expect('l3', '#again');
        Observer.Expect('l4', 'IR r=XPK|15000|AGAIN x=XPK|10000|ONE');
        Observer.Expect('l5', 'IB,I,IA r=XPK|15000|AGAIN x=XPK|10000|ONE p=XPK|10000|ONE');
        Observer.Expect('l6', '#close');
        Observer.Expect('stored', 'XPK|10000|ONE XPK|15000|AGAIN XPK|20000|TWO');
        Observer.Verify();
    end;

    [Test]
    procedure InsertModifyXRec_ProcCall_DocumentHost_Split_Last()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunSplitDocument(Observer, 'Last', false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#comment');
        Observer.Expect('l3', '#again');
        Observer.Expect('l4', 'IR r=XPK|30000|AGAIN x=XPK|20000|TWO');
        Observer.Expect('l5', 'IB,I,IA r=XPK|30000|AGAIN x=XPK|20000|TWO p=XPK|20000|TWO');
        Observer.Expect('l6', '#close');
        Observer.Expect('stored', 'XPK|10000|ONE XPK|20000|TWO XPK|30000|AGAIN');
        Observer.Verify();
    end;

    [Test]
    procedure InsertModifyXRec_ProcCall_CardHost_Update_0Rows()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunUpdateCard(Observer, '0', false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IR r=XPK|30000|PAGE x=XPK|30000|');
        Observer.Expect('l4', 'IB,I,IA r=XPK|30000|PAGE x=XPK|30000| p=XPK|30000|');
        Observer.Expect('l5', '#comment');
        Observer.Expect('l6', 'MR r=XPK|30000|AGAIN x=XPK|30000|PAGE');
        Observer.Expect('l7', 'MB,M,MA r=XPK|30000|AGAIN x=XPK|30000|PAGE p=XPK|30000|PAGE');
        Observer.Expect('l8', '#again');
        Observer.Expect('l9', '#close');
        Observer.Expect('stored', 'XPK|30000|AGAIN');
        Observer.Verify();
    end;

    [Test]
    procedure InsertModifyXRec_ProcCall_CardHost_Update_First()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunUpdateCard(Observer, 'First', false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IR r=XPK|30000|PAGE x=XPK|30000|');
        Observer.Expect('l4', 'IB,I,IA r=XPK|30000|PAGE x=XPK|30000| p=XPK|30000|');
        Observer.Expect('l5', '#comment');
        Observer.Expect('l6', 'MR r=XPK|30000|AGAIN x=XPK|30000|PAGE');
        Observer.Expect('l7', 'MB,M,MA r=XPK|30000|AGAIN x=XPK|30000|PAGE p=XPK|30000|PAGE');
        Observer.Expect('l8', '#again');
        Observer.Expect('l9', '#close');
        Observer.Expect('stored', 'XPK|10000|ONE XPK|20000|TWO XPK|30000|AGAIN');
        Observer.Verify();
    end;

    [Test]
    procedure InsertModifyXRec_ProcCall_CardHost_Update_Last()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunUpdateCard(Observer, 'Last', false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IR r=XPK|30000|PAGE x=XPK|30000|');
        Observer.Expect('l4', 'IB,I,IA r=XPK|30000|PAGE x=XPK|30000| p=XPK|30000|');
        Observer.Expect('l5', '#comment');
        Observer.Expect('l6', 'MR r=XPK|30000|AGAIN x=XPK|30000|PAGE');
        Observer.Expect('l7', 'MB,M,MA r=XPK|30000|AGAIN x=XPK|30000|PAGE p=XPK|30000|PAGE');
        Observer.Expect('l8', '#again');
        Observer.Expect('l9', '#close');
        Observer.Expect('stored', 'XPK|10000|ONE XPK|20000|TWO XPK|30000|AGAIN');
        Observer.Verify();
    end;

    [Test]
    procedure InsertModifyXRec_ProcCall_DocumentHost_Update_0Rows()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunUpdateDocument(Observer, '0', false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IR r=XPK|30000|PAGE x=XPK|30000|');
        Observer.Expect('l4', 'IB,I,IA r=XPK|30000|PAGE x=XPK|30000| p=XPK|30000|');
        Observer.Expect('l5', '#comment');
        Observer.Expect('l6', 'MR r=XPK|30000|AGAIN x=XPK|30000|PAGE');
        Observer.Expect('l7', 'MB,M,MA r=XPK|30000|AGAIN x=XPK|30000|PAGE p=XPK|30000|PAGE');
        Observer.Expect('l8', '#again');
        Observer.Expect('l9', '#close');
        Observer.Expect('stored', 'XPK|30000|AGAIN');
        Observer.Verify();
    end;

    [Test]
    procedure InsertModifyXRec_ProcCall_DocumentHost_Update_First()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunUpdateDocument(Observer, 'First', false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IR r=XPK|30000|PAGE x=XPK|30000|');
        Observer.Expect('l4', 'IB,I,IA r=XPK|30000|PAGE x=XPK|30000| p=XPK|30000|');
        Observer.Expect('l5', '#comment');
        Observer.Expect('l6', 'MR r=XPK|30000|AGAIN x=XPK|30000|PAGE');
        Observer.Expect('l7', 'MB,M,MA r=XPK|30000|AGAIN x=XPK|30000|PAGE p=XPK|30000|PAGE');
        Observer.Expect('l8', '#again');
        Observer.Expect('l9', '#close');
        Observer.Expect('stored', 'XPK|10000|ONE XPK|20000|TWO XPK|30000|AGAIN');
        Observer.Verify();
    end;

    [Test]
    procedure InsertModifyXRec_ProcCall_DocumentHost_Update_Last()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunUpdateDocument(Observer, 'Last', false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IR r=XPK|30000|PAGE x=XPK|30000|');
        Observer.Expect('l4', 'IB,I,IA r=XPK|30000|PAGE x=XPK|30000| p=XPK|30000|');
        Observer.Expect('l5', '#comment');
        Observer.Expect('l6', 'MR r=XPK|30000|AGAIN x=XPK|30000|PAGE');
        Observer.Expect('l7', 'MB,M,MA r=XPK|30000|AGAIN x=XPK|30000|PAGE p=XPK|30000|PAGE');
        Observer.Expect('l8', '#again');
        Observer.Expect('l9', '#close');
        Observer.Expect('stored', 'XPK|10000|ONE XPK|20000|TWO XPK|30000|AGAIN');
        Observer.Verify();
    end;

    [Test]
    procedure InsertModifyXRec_ProcCall_CardHost_Var_0Rows()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunVarCard(Observer, '0', false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', 'IR r=XPK|0|PAGE x=XPK|0|');
        Observer.Expect('l3', 'IB,I,IA r=XPK|10000|PAGE x=XPK|0| p=XPK|0|');
        Observer.Expect('l4', '#comment');
        Observer.Expect('l5', 'MR r=XPK|10000|AGAIN x=XPK|10000|PAGE');
        Observer.Expect('l6', 'MB,M,MA r=XPK|10000|AGAIN x=XPK|10000|PAGE p=XPK|10000|PAGE');
        Observer.Expect('l7', '#again');
        Observer.Expect('l8', '#close');
        Observer.Expect('stored', 'XPK|10000|AGAIN');
        Observer.Verify();
    end;

    [Test]
    procedure InsertModifyXRec_ProcCall_CardHost_Var_First()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunVarCard(Observer, 'First', false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', 'IR r=XPK|0|PAGE x=XPK|0|');
        Observer.Expect('l3', 'IB,I,IA r=XPK|30000|PAGE x=XPK|0| p=XPK|0|');
        Observer.Expect('l4', '#comment');
        Observer.Expect('l5', 'MR r=XPK|30000|AGAIN x=XPK|30000|PAGE');
        Observer.Expect('l6', 'MB,M,MA r=XPK|30000|AGAIN x=XPK|30000|PAGE p=XPK|30000|PAGE');
        Observer.Expect('l7', '#again');
        Observer.Expect('l8', '#close');
        Observer.Expect('stored', 'XPK|10000|ONE XPK|20000|TWO XPK|30000|AGAIN');
        Observer.Verify();
    end;

    [Test]
    procedure InsertModifyXRec_ProcCall_CardHost_Var_Last()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunVarCard(Observer, 'Last', false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', 'IR r=XPK|0|PAGE x=XPK|0|');
        Observer.Expect('l3', 'IB,I,IA r=XPK|30000|PAGE x=XPK|0| p=XPK|0|');
        Observer.Expect('l4', '#comment');
        Observer.Expect('l5', 'MR r=XPK|30000|AGAIN x=XPK|30000|PAGE');
        Observer.Expect('l6', 'MB,M,MA r=XPK|30000|AGAIN x=XPK|30000|PAGE p=XPK|30000|PAGE');
        Observer.Expect('l7', '#again');
        Observer.Expect('l8', '#close');
        Observer.Expect('stored', 'XPK|10000|ONE XPK|20000|TWO XPK|30000|AGAIN');
        Observer.Verify();
    end;

    [Test]
    procedure InsertModifyXRec_ProcCall_DocumentHost_Var_0Rows()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunVarDocument(Observer, '0', false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', 'IR r=XPK|0|PAGE x=XPK|0|');
        Observer.Expect('l3', 'IB,I,IA r=XPK|10000|PAGE x=XPK|0| p=XPK|0|');
        Observer.Expect('l4', '#comment');
        Observer.Expect('l5', 'MR r=XPK|10000|AGAIN x=XPK|10000|PAGE');
        Observer.Expect('l6', 'MB,M,MA r=XPK|10000|AGAIN x=XPK|10000|PAGE p=XPK|10000|PAGE');
        Observer.Expect('l7', '#again');
        Observer.Expect('l8', '#close');
        Observer.Expect('stored', 'XPK|10000|AGAIN');
        Observer.Verify();
    end;

    [Test]
    procedure InsertModifyXRec_ProcCall_DocumentHost_Var_First()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunVarDocument(Observer, 'First', false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', 'IR r=XPK|0|PAGE x=XPK|0|');
        Observer.Expect('l3', 'IB,I,IA r=XPK|30000|PAGE x=XPK|0| p=XPK|0|');
        Observer.Expect('l4', '#comment');
        Observer.Expect('l5', 'MR r=XPK|30000|AGAIN x=XPK|30000|PAGE');
        Observer.Expect('l6', 'MB,M,MA r=XPK|30000|AGAIN x=XPK|30000|PAGE p=XPK|30000|PAGE');
        Observer.Expect('l7', '#again');
        Observer.Expect('l8', '#close');
        Observer.Expect('stored', 'XPK|10000|ONE XPK|20000|TWO XPK|30000|AGAIN');
        Observer.Verify();
    end;

    [Test]
    procedure InsertModifyXRec_ProcCall_DocumentHost_Var_Last()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunVarDocument(Observer, 'Last', false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', 'IR r=XPK|0|PAGE x=XPK|0|');
        Observer.Expect('l3', 'IB,I,IA r=XPK|30000|PAGE x=XPK|0| p=XPK|0|');
        Observer.Expect('l4', '#comment');
        Observer.Expect('l5', 'MR r=XPK|30000|AGAIN x=XPK|30000|PAGE');
        Observer.Expect('l6', 'MB,M,MA r=XPK|30000|AGAIN x=XPK|30000|PAGE p=XPK|30000|PAGE');
        Observer.Expect('l7', '#again');
        Observer.Expect('l8', '#close');
        Observer.Expect('stored', 'XPK|10000|ONE XPK|20000|TWO XPK|30000|AGAIN');
        Observer.Verify();
    end;

    [Test]
    procedure InsertModifyXRec_RecProcCall_CodeWithoutPage()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize(true, false, true);
        RunCode();
        ObserveAll(Observer);
        Observer.Expect('l1', 'IB,I,IA r=XPK|30000|CODE x=XPK|30000|CODE p=XPK|30000|CODE');
        Observer.Expect('l2', 'MB,M,MA r=XPK|30000|CODE2 x=XPK|30000|CODE2 p=XPK|30000|CODE2');
        Observer.Expect('l3', '#code');
        Observer.Expect('stored', 'XPK|10000|ONE XPK|20000|TWO XPK|30000|CODE2');
        Observer.Verify();
    end;

    [Test]
    procedure InsertModifyXRec_RecProcCall_CardHost_Plain_0Rows()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunPlainCard(Observer, '0', true);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IR r=XPK|30000| x=XPK|0|');
        Observer.Expect('l4', 'IB,I,IA r=XPK|30000| x=XPK|0| p=XPK|0|');
        Observer.Expect('l5', '#comment');
        Observer.Expect('l6', '#again');
        Observer.Expect('l7', 'MR r=XPK|30000|AGAIN x=XPK|30000|');
        Observer.Expect('l8', 'MB,M,MA r=XPK|30000|AGAIN x=XPK|30000| p=XPK|30000|');
        Observer.Expect('l9', '#close');
        Observer.Expect('stored', 'XPK|30000|AGAIN');
        Observer.Verify();
    end;

    [Test]
    procedure InsertModifyXRec_RecProcCall_CardHost_Plain_First()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunPlainCard(Observer, 'First', true);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IR r=XPK|30000| x=XPK|10000|ONE');
        Observer.Expect('l4', 'IB,I,IA r=XPK|30000| x=XPK|10000|ONE p=XPK|10000|ONE');
        Observer.Expect('l5', '#comment');
        Observer.Expect('l6', '#again');
        Observer.Expect('l7', 'MR r=XPK|30000|AGAIN x=XPK|30000|');
        Observer.Expect('l8', 'MB,M,MA r=XPK|30000|AGAIN x=XPK|30000| p=XPK|30000|');
        Observer.Expect('l9', '#close');
        Observer.Expect('stored', 'XPK|10000|ONE XPK|20000|TWO XPK|30000|AGAIN');
        Observer.Verify();
    end;

    [Test]
    procedure InsertModifyXRec_RecProcCall_CardHost_Plain_Last()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunPlainCard(Observer, 'Last', true);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IR r=XPK|30000| x=XPK|20000|TWO');
        Observer.Expect('l4', 'IB,I,IA r=XPK|30000| x=XPK|20000|TWO p=XPK|20000|TWO');
        Observer.Expect('l5', '#comment');
        Observer.Expect('l6', '#again');
        Observer.Expect('l7', 'MR r=XPK|30000|AGAIN x=XPK|30000|');
        Observer.Expect('l8', 'MB,M,MA r=XPK|30000|AGAIN x=XPK|30000| p=XPK|30000|');
        Observer.Expect('l9', '#close');
        Observer.Expect('stored', 'XPK|10000|ONE XPK|20000|TWO XPK|30000|AGAIN');
        Observer.Verify();
    end;

    [Test]
    procedure InsertModifyXRec_RecProcCall_DocumentHost_Plain_0Rows()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunPlainDocument(Observer, '0', true);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IR r=XPK|30000| x=XPK|0|');
        Observer.Expect('l4', 'IB,I,IA r=XPK|30000| x=XPK|0| p=XPK|0|');
        Observer.Expect('l5', '#comment');
        Observer.Expect('l6', '#again');
        Observer.Expect('l7', 'MR r=XPK|30000|AGAIN x=XPK|30000|');
        Observer.Expect('l8', 'MB,M,MA r=XPK|30000|AGAIN x=XPK|30000| p=XPK|30000|');
        Observer.Expect('l9', '#close');
        Observer.Expect('stored', 'XPK|30000|AGAIN');
        Observer.Verify();
    end;

    [Test]
    procedure InsertModifyXRec_RecProcCall_DocumentHost_Plain_First()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunPlainDocument(Observer, 'First', true);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IR r=XPK|30000| x=XPK|10000|ONE');
        Observer.Expect('l4', 'IB,I,IA r=XPK|30000| x=XPK|10000|ONE p=XPK|10000|ONE');
        Observer.Expect('l5', '#comment');
        Observer.Expect('l6', '#again');
        Observer.Expect('l7', 'MR r=XPK|30000|AGAIN x=XPK|30000|');
        Observer.Expect('l8', 'MB,M,MA r=XPK|30000|AGAIN x=XPK|30000| p=XPK|30000|');
        Observer.Expect('l9', '#close');
        Observer.Expect('stored', 'XPK|10000|ONE XPK|20000|TWO XPK|30000|AGAIN');
        Observer.Verify();
    end;

    [Test]
    procedure InsertModifyXRec_RecProcCall_DocumentHost_Plain_Last()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunPlainDocument(Observer, 'Last', true);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IR r=XPK|30000| x=XPK|20000|TWO');
        Observer.Expect('l4', 'IB,I,IA r=XPK|30000| x=XPK|20000|TWO p=XPK|20000|TWO');
        Observer.Expect('l5', '#comment');
        Observer.Expect('l6', '#again');
        Observer.Expect('l7', 'MR r=XPK|30000|AGAIN x=XPK|30000|');
        Observer.Expect('l8', 'MB,M,MA r=XPK|30000|AGAIN x=XPK|30000| p=XPK|30000|');
        Observer.Expect('l9', '#close');
        Observer.Expect('stored', 'XPK|10000|ONE XPK|20000|TWO XPK|30000|AGAIN');
        Observer.Verify();
    end;

    [Test]
    procedure InsertModifyXRec_RecProcCall_CardHost_Split_0Rows()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunSplitCard(Observer, '0', true);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#comment');
        Observer.Expect('l3', '#again');
        Observer.Expect('l4', 'IR r=XPK|20000|AGAIN x=XPK|0|');
        Observer.Expect('l5', 'IB,I,IA r=XPK|20000|AGAIN x=XPK|0| p=XPK|0|');
        Observer.Expect('l6', '#close');
        Observer.Expect('stored', 'XPK|20000|AGAIN');
        Observer.Verify();
    end;

    [Test]
    procedure InsertModifyXRec_RecProcCall_CardHost_Split_First()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunSplitCard(Observer, 'First', true);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#comment');
        Observer.Expect('l3', '#again');
        Observer.Expect('l4', 'IR r=XPK|15000|AGAIN x=XPK|10000|ONE');
        Observer.Expect('l5', 'IB,I,IA r=XPK|15000|AGAIN x=XPK|10000|ONE p=XPK|10000|ONE');
        Observer.Expect('l6', '#close');
        Observer.Expect('stored', 'XPK|10000|ONE XPK|15000|AGAIN XPK|20000|TWO');
        Observer.Verify();
    end;

    [Test]
    procedure InsertModifyXRec_RecProcCall_CardHost_Split_Last()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunSplitCard(Observer, 'Last', true);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#comment');
        Observer.Expect('l3', '#again');
        Observer.Expect('l4', 'IR r=XPK|30000|AGAIN x=XPK|20000|TWO');
        Observer.Expect('l5', 'IB,I,IA r=XPK|30000|AGAIN x=XPK|20000|TWO p=XPK|20000|TWO');
        Observer.Expect('l6', '#close');
        Observer.Expect('stored', 'XPK|10000|ONE XPK|20000|TWO XPK|30000|AGAIN');
        Observer.Verify();
    end;

    [Test]
    procedure InsertModifyXRec_RecProcCall_DocumentHost_Split_0Rows()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunSplitDocument(Observer, '0', true);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#comment');
        Observer.Expect('l3', '#again');
        Observer.Expect('l4', 'IR r=XPK|20000|AGAIN x=XPK|0|');
        Observer.Expect('l5', 'IB,I,IA r=XPK|20000|AGAIN x=XPK|0| p=XPK|0|');
        Observer.Expect('l6', '#close');
        Observer.Expect('stored', 'XPK|20000|AGAIN');
        Observer.Verify();
    end;

    [Test]
    procedure InsertModifyXRec_RecProcCall_DocumentHost_Split_First()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunSplitDocument(Observer, 'First', true);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#comment');
        Observer.Expect('l3', '#again');
        Observer.Expect('l4', 'IR r=XPK|15000|AGAIN x=XPK|10000|ONE');
        Observer.Expect('l5', 'IB,I,IA r=XPK|15000|AGAIN x=XPK|10000|ONE p=XPK|10000|ONE');
        Observer.Expect('l6', '#close');
        Observer.Expect('stored', 'XPK|10000|ONE XPK|15000|AGAIN XPK|20000|TWO');
        Observer.Verify();
    end;

    [Test]
    procedure InsertModifyXRec_RecProcCall_DocumentHost_Split_Last()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunSplitDocument(Observer, 'Last', true);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#comment');
        Observer.Expect('l3', '#again');
        Observer.Expect('l4', 'IR r=XPK|30000|AGAIN x=XPK|20000|TWO');
        Observer.Expect('l5', 'IB,I,IA r=XPK|30000|AGAIN x=XPK|20000|TWO p=XPK|20000|TWO');
        Observer.Expect('l6', '#close');
        Observer.Expect('stored', 'XPK|10000|ONE XPK|20000|TWO XPK|30000|AGAIN');
        Observer.Verify();
    end;

    [Test]
    procedure InsertModifyXRec_RecProcCall_CardHost_Update_0Rows()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunUpdateCard(Observer, '0', true);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IR r=XPK|30000|PAGE x=XPK|30000|');
        Observer.Expect('l4', 'IB,I,IA r=XPK|30000|PAGE x=XPK|30000| p=XPK|30000|');
        Observer.Expect('l5', '#comment');
        Observer.Expect('l6', 'MR r=XPK|30000|AGAIN x=XPK|30000|PAGE');
        Observer.Expect('l7', 'MB,M,MA r=XPK|30000|AGAIN x=XPK|30000|PAGE p=XPK|30000|PAGE');
        Observer.Expect('l8', '#again');
        Observer.Expect('l9', '#close');
        Observer.Expect('stored', 'XPK|30000|AGAIN');
        Observer.Verify();
    end;

    [Test]
    procedure InsertModifyXRec_RecProcCall_CardHost_Update_First()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunUpdateCard(Observer, 'First', true);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IR r=XPK|30000|PAGE x=XPK|30000|');
        Observer.Expect('l4', 'IB,I,IA r=XPK|30000|PAGE x=XPK|30000| p=XPK|30000|');
        Observer.Expect('l5', '#comment');
        Observer.Expect('l6', 'MR r=XPK|30000|AGAIN x=XPK|30000|PAGE');
        Observer.Expect('l7', 'MB,M,MA r=XPK|30000|AGAIN x=XPK|30000|PAGE p=XPK|30000|PAGE');
        Observer.Expect('l8', '#again');
        Observer.Expect('l9', '#close');
        Observer.Expect('stored', 'XPK|10000|ONE XPK|20000|TWO XPK|30000|AGAIN');
        Observer.Verify();
    end;

    [Test]
    procedure InsertModifyXRec_RecProcCall_CardHost_Update_Last()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunUpdateCard(Observer, 'Last', true);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IR r=XPK|30000|PAGE x=XPK|30000|');
        Observer.Expect('l4', 'IB,I,IA r=XPK|30000|PAGE x=XPK|30000| p=XPK|30000|');
        Observer.Expect('l5', '#comment');
        Observer.Expect('l6', 'MR r=XPK|30000|AGAIN x=XPK|30000|PAGE');
        Observer.Expect('l7', 'MB,M,MA r=XPK|30000|AGAIN x=XPK|30000|PAGE p=XPK|30000|PAGE');
        Observer.Expect('l8', '#again');
        Observer.Expect('l9', '#close');
        Observer.Expect('stored', 'XPK|10000|ONE XPK|20000|TWO XPK|30000|AGAIN');
        Observer.Verify();
    end;

    [Test]
    procedure InsertModifyXRec_RecProcCall_DocumentHost_Update_0Rows()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunUpdateDocument(Observer, '0', true);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IR r=XPK|30000|PAGE x=XPK|30000|');
        Observer.Expect('l4', 'IB,I,IA r=XPK|30000|PAGE x=XPK|30000| p=XPK|30000|');
        Observer.Expect('l5', '#comment');
        Observer.Expect('l6', 'MR r=XPK|30000|AGAIN x=XPK|30000|PAGE');
        Observer.Expect('l7', 'MB,M,MA r=XPK|30000|AGAIN x=XPK|30000|PAGE p=XPK|30000|PAGE');
        Observer.Expect('l8', '#again');
        Observer.Expect('l9', '#close');
        Observer.Expect('stored', 'XPK|30000|AGAIN');
        Observer.Verify();
    end;

    [Test]
    procedure InsertModifyXRec_RecProcCall_DocumentHost_Update_First()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunUpdateDocument(Observer, 'First', true);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IR r=XPK|30000|PAGE x=XPK|30000|');
        Observer.Expect('l4', 'IB,I,IA r=XPK|30000|PAGE x=XPK|30000| p=XPK|30000|');
        Observer.Expect('l5', '#comment');
        Observer.Expect('l6', 'MR r=XPK|30000|AGAIN x=XPK|30000|PAGE');
        Observer.Expect('l7', 'MB,M,MA r=XPK|30000|AGAIN x=XPK|30000|PAGE p=XPK|30000|PAGE');
        Observer.Expect('l8', '#again');
        Observer.Expect('l9', '#close');
        Observer.Expect('stored', 'XPK|10000|ONE XPK|20000|TWO XPK|30000|AGAIN');
        Observer.Verify();
    end;

    [Test]
    procedure InsertModifyXRec_RecProcCall_DocumentHost_Update_Last()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunUpdateDocument(Observer, 'Last', true);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IR r=XPK|30000|PAGE x=XPK|30000|');
        Observer.Expect('l4', 'IB,I,IA r=XPK|30000|PAGE x=XPK|30000| p=XPK|30000|');
        Observer.Expect('l5', '#comment');
        Observer.Expect('l6', 'MR r=XPK|30000|AGAIN x=XPK|30000|PAGE');
        Observer.Expect('l7', 'MB,M,MA r=XPK|30000|AGAIN x=XPK|30000|PAGE p=XPK|30000|PAGE');
        Observer.Expect('l8', '#again');
        Observer.Expect('l9', '#close');
        Observer.Expect('stored', 'XPK|10000|ONE XPK|20000|TWO XPK|30000|AGAIN');
        Observer.Verify();
    end;

    [Test]
    procedure InsertModifyXRec_RecProcCall_CardHost_Var_0Rows()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunVarCard(Observer, '0', true);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', 'IR r=XPK|0|PAGE x=XPK|0|');
        Observer.Expect('l3', 'IB,I,IA r=XPK|10000|PAGE x=XPK|0| p=XPK|0|');
        Observer.Expect('l4', '#comment');
        Observer.Expect('l5', 'MR r=XPK|10000|AGAIN x=XPK|10000|PAGE');
        Observer.Expect('l6', 'MB,M,MA r=XPK|10000|AGAIN x=XPK|10000|PAGE p=XPK|10000|PAGE');
        Observer.Expect('l7', '#again');
        Observer.Expect('l8', '#close');
        Observer.Expect('stored', 'XPK|10000|AGAIN');
        Observer.Verify();
    end;

    [Test]
    procedure InsertModifyXRec_RecProcCall_CardHost_Var_First()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunVarCard(Observer, 'First', true);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', 'IR r=XPK|0|PAGE x=XPK|0|');
        Observer.Expect('l3', 'IB,I,IA r=XPK|30000|PAGE x=XPK|0| p=XPK|0|');
        Observer.Expect('l4', '#comment');
        Observer.Expect('l5', 'MR r=XPK|30000|AGAIN x=XPK|30000|PAGE');
        Observer.Expect('l6', 'MB,M,MA r=XPK|30000|AGAIN x=XPK|30000|PAGE p=XPK|30000|PAGE');
        Observer.Expect('l7', '#again');
        Observer.Expect('l8', '#close');
        Observer.Expect('stored', 'XPK|10000|ONE XPK|20000|TWO XPK|30000|AGAIN');
        Observer.Verify();
    end;

    [Test]
    procedure InsertModifyXRec_RecProcCall_CardHost_Var_Last()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunVarCard(Observer, 'Last', true);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', 'IR r=XPK|0|PAGE x=XPK|0|');
        Observer.Expect('l3', 'IB,I,IA r=XPK|30000|PAGE x=XPK|0| p=XPK|0|');
        Observer.Expect('l4', '#comment');
        Observer.Expect('l5', 'MR r=XPK|30000|AGAIN x=XPK|30000|PAGE');
        Observer.Expect('l6', 'MB,M,MA r=XPK|30000|AGAIN x=XPK|30000|PAGE p=XPK|30000|PAGE');
        Observer.Expect('l7', '#again');
        Observer.Expect('l8', '#close');
        Observer.Expect('stored', 'XPK|10000|ONE XPK|20000|TWO XPK|30000|AGAIN');
        Observer.Verify();
    end;

    [Test]
    procedure InsertModifyXRec_RecProcCall_DocumentHost_Var_0Rows()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunVarDocument(Observer, '0', true);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', 'IR r=XPK|0|PAGE x=XPK|0|');
        Observer.Expect('l3', 'IB,I,IA r=XPK|10000|PAGE x=XPK|0| p=XPK|0|');
        Observer.Expect('l4', '#comment');
        Observer.Expect('l5', 'MR r=XPK|10000|AGAIN x=XPK|10000|PAGE');
        Observer.Expect('l6', 'MB,M,MA r=XPK|10000|AGAIN x=XPK|10000|PAGE p=XPK|10000|PAGE');
        Observer.Expect('l7', '#again');
        Observer.Expect('l8', '#close');
        Observer.Expect('stored', 'XPK|10000|AGAIN');
        Observer.Verify();
    end;

    [Test]
    procedure InsertModifyXRec_RecProcCall_DocumentHost_Var_First()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunVarDocument(Observer, 'First', true);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', 'IR r=XPK|0|PAGE x=XPK|0|');
        Observer.Expect('l3', 'IB,I,IA r=XPK|30000|PAGE x=XPK|0| p=XPK|0|');
        Observer.Expect('l4', '#comment');
        Observer.Expect('l5', 'MR r=XPK|30000|AGAIN x=XPK|30000|PAGE');
        Observer.Expect('l6', 'MB,M,MA r=XPK|30000|AGAIN x=XPK|30000|PAGE p=XPK|30000|PAGE');
        Observer.Expect('l7', '#again');
        Observer.Expect('l8', '#close');
        Observer.Expect('stored', 'XPK|10000|ONE XPK|20000|TWO XPK|30000|AGAIN');
        Observer.Verify();
    end;

    [Test]
    procedure InsertModifyXRec_RecProcCall_DocumentHost_Var_Last()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunVarDocument(Observer, 'Last', true);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', 'IR r=XPK|0|PAGE x=XPK|0|');
        Observer.Expect('l3', 'IB,I,IA r=XPK|30000|PAGE x=XPK|0| p=XPK|0|');
        Observer.Expect('l4', '#comment');
        Observer.Expect('l5', 'MR r=XPK|30000|AGAIN x=XPK|30000|PAGE');
        Observer.Expect('l6', 'MB,M,MA r=XPK|30000|AGAIN x=XPK|30000|PAGE p=XPK|30000|PAGE');
        Observer.Expect('l7', '#again');
        Observer.Expect('l8', '#close');
        Observer.Expect('stored', 'XPK|10000|ONE XPK|20000|TWO XPK|30000|AGAIN');
        Observer.Verify();
    end;

    local procedure RunCode()
    var
        QxpLine: Record "TBL QXP Line";
    begin
        QxpLine.Get(QxpLine.Kind::Shown, 'XPK', 10000);
        QxpLine."Line No." := 30000;
        QxpLine.Comment := 'CODE';
        QxpLine.Insert(true);
        QxpLine.Comment := 'CODE2';
        QxpLine.Modify(true);
        QxpLog.Step('code');
    end;

    local procedure StepsTwinPlain(var Host: TestPage "TBL QXP Twin Plain Document"; TwoRows: Boolean; AtLast: Boolean; SecondControl: Boolean; SecondRow: Boolean)
    begin
        if TwoRows then
            if AtLast then
                Host.Lines.Last()
            else
                Host.Lines.First();
        QxpLog.Reset();
        Host.Lines.New();
        QxpLog.Step('new');
        Host.Lines.LineF.SetValue(50000);
        QxpLog.Step('line');
        if SecondControl then begin
            Host.Lines.CommentF.SetValue('PAGE');
            QxpLog.Step('comment');
        end;
        if SecondRow then begin
            Host.Lines.New();
            QxpLog.Step('new');
            Host.Lines.LineF.SetValue(60000);
            QxpLog.Step('line');
        end;
    end;

    local procedure RunTwinPlain(var Observer: Codeunit "Probe Observer"; TwoRows: Boolean; AtLast: Boolean; OtherHostRow: Boolean; SecondControl: Boolean; SecondRow: Boolean)
    var
        Host: TestPage "TBL QXP Twin Plain Document";
    begin
        Initialize(TwoRows, OtherHostRow, false);
        Host.OpenEdit();
        if OtherHostRow then begin
            Host.GoToKey('XPJ');
            Host.Lines.CommentF.AssertEquals('OTHER');
        end;
        Host.GoToKey('XPK');
        StepsTwinPlain(Host, TwoRows, AtLast, SecondControl, SecondRow);
        Host.Close();
        QxpLog.Step('close');
        ObserveAll(Observer);
    end;

    [ModalPageHandler]
    procedure HandleTwinPlain(var Host: TestPage "TBL QXP Twin Plain Document")
    var
        QxpLine: Record "TBL QXP Line";
    begin
        StepsTwinPlain(Host, QxpLine.Get(QxpLine.Kind::Shown, 'XPK', 10000), false, true, false);
    end;

    local procedure RunModalTwinPlain(var Observer: Codeunit "Probe Observer"; TwoRows: Boolean)
    var
        Head: Record "TBL QXP Head";
    begin
        Initialize(TwoRows, false, false);
        Head.Get('XPK');
        Page.RunModal(Page::"TBL QXP Twin Plain Document", Head);
        QxpLog.Step('close');
        ObserveAll(Observer);
    end;

    [Test]
    procedure InsertXRec_DocumentHost_Plain_0Rows_LineOnly()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunTwinPlain(Observer, false, false, false, false, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IB,I,IA r=XPK|50000| x=XPK|0| p=XPK|0|');
        Observer.Expect('l4', '#close');
        Observer.Expect('stored', 'XPK|50000|');
        Observer.Verify();
    end;

    [Test]
    procedure InsertXRec_DocumentHost_Plain_0Rows_LineAndComment()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunTwinPlain(Observer, false, false, false, true, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IB,I,IA r=XPK|50000| x=XPK|0| p=XPK|0|');
        Observer.Expect('l4', '#comment');
        Observer.Expect('l5', 'MB,M,MA r=XPK|50000|PAGE x=XPK|50000| p=XPK|50000|');
        Observer.Expect('l6', '#close');
        Observer.Expect('stored', 'XPK|50000|PAGE');
        Observer.Verify();
    end;

    [Test]
    procedure InsertXRec_DocumentHost_Plain_First_LineOnly()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunTwinPlain(Observer, true, false, false, false, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IB,I,IA r=XPK|50000| x=XPK|10000|ONE p=XPK|10000|ONE');
        Observer.Expect('l4', '#close');
        Observer.Expect('stored', 'XPK|10000|ONE XPK|20000|TWO XPK|50000|');
        Observer.Verify();
    end;

    [Test]
    procedure InsertXRec_DocumentHost_Plain_First_LineAndComment()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunTwinPlain(Observer, true, false, false, true, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IB,I,IA r=XPK|50000| x=XPK|10000|ONE p=XPK|10000|ONE');
        Observer.Expect('l4', '#comment');
        Observer.Expect('l5', 'MB,M,MA r=XPK|50000|PAGE x=XPK|50000| p=XPK|50000|');
        Observer.Expect('l6', '#close');
        Observer.Expect('stored', 'XPK|10000|ONE XPK|20000|TWO XPK|50000|PAGE');
        Observer.Verify();
    end;

    [Test]
    procedure InsertXRec_DocumentHost_Plain_Last_LineOnly()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunTwinPlain(Observer, true, true, false, false, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IB,I,IA r=XPK|50000| x=XPK|20000|TWO p=XPK|20000|TWO');
        Observer.Expect('l4', '#close');
        Observer.Expect('stored', 'XPK|10000|ONE XPK|20000|TWO XPK|50000|');
        Observer.Verify();
    end;

    [Test]
    procedure InsertXRec_DocumentHost_Plain_Last_LineAndComment()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunTwinPlain(Observer, true, true, false, true, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IB,I,IA r=XPK|50000| x=XPK|20000|TWO p=XPK|20000|TWO');
        Observer.Expect('l4', '#comment');
        Observer.Expect('l5', 'MB,M,MA r=XPK|50000|PAGE x=XPK|50000| p=XPK|50000|');
        Observer.Expect('l6', '#close');
        Observer.Expect('stored', 'XPK|10000|ONE XPK|20000|TWO XPK|50000|PAGE');
        Observer.Verify();
    end;

    [Test]
    procedure InsertXRec_DocumentHost_Plain_0Rows_TwoNewRows()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunTwinPlain(Observer, false, false, false, false, true);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IB,I,IA r=XPK|50000| x=XPK|0| p=XPK|0|');
        Observer.Expect('l4', '#new');
        Observer.Expect('l5', '#line');
        Observer.Expect('l6', 'IB,I,IA r=XPK|60000| x=XPK|50000| p=XPK|50000|');
        Observer.Expect('l7', '#close');
        Observer.Expect('stored', 'XPK|50000| XPK|60000|');
        Observer.Verify();
    end;

    [Test]
    procedure InsertXRec_DocumentHost_Plain_OtherHostRow_LineAndComment()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunTwinPlain(Observer, false, false, true, true, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IB,I,IA r=XPK|50000| x=XPJ|10000|OTHER p=XPJ|10000|OTHER');
        Observer.Expect('l4', '#comment');
        Observer.Expect('l5', 'MB,M,MA r=XPK|50000|PAGE x=XPK|50000| p=XPK|50000|');
        Observer.Expect('l6', '#close');
        Observer.Expect('stored', 'XPJ|10000|OTHER XPK|50000|PAGE');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HandleTwinPlain')]
    procedure InsertXRec_DocumentHost_Plain_0Rows_LineAndComment_RunModal()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunModalTwinPlain(Observer, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IB,I,IA r=XPK|50000| x=XPK|0| p=XPK|0|');
        Observer.Expect('l4', '#comment');
        Observer.Expect('l5', 'MB,M,MA r=XPK|50000|PAGE x=XPK|50000| p=XPK|50000|');
        Observer.Expect('l6', '#close');
        Observer.Expect('stored', 'XPK|50000|PAGE');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HandleTwinPlain')]
    procedure InsertXRec_DocumentHost_Plain_First_LineAndComment_RunModal()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunModalTwinPlain(Observer, true);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IB,I,IA r=XPK|50000| x=XPK|10000|ONE p=XPK|10000|ONE');
        Observer.Expect('l4', '#comment');
        Observer.Expect('l5', 'MB,M,MA r=XPK|50000|PAGE x=XPK|50000| p=XPK|50000|');
        Observer.Expect('l6', '#close');
        Observer.Expect('stored', 'XPK|10000|ONE XPK|20000|TWO XPK|50000|PAGE');
        Observer.Verify();
    end;

    local procedure StepsTwinDelayed(var Host: TestPage "TBL QXP Twin Delayed Document"; TwoRows: Boolean; AtLast: Boolean; SecondControl: Boolean; SecondRow: Boolean)
    begin
        if TwoRows then
            if AtLast then
                Host.Lines.Last()
            else
                Host.Lines.First();
        QxpLog.Reset();
        Host.Lines.New();
        QxpLog.Step('new');
        Host.Lines.LineF.SetValue(50000);
        QxpLog.Step('line');
        if SecondControl then begin
            Host.Lines.CommentF.SetValue('PAGE');
            QxpLog.Step('comment');
        end;
        if SecondRow then begin
            Host.Lines.New();
            QxpLog.Step('new');
            Host.Lines.LineF.SetValue(60000);
            QxpLog.Step('line');
        end;
    end;

    local procedure RunTwinDelayed(var Observer: Codeunit "Probe Observer"; TwoRows: Boolean; AtLast: Boolean; OtherHostRow: Boolean; SecondControl: Boolean; SecondRow: Boolean)
    var
        Host: TestPage "TBL QXP Twin Delayed Document";
    begin
        Initialize(TwoRows, OtherHostRow, false);
        Host.OpenEdit();
        if OtherHostRow then begin
            Host.GoToKey('XPJ');
            Host.Lines.CommentF.AssertEquals('OTHER');
        end;
        Host.GoToKey('XPK');
        StepsTwinDelayed(Host, TwoRows, AtLast, SecondControl, SecondRow);
        Host.Close();
        QxpLog.Step('close');
        ObserveAll(Observer);
    end;

    [ModalPageHandler]
    procedure HandleTwinDelayed(var Host: TestPage "TBL QXP Twin Delayed Document")
    var
        QxpLine: Record "TBL QXP Line";
    begin
        StepsTwinDelayed(Host, QxpLine.Get(QxpLine.Kind::Shown, 'XPK', 10000), false, true, false);
    end;

    local procedure RunModalTwinDelayed(var Observer: Codeunit "Probe Observer"; TwoRows: Boolean)
    var
        Head: Record "TBL QXP Head";
    begin
        Initialize(TwoRows, false, false);
        Head.Get('XPK');
        Page.RunModal(Page::"TBL QXP Twin Delayed Document", Head);
        QxpLog.Step('close');
        ObserveAll(Observer);
    end;

    [Test]
    procedure InsertXRec_DocumentHost_Delayed_0Rows_LineOnly()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunTwinDelayed(Observer, false, false, false, false, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IB,I,IA r=XPK|50000| x=XPK|0| p=XPK|0|');
        Observer.Expect('l4', '#close');
        Observer.Expect('stored', 'XPK|50000|');
        Observer.Verify();
    end;

    [Test]
    procedure InsertXRec_DocumentHost_Delayed_0Rows_LineAndComment()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunTwinDelayed(Observer, false, false, false, true, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', '#comment');
        Observer.Expect('l4', 'IB,I,IA r=XPK|50000|PAGE x=XPK|0| p=XPK|0|');
        Observer.Expect('l5', '#close');
        Observer.Expect('stored', 'XPK|50000|PAGE');
        Observer.Verify();
    end;

    [Test]
    procedure InsertXRec_DocumentHost_Delayed_First_LineOnly()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunTwinDelayed(Observer, true, false, false, false, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IB,I,IA r=XPK|50000| x=XPK|10000|ONE p=XPK|10000|ONE');
        Observer.Expect('l4', '#close');
        Observer.Expect('stored', 'XPK|10000|ONE XPK|20000|TWO XPK|50000|');
        Observer.Verify();
    end;

    [Test]
    procedure InsertXRec_DocumentHost_Delayed_First_LineAndComment()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunTwinDelayed(Observer, true, false, false, true, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', '#comment');
        Observer.Expect('l4', 'IB,I,IA r=XPK|50000|PAGE x=XPK|10000|ONE p=XPK|10000|ONE');
        Observer.Expect('l5', '#close');
        Observer.Expect('stored', 'XPK|10000|ONE XPK|20000|TWO XPK|50000|PAGE');
        Observer.Verify();
    end;

    [Test]
    procedure InsertXRec_DocumentHost_Delayed_Last_LineOnly()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunTwinDelayed(Observer, true, true, false, false, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IB,I,IA r=XPK|50000| x=XPK|20000|TWO p=XPK|20000|TWO');
        Observer.Expect('l4', '#close');
        Observer.Expect('stored', 'XPK|10000|ONE XPK|20000|TWO XPK|50000|');
        Observer.Verify();
    end;

    [Test]
    procedure InsertXRec_DocumentHost_Delayed_Last_LineAndComment()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunTwinDelayed(Observer, true, true, false, true, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', '#comment');
        Observer.Expect('l4', 'IB,I,IA r=XPK|50000|PAGE x=XPK|20000|TWO p=XPK|20000|TWO');
        Observer.Expect('l5', '#close');
        Observer.Expect('stored', 'XPK|10000|ONE XPK|20000|TWO XPK|50000|PAGE');
        Observer.Verify();
    end;

    [Test]
    procedure InsertXRec_DocumentHost_Delayed_0Rows_TwoNewRows()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunTwinDelayed(Observer, false, false, false, false, true);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', 'IB,I,IA r=XPK|50000| x=XPK|0| p=XPK|0|');
        Observer.Expect('l4', '#new');
        Observer.Expect('l5', '#line');
        Observer.Expect('l6', 'IB,I,IA r=XPK|60000| x=XPK|50000| p=XPK|50000|');
        Observer.Expect('l7', '#close');
        Observer.Expect('stored', 'XPK|50000| XPK|60000|');
        Observer.Verify();
    end;

    [Test]
    procedure InsertXRec_DocumentHost_Delayed_OtherHostRow_LineAndComment()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunTwinDelayed(Observer, false, false, true, true, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', '#comment');
        Observer.Expect('l4', 'IB,I,IA r=XPK|50000|PAGE x=XPJ|10000|OTHER p=XPJ|10000|OTHER');
        Observer.Expect('l5', '#close');
        Observer.Expect('stored', 'XPJ|10000|OTHER XPK|50000|PAGE');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HandleTwinDelayed')]
    procedure InsertXRec_DocumentHost_Delayed_0Rows_LineAndComment_RunModal()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunModalTwinDelayed(Observer, false);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', '#comment');
        Observer.Expect('l4', 'IB,I,IA r=XPK|50000|PAGE x=XPK|0| p=XPK|0|');
        Observer.Expect('l5', '#close');
        Observer.Expect('stored', 'XPK|50000|PAGE');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HandleTwinDelayed')]
    procedure InsertXRec_DocumentHost_Delayed_First_LineAndComment_RunModal()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunModalTwinDelayed(Observer, true);
        Observer.Expect('l1', '#new');
        Observer.Expect('l2', '#line');
        Observer.Expect('l3', '#comment');
        Observer.Expect('l4', 'IB,I,IA r=XPK|50000|PAGE x=XPK|10000|ONE p=XPK|10000|ONE');
        Observer.Expect('l5', '#close');
        Observer.Expect('stored', 'XPK|10000|ONE XPK|20000|TWO XPK|50000|PAGE');
        Observer.Verify();
    end;

    // The host moves (XRecPartHostMoveObjects.al)
    // Probe (al-runner issue 6924): which row a list part holds as xRec after the test moved the host page to another row, when New() starts a line there.
    // Area (one test per cell): CardHost, DocumentHost; the name gives the rows of the host row the test leaves, the moves, and the rows of the last host row:
    //   Empty = the host row has no part rows, Row = it has two; Key = GoToKey, Record = GoToRecord, Next, Previous, First, Last. RowKeyKeyEmpty: from a host row
    //   with part rows by GoToKey to one without, then by GoToKey to another one without.
    // Observed: the log lines (l1, l2, ...) of the last move, then #moved to <host row>, #new, #line, #close. NR and GC are OnNewRecord and OnAfterGetCurrRecord of
    //   the part; IB, I, IA are the insert triggers of the table extension; r= is Rec, x= is xRec, p= is xRec in a procedure the trigger calls
    //   (No.|Line No.|Comment). stored: the rows in the table.
    // Results (BC 28.5):
    //   - A part on its blank line keeps the last row it held as xRec, also after more host rows without part rows; when it never held a row, xRec is blank in
    //     OnNewRecord, and the insert reads the new line with only its link field.
    //   - Card and Document hosts give the same log in every cell.
    // BC versions: 27, 28, 29
    local procedure RunOwnCard(var Observer: Codeunit "Probe Observer"; Qualified: Boolean)
    var
        QxpLine: Record "TBL QXP Line";
        Own: TestPage "TBL QXP Own Card";
    begin
        Initialize(true, false, Qualified);
        QxpLine.FindFirst();
        Own.OpenEdit();
        Own.GoToRecord(QxpLine);
        QxpLog.Reset();
        Own.CommentF.SetValue('PAGE');
        QxpLog.Step('comment');
        Own.Close();
        QxpLog.Step('close');
        ObserveAll(Observer);
    end;

    local procedure RunOwnList(var Observer: Codeunit "Probe Observer"; Qualified: Boolean)
    var
        QxpLine: Record "TBL QXP Line";
        Own: TestPage "TBL QXP Own List";
    begin
        Initialize(true, false, Qualified);
        QxpLine.FindFirst();
        Own.OpenEdit();
        Own.GoToRecord(QxpLine);
        QxpLog.Reset();
        Own.CommentF.SetValue('PAGE');
        QxpLog.Step('comment');
        Own.Close();
        QxpLog.Step('close');
        ObserveAll(Observer);
    end;

    [Test]
    procedure ModifyXRec_ProcCall_OwnCard()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunOwnCard(Observer, false);
        Observer.Expect('l1', '#comment');
        Observer.Expect('l2', 'MB,M,MA r=XPK|10000|PAGE x=XPK|10000|ONE p=XPK|10000|ONE');
        Observer.Expect('l3', '#close');
        Observer.Expect('stored', 'XPK|10000|PAGE XPK|20000|TWO');
        Observer.Verify();
    end;

    [Test]
    procedure ModifyXRec_ProcCall_OwnList()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunOwnList(Observer, false);
        Observer.Expect('l1', '#comment');
        Observer.Expect('l2', 'MB,M,MA r=XPK|10000|PAGE x=XPK|10000|ONE p=XPK|10000|ONE');
        Observer.Expect('l3', '#close');
        Observer.Expect('stored', 'XPK|10000|PAGE XPK|20000|TWO');
        Observer.Verify();
    end;

    [Test]
    procedure ModifyXRec_RecProcCall_OwnCard()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunOwnCard(Observer, true);
        Observer.Expect('l1', '#comment');
        Observer.Expect('l2', 'MB,M,MA r=XPK|10000|PAGE x=XPK|10000|ONE p=XPK|10000|ONE');
        Observer.Expect('l3', '#close');
        Observer.Expect('stored', 'XPK|10000|PAGE XPK|20000|TWO');
        Observer.Verify();
    end;

    [Test]
    procedure ModifyXRec_RecProcCall_OwnList()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunOwnList(Observer, true);
        Observer.Expect('l1', '#comment');
        Observer.Expect('l2', 'MB,M,MA r=XPK|10000|PAGE x=XPK|10000|ONE p=XPK|10000|ONE');
        Observer.Expect('l3', '#close');
        Observer.Expect('stored', 'XPK|10000|PAGE XPK|20000|TWO');
        Observer.Verify();
    end;

    local procedure InitializeMoves(RowsOf: Text; PartRows: Integer)
    var
        Head: Record "TBL QXP Head";
        QxpLine: Record "TBL QXP Line";
        HeadCode: Text;
        i: Integer;
    begin
        QxpLine.DeleteAll(false);
        Head.DeleteAll(false);
        foreach HeadCode in 'XPA,XPB,XPC,XPD'.Split(',') do begin
            Head.Init();
            Head.Code := CopyStr(HeadCode, 1, 10);
            Head.Insert(false);
        end;
        if RowsOf <> '' then
            foreach HeadCode in RowsOf.Split(',') do
                for i := 1 to PartRows do begin
                    QxpLine.Init();
                    QxpLine.Kind := QxpLine.Kind::Shown;
                    QxpLine."No." := CopyStr(HeadCode, 1, 20);
                    QxpLine."Line No." := i * 10000;
                    if i = 3 then
                        QxpLine."Line No." := 25000;
                    QxpLine.Insert(false);
                end;
        QxpLog.SetQualified(false);
        QxpLog.Reset();
    end;

    local procedure RunMovesCard(var Observer: Codeunit "Probe Observer"; RowsOf: Text; Moves: Text)
    begin
        RunMovesCard(Observer, RowsOf, Moves, 2);
    end;

    local procedure RunMovesCard(var Observer: Codeunit "Probe Observer"; RowsOf: Text; Moves: Text; PartRows: Integer)
    var
        Head: Record "TBL QXP Head";
        Host: TestPage "TBL QXP Move Card";
        Move: Text;
    begin
        InitializeMoves(RowsOf, PartRows);
        Host.OpenEdit();
        foreach Move in Moves.Split(',') do begin
            QxpLog.Reset();
            case CopyStr(Move, 1, 1) of
                'K':
                    Host.GoToKey(CopyStr(Move, 3));
                'R':
                    begin
                        Head.Get(CopyStr(Move, 3));
                        Host.GoToRecord(Head);
                    end;
                'N':
                    Host.Next();
                'P':
                    Host.Previous();
                'F':
                    Host.First();
                'L':
                    Host.Last();
            end;
        end;
        QxpLog.Step('moved to ' + Host.CodeF.Value());
        Host.Lines.New();
        QxpLog.Step('new');
        Host.Lines.LineF.SetValue(30000);
        QxpLog.Step('line');
        Host.Close();
        QxpLog.Step('close');
        ObserveAll(Observer);
    end;

    local procedure RunMovesDocument(var Observer: Codeunit "Probe Observer"; RowsOf: Text; Moves: Text)
    begin
        RunMovesDocument(Observer, RowsOf, Moves, 2);
    end;

    local procedure RunMovesDocument(var Observer: Codeunit "Probe Observer"; RowsOf: Text; Moves: Text; PartRows: Integer)
    var
        Head: Record "TBL QXP Head";
        Host: TestPage "TBL QXP Move Document";
        Move: Text;
    begin
        InitializeMoves(RowsOf, PartRows);
        Host.OpenEdit();
        foreach Move in Moves.Split(',') do begin
            QxpLog.Reset();
            case CopyStr(Move, 1, 1) of
                'K':
                    Host.GoToKey(CopyStr(Move, 3));
                'R':
                    begin
                        Head.Get(CopyStr(Move, 3));
                        Host.GoToRecord(Head);
                    end;
                'N':
                    Host.Next();
                'P':
                    Host.Previous();
                'F':
                    Host.First();
                'L':
                    Host.Last();
            end;
        end;
        QxpLog.Step('moved to ' + Host.CodeF.Value());
        Host.Lines.New();
        QxpLog.Step('new');
        Host.Lines.LineF.SetValue(30000);
        QxpLog.Step('line');
        Host.Close();
        QxpLog.Step('close');
        ObserveAll(Observer);
    end;

    [Test]
    procedure HostMoveXRec_CardHost_EmptyKeyEmpty()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesCard(Observer, '', 'K:XPB');
        Observer.Expect('l1', 'NR r=XPB|0| x=|0|');
        Observer.Expect('l2', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l3', 'NR r=XPB|0| x=|0|');
        Observer.Expect('l4', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l5', 'NR r=XPB|0| x=|0|');
        Observer.Expect('l6', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l7', '#moved to XPB');
        Observer.Expect('l8', 'NR r=XPB|0| x=|0|');
        Observer.Expect('l9', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l10', '#new');
        Observer.Expect('l11', '#line');
        Observer.Expect('l12', 'IB,I,IA r=XPB|30000| x=XPB|0| p=XPB|0|');
        Observer.Expect('l13', '#close');
        Observer.Expect('stored', 'XPB|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostMoveXRec_CardHost_EmptyRecordEmpty()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesCard(Observer, '', 'R:XPB');
        Observer.Expect('l1', 'NR r=XPB|0| x=|0|');
        Observer.Expect('l2', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l3', 'NR r=XPB|0| x=|0|');
        Observer.Expect('l4', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l5', 'NR r=XPB|0| x=|0|');
        Observer.Expect('l6', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l7', '#moved to XPB');
        Observer.Expect('l8', 'NR r=XPB|0| x=|0|');
        Observer.Expect('l9', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l10', '#new');
        Observer.Expect('l11', '#line');
        Observer.Expect('l12', 'IB,I,IA r=XPB|30000| x=XPB|0| p=XPB|0|');
        Observer.Expect('l13', '#close');
        Observer.Expect('stored', 'XPB|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostMoveXRec_CardHost_EmptyNextEmpty()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesCard(Observer, '', 'N');
        Observer.Expect('l1', 'NR r=XPB|0| x=|0|');
        Observer.Expect('l2', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l3', 'NR r=XPB|0| x=|0|');
        Observer.Expect('l4', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l5', 'NR r=XPB|0| x=|0|');
        Observer.Expect('l6', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l7', '#moved to XPB');
        Observer.Expect('l8', 'NR r=XPB|0| x=|0|');
        Observer.Expect('l9', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l10', '#new');
        Observer.Expect('l11', '#line');
        Observer.Expect('l12', 'IB,I,IA r=XPB|30000| x=XPB|0| p=XPB|0|');
        Observer.Expect('l13', '#close');
        Observer.Expect('stored', 'XPB|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostMoveXRec_CardHost_EmptyLastEmpty()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesCard(Observer, '', 'L');
        Observer.Expect('l1', 'NR r=XPD|0| x=|0|');
        Observer.Expect('l2', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l3', 'NR r=XPD|0| x=|0|');
        Observer.Expect('l4', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l5', 'NR r=XPD|0| x=|0|');
        Observer.Expect('l6', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l7', '#moved to XPD');
        Observer.Expect('l8', 'NR r=XPD|0| x=|0|');
        Observer.Expect('l9', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l10', '#new');
        Observer.Expect('l11', '#line');
        Observer.Expect('l12', 'IB,I,IA r=XPD|30000| x=XPD|0| p=XPD|0|');
        Observer.Expect('l13', '#close');
        Observer.Expect('stored', 'XPD|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostMoveXRec_CardHost_EmptyPreviousEmpty()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesCard(Observer, '', 'K:XPB,P');
        Observer.Expect('l1', 'NR r=XPA|0| x=|0|');
        Observer.Expect('l2', 'GC r=XPA|0| x=XPA|0|');
        Observer.Expect('l3', 'NR r=XPA|0| x=|0|');
        Observer.Expect('l4', 'GC r=XPA|0| x=XPA|0|');
        Observer.Expect('l5', 'NR r=XPA|0| x=|0|');
        Observer.Expect('l6', 'GC r=XPA|0| x=XPA|0|');
        Observer.Expect('l7', '#moved to XPA');
        Observer.Expect('l8', 'NR r=XPA|0| x=|0|');
        Observer.Expect('l9', 'GC r=XPA|0| x=XPA|0|');
        Observer.Expect('l10', '#new');
        Observer.Expect('l11', '#line');
        Observer.Expect('l12', 'IB,I,IA r=XPA|30000| x=XPA|0| p=XPA|0|');
        Observer.Expect('l13', '#close');
        Observer.Expect('stored', 'XPA|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostMoveXRec_CardHost_EmptyFirstEmpty()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesCard(Observer, '', 'K:XPC,F');
        Observer.Expect('l1', 'NR r=XPA|0| x=|0|');
        Observer.Expect('l2', 'GC r=XPA|0| x=XPA|0|');
        Observer.Expect('l3', 'NR r=XPA|0| x=|0|');
        Observer.Expect('l4', 'GC r=XPA|0| x=XPA|0|');
        Observer.Expect('l5', 'NR r=XPA|0| x=|0|');
        Observer.Expect('l6', 'GC r=XPA|0| x=XPA|0|');
        Observer.Expect('l7', '#moved to XPA');
        Observer.Expect('l8', 'NR r=XPA|0| x=|0|');
        Observer.Expect('l9', 'GC r=XPA|0| x=XPA|0|');
        Observer.Expect('l10', '#new');
        Observer.Expect('l11', '#line');
        Observer.Expect('l12', 'IB,I,IA r=XPA|30000| x=XPA|0| p=XPA|0|');
        Observer.Expect('l13', '#close');
        Observer.Expect('stored', 'XPA|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostMoveXRec_CardHost_RowKeyKeyEmpty()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesCard(Observer, 'XPA', 'K:XPB,K:XPC');
        Observer.Expect('l1', 'GC r=XPA|20000| x=XPA|10000|');
        Observer.Expect('l2', 'NR r=XPB|0| x=XPA|20000|');
        Observer.Expect('l3', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l4', 'NR r=XPB|0| x=|0|');
        Observer.Expect('l5', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l6', 'NR r=XPB|0| x=XPA|20000|');
        Observer.Expect('l7', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l8', 'NR r=XPC|0| x=XPA|20000|');
        Observer.Expect('l9', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l10', 'NR r=XPC|0| x=|0|');
        Observer.Expect('l11', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l12', 'NR r=XPC|0| x=XPA|20000|');
        Observer.Expect('l13', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l14', '#moved to XPC');
        Observer.Expect('l15', 'NR r=XPC|0| x=XPA|20000|');
        Observer.Expect('l16', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l17', '#new');
        Observer.Expect('l18', '#line');
        Observer.Expect('l19', 'IB,I,IA r=XPC|30000| x=XPA|20000| p=XPA|20000|');
        Observer.Expect('l20', '#close');
        Observer.Expect('stored', 'XPA|10000| XPA|20000| XPC|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostMoveXRec_CardHost_RowKeyNextEmpty()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesCard(Observer, 'XPA', 'K:XPB,N');
        Observer.Expect('l1', 'NR r=XPC|0| x=XPA|10000|');
        Observer.Expect('l2', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l3', 'NR r=XPC|0| x=|0|');
        Observer.Expect('l4', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l5', 'NR r=XPC|0| x=XPA|10000|');
        Observer.Expect('l6', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l7', '#moved to XPC');
        Observer.Expect('l8', 'NR r=XPC|0| x=XPA|10000|');
        Observer.Expect('l9', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l10', '#new');
        Observer.Expect('l11', '#line');
        Observer.Expect('l12', 'IB,I,IA r=XPC|30000| x=XPA|10000| p=XPA|10000|');
        Observer.Expect('l13', '#close');
        Observer.Expect('stored', 'XPA|10000| XPA|20000| XPC|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostMoveXRec_CardHost_RowKeyLastEmpty()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesCard(Observer, 'XPA', 'K:XPB,L');
        Observer.Expect('l1', 'NR r=XPD|0| x=XPA|10000|');
        Observer.Expect('l2', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l3', 'NR r=XPD|0| x=|0|');
        Observer.Expect('l4', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l5', 'NR r=XPD|0| x=XPA|10000|');
        Observer.Expect('l6', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l7', '#moved to XPD');
        Observer.Expect('l8', 'NR r=XPD|0| x=XPA|10000|');
        Observer.Expect('l9', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l10', '#new');
        Observer.Expect('l11', '#line');
        Observer.Expect('l12', 'IB,I,IA r=XPD|30000| x=XPA|10000| p=XPA|10000|');
        Observer.Expect('l13', '#close');
        Observer.Expect('stored', 'XPA|10000| XPA|20000| XPD|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostMoveXRec_CardHost_RowKeyRecordEmpty()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesCard(Observer, 'XPA', 'K:XPB,R:XPC');
        Observer.Expect('l1', 'GC r=XPA|20000| x=XPA|10000|');
        Observer.Expect('l2', 'NR r=XPB|0| x=XPA|20000|');
        Observer.Expect('l3', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l4', 'NR r=XPB|0| x=|0|');
        Observer.Expect('l5', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l6', 'NR r=XPB|0| x=XPA|20000|');
        Observer.Expect('l7', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l8', 'NR r=XPC|0| x=XPA|20000|');
        Observer.Expect('l9', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l10', 'NR r=XPC|0| x=|0|');
        Observer.Expect('l11', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l12', 'NR r=XPC|0| x=XPA|20000|');
        Observer.Expect('l13', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l14', '#moved to XPC');
        Observer.Expect('l15', 'NR r=XPC|0| x=XPA|20000|');
        Observer.Expect('l16', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l17', '#new');
        Observer.Expect('l18', '#line');
        Observer.Expect('l19', 'IB,I,IA r=XPC|30000| x=XPA|20000| p=XPA|20000|');
        Observer.Expect('l20', '#close');
        Observer.Expect('stored', 'XPA|10000| XPA|20000| XPC|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostMoveXRec_CardHost_RowKeyPreviousEmpty()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesCard(Observer, 'XPC', 'K:XPC,K:XPB,P');
        Observer.Expect('l1', 'NR r=XPA|0| x=XPC|10000|');
        Observer.Expect('l2', 'GC r=XPA|0| x=XPA|0|');
        Observer.Expect('l3', 'NR r=XPA|0| x=|0|');
        Observer.Expect('l4', 'GC r=XPA|0| x=XPA|0|');
        Observer.Expect('l5', 'NR r=XPA|0| x=XPC|10000|');
        Observer.Expect('l6', 'GC r=XPA|0| x=XPA|0|');
        Observer.Expect('l7', '#moved to XPA');
        Observer.Expect('l8', 'NR r=XPA|0| x=XPC|10000|');
        Observer.Expect('l9', 'GC r=XPA|0| x=XPA|0|');
        Observer.Expect('l10', '#new');
        Observer.Expect('l11', '#line');
        Observer.Expect('l12', 'IB,I,IA r=XPA|30000| x=XPC|10000| p=XPC|10000|');
        Observer.Expect('l13', '#close');
        Observer.Expect('stored', 'XPA|30000| XPC|10000| XPC|20000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostMoveXRec_CardHost_RowKeyFirstEmpty()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesCard(Observer, 'XPD', 'K:XPD,K:XPC,F');
        Observer.Expect('l1', 'NR r=XPA|0| x=XPD|10000|');
        Observer.Expect('l2', 'GC r=XPA|0| x=XPA|0|');
        Observer.Expect('l3', 'NR r=XPA|0| x=|0|');
        Observer.Expect('l4', 'GC r=XPA|0| x=XPA|0|');
        Observer.Expect('l5', 'NR r=XPA|0| x=XPD|10000|');
        Observer.Expect('l6', 'GC r=XPA|0| x=XPA|0|');
        Observer.Expect('l7', '#moved to XPA');
        Observer.Expect('l8', 'NR r=XPA|0| x=XPD|10000|');
        Observer.Expect('l9', 'GC r=XPA|0| x=XPA|0|');
        Observer.Expect('l10', '#new');
        Observer.Expect('l11', '#line');
        Observer.Expect('l12', 'IB,I,IA r=XPA|30000| x=XPD|10000| p=XPD|10000|');
        Observer.Expect('l13', '#close');
        Observer.Expect('stored', 'XPA|30000| XPD|10000| XPD|20000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostMoveXRec_CardHost_RowNextNextEmpty()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesCard(Observer, 'XPA', 'N,N');
        Observer.Expect('l1', 'NR r=XPC|0| x=XPA|10000|');
        Observer.Expect('l2', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l3', 'NR r=XPC|0| x=|0|');
        Observer.Expect('l4', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l5', 'NR r=XPC|0| x=XPA|10000|');
        Observer.Expect('l6', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l7', '#moved to XPC');
        Observer.Expect('l8', 'NR r=XPC|0| x=XPA|10000|');
        Observer.Expect('l9', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l10', '#new');
        Observer.Expect('l11', '#line');
        Observer.Expect('l12', 'IB,I,IA r=XPC|30000| x=XPA|10000| p=XPA|10000|');
        Observer.Expect('l13', '#close');
        Observer.Expect('stored', 'XPA|10000| XPA|20000| XPC|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostMoveXRec_CardHost_EmptyKeyRow()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesCard(Observer, 'XPB', 'K:XPB');
        Observer.Expect('l1', 'GC r=XPB|10000| x=XPB|0|');
        Observer.Expect('l2', '#moved to XPB');
        Observer.Expect('l3', 'NR r=XPB|0| x=XPB|20000|');
        Observer.Expect('l4', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l5', '#new');
        Observer.Expect('l6', '#line');
        Observer.Expect('l7', 'IB,I,IA r=XPB|30000| x=XPB|10000| p=XPB|10000|');
        Observer.Expect('l8', '#close');
        Observer.Expect('stored', 'XPB|10000| XPB|20000| XPB|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostMoveXRec_CardHost_EmptyRecordRow()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesCard(Observer, 'XPB', 'R:XPB');
        Observer.Expect('l1', 'GC r=XPB|10000| x=XPB|0|');
        Observer.Expect('l2', '#moved to XPB');
        Observer.Expect('l3', 'NR r=XPB|0| x=XPB|20000|');
        Observer.Expect('l4', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l5', '#new');
        Observer.Expect('l6', '#line');
        Observer.Expect('l7', 'IB,I,IA r=XPB|30000| x=XPB|10000| p=XPB|10000|');
        Observer.Expect('l8', '#close');
        Observer.Expect('stored', 'XPB|10000| XPB|20000| XPB|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostMoveXRec_CardHost_EmptyNextRow()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesCard(Observer, 'XPB', 'N');
        Observer.Expect('l1', 'GC r=XPB|10000| x=XPB|0|');
        Observer.Expect('l2', '#moved to XPB');
        Observer.Expect('l3', 'NR r=XPB|0| x=XPB|20000|');
        Observer.Expect('l4', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l5', '#new');
        Observer.Expect('l6', '#line');
        Observer.Expect('l7', 'IB,I,IA r=XPB|30000| x=XPB|10000| p=XPB|10000|');
        Observer.Expect('l8', '#close');
        Observer.Expect('stored', 'XPB|10000| XPB|20000| XPB|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostMoveXRec_CardHost_EmptyLastRow()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesCard(Observer, 'XPD', 'L');
        Observer.Expect('l1', 'GC r=XPD|10000| x=XPD|0|');
        Observer.Expect('l2', '#moved to XPD');
        Observer.Expect('l3', 'NR r=XPD|0| x=XPD|20000|');
        Observer.Expect('l4', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l5', '#new');
        Observer.Expect('l6', '#line');
        Observer.Expect('l7', 'IB,I,IA r=XPD|30000| x=XPD|10000| p=XPD|10000|');
        Observer.Expect('l8', '#close');
        Observer.Expect('stored', 'XPD|10000| XPD|20000| XPD|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostMoveXRec_CardHost_RowKeyKeyRow()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesCard(Observer, 'XPA,XPC', 'K:XPB,K:XPC');
        Observer.Expect('l1', 'GC r=XPA|20000| x=XPA|10000|');
        Observer.Expect('l2', 'NR r=XPB|0| x=XPA|20000|');
        Observer.Expect('l3', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l4', 'NR r=XPB|0| x=|0|');
        Observer.Expect('l5', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l6', 'NR r=XPB|0| x=XPA|20000|');
        Observer.Expect('l7', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l8', 'GC r=XPC|10000| x=XPA|20000|');
        Observer.Expect('l9', '#moved to XPC');
        Observer.Expect('l10', 'NR r=XPC|0| x=XPC|20000|');
        Observer.Expect('l11', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l12', '#new');
        Observer.Expect('l13', '#line');
        Observer.Expect('l14', 'IB,I,IA r=XPC|30000| x=XPC|10000| p=XPC|10000|');
        Observer.Expect('l15', '#close');
        Observer.Expect('stored', 'XPA|10000| XPA|20000| XPC|10000| XPC|20000| XPC|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostMoveXRec_CardHost_RowKeyRecordRow()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesCard(Observer, 'XPA,XPC', 'K:XPB,R:XPC');
        Observer.Expect('l1', 'GC r=XPA|20000| x=XPA|10000|');
        Observer.Expect('l2', 'NR r=XPB|0| x=XPA|20000|');
        Observer.Expect('l3', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l4', 'NR r=XPB|0| x=|0|');
        Observer.Expect('l5', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l6', 'NR r=XPB|0| x=XPA|20000|');
        Observer.Expect('l7', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l8', 'GC r=XPC|10000| x=XPA|20000|');
        Observer.Expect('l9', '#moved to XPC');
        Observer.Expect('l10', 'NR r=XPC|0| x=XPC|20000|');
        Observer.Expect('l11', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l12', '#new');
        Observer.Expect('l13', '#line');
        Observer.Expect('l14', 'IB,I,IA r=XPC|30000| x=XPC|10000| p=XPC|10000|');
        Observer.Expect('l15', '#close');
        Observer.Expect('stored', 'XPA|10000| XPA|20000| XPC|10000| XPC|20000| XPC|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostMoveXRec_CardHost_RowKeyNextRow()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesCard(Observer, 'XPA,XPC', 'K:XPB,N');
        Observer.Expect('l1', 'GC r=XPC|10000| x=XPA|10000|');
        Observer.Expect('l2', '#moved to XPC');
        Observer.Expect('l3', 'NR r=XPC|0| x=XPC|20000|');
        Observer.Expect('l4', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l5', '#new');
        Observer.Expect('l6', '#line');
        Observer.Expect('l7', 'IB,I,IA r=XPC|30000| x=XPC|10000| p=XPC|10000|');
        Observer.Expect('l8', '#close');
        Observer.Expect('stored', 'XPA|10000| XPA|20000| XPC|10000| XPC|20000| XPC|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostMoveXRec_CardHost_RowKeyLastRow()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesCard(Observer, 'XPA,XPD', 'K:XPB,L');
        Observer.Expect('l1', 'GC r=XPD|10000| x=XPA|10000|');
        Observer.Expect('l2', '#moved to XPD');
        Observer.Expect('l3', 'NR r=XPD|0| x=XPD|20000|');
        Observer.Expect('l4', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l5', '#new');
        Observer.Expect('l6', '#line');
        Observer.Expect('l7', 'IB,I,IA r=XPD|30000| x=XPD|10000| p=XPD|10000|');
        Observer.Expect('l8', '#close');
        Observer.Expect('stored', 'XPA|10000| XPA|20000| XPD|10000| XPD|20000| XPD|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostMoveXRec_CardHost_RowKeyPreviousRow()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesCard(Observer, 'XPA,XPC', 'K:XPC,K:XPB,P');
        Observer.Expect('l1', 'GC r=XPA|20000| x=XPA|20000|');
        Observer.Expect('l2', '#moved to XPA');
        Observer.Expect('l3', 'NR r=XPA|0| x=XPA|20000|');
        Observer.Expect('l4', 'GC r=XPA|0| x=XPA|0|');
        Observer.Expect('l5', '#new');
        Observer.Expect('l6', '#line');
        Observer.Expect('l7', 'IB,I,IA r=XPA|30000| x=XPA|20000| p=XPA|20000|');
        Observer.Expect('l8', '#close');
        Observer.Expect('stored', 'XPA|10000| XPA|20000| XPA|30000| XPC|10000| XPC|20000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostMoveXRec_CardHost_RowKeyFirstRow()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesCard(Observer, 'XPA,XPD', 'K:XPD,K:XPC,F');
        Observer.Expect('l1', 'GC r=XPA|20000| x=XPA|20000|');
        Observer.Expect('l2', '#moved to XPA');
        Observer.Expect('l3', 'NR r=XPA|0| x=XPA|20000|');
        Observer.Expect('l4', 'GC r=XPA|0| x=XPA|0|');
        Observer.Expect('l5', '#new');
        Observer.Expect('l6', '#line');
        Observer.Expect('l7', 'IB,I,IA r=XPA|30000| x=XPA|20000| p=XPA|20000|');
        Observer.Expect('l8', '#close');
        Observer.Expect('stored', 'XPA|10000| XPA|20000| XPA|30000| XPD|10000| XPD|20000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostMoveXRec_DocumentHost_EmptyKeyEmpty()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesDocument(Observer, '', 'K:XPB');
        Observer.Expect('l1', 'NR r=XPB|0| x=|0|');
        Observer.Expect('l2', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l3', 'NR r=XPB|0| x=|0|');
        Observer.Expect('l4', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l5', 'NR r=XPB|0| x=|0|');
        Observer.Expect('l6', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l7', '#moved to XPB');
        Observer.Expect('l8', 'NR r=XPB|0| x=|0|');
        Observer.Expect('l9', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l10', '#new');
        Observer.Expect('l11', '#line');
        Observer.Expect('l12', 'IB,I,IA r=XPB|30000| x=XPB|0| p=XPB|0|');
        Observer.Expect('l13', '#close');
        Observer.Expect('stored', 'XPB|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostMoveXRec_DocumentHost_EmptyRecordEmpty()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesDocument(Observer, '', 'R:XPB');
        Observer.Expect('l1', 'NR r=XPB|0| x=|0|');
        Observer.Expect('l2', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l3', 'NR r=XPB|0| x=|0|');
        Observer.Expect('l4', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l5', 'NR r=XPB|0| x=|0|');
        Observer.Expect('l6', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l7', '#moved to XPB');
        Observer.Expect('l8', 'NR r=XPB|0| x=|0|');
        Observer.Expect('l9', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l10', '#new');
        Observer.Expect('l11', '#line');
        Observer.Expect('l12', 'IB,I,IA r=XPB|30000| x=XPB|0| p=XPB|0|');
        Observer.Expect('l13', '#close');
        Observer.Expect('stored', 'XPB|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostMoveXRec_DocumentHost_EmptyNextEmpty()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesDocument(Observer, '', 'N');
        Observer.Expect('l1', 'NR r=XPB|0| x=|0|');
        Observer.Expect('l2', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l3', 'NR r=XPB|0| x=|0|');
        Observer.Expect('l4', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l5', 'NR r=XPB|0| x=|0|');
        Observer.Expect('l6', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l7', '#moved to XPB');
        Observer.Expect('l8', 'NR r=XPB|0| x=|0|');
        Observer.Expect('l9', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l10', '#new');
        Observer.Expect('l11', '#line');
        Observer.Expect('l12', 'IB,I,IA r=XPB|30000| x=XPB|0| p=XPB|0|');
        Observer.Expect('l13', '#close');
        Observer.Expect('stored', 'XPB|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostMoveXRec_DocumentHost_EmptyLastEmpty()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesDocument(Observer, '', 'L');
        Observer.Expect('l1', 'NR r=XPD|0| x=|0|');
        Observer.Expect('l2', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l3', 'NR r=XPD|0| x=|0|');
        Observer.Expect('l4', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l5', 'NR r=XPD|0| x=|0|');
        Observer.Expect('l6', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l7', '#moved to XPD');
        Observer.Expect('l8', 'NR r=XPD|0| x=|0|');
        Observer.Expect('l9', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l10', '#new');
        Observer.Expect('l11', '#line');
        Observer.Expect('l12', 'IB,I,IA r=XPD|30000| x=XPD|0| p=XPD|0|');
        Observer.Expect('l13', '#close');
        Observer.Expect('stored', 'XPD|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostMoveXRec_DocumentHost_EmptyPreviousEmpty()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesDocument(Observer, '', 'K:XPB,P');
        Observer.Expect('l1', 'NR r=XPA|0| x=|0|');
        Observer.Expect('l2', 'GC r=XPA|0| x=XPA|0|');
        Observer.Expect('l3', 'NR r=XPA|0| x=|0|');
        Observer.Expect('l4', 'GC r=XPA|0| x=XPA|0|');
        Observer.Expect('l5', 'NR r=XPA|0| x=|0|');
        Observer.Expect('l6', 'GC r=XPA|0| x=XPA|0|');
        Observer.Expect('l7', '#moved to XPA');
        Observer.Expect('l8', 'NR r=XPA|0| x=|0|');
        Observer.Expect('l9', 'GC r=XPA|0| x=XPA|0|');
        Observer.Expect('l10', '#new');
        Observer.Expect('l11', '#line');
        Observer.Expect('l12', 'IB,I,IA r=XPA|30000| x=XPA|0| p=XPA|0|');
        Observer.Expect('l13', '#close');
        Observer.Expect('stored', 'XPA|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostMoveXRec_DocumentHost_EmptyFirstEmpty()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesDocument(Observer, '', 'K:XPC,F');
        Observer.Expect('l1', 'NR r=XPA|0| x=|0|');
        Observer.Expect('l2', 'GC r=XPA|0| x=XPA|0|');
        Observer.Expect('l3', 'NR r=XPA|0| x=|0|');
        Observer.Expect('l4', 'GC r=XPA|0| x=XPA|0|');
        Observer.Expect('l5', 'NR r=XPA|0| x=|0|');
        Observer.Expect('l6', 'GC r=XPA|0| x=XPA|0|');
        Observer.Expect('l7', '#moved to XPA');
        Observer.Expect('l8', 'NR r=XPA|0| x=|0|');
        Observer.Expect('l9', 'GC r=XPA|0| x=XPA|0|');
        Observer.Expect('l10', '#new');
        Observer.Expect('l11', '#line');
        Observer.Expect('l12', 'IB,I,IA r=XPA|30000| x=XPA|0| p=XPA|0|');
        Observer.Expect('l13', '#close');
        Observer.Expect('stored', 'XPA|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostMoveXRec_DocumentHost_RowKeyKeyEmpty()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesDocument(Observer, 'XPA', 'K:XPB,K:XPC');
        Observer.Expect('l1', 'GC r=XPA|20000| x=XPA|10000|');
        Observer.Expect('l2', 'NR r=XPB|0| x=XPA|20000|');
        Observer.Expect('l3', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l4', 'NR r=XPB|0| x=|0|');
        Observer.Expect('l5', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l6', 'NR r=XPB|0| x=XPA|20000|');
        Observer.Expect('l7', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l8', 'NR r=XPC|0| x=XPA|20000|');
        Observer.Expect('l9', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l10', 'NR r=XPC|0| x=|0|');
        Observer.Expect('l11', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l12', 'NR r=XPC|0| x=XPA|20000|');
        Observer.Expect('l13', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l14', '#moved to XPC');
        Observer.Expect('l15', 'NR r=XPC|0| x=XPA|20000|');
        Observer.Expect('l16', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l17', '#new');
        Observer.Expect('l18', '#line');
        Observer.Expect('l19', 'IB,I,IA r=XPC|30000| x=XPA|20000| p=XPA|20000|');
        Observer.Expect('l20', '#close');
        Observer.Expect('stored', 'XPA|10000| XPA|20000| XPC|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostMoveXRec_DocumentHost_RowKeyNextEmpty()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesDocument(Observer, 'XPA', 'K:XPB,N');
        Observer.Expect('l1', 'NR r=XPC|0| x=XPA|10000|');
        Observer.Expect('l2', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l3', 'NR r=XPC|0| x=|0|');
        Observer.Expect('l4', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l5', 'NR r=XPC|0| x=XPA|10000|');
        Observer.Expect('l6', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l7', '#moved to XPC');
        Observer.Expect('l8', 'NR r=XPC|0| x=XPA|10000|');
        Observer.Expect('l9', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l10', '#new');
        Observer.Expect('l11', '#line');
        Observer.Expect('l12', 'IB,I,IA r=XPC|30000| x=XPA|10000| p=XPA|10000|');
        Observer.Expect('l13', '#close');
        Observer.Expect('stored', 'XPA|10000| XPA|20000| XPC|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostMoveXRec_DocumentHost_RowKeyLastEmpty()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesDocument(Observer, 'XPA', 'K:XPB,L');
        Observer.Expect('l1', 'NR r=XPD|0| x=XPA|10000|');
        Observer.Expect('l2', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l3', 'NR r=XPD|0| x=|0|');
        Observer.Expect('l4', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l5', 'NR r=XPD|0| x=XPA|10000|');
        Observer.Expect('l6', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l7', '#moved to XPD');
        Observer.Expect('l8', 'NR r=XPD|0| x=XPA|10000|');
        Observer.Expect('l9', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l10', '#new');
        Observer.Expect('l11', '#line');
        Observer.Expect('l12', 'IB,I,IA r=XPD|30000| x=XPA|10000| p=XPA|10000|');
        Observer.Expect('l13', '#close');
        Observer.Expect('stored', 'XPA|10000| XPA|20000| XPD|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostMoveXRec_DocumentHost_RowKeyRecordEmpty()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesDocument(Observer, 'XPA', 'K:XPB,R:XPC');
        Observer.Expect('l1', 'GC r=XPA|20000| x=XPA|10000|');
        Observer.Expect('l2', 'NR r=XPB|0| x=XPA|20000|');
        Observer.Expect('l3', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l4', 'NR r=XPB|0| x=|0|');
        Observer.Expect('l5', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l6', 'NR r=XPB|0| x=XPA|20000|');
        Observer.Expect('l7', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l8', 'NR r=XPC|0| x=XPA|20000|');
        Observer.Expect('l9', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l10', 'NR r=XPC|0| x=|0|');
        Observer.Expect('l11', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l12', 'NR r=XPC|0| x=XPA|20000|');
        Observer.Expect('l13', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l14', '#moved to XPC');
        Observer.Expect('l15', 'NR r=XPC|0| x=XPA|20000|');
        Observer.Expect('l16', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l17', '#new');
        Observer.Expect('l18', '#line');
        Observer.Expect('l19', 'IB,I,IA r=XPC|30000| x=XPA|20000| p=XPA|20000|');
        Observer.Expect('l20', '#close');
        Observer.Expect('stored', 'XPA|10000| XPA|20000| XPC|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostMoveXRec_DocumentHost_RowKeyPreviousEmpty()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesDocument(Observer, 'XPC', 'K:XPC,K:XPB,P');
        Observer.Expect('l1', 'NR r=XPA|0| x=XPC|10000|');
        Observer.Expect('l2', 'GC r=XPA|0| x=XPA|0|');
        Observer.Expect('l3', 'NR r=XPA|0| x=|0|');
        Observer.Expect('l4', 'GC r=XPA|0| x=XPA|0|');
        Observer.Expect('l5', 'NR r=XPA|0| x=XPC|10000|');
        Observer.Expect('l6', 'GC r=XPA|0| x=XPA|0|');
        Observer.Expect('l7', '#moved to XPA');
        Observer.Expect('l8', 'NR r=XPA|0| x=XPC|10000|');
        Observer.Expect('l9', 'GC r=XPA|0| x=XPA|0|');
        Observer.Expect('l10', '#new');
        Observer.Expect('l11', '#line');
        Observer.Expect('l12', 'IB,I,IA r=XPA|30000| x=XPC|10000| p=XPC|10000|');
        Observer.Expect('l13', '#close');
        Observer.Expect('stored', 'XPA|30000| XPC|10000| XPC|20000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostMoveXRec_DocumentHost_RowKeyFirstEmpty()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesDocument(Observer, 'XPD', 'K:XPD,K:XPC,F');
        Observer.Expect('l1', 'NR r=XPA|0| x=XPD|10000|');
        Observer.Expect('l2', 'GC r=XPA|0| x=XPA|0|');
        Observer.Expect('l3', 'NR r=XPA|0| x=|0|');
        Observer.Expect('l4', 'GC r=XPA|0| x=XPA|0|');
        Observer.Expect('l5', 'NR r=XPA|0| x=XPD|10000|');
        Observer.Expect('l6', 'GC r=XPA|0| x=XPA|0|');
        Observer.Expect('l7', '#moved to XPA');
        Observer.Expect('l8', 'NR r=XPA|0| x=XPD|10000|');
        Observer.Expect('l9', 'GC r=XPA|0| x=XPA|0|');
        Observer.Expect('l10', '#new');
        Observer.Expect('l11', '#line');
        Observer.Expect('l12', 'IB,I,IA r=XPA|30000| x=XPD|10000| p=XPD|10000|');
        Observer.Expect('l13', '#close');
        Observer.Expect('stored', 'XPA|30000| XPD|10000| XPD|20000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostMoveXRec_DocumentHost_RowNextNextEmpty()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesDocument(Observer, 'XPA', 'N,N');
        Observer.Expect('l1', 'NR r=XPC|0| x=XPA|10000|');
        Observer.Expect('l2', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l3', 'NR r=XPC|0| x=|0|');
        Observer.Expect('l4', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l5', 'NR r=XPC|0| x=XPA|10000|');
        Observer.Expect('l6', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l7', '#moved to XPC');
        Observer.Expect('l8', 'NR r=XPC|0| x=XPA|10000|');
        Observer.Expect('l9', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l10', '#new');
        Observer.Expect('l11', '#line');
        Observer.Expect('l12', 'IB,I,IA r=XPC|30000| x=XPA|10000| p=XPA|10000|');
        Observer.Expect('l13', '#close');
        Observer.Expect('stored', 'XPA|10000| XPA|20000| XPC|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostMoveXRec_DocumentHost_EmptyKeyRow()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesDocument(Observer, 'XPB', 'K:XPB');
        Observer.Expect('l1', 'GC r=XPB|10000| x=XPB|0|');
        Observer.Expect('l2', '#moved to XPB');
        Observer.Expect('l3', 'NR r=XPB|0| x=XPB|20000|');
        Observer.Expect('l4', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l5', '#new');
        Observer.Expect('l6', '#line');
        Observer.Expect('l7', 'IB,I,IA r=XPB|30000| x=XPB|10000| p=XPB|10000|');
        Observer.Expect('l8', '#close');
        Observer.Expect('stored', 'XPB|10000| XPB|20000| XPB|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostMoveXRec_DocumentHost_EmptyRecordRow()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesDocument(Observer, 'XPB', 'R:XPB');
        Observer.Expect('l1', 'GC r=XPB|10000| x=XPB|0|');
        Observer.Expect('l2', '#moved to XPB');
        Observer.Expect('l3', 'NR r=XPB|0| x=XPB|20000|');
        Observer.Expect('l4', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l5', '#new');
        Observer.Expect('l6', '#line');
        Observer.Expect('l7', 'IB,I,IA r=XPB|30000| x=XPB|10000| p=XPB|10000|');
        Observer.Expect('l8', '#close');
        Observer.Expect('stored', 'XPB|10000| XPB|20000| XPB|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostMoveXRec_DocumentHost_EmptyNextRow()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesDocument(Observer, 'XPB', 'N');
        Observer.Expect('l1', 'GC r=XPB|10000| x=XPB|0|');
        Observer.Expect('l2', '#moved to XPB');
        Observer.Expect('l3', 'NR r=XPB|0| x=XPB|20000|');
        Observer.Expect('l4', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l5', '#new');
        Observer.Expect('l6', '#line');
        Observer.Expect('l7', 'IB,I,IA r=XPB|30000| x=XPB|10000| p=XPB|10000|');
        Observer.Expect('l8', '#close');
        Observer.Expect('stored', 'XPB|10000| XPB|20000| XPB|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostMoveXRec_DocumentHost_EmptyLastRow()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesDocument(Observer, 'XPD', 'L');
        Observer.Expect('l1', 'GC r=XPD|10000| x=XPD|0|');
        Observer.Expect('l2', '#moved to XPD');
        Observer.Expect('l3', 'NR r=XPD|0| x=XPD|20000|');
        Observer.Expect('l4', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l5', '#new');
        Observer.Expect('l6', '#line');
        Observer.Expect('l7', 'IB,I,IA r=XPD|30000| x=XPD|10000| p=XPD|10000|');
        Observer.Expect('l8', '#close');
        Observer.Expect('stored', 'XPD|10000| XPD|20000| XPD|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostMoveXRec_DocumentHost_RowKeyKeyRow()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesDocument(Observer, 'XPA,XPC', 'K:XPB,K:XPC');
        Observer.Expect('l1', 'GC r=XPA|20000| x=XPA|10000|');
        Observer.Expect('l2', 'NR r=XPB|0| x=XPA|20000|');
        Observer.Expect('l3', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l4', 'NR r=XPB|0| x=|0|');
        Observer.Expect('l5', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l6', 'NR r=XPB|0| x=XPA|20000|');
        Observer.Expect('l7', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l8', 'GC r=XPC|10000| x=XPA|20000|');
        Observer.Expect('l9', '#moved to XPC');
        Observer.Expect('l10', 'NR r=XPC|0| x=XPC|20000|');
        Observer.Expect('l11', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l12', '#new');
        Observer.Expect('l13', '#line');
        Observer.Expect('l14', 'IB,I,IA r=XPC|30000| x=XPC|10000| p=XPC|10000|');
        Observer.Expect('l15', '#close');
        Observer.Expect('stored', 'XPA|10000| XPA|20000| XPC|10000| XPC|20000| XPC|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostMoveXRec_DocumentHost_RowKeyRecordRow()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesDocument(Observer, 'XPA,XPC', 'K:XPB,R:XPC');
        Observer.Expect('l1', 'GC r=XPA|20000| x=XPA|10000|');
        Observer.Expect('l2', 'NR r=XPB|0| x=XPA|20000|');
        Observer.Expect('l3', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l4', 'NR r=XPB|0| x=|0|');
        Observer.Expect('l5', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l6', 'NR r=XPB|0| x=XPA|20000|');
        Observer.Expect('l7', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l8', 'GC r=XPC|10000| x=XPA|20000|');
        Observer.Expect('l9', '#moved to XPC');
        Observer.Expect('l10', 'NR r=XPC|0| x=XPC|20000|');
        Observer.Expect('l11', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l12', '#new');
        Observer.Expect('l13', '#line');
        Observer.Expect('l14', 'IB,I,IA r=XPC|30000| x=XPC|10000| p=XPC|10000|');
        Observer.Expect('l15', '#close');
        Observer.Expect('stored', 'XPA|10000| XPA|20000| XPC|10000| XPC|20000| XPC|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostMoveXRec_DocumentHost_RowKeyNextRow()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesDocument(Observer, 'XPA,XPC', 'K:XPB,N');
        Observer.Expect('l1', 'GC r=XPC|10000| x=XPA|10000|');
        Observer.Expect('l2', '#moved to XPC');
        Observer.Expect('l3', 'NR r=XPC|0| x=XPC|20000|');
        Observer.Expect('l4', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l5', '#new');
        Observer.Expect('l6', '#line');
        Observer.Expect('l7', 'IB,I,IA r=XPC|30000| x=XPC|10000| p=XPC|10000|');
        Observer.Expect('l8', '#close');
        Observer.Expect('stored', 'XPA|10000| XPA|20000| XPC|10000| XPC|20000| XPC|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostMoveXRec_DocumentHost_RowKeyLastRow()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesDocument(Observer, 'XPA,XPD', 'K:XPB,L');
        Observer.Expect('l1', 'GC r=XPD|10000| x=XPA|10000|');
        Observer.Expect('l2', '#moved to XPD');
        Observer.Expect('l3', 'NR r=XPD|0| x=XPD|20000|');
        Observer.Expect('l4', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l5', '#new');
        Observer.Expect('l6', '#line');
        Observer.Expect('l7', 'IB,I,IA r=XPD|30000| x=XPD|10000| p=XPD|10000|');
        Observer.Expect('l8', '#close');
        Observer.Expect('stored', 'XPA|10000| XPA|20000| XPD|10000| XPD|20000| XPD|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostMoveXRec_DocumentHost_RowKeyPreviousRow()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesDocument(Observer, 'XPA,XPC', 'K:XPC,K:XPB,P');
        Observer.Expect('l1', 'GC r=XPA|20000| x=XPA|20000|');
        Observer.Expect('l2', '#moved to XPA');
        Observer.Expect('l3', 'NR r=XPA|0| x=XPA|20000|');
        Observer.Expect('l4', 'GC r=XPA|0| x=XPA|0|');
        Observer.Expect('l5', '#new');
        Observer.Expect('l6', '#line');
        Observer.Expect('l7', 'IB,I,IA r=XPA|30000| x=XPA|20000| p=XPA|20000|');
        Observer.Expect('l8', '#close');
        Observer.Expect('stored', 'XPA|10000| XPA|20000| XPA|30000| XPC|10000| XPC|20000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostMoveXRec_DocumentHost_RowKeyFirstRow()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesDocument(Observer, 'XPA,XPD', 'K:XPD,K:XPC,F');
        Observer.Expect('l1', 'GC r=XPA|20000| x=XPA|20000|');
        Observer.Expect('l2', '#moved to XPA');
        Observer.Expect('l3', 'NR r=XPA|0| x=XPA|20000|');
        Observer.Expect('l4', 'GC r=XPA|0| x=XPA|0|');
        Observer.Expect('l5', '#new');
        Observer.Expect('l6', '#line');
        Observer.Expect('l7', 'IB,I,IA r=XPA|30000| x=XPA|20000| p=XPA|20000|');
        Observer.Expect('l8', '#close');
        Observer.Expect('stored', 'XPA|10000| XPA|20000| XPA|30000| XPD|10000| XPD|20000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostWalkXRec_CardHost_GoToKey_Rows_FromFirst()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesCard(Observer, 'XPA', 'K:XPC', 3);
        Observer.Expect('l1', 'NR r=XPB|0| x=XPA|10000|');
        Observer.Expect('l2', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l3', 'NR r=XPB|0| x=|0|');
        Observer.Expect('l4', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l5', 'NR r=XPB|0| x=XPA|10000|');
        Observer.Expect('l6', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l7', 'NR r=XPC|0| x=XPA|10000|');
        Observer.Expect('l8', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l9', 'NR r=XPC|0| x=|0|');
        Observer.Expect('l10', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l11', 'NR r=XPC|0| x=XPA|10000|');
        Observer.Expect('l12', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l13', '#moved to XPC');
        Observer.Expect('l14', 'NR r=XPC|0| x=XPA|10000|');
        Observer.Expect('l15', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l16', '#new');
        Observer.Expect('l17', '#line');
        Observer.Expect('l18', 'IB,I,IA r=XPC|30000| x=XPA|10000| p=XPA|10000|');
        Observer.Expect('l19', '#close');
        Observer.Expect('stored', 'XPA|10000| XPA|20000| XPA|25000| XPC|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostWalkXRec_CardHost_GoToRecord_Rows_FromFirst()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesCard(Observer, 'XPA', 'R:XPC', 3);
        Observer.Expect('l1', 'NR r=XPB|0| x=XPA|10000|');
        Observer.Expect('l2', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l3', 'NR r=XPB|0| x=|0|');
        Observer.Expect('l4', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l5', 'NR r=XPB|0| x=XPA|10000|');
        Observer.Expect('l6', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l7', 'NR r=XPC|0| x=XPA|10000|');
        Observer.Expect('l8', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l9', 'NR r=XPC|0| x=|0|');
        Observer.Expect('l10', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l11', 'NR r=XPC|0| x=XPA|10000|');
        Observer.Expect('l12', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l13', '#moved to XPC');
        Observer.Expect('l14', 'NR r=XPC|0| x=XPA|10000|');
        Observer.Expect('l15', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l16', '#new');
        Observer.Expect('l17', '#line');
        Observer.Expect('l18', 'IB,I,IA r=XPC|30000| x=XPA|10000| p=XPA|10000|');
        Observer.Expect('l19', '#close');
        Observer.Expect('stored', 'XPA|10000| XPA|20000| XPA|25000| XPC|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostWalkXRec_CardHost_GoToKey_RowsRows_FromFirst()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesCard(Observer, 'XPA,XPB', 'K:XPC', 3);
        Observer.Expect('l1', 'GC r=XPB|10000| x=XPA|10000|');
        Observer.Expect('l2', 'NR r=XPC|0| x=XPB|10000|');
        Observer.Expect('l3', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l4', 'NR r=XPC|0| x=|0|');
        Observer.Expect('l5', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l6', 'NR r=XPC|0| x=XPB|10000|');
        Observer.Expect('l7', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l8', '#moved to XPC');
        Observer.Expect('l9', 'NR r=XPC|0| x=XPB|10000|');
        Observer.Expect('l10', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l11', '#new');
        Observer.Expect('l12', '#line');
        Observer.Expect('l13', 'IB,I,IA r=XPC|30000| x=XPB|10000| p=XPB|10000|');
        Observer.Expect('l14', '#close');
        Observer.Expect('stored', 'XPA|10000| XPA|20000| XPA|25000| XPB|10000| XPB|20000| XPB|25000| XPC|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostWalkXRec_CardHost_GoToRecord_RowsRows_FromFirst()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesCard(Observer, 'XPA,XPB', 'R:XPC', 3);
        Observer.Expect('l1', 'GC r=XPB|10000| x=XPA|10000|');
        Observer.Expect('l2', 'NR r=XPC|0| x=XPB|10000|');
        Observer.Expect('l3', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l4', 'NR r=XPC|0| x=|0|');
        Observer.Expect('l5', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l6', 'NR r=XPC|0| x=XPB|10000|');
        Observer.Expect('l7', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l8', '#moved to XPC');
        Observer.Expect('l9', 'NR r=XPC|0| x=XPB|10000|');
        Observer.Expect('l10', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l11', '#new');
        Observer.Expect('l12', '#line');
        Observer.Expect('l13', 'IB,I,IA r=XPC|30000| x=XPB|10000| p=XPB|10000|');
        Observer.Expect('l14', '#close');
        Observer.Expect('stored', 'XPA|10000| XPA|20000| XPA|25000| XPB|10000| XPB|20000| XPB|25000| XPC|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostWalkXRec_CardHost_GoToKey_RowsRows_FromSecond()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesCard(Observer, 'XPA,XPB', 'K:XPB,K:XPC', 3);
        Observer.Expect('l1', 'GC r=XPA|25000| x=XPB|10000|');
        Observer.Expect('l2', 'GC r=XPB|10000| x=XPA|25000|');
        Observer.Expect('l3', 'NR r=XPC|0| x=XPB|10000|');
        Observer.Expect('l4', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l5', 'NR r=XPC|0| x=|0|');
        Observer.Expect('l6', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l7', 'NR r=XPC|0| x=XPB|10000|');
        Observer.Expect('l8', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l9', '#moved to XPC');
        Observer.Expect('l10', 'NR r=XPC|0| x=XPB|10000|');
        Observer.Expect('l11', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l12', '#new');
        Observer.Expect('l13', '#line');
        Observer.Expect('l14', 'IB,I,IA r=XPC|30000| x=XPB|10000| p=XPB|10000|');
        Observer.Expect('l15', '#close');
        Observer.Expect('stored', 'XPA|10000| XPA|20000| XPA|25000| XPB|10000| XPB|20000| XPB|25000| XPC|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostWalkXRec_CardHost_GoToRecord_RowsRows_FromSecond()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesCard(Observer, 'XPA,XPB', 'K:XPB,R:XPC', 3);
        Observer.Expect('l1', 'GC r=XPA|25000| x=XPB|10000|');
        Observer.Expect('l2', 'GC r=XPB|10000| x=XPA|25000|');
        Observer.Expect('l3', 'NR r=XPC|0| x=XPB|10000|');
        Observer.Expect('l4', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l5', 'NR r=XPC|0| x=|0|');
        Observer.Expect('l6', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l7', 'NR r=XPC|0| x=XPB|10000|');
        Observer.Expect('l8', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l9', '#moved to XPC');
        Observer.Expect('l10', 'NR r=XPC|0| x=XPB|10000|');
        Observer.Expect('l11', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l12', '#new');
        Observer.Expect('l13', '#line');
        Observer.Expect('l14', 'IB,I,IA r=XPC|30000| x=XPB|10000| p=XPB|10000|');
        Observer.Expect('l15', '#close');
        Observer.Expect('stored', 'XPA|10000| XPA|20000| XPA|25000| XPB|10000| XPB|20000| XPB|25000| XPC|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostWalkXRec_CardHost_GoToKey_RowsRows_FromLast()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesCard(Observer, 'XPA,XPB', 'L,K:XPC', 3);
        Observer.Expect('l1', 'GC r=XPA|25000| x=XPA|10000|');
        Observer.Expect('l2', 'GC r=XPB|10000| x=XPA|25000|');
        Observer.Expect('l3', 'NR r=XPC|0| x=XPB|10000|');
        Observer.Expect('l4', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l5', 'NR r=XPC|0| x=|0|');
        Observer.Expect('l6', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l7', 'NR r=XPC|0| x=XPB|10000|');
        Observer.Expect('l8', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l9', '#moved to XPC');
        Observer.Expect('l10', 'NR r=XPC|0| x=XPB|10000|');
        Observer.Expect('l11', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l12', '#new');
        Observer.Expect('l13', '#line');
        Observer.Expect('l14', 'IB,I,IA r=XPC|30000| x=XPB|10000| p=XPB|10000|');
        Observer.Expect('l15', '#close');
        Observer.Expect('stored', 'XPA|10000| XPA|20000| XPA|25000| XPB|10000| XPB|20000| XPB|25000| XPC|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostWalkXRec_CardHost_GoToRecord_RowsRows_FromLast()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesCard(Observer, 'XPA,XPB', 'L,R:XPC', 3);
        Observer.Expect('l1', 'GC r=XPA|25000| x=XPA|10000|');
        Observer.Expect('l2', 'GC r=XPB|10000| x=XPA|25000|');
        Observer.Expect('l3', 'NR r=XPC|0| x=XPB|10000|');
        Observer.Expect('l4', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l5', 'NR r=XPC|0| x=|0|');
        Observer.Expect('l6', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l7', 'NR r=XPC|0| x=XPB|10000|');
        Observer.Expect('l8', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l9', '#moved to XPC');
        Observer.Expect('l10', 'NR r=XPC|0| x=XPB|10000|');
        Observer.Expect('l11', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l12', '#new');
        Observer.Expect('l13', '#line');
        Observer.Expect('l14', 'IB,I,IA r=XPC|30000| x=XPB|10000| p=XPB|10000|');
        Observer.Expect('l15', '#close');
        Observer.Expect('stored', 'XPA|10000| XPA|20000| XPA|25000| XPB|10000| XPB|20000| XPB|25000| XPC|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostWalkXRec_CardHost_GoToKey_NoneRows_FromFirst()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesCard(Observer, 'XPB', 'K:XPC', 3);
        Observer.Expect('l1', 'GC r=XPB|10000| x=XPB|0|');
        Observer.Expect('l2', 'NR r=XPC|0| x=XPB|10000|');
        Observer.Expect('l3', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l4', 'NR r=XPC|0| x=|0|');
        Observer.Expect('l5', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l6', 'NR r=XPC|0| x=XPB|10000|');
        Observer.Expect('l7', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l8', '#moved to XPC');
        Observer.Expect('l9', 'NR r=XPC|0| x=XPB|10000|');
        Observer.Expect('l10', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l11', '#new');
        Observer.Expect('l12', '#line');
        Observer.Expect('l13', 'IB,I,IA r=XPC|30000| x=XPB|10000| p=XPB|10000|');
        Observer.Expect('l14', '#close');
        Observer.Expect('stored', 'XPB|10000| XPB|20000| XPB|25000| XPC|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostWalkXRec_CardHost_GoToRecord_NoneRows_FromFirst()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesCard(Observer, 'XPB', 'R:XPC', 3);
        Observer.Expect('l1', 'GC r=XPB|10000| x=XPB|0|');
        Observer.Expect('l2', 'NR r=XPC|0| x=XPB|10000|');
        Observer.Expect('l3', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l4', 'NR r=XPC|0| x=|0|');
        Observer.Expect('l5', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l6', 'NR r=XPC|0| x=XPB|10000|');
        Observer.Expect('l7', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l8', '#moved to XPC');
        Observer.Expect('l9', 'NR r=XPC|0| x=XPB|10000|');
        Observer.Expect('l10', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l11', '#new');
        Observer.Expect('l12', '#line');
        Observer.Expect('l13', 'IB,I,IA r=XPC|30000| x=XPB|10000| p=XPB|10000|');
        Observer.Expect('l14', '#close');
        Observer.Expect('stored', 'XPB|10000| XPB|20000| XPB|25000| XPC|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostWalkXRec_CardHost_GoToKey_NoneRows_FromLast()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesCard(Observer, 'XPB', 'L,K:XPC', 3);
        Observer.Expect('l1', 'NR r=XPA|0| x=|0|');
        Observer.Expect('l2', 'GC r=XPA|0| x=XPA|0|');
        Observer.Expect('l3', 'NR r=XPA|0| x=|0|');
        Observer.Expect('l4', 'GC r=XPA|0| x=XPA|0|');
        Observer.Expect('l5', 'NR r=XPA|0| x=|0|');
        Observer.Expect('l6', 'GC r=XPA|0| x=XPA|0|');
        Observer.Expect('l7', 'GC r=XPB|10000| x=XPB|0|');
        Observer.Expect('l8', 'NR r=XPC|0| x=XPB|10000|');
        Observer.Expect('l9', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l10', 'NR r=XPC|0| x=|0|');
        Observer.Expect('l11', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l12', 'NR r=XPC|0| x=XPB|10000|');
        Observer.Expect('l13', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l14', '#moved to XPC');
        Observer.Expect('l15', 'NR r=XPC|0| x=XPB|10000|');
        Observer.Expect('l16', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l17', '#new');
        Observer.Expect('l18', '#line');
        Observer.Expect('l19', 'IB,I,IA r=XPC|30000| x=XPB|10000| p=XPB|10000|');
        Observer.Expect('l20', '#close');
        Observer.Expect('stored', 'XPB|10000| XPB|20000| XPB|25000| XPC|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostWalkXRec_CardHost_GoToRecord_NoneRows_FromLast()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesCard(Observer, 'XPB', 'L,R:XPC', 3);
        Observer.Expect('l1', 'NR r=XPA|0| x=|0|');
        Observer.Expect('l2', 'GC r=XPA|0| x=XPA|0|');
        Observer.Expect('l3', 'NR r=XPA|0| x=|0|');
        Observer.Expect('l4', 'GC r=XPA|0| x=XPA|0|');
        Observer.Expect('l5', 'NR r=XPA|0| x=|0|');
        Observer.Expect('l6', 'GC r=XPA|0| x=XPA|0|');
        Observer.Expect('l7', 'GC r=XPB|10000| x=XPB|0|');
        Observer.Expect('l8', 'NR r=XPC|0| x=XPB|10000|');
        Observer.Expect('l9', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l10', 'NR r=XPC|0| x=|0|');
        Observer.Expect('l11', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l12', 'NR r=XPC|0| x=XPB|10000|');
        Observer.Expect('l13', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l14', '#moved to XPC');
        Observer.Expect('l15', 'NR r=XPC|0| x=XPB|10000|');
        Observer.Expect('l16', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l17', '#new');
        Observer.Expect('l18', '#line');
        Observer.Expect('l19', 'IB,I,IA r=XPC|30000| x=XPB|10000| p=XPB|10000|');
        Observer.Expect('l20', '#close');
        Observer.Expect('stored', 'XPB|10000| XPB|20000| XPB|25000| XPC|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostWalkXRec_CardHost_GoToKey_RowsRowsNone_FromFirst()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesCard(Observer, 'XPA,XPB', 'K:XPD', 3);
        Observer.Expect('l1', 'GC r=XPB|10000| x=XPA|10000|');
        Observer.Expect('l2', 'NR r=XPC|0| x=XPB|10000|');
        Observer.Expect('l3', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l4', 'NR r=XPC|0| x=|0|');
        Observer.Expect('l5', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l6', 'NR r=XPC|0| x=XPB|10000|');
        Observer.Expect('l7', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l8', 'NR r=XPD|0| x=XPB|10000|');
        Observer.Expect('l9', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l10', 'NR r=XPD|0| x=|0|');
        Observer.Expect('l11', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l12', 'NR r=XPD|0| x=XPB|10000|');
        Observer.Expect('l13', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l14', '#moved to XPD');
        Observer.Expect('l15', 'NR r=XPD|0| x=XPB|10000|');
        Observer.Expect('l16', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l17', '#new');
        Observer.Expect('l18', '#line');
        Observer.Expect('l19', 'IB,I,IA r=XPD|30000| x=XPB|10000| p=XPB|10000|');
        Observer.Expect('l20', '#close');
        Observer.Expect('stored', 'XPA|10000| XPA|20000| XPA|25000| XPB|10000| XPB|20000| XPB|25000| XPD|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostWalkXRec_CardHost_GoToRecord_RowsRowsNone_FromFirst()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesCard(Observer, 'XPA,XPB', 'R:XPD', 3);
        Observer.Expect('l1', 'GC r=XPB|10000| x=XPA|10000|');
        Observer.Expect('l2', 'NR r=XPC|0| x=XPB|10000|');
        Observer.Expect('l3', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l4', 'NR r=XPC|0| x=|0|');
        Observer.Expect('l5', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l6', 'NR r=XPC|0| x=XPB|10000|');
        Observer.Expect('l7', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l8', 'NR r=XPD|0| x=XPB|10000|');
        Observer.Expect('l9', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l10', 'NR r=XPD|0| x=|0|');
        Observer.Expect('l11', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l12', 'NR r=XPD|0| x=XPB|10000|');
        Observer.Expect('l13', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l14', '#moved to XPD');
        Observer.Expect('l15', 'NR r=XPD|0| x=XPB|10000|');
        Observer.Expect('l16', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l17', '#new');
        Observer.Expect('l18', '#line');
        Observer.Expect('l19', 'IB,I,IA r=XPD|30000| x=XPB|10000| p=XPB|10000|');
        Observer.Expect('l20', '#close');
        Observer.Expect('stored', 'XPA|10000| XPA|20000| XPA|25000| XPB|10000| XPB|20000| XPB|25000| XPD|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostWalkXRec_CardHost_GoToKey_RowsNoneRows_FromFirst()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesCard(Observer, 'XPA,XPC', 'K:XPD', 3);
        Observer.Expect('l1', 'NR r=XPB|0| x=XPA|10000|');
        Observer.Expect('l2', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l3', 'NR r=XPB|0| x=|0|');
        Observer.Expect('l4', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l5', 'NR r=XPB|0| x=XPA|10000|');
        Observer.Expect('l6', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l7', 'GC r=XPC|10000| x=XPA|10000|');
        Observer.Expect('l8', 'NR r=XPD|0| x=XPC|10000|');
        Observer.Expect('l9', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l10', 'NR r=XPD|0| x=|0|');
        Observer.Expect('l11', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l12', 'NR r=XPD|0| x=XPC|10000|');
        Observer.Expect('l13', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l14', '#moved to XPD');
        Observer.Expect('l15', 'NR r=XPD|0| x=XPC|10000|');
        Observer.Expect('l16', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l17', '#new');
        Observer.Expect('l18', '#line');
        Observer.Expect('l19', 'IB,I,IA r=XPD|30000| x=XPC|10000| p=XPC|10000|');
        Observer.Expect('l20', '#close');
        Observer.Expect('stored', 'XPA|10000| XPA|20000| XPA|25000| XPC|10000| XPC|20000| XPC|25000| XPD|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostWalkXRec_CardHost_GoToRecord_RowsNoneRows_FromFirst()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesCard(Observer, 'XPA,XPC', 'R:XPD', 3);
        Observer.Expect('l1', 'NR r=XPB|0| x=XPA|10000|');
        Observer.Expect('l2', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l3', 'NR r=XPB|0| x=|0|');
        Observer.Expect('l4', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l5', 'NR r=XPB|0| x=XPA|10000|');
        Observer.Expect('l6', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l7', 'GC r=XPC|10000| x=XPA|10000|');
        Observer.Expect('l8', 'NR r=XPD|0| x=XPC|10000|');
        Observer.Expect('l9', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l10', 'NR r=XPD|0| x=|0|');
        Observer.Expect('l11', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l12', 'NR r=XPD|0| x=XPC|10000|');
        Observer.Expect('l13', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l14', '#moved to XPD');
        Observer.Expect('l15', 'NR r=XPD|0| x=XPC|10000|');
        Observer.Expect('l16', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l17', '#new');
        Observer.Expect('l18', '#line');
        Observer.Expect('l19', 'IB,I,IA r=XPD|30000| x=XPC|10000| p=XPC|10000|');
        Observer.Expect('l20', '#close');
        Observer.Expect('stored', 'XPA|10000| XPA|20000| XPA|25000| XPC|10000| XPC|20000| XPC|25000| XPD|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostWalkXRec_CardHost_GoToKey_RowsNoneRows_FromSecond()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesCard(Observer, 'XPA,XPC', 'K:XPB,K:XPD', 3);
        Observer.Expect('l1', 'GC r=XPA|25000| x=XPA|10000|');
        Observer.Expect('l2', 'NR r=XPB|0| x=XPA|25000|');
        Observer.Expect('l3', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l4', 'NR r=XPB|0| x=|0|');
        Observer.Expect('l5', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l6', 'NR r=XPB|0| x=XPA|25000|');
        Observer.Expect('l7', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l8', 'GC r=XPC|10000| x=XPA|25000|');
        Observer.Expect('l9', 'NR r=XPD|0| x=XPC|10000|');
        Observer.Expect('l10', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l11', 'NR r=XPD|0| x=|0|');
        Observer.Expect('l12', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l13', 'NR r=XPD|0| x=XPC|10000|');
        Observer.Expect('l14', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l15', '#moved to XPD');
        Observer.Expect('l16', 'NR r=XPD|0| x=XPC|10000|');
        Observer.Expect('l17', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l18', '#new');
        Observer.Expect('l19', '#line');
        Observer.Expect('l20', 'IB,I,IA r=XPD|30000| x=XPC|10000| p=XPC|10000|');
        Observer.Expect('l21', '#close');
        Observer.Expect('stored', 'XPA|10000| XPA|20000| XPA|25000| XPC|10000| XPC|20000| XPC|25000| XPD|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostWalkXRec_CardHost_GoToRecord_RowsNoneRows_FromSecond()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesCard(Observer, 'XPA,XPC', 'K:XPB,R:XPD', 3);
        Observer.Expect('l1', 'GC r=XPA|25000| x=XPA|10000|');
        Observer.Expect('l2', 'NR r=XPB|0| x=XPA|25000|');
        Observer.Expect('l3', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l4', 'NR r=XPB|0| x=|0|');
        Observer.Expect('l5', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l6', 'NR r=XPB|0| x=XPA|25000|');
        Observer.Expect('l7', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l8', 'GC r=XPC|10000| x=XPA|25000|');
        Observer.Expect('l9', 'NR r=XPD|0| x=XPC|10000|');
        Observer.Expect('l10', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l11', 'NR r=XPD|0| x=|0|');
        Observer.Expect('l12', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l13', 'NR r=XPD|0| x=XPC|10000|');
        Observer.Expect('l14', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l15', '#moved to XPD');
        Observer.Expect('l16', 'NR r=XPD|0| x=XPC|10000|');
        Observer.Expect('l17', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l18', '#new');
        Observer.Expect('l19', '#line');
        Observer.Expect('l20', 'IB,I,IA r=XPD|30000| x=XPC|10000| p=XPC|10000|');
        Observer.Expect('l21', '#close');
        Observer.Expect('stored', 'XPA|10000| XPA|20000| XPA|25000| XPC|10000| XPC|20000| XPC|25000| XPD|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostWalkXRec_CardHost_GoToKey_NoneRowsRows_FromFirst()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesCard(Observer, 'XPB,XPC', 'K:XPD', 3);
        Observer.Expect('l1', 'GC r=XPB|10000| x=XPB|0|');
        Observer.Expect('l2', 'GC r=XPC|10000| x=XPB|10000|');
        Observer.Expect('l3', 'NR r=XPD|0| x=XPC|10000|');
        Observer.Expect('l4', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l5', 'NR r=XPD|0| x=|0|');
        Observer.Expect('l6', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l7', 'NR r=XPD|0| x=XPC|10000|');
        Observer.Expect('l8', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l9', '#moved to XPD');
        Observer.Expect('l10', 'NR r=XPD|0| x=XPC|10000|');
        Observer.Expect('l11', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l12', '#new');
        Observer.Expect('l13', '#line');
        Observer.Expect('l14', 'IB,I,IA r=XPD|30000| x=XPC|10000| p=XPC|10000|');
        Observer.Expect('l15', '#close');
        Observer.Expect('stored', 'XPB|10000| XPB|20000| XPB|25000| XPC|10000| XPC|20000| XPC|25000| XPD|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostWalkXRec_CardHost_GoToRecord_NoneRowsRows_FromFirst()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesCard(Observer, 'XPB,XPC', 'R:XPD', 3);
        Observer.Expect('l1', 'GC r=XPB|10000| x=XPB|0|');
        Observer.Expect('l2', 'GC r=XPC|10000| x=XPB|10000|');
        Observer.Expect('l3', 'NR r=XPD|0| x=XPC|10000|');
        Observer.Expect('l4', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l5', 'NR r=XPD|0| x=|0|');
        Observer.Expect('l6', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l7', 'NR r=XPD|0| x=XPC|10000|');
        Observer.Expect('l8', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l9', '#moved to XPD');
        Observer.Expect('l10', 'NR r=XPD|0| x=XPC|10000|');
        Observer.Expect('l11', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l12', '#new');
        Observer.Expect('l13', '#line');
        Observer.Expect('l14', 'IB,I,IA r=XPD|30000| x=XPC|10000| p=XPC|10000|');
        Observer.Expect('l15', '#close');
        Observer.Expect('stored', 'XPB|10000| XPB|20000| XPB|25000| XPC|10000| XPC|20000| XPC|25000| XPD|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostWalkXRec_CardHost_GoToKey_RowsRowsRows_FromFirst()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesCard(Observer, 'XPA,XPB,XPC', 'K:XPD', 3);
        Observer.Expect('l1', 'GC r=XPB|10000| x=XPA|10000|');
        Observer.Expect('l2', 'GC r=XPC|10000| x=XPB|10000|');
        Observer.Expect('l3', 'NR r=XPD|0| x=XPC|10000|');
        Observer.Expect('l4', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l5', 'NR r=XPD|0| x=|0|');
        Observer.Expect('l6', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l7', 'NR r=XPD|0| x=XPC|10000|');
        Observer.Expect('l8', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l9', '#moved to XPD');
        Observer.Expect('l10', 'NR r=XPD|0| x=XPC|10000|');
        Observer.Expect('l11', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l12', '#new');
        Observer.Expect('l13', '#line');
        Observer.Expect('l14', 'IB,I,IA r=XPD|30000| x=XPC|10000| p=XPC|10000|');
        Observer.Expect('l15', '#close');
        Observer.Expect('stored', 'XPA|10000| XPA|20000| XPA|25000| XPB|10000| XPB|20000| XPB|25000| XPC|10000| XPC|20000| XPC|25000| XPD|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostWalkXRec_CardHost_GoToRecord_RowsRowsRows_FromFirst()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesCard(Observer, 'XPA,XPB,XPC', 'R:XPD', 3);
        Observer.Expect('l1', 'GC r=XPB|10000| x=XPA|10000|');
        Observer.Expect('l2', 'GC r=XPC|10000| x=XPB|10000|');
        Observer.Expect('l3', 'NR r=XPD|0| x=XPC|10000|');
        Observer.Expect('l4', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l5', 'NR r=XPD|0| x=|0|');
        Observer.Expect('l6', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l7', 'NR r=XPD|0| x=XPC|10000|');
        Observer.Expect('l8', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l9', '#moved to XPD');
        Observer.Expect('l10', 'NR r=XPD|0| x=XPC|10000|');
        Observer.Expect('l11', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l12', '#new');
        Observer.Expect('l13', '#line');
        Observer.Expect('l14', 'IB,I,IA r=XPD|30000| x=XPC|10000| p=XPC|10000|');
        Observer.Expect('l15', '#close');
        Observer.Expect('stored', 'XPA|10000| XPA|20000| XPA|25000| XPB|10000| XPB|20000| XPB|25000| XPC|10000| XPC|20000| XPC|25000| XPD|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostWalkXRec_CardHost_GoToKey_RowsRowsRows_FromSecond()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesCard(Observer, 'XPA,XPB,XPC', 'K:XPB,K:XPD', 3);
        Observer.Expect('l1', 'GC r=XPA|25000| x=XPB|10000|');
        Observer.Expect('l2', 'GC r=XPB|10000| x=XPA|25000|');
        Observer.Expect('l3', 'GC r=XPC|10000| x=XPB|10000|');
        Observer.Expect('l4', 'NR r=XPD|0| x=XPC|10000|');
        Observer.Expect('l5', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l6', 'NR r=XPD|0| x=|0|');
        Observer.Expect('l7', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l8', 'NR r=XPD|0| x=XPC|10000|');
        Observer.Expect('l9', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l10', '#moved to XPD');
        Observer.Expect('l11', 'NR r=XPD|0| x=XPC|10000|');
        Observer.Expect('l12', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l13', '#new');
        Observer.Expect('l14', '#line');
        Observer.Expect('l15', 'IB,I,IA r=XPD|30000| x=XPC|10000| p=XPC|10000|');
        Observer.Expect('l16', '#close');
        Observer.Expect('stored', 'XPA|10000| XPA|20000| XPA|25000| XPB|10000| XPB|20000| XPB|25000| XPC|10000| XPC|20000| XPC|25000| XPD|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostWalkXRec_CardHost_GoToRecord_RowsRowsRows_FromSecond()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesCard(Observer, 'XPA,XPB,XPC', 'K:XPB,R:XPD', 3);
        Observer.Expect('l1', 'GC r=XPA|25000| x=XPB|10000|');
        Observer.Expect('l2', 'GC r=XPB|10000| x=XPA|25000|');
        Observer.Expect('l3', 'GC r=XPC|10000| x=XPB|10000|');
        Observer.Expect('l4', 'NR r=XPD|0| x=XPC|10000|');
        Observer.Expect('l5', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l6', 'NR r=XPD|0| x=|0|');
        Observer.Expect('l7', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l8', 'NR r=XPD|0| x=XPC|10000|');
        Observer.Expect('l9', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l10', '#moved to XPD');
        Observer.Expect('l11', 'NR r=XPD|0| x=XPC|10000|');
        Observer.Expect('l12', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l13', '#new');
        Observer.Expect('l14', '#line');
        Observer.Expect('l15', 'IB,I,IA r=XPD|30000| x=XPC|10000| p=XPC|10000|');
        Observer.Expect('l16', '#close');
        Observer.Expect('stored', 'XPA|10000| XPA|20000| XPA|25000| XPB|10000| XPB|20000| XPB|25000| XPC|10000| XPC|20000| XPC|25000| XPD|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostWalkXRec_CardHost_GoToKey_RowsRows_FromLast_ToRows()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesCard(Observer, 'XPA,XPB,XPC', 'L,K:XPC', 3);
        Observer.Expect('l1', 'GC r=XPA|25000| x=XPA|10000|');
        Observer.Expect('l2', 'GC r=XPB|10000| x=XPA|25000|');
        Observer.Expect('l3', 'GC r=XPC|10000| x=XPB|10000|');
        Observer.Expect('l4', '#moved to XPC');
        Observer.Expect('l5', 'NR r=XPC|0| x=XPC|25000|');
        Observer.Expect('l6', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l7', '#new');
        Observer.Expect('l8', '#line');
        Observer.Expect('l9', 'IB,I,IA r=XPC|30000| x=XPC|10000| p=XPC|10000|');
        Observer.Expect('l10', '#close');
        Observer.Expect('stored', 'XPA|10000| XPA|20000| XPA|25000| XPB|10000| XPB|20000| XPB|25000| XPC|10000| XPC|20000| XPC|25000| XPC|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostWalkXRec_CardHost_GoToRecord_RowsRows_FromLast_ToRows()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesCard(Observer, 'XPA,XPB,XPC', 'L,R:XPC', 3);
        Observer.Expect('l1', 'GC r=XPA|25000| x=XPA|10000|');
        Observer.Expect('l2', 'GC r=XPB|10000| x=XPA|25000|');
        Observer.Expect('l3', 'GC r=XPC|10000| x=XPB|10000|');
        Observer.Expect('l4', '#moved to XPC');
        Observer.Expect('l5', 'NR r=XPC|0| x=XPC|25000|');
        Observer.Expect('l6', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l7', '#new');
        Observer.Expect('l8', '#line');
        Observer.Expect('l9', 'IB,I,IA r=XPC|30000| x=XPC|10000| p=XPC|10000|');
        Observer.Expect('l10', '#close');
        Observer.Expect('stored', 'XPA|10000| XPA|20000| XPA|25000| XPB|10000| XPB|20000| XPB|25000| XPC|10000| XPC|20000| XPC|25000| XPC|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostWalkXRec_DocumentHost_GoToKey_Rows_FromFirst()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesDocument(Observer, 'XPA', 'K:XPC', 3);
        Observer.Expect('l1', 'NR r=XPB|0| x=XPA|10000|');
        Observer.Expect('l2', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l3', 'NR r=XPB|0| x=|0|');
        Observer.Expect('l4', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l5', 'NR r=XPB|0| x=XPA|10000|');
        Observer.Expect('l6', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l7', 'NR r=XPC|0| x=XPA|10000|');
        Observer.Expect('l8', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l9', 'NR r=XPC|0| x=|0|');
        Observer.Expect('l10', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l11', 'NR r=XPC|0| x=XPA|10000|');
        Observer.Expect('l12', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l13', '#moved to XPC');
        Observer.Expect('l14', 'NR r=XPC|0| x=XPA|10000|');
        Observer.Expect('l15', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l16', '#new');
        Observer.Expect('l17', '#line');
        Observer.Expect('l18', 'IB,I,IA r=XPC|30000| x=XPA|10000| p=XPA|10000|');
        Observer.Expect('l19', '#close');
        Observer.Expect('stored', 'XPA|10000| XPA|20000| XPA|25000| XPC|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostWalkXRec_DocumentHost_GoToRecord_Rows_FromFirst()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesDocument(Observer, 'XPA', 'R:XPC', 3);
        Observer.Expect('l1', 'NR r=XPB|0| x=XPA|10000|');
        Observer.Expect('l2', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l3', 'NR r=XPB|0| x=|0|');
        Observer.Expect('l4', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l5', 'NR r=XPB|0| x=XPA|10000|');
        Observer.Expect('l6', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l7', 'NR r=XPC|0| x=XPA|10000|');
        Observer.Expect('l8', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l9', 'NR r=XPC|0| x=|0|');
        Observer.Expect('l10', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l11', 'NR r=XPC|0| x=XPA|10000|');
        Observer.Expect('l12', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l13', '#moved to XPC');
        Observer.Expect('l14', 'NR r=XPC|0| x=XPA|10000|');
        Observer.Expect('l15', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l16', '#new');
        Observer.Expect('l17', '#line');
        Observer.Expect('l18', 'IB,I,IA r=XPC|30000| x=XPA|10000| p=XPA|10000|');
        Observer.Expect('l19', '#close');
        Observer.Expect('stored', 'XPA|10000| XPA|20000| XPA|25000| XPC|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostWalkXRec_DocumentHost_GoToKey_RowsRows_FromFirst()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesDocument(Observer, 'XPA,XPB', 'K:XPC', 3);
        Observer.Expect('l1', 'GC r=XPB|10000| x=XPA|10000|');
        Observer.Expect('l2', 'NR r=XPC|0| x=XPB|10000|');
        Observer.Expect('l3', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l4', 'NR r=XPC|0| x=|0|');
        Observer.Expect('l5', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l6', 'NR r=XPC|0| x=XPB|10000|');
        Observer.Expect('l7', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l8', '#moved to XPC');
        Observer.Expect('l9', 'NR r=XPC|0| x=XPB|10000|');
        Observer.Expect('l10', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l11', '#new');
        Observer.Expect('l12', '#line');
        Observer.Expect('l13', 'IB,I,IA r=XPC|30000| x=XPB|10000| p=XPB|10000|');
        Observer.Expect('l14', '#close');
        Observer.Expect('stored', 'XPA|10000| XPA|20000| XPA|25000| XPB|10000| XPB|20000| XPB|25000| XPC|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostWalkXRec_DocumentHost_GoToRecord_RowsRows_FromFirst()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesDocument(Observer, 'XPA,XPB', 'R:XPC', 3);
        Observer.Expect('l1', 'GC r=XPB|10000| x=XPA|10000|');
        Observer.Expect('l2', 'NR r=XPC|0| x=XPB|10000|');
        Observer.Expect('l3', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l4', 'NR r=XPC|0| x=|0|');
        Observer.Expect('l5', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l6', 'NR r=XPC|0| x=XPB|10000|');
        Observer.Expect('l7', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l8', '#moved to XPC');
        Observer.Expect('l9', 'NR r=XPC|0| x=XPB|10000|');
        Observer.Expect('l10', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l11', '#new');
        Observer.Expect('l12', '#line');
        Observer.Expect('l13', 'IB,I,IA r=XPC|30000| x=XPB|10000| p=XPB|10000|');
        Observer.Expect('l14', '#close');
        Observer.Expect('stored', 'XPA|10000| XPA|20000| XPA|25000| XPB|10000| XPB|20000| XPB|25000| XPC|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostWalkXRec_DocumentHost_GoToKey_RowsRows_FromSecond()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesDocument(Observer, 'XPA,XPB', 'K:XPB,K:XPC', 3);
        Observer.Expect('l1', 'GC r=XPA|25000| x=XPB|10000|');
        Observer.Expect('l2', 'GC r=XPB|10000| x=XPA|25000|');
        Observer.Expect('l3', 'NR r=XPC|0| x=XPB|10000|');
        Observer.Expect('l4', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l5', 'NR r=XPC|0| x=|0|');
        Observer.Expect('l6', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l7', 'NR r=XPC|0| x=XPB|10000|');
        Observer.Expect('l8', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l9', '#moved to XPC');
        Observer.Expect('l10', 'NR r=XPC|0| x=XPB|10000|');
        Observer.Expect('l11', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l12', '#new');
        Observer.Expect('l13', '#line');
        Observer.Expect('l14', 'IB,I,IA r=XPC|30000| x=XPB|10000| p=XPB|10000|');
        Observer.Expect('l15', '#close');
        Observer.Expect('stored', 'XPA|10000| XPA|20000| XPA|25000| XPB|10000| XPB|20000| XPB|25000| XPC|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostWalkXRec_DocumentHost_GoToRecord_RowsRows_FromSecond()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesDocument(Observer, 'XPA,XPB', 'K:XPB,R:XPC', 3);
        Observer.Expect('l1', 'GC r=XPA|25000| x=XPB|10000|');
        Observer.Expect('l2', 'GC r=XPB|10000| x=XPA|25000|');
        Observer.Expect('l3', 'NR r=XPC|0| x=XPB|10000|');
        Observer.Expect('l4', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l5', 'NR r=XPC|0| x=|0|');
        Observer.Expect('l6', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l7', 'NR r=XPC|0| x=XPB|10000|');
        Observer.Expect('l8', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l9', '#moved to XPC');
        Observer.Expect('l10', 'NR r=XPC|0| x=XPB|10000|');
        Observer.Expect('l11', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l12', '#new');
        Observer.Expect('l13', '#line');
        Observer.Expect('l14', 'IB,I,IA r=XPC|30000| x=XPB|10000| p=XPB|10000|');
        Observer.Expect('l15', '#close');
        Observer.Expect('stored', 'XPA|10000| XPA|20000| XPA|25000| XPB|10000| XPB|20000| XPB|25000| XPC|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostWalkXRec_DocumentHost_GoToKey_RowsRows_FromLast()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesDocument(Observer, 'XPA,XPB', 'L,K:XPC', 3);
        Observer.Expect('l1', 'GC r=XPA|25000| x=XPA|10000|');
        Observer.Expect('l2', 'GC r=XPB|10000| x=XPA|25000|');
        Observer.Expect('l3', 'NR r=XPC|0| x=XPB|10000|');
        Observer.Expect('l4', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l5', 'NR r=XPC|0| x=|0|');
        Observer.Expect('l6', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l7', 'NR r=XPC|0| x=XPB|10000|');
        Observer.Expect('l8', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l9', '#moved to XPC');
        Observer.Expect('l10', 'NR r=XPC|0| x=XPB|10000|');
        Observer.Expect('l11', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l12', '#new');
        Observer.Expect('l13', '#line');
        Observer.Expect('l14', 'IB,I,IA r=XPC|30000| x=XPB|10000| p=XPB|10000|');
        Observer.Expect('l15', '#close');
        Observer.Expect('stored', 'XPA|10000| XPA|20000| XPA|25000| XPB|10000| XPB|20000| XPB|25000| XPC|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostWalkXRec_DocumentHost_GoToRecord_RowsRows_FromLast()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesDocument(Observer, 'XPA,XPB', 'L,R:XPC', 3);
        Observer.Expect('l1', 'GC r=XPA|25000| x=XPA|10000|');
        Observer.Expect('l2', 'GC r=XPB|10000| x=XPA|25000|');
        Observer.Expect('l3', 'NR r=XPC|0| x=XPB|10000|');
        Observer.Expect('l4', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l5', 'NR r=XPC|0| x=|0|');
        Observer.Expect('l6', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l7', 'NR r=XPC|0| x=XPB|10000|');
        Observer.Expect('l8', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l9', '#moved to XPC');
        Observer.Expect('l10', 'NR r=XPC|0| x=XPB|10000|');
        Observer.Expect('l11', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l12', '#new');
        Observer.Expect('l13', '#line');
        Observer.Expect('l14', 'IB,I,IA r=XPC|30000| x=XPB|10000| p=XPB|10000|');
        Observer.Expect('l15', '#close');
        Observer.Expect('stored', 'XPA|10000| XPA|20000| XPA|25000| XPB|10000| XPB|20000| XPB|25000| XPC|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostWalkXRec_DocumentHost_GoToKey_NoneRows_FromFirst()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesDocument(Observer, 'XPB', 'K:XPC', 3);
        Observer.Expect('l1', 'GC r=XPB|10000| x=XPB|0|');
        Observer.Expect('l2', 'NR r=XPC|0| x=XPB|10000|');
        Observer.Expect('l3', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l4', 'NR r=XPC|0| x=|0|');
        Observer.Expect('l5', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l6', 'NR r=XPC|0| x=XPB|10000|');
        Observer.Expect('l7', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l8', '#moved to XPC');
        Observer.Expect('l9', 'NR r=XPC|0| x=XPB|10000|');
        Observer.Expect('l10', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l11', '#new');
        Observer.Expect('l12', '#line');
        Observer.Expect('l13', 'IB,I,IA r=XPC|30000| x=XPB|10000| p=XPB|10000|');
        Observer.Expect('l14', '#close');
        Observer.Expect('stored', 'XPB|10000| XPB|20000| XPB|25000| XPC|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostWalkXRec_DocumentHost_GoToRecord_NoneRows_FromFirst()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesDocument(Observer, 'XPB', 'R:XPC', 3);
        Observer.Expect('l1', 'GC r=XPB|10000| x=XPB|0|');
        Observer.Expect('l2', 'NR r=XPC|0| x=XPB|10000|');
        Observer.Expect('l3', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l4', 'NR r=XPC|0| x=|0|');
        Observer.Expect('l5', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l6', 'NR r=XPC|0| x=XPB|10000|');
        Observer.Expect('l7', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l8', '#moved to XPC');
        Observer.Expect('l9', 'NR r=XPC|0| x=XPB|10000|');
        Observer.Expect('l10', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l11', '#new');
        Observer.Expect('l12', '#line');
        Observer.Expect('l13', 'IB,I,IA r=XPC|30000| x=XPB|10000| p=XPB|10000|');
        Observer.Expect('l14', '#close');
        Observer.Expect('stored', 'XPB|10000| XPB|20000| XPB|25000| XPC|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostWalkXRec_DocumentHost_GoToKey_NoneRows_FromLast()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesDocument(Observer, 'XPB', 'L,K:XPC', 3);
        Observer.Expect('l1', 'NR r=XPA|0| x=|0|');
        Observer.Expect('l2', 'GC r=XPA|0| x=XPA|0|');
        Observer.Expect('l3', 'NR r=XPA|0| x=|0|');
        Observer.Expect('l4', 'GC r=XPA|0| x=XPA|0|');
        Observer.Expect('l5', 'NR r=XPA|0| x=|0|');
        Observer.Expect('l6', 'GC r=XPA|0| x=XPA|0|');
        Observer.Expect('l7', 'GC r=XPB|10000| x=XPB|0|');
        Observer.Expect('l8', 'NR r=XPC|0| x=XPB|10000|');
        Observer.Expect('l9', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l10', 'NR r=XPC|0| x=|0|');
        Observer.Expect('l11', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l12', 'NR r=XPC|0| x=XPB|10000|');
        Observer.Expect('l13', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l14', '#moved to XPC');
        Observer.Expect('l15', 'NR r=XPC|0| x=XPB|10000|');
        Observer.Expect('l16', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l17', '#new');
        Observer.Expect('l18', '#line');
        Observer.Expect('l19', 'IB,I,IA r=XPC|30000| x=XPB|10000| p=XPB|10000|');
        Observer.Expect('l20', '#close');
        Observer.Expect('stored', 'XPB|10000| XPB|20000| XPB|25000| XPC|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostWalkXRec_DocumentHost_GoToRecord_NoneRows_FromLast()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesDocument(Observer, 'XPB', 'L,R:XPC', 3);
        Observer.Expect('l1', 'NR r=XPA|0| x=|0|');
        Observer.Expect('l2', 'GC r=XPA|0| x=XPA|0|');
        Observer.Expect('l3', 'NR r=XPA|0| x=|0|');
        Observer.Expect('l4', 'GC r=XPA|0| x=XPA|0|');
        Observer.Expect('l5', 'NR r=XPA|0| x=|0|');
        Observer.Expect('l6', 'GC r=XPA|0| x=XPA|0|');
        Observer.Expect('l7', 'GC r=XPB|10000| x=XPB|0|');
        Observer.Expect('l8', 'NR r=XPC|0| x=XPB|10000|');
        Observer.Expect('l9', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l10', 'NR r=XPC|0| x=|0|');
        Observer.Expect('l11', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l12', 'NR r=XPC|0| x=XPB|10000|');
        Observer.Expect('l13', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l14', '#moved to XPC');
        Observer.Expect('l15', 'NR r=XPC|0| x=XPB|10000|');
        Observer.Expect('l16', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l17', '#new');
        Observer.Expect('l18', '#line');
        Observer.Expect('l19', 'IB,I,IA r=XPC|30000| x=XPB|10000| p=XPB|10000|');
        Observer.Expect('l20', '#close');
        Observer.Expect('stored', 'XPB|10000| XPB|20000| XPB|25000| XPC|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostWalkXRec_DocumentHost_GoToKey_RowsRowsNone_FromFirst()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesDocument(Observer, 'XPA,XPB', 'K:XPD', 3);
        Observer.Expect('l1', 'GC r=XPB|10000| x=XPA|10000|');
        Observer.Expect('l2', 'NR r=XPC|0| x=XPB|10000|');
        Observer.Expect('l3', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l4', 'NR r=XPC|0| x=|0|');
        Observer.Expect('l5', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l6', 'NR r=XPC|0| x=XPB|10000|');
        Observer.Expect('l7', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l8', 'NR r=XPD|0| x=XPB|10000|');
        Observer.Expect('l9', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l10', 'NR r=XPD|0| x=|0|');
        Observer.Expect('l11', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l12', 'NR r=XPD|0| x=XPB|10000|');
        Observer.Expect('l13', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l14', '#moved to XPD');
        Observer.Expect('l15', 'NR r=XPD|0| x=XPB|10000|');
        Observer.Expect('l16', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l17', '#new');
        Observer.Expect('l18', '#line');
        Observer.Expect('l19', 'IB,I,IA r=XPD|30000| x=XPB|10000| p=XPB|10000|');
        Observer.Expect('l20', '#close');
        Observer.Expect('stored', 'XPA|10000| XPA|20000| XPA|25000| XPB|10000| XPB|20000| XPB|25000| XPD|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostWalkXRec_DocumentHost_GoToRecord_RowsRowsNone_FromFirst()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesDocument(Observer, 'XPA,XPB', 'R:XPD', 3);
        Observer.Expect('l1', 'GC r=XPB|10000| x=XPA|10000|');
        Observer.Expect('l2', 'NR r=XPC|0| x=XPB|10000|');
        Observer.Expect('l3', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l4', 'NR r=XPC|0| x=|0|');
        Observer.Expect('l5', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l6', 'NR r=XPC|0| x=XPB|10000|');
        Observer.Expect('l7', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l8', 'NR r=XPD|0| x=XPB|10000|');
        Observer.Expect('l9', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l10', 'NR r=XPD|0| x=|0|');
        Observer.Expect('l11', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l12', 'NR r=XPD|0| x=XPB|10000|');
        Observer.Expect('l13', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l14', '#moved to XPD');
        Observer.Expect('l15', 'NR r=XPD|0| x=XPB|10000|');
        Observer.Expect('l16', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l17', '#new');
        Observer.Expect('l18', '#line');
        Observer.Expect('l19', 'IB,I,IA r=XPD|30000| x=XPB|10000| p=XPB|10000|');
        Observer.Expect('l20', '#close');
        Observer.Expect('stored', 'XPA|10000| XPA|20000| XPA|25000| XPB|10000| XPB|20000| XPB|25000| XPD|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostWalkXRec_DocumentHost_GoToKey_RowsNoneRows_FromFirst()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesDocument(Observer, 'XPA,XPC', 'K:XPD', 3);
        Observer.Expect('l1', 'NR r=XPB|0| x=XPA|10000|');
        Observer.Expect('l2', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l3', 'NR r=XPB|0| x=|0|');
        Observer.Expect('l4', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l5', 'NR r=XPB|0| x=XPA|10000|');
        Observer.Expect('l6', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l7', 'GC r=XPC|10000| x=XPA|10000|');
        Observer.Expect('l8', 'NR r=XPD|0| x=XPC|10000|');
        Observer.Expect('l9', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l10', 'NR r=XPD|0| x=|0|');
        Observer.Expect('l11', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l12', 'NR r=XPD|0| x=XPC|10000|');
        Observer.Expect('l13', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l14', '#moved to XPD');
        Observer.Expect('l15', 'NR r=XPD|0| x=XPC|10000|');
        Observer.Expect('l16', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l17', '#new');
        Observer.Expect('l18', '#line');
        Observer.Expect('l19', 'IB,I,IA r=XPD|30000| x=XPC|10000| p=XPC|10000|');
        Observer.Expect('l20', '#close');
        Observer.Expect('stored', 'XPA|10000| XPA|20000| XPA|25000| XPC|10000| XPC|20000| XPC|25000| XPD|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostWalkXRec_DocumentHost_GoToRecord_RowsNoneRows_FromFirst()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesDocument(Observer, 'XPA,XPC', 'R:XPD', 3);
        Observer.Expect('l1', 'NR r=XPB|0| x=XPA|10000|');
        Observer.Expect('l2', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l3', 'NR r=XPB|0| x=|0|');
        Observer.Expect('l4', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l5', 'NR r=XPB|0| x=XPA|10000|');
        Observer.Expect('l6', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l7', 'GC r=XPC|10000| x=XPA|10000|');
        Observer.Expect('l8', 'NR r=XPD|0| x=XPC|10000|');
        Observer.Expect('l9', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l10', 'NR r=XPD|0| x=|0|');
        Observer.Expect('l11', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l12', 'NR r=XPD|0| x=XPC|10000|');
        Observer.Expect('l13', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l14', '#moved to XPD');
        Observer.Expect('l15', 'NR r=XPD|0| x=XPC|10000|');
        Observer.Expect('l16', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l17', '#new');
        Observer.Expect('l18', '#line');
        Observer.Expect('l19', 'IB,I,IA r=XPD|30000| x=XPC|10000| p=XPC|10000|');
        Observer.Expect('l20', '#close');
        Observer.Expect('stored', 'XPA|10000| XPA|20000| XPA|25000| XPC|10000| XPC|20000| XPC|25000| XPD|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostWalkXRec_DocumentHost_GoToKey_RowsNoneRows_FromSecond()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesDocument(Observer, 'XPA,XPC', 'K:XPB,K:XPD', 3);
        Observer.Expect('l1', 'GC r=XPA|25000| x=XPA|10000|');
        Observer.Expect('l2', 'NR r=XPB|0| x=XPA|25000|');
        Observer.Expect('l3', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l4', 'NR r=XPB|0| x=|0|');
        Observer.Expect('l5', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l6', 'NR r=XPB|0| x=XPA|25000|');
        Observer.Expect('l7', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l8', 'GC r=XPC|10000| x=XPA|25000|');
        Observer.Expect('l9', 'NR r=XPD|0| x=XPC|10000|');
        Observer.Expect('l10', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l11', 'NR r=XPD|0| x=|0|');
        Observer.Expect('l12', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l13', 'NR r=XPD|0| x=XPC|10000|');
        Observer.Expect('l14', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l15', '#moved to XPD');
        Observer.Expect('l16', 'NR r=XPD|0| x=XPC|10000|');
        Observer.Expect('l17', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l18', '#new');
        Observer.Expect('l19', '#line');
        Observer.Expect('l20', 'IB,I,IA r=XPD|30000| x=XPC|10000| p=XPC|10000|');
        Observer.Expect('l21', '#close');
        Observer.Expect('stored', 'XPA|10000| XPA|20000| XPA|25000| XPC|10000| XPC|20000| XPC|25000| XPD|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostWalkXRec_DocumentHost_GoToRecord_RowsNoneRows_FromSecond()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesDocument(Observer, 'XPA,XPC', 'K:XPB,R:XPD', 3);
        Observer.Expect('l1', 'GC r=XPA|25000| x=XPA|10000|');
        Observer.Expect('l2', 'NR r=XPB|0| x=XPA|25000|');
        Observer.Expect('l3', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l4', 'NR r=XPB|0| x=|0|');
        Observer.Expect('l5', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l6', 'NR r=XPB|0| x=XPA|25000|');
        Observer.Expect('l7', 'GC r=XPB|0| x=XPB|0|');
        Observer.Expect('l8', 'GC r=XPC|10000| x=XPA|25000|');
        Observer.Expect('l9', 'NR r=XPD|0| x=XPC|10000|');
        Observer.Expect('l10', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l11', 'NR r=XPD|0| x=|0|');
        Observer.Expect('l12', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l13', 'NR r=XPD|0| x=XPC|10000|');
        Observer.Expect('l14', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l15', '#moved to XPD');
        Observer.Expect('l16', 'NR r=XPD|0| x=XPC|10000|');
        Observer.Expect('l17', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l18', '#new');
        Observer.Expect('l19', '#line');
        Observer.Expect('l20', 'IB,I,IA r=XPD|30000| x=XPC|10000| p=XPC|10000|');
        Observer.Expect('l21', '#close');
        Observer.Expect('stored', 'XPA|10000| XPA|20000| XPA|25000| XPC|10000| XPC|20000| XPC|25000| XPD|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostWalkXRec_DocumentHost_GoToKey_NoneRowsRows_FromFirst()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesDocument(Observer, 'XPB,XPC', 'K:XPD', 3);
        Observer.Expect('l1', 'GC r=XPB|10000| x=XPB|0|');
        Observer.Expect('l2', 'GC r=XPC|10000| x=XPB|10000|');
        Observer.Expect('l3', 'NR r=XPD|0| x=XPC|10000|');
        Observer.Expect('l4', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l5', 'NR r=XPD|0| x=|0|');
        Observer.Expect('l6', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l7', 'NR r=XPD|0| x=XPC|10000|');
        Observer.Expect('l8', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l9', '#moved to XPD');
        Observer.Expect('l10', 'NR r=XPD|0| x=XPC|10000|');
        Observer.Expect('l11', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l12', '#new');
        Observer.Expect('l13', '#line');
        Observer.Expect('l14', 'IB,I,IA r=XPD|30000| x=XPC|10000| p=XPC|10000|');
        Observer.Expect('l15', '#close');
        Observer.Expect('stored', 'XPB|10000| XPB|20000| XPB|25000| XPC|10000| XPC|20000| XPC|25000| XPD|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostWalkXRec_DocumentHost_GoToRecord_NoneRowsRows_FromFirst()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesDocument(Observer, 'XPB,XPC', 'R:XPD', 3);
        Observer.Expect('l1', 'GC r=XPB|10000| x=XPB|0|');
        Observer.Expect('l2', 'GC r=XPC|10000| x=XPB|10000|');
        Observer.Expect('l3', 'NR r=XPD|0| x=XPC|10000|');
        Observer.Expect('l4', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l5', 'NR r=XPD|0| x=|0|');
        Observer.Expect('l6', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l7', 'NR r=XPD|0| x=XPC|10000|');
        Observer.Expect('l8', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l9', '#moved to XPD');
        Observer.Expect('l10', 'NR r=XPD|0| x=XPC|10000|');
        Observer.Expect('l11', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l12', '#new');
        Observer.Expect('l13', '#line');
        Observer.Expect('l14', 'IB,I,IA r=XPD|30000| x=XPC|10000| p=XPC|10000|');
        Observer.Expect('l15', '#close');
        Observer.Expect('stored', 'XPB|10000| XPB|20000| XPB|25000| XPC|10000| XPC|20000| XPC|25000| XPD|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostWalkXRec_DocumentHost_GoToKey_RowsRowsRows_FromFirst()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesDocument(Observer, 'XPA,XPB,XPC', 'K:XPD', 3);
        Observer.Expect('l1', 'GC r=XPB|10000| x=XPA|10000|');
        Observer.Expect('l2', 'GC r=XPC|10000| x=XPB|10000|');
        Observer.Expect('l3', 'NR r=XPD|0| x=XPC|10000|');
        Observer.Expect('l4', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l5', 'NR r=XPD|0| x=|0|');
        Observer.Expect('l6', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l7', 'NR r=XPD|0| x=XPC|10000|');
        Observer.Expect('l8', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l9', '#moved to XPD');
        Observer.Expect('l10', 'NR r=XPD|0| x=XPC|10000|');
        Observer.Expect('l11', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l12', '#new');
        Observer.Expect('l13', '#line');
        Observer.Expect('l14', 'IB,I,IA r=XPD|30000| x=XPC|10000| p=XPC|10000|');
        Observer.Expect('l15', '#close');
        Observer.Expect('stored', 'XPA|10000| XPA|20000| XPA|25000| XPB|10000| XPB|20000| XPB|25000| XPC|10000| XPC|20000| XPC|25000| XPD|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostWalkXRec_DocumentHost_GoToRecord_RowsRowsRows_FromFirst()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesDocument(Observer, 'XPA,XPB,XPC', 'R:XPD', 3);
        Observer.Expect('l1', 'GC r=XPB|10000| x=XPA|10000|');
        Observer.Expect('l2', 'GC r=XPC|10000| x=XPB|10000|');
        Observer.Expect('l3', 'NR r=XPD|0| x=XPC|10000|');
        Observer.Expect('l4', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l5', 'NR r=XPD|0| x=|0|');
        Observer.Expect('l6', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l7', 'NR r=XPD|0| x=XPC|10000|');
        Observer.Expect('l8', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l9', '#moved to XPD');
        Observer.Expect('l10', 'NR r=XPD|0| x=XPC|10000|');
        Observer.Expect('l11', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l12', '#new');
        Observer.Expect('l13', '#line');
        Observer.Expect('l14', 'IB,I,IA r=XPD|30000| x=XPC|10000| p=XPC|10000|');
        Observer.Expect('l15', '#close');
        Observer.Expect('stored', 'XPA|10000| XPA|20000| XPA|25000| XPB|10000| XPB|20000| XPB|25000| XPC|10000| XPC|20000| XPC|25000| XPD|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostWalkXRec_DocumentHost_GoToKey_RowsRowsRows_FromSecond()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesDocument(Observer, 'XPA,XPB,XPC', 'K:XPB,K:XPD', 3);
        Observer.Expect('l1', 'GC r=XPA|25000| x=XPB|10000|');
        Observer.Expect('l2', 'GC r=XPB|10000| x=XPA|25000|');
        Observer.Expect('l3', 'GC r=XPC|10000| x=XPB|10000|');
        Observer.Expect('l4', 'NR r=XPD|0| x=XPC|10000|');
        Observer.Expect('l5', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l6', 'NR r=XPD|0| x=|0|');
        Observer.Expect('l7', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l8', 'NR r=XPD|0| x=XPC|10000|');
        Observer.Expect('l9', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l10', '#moved to XPD');
        Observer.Expect('l11', 'NR r=XPD|0| x=XPC|10000|');
        Observer.Expect('l12', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l13', '#new');
        Observer.Expect('l14', '#line');
        Observer.Expect('l15', 'IB,I,IA r=XPD|30000| x=XPC|10000| p=XPC|10000|');
        Observer.Expect('l16', '#close');
        Observer.Expect('stored', 'XPA|10000| XPA|20000| XPA|25000| XPB|10000| XPB|20000| XPB|25000| XPC|10000| XPC|20000| XPC|25000| XPD|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostWalkXRec_DocumentHost_GoToRecord_RowsRowsRows_FromSecond()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesDocument(Observer, 'XPA,XPB,XPC', 'K:XPB,R:XPD', 3);
        Observer.Expect('l1', 'GC r=XPA|25000| x=XPB|10000|');
        Observer.Expect('l2', 'GC r=XPB|10000| x=XPA|25000|');
        Observer.Expect('l3', 'GC r=XPC|10000| x=XPB|10000|');
        Observer.Expect('l4', 'NR r=XPD|0| x=XPC|10000|');
        Observer.Expect('l5', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l6', 'NR r=XPD|0| x=|0|');
        Observer.Expect('l7', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l8', 'NR r=XPD|0| x=XPC|10000|');
        Observer.Expect('l9', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l10', '#moved to XPD');
        Observer.Expect('l11', 'NR r=XPD|0| x=XPC|10000|');
        Observer.Expect('l12', 'GC r=XPD|0| x=XPD|0|');
        Observer.Expect('l13', '#new');
        Observer.Expect('l14', '#line');
        Observer.Expect('l15', 'IB,I,IA r=XPD|30000| x=XPC|10000| p=XPC|10000|');
        Observer.Expect('l16', '#close');
        Observer.Expect('stored', 'XPA|10000| XPA|20000| XPA|25000| XPB|10000| XPB|20000| XPB|25000| XPC|10000| XPC|20000| XPC|25000| XPD|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostWalkXRec_DocumentHost_GoToKey_RowsRows_FromLast_ToRows()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesDocument(Observer, 'XPA,XPB,XPC', 'L,K:XPC', 3);
        Observer.Expect('l1', 'GC r=XPA|25000| x=XPA|10000|');
        Observer.Expect('l2', 'GC r=XPB|10000| x=XPA|25000|');
        Observer.Expect('l3', 'GC r=XPC|10000| x=XPB|10000|');
        Observer.Expect('l4', '#moved to XPC');
        Observer.Expect('l5', 'NR r=XPC|0| x=XPC|25000|');
        Observer.Expect('l6', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l7', '#new');
        Observer.Expect('l8', '#line');
        Observer.Expect('l9', 'IB,I,IA r=XPC|30000| x=XPC|10000| p=XPC|10000|');
        Observer.Expect('l10', '#close');
        Observer.Expect('stored', 'XPA|10000| XPA|20000| XPA|25000| XPB|10000| XPB|20000| XPB|25000| XPC|10000| XPC|20000| XPC|25000| XPC|30000|');
        Observer.Verify();
    end;

    [Test]
    procedure HostWalkXRec_DocumentHost_GoToRecord_RowsRows_FromLast_ToRows()
    var
        Observer: Codeunit "Probe Observer";
    begin
        RunMovesDocument(Observer, 'XPA,XPB,XPC', 'L,R:XPC', 3);
        Observer.Expect('l1', 'GC r=XPA|25000| x=XPA|10000|');
        Observer.Expect('l2', 'GC r=XPB|10000| x=XPA|25000|');
        Observer.Expect('l3', 'GC r=XPC|10000| x=XPB|10000|');
        Observer.Expect('l4', '#moved to XPC');
        Observer.Expect('l5', 'NR r=XPC|0| x=XPC|25000|');
        Observer.Expect('l6', 'GC r=XPC|0| x=XPC|0|');
        Observer.Expect('l7', '#new');
        Observer.Expect('l8', '#line');
        Observer.Expect('l9', 'IB,I,IA r=XPC|30000| x=XPC|10000| p=XPC|10000|');
        Observer.Expect('l10', '#close');
        Observer.Expect('stored', 'XPA|10000| XPA|20000| XPA|25000| XPB|10000| XPB|20000| XPB|25000| XPC|10000| XPC|20000| XPC|25000| XPC|30000|');
        Observer.Verify();
    end;
}
