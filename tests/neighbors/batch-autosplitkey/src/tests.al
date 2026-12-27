codeunit 50110 "ANS Tests"
{
    Subtype = Test;

    var
        Hook: Codeunit "ANS Hook";

    local procedure Seed(Rows: Text)
    var
        Row: Record "ANS Row";
        Head: Record "ANS Head";
    begin
        Hook.Set('');
        Row.DeleteAll();
        Row.Change(Rows);
        Head.DeleteAll();
        Head.Id := 1;
        Head.Insert();
        Commit();
    end;

    local procedure Stored(Expected: Text)
    var
        Row: Record "ANS Row";
        Found: Text;
    begin
        if Row.FindSet() then
            repeat
                if Row."Head Code" <> '' then
                    Found += Row."Head Code" + '/';
                Found += Format(Row."Line No.", 0, 9) + Row.Name + ' ';
            until Row.Next() = 0;
        if Found.TrimEnd() <> Expected then
            Error('Stored: %1, expected: %2', Found, Expected);
    end;

    /// <summary>The page shows the lines 10 and `Last` of head H1. A typed line has no head: its key comes before both.</summary>
    local procedure SeedOfHead(Last: Integer)
    var
        Row: Record "ANS Row";
    begin
        Seed('');
        Row.PutOfHead(Last);
        Commit();
    end;

    local procedure NoRoom()
    begin
        if GetLastErrorText() <> 'The line cannot be split.' then
            Error('Another error: %1', GetLastErrorText());
    end;

    // These run first: main flags every test after its first refused one, which would differ from the head by the flag only.

    /// <summary>A line started right after Last() is the pinned one: no assumption.</summary>
    [Test]
    procedure List_LastThenNew()
    var
        P: TestPage "ANS List";
    begin
        Seed('+10000 +20000 +30000');
        P.OpenEdit();
        P.Last();
        P.New();
        P.Name.SetValue('n');
        P.Close();
        Stored('10000i 20000i 30000i 40000n');
    end;

    [Test]
    procedure List_GoToKeyThenNew()
    var
        P: TestPage "ANS List";
    begin
        Seed('+10000 +20000 +30000');
        P.OpenEdit();
        P.GoToKey('', 20000);
        P.New();
        P.Name.SetValue('n');
        P.Close();
        Stored('10000i 20000i 25000n 30000i');
    end;

    [Test]
    procedure TwoKeys_ThreeLinesAtTheEnd()
    var
        P: TestPage "ANS List";
    begin
        SeedOfHead(20);
        P.OpenEdit();
        P.Last();
        P.New();
        P.Name.SetValue('a');
        P.New();
        P.Name.SetValue('b');
        P.New();
        P.Name.SetValue('c');
        P.Close();
        Stored('10020a 20020b 30020c H1/10i H1/20i');
    end;

    [Test]
    procedure List_UpdateThenNew()
    var
        P: TestPage "ANS List";
    begin
        Seed('+10000 +20000');
        P.OpenEdit();
        P.First();
        P.New();
        P.Name.SetValue('a');
        P.Shown.SetValue('X');
        P.Refresh.Invoke();
        P.New();
        P.Name.SetValue('b');
        P.Close();
        Stored('10000i 15000a 17500b 20000i');
    end;

    [Test]
    procedure DelayedList_UpdateThenNew()
    var
        P: TestPage "ANS Delayed List";
    begin
        Seed('+10000 +20000');
        P.OpenEdit();
        P.First();
        P.New();
        P.Name.SetValue('a');
        P.Refresh.Invoke();
        P.New();
        P.Name.SetValue('b');
        P.Close();
        Stored('10000i 15000a 17500b 20000i');
    end;

    /// <summary>An action that calls no Update lists the rows again too.</summary>
    [Test]
    procedure List_ActionWithoutUpdateThenNew()
    var
        P: TestPage "ANS List";
    begin
        Seed('+10000 +20000');
        P.OpenEdit();
        P.First();
        P.New();
        P.Name.SetValue('a');
        P.Shown.SetValue('X');
        P.Nothing.Invoke();
        P.New();
        P.Name.SetValue('b');
        P.Close();
        Stored('10000i 15000a 17500b 20000i');
    end;

    /// <summary>The rollback removes the saved line, and its number still counts for the line below it.</summary>
    [Test]
    procedure List_RollbackThenValue_AfterLast()
    var
        P: TestPage "ANS List";
    begin
        Seed('+10000');
        P.OpenEdit();
        P.Last();
        P.New();
        P.Name.SetValue('a');
        asserterror begin
            P.New();
            Error('back');
        end;
        P.Name.SetValue('b');
        P.Close();
        Stored('10000i 30000b');
    end;

    [Test]
    procedure List_RollbackThenValue_EmptyList()
    var
        P: TestPage "ANS List";
    begin
        Seed('');
        P.OpenEdit();
        P.New();
        P.Name.SetValue('a');
        asserterror begin
            P.New();
            Error('back');
        end;
        P.Name.SetValue('b');
        P.Close();
        Stored('30000b');
    end;

    [Test]
    procedure List_EmptyListTypedWithoutNew()
    var
        P: TestPage "ANS List";
    begin
        Seed('');
        P.OpenEdit();
        P.Name.SetValue('n');
        P.Close();
        Stored('10000n');
    end;

    [Test]
    procedure List_EmptyListNew()
    var
        P: TestPage "ANS List";
    begin
        Seed('');
        P.OpenEdit();
        P.New();
        P.Name.SetValue('n');
        P.Close();
        Stored('20000n');
    end;

    [Test]
    procedure List_BlankLineAfterLast_LastDeleted()
    var
        P: TestPage "ANS List";
        Row: Record "ANS Row";
    begin
        Seed('+10000 +14000 +30000');
        P.OpenEdit();
        P.Last();
        P.Next();
        Row.Change('-30000');
        P.Name.SetValue('n');
        P.Close();
        Stored('10000i 14000i 24000n');
    end;

    [Test]
    procedure List_NewNew_BetweenRows()
    var
        P: TestPage "ANS List";
    begin
        Seed('+10000 +14000 +30000');
        P.OpenEdit();
        P.First();
        P.Next();
        P.New();
        P.New();
        P.Name.SetValue('n');
        P.Close();
        Stored('10000i 14000i 24666n 30000i');
    end;

    [Test]
    procedure List_NewNew_AfterLast()
    var
        P: TestPage "ANS List";
    begin
        Seed('+10000 +14000 +30000');
        P.OpenEdit();
        P.Last();
        P.New();
        P.New();
        P.Name.SetValue('n');
        P.Close();
        Stored('10000i 14000i 30000i 50000n');
    end;

    [Test]
    procedure List_NumberTakenByAHiddenRow()
    var
        P: TestPage "ANS List";
        Row: Record "ANS Row";
    begin
        Seed('+10000 +30000');
        Row.Put(20000, 'h', '');
        P.OpenEdit();
        P.Filter.SetFilter(Shown, 'X');
        P.First();
        P.New();
        P.Name.SetValue('n');
        P.Close();
        Stored('10000i 20000h 25000n 30000i');
    end;

    [Test]
    procedure List_ActionStoresRows_New()
    var
        P: TestPage "ANS List";
    begin
        Seed('');
        P.OpenEdit();
        P.Load.Invoke();
        P.New();
        P.Name.SetValue('n');
        P.Close();
        Stored('10000i 20000i 40000n');
    end;

    [Test]
    procedure List_ActionStoresRowsFindSet_New()
    var
        P: TestPage "ANS List";
    begin
        Seed('');
        P.OpenEdit();
        P.LoadFindSet.Invoke();
        P.New();
        P.Name.SetValue('n');
        P.Close();
        Stored('10000i 15000n 20000i');
    end;

    [Test]
    procedure List_ActionStoresRowsFindLast_New()
    var
        P: TestPage "ANS List";
    begin
        Seed('');
        P.OpenEdit();
        P.LoadFindLast.Invoke();
        P.New();
        P.Name.SetValue('n');
        P.Close();
        Stored('10000i 20000i 30000n');
    end;

    [Test]
    procedure List_RowAboveDeletedWhileBlank()
    var
        P: TestPage "ANS List";
        Row: Record "ANS Row";
    begin
        Seed('+10000 +14000 +30000');
        P.OpenEdit();
        P.First();
        P.Next();
        P.New();
        Row.Change('-14000');
        P.Name.SetValue('n');
        P.Close();
        Stored('10000i 20000n 30000i');
    end;

    [Test]
    procedure List_RowStoredBetweenWhileBlank()
    var
        P: TestPage "ANS List";
        Row: Record "ANS Row";
    begin
        Seed('+10000 +14000 +30000');
        P.OpenEdit();
        P.First();
        P.Next();
        P.New();
        Row.Change('+16000');
        P.Name.SetValue('n');
        P.Close();
        Stored('10000i 14000i 16000i 22000n 30000i');
    end;

    [Test]
    procedure List_RowStoredBehindLastWhileBlank()
    var
        P: TestPage "ANS List";
        Row: Record "ANS Row";
    begin
        Seed('+10000 +14000 +30000');
        P.OpenEdit();
        P.Last();
        P.New();
        Row.Change('+35000');
        P.Name.SetValue('n');
        P.Close();
        Stored('10000i 14000i 30000i 35000i 40000n');
    end;

    [Test]
    procedure List_OnlyRowDeletedByOnValidate()
    var
        P: TestPage "ANS List";
    begin
        Seed('+10000');
        P.OpenEdit();
        P.First();
        P.New();
        Hook.Set('-10000');
        P.Name.SetValue('n');
        P.Close();
        Stored('10000n');
    end;

    [Test]
    procedure List_RowBelowDeletedAfterTyping()
    var
        P: TestPage "ANS List";
        Row: Record "ANS Row";
    begin
        Seed('+10000 +14000 +30000');
        P.OpenEdit();
        P.First();
        P.Next();
        P.New();
        P.Name.SetValue('n');
        Row.Change('-30000');
        P.Close();
        Stored('10000i 14000i 22000n');
    end;

    [Test]
    procedure List_NoRoomBetweenRows()
    var
        P: TestPage "ANS List";
    begin
        Seed('+10000 +10001');
        P.OpenEdit();
        P.First();
        asserterror begin
            P.New();
            P.Name.SetValue('n');
            P.Close();
        end;
        NoRoom();
    end;

    /// <summary>Numbers 1 apart, one blank line: New() itself raises, as pinned.</summary>
    [Test]
    procedure List_NoRoom_OnlyNew()
    var
        P: TestPage "ANS List";
    begin
        Seed('+10000 +10001');
        P.OpenEdit();
        P.First();
        asserterror P.New();
        NoRoom();
    end;

    [Test]
    procedure List_NoRoom_NewRaises()
    var
        P: TestPage "ANS List";
    begin
        Seed('+10000 +10001');
        P.OpenEdit();
        P.First();
        asserterror P.New();
        NoRoom();
        P."Line No.".AssertEquals(10001);
        P.Close();
        Stored('10000i 10001i');
    end;

    [Test]
    procedure List_NoRoom_ValueAfterNew()
    var
        P: TestPage "ANS List";
    begin
        Seed('+10000 +10001 +10002');
        P.OpenEdit();
        P.First();
        asserterror P.New();
        NoRoom();
        P.Name.SetValue('n');
        P.Close();
        Stored('10000i 10001n 10002i');
    end;

    [Test]
    procedure List_RoomForOne_NewNew()
    var
        P: TestPage "ANS List";
    begin
        Seed('+10000 +10002');
        P.OpenEdit();
        P.First();
        P.New();
        asserterror P.New();
        NoRoom();
        P."Line No.".AssertEquals(10002);
        P.Next();
        P."Line No.".AssertEquals(0);
        P.Close();
        Stored('10000i 10002i');
    end;

    [Test]
    procedure Worksheet_OnAfterGetRecord_NoRoom()
    var
        P: TestPage "ANS Worksheet With Trigger";
    begin
        Seed('+10000 +10001');
        P.OpenEdit();
        P.First();
        P.New();
        asserterror begin
            P.Name.SetValue('n');
            P.Close();
        end;
        NoRoom();
    end;

    [Test]
    procedure List_NewWithoutOtherChanges()
    var
        P: TestPage "ANS List";
    begin
        Seed('+10000 +14000 +30000');
        P.OpenEdit();
        P.First();
        P.Next();
        P.New();
        P.Name.SetValue('n');
        P.Close();
        Stored('10000i 14000i 22000n 30000i');
    end;

    [Test]
    procedure Worksheet_ActionStoresRows_New()
    var
        P: TestPage "ANS Worksheet";
    begin
        Seed('');
        P.OpenEdit();
        P.Load.Invoke();
        P.New();
        P.Name.SetValue('n');
        P.Close();
        Stored('10000i 20000i 40000n');
    end;

    [Test]
    procedure Worksheet_ActionStoresRowsFindSet_New()
    var
        P: TestPage "ANS Worksheet";
    begin
        Seed('');
        P.OpenEdit();
        P.LoadFindSet.Invoke();
        P.New();
        P.Name.SetValue('n');
        P.Close();
        Stored('10000i 15000n 20000i');
    end;

    [Test]
    procedure TwoKeys_ThreeLinesBetweenRows()
    var
        P: TestPage "ANS List";
    begin
        SeedOfHead(20);
        P.OpenEdit();
        P.First();
        P.New();
        P.Name.SetValue('a');
        P.New();
        P.Name.SetValue('b');
        P.New();
        P.Name.SetValue('c');
        P.Close();
        Stored('15a 17b 18c H1/10i H1/20i');
    end;

    [Test]
    procedure DelayedTwoKeys_ThreeLinesBetweenRows()
    var
        P: TestPage "ANS Delayed List";
    begin
        SeedOfHead(20);
        P.OpenEdit();
        P.First();
        P.New();
        P.Name.SetValue('a');
        P.New();
        P.Name.SetValue('b');
        P.New();
        P.Name.SetValue('c');
        P.Close();
        Stored('15a 17b 18c H1/10i H1/20i');
    end;

    [Test]
    procedure TwoKeys_LineAfterATypedKey()
    var
        P: TestPage "ANS List";
    begin
        SeedOfHead(20);
        P.OpenEdit();
        P.First();
        P.New();
        P."Line No.".SetValue(5);
        P.Name.SetValue('a');
        P.New();
        P.Name.SetValue('b');
        P.Close();
        Stored('5a 12b H1/10i H1/20i');
    end;

    [Test]
    procedure List_NoRoomAfterASavedLine()
    var
        P: TestPage "ANS List";
    begin
        Seed('+10000 +10002');
        P.OpenEdit();
        P.First();
        P.New();
        P.Name.SetValue('a');
        P.Shown.SetValue('X');
        Commit();
        asserterror P.New();
        NoRoom();
        P."Line No.".AssertEquals(10002);
        P.Close();
        Stored('10000i 10001a 10002i');
    end;

    [Test]
    procedure TwoKeys_NoRoomAfterASavedLine()
    var
        P: TestPage "ANS List";
    begin
        SeedOfHead(12);
        P.OpenEdit();
        P.First();
        P.New();
        P.Name.SetValue('a');
        P.Shown.SetValue('X');
        Commit();
        asserterror P.New();
        NoRoom();
        P."Line No.".AssertEquals(12);
        P.Close();
        Stored('11a H1/10i H1/12i');
    end;

    /// <summary>An action lists the rows again: the saved line stands before line 10 of head H1.</summary>
    [Test]
    procedure TwoKeys_UpdateThenNew()
    var
        P: TestPage "ANS List";
    begin
        SeedOfHead(20);
        P.OpenEdit();
        P.First();
        P.New();
        P.Name.SetValue('a');
        P.Shown.SetValue('X');
        P.Refresh.Invoke();
        asserterror P.New();
        NoRoom();
    end;

    [Test]
    procedure DelayedTwoKeys_UpdateThenNew()
    var
        P: TestPage "ANS Delayed List";
    begin
        SeedOfHead(20);
        P.OpenEdit();
        P.First();
        P.New();
        P.Name.SetValue('a');
        P.Refresh.Invoke();
        asserterror P.New();
        NoRoom();
    end;

    [Test]
    procedure TwoKeys_ActionWithoutUpdateThenNew()
    var
        P: TestPage "ANS List";
    begin
        SeedOfHead(20);
        P.OpenEdit();
        P.First();
        P.New();
        P.Name.SetValue('a');
        P.Shown.SetValue('X');
        P.Nothing.Invoke();
        asserterror P.New();
        NoRoom();
    end;

    [Test]
    procedure DelayedTwoKeys_ActionWithoutUpdateThenNew()
    var
        P: TestPage "ANS Delayed List";
    begin
        SeedOfHead(20);
        P.OpenEdit();
        P.First();
        P.New();
        P.Name.SetValue('a');
        P.Nothing.Invoke();
        asserterror P.New();
        NoRoom();
    end;

    /// <summary>Issue 11948, second case: the typed line is not stored yet, so DeleteAll deletes nothing.</summary>
    [Test]
    procedure DelayedTwoKeys_CodeDeletesTheTypedLineThenNew()
    var
        Row: Record "ANS Row";
        P: TestPage "ANS Delayed List";
    begin
        SeedOfHead(20);
        P.OpenEdit();
        P.First();
        P.New();
        P.Name.SetValue('a');
        Row.SetRange(Name, 'a');
        Row.DeleteAll();
        Commit();
        P.New();
        P.Name.SetValue('b');
        P.Close();
        Stored('15a 10020b H1/10i H1/20i');
    end;

    [Test]
    procedure TwoKeys_RollbackThenValue_BetweenRows()
    var
        P: TestPage "ANS List";
    begin
        SeedOfHead(20);
        P.OpenEdit();
        P.First();
        P.New();
        P.Name.SetValue('a');
        asserterror begin
            P.New();
            Error('back');
        end;
        P.Name.SetValue('b');
        P.Close();
        Stored('17b H1/10i H1/20i');
    end;

    /// <summary>What New() reads is not measured on a page whose triggers see it: refused on main and on the head.</summary>
    [Test]
    procedure Worksheet_OnAfterGetRecord_ActionStoresRows_New()
    var
        P: TestPage "ANS Worksheet With Trigger";
    begin
        Seed('');
        P.OpenEdit();
        P.Load.Invoke();
        P.New();
        P.Name.SetValue('n');
        P.Close();
        Stored('10000i 20000i 40000n');
    end;

    [Test]
    procedure Part_NewNew_BetweenRows()
    var
        P: TestPage "ANS Card";
    begin
        Seed('+10000 +14000 +30000');
        P.OpenEdit();
        P.Lines.First();
        P.Lines.Next();
        P.Lines.New();
        P.Lines.New();
        P.Lines.Name.SetValue('n');
        P.Close();
        Stored('10000i 14000i 24666n 30000i');
    end;

    [Test]
    procedure Part_NoRoom_ValueAfterNew()
    var
        P: TestPage "ANS Card";
    begin
        Seed('+10000 +10001');
        P.OpenEdit();
        P.Lines.First();
        asserterror P.Lines.New();
        NoRoom();
        P.Lines."Line No.".AssertEquals(10001);
        P.Lines.Name.SetValue('n');
        P.Close();
        Stored('10000i 10001n');
    end;

    [Test]
    procedure Part_ActionStoresRows_New()
    var
        P: TestPage "ANS Card";
    begin
        Seed('');
        P.OpenEdit();
        P.Lines.Load.Invoke();
        P.Lines.New();
        P.Lines.Name.SetValue('n');
        P.Close();
        Stored('10000i 20000i 40000n');
    end;

    [Test]
    procedure Part_RowAboveDeletedWhileBlank()
    var
        P: TestPage "ANS Card";
        Row: Record "ANS Row";
    begin
        Seed('+10000 +14000 +30000');
        P.OpenEdit();
        P.Lines.First();
        P.Lines.Next();
        P.Lines.New();
        Row.Change('-14000');
        P.Lines.Name.SetValue('n');
        P.Close();
        Stored('10000i 20000n 30000i');
    end;

    [Test]
    procedure Part_OnlyRowDeletedByOnValidate()
    var
        P: TestPage "ANS Card";
    begin
        Seed('+10000');
        P.OpenEdit();
        P.Lines.First();
        P.Lines.New();
        Hook.Set('-10000');
        P.Lines.Name.SetValue('n');
        P.Close();
        Stored('10000n');
    end;

    /// <summary>A Decimal key counts the blank lines as an Integer key does.</summary>
    [Test]
    procedure Decimal_NewNew_AfterLast()
    var
        P: TestPage "ANS Decimal List";
        Row: Record "ANS Decimal";
    begin
        Row.DeleteAll();
        Row."Line No." := 10000;
        Row.Insert();
        Row."Line No." := 20000;
        Row.Insert();
        Commit();
        P.OpenEdit();
        P.Last();
        P.New();
        P.New();
        P.Name.SetValue('n');
        P.Close();
        Row.FindLast();
        if Row."Line No." <> 40000 then
            Error('Last line: %1', Row."Line No.");
    end;

    /// <summary>Previous() from an untouched blank line keeps it: two blank lines share the gap.</summary>
    [Test]
    procedure List_PreviousThenNew()
    var
        P: TestPage "ANS List";
    begin
        Seed('+10000 +14000 +30000');
        P.OpenEdit();
        P.First();
        P.Next();
        P.New();
        P.Previous();
        P.New();
        P.Name.SetValue('n');
        P.Close();
        Stored('10000i 14000i 19333n 30000i');
    end;

    [Test]
    procedure List_PreviousThenNext()
    var
        P: TestPage "ANS List";
    begin
        Seed('+10000 +14000 +30000');
        P.OpenEdit();
        P.First();
        P.Next();
        P.New();
        P.Previous();
        P.Next();
        P.Name.SetValue('n');
        P.Close();
        Stored('10000i 14000i 22000n 30000i');
    end;

    [Test]
    procedure List_NewNewThenPrevious()
    var
        P: TestPage "ANS List";
    begin
        Seed('+10000 +14000 +30000');
        P.OpenEdit();
        P.First();
        P.Next();
        P.New();
        P.New();
        P.Previous();
        P.Name.SetValue('n');
        P.Close();
        Stored('10000i 14000i 19333n 30000i');
    end;

    /// <summary>A taken number below the last listed row goes 10000 below the last stored row.</summary>
    [Test]
    procedure List_TakenNumberAtTheEnd()
    var
        P: TestPage "ANS List";
        Row: Record "ANS Row";
    begin
        Seed('+10000 +20000');
        Row.Put(30000, 'h', '');
        Row.Put(90000, 'h', '');
        P.OpenEdit();
        P.Filter.SetFilter(Shown, 'X');
        P.Last();
        P.New();
        P.Name.SetValue('n');
        P.Close();
        Stored('10000i 20000i 30000h 90000h 100000n');
    end;

    [Test]
    procedure List_TakenNumberWithoutRoom()
    var
        P: TestPage "ANS List";
        Row: Record "ANS Row";
    begin
        Seed('+10 +12');
        Row.Put(11, 'h', '');
        Row.Put(50000, 'h', '');
        P.OpenEdit();
        P.Filter.SetFilter(Shown, 'X');
        P.First();
        P.New();
        P.Name.SetValue('n');
        P.Close();
        Stored('10i 11h 12i 50000h 60000n');
    end;

    /// <summary>Numbers 2 apart hold one line, not two.</summary>
    [Test]
    procedure List_NoRoom_OnlyNewNew()
    var
        P: TestPage "ANS List";
    begin
        Seed('+10000 +10002');
        P.OpenEdit();
        P.First();
        P.New();
        asserterror P.New();
        NoRoom();
    end;

    /// <summary>The rows above and below belong to two heads.</summary>
    [Test]
    procedure List_NoRoom_OtherHead()
    var
        P: TestPage "ANS List";
        Row: Record "ANS Row";
    begin
        Seed('');
        Row.PutOfHead(20);
        Row.Get('H1', 20);
        Row.Delete();
        Row."Head Code" := 'H2';
        Row."Line No." := 11;
        Row.Insert();
        P.OpenEdit();
        P.First();
        asserterror P.New();
        NoRoom();
    end;

    [Test]
    procedure Big_NoRoom_OnlyNew()
    var
        P: TestPage "ANS Big List";
        Row: Record "ANS Big";
    begin
        Row.DeleteAll();
        Row."Line No." := 10;
        Row.Insert();
        Row."Line No." := 11;
        Row.Insert();
        Commit();
        P.OpenEdit();
        P.First();
        asserterror P.New();
        NoRoom();
    end;
    // A page variable opened a second time lists its rows anew.
    [Test]
    procedure List_ReopenedPage_New()
    var
        P: TestPage "ANS List";
    begin
        Seed('+10000 +20000');
        P.OpenEdit();
        P.First();
        P.New();
        P.Name.SetValue('n');
        P.Close();
        P.OpenEdit();
        P.First();
        P.New();
        P.Name.SetValue('m');
        P.Close();
        Stored('10000i 12500m 15000n 20000i');
    end;
}
