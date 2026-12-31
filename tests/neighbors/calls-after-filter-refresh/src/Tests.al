codeunit 77400 "CFR Tests"
{
    Subtype = Test;

    local procedure Seed(Rows: Integer)
    var
        Row: Record "CFR Row";
        I: Integer;
    begin
        Row.DeleteAll();
        for I := 1 to Rows do begin
            Row."No." := I;
            Row.Batch := 1;
            Row.Note := Format(1000 - I);
            Row.Insert();
        end;
        Commit();
    end;

    local procedure Open(var P: TestPage "CFR Measured"; Rows: Integer)
    begin
        Seed(Rows);
        P.OpenEdit();
        P.BatchCtl.SetValue(1);
    end;

    local procedure Shows(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('got %1, want %2', Actual, Expected);
    end;

    [Test]
    procedure Visible_39()
    var
        P: TestPage "CFR Measured";
    begin
        Open(P, 39);
        P.NoCtl.Visible();
    end;

    [Test]
    procedure Visible_40()
    var
        P: TestPage "CFR Measured";
    begin
        Open(P, 40);
        P.NoCtl.Visible();
        P.Nothing.Enabled();
        P.NoteCtl.Editable();
    end;

    [Test]
    procedure Action_40()
    var
        P: TestPage "CFR Measured";
    begin
        Open(P, 40);
        P.Nothing.Invoke();
        Shows(P.NoCtl.Value(), '1');
    end;

    [Test]
    procedure ActionUpdate_40()
    var
        P: TestPage "CFR Measured";
    begin
        Open(P, 40);
        P.UpdateOnly.Invoke();
        Shows(P.NoCtl.Value(), '1');
    end;

    [Test]
    procedure ActionAddsOne()
    var
        P: TestPage "CFR Measured";
    begin
        Open(P, 40);
        P.AddOne.Invoke();
        Shows(P.NoCtl.Value(), '1');
    end;

    [Test]
    procedure ActionAddsTwo()
    var
        P: TestPage "CFR Measured";
    begin
        Open(P, 40);
        P.AddTwo.Invoke();
        Shows(P.NoCtl.Value(), '1');
    end;

    [Test]
    procedure SecondAction()
    var
        P: TestPage "CFR Measured";
    begin
        Open(P, 40);
        P.Nothing.Invoke();
        P.Nothing.Invoke();
        Shows(P.NoCtl.Value(), '1');
    end;

    [Test]
    procedure CurrentRecordTrigger()
    var
        P: TestPage "CFR Current";
    begin
        Seed(40);
        P.OpenEdit();
        P.BatchCtl.SetValue(1);
        P.NoCtl.Visible();
        P.Nothing.Invoke();
        Shows(P.NoCtl.Value(), '1');
    end;

    [Test]
    procedure ActionModifies()
    var
        P: TestPage "CFR Measured";
    begin
        Open(P, 40);
        P.Change.Invoke();
    end;

    [Test]
    procedure ActionDeletes()
    var
        P: TestPage "CFR Measured";
    begin
        Open(P, 40);
        P.Remove.Invoke();
    end;

    [Test]
    procedure ActionRenames()
    var
        P: TestPage "CFR Measured";
    begin
        Open(P, 40);
        P.RenameRow.Invoke();
    end;

    [Test]
    procedure ActionMovesRec()
    var
        P: TestPage "CFR Measured";
    begin
        Open(P, 40);
        P.MoveRec.Invoke();
    end;

    [Test]
    procedure ActionSavesRecord()
    var
        P: TestPage "CFR Measured";
    begin
        Open(P, 40);
        P.SaveRow.Invoke();
    end;

    [Test]
    procedure ActionUpdatesSaving()
    var
        P: TestPage "CFR Measured";
    begin
        Open(P, 40);
        P.UpdateSaving.Invoke();
    end;

    [Test]
    procedure AfterNext()
    var
        P: TestPage "CFR Measured";
    begin
        Open(P, 40);
        P.Next();
        P.Nothing.Invoke();
    end;

    [Test]
    procedure PropertyAfterNew()
    var
        P: TestPage "CFR Measured";
    begin
        Open(P, 40);
        P.New();
        P.NoCtl.Visible();
    end;

    [Test]
    procedure AfterWriteOfTheTest()
    var
        P: TestPage "CFR Measured";
        Row: Record "CFR Row";
    begin
        Open(P, 40);
        Row.Get(2);
        Row.Note := 'x';
        Row.Modify();
        P.Nothing.Invoke();
    end;

    [Test]
    procedure SecondSetValue()
    var
        P: TestPage "CFR Measured";
    begin
        Open(P, 40);
        P.BatchCtl.SetValue(2);
        Shows(P.NoCtl.Value(), '0');
    end;

    [Test]
    procedure NoRowTriggers()
    var
        P: TestPage "CFR No Triggers";
    begin
        Seed(40);
        P.OpenEdit();
        P.BatchCtl.SetValue(1);
        P.NoCtl.Visible();
    end;

    [Test]
    procedure OnlyOnAfterGetRecord()
    var
        P: TestPage "CFR Get Only";
    begin
        Seed(40);
        P.OpenEdit();
        P.BatchCtl.SetValue(1);
        P.NoCtl.Visible();
    end;

    [Test]
    procedure RowTriggerReadsXRec()
    var
        P: TestPage "CFR Reads XRec";
    begin
        Seed(40);
        P.OpenEdit();
        P.BatchCtl.SetValue(1);
        P.Nothing.Invoke();
        Shows(P.NoCtl.Value(), '1');
    end;

    [Test]
    procedure DescendingView()
    var
        P: TestPage "CFR Descending";
    begin
        Seed(41);
        P.OpenEdit();
        P.BatchCtl.SetValue(1);
        P.Nothing.Invoke();
        Shows(P.NoCtl.Value(), '0');
    end;

    [Test]
    procedure PageExtensionTrigger()
    var
        P: TestPage "CFR Extended";
    begin
        Seed(40);
        P.OpenEdit();
        P.BatchCtl.SetValue(1);
        P.NoCtl.Visible();
    end;

    [Test]
    procedure SecondaryKeyView()
    var
        P: TestPage "CFR Key";
    begin
        Seed(41);
        P.OpenEdit();
        P.BatchCtl.SetValue(1);
        P.Nothing.Invoke();
        Shows(P.NoCtl.Value(), '41');
    end;

    [Test]
    procedure MarkedOnlyView()
    var
        P: TestPage "CFR Marked";
    begin
        Seed(46);
        P.OpenEdit();
        P.BatchCtl.SetValue(1);
        P.Nothing.Invoke();
        Shows(P.NoCtl.Value(), '6');
    end;

    [Test]
    procedure TwoRowsFirstFromTheLine()
    var
        P: TestPage "CFR Measured";
    begin
        Open(P, 39);
        P.AddTwoFirst.Invoke();
        Shows(P.NoCtl.Value(), '0');
    end;

    [Test]
    procedure TenRowsFirstFromTheLine()
    var
        P: TestPage "CFR Measured";
    begin
        Open(P, 39);
        P.AddTenFirst.Invoke();
        Shows(P.NoCtl.Value(), '1');
    end;

    [Test]
    procedure TenRowsFirst()
    var
        P: TestPage "CFR Measured";
    begin
        Open(P, 40);
        P.AddTenFirst.Invoke();
        Shows(P.NoCtl.Value(), '1');
    end;

    [Test]
    procedure ActionError()
    var
        P: TestPage "CFR Measured";
    begin
        Open(P, 40);
        asserterror P.Fail.Invoke();
        Shows(GetLastErrorText(), 'BOOM');
        P.Nothing.Invoke();
        Shows(P.NoCtl.Value(), '1');
    end;

    [Test]
    procedure ActionErrorAfterInsert()
    var
        P: TestPage "CFR Measured";
        Row: Record "CFR Row";
    begin
        Open(P, 40);
        asserterror P.AddThenFail.Invoke();
        Shows(Format(Row.Count()), '40');
        P.NoCtl.Visible();
        P.Nothing.Invoke();
        Shows(P.NoCtl.Value(), '1');
    end;

    [Test]
    procedure CallAfterErrorAfterSaveRecord()
    var
        P: TestPage "CFR Measured";
    begin
        Open(P, 40);
        asserterror P.SaveThenFail.Invoke();
        Shows(GetLastErrorText(), 'BOOM');
        P.Nothing.Invoke();
    end;

    [Test]
    [HandlerFunctions('CardHandler')]
    procedure RunObjectCard()
    var
        P: TestPage "CFR Measured";
    begin
        Open(P, 40);
        P.RunCard.Invoke();
        P.NoCtl.Visible();
        Shows(P.NoCtl.Value(), '1');
        P.Close();
    end;

    [Test]
    [HandlerFunctions('CardHandler')]
    procedure ActionAfterRunObject()
    var
        P: TestPage "CFR Measured";
    begin
        Open(P, 40);
        P.RunCard.Invoke();
        P.Nothing.Invoke();
    end;

    [Test]
    procedure RunObjectWithLink()
    var
        P: TestPage "CFR Measured";
    begin
        Open(P, 40);
        P.RunCardLinked.Invoke();
    end;

    [Test]
    procedure RunObjectCodeunit()
    var
        P: TestPage "CFR Measured";
    begin
        Open(P, 40);
        P.RunUnit.Invoke();
    end;

    [PageHandler]
    procedure CardHandler(var Card: TestPage "CFR Card")
    begin
        Shows(Card.NoCtl.Value(), '1');
    end;

    [Test]
    procedure SecondFilterEarlierRows()
    var
        P: TestPage "CFR Measured";
        Row: Record "CFR Row";
        No: Integer;
    begin
        Seed(40);
        for No := 101 to 140 do begin
            Row."No." := No;
            Row.Batch := 2;
            Row.Insert();
        end;
        Commit();
        P.OpenEdit();
        P.BatchCtl.SetValue(2);
        P.BatchCtl.SetValue(1);
        Shows(P.NoCtl.Value(), '40');
    end;

    [Test]
    procedure SecondFilterKeepsTheRow()
    var
        P: TestPage "CFR Measured";
        Row: Record "CFR Row";
        No: Integer;
    begin
        Seed(40);
        for No := 101 to 140 do begin
            Row."No." := No;
            Row.Batch := 2;
            Row.Insert();
        end;
        Commit();
        P.OpenEdit();
        P.BatchCtl.SetValue(1);
        P.BatchCtl.SetValue(4);
        Shows(P.NoCtl.Value(), '1');
    end;

    [Test]
    procedure SecondFilterLaterRows()
    var
        P: TestPage "CFR Measured";
        Row: Record "CFR Row";
        No: Integer;
    begin
        Seed(40);
        for No := 101 to 140 do begin
            Row."No." := No;
            Row.Batch := 2;
            Row.Insert();
        end;
        Commit();
        P.OpenEdit();
        P.BatchCtl.SetValue(1);
        P.BatchCtl.SetValue(2);
        Shows(P.NoCtl.Value(), '101');
    end;

    [Test]
    procedure DeletesThreeWithCurrentRecord()
    var
        P: TestPage "CFR Current";
    begin
        Seed(40);
        P.OpenEdit();
        P.BatchCtl.SetValue(1);
        P.RemoveThree.Invoke();
    end;

    [Test]
    procedure ActionChangesTwoByVariable()
    var
        P: TestPage "CFR Measured";
    begin
        Open(P, 40);
        P.ChangeTwo.Invoke();
        Shows(P.NoCtl.Value(), '1');
    end;

    [Test]
    procedure ActionDeletesTwoByVariable()
    var
        P: TestPage "CFR Measured";
    begin
        Open(P, 40);
        P.RemoveTwo.Invoke();
        Shows(P.NoCtl.Value(), '3');
    end;
}
