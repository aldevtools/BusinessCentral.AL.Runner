// The two shapes of review round 7 that no cell covers: rows of the view above the first row the page holds, and a
// write of the test after the store. The list moves keep main's answer there.
page 50164 "HR Above"
{
    PageType = List;
    SourceTable = "HR Ranked Row";
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            field(BatchCtl; BatchFilter)
            {
                trigger OnValidate()
                begin
                    FilterRows();
                    CurrPage.Update(false);
                end;
            }
            repeater(Lines)
            {
                field(NoCtl; Rec."No.") { }
                field(NoteCtl; Rec.Note) { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Nothing)
            {
                trigger OnAction()
                begin
                end;
            }
            action(KeepOutside)
            {
                trigger OnAction()
                begin
                    Rec."No." := 'Z9';
                    Rec.Batch := 2;
                    CurrPage.SaveRecord();
                end;
            }
            action(KeepNote)
            {
                trigger OnAction()
                begin
                    Rec.Batch := 1;
                    Rec.Note := 'x';
                    CurrPage.SaveRecord();
                end;
            }
            action(KeepLast)
            {
                trigger OnAction()
                begin
                    Rec."No." := 'Z9';
                    Rec.Batch := 1;
                    Rec.Note := 'x';
                    CurrPage.SaveRecord();
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        FilterRows();
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Rec."No." := 'Y9';
    end;

    trigger OnAfterGetCurrRecord()
    begin
    end;

    local procedure FilterRows()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange(Batch, BatchFilter);
        Rec.FilterGroup(0);
    end;

    var
        BatchFilter: Integer;
}

codeunit 50165 "HR Above Tests"
{
    Subtype = Test;

    [Test]
    procedure FirstWith41RowsAbove()
    begin
        FirstFromTheStoredRow(122);
    end;

    [Test]
    procedure FirstWith100RowsAbove()
    begin
        FirstFromTheStoredRow(181);
    end;

    [Test]
    procedure PreviousFromTheTopHeldRowWith41RowsAbove()
    begin
        PreviousFromTheTopHeldRow(122, 'K042', 'K041');
    end;

    [Test]
    procedure PreviousFromTheTopHeldRowWith100RowsAbove()
    begin
        PreviousFromTheTopHeldRow(181, 'K101', 'K100');
    end;

    [Test]
    procedure FirstAfterAStoreThatKeepsTheKeyWith41RowsAbove()
    var
        P: TestPage "HR Above";
    begin
        Seed(122);
        P.OpenEdit();
        P.BatchCtl.SetValue(1);
        P.KeepNote.Invoke();
        P.First();
        Check(P.NoCtl.Value(), 'K001');
    end;

    [Test]
    procedure FirstAfterAStoreThatKeepsTheKeyAndAnInsert()
    var
        P: TestPage "HR Above";
    begin
        Seed(3);
        P.OpenEdit();
        P.BatchCtl.SetValue(1);
        P.KeepNote.Invoke();
        Insert('A0', 1);
        P.First();
        Check(P.NoCtl.Value(), 'K001');
    end;

    [Test]
    procedure FirstAfterAnInsertThatSortsFirst()
    var
        P: TestPage "HR Above";
    begin
        Store(P, 3);
        Insert('A0', 1);
        P.First();
        Check(P.NoCtl.Value(), 'K001');
    end;

    [Test]
    procedure PreviousAfterAnInsertInTheMiddle()
    var
        P: TestPage "HR Above";
    begin
        Store(P, 3);
        P.Previous();
        Insert('K002A', 1);
        P.Previous();
        Check(P.NoCtl.Value(), 'K002');
    end;

    [Test]
    procedure NextAfterAnInsertInTheMiddle()
    var
        P: TestPage "HR Above";
    begin
        Store(P, 3);
        P.First();
        Insert('K001A', 1);
        P.Next();
        Check(P.NoCtl.Value(), 'K002');
    end;

    [Test]
    procedure LastAfterAnInsertThatSortsLast()
    var
        P: TestPage "HR Above";
    begin
        Store(P, 3);
        Insert('ZZ', 1);
        P.Last();
        Check(P.NoCtl.Value(), 'Z9');
    end;

    [Test]
    procedure NextFromTheStoredRowAfterAnInsertThatSortsLast()
    var
        P: TestPage "HR Above";
    begin
        Store(P, 3);
        Insert('ZZ', 1);
        P.Next();
        Check(P.NoCtl.Value(), 'Y9');
    end;

    [Test]
    procedure FirstAfterARenameOfAHeldRow()
    var
        P: TestPage "HR Above";
        Row: Record "HR Ranked Row";
    begin
        Store(P, 3);
        Row.Get('K002');
        Row.Rename('A0');
        P.First();
        Check(P.NoCtl.Value(), 'K001');
    end;

    [Test]
    procedure FirstAfterADeleteOfARowOutsideTheView()
    var
        P: TestPage "HR Above";
        Row: Record "HR Ranked Row";
    begin
        Seed(3);
        Insert('B2', 2);
        P.OpenEdit();
        P.BatchCtl.SetValue(1);
        P.KeepLast.Invoke();
        Row.Get('B2');
        Row.Delete();
        P.First();
        Check(P.NoCtl.Value(), 'K001');
    end;

    [Test]
    procedure FirstAfterAModifyThatBringsARowIntoTheView()
    var
        P: TestPage "HR Above";
        Row: Record "HR Ranked Row";
    begin
        Seed(3);
        Insert('A0', 2);
        P.OpenEdit();
        P.BatchCtl.SetValue(1);
        P.KeepLast.Invoke();
        Row.Get('A0');
        Row.Batch := 1;
        Row.Modify();
        P.First();
        Check(P.NoCtl.Value(), 'K001');
    end;

    [Test]
    procedure FirstAfterADeleteAllOfTheStoredRow()
    var
        P: TestPage "HR Above";
        Row: Record "HR Ranked Row";
    begin
        Store(P, 3);
        Row.SetRange("No.", 'Z9');
        Row.DeleteAll();
        P.First();
        Check(P.NoCtl.Value(), 'K001');
    end;

    [Test]
    procedure FirstAfterADeleteAllTrueOfTheStoredRow()
    var
        P: TestPage "HR Above";
        Row: Record "HR Ranked Row";
    begin
        Store(P, 3);
        Row.SetRange("No.", 'Z9');
        Row.DeleteAll(true);
        P.First();
        Check(P.NoCtl.Value(), 'K001');
    end;

    [Test]
    procedure FirstAfterADeleteAllThatAlsoRemovesARowOutsideTheView()
    var
        P: TestPage "HR Above";
        Row: Record "HR Ranked Row";
    begin
        Seed(3);
        Insert('Z8', 2);
        P.OpenEdit();
        P.BatchCtl.SetValue(1);
        P.KeepLast.Invoke();
        Row.SetRange("No.", 'Z8', 'Z9');
        Row.DeleteAll();
        P.First();
        Check(P.NoCtl.Value(), 'K001');
    end;

    [Test]
    procedure FirstAfterADeleteAllThatRemovesNoRow()
    var
        P: TestPage "HR Above";
        Row: Record "HR Ranked Row";
    begin
        Store(P, 3);
        Row.SetRange("No.", 'NONE');
        Row.DeleteAll();
        P.First();
        Check(P.NoCtl.Value(), 'K001');
    end;

    [Test]
    procedure FirstAfterAModifyAllThatMatchesNoRow()
    var
        P: TestPage "HR Above";
        Row: Record "HR Ranked Row";
    begin
        Store(P, 3);
        Row.SetRange("No.", 'NONE');
        Row.ModifyAll(Note, 'm');
        P.First();
        Check(P.NoCtl.Value(), 'K001');
    end;

    [Test]
    procedure FirstAfterACommit()
    var
        P: TestPage "HR Above";
    begin
        Store(P, 3);
        Commit();
        P.First();
        Check(P.NoCtl.Value(), 'K001');
    end;

    [Test]
    procedure LastAfterACommit()
    var
        P: TestPage "HR Above";
    begin
        Store(P, 3);
        Commit();
        P.Last();
        Check(P.NoCtl.Value(), 'Z9');
    end;

    [Test]
    procedure NextAfterACommit()
    var
        P: TestPage "HR Above";
    begin
        Store(P, 3);
        Commit();
        P.Next();
        Check(P.NoCtl.Value(), 'Y9');
    end;

    [Test]
    procedure PreviousAfterACommit()
    var
        P: TestPage "HR Above";
    begin
        Store(P, 3);
        Commit();
        P.Previous();
        Check(P.NoCtl.Value(), 'K003');
    end;

    [Test]
    procedure FirstAfterACommitAndAStoreThatKeepsTheKey()
    var
        P: TestPage "HR Above";
    begin
        Seed(3);
        P.OpenEdit();
        P.BatchCtl.SetValue(1);
        P.KeepNote.Invoke();
        Commit();
        P.First();
        Check(P.NoCtl.Value(), 'K001');
    end;

    [Test]
    procedure FirstAfterAModifyAndACommit()
    var
        P: TestPage "HR Above";
        Row: Record "HR Ranked Row";
    begin
        Store(P, 3);
        Row.Get('K002');
        Row.Note := 'm';
        Row.Modify();
        Commit();
        P.First();
        Check(P.NoCtl.Value(), 'K001');
    end;

    [Test]
    procedure FirstAfterACommitAndAnInsertThatSortsFirst()
    var
        P: TestPage "HR Above";
    begin
        Store(P, 3);
        Commit();
        Insert('A0', 1);
        Commit();
        P.First();
        Check(P.NoCtl.Value(), 'K001');
    end;

    [Test]
    procedure FirstAfterARollbackOfTheStore()
    var
        P: TestPage "HR Above";
    begin
        Store(P, 3);
        asserterror Error('');
        P.First();
        Check(P.NoCtl.Value(), 'K001');
    end;

    // The first row held is deleted, so `Previous` from the place below arrives at the first place with rows above and no
    // row there: `land` refuses it, not `list_serves`, which only reads a move that starts at the first place.
    [Test]
    procedure PreviousOntoADeletedFirstHeldRowWith41RowsAbove()
    var
        P: TestPage "HR Above";
        Row: Record "HR Ranked Row";
        Steps: Integer;
    begin
        Store(P, 122);
        // The page holds K082 to K122 and the stored row, so K082 is the first row held.
        while (P.NoCtl.Value() <> 'K083') and (Steps < 122) do begin
            P.Previous();
            Steps += 1;
        end;
        Check(P.NoCtl.Value(), 'K083');
        Row.Get('K082');
        Row.Delete();
        P.Previous();
        Check(P.NoCtl.Value(), 'K081');
    end;

    [Test]
    procedure FirstAfterARolledBackModifyAndAStoreThatKeepsTheKey()
    var
        P: TestPage "HR Above";
        Row: Record "HR Ranked Row";
    begin
        Seed(3);
        P.OpenEdit();
        P.BatchCtl.SetValue(1);
        P.KeepNote.Invoke();
        Commit();
        Row.Get('K002');
        Row.Note := 'm';
        Row.Modify();
        asserterror Error('');
        P.First();
        Check(P.NoCtl.Value(), 'K001');
        P.Next();
        Check(P.NoCtl.Value() + P.NoteCtl.Value(), 'K002');
    end;

    [Test]
    procedure TheSameActionAgainThenFirst()
    var
        P: TestPage "HR Above";
    begin
        Store(P, 3);
        P.KeepLast.Invoke();
        P.First();
        Check(P.NoCtl.Value(), 'K001');
    end;

    [Test]
    procedure AnotherActionOnTheStoredRowThenFirst()
    var
        P: TestPage "HR Above";
    begin
        Store(P, 3);
        P.KeepNote.Invoke();
        P.First();
        Check(P.NoCtl.Value(), 'K001');
    end;

    [Test]
    procedure AnActionThatDoesNothingThenFirst()
    var
        P: TestPage "HR Above";
    begin
        Store(P, 3);
        P.Nothing.Invoke();
        P.First();
        Check(P.NoCtl.Value(), 'K001');
    end;

    [Test]
    procedure SetValueAfterAHeldRowLeft()
    var
        P: TestPage "HR Above";
    begin
        KeepNoteStore(P);
        MoveOut('K002');
        P.NoteCtl.SetValue('t');
        Check(P.NoteCtl.Value(), 't');
    end;

    [Test]
    procedure MoveOntoTheLeftRowAfterAStoreThatKeepsTheKey()
    var
        P: TestPage "HR Above";
    begin
        KeepNoteStore(P);
        MoveOut('K002');
        P.First();
        P.Next();
        Check(P.NoCtl.Value(), 'K003');
    end;

    [Test]
    procedure FirstDropsEveryRowAndTheLineShows()
    var
        P: TestPage "HR Ranked";
        Row: Record "HR Ranked Row";
    begin
        Seed(3);
        P.OpenEdit();
        P.BatchCtl.SetValue(1);
        P.KeepOut.Invoke();
        Row.SetFilter("No.", 'K*');
        Row.ModifyAll(Batch, 2);
        Check(Format(P.First()), 'No');
    end;

    // The stored row stays in the view, so First does not drop every row: no cell. Refused where Next does not go back.
    [Test]
    procedure FirstKeepsOnlyTheStoredRow()
    var
        P: TestPage "HR Ranked";
        Row: Record "HR Ranked Row";
    begin
        Seed(3);
        P.OpenEdit();
        P.BatchCtl.SetValue(1);
        P.KeepLast.Invoke();
        Row.SetFilter("No.", 'K*');
        Row.ModifyAll(Batch, 2);
        P.First();
    end;

    // One row: the series where Next does not go back has no cell, so it refuses; the other one shows the line twice.
    [Test]
    procedure FirstDropsTheOnlyRowAndTheLineShows()
    var
        P: TestPage "HR Ranked";
        Row: Record "HR Ranked Row";
    begin
        Seed(1);
        P.OpenEdit();
        P.BatchCtl.SetValue(1);
        P.KeepOut.Invoke();
        Row.SetFilter("No.", 'K*');
        Row.ModifyAll(Batch, 2);
        P.First();
    end;

    // The next three: the series where Next does not go back has no cell, so it refuses; the other one shows the line.
    [Test]
    procedure FirstDropsEveryRowBesideAnInsertedRow()
    var
        P: TestPage "HR Ranked";
        Row: Record "HR Ranked Row";
    begin
        Seed(3);
        P.OpenEdit();
        P.BatchCtl.SetValue(1);
        P.KeepOut.Invoke();
        Insert('A0', 1);
        Row.SetFilter("No.", 'K*');
        Row.ModifyAll(Batch, 2);
        Check(Format(P.First()), 'No');
    end;

    [Test]
    procedure FirstDropsEveryRowFromARow()
    var
        P: TestPage "HR Ranked";
        Row: Record "HR Ranked Row";
    begin
        Seed(3);
        P.OpenEdit();
        P.BatchCtl.SetValue(1);
        P.KeepOut.Invoke();
        P.Previous();
        Row.SetFilter("No.", 'K*');
        Row.ModifyAll(Batch, 2);
        Check(Format(P.First()), 'No');
    end;

    [Test]
    procedure FirstDropsEveryRowAndOneWasDeleted()
    var
        P: TestPage "HR Ranked";
        Row: Record "HR Ranked Row";
    begin
        Seed(3);
        P.OpenEdit();
        P.BatchCtl.SetValue(1);
        P.KeepOut.Invoke();
        Row.Get('K002');
        Row.Delete();
        Row.SetFilter("No.", 'K*');
        Row.ModifyAll(Batch, 2);
        Check(Format(P.First()), 'No');
    end;

    // Next onto a held row that is gone: refused where Next does not go back.
    [Test]
    procedure NextOntoADeletedHeldRow()
    var
        P: TestPage "HR Above";
        Row: Record "HR Ranked Row";
    begin
        Store(P, 3);
        Row.Get('K002');
        Row.Delete();
        P.First();
        P.Next();
    end;

    [Test]
    procedure NewStoresOutsideTheViewAtAPlaceNotHeld()
    var
        P: TestPage "HR Above";
    begin
        Seed(45);
        P.OpenEdit();
        P.BatchCtl.SetValue(1);
        P.New();
        P.KeepOutside.Invoke();
        P.First();
    end;

    local procedure KeepNoteStore(var P: TestPage "HR Above")
    begin
        Seed(3);
        P.OpenEdit();
        P.BatchCtl.SetValue(1);
        P.KeepNote.Invoke();
    end;

    local procedure MoveOut(No: Code[20])
    var
        Row: Record "HR Ranked Row";
    begin
        Row.Get(No);
        Row.Batch := 2;
        Row.Modify();
    end;

    local procedure FirstFromTheStoredRow(Count: Integer)
    var
        P: TestPage "HR Above";
    begin
        Store(P, Count);
        P.First();
        Check(P.NoCtl.Value(), 'K001');
    end;

    local procedure PreviousFromTheTopHeldRow(Count: Integer; Top: Text; Above: Text)
    var
        P: TestPage "HR Above";
        Steps: Integer;
    begin
        Store(P, Count);
        while (P.NoCtl.Value() <> Top) and (Steps < Count) do begin
            P.Previous();
            Steps += 1;
        end;
        P.Previous();
        Check(P.NoCtl.Value(), Above);
    end;

    local procedure Store(var P: TestPage "HR Above"; Count: Integer)
    begin
        Seed(Count);
        P.OpenEdit();
        P.BatchCtl.SetValue(1);
        P.KeepLast.Invoke();
    end;

    local procedure Seed(Count: Integer)
    var
        I: Integer;
    begin
        ClearRows();
        for I := 1 to Count do
            Insert('K' + Format(1000 + I).Replace(',', '').Substring(2), 1);
    end;

    local procedure ClearRows()
    var
        Row: Record "HR Ranked Row";
    begin
        Row.DeleteAll();
    end;

    local procedure Insert(No: Code[20]; Batch: Integer)
    var
        Row: Record "HR Ranked Row";
    begin
        Row."No." := No;
        Row.Batch := Batch;
        Row.Insert();
    end;

    local procedure Check(Got: Text; Expected: Text)
    begin
        if Got <> Expected then
            Error('got %1, expected %2', Got, Expected);
    end;
}
