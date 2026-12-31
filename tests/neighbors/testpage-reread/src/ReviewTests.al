// Review round 1: the typed value saved through the table's modify code, View and Edit on lists with parts, modal and
// temporary lists, a card on a row in memory, and parts without rows. The expected orders are the measured cells named at
// each test.
codeunit 86656 "RW Review Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "RN Log";
        State: Text;
        ThenEdit: Boolean;
        Seen: Text;

    // A7_All without the global and database subscribers.
    [Test]
    procedure TypedValue_AllHooks_SavedBeforeAction()
    var
        Row: Record "RW Row";
        Typed: TestPage "RW Hook Card";
        Other: TestPage "RW Action Card";
    begin
        Row.DeleteAll();
        Row."No." := 'A';
        Row.Txt := 'a';
        Row.Insert();
        Typed.OpenEdit();
        Typed.GoToKey('A');
        Other.OpenEdit();
        Typed.Txt.SetValue('typed');
        Log.Take();
        Other.Ping.Invoke();
        Same('subBefore extBefore table(typed,a) ext extAfter subAfter ACTION(typed)', Log.Take());
        Typed.Close();
        Same('', Log.Take());
    end;

    // A_Modal_Kept, A_Open_LineChanged: the parts in the content area read after the list.
    [Test]
    procedure ListWithParts_View_ReadsContentParts()
    var
        P: TestPage "RW List With Parts";
    begin
        Rows();
        Line();
        P.OpenEdit();
        P.First();
        Log.Take();
        P.View().Invoke();
        Same('GA CA lines', Log.Take());
    end;

    // B7_TempList.
    [Test]
    procedure TempList_ViewThenEdit()
    var
        P: TestPage "RW Temp List";
    begin
        P.OpenEdit();
        P.First();
        Log.Take();
        P.View().Invoke();
        Same('GA CA', Log.Take());
        P.Edit().Invoke();
        Same('GA CA', Log.Take());
        Same('A', P."No.".Value);
    end;

    // C_List_View_Deleted.
    [Test]
    [HandlerFunctions('ListHandler')]
    procedure ModalList_ViewDeleted_MovesToNext()
    begin
        RunList('deleted', false, false);
        Same('GB GB CB|B', Seen);
    end;

    // C_List_Edit_Changed.
    [Test]
    [HandlerFunctions('ListHandler')]
    procedure ModalList_EditChanged_Reads()
    begin
        RunList('changed', false, true);
        Same('GA CA|A', Seen);
    end;

    // C_ListLookup_View_Deleted.
    [Test]
    [HandlerFunctions('ListHandler')]
    procedure LookupList_ViewDeleted_ReadsNothing()
    begin
        RunList('deleted', true, false);
        Same('|A', Seen);
    end;

    // C_ListLookup_Edit_Deleted.
    [Test]
    [HandlerFunctions('ListHandler')]
    procedure LookupList_EditDeleted_MovesToNext()
    begin
        RunList('deleted', true, true);
        Same('GB GB CB|B', Seen);
    end;

    // L01StoredSame_ChangedInView: Edit after View in LookupMode reads the row again.
    [Test]
    [HandlerFunctions('ListHandler')]
    procedure LookupList_EditChanged_Reads()
    begin
        RunList('changed', true, true);
        Same('GA CA|A', Seen);
    end;

    // D_CardFindFill_View, D_CardFindFill_Edit.
    [Test]
    procedure MemoryCard_ViewEdit_StaysOpen()
    var
        P: TestPage "RW Memory Card";
    begin
        Rows();
        P.OpenEdit();
        Log.Take();
        P.View().Invoke();
        Same('F(=) GM CM', Log.Take());
        P.Edit().Invoke();
        Same('F(=) GM CM', Log.Take());
        Same('memory', P.Txt.Value);
    end;

    // E_ExtOnly_Empty, F7_PageCardPart_Empty.
    [Test]
    procedure EmptyParts_ListPartOnly()
    var
        Lines: Record "RW Line";
        P: TestPage "RW Host";
    begin
        Rows();
        Lines.DeleteAll();
        P.OpenEdit();
        P.GoToKey('A');
        Log.Take();
        P.View().Invoke();
        Same('linesExt host', Log.Take());
    end;

    [ModalPageHandler]
    procedure ListHandler(var P: TestPage "RW Plain List")
    begin
        P.First();
        if ThenEdit then
            P.View().Invoke();
        Change();
        Log.Take();
        if ThenEdit then
            P.Edit().Invoke()
        else
            P.View().Invoke();
        Seen := Log.Take() + '|' + P."No.".Value;
    end;

    local procedure RunList(NewState: Text; Lookup: Boolean; Edit: Boolean)
    var
        P: Page "RW Plain List";
    begin
        Rows();
        State := NewState;
        ThenEdit := Edit;
        P.LookupMode(Lookup);
        P.RunModal();
    end;

    local procedure Change()
    var
        Row: Record "RN Row";
    begin
        Row.Get('A');
        if State = 'deleted' then
            Row.Delete()
        else begin
            Row.Txt := 'changed';
            Row.Modify();
        end;
    end;

    local procedure Rows()
    var
        Row: Record "RN Row";
    begin
        Row.DeleteAll();
        Row."No." := 'A';
        Row.Txt := 'a';
        Row.Insert();
        Row."No." := 'B';
        Row.Txt := 'b';
        Row.Insert();
    end;

    local procedure Line()
    var
        Lines: Record "RW Line";
    begin
        Lines.DeleteAll();
        Lines."No." := 'L';
        Lines.Insert();
    end;

    local procedure Same(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected [%1], got [%2]', Expected, Actual);
    end;
}
