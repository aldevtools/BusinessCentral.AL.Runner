codeunit 62640 "NB HM Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB HM Log";
        Data: Codeunit "NB HM Data";

    local procedure Expect(Observed: Text; Expected: Text)
    begin
        if Observed <> Expected then
            Error('observed %1, expected %2', Observed, Expected);
    end;

    // Served: the cells of corpus pull request 2005 (FirstStayParts.al), copied with the values BC gave there.

    [Test]
    procedure List_GoToKeyThenFirst()
    var
        Host: TestPage "NB HM List Host";
        Seen: Text;
    begin
        // FSP_List_GoToKeyFirst (cell 10)
        Data.Seed(3, 2);
        Host.OpenView();
        Log.Take();
        Seen := Format(Host.GoToKey(1)) + '|' + Log.Take();
        Seen += '|' + Format(Host.First()) + '|' + Log.Take();
        Seen += '|' + Format(Host.GoToKey(2)) + '|' + Log.Take() + '|' + Host.Linked.ChildNo.Value;
        Seen += '|' + Format(Host.First()) + '|' + Log.Take() + '|' + Host.ParentNo.Value + '|' + Host.Linked.ChildNo.Value;
        Expect(Seen, 'Yes||Yes||Yes|H.AGR2;H.AGR2;H.AGCR2;L.AGR21;L.AGR22;L.AGR21;L.AGR21;L.AGCR21;|21' +
            '|Yes|H.AGR1;H.AGR1;H.AGCR1;L.AGR12;L.AGR11;L.AGR12;L.AGR12;L.AGCR12;|1|12');
    end;

    [Test]
    procedure Card_FilterThenFirst()
    var
        Parent: Record "NB HM Parent";
        Host: TestPage "NB HM Card Host";
        Seen: Text;
    begin
        // FSP_Card_FilterFirst (cell 13)
        Data.Seed(3, 2);
        Host.OpenView();
        Log.Take();
        Host.Filter.SetFilter("Entry No.", '2');
        Seen := Log.Take() + '|' + Host.ParentNo.Value + '|' + Host.Linked.ChildNo.Value;
        Seen += '|' + Format(Host.First()) + '|' + Log.Take() + '|' + Host.Linked.ChildNo.Value;
        Host.Filter.SetFilter("Entry No.", '');
        Seen += '|' + Log.Take() + '|' + Host.ParentNo.Value;
        Seen += '|' + Format(Host.First()) + '|' + Log.Take() + '|' + Host.ParentNo.Value + '|' + Host.Linked.ChildNo.Value;
        Expect(Seen, 'H.AGR2;H.AGCR2;L.AGR21;L.AGR22;L.AGR21;L.AGR21;L.AGCR21;|2|21|Yes|H.AGR2;H.AGCR2;|21' +
            '|H.AGR1;H.AGCR1;L.AGR12;L.AGR11;L.AGR12;L.AGR12;L.AGCR12;|1|Yes|H.AGR1;H.AGCR1;|1|12');
    end;

    [Test]
    procedure List_PartGoToKeyThenFirst()
    var
        Host: TestPage "NB HM List Host";
        Seen: Text;
    begin
        // FSP_List_PartGoToKeyFirst (cell 84)
        Data.Seed(3, 2);
        Host.OpenView();
        Log.Take();
        Seen := Format(Host.Linked.GoToKey(12)) + '|' + Format(Host.Free.GoToKey(2)) + '|' + Log.Take();
        Seen += '|' + Format(Host.First()) + '|' + Log.Take() + '|' + Host.Linked.ChildNo.Value + '|' + Host.Free.FreeNo.Value;
        Expect(Seen, 'Yes|Yes|L.AGR12;L.AGR12;L.AGCR12;U.AGR2;U.AGR2;U.AGCR2;|Yes||12|2');
    end;

    [Test]
    procedure Card_NewLastStays()
    var
        Parent: Record "NB HM Parent";
        Host: TestPage "NB HM Card Host";
        Seen: Text;
    begin
        // FSP_Card_NewLastStays (cell 39): not served, OpenNew keeps main's answer
        Data.Seed(3, 2);
        Host.OpenNew();
        Seen := Log.Take() + '|' + Host.ParentNo.Value;
        Seen += '|' + Format(Host.Last()) + '|' + Log.Take() + '|' + Host.ParentNo.Value + '|' + Host.Linked.ChildNo.Value;
        Seen += '|' + Format(Host.Last()) + '|' + Log.Take();
        Seen += '|' + Format(Host.First()) + '|' + Log.Take() + '|' + Host.ParentNo.Value;
        Host.Close();
        Seen += '|' + Format(Parent.Count());
        Expect(Seen, 'H.AGCR0;L.AGCR0;U.AGR1;U.AGR2;U.AGR1;U.AGR1;U.AGCR1;S.AGCR;S.Sub;|0|No||0||No||Yes|H.AGR0;H.AGCR0;|0|4');
    end;

    [Test]
    procedure List_NewDirtyFirst()
    var
        Parent: Record "NB HM Parent";
        Host: TestPage "NB HM List Host";
        Seen: Text;
    begin
        // FSP_List_NewDirtyFirst (cell 51): not served, the List host's OpenNew keeps main's answer
        Data.Seed(3, 2);
        Host.OpenNew();
        Seen := Log.Take();
        Host.ParentCode.SetValue('NEW');
        Seen += '|' + Log.Take();
        Seen += '|' + Format(Host.First()) + '|' + Log.Take() + '|' + Host.ParentNo.Value + '|' + Host.ParentCode.Value;
        Seen += '|' + Format(Host.First()) + '|' + Log.Take();
        Host.Close();
        Seen += '|' + Format(Parent.Count());
        Expect(Seen, 'H.AGCR0;S.AGCR;S.Sub;L.AGCR0;U.AGR1;U.AGR2;U.AGR1;U.AGR1;U.AGCR1;||Yes||0|NEW|Yes||4');
    end;

    [Test]
    procedure Wks_SingleRowNext()
    var
        Host: TestPage "NB HM Wks Host";
        Seen: Text;
    begin
        // FSP_Wks_SingleRow (cell 35)
        Data.Seed(1, 2);
        Host.OpenView();
        Log.Take();
        Seen := Format(Host.First()) + '|' + Log.Take();
        Seen += '|' + Format(Host.Last()) + '|' + Log.Take();
        Seen += '|' + Format(Host.Next()) + '|' + Log.Take();
        Expect(Seen, 'Yes||Yes|H.AGCR0;H.AGR1;H.AGR1;H.AGCR1;|Yes|H.AGCR0;S.AGCR;S.Sub;L.AGCR0;U.AGR1;U.AGR2;U.AGR1;U.AGR1;U.AGCR1;');
    end;

    // Served, the head's answer shown (the message): a descending part and a one-row part on the host's move (cells 28-29).

    [Test]
    procedure ListDesc_ViewLast()
    var
        Host: TestPage "NB HM List Desc Host";
        Seen: Text;
    begin
        Data.Seed(3, 2);
        Host.OpenView();
        Log.Take();
        Seen := Format(Host.Last()) + '|' + Log.Take() + '|' + Host.Desc.RowNo.Value;
        Error('last %1', Seen);
    end;

    [Test]
    procedure CardDesc_ViewNextFirst()
    var
        Host: TestPage "NB HM Card Desc Host";
        Seen: Text;
    begin
        Data.Seed(3, 2);
        Host.OpenView();
        Log.Take();
        Seen := Format(Host.Next()) + '|' + Log.Take();
        Seen += '|' + Format(Host.First()) + '|' + Log.Take() + '|' + Host.Desc.RowNo.Value;
        Error('next, first %1', Seen);
    end;

    [Test]
    procedure Card_OneRowPartNextFirst()
    var
        Host: TestPage "NB HM Card Host";
        Seen: Text;
    begin
        Data.Seed(3, 1);
        Host.OpenView();
        Host.Next();
        Log.Take();
        Seen := Format(Host.First()) + '|' + Log.Take() + '|' + Host.Linked.ChildNo.Value;
        Error('first %1', Seen);
    end;

    [Test]
    procedure Card_EmptyThenOneRowFirst()
    var
        Host: TestPage "NB HM Card Host";
        Seen: Text;
    begin
        // FSP_CardWide_NextFirst `first log` K: the part shows no row on row 2 and one row on row 1.
        Data.Seed(3, 1);
        Data.EmptyParent(2);
        Host.OpenView();
        Log.Take();
        Seen := Format(Host.Next()) + '|' + Log.Take();
        Seen += '|' + Format(Host.First()) + '|' + Log.Take() + '|' + Host.Linked.ChildNo.Value;
        Error('next, first %1', Seen);
    end;

    // Neighbors outside the measured shapes: main's answer, shown in the message.

    [Test]
    procedure Wks_EmptyViewNext()
    var
        Host: TestPage "NB HM Wks Host";
    begin
        // An empty Worksheet opened with OpenView: no cell measures its line.
        Data.Seed(0, 2);
        Host.OpenView();
        Log.Take();
        Error('next %1|%2', Format(Host.Next()), Log.Take());
    end;

    [Test]
    procedure Wks_TwoRowsLast()
    var
        Host: TestPage "NB HM Wks Host";
        Seen: Text;
    begin
        // Cell 32 (three rows) on 2 rows.
        Data.Seed(2, 2);
        Host.OpenView();
        Log.Take();
        Seen := Format(Host.Last()) + '|' + Log.Take();
        Seen += '|' + Format(Host.Last()) + '|' + Log.Take();
        Seen += '|' + Format(Host.First()) + '|' + Log.Take();
        Error('last %1', Seen);
    end;

    [Test]
    procedure Wks_TenRowsLast()
    var
        Host: TestPage "NB HM Wks Host";
        Seen: Text;
    begin
        // Cell 32 (three rows) on 10 rows.
        Data.Seed(10, 2);
        Host.OpenView();
        Log.Take();
        Seen := Format(Host.Last()) + '|' + Log.Take();
        Seen += '|' + Format(Host.Last()) + '|' + Log.Take();
        Seen += '|' + Format(Host.First()) + '|' + Log.Take();
        Error('last %1', Seen);
    end;

    [Test]
    procedure Wks_NineteenRowsLast()
    var
        Host: TestPage "NB HM Wks Host";
        Seen: Text;
    begin
        // Cell 32 (three rows) on 19 rows.
        Data.Seed(19, 2);
        Host.OpenView();
        Log.Take();
        Seen := Format(Host.Last()) + '|' + Log.Take();
        Seen += '|' + Format(Host.Last()) + '|' + Log.Take();
        Seen += '|' + Format(Host.First()) + '|' + Log.Take();
        Error('last %1', Seen);
    end;

    [Test]
    procedure List_GoToKeyThenFirstThenRow3()
    var
        Host: TestPage "NB HM List Host";
    begin
        // Cell 10 with the second GoToKey onto row 3, not the next row.
        Data.Seed(3, 2);
        Host.OpenView();
        Host.GoToKey(1);
        Host.First();
        Log.Take();
        Host.GoToKey(3);
        Error('gotokey %1', Log.Take());
    end;

    [Test]
    procedure Card_FilterToRow3()
    var
        Host: TestPage "NB HM Card Host";
    begin
        // Cell 13 with the filter leaving row 3, not the next row.
        Data.Seed(3, 2);
        Host.OpenView();
        Log.Take();
        Host.Filter.SetFilter("Entry No.", '3');
        Error('filter %1|%2', Log.Take(), Host.ParentNo.Value);
    end;

    [Test]
    procedure WksRoRows_ViewLast()
    var
        Host: TestPage "NB HM Wks RO Rows Host";
    begin
        // A repeater whose Editable is false shows no new line: the first-call Last of cell 32 keeps main's answer.
        Data.Seed(3, 2);
        Host.OpenView();
        Log.Take();
        Error('last %1|%2', Format(Host.Last()), Log.Take());
    end;

    [Test]
    procedure Wks_SetValueClose()
    var
        Host: TestPage "NB HM Wks Host";
    begin
        // A SetValue on the first row of the Worksheet opened with OpenView, then Close.
        Data.Seed(3, 2);
        Host.OpenView();
        Log.Take();
        asserterror Host.ParentCode.SetValue('X');
        Host.Close();
        Error('setvalue %1|%2', Log.Take(), GetLastErrorText());
    end;

    [Test]
    procedure List_NewPartMoveFirst()
    var
        Host: TestPage "NB HM List Host";
        Seen: Text;
    begin
        // Cell 51 with a part moved before the First (the cells only read the parts).
        Data.Seed(3, 2);
        Host.OpenNew();
        Host.ParentCode.SetValue('NEW');
        Host.Free.Next();
        Log.Take();
        Seen := Format(Host.First()) + '|' + Log.Take() + '|' + Host.ParentNo.Value;
        Error('first %1', Seen);
    end;

    [Test]
    procedure Card_FilterTwoRowsFirstClear()
    var
        Host: TestPage "NB HM Card Host";
    begin
        // The first SetFilter leaves two rows (main's way), so the clear after the First is not served either.
        Data.Seed(3, 2);
        Host.OpenView();
        Host.Filter.SetFilter("Entry No.", '2..3');
        Host.First();
        Log.Take();
        Host.Filter.SetFilter("Entry No.", '');
        Error('clear %1|%2', Log.Take(), Host.ParentNo.Value);
    end;

    [Test]
    procedure ListOpenPage_GoToKeyThenFirst()
    var
        Host: TestPage "NB HM List OpenPage Host";
    begin
        // A host with OnOpenPage.
        Data.Seed(3, 2);
        Host.OpenView();
        Host.GoToKey(1);
        Host.First();
        Log.Take();
        Host.GoToKey(2);
        Error('gotokey %1', Log.Take());
    end;

    [Test]
    procedure ListEditPart_GoToKeyThenFirst()
    var
        Host: TestPage "NB HM List EditPart Host";
    begin
        // A linked part that is not Editable = false.
        Data.Seed(3, 2);
        Host.OpenView();
        Host.GoToKey(1);
        Host.First();
        Log.Take();
        Host.GoToKey(2);
        Error('gotokey %1', Log.Take());
    end;

    [Test]
    procedure ListNote_NewWriteFirst()
    var
        Parent: Record "NB HM Note Parent";
        Host: TestPage "NB HM List Note Host";
        Seen: Text;
    begin
        // A SetValue on a field with an OnValidate trigger on the new row, then First.
        Data.Seed(3, 2);
        Data.SeedNoteParents();
        Host.OpenNew();
        Log.Take();
        Host.ParentNote.SetValue('x');
        Seen := Log.Take();
        Seen += '|' + Format(Host.First()) + '|' + Log.Take() + '|' + Host.ParentNo.Value;
        Host.Close();
        Error('new %1|%2', Seen, Parent.Count());
    end;

    [Test]
    procedure ListDesc_ViewNext()
    var
        Host: TestPage "NB HM List Desc Host";
    begin
        // The List host's Next: only its Last as the first call is measured.
        Data.Seed(3, 2);
        Host.OpenView();
        Log.Take();
        Host.Next();
        Error('next %1', Log.Take());
    end;

    [Test]
    procedure List_OneRowPartNextFirst()
    var
        Host: TestPage "NB HM List Host";
    begin
        // The List host's First after a Next: the move back is measured on the Card host only.
        Data.Seed(3, 1);
        Host.OpenView();
        Host.Next();
        Log.Take();
        Host.First();
        Error('first %1', Log.Take());
    end;

    [Test]
    procedure Card_FilterTwoRows()
    var
        Parent: Record "NB HM Parent";
        Host: TestPage "NB HM Card Host";
    begin
        // A SetFilter that leaves two rows.
        Data.Seed(3, 2);
        Host.OpenView();
        Log.Take();
        Host.Filter.SetFilter("Entry No.", '2..3');
        Error('filter %1|%2', Log.Take(), Host.ParentNo.Value);
    end;

    [Test]
    procedure List_NextThenPartGoToKey()
    var
        Host: TestPage "NB HM List Host";
    begin
        // A part's GoToKey after the host's Next.
        Data.Seed(3, 2);
        Host.OpenView();
        Host.Next();
        Log.Take();
        Host.Linked.GoToKey(22);
        Error('gotokey %1', Log.Take());
    end;

    [Test]
    procedure List_NewKeyWriteFirst()
    var
        Parent: Record "NB HM Parent";
        Host: TestPage "NB HM List Host";
        Seen: Text;
    begin
        // A SetValue on the key field of the new row, then First.
        Data.Seed(3, 2);
        Host.OpenNew();
        Log.Take();
        Host.ParentNo.SetValue(9);
        Seen := Log.Take();
        Seen += '|' + Format(Host.First()) + '|' + Log.Take() + '|' + Host.ParentNo.Value;
        Host.Close();
        Error('new %1|%2', Seen, Parent.Count());
    end;

    [Test]
    procedure List_EditGoToKey()
    var
        Host: TestPage "NB HM List Host";
    begin
        Data.Seed(3, 2);
        Host.OpenEdit();
        Host.GoToKey(1);
        Host.First();
        Log.Take();
        Host.GoToKey(2);
        Error('gotokey %1', Log.Take());
    end;

    [Test]
    procedure Doc_ViewGoToKey()
    var
        Host: TestPage "NB HM Doc Host";
    begin
        Data.Seed(3, 2);
        Host.OpenView();
        Host.GoToKey(1);
        Host.First();
        Log.Take();
        Host.GoToKey(2);
        Error('gotokey %1', Log.Take());
    end;

    [Test]
    procedure List_ViewGoToRecord()
    var
        Parent: Record "NB HM Parent";
        Host: TestPage "NB HM List Host";
    begin
        Data.Seed(3, 2);
        Host.OpenView();
        Log.Take();
        Parent.Get(2);
        Host.GoToRecord(Parent);
        Error('gotorecord %1', Log.Take());
    end;

    [Test]
    procedure List_NextThenGoToKey()
    var
        Host: TestPage "NB HM List Host";
    begin
        Data.Seed(3, 2);
        Host.OpenView();
        Host.Next();
        Host.GoToKey(1);
        Host.First();
        Log.Take();
        Host.GoToKey(2);
        Error('gotokey %1', Log.Take());
    end;

    [Test]
    procedure ListHidden_ViewGoToKey()
    var
        Host: TestPage "NB HM List Hidden Host";
    begin
        Data.Seed(3, 2);
        Host.OpenView();
        Host.GoToKey(1);
        Host.First();
        Log.Take();
        Host.GoToKey(2);
        Error('gotokey %1', Log.Take());
    end;

    [Test]
    procedure ListFind_ViewGoToKey()
    var
        Host: TestPage "NB HM List Find Host";
    begin
        Data.Seed(3, 2);
        Host.OpenView();
        Host.GoToKey(1);
        Host.First();
        Log.Take();
        Host.GoToKey(2);
        Error('gotokey %1', Log.Take());
    end;

    [Test]
    procedure Card_FilterKeepsOldRow()
    var
        Parent: Record "NB HM Parent";
        Host: TestPage "NB HM Card Host";
    begin
        Data.Seed(3, 2);
        Host.OpenView();
        Log.Take();
        Host.Filter.SetFilter("Entry No.", '1|2');
        Error('filter %1|%2', Log.Take(), Host.ParentNo.Value);
    end;

    [Test]
    procedure List_PartGoToKeyThreeRows()
    var
        Host: TestPage "NB HM List Host";
    begin
        Data.Seed(3, 3);
        Host.OpenView();
        Log.Take();
        Host.Linked.GoToKey(12);
        Error('gotokey %1', Log.Take());
    end;

    [Test]
    procedure Wks_NewLast()
    var
        Host: TestPage "NB HM Wks Host";
    begin
        Data.Seed(3, 2);
        Host.OpenNew();
        Log.Take();
        Error('last %1|%2', Format(Host.Last()), Log.Take());
    end;

    [Test]
    procedure WksFind_ViewLast()
    var
        Host: TestPage "NB HM Wks Find Host";
    begin
        Data.Seed(3, 2);
        Host.OpenView();
        Log.Take();
        Error('last %1|%2', Format(Host.Last()), Log.Take());
    end;

    [Test]
    procedure WksTemp_ViewLast()
    var
        Host: TestPage "NB HM Wks Temp Host";
    begin
        Data.Seed(3, 2);
        Host.OpenView();
        Log.Take();
        Error('last %1|%2', Format(Host.Last()), Log.Take());
    end;

    [Test]
    procedure ListDesc_ViewPrevious()
    var
        Host: TestPage "NB HM List Desc Host";
    begin
        Data.Seed(3, 2);
        Host.OpenView();
        Host.Last();
        Log.Take();
        Host.Previous();
        Error('previous %1', Log.Take());
    end;

    [Test]
    procedure Wks_SingleRowLastNext()
    var
        Host: TestPage "NB HM Wks Host";
    begin
        // The Next after one Last only (the cell has First, Last): main's answer.
        Data.Seed(1, 2);
        Host.OpenView();
        Host.Last();
        Log.Take();
        Error('next %1|%2', Format(Host.Next()), Log.Take());
    end;
}

// The part linked by a const term only: main refused the host move, which flags every later test of its codeunit
// (ran-after-refused-step), so these sit apart, the measured moves first and the refused neighbors last.
codeunit 62641 "NB HM Const Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB HM Log";
        Data: Codeunit "NB HM Data";

    [Test]
    procedure ListConst_ViewLast()
    var
        Host: TestPage "NB HM List Const Host";
        Seen: Text;
    begin
        Data.Seed(3, 2);
        Host.OpenView();
        Log.Take();
        Seen := Format(Host.Last()) + '|' + Log.Take() + '|' + Host.Const.RowNo.Value;
        Error('last %1', Seen);
    end;

    [Test]
    procedure CardConst_ViewNextFirst()
    var
        Host: TestPage "NB HM Card Const Host";
        Seen: Text;
    begin
        Data.Seed(3, 2);
        Host.OpenView();
        Log.Take();
        Seen := Format(Host.Next()) + '|' + Log.Take();
        Seen += '|' + Format(Host.First()) + '|' + Log.Take() + '|' + Host.Const.RowNo.Value;
        Error('next, first %1', Seen);
    end;

    [Test]
    procedure ListConst_ViewNext()
    var
        Host: TestPage "NB HM List Const Host";
    begin
        // The List host's Next: only its Last as the first call is measured; refused as on main.
        Data.Seed(3, 2);
        Host.OpenView();
        Log.Take();
        Host.Next();
        Error('next %1', Log.Take());
    end;

    [Test]
    procedure ListConst_EditNext()
    var
        Host: TestPage "NB HM List Const Host";
    begin
        Data.Seed(3, 2);
        Host.OpenEdit();
        Log.Take();
        Host.Next();
        Error('next %1', Log.Take());
    end;
}

// Main and head panic in this shape ("page with a source table"), which stops the rest of a codeunit, so it sits alone.
codeunit 62642 "NB HM Panic Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB HM Log";
        Data: Codeunit "NB HM Data";

    [Test]
    procedure List_GoToKeyOtherRowThenGoToKey()
    var
        Host: TestPage "NB HM List Host";
    begin
        // The first GoToKey goes to another row (main's way), so the GoToKey after the First is not served either.
        Data.Seed(3, 2);
        Host.OpenView();
        Host.GoToKey(2);
        Host.First();
        Log.Take();
        Host.GoToKey(3);
        Error('gotokey %1', Log.Take());
    end;
}

// Main and head panic here too ("page with a source table"); a codeunit of its own, as 62642.
codeunit 62643 "NB HM Panic Tests 2"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB HM Log";
        Data: Codeunit "NB HM Data";

    [Test]
    procedure List_GoToKeyOtherRowFirstCall()
    var
        Host: TestPage "NB HM List Host";
    begin
        // A GoToKey onto another row as the host's first call.
        Data.Seed(3, 2);
        Host.OpenView();
        Log.Take();
        Host.GoToKey(2);
        Error('gotokey %1', Log.Take());
    end;
}

codeunit 62644 "NB HM Wks Kept 62644"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB HM Log";
        Data: Codeunit "NB HM Data";

    [Test]
    procedure Wks_ThreeRowsFirstLastNext()
    var
        Host: TestPage "NB HM Wks Host";
    begin
        // The cells' First, Last, Next, on three rows: main's answer.
        Data.Seed(3, 2);
        Host.OpenView();
        Host.First();
        Host.Last();
        Log.Take();
        Error('next %1|%2', Format(Host.Next()), Log.Take());
    end;
}

codeunit 62645 "NB HM Wks Kept 62645"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB HM Log";
        Data: Codeunit "NB HM Data";

    [Test]
    procedure Wks_FilterFirst()
    var
        Host: TestPage "NB HM Wks Host";
    begin
        // A filter on the Worksheet: main's answer.
        Data.Seed(3, 2);
        Host.OpenView();
        Log.Take();
        Host.Filter.SetFilter("Entry No.", '2');
        Error('filter %1', Log.Take());
    end;
}

// OpenNew on hosts whose source table runs code when the new row is stored (an OnInsert trigger, a table extension).
codeunit 62647 "NB HM Table Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB HM Log";
        Data: Codeunit "NB HM Data";

    [Test]
    procedure InsCard_NewLastStays()
    var
        Parent: Record "NB HM Ins Parent";
        Host: TestPage "NB HM Ins Card";
        Seen: Text;
    begin
        // Cell 39 on a host whose table runs code when the row is stored.
        Data.Seed(3, 2);
        Data.SeedCodedParents();
        Host.OpenNew();
        Seen := Log.Take() + '|' + Host.ParentNo.Value;
        Seen += '|' + Format(Host.Last()) + '|' + Log.Take() + '|' + Host.Linked.ChildNo.Value;
        Seen += '|' + Format(Host.Last()) + '|' + Log.Take();
        Seen += '|' + Format(Host.First()) + '|' + Log.Take() + '|' + Host.ParentNo.Value;
        Host.Close();
        Seen += '|' + Format(Parent.Count());
        Error('new %1', Seen);
    end;

    [Test]
    procedure InsListPlus_NewLastLastFirst()
    var
        Host: TestPage "NB HM Ins ListPlus";
        Seen: Text;
    begin
        // Cell 41 on a host whose table runs code when the row is stored.
        Data.Seed(3, 2);
        Data.SeedCodedParents();
        Host.OpenNew();
        Log.Take();
        Seen := Format(Host.Last()) + '|' + Log.Take();
        Seen += '|' + Format(Host.Last()) + '|' + Log.Take();
        Seen += '|' + Format(Host.First()) + '|' + Log.Take() + '|' + Host.ParentNo.Value;
        Error('new %1', Seen);
    end;

    [Test]
    procedure InsList_NewDirtyFirst()
    var
        Host: TestPage "NB HM Ins List";
        Seen: Text;
    begin
        // Cell 51 on a host whose table runs code when the row is stored.
        Data.Seed(3, 2);
        Data.SeedCodedParents();
        Host.OpenNew();
        Log.Take();
        Host.ParentCode.SetValue('NEW');
        Seen := Log.Take();
        Seen += '|' + Format(Host.First()) + '|' + Log.Take() + '|' + Host.ParentNo.Value;
        Error('new %1', Seen);
    end;

    [Test]
    procedure ExtCard_NewLastStays()
    var
        Parent: Record "NB HM Ext Parent";
        Host: TestPage "NB HM Ext Card";
        Seen: Text;
    begin
        // Cell 39 on a host whose table runs code when the row is stored.
        Data.Seed(3, 2);
        Data.SeedCodedParents();
        Host.OpenNew();
        Seen := Log.Take() + '|' + Host.ParentNo.Value;
        Seen += '|' + Format(Host.Last()) + '|' + Log.Take() + '|' + Host.Linked.ChildNo.Value;
        Seen += '|' + Format(Host.Last()) + '|' + Log.Take();
        Seen += '|' + Format(Host.First()) + '|' + Log.Take() + '|' + Host.ParentNo.Value;
        Host.Close();
        Seen += '|' + Format(Parent.Count());
        Error('new %1', Seen);
    end;

    [Test]
    procedure ExtListPlus_NewLastLastFirst()
    var
        Host: TestPage "NB HM Ext ListPlus";
        Seen: Text;
    begin
        // Cell 41 on a host whose table runs code when the row is stored.
        Data.Seed(3, 2);
        Data.SeedCodedParents();
        Host.OpenNew();
        Log.Take();
        Seen := Format(Host.Last()) + '|' + Log.Take();
        Seen += '|' + Format(Host.Last()) + '|' + Log.Take();
        Seen += '|' + Format(Host.First()) + '|' + Log.Take() + '|' + Host.ParentNo.Value;
        Error('new %1', Seen);
    end;

    [Test]
    procedure ExtList_NewDirtyFirst()
    var
        Host: TestPage "NB HM Ext List";
        Seen: Text;
    begin
        // Cell 51 on a host whose table runs code when the row is stored.
        Data.Seed(3, 2);
        Data.SeedCodedParents();
        Host.OpenNew();
        Log.Take();
        Host.ParentCode.SetValue('NEW');
        Seen := Log.Take();
        Seen += '|' + Format(Host.First()) + '|' + Log.Take() + '|' + Host.ParentNo.Value;
        Error('new %1', Seen);
    end;

    [Test]
    procedure InsDoc_NewLastStays()
    var
        Host: TestPage "NB HM Ins Doc";
        Seen: Text;
    begin
        // Cell 40 on a host whose table runs code when the row is stored.
        Data.Seed(3, 2);
        Data.SeedCodedParents();
        Host.OpenNew();
        Log.Take();
        Seen := Format(Host.Last()) + '|' + Log.Take() + '|' + Host.Linked.ChildNo.Value;
        Seen += '|' + Format(Host.Last()) + '|' + Log.Take();
        Seen += '|' + Format(Host.First()) + '|' + Log.Take() + '|' + Host.ParentNo.Value;
        Error('new %1', Seen);
    end;

    [Test]
    procedure ExtDoc_NewLastStays()
    var
        Host: TestPage "NB HM Ext Doc";
        Seen: Text;
    begin
        // Cell 40 on a host whose table runs code when the row is stored.
        Data.Seed(3, 2);
        Data.SeedCodedParents();
        Host.OpenNew();
        Log.Take();
        Seen := Format(Host.Last()) + '|' + Log.Take() + '|' + Host.Linked.ChildNo.Value;
        Seen += '|' + Format(Host.Last()) + '|' + Log.Take();
        Seen += '|' + Format(Host.First()) + '|' + Log.Take() + '|' + Host.ParentNo.Value;
        Error('new %1', Seen);
    end;

    [Test]
    procedure AutoIncCard_NewLastStays()
    var
        Parent: Record "NB HM AutoInc Parent";
        Host: TestPage "NB HM AutoInc Card";
        Seen: Text;
    begin
        // Cell 39 over a table with an AutoIncrement key.
        Data.Seed(3, 2);
        Data.SeedCodedParents();
        Host.OpenNew();
        Seen := Log.Take() + '|' + Host.ParentNo.Value;
        Seen += '|' + Format(Host.Last()) + '|' + Log.Take() + '|' + Host.Linked.ChildNo.Value;
        Seen += '|' + Format(Host.Last()) + '|' + Log.Take();
        Seen += '|' + Format(Host.First()) + '|' + Log.Take() + '|' + Host.ParentNo.Value;
        Host.Close();
        Seen += '|' + Format(Parent.Count());
        Error('new %1', Seen);
    end;

    [Test]
    procedure InitVCard_NewLastStays()
    var
        Parent: Record "NB HM InitV Parent";
        Host: TestPage "NB HM InitV Card";
        Seen: Text;
    begin
        // Cell 39 over a table with an InitValue on a shown field.
        Data.Seed(3, 2);
        Data.SeedCodedParents();
        Host.OpenNew();
        Seen := Log.Take() + '|' + Host.ParentNo.Value;
        Seen += '|' + Format(Host.Last()) + '|' + Log.Take() + '|' + Host.Linked.ChildNo.Value;
        Seen += '|' + Format(Host.Last()) + '|' + Log.Take();
        Seen += '|' + Format(Host.First()) + '|' + Log.Take() + '|' + Host.ParentNo.Value;
        Host.Close();
        Seen += '|' + Format(Parent.Count());
        Error('new %1', Seen);
    end;

    [Test]
    procedure NotBlankCard_NewLastStays()
    var
        Parent: Record "NB HM NotBlank Parent";
        Host: TestPage "NB HM NotBlank Card";
        Seen: Text;
    begin
        // Cell 39 over a table with a NotBlank key.
        Data.Seed(3, 2);
        Data.SeedCodedParents();
        Host.OpenNew();
        Seen := Log.Take() + '|' + Host.ParentNo.Value;
        Seen += '|' + Format(Host.Last()) + '|' + Log.Take() + '|' + Host.Linked.ChildNo.Value;
        Seen += '|' + Format(Host.Last()) + '|' + Log.Take();
        Seen += '|' + Format(Host.First()) + '|' + Log.Take() + '|' + Host.ParentNo.Value;
        Host.Close();
        Seen += '|' + Format(Parent.Count());
        Error('new %1', Seen);
    end;
}

// Main and head panic on the first-call GoToKey here too ("page with a source table"); a codeunit of its own.
codeunit 62648 "NB HM Panic Tests 3"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB HM Log";
        Data: Codeunit "NB HM Data";

    [Test]
    procedure Wks_GoToKeyThenPrevious()
    var
        Host: TestPage "NB HM Wks Host";
        Seen: Text;
    begin
        // A GoToKey and a Previous on the Worksheet opened with OpenView.
        Data.Seed(3, 2);
        Host.OpenView();
        Log.Take();
        Seen := Format(Host.GoToKey(3)) + '|' + Log.Take();
        Seen += '|' + Format(Host.Previous()) + '|' + Log.Take();
        Error('moves %1', Seen);
    end;
}

// Twenty rows is exactly one window, which main refuses; a codeunit of its own so the refusal flags no other test.
codeunit 62655 "NB HM Window Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB HM Log";
        Data: Codeunit "NB HM Data";

    [Test]
    procedure Wks_TwentyRowsLast()
    var
        Host: TestPage "NB HM Wks Host";
        Seen: Text;
    begin
        // Cell 32 (three rows) on 20 rows.
        Data.Seed(20, 2);
        Host.OpenView();
        Log.Take();
        Seen := Format(Host.Last()) + '|' + Log.Take();
        Seen += '|' + Format(Host.Last()) + '|' + Log.Take();
        Seen += '|' + Format(Host.First()) + '|' + Log.Take();
        Error('last %1', Seen);
    end;
}

codeunit 62662 "NB HM Copy Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB HM Log";
        Data: Codeunit "NB HM Data";

    local procedure Expect(Observed: Text; Expected: Text)
    begin
        if Observed <> Expected then
            Error('observed %1, expected %2', Observed, Expected);
    end;

    // Served: the other cells of corpus pull request 2005 (FirstStayParts.al), copied with the values BC gave there.

    [Test]
    procedure Card_GoToKeyThenFirst()
    var
        Host: TestPage "NB HM Card Host";
        Seen: Text;
    begin
        // FSP_Card_GoToKeyFirst (cell 11)
        Data.Seed(3, 2);
        Host.OpenView();
        Log.Take();
        Seen := Format(Host.GoToKey(1)) + '|' + Log.Take();
        Seen += '|' + Format(Host.First()) + '|' + Log.Take();
        Seen += '|' + Format(Host.GoToKey(2)) + '|' + Log.Take() + '|' + Host.Linked.ChildNo.Value;
        Seen += '|' + Format(Host.First()) + '|' + Log.Take() + '|' + Host.ParentNo.Value + '|' + Host.Linked.ChildNo.Value;
        Expect(Seen, 'Yes|H.AGR1;H.AGCR1;|Yes|H.AGR1;H.AGCR1;' +
            '|Yes|H.AGR1;H.AGCR1;H.AGR2;H.AGCR2;L.AGR21;L.AGR22;L.AGR21;L.AGR21;L.AGCR21;|21' +
            '|Yes|H.AGR1;H.AGCR1;L.AGR12;L.AGR11;L.AGR12;L.AGR12;L.AGCR12;|1|12');
    end;

    [Test]
    procedure List_FilterThenFirst()
    var
        Host: TestPage "NB HM List Host";
        Seen: Text;
    begin
        // FSP_List_FilterFirst (cell 12)
        Data.Seed(3, 2);
        Host.OpenView();
        Log.Take();
        Host.Filter.SetFilter("Entry No.", '2');
        Seen := Log.Take() + '|' + Host.ParentNo.Value + '|' + Host.Linked.ChildNo.Value;
        Seen += '|' + Format(Host.First()) + '|' + Log.Take() + '|' + Host.Linked.ChildNo.Value;
        Host.Filter.SetFilter("Entry No.", '');
        Seen += '|' + Log.Take() + '|' + Host.ParentNo.Value;
        Seen += '|' + Format(Host.First()) + '|' + Log.Take() + '|' + Host.ParentNo.Value + '|' + Host.Linked.ChildNo.Value;
        Expect(Seen, 'H.AGR2;H.AGR2;H.AGCR2;L.AGR21;L.AGR22;L.AGR21;L.AGR21;L.AGCR21;|2|21|Yes||21' +
            '|H.AGR1;H.AGR2;H.AGR3;H.AGR1;H.AGR1;H.AGCR1;L.AGR12;L.AGR11;L.AGR12;L.AGR12;L.AGCR12;|1|Yes||1|12');
    end;

    [Test]
    procedure Card_PartGoToKeyThenFirst()
    var
        Host: TestPage "NB HM Card Host";
        Seen: Text;
    begin
        // FSP_Card_PartGoToKeyFirst (cell 89)
        Data.Seed(3, 2);
        Host.OpenView();
        Log.Take();
        Seen := Format(Host.Linked.GoToKey(12)) + '|' + Format(Host.Free.GoToKey(2)) + '|' + Log.Take();
        Seen += '|' + Host.Linked.ChildNo.Value + '|' + Host.Free.FreeNo.Value;
        Seen += '|' + Format(Host.First()) + '|' + Log.Take() + '|' + Host.ParentNo.Value;
        Seen += '|' + Host.Linked.ChildNo.Value + '|' + Host.Free.FreeNo.Value;
        Expect(Seen, 'Yes|Yes|L.AGR12;L.AGR12;L.AGCR12;U.AGR2;U.AGR2;U.AGCR2;|12|2|Yes|H.AGR1;H.AGCR1;|1|12|2');
    end;

    [Test]
    procedure Wks_ThreeRowsLast()
    var
        Host: TestPage "NB HM Wks Host";
        Seen: Text;
    begin
        // FSP_Wks_LastStays (cell 32)
        Data.Seed(3, 2);
        Host.OpenView();
        Log.Take();
        Seen := Format(Host.Last()) + '|' + Log.Take() + '|' + Host.Linked.ChildNo.Value;
        Seen += '|' + Format(Host.Last()) + '|' + Log.Take() + '|' + Host.ParentNo.Value;
        Seen += '|' + Format(Host.First()) + '|' + Log.Take() + '|' + Host.ParentNo.Value;
        Expect(Seen, 'Yes|H.AGCR0;H.AGR3;H.AGR3;H.AGCR3;L.AGR31;L.AGR32;L.AGR31;L.AGR31;L.AGCR31;|31' +
            '|Yes|H.AGCR0;H.AGCR0;H.AGR3;H.AGR3;H.AGCR3;|3' +
            '|Yes|H.AGR1;H.AGR1;H.AGCR1;L.AGR12;L.AGR11;L.AGR12;L.AGR12;L.AGCR12;|1');
    end;

    [Test]
    procedure Doc_NewLastStays()
    var
        Parent: Record "NB HM Parent";
        Host: TestPage "NB HM Doc Host";
        Seen: Text;
    begin
        // FSP_Doc_NewLastStays (cell 40): not served, OpenNew keeps main's answer
        Data.Seed(3, 2);
        Host.OpenNew();
        Seen := Log.Take() + '|' + Host.ParentNo.Value;
        Seen += '|' + Format(Host.Last()) + '|' + Log.Take() + '|' + Host.ParentNo.Value + '|' + Host.Linked.ChildNo.Value;
        Seen += '|' + Format(Host.Last()) + '|' + Log.Take() + '|' + Host.ParentNo.Value;
        Seen += '|' + Format(Host.First()) + '|' + Log.Take() + '|' + Host.ParentNo.Value + '|' + Host.Linked.ChildNo.Value;
        Host.Close();
        Seen += '|' + Format(Parent.Count());
        Expect(Seen, 'H.AGCR0;L.AGCR0;U.AGR1;U.AGR2;U.AGR1;U.AGR1;U.AGCR1;S.AGCR;S.Sub;|0|No||0||No||0|Yes|H.AGR0;H.AGCR0;|0||4');
    end;

    [Test]
    procedure ListPlus_NewLastStays()
    var
        Parent: Record "NB HM Parent";
        Host: TestPage "NB HM ListPlus Host";
        Seen: Text;
    begin
        // FSP_ListPlus_NewLastStays (cell 41): not served, OpenNew keeps main's answer
        Data.Seed(3, 2);
        Host.OpenNew();
        Seen := Log.Take() + '|' + Host.ParentNo.Value;
        Seen += '|' + Format(Host.Last()) + '|' + Log.Take() + '|' + Host.ParentNo.Value + '|' + Host.Linked.ChildNo.Value;
        Seen += '|' + Format(Host.Last()) + '|' + Log.Take() + '|' + Host.ParentNo.Value;
        Seen += '|' + Format(Host.First()) + '|' + Log.Take() + '|' + Host.ParentNo.Value + '|' + Host.Linked.ChildNo.Value;
        Host.Close();
        Seen += '|' + Format(Parent.Count());
        Expect(Seen, 'H.AGCR0;L.AGCR0;U.AGR1;U.AGR2;U.AGR1;U.AGR1;U.AGCR1;S.AGCR;S.Sub;|0|No||0||No||0|Yes|H.AGR0;H.AGCR0;|0||4');
    end;
}

codeunit 62663 "NB HM Shape Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB HM Log";
        Data: Codeunit "NB HM Data";

    local procedure Expect(Observed: Text; Expected: Text)
    begin
        if Observed <> Expected then
            Error('observed %1, expected %2', Observed, Expected);
    end;

    // Each varies one fact of a served cell and keeps main's answer.

    [Test]
    procedure List_TwoRowsGoToKeyThenFirst()
    var
        Host: TestPage "NB HM List Host";
        Seen: Text;
    begin
        // Cell 10 on two host rows.
        Data.Seed(2, 2);
        Host.OpenView();
        Log.Take();
        Seen := Format(Host.GoToKey(1)) + '|' + Log.Take();
        Seen += '|' + Format(Host.First()) + '|' + Log.Take();
        Seen += '|' + Format(Host.GoToKey(2)) + '|' + Log.Take() + '|' + Host.Linked.ChildNo.Value;
        Seen += '|' + Format(Host.First()) + '|' + Log.Take() + '|' + Host.ParentNo.Value + '|' + Host.Linked.ChildNo.Value;
        Error('gotokey %1', Seen);
    end;

    [Test]
    procedure List_TenRowsGoToKeyThenFirst()
    var
        Host: TestPage "NB HM List Host";
        Seen: Text;
    begin
        // Cell 10 on ten host rows.
        Data.Seed(10, 2);
        Host.OpenView();
        Log.Take();
        Seen := Format(Host.GoToKey(1)) + '|' + Log.Take();
        Seen += '|' + Format(Host.First()) + '|' + Log.Take();
        Seen += '|' + Format(Host.GoToKey(2)) + '|' + Log.Take() + '|' + Host.Linked.ChildNo.Value;
        Seen += '|' + Format(Host.First()) + '|' + Log.Take() + '|' + Host.ParentNo.Value + '|' + Host.Linked.ChildNo.Value;
        Error('gotokey %1', Seen);
    end;

    [Test]
    procedure List_OneChildGoToKeyThenFirst()
    var
        Host: TestPage "NB HM List Host";
        Seen: Text;
    begin
        // Cell 10 with one linked row per host row.
        Data.Seed(3, 1);
        Host.OpenView();
        Log.Take();
        Seen := Format(Host.GoToKey(1)) + '|' + Log.Take();
        Seen += '|' + Format(Host.First()) + '|' + Log.Take();
        Seen += '|' + Format(Host.GoToKey(2)) + '|' + Log.Take() + '|' + Host.Linked.ChildNo.Value;
        Seen += '|' + Format(Host.First()) + '|' + Log.Take() + '|' + Host.ParentNo.Value + '|' + Host.Linked.ChildNo.Value;
        Error('gotokey %1', Seen);
    end;

    [Test]
    procedure List_ThreeChildrenGoToKeyThenFirst()
    var
        Host: TestPage "NB HM List Host";
        Seen: Text;
    begin
        // Cell 10 with three linked rows per host row.
        Data.Seed(3, 3);
        Host.OpenView();
        Log.Take();
        Seen := Format(Host.GoToKey(1)) + '|' + Log.Take();
        Seen += '|' + Format(Host.First()) + '|' + Log.Take();
        Seen += '|' + Format(Host.GoToKey(2)) + '|' + Log.Take() + '|' + Host.Linked.ChildNo.Value;
        Seen += '|' + Format(Host.First()) + '|' + Log.Take() + '|' + Host.ParentNo.Value + '|' + Host.Linked.ChildNo.Value;
        Error('gotokey %1', Seen);
    end;

    [Test]
    procedure RefreshList_GoToKeyThenFirst()
    var
        Host: TestPage "NB HM Refresh List Host";
        Seen: Text;
    begin
        // Cell 10 on a host whose OnAfterGetCurrRecord refreshes the linked part.
        Data.Seed(3, 2);
        Host.OpenView();
        Log.Take();
        Seen := Format(Host.GoToKey(1)) + '|' + Log.Take();
        Seen += '|' + Format(Host.First()) + '|' + Log.Take();
        Seen += '|' + Format(Host.GoToKey(2)) + '|' + Log.Take() + '|' + Host.Linked.ChildNo.Value;
        Seen += '|' + Format(Host.First()) + '|' + Log.Take() + '|' + Host.ParentNo.Value + '|' + Host.Linked.ChildNo.Value;
        Error('gotokey %1', Seen);
    end;

    [Test]
    procedure Card_CodeFilterThenFirst()
    var
        Host: TestPage "NB HM Card Host";
        Seen: Text;
    begin
        // Cell 13 with a filter on Code that leaves the same row.
        Data.Seed(3, 2);
        Host.OpenView();
        Log.Take();
        Host.Filter.SetFilter("Code", 'P2');
        Seen := Log.Take() + '|' + Host.ParentNo.Value + '|' + Host.Linked.ChildNo.Value;
        Seen += '|' + Format(Host.First()) + '|' + Log.Take() + '|' + Host.Linked.ChildNo.Value;
        Host.Filter.SetFilter("Code", '');
        Seen += '|' + Log.Take() + '|' + Host.ParentNo.Value;
        Seen += '|' + Format(Host.First()) + '|' + Log.Take() + '|' + Host.ParentNo.Value + '|' + Host.Linked.ChildNo.Value;
        Error('filter %1', Seen);
    end;

    [Test]
    procedure List_PartGoToRecThenFirst()
    var
        Child: Record "NB HM Child";
        Free: Record "NB HM Free";
        Host: TestPage "NB HM List Host";
        Seen: Text;
    begin
        // FSP_List_PartGoToRecFirst (cell 85): GoToRecord is not served.
        Data.Seed(3, 2);
        Child.Get(12);
        Free.Get(2);
        Host.OpenView();
        Log.Take();
        Seen := Format(Host.Linked.GoToRecord(Child)) + '|' + Format(Host.Free.GoToRecord(Free)) + '|' + Log.Take();
        Seen += '|' + Format(Host.First()) + '|' + Log.Take() + '|' + Host.Linked.ChildNo.Value + '|' + Host.Free.FreeNo.Value;
        Error('gotorecord %1', Seen);
    end;

    [Test]
    procedure Wks_PartLastThenLast()
    var
        Host: TestPage "NB HM Wks Host";
        Seen: Text;
    begin
        // Cell 32 after a move of the linked part.
        Data.Seed(3, 2);
        Host.OpenView();
        Log.Take();
        Seen := Format(Host.Linked.Last()) + '|' + Log.Take();
        Seen += '|' + Format(Host.Last()) + '|' + Log.Take() + '|' + Host.Linked.ChildNo.Value;
        Error('last %1', Seen);
    end;

    [Test]
    procedure Wks_ChildWriteLast()
    var
        Child: Record "NB HM Child";
        Host: TestPage "NB HM Wks Host";
        Seen: Text;
    begin
        // Cell 32 after a child row was relinked.
        Data.Seed(3, 2);
        Host.OpenView();
        Log.Take();
        Child.Get(31);
        Child."Parent Entry No." := 2;
        Child.Modify();
        Seen := Format(Host.Last()) + '|' + Log.Take() + '|' + Host.Linked.ChildNo.Value;
        Error('last %1', Seen);
    end;

    [Test]
    procedure Card_BlankKeyTakenNewLast()
    var
        Parent: Record "NB HM Parent";
        Host: TestPage "NB HM Card Host";
        Seen: Text;
    begin
        // Cell 39 with a stored row on the blank key.
        Data.Seed(3, 2);
        Parent.Init();
        Parent."Entry No." := 0;
        Parent."Code" := 'Z';
        Parent.Insert();
        Host.OpenNew();
        Seen := Log.Take() + '|' + Host.ParentNo.Value;
        Seen += '|' + Format(Host.Last()) + '|' + Log.Take() + '|' + Host.ParentNo.Value + '|' + Host.Linked.ChildNo.Value;
        Seen += '|' + Format(Host.Last()) + '|' + Log.Take() + '|' + Host.ParentNo.Value;
        Seen += '|' + Format(Host.First()) + '|' + Log.Take() + '|' + Host.ParentNo.Value + '|' + Host.Linked.ChildNo.Value;
        Host.Close();
        Seen += '|' + Format(Parent.Count());
        Error('new %1', Seen);
    end;

    [Test]
    procedure Card_TwoRowsNewLast()
    var
        Parent: Record "NB HM Parent";
        Host: TestPage "NB HM Card Host";
        Seen: Text;
    begin
        // Cell 39 on two host rows.
        Data.Seed(2, 2);
        Host.OpenNew();
        Seen := Log.Take() + '|' + Host.ParentNo.Value;
        Seen += '|' + Format(Host.Last()) + '|' + Log.Take() + '|' + Host.ParentNo.Value + '|' + Host.Linked.ChildNo.Value;
        Seen += '|' + Format(Host.Last()) + '|' + Log.Take() + '|' + Host.ParentNo.Value;
        Seen += '|' + Format(Host.First()) + '|' + Log.Take() + '|' + Host.ParentNo.Value + '|' + Host.Linked.ChildNo.Value;
        Host.Close();
        Seen += '|' + Format(Parent.Count());
        Error('new %1', Seen);
    end;
    [Test]
    procedure List_LinkedMissThenFreeGoToKey()
    var
        Host: TestPage "NB HM List Host";
        Seen: Text;
    begin
        // Cell 84 with the linked part's GoToKey onto a key it does not show.
        Data.Seed(3, 2);
        Host.OpenView();
        Log.Take();
        Seen := Format(Host.Linked.GoToKey(99)) + '|' + Format(Host.Free.GoToKey(2)) + '|' + Log.Take();
        Seen += '|' + Host.Linked.ChildNo.Value + '|' + Host.Free.FreeNo.Value;
        Error('gotokey %1', Seen);
    end;

    [Test]
    procedure List_FreeThenLinkedGoToKey()
    var
        Host: TestPage "NB HM List Host";
        Seen: Text;
    begin
        // Cell 84 with the free part moved before the linked part.
        Data.Seed(3, 2);
        Host.OpenView();
        Log.Take();
        Seen := Format(Host.Free.GoToKey(2)) + '|' + Format(Host.Linked.GoToKey(12)) + '|' + Log.Take();
        Seen += '|' + Host.Linked.ChildNo.Value + '|' + Host.Free.FreeNo.Value;
        Error('gotokey %1', Seen);
    end;

    [Test]
    procedure List_NewWriteExtraRowFirstFirst()
    var
        Parent: Record "NB HM Parent";
        Host: TestPage "NB HM List Host";
        Seen: Text;
    begin
        // Cell 51 with a fourth row stored before the first First and deleted before the second.
        Data.Seed(3, 2);
        Host.OpenNew();
        Log.Take();
        Host.ParentCode.SetValue('NEW');
        Seen := Log.Take();
        Parent.Init();
        Parent."Entry No." := 4;
        Parent.Insert();
        Seen += '|' + Format(Host.First()) + '|' + Log.Take() + '|' + Host.ParentNo.Value;
        Parent.Get(4);
        Parent.Delete();
        Seen += '|' + Format(Host.First()) + '|' + Log.Take() + '|' + Host.ParentNo.Value;
        Host.Close();
        Error('new %1|%2', Seen, Parent.Count());
    end;
    [Test]
    procedure List_NewBlankWriteFirstFirst()
    var
        Parent: Record "NB HM Parent";
        Host: TestPage "NB HM List Host";
        Seen: Text;
    begin
        // Cell 51 with a SetValue that writes the blank value the new row already held.
        Data.Seed(3, 2);
        Host.OpenNew();
        Log.Take();
        Host.ParentCode.SetValue('');
        Seen := Log.Take();
        Seen += '|' + Format(Host.First()) + '|' + Log.Take() + '|' + Host.ParentNo.Value;
        Seen += '|' + Format(Host.First()) + '|' + Log.Take() + '|' + Host.ParentNo.Value;
        Host.Close();
        Error('new %1|%2', Seen, Parent.Count());
    end;

    [Test]
    procedure List_NewBlankWriteClose()
    var
        Parent: Record "NB HM Parent";
        Host: TestPage "NB HM List Host";
        Seen: Text;
    begin
        // Cell 51's SetValue writing the blank value the new row already held, then Close.
        Data.Seed(3, 2);
        Host.OpenNew();
        Log.Take();
        Host.ParentCode.SetValue('');
        Seen := Log.Take();
        Host.Close();
        Error('new %1|%2', Seen, Parent.Count());
    end;
    [Test]
    procedure List_NewOptionWriteFirstFirst()
    var
        Parent: Record "NB HM Parent";
        Host: TestPage "NB HM List Host";
        Opt: Option A,B;
        Seen: Text;
    begin
        // Cell 51 with an Option argument to the SetValue.
        Data.Seed(3, 2);
        Opt := Opt::B;
        Host.OpenNew();
        Log.Take();
        Host.ParentCode.SetValue(Opt);
        Seen := Log.Take();
        Seen += '|' + Format(Host.First()) + '|' + Log.Take() + '|' + Host.ParentNo.Value + '|' + Host.ParentCode.Value;
        Seen += '|' + Format(Host.First()) + '|' + Log.Take() + '|' + Host.ParentNo.Value;
        Host.Close();
        Error('new %1|%2', Seen, Parent.Count());
    end;

    [Test]
    procedure List_NewDurationWriteFirstFirst()
    var
        Parent: Record "NB HM Parent";
        Host: TestPage "NB HM List Host";
        D: Duration;
        Seen: Text;
    begin
        // Cell 51 with a Duration argument to the SetValue.
        Data.Seed(3, 2);
        D := 5000;
        Host.OpenNew();
        Log.Take();
        Host.ParentCode.SetValue(D);
        Seen := Log.Take();
        Seen += '|' + Format(Host.First()) + '|' + Log.Take() + '|' + Host.ParentNo.Value + '|' + Host.ParentCode.Value;
        Seen += '|' + Format(Host.First()) + '|' + Log.Take() + '|' + Host.ParentNo.Value;
        Host.Close();
        Error('new %1|%2', Seen, Parent.Count());
    end;

    [Test]
    procedure List_NewNumberWriteFirstFirst()
    var
        Parent: Record "NB HM Parent";
        Host: TestPage "NB HM List Host";
        Seen: Text;
    begin
        // Cell 51 with an Integer argument to the SetValue.
        Data.Seed(3, 2);
        Host.OpenNew();
        Log.Take();
        Host.ParentCode.SetValue(5);
        Seen := Log.Take();
        Seen += '|' + Format(Host.First()) + '|' + Log.Take() + '|' + Host.ParentNo.Value + '|' + Host.ParentCode.Value;
        Seen += '|' + Format(Host.First()) + '|' + Log.Take() + '|' + Host.ParentNo.Value;
        Host.Close();
        Error('new %1|%2', Seen, Parent.Count());
    end;
    [Test]
    procedure List_GoToKeyRowAddedAtFirst()
    var
        Parent: Record "NB HM Parent";
        Host: TestPage "NB HM List Host";
        Seen: Text;
    begin
        // Cell 10 with a fourth row stored before the First (which is then not served) and deleted before the second GoToKey.
        Data.Seed(3, 2);
        Host.OpenView();
        Log.Take();
        Seen := Format(Host.GoToKey(1)) + '|' + Log.Take();
        Parent.Init();
        Parent."Entry No." := 4;
        Parent.Insert();
        Seen += '|' + Format(Host.First()) + '|' + Log.Take();
        Parent.Get(4);
        Parent.Delete();
        Seen += '|' + Format(Host.GoToKey(2)) + '|' + Log.Take() + '|' + Host.Linked.ChildNo.Value;
        Error('gotokey %1', Seen);
    end;
}

codeunit 62664 "NB HM Sub Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB HM Log";
        Data: Codeunit "NB HM Data";

    local procedure Expect(Observed: Text; Expected: Text)
    begin
        if Observed <> Expected then
            Error('observed %1, expected %2', Observed, Expected);
    end;

    // A part subscriber keeps main's answer (review of PR 10684, HIGH 1).

    [Test]
    procedure SubCard_NewLastStays()
    var
        Parent: Record "NB HM Parent";
        Host: TestPage "NB HM Sub Card";
        Seen: Text;
    begin
        // Cell 39 with a subscriber on the linked part.
        Data.Seed(3, 2);
        Host.OpenNew();
        Seen := Log.Take() + '|' + Host.ParentNo.Value;
        Seen += '|' + Format(Host.Last()) + '|' + Log.Take() + '|' + Host.ParentNo.Value + '|' + Host.Linked.ChildNo.Value;
        Seen += '|' + Format(Host.Last()) + '|' + Log.Take() + '|' + Host.ParentNo.Value;
        Seen += '|' + Format(Host.First()) + '|' + Log.Take() + '|' + Host.ParentNo.Value + '|' + Host.Linked.ChildNo.Value;
        Host.Close();
        Seen += '|' + Format(Parent.Count());
        Error('new %1', Seen);
    end;
}

codeunit 62665 "NB HM Held Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB HM Log";
        Data: Codeunit "NB HM Data";

    local procedure Expect(Observed: Text; Expected: Text)
    begin
        if Observed <> Expected then
            Error('observed %1, expected %2', Observed, Expected);
    end;

    // The rows a part holds left its view (review of PR 10684, HIGH 2).

    [Test]
    procedure List_RelinkedPartGoToKey()
    var
        Child: Record "NB HM Child";
        Host: TestPage "NB HM List Host";
        Seen: Text;
    begin
        // Cell 84 after the target row was relinked to another parent.
        Data.Seed(3, 2);
        Host.OpenView();
        Log.Take();
        Child.Get(12);
        Child."Parent Entry No." := 2;
        Child.Modify();
        Seen := Format(Host.Linked.GoToKey(12)) + '|' + Log.Take() + '|' + Host.Linked.ChildNo.Value;
        Seen += '|' + Format(Host.First()) + '|' + Log.Take() + '|' + Host.Linked.ChildNo.Value;
        Error('gotokey %1', Seen);
    end;
}

codeunit 62666 "NB HM Held Tests 2"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB HM Log";
        Data: Codeunit "NB HM Data";

    local procedure Expect(Observed: Text; Expected: Text)
    begin
        if Observed <> Expected then
            Error('observed %1, expected %2', Observed, Expected);
    end;

    // The rows a part holds left its view (review of PR 10684, HIGH 2).

    [Test]
    procedure List_DeletedPartGoToKey()
    var
        Child: Record "NB HM Child";
        Host: TestPage "NB HM List Host";
        Seen: Text;
    begin
        // Cell 84 after the target row was deleted.
        Data.Seed(3, 2);
        Host.OpenView();
        Log.Take();
        Child.Get(12);
        Child.Delete();
        Seen := Format(Host.Linked.GoToKey(12)) + '|' + Log.Take() + '|' + Host.Linked.ChildNo.Value;
        Seen += '|' + Format(Host.First()) + '|' + Log.Take() + '|' + Host.Linked.ChildNo.Value;
        Error('gotokey %1', Seen);
    end;
}

codeunit 62667 "NB HM Held Tests 3"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB HM Log";
        Data: Codeunit "NB HM Data";

    local procedure Expect(Observed: Text; Expected: Text)
    begin
        if Observed <> Expected then
            Error('observed %1, expected %2', Observed, Expected);
    end;

    // The rows a part holds left its view (review of PR 10684, HIGH 2).

    [Test]
    procedure List_ThirdChildPartGoToKey()
    var
        Child: Record "NB HM Child";
        Host: TestPage "NB HM List Host";
        Seen: Text;
    begin
        // Cell 84 after a third linked row was inserted.
        Data.Seed(3, 2);
        Host.OpenView();
        Log.Take();
        Child.Init();
        Child."Entry No." := 13;
        Child."Parent Entry No." := 1;
        Child.Insert();
        Seen := Format(Host.Linked.GoToKey(12)) + '|' + Log.Take() + '|' + Host.Linked.ChildNo.Value;
        Seen += '|' + Format(Host.First()) + '|' + Log.Take() + '|' + Host.Linked.ChildNo.Value;
        Error('gotokey %1', Seen);
    end;
}

codeunit 62668 "NB HM Blank Child Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB HM Log";
        Data: Codeunit "NB HM Data";

    // Main refuses this shape: a codeunit of its own, so no other test runs after the refusal.
    [Test]
    procedure Card_BlankChildrenNewLast()
    var
        Parent: Record "NB HM Parent";
        Child: Record "NB HM Child";
        Host: TestPage "NB HM Card Host";
        Seen: Text;
    begin
        // Cell 39 with a child row linked to the blank key.
        Data.Seed(3, 2);
        Child.Init();
        Child."Entry No." := 1;
        Child."Parent Entry No." := 0;
        Child.Insert();
        Host.OpenNew();
        Seen := Log.Take() + '|' + Host.ParentNo.Value;
        Seen += '|' + Format(Host.Last()) + '|' + Log.Take() + '|' + Host.ParentNo.Value + '|' + Host.Linked.ChildNo.Value;
        Seen += '|' + Format(Host.Last()) + '|' + Log.Take() + '|' + Host.ParentNo.Value;
        Seen += '|' + Format(Host.First()) + '|' + Log.Take() + '|' + Host.ParentNo.Value + '|' + Host.Linked.ChildNo.Value;
        Host.Close();
        Seen += '|' + Format(Parent.Count());
        Error('new %1', Seen);
    end;
}

codeunit 62669 "NB HM OpenNew Path Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB HM Log";
        Data: Codeunit "NB HM Data";

    // Cell 39 without the read of a part field (sanity check of PR 10684, MED 1); OpenNew keeps main's answer.
    [Test]
    procedure Card_NewLastLastFirstUnread()
    var
        Parent: Record "NB HM Parent";
        Host: TestPage "NB HM Card Host";
        Seen: Text;
    begin
        // Cell 39 without the read of a part field: OpenNew is not served, so the whole sequence keeps main's answer.
        Data.Seed(3, 2);
        Host.OpenNew();
        Log.Take();
        Seen := Format(Host.Last()) + '|' + Log.Take();
        Seen += '|' + Format(Host.Last()) + '|' + Log.Take();
        Seen += '|' + Format(Host.First()) + '|' + Log.Take() + '|' + Host.ParentNo.Value;
        Host.Close();
        Error('new %1|%2', Seen, Parent.Count());
    end;
}
