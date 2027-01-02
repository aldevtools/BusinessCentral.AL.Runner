codeunit 62553 "NB FS Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB FS Log";
        Data: Codeunit "NB FS Data";

    local procedure NoPartRan(Entries: Text)
    begin
        if (StrPos(Entries, 'S.') > 0) or (StrPos(Entries, 'L.') > 0) or (StrPos(Entries, 'F.') > 0) then
            Error('a part ran: %1', Entries);
    end;

    local procedure ExpectRan(Entries: Text; Expected: Text)
    begin
        NoPartRan(Entries);
        if Entries <> Expected then
            Error('ran %1, expected %2', Entries, Expected);
    end;

    // Served: the shapes the probe measures. No part runs a trigger; the List host runs nothing, the Card host its own
    // OnAfterGetRecord and OnAfterGetCurrRecord.

    [Test]
    procedure List_FirstStays()
    var
        Host: TestPage "NB FS List";
    begin
        Data.Seed();
        Host.OpenView();
        Log.Take();
        Host.First();
        ExpectRan(Log.Take(), '');
    end;

    [Test]
    procedure Card_FirstStays()
    var
        Host: TestPage "NB FS Card";
    begin
        Data.Seed();
        Host.OpenView();
        Log.Take();
        Host.First();
        ExpectRan(Log.Take(), 'H.AGR1;H.AGCR1;');
    end;

    [Test]
    procedure NoPageType_FirstStays()
    var
        Host: TestPage "NB FS Default Card";
    begin
        Data.Seed();
        Host.OpenView();
        Log.Take();
        Host.First();
        ExpectRan(Log.Take(), 'H.AGR1;H.AGCR1;');
    end;

    [Test]
    procedure List_LastStays()
    var
        Host: TestPage "NB FS List";
    begin
        Data.Seed();
        Host.OpenView();
        Host.Last();
        Log.Take();
        Host.Last();
        ExpectRan(Log.Take(), '');
    end;

    [Test]
    procedure List_PartMovedThenFirstStays()
    var
        Host: TestPage "NB FS List";
    begin
        Data.Seed();
        Host.OpenView();
        Host.Lines.Next();
        Log.Take();
        Host.First();
        NoPartRan(Log.Take());
        if Host.Lines.ChildNo.Value <> '12' then
            Error('the part left its row: %1', Host.Lines.ChildNo.Value);
    end;

    [Test]
    procedure CodelessPartMoved_FirstStays()
    var
        Host: TestPage "NB FS Plain Lines List";
    begin
        Data.Seed();
        Host.OpenView();
        Host.Lines.Next();
        Host.First();
        if Host.Lines.ChildNo.Value <> '12' then
            Error('the part left its row: %1', Host.Lines.ChildNo.Value);
    end;

    [Test]
    procedure CodelessParts_FirstStays()
    var
        Host: TestPage "NB FS Plain Lines List";
    begin
        Data.Seed();
        Host.OpenView();
        Host.First();
        if Host.Lines.ChildNo.Value <> '11' then
            Error('the part left its row: %1', Host.Lines.ChildNo.Value);
    end;

    [Test]
    procedure ExtensionPart_FirstStays()
    var
        Host: TestPage "NB FS Code Lines List";
    begin
        Data.Seed();
        Host.OpenView();
        Log.Take();
        Host.First();
        ExpectRan(Log.Take(), '');
    end;

    [Test]
    procedure SubscriberPart_FirstStays()
    var
        Host: TestPage "NB FS Sub Lines List";
    begin
        Data.Seed();
        Host.OpenView();
        Log.Take();
        Host.First();
        ExpectRan(Log.Take(), '');
    end;

    [Test]
    procedure LeftOutPart_FirstStays()
    var
        Host: TestPage "NB FS Left Out List";
    begin
        Data.Seed();
        Host.OpenView();
        Log.Take();
        Host.First();
        ExpectRan(Log.Take(), '');
    end;

    [Test]
    procedure Document_EditPartBackFirstStays()
    var
        Host: TestPage "NB FS Document";
    begin
        // Not measured (a part moved with Next and Previous on a Document opened with OpenEdit), but the part is back on its
        // first row, so main's re-read moves no part.
        Data.Seed();
        Host.OpenEdit();
        Host.Lines.Next();
        Host.Lines.Previous();
        Host.First();
        if Host.Lines.ChildNo.Value <> '11' then
            Error('the part left its row: %1', Host.Lines.ChildNo.Value);
    end;

    [Test]
    procedure Card_ChangedNameFirst()
    var
        Parent: Record "NB FS Parent";
        Host: TestPage "NB FS Code Card";
    begin
        Data.Seed();
        Host.OpenEdit();
        Host.Name.SetValue('Changed');
        Log.Take();
        Host.First();
        ExpectRan(Log.Take(), 'H.AGR1;H.AGCR1;');
        Parent.Get(1);
        if Parent.Name <> 'Changed' then
            Error('the First did not save the row: %1', Parent.Name);
    end;

    [Test]
    procedure Document_ChangedNameFirst()
    var
        Parent: Record "NB FS Parent";
        Host: TestPage "NB FS Document";
    begin
        // FirstStayParts.al FSP_Doc_DirtyFirst `first2 log`, `stored code` NEW: the Document host saves the row.
        Data.Seed();
        Host.OpenEdit();
        Host.First();
        Host.Name.SetValue('Changed');
        Log.Take();
        Host.First();
        ExpectRan(Log.Take(), 'H.AGR1;H.AGCR1;');
        Parent.Get(1);
        if Parent.Name <> 'Changed' then
            Error('the First did not save the row: %1', Parent.Name);
    end;

    [Test]
    procedure Document_OpenEditFirst()
    var
        Host: TestPage "NB FS Document";
    begin
        // FirstStayParts.al FSP_Doc_DirtyFirst `first log`.
        Data.Seed();
        Host.OpenEdit();
        Log.Take();
        Host.First();
        ExpectRan(Log.Take(), 'H.AGR1;H.AGCR1;');
    end;

    [Test]
    procedure ClosedWorksheet_LastStays()
    var
        Host: TestPage "NB FS Closed Worksheet";
    begin
        // FirstStayParts.al FSP_WksNoInsert_LastStays `last2 log` empty: no new line, so it runs nothing, like a List.
        Data.Seed();
        Host.OpenView();
        Host.Last();
        Log.Take();
        Host.Last();
        ExpectRan(Log.Take(), '');
    end;

    [Test]
    procedure Card_NextFirstThenFirst()
    var
        Host: TestPage "NB FS Card";
    begin
        // FirstStayParts.al FSP_CardWide_NextFirst `first2 log` H.AGR1;H.AGCR1; (that cell refuses at its Next on a
        // const-linked part, al-runner issue 10404).
        Data.Seed();
        Host.OpenView();
        Host.Next();
        Host.First();
        Log.Take();
        Host.First();
        ExpectRan(Log.Take(), 'H.AGR1;H.AGCR1;');
    end;

    // Not measured: these stays run main's way, and read nothing the parts ran.

    [Test]
    procedure Card_ViewChangedNameFirst()
    var
        Host: TestPage "NB FS Code Card";
    begin
        Data.Seed();
        Host.OpenView();
        Host.Name.SetValue('Changed');
        Log.Take();
        Host.First();
    end;

    [Test]
    procedure ClosedWorksheet_EditLastStays()
    var
        Host: TestPage "NB FS Closed Worksheet";
    begin
        Data.Seed();
        Host.OpenEdit();
        Host.Last();
        Log.Take();
        Host.Last();
    end;

    [Test]
    procedure FilterLink_FirstStays()
    var
        Host: TestPage "NB FS Filter Link List";
    begin
        Data.Seed();
        Host.OpenView();
        Log.Take();
        Host.First();
    end;

    [Test]
    procedure FindPart_FirstStays()
    var
        Host: TestPage "NB FS Find Part List";
    begin
        Data.Seed();
        Host.OpenView();
        Log.Take();
        Host.First();
    end;

    [Test]
    procedure LinkValueChange_FirstStays()
    var
        Host: TestPage "NB FS Link Change Card";
    begin
        Data.Seed();
        Host.OpenView();
        Log.Take();
        Host.First();
    end;

    [Test]
    procedure PartFiltered_FirstStays()
    var
        Host: TestPage "NB FS List";
    begin
        Data.Seed();
        Host.OpenView();
        Host.Lines.Filter.SetFilter("Entry No.", '12');
        Log.Take();
        Host.First();
    end;

    [Test]
    procedure Card_ChangedLinkFirst()
    var
        Host: TestPage "NB FS Code Card";
    begin
        Data.Seed();
        Host.OpenEdit();
        Host.ParentCode.SetValue('C11');
        Log.Take();
        Host.First();
    end;

    [Test]
    procedure Card_ChangedKeyFirst()
    var
        Host: TestPage "NB FS Code Card";
    begin
        // Row 2 retyped to the key of row 1, where First lands.
        Data.Seed();
        Host.OpenEdit();
        Host.Next();
        Host.ParentNo.SetValue(1);
        Log.Take();
        Host.First();
    end;

    [Test]
    procedure HostUpdates_FirstStays()
    var
        Host: TestPage "NB FS Update Card";
    begin
        Data.Seed();
        Host.OpenView();
        Log.Arm();
        Log.Take();
        Host.First();
    end;

    [Test]
    procedure HostUpdatesPart_FirstStays()
    var
        Host: TestPage "NB FS Part Update Card";
    begin
        Data.Seed();
        Host.OpenView();
        Log.Arm();
        Log.Take();
        Host.First();
    end;

    [Test]
    procedure ListEdit_LastStays()
    var
        Host: TestPage "NB FS List";
    begin
        Data.Seed();
        Host.OpenEdit();
        Host.Last();
        Log.Take();
        Host.Last();
    end;

    [Test]
    procedure TrappedList_FirstStays()
    var
        Host: TestPage "NB FS List";
    begin
        Data.Seed();
        Host.Trap();
        Page.Run(Page::"NB FS List");
        Log.Take();
        Host.First();
    end;

    [Test]
    procedure NewRow_FirstStays()
    var
        Parent: Record "NB FS Parent";
        Host: TestPage "NB FS List Type Part Host";
    begin
        // A new line whose blank key equals that of the first stored row.
        Data.Seed();
        Parent.Init();
        Parent."Entry No." := 0;
        Parent.Insert();
        Host.OpenEdit();
        Host.New();
        Log.Take();
        Host.First();
    end;

    [Test]
    procedure PartListType_FirstStays()
    var
        Host: TestPage "NB FS List Type Part Host";
    begin
        Data.Seed();
        Host.OpenView();
        Log.Take();
        Host.First();
    end;

    [Test]
    procedure PartChangedValue_FirstStays()
    var
        Host: TestPage "NB FS List";
    begin
        Data.Seed();
        Host.OpenEdit();
        Host.Lines.ChildCode.SetValue('X');
        Log.Take();
        Host.First();
    end;

    [Test]
    procedure PartNewLine_FirstStays()
    var
        Host: TestPage "NB FS List";
    begin
        // FirstStayParts.al FSP_List_PartNewFirst `first log` empty, `first linked` 0: the part stays on its new line.
        Data.Seed();
        Host.OpenEdit();
        Host.Lines.New();
        Log.Take();
        Host.First();
        NoPartRan(Log.Take());
        if Host.Lines.ChildNo.Value <> '0' then
            Error('the part left its new line: %1', Host.Lines.ChildNo.Value);
    end;

    [Test]
    procedure Card_PartNewLineFirst()
    var
        Host: TestPage "NB FS Card";
    begin
        // FirstStayParts.al FSP_Card_PartNewFirst `first log` H.AGR1;H.AGCR1;, `first linked` 0.
        Data.Seed();
        Host.OpenEdit();
        Host.Lines.New();
        Log.Take();
        Host.First();
        ExpectRan(Log.Take(), 'H.AGR1;H.AGCR1;');
        if Host.Lines.ChildNo.Value <> '0' then
            Error('the part left its new line: %1', Host.Lines.ChildNo.Value);
    end;

    [Test]
    procedure Provider_FirstStays()
    var
        Host: TestPage "NB FS Provider List";
    begin
        Data.Seed();
        Host.OpenView();
        Log.Take();
        Host.First();
    end;

    [Test]
    procedure PartWaitsRefresh_FirstStays()
    var
        Host: TestPage "NB FS Ping Card";
    begin
        Data.Seed();
        Host.OpenView();
        Log.Take();
        Host.First();
    end;

    [Test]
    procedure Card_FirstThenLastStays()
    var
        Host: TestPage "NB FS Card";
    begin
        // FirstStayParts.al FSP_Card_SingleRow `last ok` Yes, `last log` H.AGR1;H.AGCR1;.
        Data.Seed();
        Data.KeepFirstParent();
        Host.OpenView();
        Host.First();
        Log.Take();
        if not Host.Last() then
            Error('Last after First answered No');
        ExpectRan(Log.Take(), 'H.AGR1;H.AGCR1;');
    end;

    [Test]
    procedure NoPageType_FirstThenLastStays()
    var
        Host: TestPage "NB FS Default Card";
    begin
        // FirstStayParts.al FSP_NoType_SingleRow `last ok` Yes, `last log` H.AGR1;H.AGCR1;.
        Data.Seed();
        Data.KeepFirstParent();
        Host.OpenView();
        Host.First();
        Log.Take();
        if not Host.Last() then
            Error('Last after First answered No');
        ExpectRan(Log.Take(), 'H.AGR1;H.AGCR1;');
    end;

    [Test]
    procedure Card_SingleRowLast()
    var
        Host: TestPage "NB FS Card";
    begin
        // FirstStayParts.al FSP_Card_EditSingleRowLast `last ok` Yes, `last log` H.AGR1;H.AGCR1;.
        Data.Seed();
        Data.KeepFirstParent();
        Host.OpenEdit();
        Log.Take();
        if not Host.Last() then
            Error('Last answered No');
        ExpectRan(Log.Take(), 'H.AGR1;H.AGCR1;');
    end;

    [Test]
    procedure DefaultCard_SingleRowLast()
    var
        Host: TestPage "NB FS Default Card";
    begin
        // FirstStayParts.al FSP_NoType_SingleRowLast `last ok` Yes, `last log` H.AGR1;H.AGCR1;.
        Data.Seed();
        Data.KeepFirstParent();
        Host.OpenView();
        Log.Take();
        if not Host.Last() then
            Error('Last answered No');
        ExpectRan(Log.Take(), 'H.AGR1;H.AGCR1;');
    end;

    [Test]
    procedure List_SingleRowLast()
    var
        Host: TestPage "NB FS List";
    begin
        // FirstStayParts.al FSP_List_SingleRowLast `last ok` Yes, `last log` empty.
        Data.Seed();
        Data.KeepFirstParent();
        Host.OpenView();
        Log.Take();
        if not Host.Last() then
            Error('Last answered No');
        ExpectRan(Log.Take(), '');
    end;

    [Test]
    procedure EmptyPartNew_FirstStays()
    var
        Host: TestPage "NB FS List";
    begin
        // Not measured: a part whose view holds no row stays on its new line through main's re-read, so it runs main's way.
        Data.Seed();
        Data.EmptyFirstParent();
        Host.OpenEdit();
        Host.Lines.New();
        Host.First();
        if Host.Lines.ChildNo.Value <> '0' then
            Error('the part left its new line: %1', Host.Lines.ChildNo.Value);
    end;

    [Test]
    procedure Card_EmptyPartNewFirst()
    var
        Host: TestPage "NB FS Card";
    begin
        // Not measured: a part whose view holds no row stays on its new line through main's re-read, so it runs main's way.
        Data.Seed();
        Data.EmptyFirstParent();
        Host.OpenEdit();
        Host.Lines.New();
        Host.First();
        if Host.Lines.ChildNo.Value <> '0' then
            Error('the part left its new line: %1', Host.Lines.ChildNo.Value);
    end;

    // Served with BC's host answer, which the host's own move does not give (a Last after a Last on a Card host, a Last on
    // a Worksheet host or a List host opened with OpenEdit, a First after a SetValue on a List or Worksheet host), each
    // asserting BC's result, which main does not give; and stays no cell measures after the test moved a part off its first
    // row, which keep main's re-read, each asserting the row BC keeps, which main does not give either.

    [Test]
    procedure Card_LastStays()
    var
        Host: TestPage "NB FS Card";
    begin
        // FirstStayParts.al FSP_Card_LastStays `last2 ok` No.
        Data.Seed();
        Host.OpenView();
        Host.Last();
        if Host.Last() then
            Error('a second Last answered Yes');
    end;

    [Test]
    procedure Worksheet_LastStays()
    var
        Host: TestPage "NB FS Worksheet";
    begin
        // FirstStayParts.al FSP_Wks_LastStays `last2 log`: only host triggers.
        Data.Seed();
        Host.OpenView();
        Host.Last();
        Log.Take();
        Host.Last();
        NoPartRan(Log.Take());
    end;

    [Test]
    procedure List_ChangedRowFirst()
    var
        Parent: Record "NB FS Parent";
        Host: TestPage "NB FS List";
    begin
        // FirstStayParts.al FSP_List_DirtyFirst `first log` empty, `stored code` P1: the List host does not save the row.
        Data.Seed();
        Host.OpenEdit();
        Host.Name.SetValue('Changed');
        Log.Take();
        Host.First();
        NoPartRan(Log.Take());
        Parent.Get(1);
        if Parent.Name = 'Changed' then
            Error('the First saved the row');
    end;

    [Test]
    procedure Worksheet_ChangedRowFirst()
    var
        Parent: Record "NB FS Parent";
        Host: TestPage "NB FS Worksheet";
    begin
        // FirstStayParts.al FSP_Wks_DirtyFirst `first2 log` empty, `stored code` P1: the Worksheet host does not save the row.
        Data.Seed();
        Host.OpenEdit();
        Host.First();
        Host.Name.SetValue('Changed');
        Log.Take();
        Host.First();
        NoPartRan(Log.Take());
        Parent.Get(1);
        if Parent.Name = 'Changed' then
            Error('the First saved the row');
    end;

    [Test]
    procedure Card_EditLastStays()
    var
        Host: TestPage "NB FS Card";
    begin
        // FirstStayParts.al FSP_Card_EditLastStays `last2 ok` No.
        Data.Seed();
        Host.OpenEdit();
        Host.Last();
        if Host.Last() then
            Error('a second Last answered Yes');
    end;

    [Test]
    procedure CodelessCard_LastStays()
    var
        Host: TestPage "NB FS Plain Card";
    begin
        // FirstStayParts.al FSP_Card_LastStays `last2 ok` No: the host's answer, whatever its parts run.
        Data.Seed();
        Host.OpenView();
        Host.Last();
        if Host.Last() then
            Error('a second Last answered Yes');
    end;

    [Test]
    procedure NoPageType_LastStays()
    var
        Host: TestPage "NB FS Default Card";
    begin
        // FirstStayParts.al FSP_NoType_LastStays `last2 ok` No.
        Data.Seed();
        Host.OpenView();
        Host.Last();
        if Host.Last() then
            Error('a second Last answered Yes');
    end;

    [Test]
    procedure CodelessPartLast_FirstStays()
    var
        Host: TestPage "NB FS Plain Lines List";
    begin
        Data.Seed();
        Host.OpenView();
        Host.Lines.Last();
        Host.First();
        if Host.Lines.ChildNo.Value <> '12' then
            Error('the part left its row: %1', Host.Lines.ChildNo.Value);
    end;

    [Test]
    [HandlerFunctions('PickSecondParent')]
    procedure HostFollowedPart_FirstStays()
    var
        Host: TestPage "NB FS Follow List";
    begin
        Data.Seed();
        Host.OpenEdit();
        Host.PickedNo.Lookup();
        Host.Other.Next();
        Log.Take();
        Host.First();
        NoPartRan(Log.Take());
    end;

    [Test]
    procedure Document_OpenEditPartMovedFirst()
    var
        Host: TestPage "NB FS Document";
    begin
        Data.Seed();
        Host.OpenEdit();
        Host.Lines.Next();
        Host.First();
        if Host.Lines.ChildNo.Value <> '12' then
            Error('the part left its row: %1', Host.Lines.ChildNo.Value);
    end;

    [Test]
    procedure Document_PartNewLineFirst()
    var
        Host: TestPage "NB FS Document";
    begin
        // Not measured on a Document host (FirstStayParts.al measures a part's New on the List and the Card host): the part
        // stands on its new line, which main's re-read would leave.
        Data.Seed();
        Host.OpenEdit();
        Host.Lines.New();
        Host.First();
        if Host.Lines.ChildNo.Value <> '0' then
            Error('the part left its new line: %1', Host.Lines.ChildNo.Value);
    end;

    [Test]
    procedure CardPart_NewLineFirst()
    var
        Host: TestPage "NB FS Card Part List";
    begin
        // Not measured (FirstStayParts.al measures one New on a linked ListPart without OnNewRecord): the part stands on
        // its new line, which main's re-read would leave.
        Data.Seed();
        Host.OpenEdit();
        Host.Lines.New();
        Host.First();
        if Host.Lines.ChildNo.Value <> '0' then
            Error('the part left its new line: %1', Host.Lines.ChildNo.Value);
    end;

    [Test]
    procedure NewRecordPart_NewLineFirst()
    var
        Host: TestPage "NB FS New Lines List";
    begin
        // Not measured (FirstStayParts.al measures one New on a linked ListPart without OnNewRecord): the part stands on
        // its new line, which main's re-read would leave.
        Data.Seed();
        Host.OpenEdit();
        Host.Lines.New();
        Host.First();
        if Host.Lines.ChildNo.Value <> '0' then
            Error('the part left its new line: %1', Host.Lines.ChildNo.Value);
    end;

    [Test]
    procedure FreePart_NewLineFirst()
    var
        Host: TestPage "NB FS Free Lines List";
    begin
        // Not measured (FirstStayParts.al measures one New on a linked ListPart without OnNewRecord): the part stands on
        // its new line, which main's re-read would leave.
        Data.Seed();
        Host.OpenEdit();
        Host.Lines.New();
        Host.First();
        if Host.Lines.ChildNo.Value <> '0' then
            Error('the part left its new line: %1', Host.Lines.ChildNo.Value);
    end;

    [Test]
    procedure PartNextNew_FirstStays()
    var
        Host: TestPage "NB FS List";
    begin
        // Not measured (FirstStayParts.al measures one New on a linked ListPart without OnNewRecord): the part stands on
        // its new line, which main's re-read would leave.
        Data.Seed();
        Host.OpenEdit();
        Host.Lines.Next();
        Host.Lines.New();
        Host.First();
        if Host.Lines.ChildNo.Value <> '0' then
            Error('the part left its new line: %1', Host.Lines.ChildNo.Value);
    end;

    [Test]
    procedure Worksheet_SingleRowLast()
    var
        Host: TestPage "NB FS Worksheet";
    begin
        // FirstStayParts.al FSP_Wks_SingleRowLast `last log` H.AGCR0;H.AGR1;H.AGR1;H.AGCR1;: through a new line, and no part
        // runs. This host declares no trigger, so only the parts could log, and they run nothing.
        Data.Seed();
        Data.KeepFirstParent();
        Host.OpenView();
        Log.Take();
        if not Host.Last() then
            Error('Last answered No');
        ExpectRan(Log.Take(), '');
    end;

    [Test]
    procedure ListEdit_SingleRowLast()
    var
        Host: TestPage "NB FS List";
    begin
        // FirstStayParts.al FSP_List_EditSingleRowLast `last log` H.AGCR0;H.AGR1;H.AGR1;H.AGCR1;: through a new line.
        Data.Seed();
        Data.KeepFirstParent();
        Host.OpenEdit();
        Log.Take();
        if not Host.Last() then
            Error('Last answered No');
        ExpectRan(Log.Take(), 'H.AGCR0;H.AGR1;H.AGR1;H.AGCR1;');
    end;

    [ModalPageHandler]
    procedure PickSecondParent(var Lookup: TestPage "NB FS Parent Lookup")
    begin
        Lookup.GoToKey(2);
        Lookup.OK().Invoke();
    end;
}

codeunit 62554 "NB FS Report Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB FS Log";
        Data: Codeunit "NB FS Data";

    // Unchanged: the shapes beside a stay. Each reports its log, so any change shows as another message.

    [Test]
    procedure Report_List_FirstMoves()
    var
        Host: TestPage "NB FS List";
    begin
        Data.Seed();
        Host.OpenView();
        Host.Next();
        Log.Take();
        Host.First();
        Error('log: %1', Log.Take());
    end;

    [Test]
    procedure Report_List_GoToKeyStays()
    var
        Host: TestPage "NB FS List";
    begin
        Data.Seed();
        Host.OpenView();
        Log.Take();
        Host.GoToKey(1);
        Error('log: %1', Log.Take());
    end;

    [Test]
    procedure Report_PlainList_FirstStays()
    var
        Host: TestPage "NB FS Plain List";
    begin
        Data.Seed();
        Host.OpenView();
        Log.Take();
        Host.First();
        Error('log: %1', Log.Take());
    end;

    [Test]
    procedure Report_PartOwnFirst()
    var
        Host: TestPage "NB FS List";
    begin
        Data.Seed();
        Host.OpenView();
        Host.Lines.Next();
        Log.Take();
        Host.Lines.First();
        Error('log: %1', Log.Take());
    end;

    [Test]
    procedure Report_ShutWorksheet_LastStays()
    var
        Host: TestPage "NB FS Shut Worksheet";
    begin
        Data.Seed();
        Host.OpenView();
        Host.Last();
        Log.Take();
        Host.Last();
        Error('log: %1', Log.Take());
    end;

    [Test]
    procedure Report_ReadOnlyWorksheet_FirstStays()
    var
        Host: TestPage "NB FS ReadOnly Worksheet";
    begin
        Data.Seed();
        Host.OpenView();
        Log.Take();
        Host.First();
        Error('log: %1', Log.Take());
    end;

    [Test]
    procedure Report_LockedCard_FirstStays()
    var
        Host: TestPage "NB FS Locked Card";
    begin
        Data.Seed();
        Host.OpenView();
        Log.Take();
        Host.First();
        Error('log: %1', Log.Take());
    end;

    [Test]
    procedure Report_CodelessCard_SingleRowLast()
    var
        Host: TestPage "NB FS Plain Card";
    begin
        Data.Seed();
        Data.KeepFirstParent();
        Host.OpenView();
        Log.Take();
        Error('last: %1 log: %2', Format(Host.Last()), Log.Take());
    end;

    [Test]
    procedure Report_CodelessCard_SingleRowEditLast()
    var
        Host: TestPage "NB FS Plain Card";
    begin
        Data.Seed();
        Data.KeepFirstParent();
        Host.OpenEdit();
        Log.Take();
        Error('last: %1 log: %2', Format(Host.Last()), Log.Take());
    end;

    [Test]
    procedure Report_Document_EditFirstThenLast()
    var
        Host: TestPage "NB FS Document";
    begin
        Data.Seed();
        Data.KeepFirstParent();
        Host.OpenEdit();
        Host.First();
        Log.Take();
        Error('last: %1 log: %2', Format(Host.Last()), Log.Take());
    end;

    [Test]
    procedure Report_List_EditFirstThenFirst()
    var
        Host: TestPage "NB FS List";
    begin
        Data.Seed();
        Host.OpenEdit();
        Host.First();
        Log.Take();
        Host.First();
        Error('log: %1', Log.Take());
    end;

    [Test]
    procedure Report_Card_LastThenFirst()
    var
        Host: TestPage "NB FS Card";
    begin
        Data.Seed();
        Data.KeepFirstParent();
        Host.OpenView();
        Host.Last();
        Log.Take();
        Host.First();
        Error('log: %1', Log.Take());
    end;

    [Test]
    procedure Report_Document_NextPrevFirst()
    var
        Host: TestPage "NB FS Document";
    begin
        Data.Seed();
        Host.OpenView();
        Host.Next();
        Host.Previous();
        Log.Take();
        Host.First();
        Error('log: %1', Log.Take());
    end;

    [Test]
    procedure Report_LastCard_FirstCallLast()
    var
        Host: TestPage "NB FS Last Card";
    begin
        Data.Seed();
        Host.OpenView();
        Log.Take();
        Error('row: %1 last: %2 log: %3', Host.ParentNo.Value, Format(Host.Last()), Log.Take());
    end;

    [Test]
    procedure Report_List_PreviousFirst()
    var
        Host: TestPage "NB FS List";
    begin
        Data.Seed();
        Host.OpenView();
        Host.Previous();
        Log.Take();
        Host.First();
        Error('log: %1', Log.Take());
    end;

    [Test]
    procedure Report_Card_GoToRecordFirst()
    var
        Parent: Record "NB FS Parent";
        Host: TestPage "NB FS Card";
    begin
        Data.Seed();
        Parent.Get(1);
        Host.OpenView();
        Host.GoToRecord(Parent);
        Log.Take();
        Host.First();
        Error('log: %1', Log.Take());
    end;

    [Test]
    procedure Report_CodeCard_NextPrevSetValueFirst()
    var
        Host: TestPage "NB FS Code Card";
    begin
        Data.Seed();
        Host.OpenEdit();
        Host.Next();
        Host.Previous();
        Host.Name.SetValue('Changed');
        Log.Take();
        Host.First();
        Error('log: %1', Log.Take());
    end;

    [Test]
    procedure Report_LastCard_MovedFirstThenFirst()
    var
        Host: TestPage "NB FS Last Card";
    begin
        // Not measured: the earlier First moved the host (FirstStayParts.al measures a First after a First that stayed).
        Data.Seed();
        Host.OpenView();
        Host.First();
        Log.Take();
        Host.First();
        Error('log: %1', Log.Take());
    end;

    [Test]
    procedure Report_List_SingleRowNextPrevFirst()
    var
        Host: TestPage "NB FS List";
    begin
        // Not measured: one row, so Next and Previous answer No (the cells measure them on two, three and ten rows).
        Data.Seed();
        Data.KeepFirstParent();
        Host.OpenView();
        Host.Next();
        Host.Previous();
        Log.Take();
        Host.First();
        Error('log: %1', Log.Take());
    end;

    [Test]
    procedure Report_List_SingleRowNextFirstFirst()
    var
        Host: TestPage "NB FS List";
    begin
        // Not measured: one row, so the Next answers No (the cells measure Next, First, First on two, three and ten rows).
        Data.Seed();
        Data.KeepFirstParent();
        Host.OpenView();
        Host.Next();
        Host.First();
        Log.Take();
        Host.First();
        Error('log: %1', Log.Take());
    end;

    [Test]
    procedure Report_Document_PartLastFirst()
    var
        Host: TestPage "NB FS Document";
    begin
        // Not measured: a part moved with Last before the host's First on a Document host (the cells measure the List and
        // the Card host).
        Data.Seed();
        Host.OpenView();
        Host.Lines.Last();
        Log.Take();
        Host.First();
        Error('part: %1 log: %2', Host.Lines.ChildNo.Value, Log.Take());
    end;

    [Test]
    procedure Report_List_EditPartLastFirst()
    var
        Host: TestPage "NB FS List";
    begin
        // Not measured: a part moved with Last before the host's First on a host opened with OpenEdit (the cells open it with
        // OpenView).
        Data.Seed();
        Host.OpenEdit();
        Host.Lines.Last();
        Log.Take();
        Host.First();
        Error('part: %1 log: %2', Host.Lines.ChildNo.Value, Log.Take());
    end;

    [Test]
    procedure Report_List_PartLastPreviousFirst()
    var
        Host: TestPage "NB FS List";
    begin
        // Not measured: a part moved with two different calls (the cells move each part with one).
        Data.Seed();
        Host.OpenView();
        Host.Lines.Last();
        Host.Lines.Previous();
        Log.Take();
        Host.First();
        Error('part: %1 log: %2', Host.Lines.ChildNo.Value, Log.Take());
    end;

    [Test]
    procedure Report_Worksheet_EditSetValueFirst()
    var
        Host: TestPage "NB FS Worksheet";
    begin
        // Not measured: a SetValue as the only call before First on a Worksheet host (the cells have a First before it).
        Data.Seed();
        Host.OpenEdit();
        Host.Name.SetValue('Changed');
        Log.Take();
        Error('first: %1 name: %2 log: %3', Format(Host.First()), Host.Name.Value, Log.Take());
    end;

    [Test]
    procedure Report_Worksheet_EditFirstThenLast()
    var
        Host: TestPage "NB FS Worksheet";
    begin
        // Not measured: Last after a First on a one-row Worksheet host opened with OpenEdit (the cells open it with OpenView).
        Data.Seed();
        Data.KeepFirstParent();
        Host.OpenEdit();
        Host.First();
        Log.Take();
        Error('last: %1 log: %2', Format(Host.Last()), Log.Take());
    end;

    [Test]
    procedure Report_FindCard_LastStays()
    var
        Host: TestPage "NB FS Find Card";
    begin
        // Not measured: a Last after a Last on a Card host that finds its own rows (the cells' hosts declare no OnFindRecord).
        Data.Seed();
        Host.OpenView();
        Host.Last();
        Log.Take();
        Error('last: %1 log: %2', Format(Host.Last()), Log.Take());
    end;

    [Test]
    procedure Report_FindCard_FirstStays()
    var
        Host: TestPage "NB FS Find Card";
    begin
        // Not measured: a First as the first call on a Card host that finds its own rows.
        Data.Seed();
        Host.OpenView();
        Log.Take();
        Host.First();
        Error('log: %1', Log.Take());
    end;

    [Test]
    procedure Report_CardPart_LastFirst()
    var
        Host: TestPage "NB FS Card Part List";
    begin
        // Not measured: a CardPart moved with Last before the host's First (the cells move ListParts).
        Data.Seed();
        Host.OpenView();
        Host.Lines.Last();
        Log.Take();
        Host.First();
        Error('part: %1 log: %2', Host.Lines.ChildNo.Value, Log.Take());
    end;

    [Test]
    procedure Report_TwoParts_LastGoToKeyFirst()
    var
        Host: TestPage "NB FS Two Lines List";
    begin
        // Not measured: two parts moved with two different calls (the cells move each part with the same one).
        Data.Seed();
        Host.OpenView();
        Host.Lines.Last();
        Host.Free.GoToKey(12);
        Log.Take();
        Host.First();
        Error('lines: %1 free: %2 log: %3', Host.Lines.ChildNo.Value, Host.Free.ChildNo.Value, Log.Take());
    end;
}
