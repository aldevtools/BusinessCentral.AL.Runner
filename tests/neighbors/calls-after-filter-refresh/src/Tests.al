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
    end;

    [Test]
    procedure DescendingView()
    var
        P: TestPage "CFR Descending";
    begin
        Seed(40);
        P.OpenEdit();
        P.BatchCtl.SetValue(1);
        P.Nothing.Invoke();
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
}
