// The 80 cells of corpus pull request 2675 that a save by a page action and a SetValue of a page variable add
// (pages/marked-only-action-rows/MarkedOnlyActionRows.al:2648 to 5042, pages in MarkedOnlyActionSave.al), with the
// values BC gave. Same objects and test names; only the pages these tests open are here.

codeunit 76411 "REC MarkedMoves Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "REC MarkedMoves Log";
        Assert: Codeunit Assert;
        Scenario: Text;
        Seen: Text;
        Res: Text;
    local procedure Initialize(Total: Integer; PresetMarks: Text)
    var
        Row: Record "REC MarkedMoves Row";
        No: Integer;
    begin
        Row.DeleteAll();
        for No := 1 to Total do begin
            Row.No := No;
            Row.Alt := 1000 - No;
            Row.Val := No * 10;
            Row.Insert(false);
        end;
        Commit();
        Log.Reset(Total, PresetMarks);
    end;

    local procedure AddStoredChanges()
    var
        Row: Record "REC MarkedMoves Row";
    begin
        if Row.FindSet() then
            repeat
                if Row.Val <> Row.No * 10 then
                    Log.Add('stored' + Format(Row.No) + ':' + Format(Row.Val));
            until Row.Next() = 0;
    end;

    local procedure StepLabel(Op: Text; Arg: Integer): Text
    begin
        case Op of
            'goto':
                exit('>goto' + Format(Arg) + ':');
            'setVal':
                exit('>setVal');
            'first', 'next', 'prev', 'last', 'nextn':
                exit('>' + Op + ':');
            else
                exit('>' + Op);
        end;
    end;

    [Test]
    procedure Run_SaveRecord_StayOnSaveOff()
    // CLAIM: a save, then MarkedOnly(false) in the same action: the stored row, the rows shown and the triggers.
    var
        P: TestPage "REC MarkedSave Run";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoRun(P, 'next', 0);
        Log.SetScript('chg,on,save,off');
        DoRun(P, 'Run', 0);
        ReadRun(P, 'a');
        DoRun(P, 'next', 0);
        ReadRun(P, 'n');
        DoRun(P, 'first', 0);
        ReadRun(P, 'f');
        DoRun(P, 'next', 0);
        ReadRun(P, 'n2');
        DoRun(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 >next1 agr2 agr2 om2:20>999 act:2/999/0 '
            + 'agr2 >Run a=2/999/Yes >next1 n=3/30/No >first1 f=1/10/No >next1 n2=2/999/Yes >ok '
            + 'stored2:999', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure Run_SaveRecord_MoveOnSaveOff()
    // CLAIM: a save, then MarkedOnly(false) in the same action: the stored row, the rows shown and the triggers.
    var
        P: TestPage "REC MarkedSave Run";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoRun(P, 'next', 0);
        Log.SetScript('move,chg,on,save,off');
        DoRun(P, 'Run', 0);
        ReadRun(P, 'a');
        DoRun(P, 'next', 0);
        ReadRun(P, 'n');
        DoRun(P, 'first', 0);
        ReadRun(P, 'f');
        DoRun(P, 'next', 0);
        ReadRun(P, 'n2');
        DoRun(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 >next1 agr2 agr2 act:2/999/0 agr2 agr2 '
            + 'agr3 agr4 agr5 agr6 agr7 agr2 agr1 >Run a=2/20/Yes >next1 n=3/30/No >first1 f=1/10/No '
            + '>next1 n2=2/20/Yes agr2 >ok', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure Run_SaveRecord_ViewStaySaveOff()
    // CLAIM: a save, then MarkedOnly(false) in the same action: the stored row, the rows shown and the triggers.
    var
        P: TestPage "REC MarkedSave Run";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoRun(P, 'next', 0);
        Log.SetScript('keep');
        DoRun(P, 'Run', 0);
        Log.SetScript('chg,save,off');
        DoRun(P, 'Run', 0);
        ReadRun(P, 'a');
        DoRun(P, 'next', 0);
        ReadRun(P, 'n');
        DoRun(P, 'first', 0);
        ReadRun(P, 'f');
        DoRun(P, 'next', 0);
        ReadRun(P, 'n2');
        DoRun(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 >next1 agr2 agr2 act:2/20/1 agr2 agr2 '
            + 'agr4 agr6 agr2 >Run agr2 om2:20>999 act:2/999/0 agr2 >Run a=2/999/Yes >next1 '
            + 'n=4/40/Yes >first1 f=2/999/Yes >next1 n2=4/40/Yes agr4 >ok stored2:999', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure Run_SaveRecord_ViewMoveSaveOff()
    // CLAIM: a save, then MarkedOnly(false) in the same action: the stored row, the rows shown and the triggers.
    var
        P: TestPage "REC MarkedSave Run";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoRun(P, 'next', 0);
        Log.SetScript('keep');
        DoRun(P, 'Run', 0);
        Log.SetScript('move,chg,save,off');
        DoRun(P, 'Run', 0);
        ReadRun(P, 'a');
        DoRun(P, 'next', 0);
        ReadRun(P, 'n');
        DoRun(P, 'first', 0);
        ReadRun(P, 'f');
        DoRun(P, 'next', 0);
        ReadRun(P, 'n2');
        DoRun(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 >next1 agr2 agr2 act:2/20/1 agr2 agr2 '
            + 'agr4 agr6 agr2 >Run agr2 act:2/999/0 agr2 agr2 agr3 agr4 agr5 agr6 agr7 agr2 agr1 >Run '
            + 'a=2/20/Yes >next1 n=3/30/No >first1 f=1/10/No >next1 n2=2/20/Yes agr2 >ok', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure Run_SaveRecord_StayOnSave_ThenOff()
    // CLAIM: a save, then MarkedOnly(false) in a second action: the stored row, the rows shown and the triggers.
    var
        P: TestPage "REC MarkedSave Run";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoRun(P, 'next', 0);
        Log.SetScript('chg,on,save');
        DoRun(P, 'Run', 0);
        ReadRun(P, 'a');
        Log.SetScript('off');
        DoRun(P, 'Run', 0);
        ReadRun(P, 'b');
        DoRun(P, 'next', 0);
        ReadRun(P, 'n');
        DoRun(P, 'first', 0);
        ReadRun(P, 'f');
        DoRun(P, 'next', 0);
        ReadRun(P, 'n2');
        DoRun(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 >next1 agr2 agr2 om2:20>999 act:2/999/1 '
            + 'agr2 >Run a=2/999/Yes agr2 act:2/999/0 agr2 agr2 agr3 agr4 agr5 agr6 agr7 agr2 agr1 '
            + '>Run b=2/999/Yes >next1 n=3/30/No >first1 f=1/10/No >next1 n2=2/999/Yes agr2 >ok '
            + 'stored2:999', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure Run_SaveRecord_MoveOnSave_ThenOff()
    // CLAIM: a save, then MarkedOnly(false) in a second action: the stored row, the rows shown and the triggers.
    var
        P: TestPage "REC MarkedSave Run";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoRun(P, 'next', 0);
        Log.SetScript('move,chg,on,save');
        DoRun(P, 'Run', 0);
        ReadRun(P, 'a');
        Log.SetScript('off');
        DoRun(P, 'Run', 0);
        ReadRun(P, 'b');
        DoRun(P, 'next', 0);
        ReadRun(P, 'n');
        DoRun(P, 'first', 0);
        ReadRun(P, 'f');
        DoRun(P, 'next', 0);
        ReadRun(P, 'n2');
        DoRun(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 >next1 agr2 agr2 act:2/999/1 agr2 agr2 '
            + 'agr4 agr6 agr2 >Run a=2/20/Yes agr2 act:2/20/0 agr2 agr2 agr3 agr4 agr5 agr6 agr7 agr2 '
            + 'agr1 >Run b=2/20/Yes >next1 n=3/30/No >first1 f=1/10/No >next1 n2=2/20/Yes agr2 >ok', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure Run_SaveRecord_ViewMoveSave_ThenOff()
    // CLAIM: a save, then MarkedOnly(false) in a second action: the stored row, the rows shown and the triggers.
    var
        P: TestPage "REC MarkedSave Run";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoRun(P, 'next', 0);
        Log.SetScript('keep');
        DoRun(P, 'Run', 0);
        Log.SetScript('move,chg,save');
        DoRun(P, 'Run', 0);
        ReadRun(P, 'a');
        Log.SetScript('off');
        DoRun(P, 'Run', 0);
        ReadRun(P, 'b');
        DoRun(P, 'next', 0);
        ReadRun(P, 'n');
        DoRun(P, 'first', 0);
        ReadRun(P, 'f');
        DoRun(P, 'next', 0);
        ReadRun(P, 'n2');
        DoRun(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 >next1 agr2 agr2 act:2/20/1 agr2 agr2 '
            + 'agr4 agr6 agr2 >Run agr2 act:2/999/1 agr2 agr2 agr4 agr6 agr2 >Run a=2/20/Yes agr2 '
            + 'act:2/20/0 agr2 agr2 agr3 agr4 agr5 agr6 agr7 agr2 agr1 >Run b=2/20/Yes >next1 '
            + 'n=3/30/No >first1 f=1/10/No >next1 n2=2/20/Yes agr2 >ok', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure Run_SaveRecord_MoveOnSaveAssign()
    // CLAIM: a field assignment after a save in the same action: what the table and the page hold.
    var
        P: TestPage "REC MarkedSave Run";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoRun(P, 'next', 0);
        Log.SetScript('move,chg,on,save,chg2');
        DoRun(P, 'Run', 0);
        ReadRun(P, 'a');
        DoRun(P, 'next', 0);
        ReadRun(P, 'n');
        DoRun(P, 'first', 0);
        ReadRun(P, 'f');
        DoRun(P, 'next', 0);
        ReadRun(P, 'n2');
        DoRun(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 >next1 agr2 agr2 act:2/555/1 agr2 agr2 '
            + 'agr4 agr6 agr2 >Run a=2/20/Yes >next1 n=4/40/Yes >first1 f=2/20/Yes >next1 n2=4/40/Yes '
            + 'agr4 >ok', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure Run_SaveRecord_StayOnSaveAssign()
    // CLAIM: a field assignment after a save in the same action: what the table and the page hold.
    var
        P: TestPage "REC MarkedSave Run";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoRun(P, 'next', 0);
        Log.SetScript('chg,on,save,chg2');
        DoRun(P, 'Run', 0);
        ReadRun(P, 'a');
        DoRun(P, 'next', 0);
        ReadRun(P, 'n');
        DoRun(P, 'first', 0);
        ReadRun(P, 'f');
        DoRun(P, 'next', 0);
        ReadRun(P, 'n2');
        DoRun(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 >next1 agr2 agr2 om2:20>999 act:2/555/1 '
            + 'agr2 >Run a=2/555/Yes >next1 n=3/30/No >first1 f=1/10/No >next1 n2=2/555/Yes >ok '
            + 'stored2:999', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure Run_SaveRecord_StayOnUnchSaveAssign()
    // CLAIM: a field assignment after a save in the same action: what the table and the page hold.
    var
        P: TestPage "REC MarkedSave Run";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoRun(P, 'next', 0);
        Log.SetScript('on,save,chg2');
        DoRun(P, 'Run', 0);
        ReadRun(P, 'a');
        DoRun(P, 'next', 0);
        ReadRun(P, 'n');
        DoRun(P, 'first', 0);
        ReadRun(P, 'f');
        DoRun(P, 'next', 0);
        ReadRun(P, 'n2');
        DoRun(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 >next1 agr2 agr2 act:2/555/1 agr2 >Run '
            + 'a=2/555/Yes >next1 n=3/30/No >first1 f=1/10/No >next1 n2=2/555/Yes >ok', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure Run_SaveRecord_ViewStaySaveAssign()
    // CLAIM: a field assignment after a save in the same action: what the table and the page hold.
    var
        P: TestPage "REC MarkedSave Run";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoRun(P, 'next', 0);
        Log.SetScript('keep');
        DoRun(P, 'Run', 0);
        Log.SetScript('chg,save,chg2');
        DoRun(P, 'Run', 0);
        ReadRun(P, 'a');
        DoRun(P, 'next', 0);
        ReadRun(P, 'n');
        DoRun(P, 'first', 0);
        ReadRun(P, 'f');
        DoRun(P, 'next', 0);
        ReadRun(P, 'n2');
        DoRun(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 >next1 agr2 agr2 act:2/20/1 agr2 agr2 '
            + 'agr4 agr6 agr2 >Run agr2 om2:20>999 act:2/555/1 agr2 >Run a=2/555/Yes >next1 '
            + 'n=4/40/Yes >first1 f=2/555/Yes >next1 n2=4/40/Yes agr4 >ok stored2:999', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure Run_SaveRecord_NoViewSaveAssign()
    // CLAIM: a field assignment after a save in the same action: what the table and the page hold.
    var
        P: TestPage "REC MarkedSave Run";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoRun(P, 'next', 0);
        Log.SetScript('chg,save,chg2');
        DoRun(P, 'Run', 0);
        ReadRun(P, 'a');
        DoRun(P, 'next', 0);
        ReadRun(P, 'n');
        DoRun(P, 'first', 0);
        ReadRun(P, 'f');
        DoRun(P, 'next', 0);
        ReadRun(P, 'n2');
        DoRun(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 >next1 agr2 agr2 om2:20>999 act:2/555/0 '
            + 'agr2 >Run a=2/555/Yes >next1 n=3/30/No >first1 f=1/10/No >next1 n2=2/555/Yes >ok '
            + 'stored2:999', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure Run_SaveRecord_StaySaveThenOn()
    // CLAIM: a changed row saved on the shown row, before or after MarkedOnly(true).
    var
        P: TestPage "REC MarkedSave Run";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoRun(P, 'next', 0);
        Log.SetScript('chg,save,on');
        DoRun(P, 'Run', 0);
        ReadRun(P, 'a');
        DoRun(P, 'next', 0);
        ReadRun(P, 'n');
        DoRun(P, 'first', 0);
        ReadRun(P, 'f');
        DoRun(P, 'next', 0);
        ReadRun(P, 'n2');
        DoRun(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 >next1 agr2 agr2 om2:20>999 act:2/999/1 '
            + 'agr2 >Run a=2/999/Yes >next1 n=3/30/No >first1 f=1/10/No >next1 n2=2/999/Yes >ok '
            + 'stored2:999', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure Run_SaveRecord_StayOnThenSave()
    // CLAIM: a changed row saved on the shown row, before or after MarkedOnly(true).
    var
        P: TestPage "REC MarkedSave Run";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoRun(P, 'next', 0);
        Log.SetScript('chg,on,save');
        DoRun(P, 'Run', 0);
        ReadRun(P, 'a');
        DoRun(P, 'next', 0);
        ReadRun(P, 'n');
        DoRun(P, 'first', 0);
        ReadRun(P, 'f');
        DoRun(P, 'next', 0);
        ReadRun(P, 'n2');
        DoRun(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 >next1 agr2 agr2 om2:20>999 act:2/999/1 '
            + 'agr2 >Run a=2/999/Yes >next1 n=3/30/No >first1 f=1/10/No >next1 n2=2/999/Yes >ok '
            + 'stored2:999', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure Run_SaveRecord_UnmarkedSaveThenOn()
    // CLAIM: a changed row saved on the shown row, before or after MarkedOnly(true).
    var
        P: TestPage "REC MarkedSave Run";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoRun(P, 'goto', 3);
        Log.SetScript('chg,save,on');
        DoRun(P, 'Run', 0);
        ReadRun(P, 'a');
        DoRun(P, 'next', 0);
        ReadRun(P, 'n');
        DoRun(P, 'first', 0);
        ReadRun(P, 'f');
        DoRun(P, 'next', 0);
        ReadRun(P, 'n2');
        DoRun(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 >goto31 agr3 agr3 om3:30>999 act:3/999/1 '
            + 'agr4 >Run a=3/30/Yes >next1 n=4/40/Yes >first1 f=1/10/No >next1 n2=2/20/Yes agr2 >ok '
            + 'stored3:999', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure Run_SaveRecord_UnmarkedOnThenSave()
    // CLAIM: a changed row saved on the shown row, before or after MarkedOnly(true).
    var
        P: TestPage "REC MarkedSave Run";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoRun(P, 'goto', 3);
        Log.SetScript('chg,on,save');
        DoRun(P, 'Run', 0);
        ReadRun(P, 'a');
        DoRun(P, 'next', 0);
        ReadRun(P, 'n');
        DoRun(P, 'first', 0);
        ReadRun(P, 'f');
        DoRun(P, 'next', 0);
        ReadRun(P, 'n2');
        DoRun(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 >goto31 agr3 agr3 om3:30>999 act:3/999/1 '
            + 'agr4 >Run a=3/30/Yes >next1 n=4/40/Yes >first1 f=1/10/No >next1 n2=2/20/Yes agr2 >ok '
            + 'stored3:999', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure Run_SaveRecord_ViewStaySave()
    // CLAIM: a changed row saved on the shown row, before or after MarkedOnly(true).
    var
        P: TestPage "REC MarkedSave Run";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoRun(P, 'next', 0);
        Log.SetScript('keep');
        DoRun(P, 'Run', 0);
        Log.SetScript('chg,save');
        DoRun(P, 'Run', 0);
        ReadRun(P, 'a');
        DoRun(P, 'next', 0);
        ReadRun(P, 'n');
        DoRun(P, 'first', 0);
        ReadRun(P, 'f');
        DoRun(P, 'next', 0);
        ReadRun(P, 'n2');
        DoRun(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 >next1 agr2 agr2 act:2/20/1 agr2 agr2 '
            + 'agr4 agr6 agr2 >Run agr2 om2:20>999 act:2/999/1 agr2 >Run a=2/999/Yes >next1 '
            + 'n=4/40/Yes >first1 f=2/999/Yes >next1 n2=4/40/Yes agr4 >ok stored2:999', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure Run_UpdateTrue_StayOnSaveOff()
    // CLAIM: a save, then MarkedOnly(false) in the same action: the stored row, the rows shown and the triggers.
    var
        P: TestPage "REC MarkedSave Run";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoRun(P, 'next', 0);
        Log.SetScript('chg,on,upd,off');
        DoRun(P, 'Run', 0);
        ReadRun(P, 'a');
        DoRun(P, 'next', 0);
        ReadRun(P, 'n');
        DoRun(P, 'first', 0);
        ReadRun(P, 'f');
        DoRun(P, 'next', 0);
        ReadRun(P, 'n2');
        DoRun(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 >next1 agr2 agr2 om2:20>999 act:2/999/0 '
            + 'agr2 agr2 agr3 agr4 agr5 agr6 agr7 agr2 agr1 >Run a=2/999/Yes >next1 n=3/30/No >first1 '
            + 'f=1/10/No >next1 n2=2/999/Yes agr2 >ok stored2:999', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure Run_UpdateTrue_MoveOnSaveOff()
    // CLAIM: a save, then MarkedOnly(false) in the same action: the stored row, the rows shown and the triggers.
    var
        P: TestPage "REC MarkedSave Run";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoRun(P, 'next', 0);
        Log.SetScript('move,chg,on,upd,off');
        DoRun(P, 'Run', 0);
        ReadRun(P, 'a');
        DoRun(P, 'next', 0);
        ReadRun(P, 'n');
        DoRun(P, 'first', 0);
        ReadRun(P, 'f');
        DoRun(P, 'next', 0);
        ReadRun(P, 'n2');
        DoRun(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 >next1 agr2 agr2 act:2/999/0 agr2 agr2 '
            + 'agr3 agr4 agr5 agr6 agr7 agr2 agr1 >Run a=2/20/Yes >next1 n=3/30/No >first1 f=1/10/No '
            + '>next1 n2=2/20/Yes agr2 >ok', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure Run_UpdateTrue_ViewStaySaveOff()
    // CLAIM: a save, then MarkedOnly(false) in the same action: the stored row, the rows shown and the triggers.
    var
        P: TestPage "REC MarkedSave Run";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoRun(P, 'next', 0);
        Log.SetScript('keep');
        DoRun(P, 'Run', 0);
        Log.SetScript('chg,upd,off');
        DoRun(P, 'Run', 0);
        ReadRun(P, 'a');
        DoRun(P, 'next', 0);
        ReadRun(P, 'n');
        DoRun(P, 'first', 0);
        ReadRun(P, 'f');
        DoRun(P, 'next', 0);
        ReadRun(P, 'n2');
        DoRun(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 >next1 agr2 agr2 act:2/20/1 agr2 agr2 '
            + 'agr4 agr6 agr2 >Run agr2 om2:20>999 act:2/999/0 agr2 agr2 agr3 agr4 agr5 agr6 agr7 '
            + 'agr2 agr1 >Run a=2/999/Yes >next1 n=3/30/No >first1 f=1/10/No >next1 n2=2/999/Yes agr2 '
            + '>ok stored2:999', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure Run_UpdateTrue_ViewMoveSaveOff()
    // CLAIM: a save, then MarkedOnly(false) in the same action: the stored row, the rows shown and the triggers.
    var
        P: TestPage "REC MarkedSave Run";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoRun(P, 'next', 0);
        Log.SetScript('keep');
        DoRun(P, 'Run', 0);
        Log.SetScript('move,chg,upd,off');
        DoRun(P, 'Run', 0);
        ReadRun(P, 'a');
        DoRun(P, 'next', 0);
        ReadRun(P, 'n');
        DoRun(P, 'first', 0);
        ReadRun(P, 'f');
        DoRun(P, 'next', 0);
        ReadRun(P, 'n2');
        DoRun(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 >next1 agr2 agr2 act:2/20/1 agr2 agr2 '
            + 'agr4 agr6 agr2 >Run agr2 act:2/999/0 agr2 agr2 agr3 agr4 agr5 agr6 agr7 agr2 agr1 >Run '
            + 'a=2/20/Yes >next1 n=3/30/No >first1 f=1/10/No >next1 n2=2/20/Yes agr2 >ok', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure Run_UpdateTrue_StayOnSave_ThenOff()
    // CLAIM: a save, then MarkedOnly(false) in a second action: the stored row, the rows shown and the triggers.
    var
        P: TestPage "REC MarkedSave Run";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoRun(P, 'next', 0);
        Log.SetScript('chg,on,upd');
        DoRun(P, 'Run', 0);
        ReadRun(P, 'a');
        Log.SetScript('off');
        DoRun(P, 'Run', 0);
        ReadRun(P, 'b');
        DoRun(P, 'next', 0);
        ReadRun(P, 'n');
        DoRun(P, 'first', 0);
        ReadRun(P, 'f');
        DoRun(P, 'next', 0);
        ReadRun(P, 'n2');
        DoRun(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 >next1 agr2 agr2 om2:20>999 act:2/999/1 '
            + 'agr2 agr2 agr4 agr6 agr2 >Run a=2/999/Yes agr2 act:2/999/0 agr2 agr2 agr3 agr4 agr5 '
            + 'agr6 agr7 agr2 agr1 >Run b=2/999/Yes >next1 n=3/30/No >first1 f=1/10/No >next1 '
            + 'n2=2/999/Yes agr2 >ok stored2:999', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure Run_UpdateTrue_MoveOnSave_ThenOff()
    // CLAIM: a save, then MarkedOnly(false) in a second action: the stored row, the rows shown and the triggers.
    var
        P: TestPage "REC MarkedSave Run";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoRun(P, 'next', 0);
        Log.SetScript('move,chg,on,upd');
        DoRun(P, 'Run', 0);
        ReadRun(P, 'a');
        Log.SetScript('off');
        DoRun(P, 'Run', 0);
        ReadRun(P, 'b');
        DoRun(P, 'next', 0);
        ReadRun(P, 'n');
        DoRun(P, 'first', 0);
        ReadRun(P, 'f');
        DoRun(P, 'next', 0);
        ReadRun(P, 'n2');
        DoRun(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 >next1 agr2 agr2 act:2/999/1 agr2 agr2 '
            + 'agr4 agr6 agr2 >Run a=2/20/Yes agr2 act:2/20/0 agr2 agr2 agr3 agr4 agr5 agr6 agr7 agr2 '
            + 'agr1 >Run b=2/20/Yes >next1 n=3/30/No >first1 f=1/10/No >next1 n2=2/20/Yes agr2 >ok', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure Run_UpdateTrue_ViewMoveSave_ThenOff()
    // CLAIM: a save, then MarkedOnly(false) in a second action: the stored row, the rows shown and the triggers.
    var
        P: TestPage "REC MarkedSave Run";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoRun(P, 'next', 0);
        Log.SetScript('keep');
        DoRun(P, 'Run', 0);
        Log.SetScript('move,chg,upd');
        DoRun(P, 'Run', 0);
        ReadRun(P, 'a');
        Log.SetScript('off');
        DoRun(P, 'Run', 0);
        ReadRun(P, 'b');
        DoRun(P, 'next', 0);
        ReadRun(P, 'n');
        DoRun(P, 'first', 0);
        ReadRun(P, 'f');
        DoRun(P, 'next', 0);
        ReadRun(P, 'n2');
        DoRun(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 >next1 agr2 agr2 act:2/20/1 agr2 agr2 '
            + 'agr4 agr6 agr2 >Run agr2 act:2/999/1 agr2 agr2 agr4 agr6 agr2 >Run a=2/20/Yes agr2 '
            + 'act:2/20/0 agr2 agr2 agr3 agr4 agr5 agr6 agr7 agr2 agr1 >Run b=2/20/Yes >next1 '
            + 'n=3/30/No >first1 f=1/10/No >next1 n2=2/20/Yes agr2 >ok', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure Run_UpdateTrue_MoveOnSaveAssign()
    // CLAIM: a field assignment after a save in the same action: what the table and the page hold.
    var
        P: TestPage "REC MarkedSave Run";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoRun(P, 'next', 0);
        Log.SetScript('move,chg,on,upd,chg2');
        DoRun(P, 'Run', 0);
        ReadRun(P, 'a');
        DoRun(P, 'next', 0);
        ReadRun(P, 'n');
        DoRun(P, 'first', 0);
        ReadRun(P, 'f');
        DoRun(P, 'next', 0);
        ReadRun(P, 'n2');
        DoRun(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 >next1 agr2 agr2 act:2/555/1 agr2 agr2 '
            + 'agr4 agr6 agr2 >Run a=2/20/Yes >next1 n=4/40/Yes >first1 f=2/20/Yes >next1 n2=4/40/Yes '
            + 'agr4 >ok', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure Run_UpdateTrue_StayOnSaveAssign()
    // CLAIM: a field assignment after a save in the same action: what the table and the page hold.
    var
        P: TestPage "REC MarkedSave Run";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoRun(P, 'next', 0);
        Log.SetScript('chg,on,upd,chg2');
        DoRun(P, 'Run', 0);
        ReadRun(P, 'a');
        DoRun(P, 'next', 0);
        ReadRun(P, 'n');
        DoRun(P, 'first', 0);
        ReadRun(P, 'f');
        DoRun(P, 'next', 0);
        ReadRun(P, 'n2');
        DoRun(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 >next1 agr2 agr2 om2:20>999 act:2/555/1 '
            + 'agr2 agr2 agr4 agr6 agr2 >Run a=2/999/Yes >next1 n=4/40/Yes >first1 f=2/999/Yes >next1 '
            + 'n2=4/40/Yes agr4 >ok stored2:999', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure Run_UpdateTrue_StayOnUnchSaveAssign()
    // CLAIM: a field assignment after a save in the same action: what the table and the page hold.
    var
        P: TestPage "REC MarkedSave Run";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoRun(P, 'next', 0);
        Log.SetScript('on,upd,chg2');
        DoRun(P, 'Run', 0);
        ReadRun(P, 'a');
        DoRun(P, 'next', 0);
        ReadRun(P, 'n');
        DoRun(P, 'first', 0);
        ReadRun(P, 'f');
        DoRun(P, 'next', 0);
        ReadRun(P, 'n2');
        DoRun(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 >next1 agr2 agr2 act:2/555/1 agr2 agr2 '
            + 'agr4 agr6 agr2 >Run a=2/20/Yes >next1 n=4/40/Yes >first1 f=2/20/Yes >next1 n2=4/40/Yes '
            + 'agr4 >ok', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure Run_UpdateTrue_ViewStaySaveAssign()
    // CLAIM: a field assignment after a save in the same action: what the table and the page hold.
    var
        P: TestPage "REC MarkedSave Run";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoRun(P, 'next', 0);
        Log.SetScript('keep');
        DoRun(P, 'Run', 0);
        Log.SetScript('chg,upd,chg2');
        DoRun(P, 'Run', 0);
        ReadRun(P, 'a');
        DoRun(P, 'next', 0);
        ReadRun(P, 'n');
        DoRun(P, 'first', 0);
        ReadRun(P, 'f');
        DoRun(P, 'next', 0);
        ReadRun(P, 'n2');
        DoRun(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 >next1 agr2 agr2 act:2/20/1 agr2 agr2 '
            + 'agr4 agr6 agr2 >Run agr2 om2:20>999 act:2/555/1 agr2 agr2 agr4 agr6 agr2 >Run '
            + 'a=2/999/Yes >next1 n=4/40/Yes >first1 f=2/999/Yes >next1 n2=4/40/Yes agr4 >ok '
            + 'stored2:999', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure Run_UpdateTrue_NoViewSaveAssign()
    // CLAIM: a field assignment after a save in the same action: what the table and the page hold.
    var
        P: TestPage "REC MarkedSave Run";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoRun(P, 'next', 0);
        Log.SetScript('chg,upd,chg2');
        DoRun(P, 'Run', 0);
        ReadRun(P, 'a');
        DoRun(P, 'next', 0);
        ReadRun(P, 'n');
        DoRun(P, 'first', 0);
        ReadRun(P, 'f');
        DoRun(P, 'next', 0);
        ReadRun(P, 'n2');
        DoRun(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 >next1 agr2 agr2 om2:20>999 act:2/555/0 '
            + 'agr2 agr2 agr3 agr4 agr5 agr6 agr7 agr2 agr1 >Run a=2/999/Yes >next1 n=3/30/No >first1 '
            + 'f=1/10/No >next1 n2=2/999/Yes agr2 >ok stored2:999', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure Run_UpdateTrue_StaySaveThenOn()
    // CLAIM: a changed row saved on the shown row, before or after MarkedOnly(true).
    var
        P: TestPage "REC MarkedSave Run";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoRun(P, 'next', 0);
        Log.SetScript('chg,upd,on');
        DoRun(P, 'Run', 0);
        ReadRun(P, 'a');
        DoRun(P, 'next', 0);
        ReadRun(P, 'n');
        DoRun(P, 'first', 0);
        ReadRun(P, 'f');
        DoRun(P, 'next', 0);
        ReadRun(P, 'n2');
        DoRun(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 >next1 agr2 agr2 om2:20>999 act:2/999/1 '
            + 'agr2 agr2 agr4 agr6 agr2 >Run a=2/999/Yes >next1 n=4/40/Yes >first1 f=2/999/Yes >next1 '
            + 'n2=4/40/Yes agr4 >ok stored2:999', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure Run_UpdateTrue_StayOnThenSave()
    // CLAIM: a changed row saved on the shown row, before or after MarkedOnly(true).
    var
        P: TestPage "REC MarkedSave Run";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoRun(P, 'next', 0);
        Log.SetScript('chg,on,upd');
        DoRun(P, 'Run', 0);
        ReadRun(P, 'a');
        DoRun(P, 'next', 0);
        ReadRun(P, 'n');
        DoRun(P, 'first', 0);
        ReadRun(P, 'f');
        DoRun(P, 'next', 0);
        ReadRun(P, 'n2');
        DoRun(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 >next1 agr2 agr2 om2:20>999 act:2/999/1 '
            + 'agr2 agr2 agr4 agr6 agr2 >Run a=2/999/Yes >next1 n=4/40/Yes >first1 f=2/999/Yes >next1 '
            + 'n2=4/40/Yes agr4 >ok stored2:999', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure Run_UpdateTrue_UnmarkedSaveThenOn()
    // CLAIM: a changed row saved on the shown row, before or after MarkedOnly(true).
    var
        P: TestPage "REC MarkedSave Run";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoRun(P, 'goto', 3);
        Log.SetScript('chg,upd,on');
        DoRun(P, 'Run', 0);
        ReadRun(P, 'a');
        DoRun(P, 'next', 0);
        ReadRun(P, 'n');
        DoRun(P, 'first', 0);
        ReadRun(P, 'f');
        DoRun(P, 'next', 0);
        ReadRun(P, 'n2');
        DoRun(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 >goto31 agr3 agr3 om3:30>999 act:3/999/1 '
            + 'agr4 agr4 agr6 agr4 agr2 >Run a=4/40/Yes >next1 n=6/60/Yes >first1 f=2/20/Yes >next1 '
            + 'n2=4/40/Yes agr4 >ok stored3:999', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure Run_UpdateTrue_UnmarkedOnThenSave()
    // CLAIM: a changed row saved on the shown row, before or after MarkedOnly(true).
    var
        P: TestPage "REC MarkedSave Run";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoRun(P, 'goto', 3);
        Log.SetScript('chg,on,upd');
        DoRun(P, 'Run', 0);
        ReadRun(P, 'a');
        DoRun(P, 'next', 0);
        ReadRun(P, 'n');
        DoRun(P, 'first', 0);
        ReadRun(P, 'f');
        DoRun(P, 'next', 0);
        ReadRun(P, 'n2');
        DoRun(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 >goto31 agr3 agr3 om3:30>999 act:3/999/1 '
            + 'agr4 agr4 agr6 agr4 agr2 >Run a=4/40/Yes >next1 n=6/60/Yes >first1 f=2/20/Yes >next1 '
            + 'n2=4/40/Yes agr4 >ok stored3:999', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure Run_UpdateTrue_ViewStaySave()
    // CLAIM: a changed row saved on the shown row, before or after MarkedOnly(true).
    var
        P: TestPage "REC MarkedSave Run";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoRun(P, 'next', 0);
        Log.SetScript('keep');
        DoRun(P, 'Run', 0);
        Log.SetScript('chg,upd');
        DoRun(P, 'Run', 0);
        ReadRun(P, 'a');
        DoRun(P, 'next', 0);
        ReadRun(P, 'n');
        DoRun(P, 'first', 0);
        ReadRun(P, 'f');
        DoRun(P, 'next', 0);
        ReadRun(P, 'n2');
        DoRun(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 >next1 agr2 agr2 act:2/20/1 agr2 agr2 '
            + 'agr4 agr6 agr2 >Run agr2 om2:20>999 act:2/999/1 agr2 agr2 agr4 agr6 agr2 >Run '
            + 'a=2/999/Yes >next1 n=4/40/Yes >first1 f=2/999/Yes >next1 n2=4/40/Yes agr4 >ok '
            + 'stored2:999', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure Full_SaveRecord_StayOnSaveOff()
    // CLAIM: a save, then MarkedOnly(false) in the same action: the stored row, the rows shown and the triggers.
    var
        P: TestPage "REC MarkedSave Full";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoFull(P, 'next', 0);
        Log.SetScript('chg,on,save,off');
        DoFull(P, 'Run', 0);
        ReadFull(P, 'a');
        DoFull(P, 'next', 0);
        ReadFull(P, 'n');
        DoFull(P, 'first', 0);
        ReadFull(P, 'f');
        DoFull(P, 'next', 0);
        ReadFull(P, 'n2');
        DoFull(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 agr1 agcr1 agr2 agr2 agcr2 >next1 agr2 '
            + 'pom2:20>999 om2:20>999 act:2/999/0 agr2 >Run a=2/999/Yes agr3 agr3 agcr3 >next1 '
            + 'n=3/30/No agr1 agr1 agcr1 >first1 f=1/10/No agr2 agr2 agcr2 >next1 n2=2/999/Yes >ok '
            + 'stored2:999', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure Full_SaveRecord_MoveOnSaveOff()
    // CLAIM: a save, then MarkedOnly(false) in the same action: the stored row, the rows shown and the triggers.
    var
        P: TestPage "REC MarkedSave Full";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoFull(P, 'next', 0);
        Log.SetScript('move,chg,on,save,off');
        DoFull(P, 'Run', 0);
        ReadFull(P, 'a');
        DoFull(P, 'next', 0);
        ReadFull(P, 'n');
        DoFull(P, 'first', 0);
        ReadFull(P, 'f');
        DoFull(P, 'next', 0);
        ReadFull(P, 'n2');
        DoFull(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 agr1 agcr1 agr2 agr2 agcr2 >next1 agr2 '
            + 'act:2/999/0 agr2 agr2 agr3 agr4 agr5 agr6 agr7 agr2 agr1 agr2 agr2 agcr2 >Run '
            + 'a=2/20/Yes agr3 agr3 agcr3 >next1 n=3/30/No agr1 agr1 agcr1 >first1 f=1/10/No agr2 '
            + 'agr2 agcr2 >next1 n2=2/20/Yes >ok', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure Full_SaveRecord_ViewStaySaveOff()
    // CLAIM: a save, then MarkedOnly(false) in the same action: the stored row, the rows shown and the triggers.
    var
        P: TestPage "REC MarkedSave Full";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoFull(P, 'next', 0);
        Log.SetScript('keep');
        DoFull(P, 'Run', 0);
        Log.SetScript('chg,save,off');
        DoFull(P, 'Run', 0);
        ReadFull(P, 'a');
        DoFull(P, 'next', 0);
        ReadFull(P, 'n');
        DoFull(P, 'first', 0);
        ReadFull(P, 'f');
        DoFull(P, 'next', 0);
        ReadFull(P, 'n2');
        DoFull(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 agr1 agcr1 agr2 agr2 agcr2 >next1 agr2 '
            + 'act:2/20/1 agr2 agr2 agr4 agr6 agr2 agr2 agcr2 >Run agr2 pom2:20>999 om2:20>999 '
            + 'act:2/999/0 agr2 >Run a=2/999/Yes agr4 agr4 agcr4 >next1 n=4/40/Yes agr2 agr2 agcr2 '
            + '>first1 f=2/999/Yes agr4 agr4 agcr4 >next1 n2=4/40/Yes >ok stored2:999', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure Full_SaveRecord_ViewMoveSaveOff()
    // CLAIM: a save, then MarkedOnly(false) in the same action: the stored row, the rows shown and the triggers.
    var
        P: TestPage "REC MarkedSave Full";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoFull(P, 'next', 0);
        Log.SetScript('keep');
        DoFull(P, 'Run', 0);
        Log.SetScript('move,chg,save,off');
        DoFull(P, 'Run', 0);
        ReadFull(P, 'a');
        DoFull(P, 'next', 0);
        ReadFull(P, 'n');
        DoFull(P, 'first', 0);
        ReadFull(P, 'f');
        DoFull(P, 'next', 0);
        ReadFull(P, 'n2');
        DoFull(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 agr1 agcr1 agr2 agr2 agcr2 >next1 agr2 '
            + 'act:2/20/1 agr2 agr2 agr4 agr6 agr2 agr2 agcr2 >Run agr2 act:2/999/0 agr2 agr2 agr3 '
            + 'agr4 agr5 agr6 agr7 agr2 agr1 agr2 agr2 agcr2 >Run a=2/20/Yes agr3 agr3 agcr3 >next1 '
            + 'n=3/30/No agr1 agr1 agcr1 >first1 f=1/10/No agr2 agr2 agcr2 >next1 n2=2/20/Yes >ok', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure Full_SaveRecord_StayOnSave_ThenOff()
    // CLAIM: a save, then MarkedOnly(false) in a second action: the stored row, the rows shown and the triggers.
    var
        P: TestPage "REC MarkedSave Full";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoFull(P, 'next', 0);
        Log.SetScript('chg,on,save');
        DoFull(P, 'Run', 0);
        ReadFull(P, 'a');
        Log.SetScript('off');
        DoFull(P, 'Run', 0);
        ReadFull(P, 'b');
        DoFull(P, 'next', 0);
        ReadFull(P, 'n');
        DoFull(P, 'first', 0);
        ReadFull(P, 'f');
        DoFull(P, 'next', 0);
        ReadFull(P, 'n2');
        DoFull(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 agr1 agcr1 agr2 agr2 agcr2 >next1 agr2 '
            + 'pom2:20>999 om2:20>999 act:2/999/1 agr2 >Run a=2/999/Yes agr2 act:2/999/0 agr2 agr2 '
            + 'agr3 agr4 agr5 agr6 agr7 agr2 agr1 agr2 agr2 agcr2 >Run b=2/999/Yes agr3 agr3 agcr3 '
            + '>next1 n=3/30/No agr1 agr1 agcr1 >first1 f=1/10/No agr2 agr2 agcr2 >next1 n2=2/999/Yes '
            + '>ok stored2:999', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure Full_SaveRecord_MoveOnSave_ThenOff()
    // CLAIM: a save, then MarkedOnly(false) in a second action: the stored row, the rows shown and the triggers.
    var
        P: TestPage "REC MarkedSave Full";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoFull(P, 'next', 0);
        Log.SetScript('move,chg,on,save');
        DoFull(P, 'Run', 0);
        ReadFull(P, 'a');
        Log.SetScript('off');
        DoFull(P, 'Run', 0);
        ReadFull(P, 'b');
        DoFull(P, 'next', 0);
        ReadFull(P, 'n');
        DoFull(P, 'first', 0);
        ReadFull(P, 'f');
        DoFull(P, 'next', 0);
        ReadFull(P, 'n2');
        DoFull(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 agr1 agcr1 agr2 agr2 agcr2 >next1 agr2 '
            + 'act:2/999/1 agr2 agr2 agr4 agr6 agr2 agr2 agcr2 >Run a=2/20/Yes agr2 act:2/20/0 agr2 '
            + 'agr2 agr3 agr4 agr5 agr6 agr7 agr2 agr1 agr2 agr2 agcr2 >Run b=2/20/Yes agr3 agr3 '
            + 'agcr3 >next1 n=3/30/No agr1 agr1 agcr1 >first1 f=1/10/No agr2 agr2 agcr2 >next1 '
            + 'n2=2/20/Yes >ok', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure Full_SaveRecord_ViewMoveSave_ThenOff()
    // CLAIM: a save, then MarkedOnly(false) in a second action: the stored row, the rows shown and the triggers.
    var
        P: TestPage "REC MarkedSave Full";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoFull(P, 'next', 0);
        Log.SetScript('keep');
        DoFull(P, 'Run', 0);
        Log.SetScript('move,chg,save');
        DoFull(P, 'Run', 0);
        ReadFull(P, 'a');
        Log.SetScript('off');
        DoFull(P, 'Run', 0);
        ReadFull(P, 'b');
        DoFull(P, 'next', 0);
        ReadFull(P, 'n');
        DoFull(P, 'first', 0);
        ReadFull(P, 'f');
        DoFull(P, 'next', 0);
        ReadFull(P, 'n2');
        DoFull(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 agr1 agcr1 agr2 agr2 agcr2 >next1 agr2 '
            + 'act:2/20/1 agr2 agr2 agr4 agr6 agr2 agr2 agcr2 >Run agr2 act:2/999/1 agr2 agr2 agr4 '
            + 'agr6 agr2 agr2 agcr2 >Run a=2/20/Yes agr2 act:2/20/0 agr2 agr2 agr3 agr4 agr5 agr6 '
            + 'agr7 agr2 agr1 agr2 agr2 agcr2 >Run b=2/20/Yes agr3 agr3 agcr3 >next1 n=3/30/No agr1 '
            + 'agr1 agcr1 >first1 f=1/10/No agr2 agr2 agcr2 >next1 n2=2/20/Yes >ok', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure Full_SaveRecord_MoveOnSaveAssign()
    // CLAIM: a field assignment after a save in the same action: what the table and the page hold.
    var
        P: TestPage "REC MarkedSave Full";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoFull(P, 'next', 0);
        Log.SetScript('move,chg,on,save,chg2');
        DoFull(P, 'Run', 0);
        ReadFull(P, 'a');
        DoFull(P, 'next', 0);
        ReadFull(P, 'n');
        DoFull(P, 'first', 0);
        ReadFull(P, 'f');
        DoFull(P, 'next', 0);
        ReadFull(P, 'n2');
        DoFull(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 agr1 agcr1 agr2 agr2 agcr2 >next1 agr2 '
            + 'act:2/555/1 agr2 agr2 agr4 agr6 agr2 agr2 agcr2 >Run a=2/20/Yes agr4 agr4 agcr4 >next1 '
            + 'n=4/40/Yes agr2 agr2 agcr2 >first1 f=2/20/Yes agr4 agr4 agcr4 >next1 n2=4/40/Yes >ok', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure Full_SaveRecord_StayOnSaveAssign()
    // CLAIM: a field assignment after a save in the same action: what the table and the page hold.
    var
        P: TestPage "REC MarkedSave Full";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoFull(P, 'next', 0);
        Log.SetScript('chg,on,save,chg2');
        DoFull(P, 'Run', 0);
        ReadFull(P, 'a');
        DoFull(P, 'next', 0);
        ReadFull(P, 'n');
        DoFull(P, 'first', 0);
        ReadFull(P, 'f');
        DoFull(P, 'next', 0);
        ReadFull(P, 'n2');
        DoFull(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 agr1 agcr1 agr2 agr2 agcr2 >next1 agr2 '
            + 'pom2:20>999 om2:20>999 act:2/555/1 agr2 >Run a=2/555/Yes agr3 agr2 agr2 agcr2 >next1 '
            + 'n=2/999/Yes agr1 agr2 agr2 agcr2 >first1 f=2/999/Yes agr4 agr4 agcr4 >next1 '
            + 'n2=4/40/Yes >ok stored2:999', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure Full_SaveRecord_StayOnUnchSaveAssign()
    // CLAIM: a field assignment after a save in the same action: what the table and the page hold.
    var
        P: TestPage "REC MarkedSave Full";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoFull(P, 'next', 0);
        Log.SetScript('on,save,chg2');
        DoFull(P, 'Run', 0);
        ReadFull(P, 'a');
        DoFull(P, 'next', 0);
        ReadFull(P, 'n');
        DoFull(P, 'first', 0);
        ReadFull(P, 'f');
        DoFull(P, 'next', 0);
        ReadFull(P, 'n2');
        DoFull(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 agr1 agcr1 agr2 agr2 agcr2 >next1 agr2 '
            + 'act:2/555/1 agr2 >Run a=2/555/Yes agr3 agr2 agr2 agcr2 >next1 n=2/20/Yes agr1 agr2 '
            + 'agr2 agcr2 >first1 f=2/20/Yes agr4 agr4 agcr4 >next1 n2=4/40/Yes >ok', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure Full_SaveRecord_ViewStaySaveAssign()
    // CLAIM: a field assignment after a save in the same action: what the table and the page hold.
    var
        P: TestPage "REC MarkedSave Full";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoFull(P, 'next', 0);
        Log.SetScript('keep');
        DoFull(P, 'Run', 0);
        Log.SetScript('chg,save,chg2');
        DoFull(P, 'Run', 0);
        ReadFull(P, 'a');
        DoFull(P, 'next', 0);
        ReadFull(P, 'n');
        DoFull(P, 'first', 0);
        ReadFull(P, 'f');
        DoFull(P, 'next', 0);
        ReadFull(P, 'n2');
        DoFull(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 agr1 agcr1 agr2 agr2 agcr2 >next1 agr2 '
            + 'act:2/20/1 agr2 agr2 agr4 agr6 agr2 agr2 agcr2 >Run agr2 pom2:20>999 om2:20>999 '
            + 'act:2/555/1 agr2 >Run a=2/555/Yes agr4 agr4 agcr4 >next1 n=4/40/Yes agr2 agr2 agcr2 '
            + '>first1 f=2/999/Yes agr4 agr4 agcr4 >next1 n2=4/40/Yes >ok stored2:999', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure Full_SaveRecord_NoViewSaveAssign()
    // CLAIM: a field assignment after a save in the same action: what the table and the page hold.
    var
        P: TestPage "REC MarkedSave Full";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoFull(P, 'next', 0);
        Log.SetScript('chg,save,chg2');
        DoFull(P, 'Run', 0);
        ReadFull(P, 'a');
        DoFull(P, 'next', 0);
        ReadFull(P, 'n');
        DoFull(P, 'first', 0);
        ReadFull(P, 'f');
        DoFull(P, 'next', 0);
        ReadFull(P, 'n2');
        DoFull(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 agr1 agcr1 agr2 agr2 agcr2 >next1 agr2 '
            + 'pom2:20>999 om2:20>999 act:2/555/0 agr2 >Run a=2/555/Yes agr3 agr3 agcr3 >next1 '
            + 'n=3/30/No agr1 agr1 agcr1 >first1 f=1/10/No agr2 agr2 agcr2 >next1 n2=2/999/Yes >ok '
            + 'stored2:999', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure Full_SaveRecord_StaySaveThenOn()
    // CLAIM: a changed row saved on the shown row, before or after MarkedOnly(true).
    var
        P: TestPage "REC MarkedSave Full";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoFull(P, 'next', 0);
        Log.SetScript('chg,save,on');
        DoFull(P, 'Run', 0);
        ReadFull(P, 'a');
        DoFull(P, 'next', 0);
        ReadFull(P, 'n');
        DoFull(P, 'first', 0);
        ReadFull(P, 'f');
        DoFull(P, 'next', 0);
        ReadFull(P, 'n2');
        DoFull(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 agr1 agcr1 agr2 agr2 agcr2 >next1 agr2 '
            + 'pom2:20>999 om2:20>999 act:2/999/1 agr2 >Run a=2/999/Yes agr3 agr2 agr2 agcr2 >next1 '
            + 'n=2/999/Yes agr1 agr2 agr2 agcr2 >first1 f=2/999/Yes agr4 agr4 agcr4 >next1 '
            + 'n2=4/40/Yes >ok stored2:999', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure Full_SaveRecord_StayOnThenSave()
    // CLAIM: a changed row saved on the shown row, before or after MarkedOnly(true).
    var
        P: TestPage "REC MarkedSave Full";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoFull(P, 'next', 0);
        Log.SetScript('chg,on,save');
        DoFull(P, 'Run', 0);
        ReadFull(P, 'a');
        DoFull(P, 'next', 0);
        ReadFull(P, 'n');
        DoFull(P, 'first', 0);
        ReadFull(P, 'f');
        DoFull(P, 'next', 0);
        ReadFull(P, 'n2');
        DoFull(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 agr1 agcr1 agr2 agr2 agcr2 >next1 agr2 '
            + 'pom2:20>999 om2:20>999 act:2/999/1 agr2 >Run a=2/999/Yes agr3 agr2 agr2 agcr2 >next1 '
            + 'n=2/999/Yes agr1 agr2 agr2 agcr2 >first1 f=2/999/Yes agr4 agr4 agcr4 >next1 '
            + 'n2=4/40/Yes >ok stored2:999', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure Full_SaveRecord_UnmarkedSaveThenOn()
    // CLAIM: a changed row saved on the shown row, before or after MarkedOnly(true).
    var
        P: TestPage "REC MarkedSave Full";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoFull(P, 'goto', 3);
        Log.SetScript('chg,save,on');
        DoFull(P, 'Run', 0);
        ReadFull(P, 'a');
        DoFull(P, 'next', 0);
        ReadFull(P, 'n');
        DoFull(P, 'first', 0);
        ReadFull(P, 'f');
        DoFull(P, 'next', 0);
        ReadFull(P, 'n2');
        DoFull(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 agr1 agcr1 agr2 agr2 agcr2 agr3 agr3 '
            + 'agcr3 >goto31 agr3 pom3:30>999 om3:30>999 act:3/999/1 agr4 >Run a=3/30/Yes agr4 agcr4 '
            + '>next1 n=4/40/Yes agr1 agr2 agr2 agcr2 >first1 f=2/20/Yes agr3 agr2 agr2 agcr2 >next1 '
            + 'n2=2/20/Yes >ok stored3:999', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure Full_SaveRecord_UnmarkedOnThenSave()
    // CLAIM: a changed row saved on the shown row, before or after MarkedOnly(true).
    var
        P: TestPage "REC MarkedSave Full";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoFull(P, 'goto', 3);
        Log.SetScript('chg,on,save');
        DoFull(P, 'Run', 0);
        ReadFull(P, 'a');
        DoFull(P, 'next', 0);
        ReadFull(P, 'n');
        DoFull(P, 'first', 0);
        ReadFull(P, 'f');
        DoFull(P, 'next', 0);
        ReadFull(P, 'n2');
        DoFull(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 agr1 agcr1 agr2 agr2 agcr2 agr3 agr3 '
            + 'agcr3 >goto31 agr3 pom3:30>999 om3:30>999 act:3/999/1 agr4 >Run a=3/30/Yes agr4 agcr4 '
            + '>next1 n=4/40/Yes agr1 agr2 agr2 agcr2 >first1 f=2/20/Yes agr3 agr2 agr2 agcr2 >next1 '
            + 'n2=2/20/Yes >ok stored3:999', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure Full_SaveRecord_ViewStaySave()
    // CLAIM: a changed row saved on the shown row, before or after MarkedOnly(true).
    var
        P: TestPage "REC MarkedSave Full";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoFull(P, 'next', 0);
        Log.SetScript('keep');
        DoFull(P, 'Run', 0);
        Log.SetScript('chg,save');
        DoFull(P, 'Run', 0);
        ReadFull(P, 'a');
        DoFull(P, 'next', 0);
        ReadFull(P, 'n');
        DoFull(P, 'first', 0);
        ReadFull(P, 'f');
        DoFull(P, 'next', 0);
        ReadFull(P, 'n2');
        DoFull(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 agr1 agcr1 agr2 agr2 agcr2 >next1 agr2 '
            + 'act:2/20/1 agr2 agr2 agr4 agr6 agr2 agr2 agcr2 >Run agr2 pom2:20>999 om2:20>999 '
            + 'act:2/999/1 agr2 >Run a=2/999/Yes agr4 agr4 agcr4 >next1 n=4/40/Yes agr2 agr2 agcr2 '
            + '>first1 f=2/999/Yes agr4 agr4 agcr4 >next1 n2=4/40/Yes >ok stored2:999', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure Full_UpdateTrue_StayOnSaveOff()
    // CLAIM: a save, then MarkedOnly(false) in the same action: the stored row, the rows shown and the triggers.
    var
        P: TestPage "REC MarkedSave Full";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoFull(P, 'next', 0);
        Log.SetScript('chg,on,upd,off');
        DoFull(P, 'Run', 0);
        ReadFull(P, 'a');
        DoFull(P, 'next', 0);
        ReadFull(P, 'n');
        DoFull(P, 'first', 0);
        ReadFull(P, 'f');
        DoFull(P, 'next', 0);
        ReadFull(P, 'n2');
        DoFull(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 agr1 agcr1 agr2 agr2 agcr2 >next1 agr2 '
            + 'pom2:20>999 om2:20>999 act:2/999/0 agr2 agr2 agr3 agr4 agr5 agr6 agr7 agr2 agr1 agr2 '
            + 'agr2 agcr2 >Run a=2/999/Yes agr3 agr3 agcr3 >next1 n=3/30/No agr1 agr1 agcr1 >first1 '
            + 'f=1/10/No agr2 agr2 agcr2 >next1 n2=2/999/Yes >ok stored2:999', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure Full_UpdateTrue_MoveOnSaveOff()
    // CLAIM: a save, then MarkedOnly(false) in the same action: the stored row, the rows shown and the triggers.
    var
        P: TestPage "REC MarkedSave Full";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoFull(P, 'next', 0);
        Log.SetScript('move,chg,on,upd,off');
        DoFull(P, 'Run', 0);
        ReadFull(P, 'a');
        DoFull(P, 'next', 0);
        ReadFull(P, 'n');
        DoFull(P, 'first', 0);
        ReadFull(P, 'f');
        DoFull(P, 'next', 0);
        ReadFull(P, 'n2');
        DoFull(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 agr1 agcr1 agr2 agr2 agcr2 >next1 agr2 '
            + 'act:2/999/0 agr2 agr2 agr3 agr4 agr5 agr6 agr7 agr2 agr1 agr2 agr2 agcr2 >Run '
            + 'a=2/20/Yes agr3 agr3 agcr3 >next1 n=3/30/No agr1 agr1 agcr1 >first1 f=1/10/No agr2 '
            + 'agr2 agcr2 >next1 n2=2/20/Yes >ok', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure Full_UpdateTrue_ViewStaySaveOff()
    // CLAIM: a save, then MarkedOnly(false) in the same action: the stored row, the rows shown and the triggers.
    var
        P: TestPage "REC MarkedSave Full";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoFull(P, 'next', 0);
        Log.SetScript('keep');
        DoFull(P, 'Run', 0);
        Log.SetScript('chg,upd,off');
        DoFull(P, 'Run', 0);
        ReadFull(P, 'a');
        DoFull(P, 'next', 0);
        ReadFull(P, 'n');
        DoFull(P, 'first', 0);
        ReadFull(P, 'f');
        DoFull(P, 'next', 0);
        ReadFull(P, 'n2');
        DoFull(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 agr1 agcr1 agr2 agr2 agcr2 >next1 agr2 '
            + 'act:2/20/1 agr2 agr2 agr4 agr6 agr2 agr2 agcr2 >Run agr2 pom2:20>999 om2:20>999 '
            + 'act:2/999/0 agr2 agr2 agr3 agr4 agr5 agr6 agr7 agr2 agr1 agr2 agr2 agcr2 >Run '
            + 'a=2/999/Yes agr3 agr3 agcr3 >next1 n=3/30/No agr1 agr1 agcr1 >first1 f=1/10/No agr2 '
            + 'agr2 agcr2 >next1 n2=2/999/Yes >ok stored2:999', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure Full_UpdateTrue_ViewMoveSaveOff()
    // CLAIM: a save, then MarkedOnly(false) in the same action: the stored row, the rows shown and the triggers.
    var
        P: TestPage "REC MarkedSave Full";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoFull(P, 'next', 0);
        Log.SetScript('keep');
        DoFull(P, 'Run', 0);
        Log.SetScript('move,chg,upd,off');
        DoFull(P, 'Run', 0);
        ReadFull(P, 'a');
        DoFull(P, 'next', 0);
        ReadFull(P, 'n');
        DoFull(P, 'first', 0);
        ReadFull(P, 'f');
        DoFull(P, 'next', 0);
        ReadFull(P, 'n2');
        DoFull(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 agr1 agcr1 agr2 agr2 agcr2 >next1 agr2 '
            + 'act:2/20/1 agr2 agr2 agr4 agr6 agr2 agr2 agcr2 >Run agr2 act:2/999/0 agr2 agr2 agr3 '
            + 'agr4 agr5 agr6 agr7 agr2 agr1 agr2 agr2 agcr2 >Run a=2/20/Yes agr3 agr3 agcr3 >next1 '
            + 'n=3/30/No agr1 agr1 agcr1 >first1 f=1/10/No agr2 agr2 agcr2 >next1 n2=2/20/Yes >ok', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure Full_UpdateTrue_StayOnSave_ThenOff()
    // CLAIM: a save, then MarkedOnly(false) in a second action: the stored row, the rows shown and the triggers.
    var
        P: TestPage "REC MarkedSave Full";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoFull(P, 'next', 0);
        Log.SetScript('chg,on,upd');
        DoFull(P, 'Run', 0);
        ReadFull(P, 'a');
        Log.SetScript('off');
        DoFull(P, 'Run', 0);
        ReadFull(P, 'b');
        DoFull(P, 'next', 0);
        ReadFull(P, 'n');
        DoFull(P, 'first', 0);
        ReadFull(P, 'f');
        DoFull(P, 'next', 0);
        ReadFull(P, 'n2');
        DoFull(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 agr1 agcr1 agr2 agr2 agcr2 >next1 agr2 '
            + 'pom2:20>999 om2:20>999 act:2/999/1 agr2 agr2 agr4 agr6 agr2 agr2 agcr2 >Run '
            + 'a=2/999/Yes agr2 act:2/999/0 agr2 agr2 agr3 agr4 agr5 agr6 agr7 agr2 agr1 agr2 agr2 '
            + 'agcr2 >Run b=2/999/Yes agr3 agr3 agcr3 >next1 n=3/30/No agr1 agr1 agcr1 >first1 '
            + 'f=1/10/No agr2 agr2 agcr2 >next1 n2=2/999/Yes >ok stored2:999', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure Full_UpdateTrue_MoveOnSave_ThenOff()
    // CLAIM: a save, then MarkedOnly(false) in a second action: the stored row, the rows shown and the triggers.
    var
        P: TestPage "REC MarkedSave Full";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoFull(P, 'next', 0);
        Log.SetScript('move,chg,on,upd');
        DoFull(P, 'Run', 0);
        ReadFull(P, 'a');
        Log.SetScript('off');
        DoFull(P, 'Run', 0);
        ReadFull(P, 'b');
        DoFull(P, 'next', 0);
        ReadFull(P, 'n');
        DoFull(P, 'first', 0);
        ReadFull(P, 'f');
        DoFull(P, 'next', 0);
        ReadFull(P, 'n2');
        DoFull(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 agr1 agcr1 agr2 agr2 agcr2 >next1 agr2 '
            + 'act:2/999/1 agr2 agr2 agr4 agr6 agr2 agr2 agcr2 >Run a=2/20/Yes agr2 act:2/20/0 agr2 '
            + 'agr2 agr3 agr4 agr5 agr6 agr7 agr2 agr1 agr2 agr2 agcr2 >Run b=2/20/Yes agr3 agr3 '
            + 'agcr3 >next1 n=3/30/No agr1 agr1 agcr1 >first1 f=1/10/No agr2 agr2 agcr2 >next1 '
            + 'n2=2/20/Yes >ok', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure Full_UpdateTrue_ViewMoveSave_ThenOff()
    // CLAIM: a save, then MarkedOnly(false) in a second action: the stored row, the rows shown and the triggers.
    var
        P: TestPage "REC MarkedSave Full";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoFull(P, 'next', 0);
        Log.SetScript('keep');
        DoFull(P, 'Run', 0);
        Log.SetScript('move,chg,upd');
        DoFull(P, 'Run', 0);
        ReadFull(P, 'a');
        Log.SetScript('off');
        DoFull(P, 'Run', 0);
        ReadFull(P, 'b');
        DoFull(P, 'next', 0);
        ReadFull(P, 'n');
        DoFull(P, 'first', 0);
        ReadFull(P, 'f');
        DoFull(P, 'next', 0);
        ReadFull(P, 'n2');
        DoFull(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 agr1 agcr1 agr2 agr2 agcr2 >next1 agr2 '
            + 'act:2/20/1 agr2 agr2 agr4 agr6 agr2 agr2 agcr2 >Run agr2 act:2/999/1 agr2 agr2 agr4 '
            + 'agr6 agr2 agr2 agcr2 >Run a=2/20/Yes agr2 act:2/20/0 agr2 agr2 agr3 agr4 agr5 agr6 '
            + 'agr7 agr2 agr1 agr2 agr2 agcr2 >Run b=2/20/Yes agr3 agr3 agcr3 >next1 n=3/30/No agr1 '
            + 'agr1 agcr1 >first1 f=1/10/No agr2 agr2 agcr2 >next1 n2=2/20/Yes >ok', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure Full_UpdateTrue_MoveOnSaveAssign()
    // CLAIM: a field assignment after a save in the same action: what the table and the page hold.
    var
        P: TestPage "REC MarkedSave Full";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoFull(P, 'next', 0);
        Log.SetScript('move,chg,on,upd,chg2');
        DoFull(P, 'Run', 0);
        ReadFull(P, 'a');
        DoFull(P, 'next', 0);
        ReadFull(P, 'n');
        DoFull(P, 'first', 0);
        ReadFull(P, 'f');
        DoFull(P, 'next', 0);
        ReadFull(P, 'n2');
        DoFull(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 agr1 agcr1 agr2 agr2 agcr2 >next1 agr2 '
            + 'act:2/555/1 agr2 agr2 agr4 agr6 agr2 agr2 agcr2 >Run a=2/20/Yes agr4 agr4 agcr4 >next1 '
            + 'n=4/40/Yes agr2 agr2 agcr2 >first1 f=2/20/Yes agr4 agr4 agcr4 >next1 n2=4/40/Yes >ok', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure Full_UpdateTrue_StayOnSaveAssign()
    // CLAIM: a field assignment after a save in the same action: what the table and the page hold.
    var
        P: TestPage "REC MarkedSave Full";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoFull(P, 'next', 0);
        Log.SetScript('chg,on,upd,chg2');
        DoFull(P, 'Run', 0);
        ReadFull(P, 'a');
        DoFull(P, 'next', 0);
        ReadFull(P, 'n');
        DoFull(P, 'first', 0);
        ReadFull(P, 'f');
        DoFull(P, 'next', 0);
        ReadFull(P, 'n2');
        DoFull(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 agr1 agcr1 agr2 agr2 agcr2 >next1 agr2 '
            + 'pom2:20>999 om2:20>999 act:2/555/1 agr2 agr2 agr4 agr6 agr2 agr2 agcr2 >Run '
            + 'a=2/999/Yes agr4 agr4 agcr4 >next1 n=4/40/Yes agr2 agr2 agcr2 >first1 f=2/999/Yes agr4 '
            + 'agr4 agcr4 >next1 n2=4/40/Yes >ok stored2:999', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure Full_UpdateTrue_StayOnUnchSaveAssign()
    // CLAIM: a field assignment after a save in the same action: what the table and the page hold.
    var
        P: TestPage "REC MarkedSave Full";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoFull(P, 'next', 0);
        Log.SetScript('on,upd,chg2');
        DoFull(P, 'Run', 0);
        ReadFull(P, 'a');
        DoFull(P, 'next', 0);
        ReadFull(P, 'n');
        DoFull(P, 'first', 0);
        ReadFull(P, 'f');
        DoFull(P, 'next', 0);
        ReadFull(P, 'n2');
        DoFull(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 agr1 agcr1 agr2 agr2 agcr2 >next1 agr2 '
            + 'act:2/555/1 agr2 agr2 agr4 agr6 agr2 agr2 agcr2 >Run a=2/20/Yes agr4 agr4 agcr4 >next1 '
            + 'n=4/40/Yes agr2 agr2 agcr2 >first1 f=2/20/Yes agr4 agr4 agcr4 >next1 n2=4/40/Yes >ok', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure Full_UpdateTrue_ViewStaySaveAssign()
    // CLAIM: a field assignment after a save in the same action: what the table and the page hold.
    var
        P: TestPage "REC MarkedSave Full";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoFull(P, 'next', 0);
        Log.SetScript('keep');
        DoFull(P, 'Run', 0);
        Log.SetScript('chg,upd,chg2');
        DoFull(P, 'Run', 0);
        ReadFull(P, 'a');
        DoFull(P, 'next', 0);
        ReadFull(P, 'n');
        DoFull(P, 'first', 0);
        ReadFull(P, 'f');
        DoFull(P, 'next', 0);
        ReadFull(P, 'n2');
        DoFull(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 agr1 agcr1 agr2 agr2 agcr2 >next1 agr2 '
            + 'act:2/20/1 agr2 agr2 agr4 agr6 agr2 agr2 agcr2 >Run agr2 pom2:20>999 om2:20>999 '
            + 'act:2/555/1 agr2 agr2 agr4 agr6 agr2 agr2 agcr2 >Run a=2/999/Yes agr4 agr4 agcr4 '
            + '>next1 n=4/40/Yes agr2 agr2 agcr2 >first1 f=2/999/Yes agr4 agr4 agcr4 >next1 '
            + 'n2=4/40/Yes >ok stored2:999', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure Full_UpdateTrue_NoViewSaveAssign()
    // CLAIM: a field assignment after a save in the same action: what the table and the page hold.
    var
        P: TestPage "REC MarkedSave Full";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoFull(P, 'next', 0);
        Log.SetScript('chg,upd,chg2');
        DoFull(P, 'Run', 0);
        ReadFull(P, 'a');
        DoFull(P, 'next', 0);
        ReadFull(P, 'n');
        DoFull(P, 'first', 0);
        ReadFull(P, 'f');
        DoFull(P, 'next', 0);
        ReadFull(P, 'n2');
        DoFull(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 agr1 agcr1 agr2 agr2 agcr2 >next1 agr2 '
            + 'pom2:20>999 om2:20>999 act:2/555/0 agr2 agr2 agr3 agr4 agr5 agr6 agr7 agr2 agr1 agr2 '
            + 'agr2 agcr2 >Run a=2/999/Yes agr3 agr3 agcr3 >next1 n=3/30/No agr1 agr1 agcr1 >first1 '
            + 'f=1/10/No agr2 agr2 agcr2 >next1 n2=2/999/Yes >ok stored2:999', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure Full_UpdateTrue_StaySaveThenOn()
    // CLAIM: a changed row saved on the shown row, before or after MarkedOnly(true).
    var
        P: TestPage "REC MarkedSave Full";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoFull(P, 'next', 0);
        Log.SetScript('chg,upd,on');
        DoFull(P, 'Run', 0);
        ReadFull(P, 'a');
        DoFull(P, 'next', 0);
        ReadFull(P, 'n');
        DoFull(P, 'first', 0);
        ReadFull(P, 'f');
        DoFull(P, 'next', 0);
        ReadFull(P, 'n2');
        DoFull(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 agr1 agcr1 agr2 agr2 agcr2 >next1 agr2 '
            + 'pom2:20>999 om2:20>999 act:2/999/1 agr2 agr2 agr4 agr6 agr2 agr2 agcr2 >Run '
            + 'a=2/999/Yes agr4 agr4 agcr4 >next1 n=4/40/Yes agr2 agr2 agcr2 >first1 f=2/999/Yes agr4 '
            + 'agr4 agcr4 >next1 n2=4/40/Yes >ok stored2:999', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure Full_UpdateTrue_StayOnThenSave()
    // CLAIM: a changed row saved on the shown row, before or after MarkedOnly(true).
    var
        P: TestPage "REC MarkedSave Full";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoFull(P, 'next', 0);
        Log.SetScript('chg,on,upd');
        DoFull(P, 'Run', 0);
        ReadFull(P, 'a');
        DoFull(P, 'next', 0);
        ReadFull(P, 'n');
        DoFull(P, 'first', 0);
        ReadFull(P, 'f');
        DoFull(P, 'next', 0);
        ReadFull(P, 'n2');
        DoFull(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 agr1 agcr1 agr2 agr2 agcr2 >next1 agr2 '
            + 'pom2:20>999 om2:20>999 act:2/999/1 agr2 agr2 agr4 agr6 agr2 agr2 agcr2 >Run '
            + 'a=2/999/Yes agr4 agr4 agcr4 >next1 n=4/40/Yes agr2 agr2 agcr2 >first1 f=2/999/Yes agr4 '
            + 'agr4 agcr4 >next1 n2=4/40/Yes >ok stored2:999', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure Full_UpdateTrue_UnmarkedSaveThenOn()
    // CLAIM: a changed row saved on the shown row, before or after MarkedOnly(true).
    var
        P: TestPage "REC MarkedSave Full";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoFull(P, 'goto', 3);
        Log.SetScript('chg,upd,on');
        DoFull(P, 'Run', 0);
        ReadFull(P, 'a');
        DoFull(P, 'next', 0);
        ReadFull(P, 'n');
        DoFull(P, 'first', 0);
        ReadFull(P, 'f');
        DoFull(P, 'next', 0);
        ReadFull(P, 'n2');
        DoFull(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 agr1 agcr1 agr2 agr2 agcr2 agr3 agr3 '
            + 'agcr3 >goto31 agr3 pom3:30>999 om3:30>999 act:3/999/1 agr4 agr4 agr6 agr4 agr2 agr4 '
            + 'agr4 agcr4 >Run a=4/40/Yes agr6 agr6 agcr6 >next1 n=6/60/Yes agr2 agr2 agcr2 >first1 '
            + 'f=2/20/Yes agr4 agr4 agcr4 >next1 n2=4/40/Yes >ok stored3:999', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure Full_UpdateTrue_UnmarkedOnThenSave()
    // CLAIM: a changed row saved on the shown row, before or after MarkedOnly(true).
    var
        P: TestPage "REC MarkedSave Full";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoFull(P, 'goto', 3);
        Log.SetScript('chg,on,upd');
        DoFull(P, 'Run', 0);
        ReadFull(P, 'a');
        DoFull(P, 'next', 0);
        ReadFull(P, 'n');
        DoFull(P, 'first', 0);
        ReadFull(P, 'f');
        DoFull(P, 'next', 0);
        ReadFull(P, 'n2');
        DoFull(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 agr1 agcr1 agr2 agr2 agcr2 agr3 agr3 '
            + 'agcr3 >goto31 agr3 pom3:30>999 om3:30>999 act:3/999/1 agr4 agr4 agr6 agr4 agr2 agr4 '
            + 'agr4 agcr4 >Run a=4/40/Yes agr6 agr6 agcr6 >next1 n=6/60/Yes agr2 agr2 agcr2 >first1 '
            + 'f=2/20/Yes agr4 agr4 agcr4 >next1 n2=4/40/Yes >ok stored3:999', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure Full_UpdateTrue_ViewStaySave()
    // CLAIM: a changed row saved on the shown row, before or after MarkedOnly(true).
    var
        P: TestPage "REC MarkedSave Full";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoFull(P, 'next', 0);
        Log.SetScript('keep');
        DoFull(P, 'Run', 0);
        Log.SetScript('chg,upd');
        DoFull(P, 'Run', 0);
        ReadFull(P, 'a');
        DoFull(P, 'next', 0);
        ReadFull(P, 'n');
        DoFull(P, 'first', 0);
        ReadFull(P, 'f');
        DoFull(P, 'next', 0);
        ReadFull(P, 'n2');
        DoFull(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 agr1 agcr1 agr2 agr2 agcr2 >next1 agr2 '
            + 'act:2/20/1 agr2 agr2 agr4 agr6 agr2 agr2 agcr2 >Run agr2 pom2:20>999 om2:20>999 '
            + 'act:2/999/1 agr2 agr2 agr4 agr6 agr2 agr2 agcr2 >Run a=2/999/Yes agr4 agr4 agcr4 '
            + '>next1 n=4/40/Yes agr2 agr2 agcr2 >first1 f=2/999/Yes agr4 agr4 agcr4 >next1 '
            + 'n2=4/40/Yes >ok stored2:999', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    local procedure ReadRun(var P: TestPage "REC MarkedSave Run"; Tag: Text)
    begin
        if TryReadRun(P) then
            Log.Add(Tag + '=' + Seen)
        else
            Log.Add(Tag + '!' + CopyStr(GetLastErrorText(), 1, 60));
    end;

    [TryFunction]
    local procedure TryReadRun(var P: TestPage "REC MarkedSave Run")
    begin
        Seen := P.No.Value() + '/' + P.Val.Value() + '/' + P.Mark.Value();
    end;

    local procedure DoRun(var P: TestPage "REC MarkedSave Run"; Op: Text; Arg: Integer)
    var
        Label: Text;
    begin
        Label := StepLabel(Op, Arg);
        Res := '';
        if TryDoRun(P, Op, Arg) then
            Log.Add(Label + Res)
        else
            Log.Add(Label + '!' + CopyStr(GetLastErrorText(), 1, 90));
    end;

    [TryFunction]
    local procedure TryDoRun(var P: TestPage "REC MarkedSave Run"; Op: Text; Arg: Integer)
    begin
        case Op of
            'goto':
                Res := Format(P.GoToKey(Arg), 0, 2);
            'first':
                Res := Format(P.First(), 0, 2);
            'next':
                Res := Format(P.Next(), 0, 2);
            'ok':
                P.OK().Invoke();
            'Run':
                P.Run.Invoke();
            else
                Error('unknown step %1', Op);
        end;
    end;

    local procedure ReadFull(var P: TestPage "REC MarkedSave Full"; Tag: Text)
    begin
        if TryReadFull(P) then
            Log.Add(Tag + '=' + Seen)
        else
            Log.Add(Tag + '!' + CopyStr(GetLastErrorText(), 1, 60));
    end;

    [TryFunction]
    local procedure TryReadFull(var P: TestPage "REC MarkedSave Full")
    begin
        Seen := P.No.Value() + '/' + P.Val.Value() + '/' + P.Mark.Value();
    end;

    local procedure DoFull(var P: TestPage "REC MarkedSave Full"; Op: Text; Arg: Integer)
    var
        Label: Text;
    begin
        Label := StepLabel(Op, Arg);
        Res := '';
        if TryDoFull(P, Op, Arg) then
            Log.Add(Label + Res)
        else
            Log.Add(Label + '!' + CopyStr(GetLastErrorText(), 1, 90));
    end;

    [TryFunction]
    local procedure TryDoFull(var P: TestPage "REC MarkedSave Full"; Op: Text; Arg: Integer)
    begin
        case Op of
            'goto':
                Res := Format(P.GoToKey(Arg), 0, 2);
            'first':
                Res := Format(P.First(), 0, 2);
            'next':
                Res := Format(P.Next(), 0, 2);
            'ok':
                P.OK().Invoke();
            'Run':
                P.Run.Invoke();
            else
                Error('unknown step %1', Op);
        end;
    end;

    [Test]
    procedure VarSetValue_NoPart_Plain_OtherRow()
    // CLAIM: SetValue of a page variable field after GoToKey: the row read before OnValidate and what the parts read.
    var
        P: TestPage "REC MarkedSave VarNone";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoPVNone(P, 'next', 0);
        DoPVNone(P, 'goto', 6);
        DoPVNone(P, 'setPV', 0);
        ReadPVNone(P, 's');
        DoPVNone(P, 'Noop', 0);
        ReadPVNone(P, 'a');
        DoPVNone(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 >next1 >goto61 agr6 pgv6:60:x >setPV '
            + 's=6/60/Yes/x agr6 act:6/60/x agr6 agr6 agr7 agr6 agr5 agr4 agr3 agr2 agr1 >Noop '
            + 'a=6/60/Yes/x agr6 >ok', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure VarSetValue_NoPart_Plain_SameRow()
    // CLAIM: SetValue of a page variable field after GoToKey: the row read before OnValidate and what the parts read.
    var
        P: TestPage "REC MarkedSave VarNone";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoPVNone(P, 'next', 0);
        DoPVNone(P, 'goto', 2);
        DoPVNone(P, 'setPV', 0);
        ReadPVNone(P, 's');
        DoPVNone(P, 'Noop', 0);
        ReadPVNone(P, 'a');
        DoPVNone(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 >next1 >goto21 agr2 pgv2:20:x >setPV '
            + 's=2/20/Yes/x agr2 act:2/20/x agr2 agr2 agr3 agr4 agr5 agr6 agr7 agr2 agr1 >Noop '
            + 'a=2/20/Yes/x agr2 >ok', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure VarSetValue_NoPart_Marked_OtherRow()
    // CLAIM: SetValue of a page variable field after GoToKey: the row read before OnValidate and what the parts read.
    var
        P: TestPage "REC MarkedSave VarNone";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoPVNone(P, 'next', 0);
        DoPVNone(P, 'Show', 0);
        DoPVNone(P, 'goto', 6);
        DoPVNone(P, 'setPV', 0);
        ReadPVNone(P, 's');
        DoPVNone(P, 'Noop', 0);
        ReadPVNone(P, 'a');
        DoPVNone(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 >next1 agr2 agr2 act:2/1 agr2 agr2 agr4 '
            + 'agr6 agr2 >Show >goto61 agr6 pgv6:60:x >setPV s=6/60/Yes/x agr6 act:6/60/x agr6 agr6 '
            + 'agr4 agr2 >Noop a=6/60/Yes/x agr6 >ok', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure VarSetValue_NoPart_Marked_SameRow()
    // CLAIM: SetValue of a page variable field after GoToKey: the row read before OnValidate and what the parts read.
    var
        P: TestPage "REC MarkedSave VarNone";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoPVNone(P, 'next', 0);
        DoPVNone(P, 'Show', 0);
        DoPVNone(P, 'goto', 2);
        DoPVNone(P, 'setPV', 0);
        ReadPVNone(P, 's');
        DoPVNone(P, 'Noop', 0);
        ReadPVNone(P, 'a');
        DoPVNone(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 >next1 agr2 agr2 act:2/1 agr2 agr2 agr4 '
            + 'agr6 agr2 >Show >goto21 pgv2:20:x >setPV s=2/20/Yes/x agr2 act:2/20/x agr2 agr2 agr4 '
            + 'agr6 agr2 >Noop a=2/20/Yes/x >ok', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure VarSetValue_ShownPart_Plain_OtherRow()
    // CLAIM: SetValue of a page variable field after GoToKey: the row read before OnValidate and what the parts read.
    var
        P: TestPage "REC MarkedSave VarShown";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoPVShown(P, 'next', 0);
        DoPVShown(P, 'goto', 6);
        DoPVShown(P, 'setPV', 0);
        ReadPVShown(P, 's');
        DoPVShown(P, 'Noop', 0);
        ReadPVShown(P, 'a');
        DoPVShown(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 part1 part2 part3 part4 part5 part6 part7 '
            + 'part1 part1 pcur1 >next1 >goto61 agr6 pgv6:60:x >setPV s=6/60/Yes/x agr6 act:6/60/x '
            + 'agr6 agr6 agr7 agr6 agr5 agr4 agr3 agr2 agr1 part1 part2 part3 part4 part5 part6 part7 '
            + 'part1 part1 pcur1 >Noop a=6/60/Yes/x agr6 >ok', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure VarSetValue_ShownPart_Plain_SameRow()
    // CLAIM: SetValue of a page variable field after GoToKey: the row read before OnValidate and what the parts read.
    var
        P: TestPage "REC MarkedSave VarShown";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoPVShown(P, 'next', 0);
        DoPVShown(P, 'goto', 2);
        DoPVShown(P, 'setPV', 0);
        ReadPVShown(P, 's');
        DoPVShown(P, 'Noop', 0);
        ReadPVShown(P, 'a');
        DoPVShown(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 part1 part2 part3 part4 part5 part6 part7 '
            + 'part1 part1 pcur1 >next1 >goto21 agr2 pgv2:20:x >setPV s=2/20/Yes/x agr2 act:2/20/x '
            + 'agr2 agr2 agr3 agr4 agr5 agr6 agr7 agr2 agr1 part1 part2 part3 part4 part5 part6 part7 '
            + 'part1 part1 pcur1 >Noop a=2/20/Yes/x agr2 >ok', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure VarSetValue_ShownPart_Marked_OtherRow()
    // CLAIM: SetValue of a page variable field after GoToKey: the row read before OnValidate and what the parts read.
    var
        P: TestPage "REC MarkedSave VarShown";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoPVShown(P, 'next', 0);
        DoPVShown(P, 'Show', 0);
        DoPVShown(P, 'goto', 6);
        DoPVShown(P, 'setPV', 0);
        ReadPVShown(P, 's');
        DoPVShown(P, 'Noop', 0);
        ReadPVShown(P, 'a');
        DoPVShown(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 part1 part2 part3 part4 part5 part6 part7 '
            + 'part1 part1 pcur1 >next1 agr2 agr2 act:2/1 agr2 agr2 agr4 agr6 agr2 part1 part2 part3 '
            + 'part4 part5 part6 part7 part1 part1 pcur1 >Show >goto61 agr6 pgv6:60:x >setPV '
            + 's=6/60/Yes/x agr6 act:6/60/x agr6 agr6 agr4 agr2 part1 part2 part3 part4 part5 part6 '
            + 'part7 part1 part1 pcur1 >Noop a=6/60/Yes/x agr6 >ok', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure VarSetValue_ShownPart_Marked_SameRow()
    // CLAIM: SetValue of a page variable field after GoToKey: the row read before OnValidate and what the parts read.
    var
        P: TestPage "REC MarkedSave VarShown";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoPVShown(P, 'next', 0);
        DoPVShown(P, 'Show', 0);
        DoPVShown(P, 'goto', 2);
        DoPVShown(P, 'setPV', 0);
        ReadPVShown(P, 's');
        DoPVShown(P, 'Noop', 0);
        ReadPVShown(P, 'a');
        DoPVShown(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 part1 part2 part3 part4 part5 part6 part7 '
            + 'part1 part1 pcur1 >next1 agr2 agr2 act:2/1 agr2 agr2 agr4 agr6 agr2 part1 part2 part3 '
            + 'part4 part5 part6 part7 part1 part1 pcur1 >Show >goto21 pgv2:20:x >setPV s=2/20/Yes/x '
            + 'agr2 act:2/20/x agr2 agr2 agr4 agr6 agr2 part1 part2 part3 part4 part5 part6 part7 '
            + 'part1 part1 pcur1 >Noop a=2/20/Yes/x >ok', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure VarSetValue_LinkedPart_Plain_OtherRow()
    // CLAIM: SetValue of a page variable field after GoToKey: the row read before OnValidate and what the parts read.
    var
        P: TestPage "REC MarkedSave VarLinked";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoPVLinked(P, 'next', 0);
        DoPVLinked(P, 'goto', 6);
        DoPVLinked(P, 'setPV', 0);
        ReadPVLinked(P, 's');
        DoPVLinked(P, 'Noop', 0);
        ReadPVLinked(P, 'a');
        DoPVLinked(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 part1 part1 pcur1 part2 part2 pcur2 '
            + '>next1 part1 part1 pcur1 part2 part2 pcur2 part3 part3 pcur3 part4 part4 pcur4 part5 '
            + 'part5 pcur5 part6 part6 pcur6 >goto61 agr6 pgv6:60:x >setPV s=6/60/Yes/x agr6 '
            + 'act:6/60/x agr6 agr6 agr7 agr6 agr5 agr4 agr3 agr2 agr1 part6 part6 pcur6 >Noop '
            + 'a=6/60/Yes/x agr6 >ok', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure VarSetValue_LinkedPart_Plain_SameRow()
    // CLAIM: SetValue of a page variable field after GoToKey: the row read before OnValidate and what the parts read.
    var
        P: TestPage "REC MarkedSave VarLinked";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoPVLinked(P, 'next', 0);
        DoPVLinked(P, 'goto', 2);
        DoPVLinked(P, 'setPV', 0);
        ReadPVLinked(P, 's');
        DoPVLinked(P, 'Noop', 0);
        ReadPVLinked(P, 'a');
        DoPVLinked(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 part1 part1 pcur1 part2 part2 pcur2 '
            + '>next1 part1 part1 pcur1 part2 part2 pcur2 >goto21 agr2 pgv2:20:x >setPV s=2/20/Yes/x '
            + 'agr2 act:2/20/x agr2 agr2 agr3 agr4 agr5 agr6 agr7 agr2 agr1 part2 part2 pcur2 >Noop '
            + 'a=2/20/Yes/x agr2 >ok', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure VarSetValue_LinkedPart_Marked_OtherRow()
    // CLAIM: SetValue of a page variable field after GoToKey: the row read before OnValidate and what the parts read.
    var
        P: TestPage "REC MarkedSave VarLinked";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoPVLinked(P, 'next', 0);
        DoPVLinked(P, 'Show', 0);
        DoPVLinked(P, 'goto', 6);
        DoPVLinked(P, 'setPV', 0);
        ReadPVLinked(P, 's');
        DoPVLinked(P, 'Noop', 0);
        ReadPVLinked(P, 'a');
        DoPVLinked(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 part1 part1 pcur1 part2 part2 pcur2 '
            + '>next1 agr2 agr2 act:2/1 agr2 agr2 agr4 agr6 agr2 part2 part2 pcur2 >Show part4 part4 '
            + 'pcur4 part6 part6 pcur6 >goto61 agr6 pgv6:60:x >setPV s=6/60/Yes/x agr6 act:6/60/x '
            + 'agr6 agr6 agr4 agr2 part6 part6 pcur6 >Noop a=6/60/Yes/x agr6 >ok', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    [Test]
    procedure VarSetValue_LinkedPart_Marked_SameRow()
    // CLAIM: SetValue of a page variable field after GoToKey: the row read before OnValidate and what the parts read.
    var
        P: TestPage "REC MarkedSave VarLinked";
    begin
        Initialize(7, '2,4,6');

        P.OpenEdit();
        DoPVLinked(P, 'next', 0);
        DoPVLinked(P, 'Show', 0);
        DoPVLinked(P, 'goto', 2);
        DoPVLinked(P, 'setPV', 0);
        ReadPVLinked(P, 's');
        DoPVLinked(P, 'Noop', 0);
        ReadPVLinked(P, 'a');
        DoPVLinked(P, 'ok', 0);
        AddStoredChanges();

        Assert.AreEqual(
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 part1 part1 pcur1 part2 part2 pcur2 '
            + '>next1 agr2 agr2 act:2/1 agr2 agr2 agr4 agr6 agr2 part2 part2 pcur2 >Show >goto21 '
            + 'pgv2:20:x >setPV s=2/20/Yes/x agr2 act:2/20/x agr2 agr2 agr4 agr6 agr2 part2 part2 '
            + 'pcur2 >Noop a=2/20/Yes/x >ok', Log.Get(), 'Trigger order, rows shown and stored values');
    end;

    local procedure ReadPVNone(var P: TestPage "REC MarkedSave VarNone"; Tag: Text)
    begin
        if TryReadPVNone(P) then
            Log.Add(Tag + '=' + Seen)
        else
            Log.Add(Tag + '!' + CopyStr(GetLastErrorText(), 1, 60));
    end;

    [TryFunction]
    local procedure TryReadPVNone(var P: TestPage "REC MarkedSave VarNone")
    begin
        Seen := P.No.Value() + '/' + P.Val.Value() + '/' + P.Mark.Value() + '/' + P.PV.Value();
    end;

    local procedure DoPVNone(var P: TestPage "REC MarkedSave VarNone"; Op: Text; Arg: Integer)
    var
        Label: Text;
    begin
        Label := StepLabel(Op, Arg);
        Res := '';
        if TryDoPVNone(P, Op, Arg) then
            Log.Add(Label + Res)
        else
            Log.Add(Label + '!' + CopyStr(GetLastErrorText(), 1, 90));
    end;

    [TryFunction]
    local procedure TryDoPVNone(var P: TestPage "REC MarkedSave VarNone"; Op: Text; Arg: Integer)
    begin
        case Op of
            'goto':
                Res := Format(P.GoToKey(Arg), 0, 2);
            'first':
                Res := Format(P.First(), 0, 2);
            'next':
                Res := Format(P.Next(), 0, 2);
            'ok':
                P.OK().Invoke();
            'Show':
                P.Show.Invoke();
            'Noop':
                P.Noop.Invoke();
            'setPV':
                P.PV.SetValue('x');
            else
                Error('unknown step %1', Op);
        end;
    end;

    local procedure ReadPVShown(var P: TestPage "REC MarkedSave VarShown"; Tag: Text)
    begin
        if TryReadPVShown(P) then
            Log.Add(Tag + '=' + Seen)
        else
            Log.Add(Tag + '!' + CopyStr(GetLastErrorText(), 1, 60));
    end;

    [TryFunction]
    local procedure TryReadPVShown(var P: TestPage "REC MarkedSave VarShown")
    begin
        Seen := P.No.Value() + '/' + P.Val.Value() + '/' + P.Mark.Value() + '/' + P.PV.Value();
    end;

    local procedure DoPVShown(var P: TestPage "REC MarkedSave VarShown"; Op: Text; Arg: Integer)
    var
        Label: Text;
    begin
        Label := StepLabel(Op, Arg);
        Res := '';
        if TryDoPVShown(P, Op, Arg) then
            Log.Add(Label + Res)
        else
            Log.Add(Label + '!' + CopyStr(GetLastErrorText(), 1, 90));
    end;

    [TryFunction]
    local procedure TryDoPVShown(var P: TestPage "REC MarkedSave VarShown"; Op: Text; Arg: Integer)
    begin
        case Op of
            'goto':
                Res := Format(P.GoToKey(Arg), 0, 2);
            'first':
                Res := Format(P.First(), 0, 2);
            'next':
                Res := Format(P.Next(), 0, 2);
            'ok':
                P.OK().Invoke();
            'Show':
                P.Show.Invoke();
            'Noop':
                P.Noop.Invoke();
            'setPV':
                P.PV.SetValue('x');
            else
                Error('unknown step %1', Op);
        end;
    end;

    local procedure ReadPVLinked(var P: TestPage "REC MarkedSave VarLinked"; Tag: Text)
    begin
        if TryReadPVLinked(P) then
            Log.Add(Tag + '=' + Seen)
        else
            Log.Add(Tag + '!' + CopyStr(GetLastErrorText(), 1, 60));
    end;

    [TryFunction]
    local procedure TryReadPVLinked(var P: TestPage "REC MarkedSave VarLinked")
    begin
        Seen := P.No.Value() + '/' + P.Val.Value() + '/' + P.Mark.Value() + '/' + P.PV.Value();
    end;

    local procedure DoPVLinked(var P: TestPage "REC MarkedSave VarLinked"; Op: Text; Arg: Integer)
    var
        Label: Text;
    begin
        Label := StepLabel(Op, Arg);
        Res := '';
        if TryDoPVLinked(P, Op, Arg) then
            Log.Add(Label + Res)
        else
            Log.Add(Label + '!' + CopyStr(GetLastErrorText(), 1, 90));
    end;

    [TryFunction]
    local procedure TryDoPVLinked(var P: TestPage "REC MarkedSave VarLinked"; Op: Text; Arg: Integer)
    begin
        case Op of
            'goto':
                Res := Format(P.GoToKey(Arg), 0, 2);
            'first':
                Res := Format(P.First(), 0, 2);
            'next':
                Res := Format(P.Next(), 0, 2);
            'ok':
                P.OK().Invoke();
            'Show':
                P.Show.Invoke();
            'Noop':
                P.Noop.Invoke();
            'setPV':
                P.PV.SetValue('x');
            else
                Error('unknown step %1', Op);
        end;
    end;
}
