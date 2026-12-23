// Each test opens and closes its page once first, as the probe's cells do (corpus PR 2044), then checks the Which of the
// open's first OnFindRecord. The measured shapes (`_Measured`, and `_Served` of al-runner issue 11156) expect BC's `=>`; every
// other neighbor expects main's answer.
codeunit 79620 "NB OFR Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB OFR Log";
        Mode: Option FirstRow,SecondRow,Filtered,OtherKey,GetFirst,FilteredByName,OneRowNoFind,OneRowFindFirst,ReverseNoFind,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared,AssignNo,InitOnly,FieldDescending,KeyDescending,CopyNoShare,AssignFlowField,AssignFlowFilter,AssignSystemId,StaleRowVersion,AssignRowVersion,CopyNoShareAssignVersion,CopyNoShareSourceAssigned,CopyNoShareSourceStale,CopyNoShareSourceStoredVersion,CopyNoShareOwnModified,CopyNoShareReassign,CopyNoShareReadAssign,CopyNoShareAssignBack,CopyNoShareValidate,CopyNoShareCalcFields,AssignTwoFields,AssignName,AssignCodeFlowFilter,AssignExistFlowField,AssignUnfilteredCount,AssignCountOtherColumn,AssignCountOneFieldKey,CalcCountOneFieldKey,CalcCountTwoLines,AssignCountAltColumn;

    local procedure Initialize(NewMode: Option FirstRow,SecondRow,Filtered,OtherKey,GetFirst,FilteredByName,OneRowNoFind,OneRowFindFirst,ReverseNoFind,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared,AssignNo,InitOnly,FieldDescending,KeyDescending,CopyNoShare,AssignFlowField,AssignFlowFilter,AssignSystemId,StaleRowVersion,AssignRowVersion,CopyNoShareAssignVersion,CopyNoShareSourceAssigned,CopyNoShareSourceStale,CopyNoShareSourceStoredVersion,CopyNoShareOwnModified,CopyNoShareReassign,CopyNoShareReadAssign,CopyNoShareAssignBack,CopyNoShareValidate,CopyNoShareCalcFields,AssignTwoFields,AssignName,AssignCodeFlowFilter,AssignExistFlowField,AssignUnfilteredCount,AssignCountOtherColumn,AssignCountOneFieldKey,CalcCountOneFieldKey,CalcCountTwoLines,AssignCountAltColumn)
    var
        Row: Record "NB OFR Row";
    begin
        Row.DeleteAll();
        Log.Clear();
        Log.SetLater(0);
        Log.SetMode(NewMode);
    end;

    local procedure ExpectFirstFind(Expected: Text)
    begin
        if Log.FirstFind() <> Expected then
            Error('first find %1, log %2', Log.FirstFind(), Log.Dump());
    end;

    // The warm open leaves Rec on the second row (the pinned `=>` past the first row), so it takes no assumed path itself.
    local procedure WarmList()
    var
        P: TestPage "NB OFR List";
    begin
        Log.SetMode(Mode::SecondRow);
        P.OpenView();
        P.Close();
        Log.Clear();
    end;

    local procedure WarmListIn(NewMode: Option FirstRow,SecondRow,Filtered,OtherKey,GetFirst,FilteredByName,OneRowNoFind,OneRowFindFirst,ReverseNoFind,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared,AssignNo,InitOnly,FieldDescending,KeyDescending,CopyNoShare,AssignFlowField,AssignFlowFilter,AssignSystemId,StaleRowVersion,AssignRowVersion,CopyNoShareAssignVersion,CopyNoShareSourceAssigned,CopyNoShareSourceStale,CopyNoShareSourceStoredVersion,CopyNoShareOwnModified,CopyNoShareReassign,CopyNoShareReadAssign,CopyNoShareAssignBack,CopyNoShareValidate,CopyNoShareCalcFields,AssignTwoFields,AssignName,AssignCodeFlowFilter,AssignExistFlowField,AssignUnfilteredCount,AssignCountOtherColumn,AssignCountOneFieldKey,CalcCountOneFieldKey,CalcCountTwoLines,AssignCountAltColumn)
    begin
        WarmList();
        Log.SetMode(NewMode);
    end;

    local procedure OpenListView(NewMode: Option FirstRow,SecondRow,Filtered,OtherKey,GetFirst,FilteredByName,OneRowNoFind,OneRowFindFirst,ReverseNoFind,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared,AssignNo,InitOnly,FieldDescending,KeyDescending,CopyNoShare,AssignFlowField,AssignFlowFilter,AssignSystemId,StaleRowVersion,AssignRowVersion,CopyNoShareAssignVersion,CopyNoShareSourceAssigned,CopyNoShareSourceStale,CopyNoShareSourceStoredVersion,CopyNoShareOwnModified,CopyNoShareReassign,CopyNoShareReadAssign,CopyNoShareAssignBack,CopyNoShareValidate,CopyNoShareCalcFields,AssignTwoFields,AssignName,AssignCodeFlowFilter,AssignExistFlowField,AssignUnfilteredCount,AssignCountOtherColumn,AssignCountOneFieldKey,CalcCountOneFieldKey,CalcCountTwoLines,AssignCountAltColumn)
    var
        P: TestPage "NB OFR List";
    begin
        WarmListIn(NewMode);
        P.OpenView();
        P.Close();
    end;

    [Test]
    procedure List_OpenView_FirstRow_Measured()
    begin
        Initialize(Mode::FirstRow);
        OpenListView(Mode::FirstRow);
        ExpectFirstFind('F:=>=Yes');
    end;

    [Test]
    procedure List_OpenEdit_FirstRow_Measured()
    var
        P: TestPage "NB OFR List";
    begin
        Initialize(Mode::FirstRow);
        WarmListIn(Mode::FirstRow);
        P.OpenEdit();
        P.Close();
        ExpectFirstFind('F:=>=Yes');
    end;

    [Test]
    procedure List_TrappedPageRun_FirstRow_Measured()
    var
        P: TestPage "NB OFR List";
    begin
        Initialize(Mode::FirstRow);
        WarmListIn(Mode::FirstRow);
        P.Trap();
        Page.Run(Page::"NB OFR List");
        P.Close();
        ExpectFirstFind('F:=>=Yes');
    end;

    [Test]
    [HandlerFunctions('ListModal')]
    procedure List_StaticRunModal_FirstRow_Measured()
    begin
        Initialize(Mode::FirstRow);
        WarmListIn(Mode::FirstRow);
        Page.RunModal(Page::"NB OFR List");
        ExpectFirstFind('F:=>=Yes');
    end;

    [Test]
    procedure CardHost_OpenView_PartFirstRow_Measured()
    var
        H: TestPage "NB OFR Card Host";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        H.Close();
        ExpectFirstFind('F:=>=Yes');
    end;

    // Pinned `=>` past the first row (AiListOrderTests.al:871): main and head alike.
    [Test]
    procedure List_OpenView_SecondRow()
    begin
        Initialize(Mode::SecondRow);
        OpenListView(Mode::SecondRow);
        ExpectFirstFind('F:=>=Yes');
    end;

    // Rec on the first row by Get: measured (corpus PR 2044 List_OpenView_GetFirstRow).
    [Test]
    procedure List_OpenView_GetFirstRow_Measured()
    begin
        Initialize(Mode::GetFirst);
        OpenListView(Mode::GetFirst);
        ExpectFirstFind('F:=>=Yes');
    end;

    // The first row of a view SetRange filtered on the primary key field: measured (corpus PR 2044 List_OpenView_FilteredFirstRow).
    [Test]
    procedure List_OpenView_FilteredFirstRow_Measured()
    begin
        Initialize(Mode::Filtered);
        OpenListView(Mode::Filtered);
        ExpectFirstFind('F:=>=Yes');
    end;

    // The first row of a view filtered on another field: not measured, main's `=><`.
    [Test]
    procedure List_OpenView_FilteredByNameFirstRow()
    begin
        Initialize(Mode::FilteredByName);
        OpenListView(Mode::FilteredByName);
        ExpectFirstFind('F:=><=Yes');
    end;

    // The first row in another key: not measured, main's `=><`.
    [Test]
    procedure List_OpenView_OtherKeyFirstRow()
    begin
        Initialize(Mode::OtherKey);
        OpenListView(Mode::OtherKey);
        ExpectFirstFind('F:=><=Yes');
    end;

    // No warm open first: the first open of a page in the session asks `=>` too (corpus PR 2044 List_OpenView_FirstRow_NoWarmOpen).
    [Test]
    procedure List_OpenView_FirstRow_NoWarmOpen()
    var
        P: TestPage "NB OFR List";
    begin
        Initialize(Mode::FirstRow);
        P.OpenView();
        P.Close();
        ExpectFirstFind('F:=>=Yes');
    end;

    // A filter the test sets after the open lands the page again: not the open's read, main's `=><`.
    [Test]
    procedure List_FilterAfterOpen_FirstRow()
    var
        P: TestPage "NB OFR List";
    begin
        Initialize(Mode::FirstRow);
        WarmListIn(Mode::FirstRow);
        P.OpenView();
        Log.Clear();
        P.Filter.SetFilter("No.", 'R1..R3');
        P.Close();
        ExpectFirstFind('F:=><=Yes');
    end;

    [Test]
    procedure ListNoNext_OpenView_FirstRow()
    var
        P: TestPage "NB OFR List NoNext";
    begin
        Initialize(Mode::FirstRow);
        P.OpenView();
        P.Close();
        Log.Clear();
        P.OpenView();
        P.Close();
        ExpectFirstFind('F:=><=Yes');
    end;

    // A database source with no filter: measured (corpus PR 2044 RealList_OpenView_FirstRow).
    [Test]
    procedure RealList_OpenView_FirstRow_Measured()
    begin
        OpenRealList(Mode::FirstRow);
        ExpectFirstFind('F:=>=Yes');
    end;

    // A database source SetRange filtered on the primary key field: not measured (only the temporary one is), main's `=><`.
    [Test]
    procedure RealList_OpenView_FilteredFirstRow()
    begin
        OpenRealList(Mode::Filtered);
        ExpectFirstFind('F:=><=Yes');
    end;

    local procedure OpenRealList(NewMode: Option FirstRow,SecondRow,Filtered,OtherKey,GetFirst,FilteredByName,OneRowNoFind,OneRowFindFirst,ReverseNoFind,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared,AssignNo,InitOnly,FieldDescending,KeyDescending,CopyNoShare,AssignFlowField,AssignFlowFilter,AssignSystemId,StaleRowVersion,AssignRowVersion,CopyNoShareAssignVersion,CopyNoShareSourceAssigned,CopyNoShareSourceStale,CopyNoShareSourceStoredVersion,CopyNoShareOwnModified,CopyNoShareReassign,CopyNoShareReadAssign,CopyNoShareAssignBack,CopyNoShareValidate,CopyNoShareCalcFields,AssignTwoFields,AssignName,AssignCodeFlowFilter,AssignExistFlowField,AssignUnfilteredCount,AssignCountOtherColumn,AssignCountOneFieldKey,CalcCountOneFieldKey,CalcCountTwoLines,AssignCountAltColumn)
    var
        Row: Record "NB OFR Row";
        P: TestPage "NB OFR Real List";
    begin
        Initialize(Mode::SecondRow);
        Log.InsertRows(Row);
        P.OpenView();
        P.Close();
        Log.Clear();
        Log.SetMode(NewMode);
        P.OpenView();
        P.Close();
    end;

    [Test]
    procedure ExtendedList_OpenView_FirstRow()
    var
        P: TestPage "NB OFR Extended List";
    begin
        Initialize(Mode::FirstRow);
        P.OpenView();
        P.Close();
        Log.Clear();
        P.OpenView();
        P.Close();
        ExpectFirstFind('F:=><=Yes');
    end;

    [Test]
    [HandlerFunctions('ListModal')]
    procedure List_PageVariableRunModal_FirstRow()
    var
        L: Page "NB OFR List";
    begin
        Initialize(Mode::FirstRow);
        WarmListIn(Mode::FirstRow);
        L.RunModal();
        ExpectFirstFind('F:=><=Yes');
    end;

    // A list page variable in lookup mode is asked `=>` on main already (corpus:"LT QG GoToKey Next Call").
    [Test]
    [HandlerFunctions('ListModal')]
    procedure List_LookupMode_FirstRow()
    var
        L: Page "NB OFR List";
    begin
        Initialize(Mode::FirstRow);
        WarmListIn(Mode::FirstRow);
        L.LookupMode(true);
        L.RunModal();
        ExpectFirstFind('F:=>=Yes');
    end;

    [Test]
    procedure CardHost_OpenEdit_PartFirstRow()
    var
        H: TestPage "NB OFR Card Host";
    begin
        Initialize(Mode::FirstRow);
        H.OpenEdit();
        H.Close();
        Log.Clear();
        H.OpenEdit();
        H.Close();
        ExpectFirstFind('F:=><=Yes');
    end;

    [Test]
    procedure DocHost_OpenView_PartFirstRow()
    var
        H: TestPage "NB OFR Doc Host";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        H.Close();
        ExpectFirstFind('F:=><=Yes');
    end;

    [Test]
    procedure LinkedHost_OpenView_PartFirstRow()
    var
        H: TestPage "NB OFR Linked Host";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        H.Close();
        ExpectFirstFind('F:=><=Yes');
    end;

    // Review of runner PR 10506 (H1): Rec on the first row by Insert alone, or in a view of one row: measured (corpus PR 2072
    // List_OpenView_OneRow, List_OpenView_OneRowFirstRow, List_OpenView_ReverseInsertFirstRow).
    [Test]
    procedure List_OpenView_OneRowNoFind_Measured()
    begin
        Initialize(Mode::OneRowNoFind);
        OpenListView(Mode::OneRowNoFind);
        ExpectFirstFind('F:=>=Yes');
    end;

    [Test]
    procedure List_OpenView_OneRowFindFirst_Measured()
    begin
        Initialize(Mode::OneRowFindFirst);
        OpenListView(Mode::OneRowFindFirst);
        ExpectFirstFind('F:=>=Yes');
    end;

    [Test]
    procedure List_OpenView_ReverseInsertNoFind_Measured()
    begin
        Initialize(Mode::ReverseNoFind);
        OpenListView(Mode::ReverseNoFind);
        ExpectFirstFind('F:=>=Yes');
    end;

    // Review of runner PR 10506 (H2): other hosts of the part (corpus PR 2072). BC fills the part of a host with no row
    // (HostNoRow_OpenView_PartFirstRow); the runner reads only the cell's own part there (`self_filled_part.rs`), and
    // nothing on this shape, main and head alike. A host OnAfterGetRecord with code keeps main's answer and log (BC: HostUpdatesPart_OpenView_PartFirstRow reads
    // twice, each `=>`), or is refused (HostMovesPartToSecond_OpenView_PartFirstRow).
    [Test]
    procedure NoRowHost_OpenView_PartFirstRow()
    var
        H: TestPage "NB OFR NoRow Host";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        H.Close();
        // The host on no row does not fill its part: no read.
        ExpectFirstFind('');
    end;

    [Test]
    procedure AgrHost_OpenView_PartFirstRow_Measured()
    var
        H: TestPage "NB OFR Agr Host";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        H.Close();
        ExpectFirstFind('F:=>=Yes');
    end;

    [Test]
    procedure MovingHost_OpenView_PartFirstRow()
    var
        H: TestPage "NB OFR Moving Host";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        H.Close();
        ExpectFirstFind('F:=><=Yes');
    end;

    [Test]
    procedure UpdatingHost_OpenView_PartFirstRow()
    var
        H: TestPage "NB OFR Updating Host";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        H.Close();
        // The whole log: the part's CurrPage.Update(false) (U), the first read, with main's `=><`, and the find again that
        // main makes on a later open (corpus PR 2072 HostUpdatesPart_OpenView_PartFirstRow, al-runner issue 10668).
        if Log.Dump() <> 'U;F:=><=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;' then
            Error('log %1', Log.Dump());
    end;

    // Review round 2 of runner PR 10506: more sources of Rec on the first row, all measured `=>` (corpus PR 2072
    // List_OpenView_FindMinusFirstRow, _FindSetFirstRow, _FindLastBackToFirstRow, _GetBySystemIdFirstRow,
    // _ReverseInsertFindEqFirstRow, _CopySharedBufferFirstRow).
    [Test]
    procedure List_OpenView_FindMinus_Measured()
    begin
        Initialize(Mode::FindMinus);
        OpenListView(Mode::FindMinus);
        ExpectFirstFind('F:=>=Yes');
    end;

    [Test]
    procedure List_OpenView_FindSet_Measured()
    begin
        Initialize(Mode::FindSetFirst);
        OpenListView(Mode::FindSetFirst);
        ExpectFirstFind('F:=>=Yes');
    end;

    [Test]
    procedure List_OpenView_FindLastBack_Measured()
    begin
        Initialize(Mode::LastBack);
        OpenListView(Mode::LastBack);
        ExpectFirstFind('F:=>=Yes');
    end;

    [Test]
    procedure List_OpenView_GetBySystemId_Measured()
    begin
        Initialize(Mode::BySystemId);
        OpenListView(Mode::BySystemId);
        ExpectFirstFind('F:=>=Yes');
    end;

    [Test]
    procedure List_OpenView_ReverseFindEq_Measured()
    begin
        Initialize(Mode::ReverseFindEq);
        OpenListView(Mode::ReverseFindEq);
        ExpectFirstFind('F:=>=Yes');
    end;

    [Test]
    procedure List_OpenView_CopyShared_Measured()
    begin
        Initialize(Mode::CopyShared);
        OpenListView(Mode::CopyShared);
        ExpectFirstFind('F:=>=Yes');
    end;

    // R1's primary key assigned with no read: Rec's buffer is not the stored row, a state no cell has. Main's `=><`.
    [Test]
    procedure List_OpenView_AssignedKeyNoRead()
    begin
        Initialize(Mode::AssignNo);
        OpenListView(Mode::AssignNo);
        ExpectFirstFind('F:=><=Yes');
    end;

    // A database source whose OnInit moved Rec: measured (corpus PR 2072 RealListInit_OpenView_FirstRow_OnOpenPageKeepsRec,
    // _OnOpenPageFindsFirst).
    [Test]
    procedure RealInitList_OnOpenPageKeepsRec_Measured()
    begin
        OpenRealInitList(Mode::InitOnly);
        if Log.Dump() <> 'I:R1;O;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;' then
            Error('log %1', Log.Dump());
    end;

    [Test]
    procedure RealInitList_OnOpenPageFindsFirst_Measured()
    begin
        OpenRealInitList(Mode::FirstRow);
        if Log.Dump() <> 'I:R1;O;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;' then
            Error('log %1', Log.Dump());
    end;

    local procedure OpenRealInitList(NewMode: Option FirstRow,SecondRow,Filtered,OtherKey,GetFirst,FilteredByName,OneRowNoFind,OneRowFindFirst,ReverseNoFind,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared,AssignNo,InitOnly,FieldDescending,KeyDescending,CopyNoShare,AssignFlowField,AssignFlowFilter,AssignSystemId,StaleRowVersion,AssignRowVersion,CopyNoShareAssignVersion,CopyNoShareSourceAssigned,CopyNoShareSourceStale,CopyNoShareSourceStoredVersion,CopyNoShareOwnModified,CopyNoShareReassign,CopyNoShareReadAssign,CopyNoShareAssignBack,CopyNoShareValidate,CopyNoShareCalcFields,AssignTwoFields,AssignName,AssignCodeFlowFilter,AssignExistFlowField,AssignUnfilteredCount,AssignCountOtherColumn,AssignCountOneFieldKey,CalcCountOneFieldKey,CalcCountTwoLines,AssignCountAltColumn)
    var
        Row: Record "NB OFR Row";
        P: TestPage "NB OFR Real Init List";
    begin
        Initialize(NewMode);
        Log.InsertRows(Row);
        P.OpenView();
        P.Close();
        Log.Clear();
        P.OpenView();
        P.Close();
    end;

    // A list with a trigger no cell has (OnAfterGetCurrRecord): main's `=><`.
    [Test]
    procedure CurrRecList_OpenView_FirstRow()
    var
        P: TestPage "NB OFR CurrRec List";
    begin
        Initialize(Mode::FirstRow);
        P.OpenView();
        P.Close();
        Log.Clear();
        P.OpenView();
        P.Close();
        ExpectFirstFind('F:=><=Yes');
    end;

    // A host with a second unlinked part after the first: measured (corpus PR 2072 HostTwoParts_OpenView_PartFirstRow).
    [Test]
    procedure TwoPartsHost_OpenView_PartFirstRow_Measured()
    var
        H: TestPage "NB OFR Two Parts Host";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        H.Close();
        ExpectFirstFind('F:=>=Yes');
    end;

    // A host field whose expression asks the part's CurrPage.Update(false): BC reads the part twice, each from `=>` (corpus
    // PR 2072 HostFieldUpdatesPart_OpenView_PartFirstRow), a gap of its own; the runner keeps main's answer and log.
    [Test]
    procedure FieldHost_OpenView_PartFirstRow()
    var
        H: TestPage "NB OFR Field Host";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        H.Close();
        if Log.Dump() <> 'F:=><=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;' then
            Error('log %1', Log.Dump());
    end;

    // Review round 3 of runner PR 10506 (H1): a view descending by its key field, or as a whole, with Rec on R3. No cell
    // has either, and the first-row rule refuses both. A per-field direction does not survive the page's view
    // (corpus:"SPR Tests"), so R3 is past the first row there and the pinned past-the-first-row rule asks `=>`, main and
    // head alike; the whole-key descending view keeps main's `=><`.
    [Test]
    procedure List_OpenView_FieldDescendingFirstRow()
    begin
        Initialize(Mode::FieldDescending);
        OpenListView(Mode::FieldDescending);
        ExpectFirstFind('F:=>=Yes');
    end;

    [Test]
    procedure List_OpenView_KeyDescendingFirstRow()
    begin
        Initialize(Mode::KeyDescending);
        OpenListView(Mode::KeyDescending);
        ExpectFirstFind('F:=><=Yes');
    end;

    // Review rounds 3 and 4: a later part whose page extension, or own OnOpenPage, writes shared state the first part reads,
    // before the first part's fill: measured (corpus PR 2141 HostTwoParts_OpenView_SecondPartExtensionWritesFlag,
    // HostTwoParts_OpenView_SecondPartWritesFlag), `F:=>=Yes@B`.
    [Test]
    procedure ExtPartHost_OpenView_PartFirstRow_Measured()
    var
        H: TestPage "NB OFR Ext Part Host";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        H.Close();
        ExpectFirstFind('F:=>=Yes@B');
    end;

    [Test]
    procedure FlagPartHost_OpenView_PartFirstRow_Measured()
    var
        H: TestPage "NB OFR Flag Part Host";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        H.Close();
        ExpectFirstFind('F:=>=Yes@B');
    end;

    // Two later parts: measured (review round 4, H3; corpus PR 2141 HostThreeParts_OpenView_PartFirstRow).
    [Test]
    procedure ThreePartsHost_OpenView_PartFirstRow_Measured()
    var
        H: TestPage "NB OFR Three Parts Host";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        H.Close();
        ExpectFirstFind('F:=>=Yes');
    end;

    // Review rounds 2 to 8: Rec copied without sharing from another record that read R1, on the temporary List (its own store
    // holds the same rows) and on the database List: both measured `=>` (corpus PR 2141 List_OpenView_CopyNoShareFirstRow,
    // RealList_OpenView_CopyNoShareFirstRow). The SystemRowVersion the Copy brought in, then assigned: main's `=><`.
    [Test]
    procedure List_OpenView_CopyNoShare_Measured()
    begin
        Initialize(Mode::CopyNoShare);
        OpenListView(Mode::CopyNoShare);
        ExpectFirstFind('F:=>=Yes');
    end;

    // Review round 9: the Copy without sharing with its source's version assigned before it leaves Rec's buffer other than
    // its stored row: not measured, main's `=><`. The shapes after it, to CalcFields: no temporary write changes a row
    // version (corpus:"LT QR Temp Timestamp"/QR_Temp_InsertModifyGet, TempRowVersionCopies.al), so Rec's buffer holds its
    // stored row in every field, the state the first-row cells measure `=>` on.
    [Test]
    procedure List_OpenView_CopyNoShareSourceAssigned()
    begin
        Initialize(Mode::CopyNoShareSourceAssigned);
        OpenListView(Mode::CopyNoShareSourceAssigned);
        ExpectFirstFind('F:=><=Yes');
    end;

    // Assigned and stored in the source: Rec's buffer differs from its stored row in SystemRowVersion, not measured, `=><`.
    [Test]
    procedure List_OpenView_CopyNoShareSourceStoredVersion()
    begin
        Initialize(Mode::CopyNoShareSourceStoredVersion);
        OpenListView(Mode::CopyNoShareSourceStoredVersion);
        ExpectFirstFind('F:=><=Yes');
    end;

    [Test]
    procedure List_OpenView_CopyNoShareSourceStale()
    begin
        Initialize(Mode::CopyNoShareSourceStale);
        OpenListView(Mode::CopyNoShareSourceStale);
        ExpectFirstFind('F:=>=Yes');
    end;

    [Test]
    procedure List_OpenView_CopyNoShareOwnModified()
    begin
        Initialize(Mode::CopyNoShareOwnModified);
        OpenListView(Mode::CopyNoShareOwnModified);
        ExpectFirstFind('F:=>=Yes');
    end;

    [Test]
    procedure List_OpenView_CopyNoShareReassign()
    begin
        Initialize(Mode::CopyNoShareReassign);
        OpenListView(Mode::CopyNoShareReassign);
        ExpectFirstFind('F:=>=Yes');
    end;

    [Test]
    procedure List_OpenView_CopyNoShareReadAssign()
    begin
        Initialize(Mode::CopyNoShareReadAssign);
        OpenListView(Mode::CopyNoShareReadAssign);
        ExpectFirstFind('F:=>=Yes');
    end;

    [Test]
    procedure List_OpenView_CopyNoShareAssignBack()
    begin
        Initialize(Mode::CopyNoShareAssignBack);
        OpenListView(Mode::CopyNoShareAssignBack);
        ExpectFirstFind('F:=>=Yes');
    end;

    [Test]
    procedure List_OpenView_CopyNoShareValidate()
    begin
        Initialize(Mode::CopyNoShareValidate);
        OpenListView(Mode::CopyNoShareValidate);
        ExpectFirstFind('F:=>=Yes');
    end;

    [Test]
    procedure List_OpenView_CopyNoShareCalcFields()
    begin
        Initialize(Mode::CopyNoShareCalcFields);
        OpenListView(Mode::CopyNoShareCalcFields);
        ExpectFirstFind('F:=>=Yes');
    end;

    [Test]
    procedure List_OpenView_CopyNoShareAssignVersion()
    begin
        Initialize(Mode::CopyNoShareAssignVersion);
        OpenListView(Mode::CopyNoShareAssignVersion);
        ExpectFirstFind('F:=><=Yes');
    end;

    [Test]
    procedure RealList_OpenView_CopyNoShare_Measured()
    begin
        OpenRealList(Mode::CopyNoShare);
        ExpectFirstFind('F:=>=Yes');
    end;

    [ModalPageHandler]
    procedure ListModal(var P: TestPage "NB OFR List")
    begin
    end;

    // Review round 5 (H1): Rec on R1 with a FlowField, a FlowFilter or SystemId assigned in its buffer: measured by corpus PR
    // 2156 (List_OpenView_FirstRowAssignedFlowField, _AssignedFlowFilter, _AssignedSystemId), `=>`. Two of them assigned, or
    // a field of the table, are not measured: main's `=><`.
    [Test]
    procedure List_OpenView_AssignFlowField_Measured()
    begin
        Initialize(Mode::AssignFlowField);
        OpenListView(Mode::AssignFlowField);
        ExpectFirstFind('F:=>=Yes');
    end;

    [Test]
    procedure List_OpenView_AssignFlowFilter_Measured()
    begin
        Initialize(Mode::AssignFlowFilter);
        OpenListView(Mode::AssignFlowFilter);
        ExpectFirstFind('F:=>=Yes');
    end;

    [Test]
    procedure List_OpenView_AssignSystemId_Measured()
    begin
        Initialize(Mode::AssignSystemId);
        OpenListView(Mode::AssignSystemId);
        ExpectFirstFind('F:=>=Yes');
    end;

    [Test]
    procedure List_OpenView_AssignTwoFields()
    begin
        Initialize(Mode::AssignTwoFields);
        OpenListView(Mode::AssignTwoFields);
        ExpectFirstFind('F:=><=Yes');
    end;

    // A FlowField assigned on another route than OpenView: the cells measure a buffer that differs only on OpenView.
    [Test]
    procedure List_OpenEdit_AssignFlowField()
    var
        P: TestPage "NB OFR List";
    begin
        Initialize(Mode::AssignFlowField);
        WarmListIn(Mode::AssignFlowField);
        P.OpenEdit();
        P.Close();
        ExpectFirstFind('F:=><=Yes');
    end;

    [Test]
    procedure List_OpenView_AssignName()
    begin
        Initialize(Mode::AssignName);
        OpenListView(Mode::AssignName);
        ExpectFirstFind('F:=><=Yes');
    end;

    // Review round 5 (H2, H3): a later part that is a CardPart: measured by corpus PR 2156 (HostTwoParts_OpenView_LaterCardPart),
    // `=>`. One over the database table with a trigger, and two extensions or one that adds a control writing the flag by
    // SetFlag (2156 measures AddFlag there; 2141 SetFlag in one extension that adds none): not measured, main's `=><`.
    [Test]
    procedure CardPartHost_OpenView_PartFirstRow_Measured()
    var
        H: TestPage "NB OFR Card Part Host";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        H.Close();
        ExpectFirstFind('F:=>=Yes');
    end;

    [Test]
    procedure DbPartHost_OpenView_PartFirstRow()
    var
        H: TestPage "NB OFR Db Part Host";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        H.Close();
        ExpectFirstFind('F:=><=Yes');
    end;

    [Test]
    procedure TwoExtPartHost_OpenView_PartFirstRow()
    var
        H: TestPage "NB OFR Two Ext Part Host";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        H.Close();
        ExpectFirstFind('F:=><=Yes@B');
    end;

    [Test]
    procedure CtlExtPartHost_OpenView_PartFirstRow()
    var
        H: TestPage "NB OFR Ctl Ext Part Host";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        H.Close();
        ExpectFirstFind('F:=><=Yes@B');
    end;

    // Review rounds 5 to 7 (H2; corpus PR 2156): a later part whose OnOpenPage holds more code than any measured body, run with
    // nothing more, then with a database write, CurrPage.Update(false), Commit, Message, NumberSequence.Next or an insert into
    // the first part's rows: main's `=><` in each.
    [Test]
    procedure LaterPartHost_OpenView_PartFirstRow()
    var
        H: TestPage "NB OFR Later Part Host";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        H.Close();
        ExpectFirstFind('F:=><=Yes');
    end;

    [Test]
    procedure LaterPartHost_OpenView_DbWrite()
    var
        H: TestPage "NB OFR Later Part Host";
    begin
        Initialize(Mode::FirstRow);
        Log.SetLater(1);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        H.Close();
        ExpectFirstFind('F:=><=Yes');
    end;

    [Test]
    procedure LaterPartHost_OpenView_Update()
    var
        H: TestPage "NB OFR Later Part Host";
    begin
        Initialize(Mode::FirstRow);
        Log.SetLater(2);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        H.Close();
        ExpectFirstFind('F:=><=Yes');
    end;

    // The first part over the database table with the plain later part: measured by corpus PR 2156
    // (RealPartHostTwoParts_OpenView_PlainLaterPart), `=>`.
    [Test]
    procedure RealPartHost_OpenView_PartFirstRow_Measured()
    var
        H: TestPage "NB OFR Real Part Host";
        Row: Record "NB OFR Row";
    begin
        Initialize(Mode::FirstRow);
        Log.InsertRows(Row);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        H.Close();
        ExpectFirstFind('F:=>=Yes');
    end;

    // A later part that inserts R4 into the database table: measured next to the first part over that table (corpus PR 2156
    // RealPartHostTwoParts_OpenView_LaterPartInsertsIntoFirstPartTable), not next to a temporary one: main's `=><` there. The
    // SetFlag later part (2141, next to a temporary first part) next to the one over the database table: main's `=><`.
    [Test]
    procedure RealR4Host_OpenView_PartFirstRow_Measured()
    var
        H: TestPage "NB OFR Real R4 Host";
        Row: Record "NB OFR Row";
    begin
        Initialize(Mode::FirstRow);
        Log.InsertRows(Row);
        H.OpenView();
        H.Close();
        Row.Get('R4');
        Row.Delete();
        Log.Clear();
        H.OpenView();
        H.Close();
        ExpectFirstFind('F:=>=Yes');
    end;

    [Test]
    procedure R4Host_OpenView_PartFirstRow()
    var
        H: TestPage "NB OFR R4 Host";
        Row: Record "NB OFR Row";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Row.Get('R4');
        Row.Delete();
        Log.Clear();
        H.OpenView();
        H.Close();
        ExpectFirstFind('F:=><=Yes');
    end;

    [Test]
    procedure RealFlagHost_OpenView_PartFirstRow()
    var
        H: TestPage "NB OFR Real Flag Host";
        Row: Record "NB OFR Row";
    begin
        Initialize(Mode::FirstRow);
        Log.InsertRows(Row);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        H.Close();
        ExpectFirstFind('F:=><=Yes@B');
    end;

    // Review round 6 (H1): a Modify through a shared copy changes no row version of a temporary row, so Rec holds its stored
    // row and is asked `=>`; with SystemRowVersion assigned it does not: not measured, main's `=><`.
    [Test]
    procedure List_OpenView_StaleRowVersion()
    begin
        Initialize(Mode::StaleRowVersion);
        OpenListView(Mode::StaleRowVersion);
        ExpectFirstFind('F:=>=Yes');
    end;

    [Test]
    procedure List_OpenView_AssignRowVersion()
    begin
        Initialize(Mode::AssignRowVersion);
        OpenListView(Mode::AssignRowVersion);
        ExpectFirstFind('F:=><=Yes');
    end;

    // Review round 6 (H3): a later part without a repeater: not measured, main's `=><`.
    [Test]
    procedure NoRepeaterHost_OpenView_PartFirstRow()
    var
        H: TestPage "NB OFR No Repeater Host";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        H.Close();
        ExpectFirstFind('F:=><=Yes');
    end;

    [Test]
    procedure LaterPartHost_OpenView_Commit()
    var
        H: TestPage "NB OFR Later Part Host";
    begin
        Initialize(Mode::FirstRow);
        Log.SetLater(3);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        H.Close();
        ExpectFirstFind('F:=><=Yes');
    end;

    [Test]
    [HandlerFunctions('LaterMessage')]
    procedure LaterPartHost_OpenView_Message()
    var
        H: TestPage "NB OFR Later Part Host";
    begin
        Initialize(Mode::FirstRow);
        Log.SetLater(4);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        H.Close();
        ExpectFirstFind('F:=><=Yes');
    end;

    [Test]
    procedure LaterPartHost_OpenView_NumberSequence()
    var
        H: TestPage "NB OFR Later Part Host";
    begin
        Initialize(Mode::FirstRow);
        Log.SetLater(5);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        H.Close();
        ExpectFirstFind('F:=><=Yes');
    end;

    [Test]
    procedure LaterPartHost_OpenView_SharedInsert()
    var
        H: TestPage "NB OFR Later Part Host";
    begin
        Initialize(Mode::FirstRow);
        Log.SetLater(6);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        H.Close();
        ExpectFirstFind('F:=><=Yes');
    end;

    // Review round 13 (H5): a FlowFilter of another type (Code) and a FlowField of another type and formula (Boolean, exist)
    // than corpus PR 2156 measures (Date; Integer count): main's `=><`.
    [Test]
    procedure List_OpenView_AssignCodeFlowFilter()
    begin
        Initialize(Mode::AssignCodeFlowFilter);
        OpenListView(Mode::AssignCodeFlowFilter);
        ExpectFirstFind('F:=><=Yes');
    end;

    [Test]
    procedure List_OpenView_AssignExistFlowField()
    begin
        Initialize(Mode::AssignExistFlowField);
        OpenListView(Mode::AssignExistFlowField);
        ExpectFirstFind('F:=><=Yes');
    end;

    // Review round 13 (H1): the first part's OnInit, or the host's OnOpenPage, writes the database: main's `=><`.
    [Test]
    procedure RealInitPartHost_OpenView_PartFirstRow()
    var
        H: TestPage "NB OFR Real Init Part Host";
        Row: Record "NB OFR Row";
    begin
        Initialize(Mode::FirstRow);
        Log.InsertRows(Row);
        H.OpenView();
        H.Close();
        Row.Get('R4');
        Row.Delete();
        Log.Clear();
        H.OpenView();
        H.Close();
        ExpectFirstFind('F:=><=Yes');
    end;

    [Test]
    procedure DbWriteHost_OpenView_PartFirstRow()
    var
        H: TestPage "NB OFR Db Write Host";
        Row: Record "NB OFR Row";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Row.Get('R9');
        Row.Delete();
        Log.Clear();
        H.OpenView();
        H.Close();
        ExpectFirstFind('F:=><=Yes');
    end;

    // Review round 13 (H2): the R4 later part writing another table than the first part's: main's `=><`.
    [Test]
    procedure RealR4TwoHost_OpenView_PartFirstRow()
    var
        H: TestPage "NB OFR Real R4 Two Host";
        Row: Record "NB OFR Row";
    begin
        Initialize(Mode::FirstRow);
        Log.InsertRows(Row);
        H.OpenView();
        H.Close();
        DeleteR4Two();
        Log.Clear();
        H.OpenView();
        H.Close();
        ExpectFirstFind('F:=><=Yes');
    end;

    // Review round 13 (H3): a Code flag, a writer's record by value: main's `=><`.
    [Test]
    procedure CodeFlagHost_OpenView_PartFirstRow()
    var
        H: TestPage "NB OFR Code Flag Host";
        Row: Record "NB OFR Row";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        H.Close();
        ExpectFirstFind('F:=><=Yes');
    end;

    [Test]
    procedure RealR4ValueHost_OpenView_PartFirstRow()
    var
        H: TestPage "NB OFR Real R4 Value Host";
        Row: Record "NB OFR Row";
    begin
        Initialize(Mode::FirstRow);
        Log.InsertRows(Row);
        H.OpenView();
        H.Close();
        Row.Get('R4');
        Row.Delete();
        Log.Clear();
        H.OpenView();
        H.Close();
        ExpectFirstFind('F:=><=Yes');
    end;

    // Review round 13 (H4): a CardPart with the R4 body, a literal Visible on a later part: main's `=><`. Two later parts or none
    // next to the first part over the database table, a CardPart and a ListPart together: a count and a chain of measured
    // kinds, served `=>` (review round 14, H2).
    [Test]
    procedure RealCardR4Host_OpenView_PartFirstRow()
    var
        H: TestPage "NB OFR Real Card R4 Host";
        Row: Record "NB OFR Row";
    begin
        Initialize(Mode::FirstRow);
        Log.InsertRows(Row);
        H.OpenView();
        H.Close();
        Row.Get('R4');
        Row.Delete();
        Log.Clear();
        H.OpenView();
        H.Close();
        ExpectFirstFind('F:=><=Yes');
    end;

    [Test]
    procedure HiddenLaterHost_OpenView_PartFirstRow()
    var
        H: TestPage "NB OFR Hidden Later Host";
        Row: Record "NB OFR Row";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        H.Close();
        ExpectFirstFind('F:=><=Yes');
    end;

    [Test]
    procedure RealTwoLaterHost_OpenView_PartFirstRow_Measured()
    var
        H: TestPage "NB OFR Real Two Later Host";
        Row: Record "NB OFR Row";
    begin
        Initialize(Mode::FirstRow);
        Log.InsertRows(Row);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        H.Close();
        ExpectFirstFind('F:=>=Yes');
    end;

    [Test]
    procedure MixedLaterHost_OpenView_PartFirstRow_Measured()
    var
        H: TestPage "NB OFR Mixed Later Host";
        Row: Record "NB OFR Row";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        H.Close();
        ExpectFirstFind('F:=>=Yes');
    end;

    [Test]
    procedure RealAloneHost_OpenView_PartFirstRow_Measured()
    var
        H: TestPage "NB OFR Real Alone Host";
        Row: Record "NB OFR Row";
    begin
        Initialize(Mode::FirstRow);
        Log.InsertRows(Row);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        H.Close();
        ExpectFirstFind('F:=>=Yes');
    end;

    // Review round 13 (H4): a later ListPart over a database table: measured over another table than the first part's (corpus PR
    // 2156 HostTwoParts_OpenView_LaterPartOverNormalTable), `=>`; over the first part's own table, or a later part over a
    // temporary source with no code: main's `=><`.
    [Test]
    procedure RealDbSameHost_OpenView_PartFirstRow()
    var
        H: TestPage "NB OFR Real Db Same Host";
        Row: Record "NB OFR Row";
    begin
        Initialize(Mode::FirstRow);
        Log.InsertRows(Row);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        H.Close();
        ExpectFirstFind('F:=><=Yes');
    end;

    [Test]
    procedure DbTwoHost_OpenView_PartFirstRow_Measured()
    var
        H: TestPage "NB OFR Db Two Host";
        Row: Record "NB OFR Row";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        H.Close();
        ExpectFirstFind('F:=>=Yes');
    end;

    [Test]
    procedure EmptyLaterHost_OpenView_PartFirstRow()
    var
        H: TestPage "NB OFR Empty Later Host";
        Row: Record "NB OFR Row";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        H.Close();
        ExpectFirstFind('F:=><=Yes');
    end;

    // Review round 14 (H4): a count of another formula than the measured one (Rec's own table, no condition): main's `=><`.
    [Test]
    procedure List_OpenView_AssignUnfilteredCount()
    begin
        Initialize(Mode::AssignUnfilteredCount);
        OpenListView(Mode::AssignUnfilteredCount);
        ExpectFirstFind('F:=><=Yes');
    end;

    // Review round 14 (H1): the host's insert answered by a subscriber that writes R4: main's `=><`.
    [Test]
    procedure SubscribedHost_OpenView_PartFirstRow()
    var
        H: TestPage "NB OFR Subscribed Host";
        Row: Record "NB OFR Row";
    begin
        Initialize(Mode::FirstRow);
        Log.InsertRows(Row);
        H.OpenView();
        H.Close();
        Row.Get('R4');
        Row.Delete();
        Log.Clear();
        H.OpenView();
        H.Close();
        ExpectFirstFind('F:=><=Yes');
    end;

    // Review round 14 (H3): a FlowField shown by the host, or by the later part: main's `=><`.
    [Test]
    procedure CountHost_OpenView_PartFirstRow()
    var
        H: TestPage "NB OFR Count Host";
        Row: Record "NB OFR Row";
    begin
        Initialize(Mode::FirstRow);
        Log.InsertRows(Row);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        H.Close();
        ExpectFirstFind('F:=><=Yes');
    end;

    [Test]
    procedure CountLaterHost_OpenView_PartFirstRow()
    var
        H: TestPage "NB OFR Count Later Host";
        Row: Record "NB OFR Row";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        H.Close();
        ExpectFirstFind('F:=><=Yes');
    end;

    // Review round 15 (H3): the count with a Text target column, not measured: main's `=><`.
    [Test]
    procedure List_OpenView_AssignCountOtherColumn()
    begin
        Initialize(Mode::AssignCountOtherColumn);
        OpenListView(Mode::AssignCountOtherColumn);
        ExpectFirstFind('F:=><=Yes');
    end;

    // Review round 16 (H1): the count of a table keyed by the Code[10] field alone, assigned or calculated over one row: main's
    // `=><`. The measured count (a Code[10] and an Integer key) calculated over two rows of R1: `=>` (corpus PR 2156
    // List_OpenView_FirstRowCalcFields).
    [Test]
    procedure List_OpenView_AssignCountOneFieldKey()
    begin
        Initialize(Mode::AssignCountOneFieldKey);
        OpenListView(Mode::AssignCountOneFieldKey);
        ExpectFirstFind('F:=><=Yes');
    end;

    [Test]
    procedure List_OpenView_CalcCountOneFieldKey()
    var
        Two: Record "NB OFR Row Two";
    begin
        Initialize(Mode::CalcCountOneFieldKey);
        Two.DeleteAll();
        Two."No." := 'R1';
        Two.Insert();
        OpenListView(Mode::CalcCountOneFieldKey);
        ExpectFirstFind('F:=><=Yes');
    end;

    [Test]
    procedure List_OpenView_CalcCountTwoLines_Measured()
    var
        Line: Record "NB OFR Line";
    begin
        Initialize(Mode::CalcCountTwoLines);
        Line.DeleteAll();
        Line."Row No." := 'R1';
        Line."Line No." := 10;
        Line.Insert();
        Line."Line No." := 20;
        Line.Insert();
        OpenListView(Mode::CalcCountTwoLines);
        ExpectFirstFind('F:=>=Yes');
    end;

    // Review round 17: the first-row rule reads OnFindRecord's code before it runs (al-vm pages/open/first_find_body.rs) and
    // serves it only when every outcome it can reach is measured; every other code keeps main's `=><`, as main does.
    // H1: a body that answers false to `=>` (corpus PR 2249's false-answer body). No cell of the pinned or merged probes
    // measures a false answer, whatever Rec holds (review round 19, HIGH 3): main's `=><`.
    // al-runner issue 11156: corpus PR 2505 OpenFirstRowAnswers.al :836 List_OpenView_AssignedSystemIdFalseAnswer_AsksAgainShowsFirstRow.
    [Test]
    procedure List_OpenView_AssignSystemId_Miss_Served()
    var
        P: TestPage "NB OFR Miss List";
    begin
        Initialize(Mode::AssignSystemId);
        WarmListIn(Mode::AssignSystemId);
        P.OpenView();
        P.Close();
        ExpectFirstFind('F:=>=No');
    end;

    // al-runner issue 11156: corpus PR 2249 OpenFirstRowConsumers.al ListB_OpenView_CalcLines.
    [Test]
    procedure List_OpenView_CalcCountTwoLines_Miss_Served()
    var
        P: TestPage "NB OFR Miss List";
        Line: Record "NB OFR Line";
    begin
        Initialize(Mode::CalcCountTwoLines);
        Line.DeleteAll();
        Line."Row No." := 'R1';
        Line."Line No." := 10;
        Line.Insert();
        WarmListIn(Mode::CalcCountTwoLines);
        P.OpenView();
        P.Close();
        ExpectFirstFind('F:=>=No');
    end;

    // al-runner issue 11156: corpus PR 2505 OpenFirstRowAnswers.al :704 List_OpenView_FalseAnswer_AsksAgainShowsFirstRow.
    [Test]
    procedure List_OpenView_FirstRow_Miss_Served()
    var
        P: TestPage "NB OFR Miss List";
    begin
        Initialize(Mode::FirstRow);
        WarmListIn(Mode::FirstRow);
        P.OpenView();
        P.Close();
        ExpectFirstFind('F:=>=No');
    end;

    // al-runner issue 11156: corpus PR 2505 OpenFirstRowAnswers.al :1006 List_OpenView_FlowFilterFalseAnswer_AsksAgainShowsFirstRow.
    [Test]
    procedure List_OpenView_AssignFlowFilter_Miss_Served()
    var
        P: TestPage "NB OFR Miss List";
    begin
        Initialize(Mode::AssignFlowFilter);
        WarmListIn(Mode::AssignFlowFilter);
        P.OpenView();
        P.Close();
        ExpectFirstFind('F:=>=No');
    end;

    // al-runner issue 11156: corpus PR 2505 OpenFirstRowAnswers.al :1048 List_OpenEdit_FalseAnswer_AsksAgainShowsFirstRow.
    [Test]
    procedure List_OpenEdit_FirstRow_Miss_Served()
    var
        P: TestPage "NB OFR Miss List";
    begin
        Initialize(Mode::FirstRow);
        WarmListIn(Mode::FirstRow);
        P.OpenEdit();
        P.Close();
        ExpectFirstFind('F:=>=No');
    end;

    // H2: bodies no cell runs. One that answers true without a find (Rec stays on R1) has only measured outcomes: `=>`. One
    // that sets a filter first, finds with a fixed Which, or moves Rec in a procedure keeps main's `=><`.
    [Test]
    procedure List_OpenView_FirstRow_IgnoringBody_Measured()
    var
        P: TestPage "NB OFR Ignoring List";
    begin
        Initialize(Mode::FirstRow);
        WarmListIn(Mode::FirstRow);
        P.OpenView();
        P.Close();
        ExpectFirstFind('F:=>=Yes');
    end;

    [Test]
    procedure List_OpenView_FirstRow_FilterFirstBodyKeepsMain()
    var
        P: TestPage "NB OFR Filter List";
    begin
        Initialize(Mode::FirstRow);
        WarmListIn(Mode::FirstRow);
        P.OpenView();
        P.Close();
        ExpectFirstFind('F:=><=Yes');
    end;

    // al-runner issue 11156: corpus PR 2505 OpenFirstRowAnswers.al :776 List_OpenView_FindPlusAnswer_OneAskShowsLastRow.
    [Test]
    procedure List_OpenView_FirstRow_FixedWhichBody_Served()
    var
        P: TestPage "NB OFR Fixed List";
    begin
        Initialize(Mode::FirstRow);
        WarmListIn(Mode::FirstRow);
        P.OpenView();
        P.Close();
        ExpectFirstFind('F:=>=Yes');
    end;

    [Test]
    procedure List_OpenView_FirstRow_MovingProcedureBodyKeepsMain()
    var
        P: TestPage "NB OFR Moving List";
    begin
        Initialize(Mode::FirstRow);
        WarmListIn(Mode::FirstRow);
        P.OpenView();
        P.Close();
        ExpectFirstFind('F:=><=Yes');
    end;

    // Review round 18 (HIGH 1): a body that finds and then answers false to `=>`: no cell has one, main's `=><`. And a true
    // answer with no read over a changed Rec (an assigned SystemId): every true answer of the cells came from a find, main's.
    // al-runner issue 11156: corpus PR 2505 OpenFirstRowAnswers.al :848 List_OpenView_AssignedSystemIdFindThenFalse_AsksAgainShowsFirstRow.
    [Test]
    procedure List_OpenView_AssignSystemId_FindThenMiss_Served()
    var
        P: TestPage "NB OFR Find Miss List";
    begin
        Initialize(Mode::AssignSystemId);
        WarmListIn(Mode::AssignSystemId);
        P.OpenView();
        P.Close();
        ExpectFirstFind('F:=>=No');
    end;

    // al-runner issue 11156: corpus PR 2505 OpenFirstRowAnswers.al :860 List_OpenView_AssignedSystemIdTrueWithoutFind_OneAskShowsFirstRow.
    [Test]
    procedure List_OpenView_AssignSystemId_IgnoringBody_Served()
    var
        P: TestPage "NB OFR Ignoring List";
    begin
        Initialize(Mode::AssignSystemId);
        WarmListIn(Mode::AssignSystemId);
        P.OpenView();
        P.Close();
        ExpectFirstFind('F:=>=Yes');
    end;

    // The first two entries of the log.
    // Review round 19 (HIGH 1): a `=>` answer the reading does not know (a comparison, a page global) is no false answer of a
    // cell: main's `=><`, in a count and an assigned SystemId.
    // al-runner issue 11156: true with no find, corpus PR 2505 OpenFirstRowAnswers.al :944 (a calculated count), over this count corpus PR 2249 OpenFirstRowConsumers.al ListB_OpenView_CalcLines (false).
    [Test]
    procedure List_OpenView_CalcCountTwoLines_ComparedCount_Served()
    var
        P: TestPage "NB OFR Lines List";
        Line: Record "NB OFR Line";
    begin
        Initialize(Mode::CalcCountTwoLines);
        Line.DeleteAll();
        Line."Row No." := 'R1';
        Line."Line No." := 10;
        Line.Insert();
        WarmListIn(Mode::CalcCountTwoLines);
        P.OpenView();
        P.Close();
        ExpectFirstFind('F:=>=Yes');
    end;

    // al-runner issue 11156: corpus PR 2505 OpenFirstRowAnswers.al :836 (false) and :860 (true), SystemId.
    [Test]
    procedure List_OpenView_AssignSystemId_GlobalAnswer_Served()
    var
        P: TestPage "NB OFR Global Answer List";
    begin
        Initialize(Mode::AssignSystemId);
        WarmListIn(Mode::AssignSystemId);
        P.OpenView();
        P.Close();
        ExpectFirstFind('F:=>=No');
    end;

    // Review round 19 (HIGH 2): a body that reads the one field Rec's buffer holds apart from its stored row (the Date
    // FlowFilter); no cell's body reads it: main's `=><`.
    // al-runner issue 11156: corpus PR 2505 OpenFirstRowAnswers.al :994 List_OpenView_FlowFilterFindAnswer_OneAskShowsFirstRow.
    [Test]
    procedure List_OpenView_AssignFlowFilter_ReadingBody_Served()
    var
        P: TestPage "NB OFR Date Filter List";
    begin
        Initialize(Mode::AssignFlowFilter);
        WarmListIn(Mode::AssignFlowFilter);
        P.OpenView();
        P.Close();
        ExpectFirstFind('F:=>=Yes');
    end;

    // Review round 19 (HIGH 4): the find nine procedures deep is the cells' find: `=>`.
    [Test]
    procedure List_OpenView_FirstRow_DeepBody_Measured()
    var
        P: TestPage "NB OFR Deep List";
    begin
        Initialize(Mode::FirstRow);
        WarmListIn(Mode::FirstRow);
        P.OpenView();
        P.Close();
        ExpectFirstFind('F:=>=Yes');
    end;

    // Review round 19 (HIGH 3): a body that reads the last row, and a count over a Code column outside the counted table's
    // key, are measured only by corpus PR 2249, which this PR does not serve: main's `=><`.
    // al-runner issue 11156: corpus PR 2249 OpenFirstRowConsumers.al List_OpenView_CalcLines.
    [Test]
    procedure List_OpenView_CalcCountTwoLines_LastRowBody_Served()
    var
        P: TestPage "NB OFR Last List";
        Line: Record "NB OFR Line";
    begin
        Initialize(Mode::CalcCountTwoLines);
        Line.DeleteAll();
        Line."Row No." := 'R1';
        Line."Line No." := 10;
        Line.Insert();
        WarmListIn(Mode::CalcCountTwoLines);
        P.OpenView();
        P.Close();
        ExpectFirstFind('F:=>=Yes');
    end;

    // al-runner issue 11156: corpus PR 2505 OpenFirstRowAnswers.al :904 (true on the first row over an assigned LinesAlt).
    [Test]
    procedure List_OpenView_AssignCountAltColumn_Served()
    begin
        Initialize(Mode::AssignCountAltColumn);
        OpenListView(Mode::AssignCountAltColumn);
        ExpectFirstFind('F:=>=Yes');
    end;

    // Review round 16 (H2): the R4 target with an AutoIncrement field the database Insert numbers: main's `=><`.
    [Test]
    procedure AutoR4Host_OpenView_PartFirstRow()
    var
        H: TestPage "NB OFR Auto R4 Host";
        AutoRow: Record "NB OFR Auto Row";
    begin
        Initialize(Mode::FirstRow);
        AutoRow.DeleteAll();
        AutoRow."No." := 'R1';
        AutoRow.Insert();
        AutoRow."No." := 'R2';
        AutoRow.Insert();
        AutoRow."No." := 'R3';
        AutoRow.Insert();
        H.OpenView();
        H.Close();
        AutoRow.Get('R4');
        if AutoRow.Sequence = 0 then
            Error('R4 was not numbered');
        AutoRow.Delete();
        Log.Clear();
        H.OpenView();
        H.Close();
        ExpectFirstFind('F:=><=Yes');
    end;

    // Review round 15 (H1): the AddFlag later part alone is measured (corpus PR 2156 HostTwoParts_OpenView_LaterPartExtensionAddsControl,
    // HostTwoParts_OpenView_LaterPartTwoExtensions); beside the SetFlag one, two writes of one flag: main's `=><`.
    [Test]
    procedure AddHost_OpenView_PartFirstRow_Measured()
    var
        H: TestPage "NB OFR Add Host";
        Row: Record "NB OFR Row";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        H.Close();
        ExpectFirstFind('F:=>=Yes@a');
    end;

    [Test]
    procedure FlagAddHost_OpenView_PartFirstRow()
    var
        H: TestPage "NB OFR Flag Add Host";
        Row: Record "NB OFR Row";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        H.Close();
        ExpectFirstFind('F:=><=Yes@Ba');
    end;

    // Review round 15 (H2): the R4 target with a Code Name, a host table with an InitValue: main's `=><`.
    [Test]
    procedure CodeR4Host_OpenView_PartFirstRow()
    var
        H: TestPage "NB OFR Code R4 Host";
        CodeRow: Record "NB OFR Code Row";
    begin
        Initialize(Mode::FirstRow);
        InsertCodeRows();
        H.OpenView();
        H.Close();
        CodeRow.Get('R4');
        CodeRow.Delete();
        Log.Clear();
        H.OpenView();
        H.Close();
        ExpectFirstFind('F:=><=Yes');
    end;

    [Test]
    procedure InitHost_OpenView_PartFirstRow()
    var
        H: TestPage "NB OFR Init Host";
        Row: Record "NB OFR Row";
    begin
        Initialize(Mode::FirstRow);
        Log.InsertRows(Row);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        H.Close();
        ExpectFirstFind('F:=><=Yes');
    end;

    local procedure InsertCodeRows()
    var
        CodeRow: Record "NB OFR Code Row";
    begin
        CodeRow.DeleteAll();
        CodeRow."No." := 'R1';
        CodeRow.Insert();
        CodeRow."No." := 'R2';
        CodeRow.Insert();
        CodeRow."No." := 'R3';
        CodeRow.Insert();
    end;

    local procedure DeleteR4Two()
    var
        Two: Record "NB OFR Row Two";
    begin
        Two.DeleteAll();
    end;

    [MessageHandler]
    procedure LaterMessage(Msg: Text)
    begin
    end;

    // Review round 20 (HIGH 1): a WorkDate write in the `=>` branch is not measured: main's `=><`, the WorkDate as before.
    // A read of the WorkDate is served.
    [Test]
    procedure List_OpenView_FirstRow_SetWorkDateKeepsMain()
    var
        P: TestPage "NB OFR Set WorkDate List";
    begin
        Initialize(Mode::FirstRow);
        WarmListIn(Mode::FirstRow);
        WorkDate(20260101D);
        P.OpenView();
        P.Close();
        ExpectFirstFind('F:=><=Yes');
        if WorkDate() <> 20260101D then
            Error('WorkDate %1, log %2', WorkDate(), Log.Dump());
    end;

    [Test]
    procedure List_OpenView_FirstRow_ReadWorkDate_Measured()
    var
        P: TestPage "NB OFR Read WorkDate List";
    begin
        Initialize(Mode::FirstRow);
        WarmListIn(Mode::FirstRow);
        WorkDate(20260101D);
        P.OpenView();
        P.Close();
        ExpectFirstFind('F:=>=Yes');
        if WorkDate() <> 20260101D then
            Error('WorkDate %1, log %2', WorkDate(), Log.Dump());
    end;

    // A changed field is measured on a List opened with OpenView only.
    [Test]
    procedure List_OpenEdit_AssignSystemId_MissKeepsMain()
    var
        P: TestPage "NB OFR Miss List";
    begin
        Initialize(Mode::AssignSystemId);
        WarmListIn(Mode::AssignSystemId);
        P.OpenEdit();
        P.Close();
        ExpectFirstFind('F:=><=Yes');
    end;

    // As above, a calculated count.
    [Test]
    procedure List_OpenEdit_CalcCountTwoLines_MissKeepsMain()
    var
        P: TestPage "NB OFR Miss List";
        Line: Record "NB OFR Line";
    begin
        Initialize(Mode::CalcCountTwoLines);
        Line.DeleteAll();
        Line."Row No." := 'R1';
        Line."Line No." := 10;
        Line.Insert();
        WarmListIn(Mode::CalcCountTwoLines);
        P.OpenEdit();
        P.Close();
        ExpectFirstFind('F:=><=Yes');
    end;

    // A false answer over a database source is measured on OpenView only.
    [Test]
    procedure RealList_OpenEdit_FirstRow_MissKeepsMain()
    var
        Row: Record "NB OFR Row";
        P: TestPage "NB OFR Real Miss List";
    begin
        Initialize(Mode::SecondRow);
        Log.InsertRows(Row);
        WarmListIn(Mode::FirstRow);
        P.OpenEdit();
        P.Close();
        ExpectFirstFind('F:=><=Yes');
    end;

    // A false answer over an assigned Date FlowFilter is measured over a temporary source only.
    [Test]
    procedure RealList_OpenView_AssignFlowFilter_MissKeepsMain()
    var
        Row: Record "NB OFR Row";
        P: TestPage "NB OFR Real Miss List";
    begin
        Initialize(Mode::SecondRow);
        Log.InsertRows(Row);
        WarmListIn(Mode::AssignFlowFilter);
        P.OpenView();
        P.Close();
        ExpectFirstFind('F:=><=Yes');
    end;

    // A false answer in a filtered view is measured on OpenView only.
    [Test]
    procedure List_OpenEdit_Filtered_MissKeepsMain()
    var
        P: TestPage "NB OFR Miss List";
    begin
        Initialize(Mode::Filtered);
        WarmListIn(Mode::Filtered);
        P.OpenEdit();
        P.Close();
        ExpectFirstFind('F:=><=Yes');
    end;

    // A find with a Which no cell runs.
    [Test]
    procedure List_OpenView_FirstRow_FindMinusBodyKeepsMain()
    var
        P: TestPage "NB OFR Minus List";
    begin
        Initialize(Mode::FirstRow);
        WarmListIn(Mode::FirstRow);
        P.OpenView();
        P.Close();
        ExpectFirstFind('F:=><=Yes');
    end;

    // Two kinds of find on one path: no cell runs them.
    [Test]
    procedure List_OpenView_AssignSystemId_TwoFindsThenMissKeepsMain()
    var
        P: TestPage "NB OFR Two Finds List";
    begin
        Initialize(Mode::AssignSystemId);
        WarmListIn(Mode::AssignSystemId);
        P.OpenView();
        P.Close();
        ExpectFirstFind('F:=><=Yes');
    end;

    // True with no find over a changed Rec, off OpenView.
    [Test]
    procedure List_OpenEdit_AssignSystemId_IgnoringBodyKeepsMain()
    var
        P: TestPage "NB OFR Ignoring List";
    begin
        Initialize(Mode::AssignSystemId);
        WarmListIn(Mode::AssignSystemId);
        P.OpenEdit();
        P.Close();
        ExpectFirstFind('F:=><=Yes');
    end;

    // A comparison over a count, off OpenView.
    [Test]
    procedure List_OpenEdit_CalcCountTwoLines_ComparedCountKeepsMain()
    var
        P: TestPage "NB OFR Lines List";
        Line: Record "NB OFR Line";
    begin
        Initialize(Mode::CalcCountTwoLines);
        Line.DeleteAll();
        Line."Row No." := 'R1';
        Line."Line No." := 10;
        Line.Insert();
        WarmListIn(Mode::CalcCountTwoLines);
        P.OpenEdit();
        P.Close();
        ExpectFirstFind('F:=><=Yes');
    end;

    // A global answer over SystemId, off OpenView.
    [Test]
    procedure List_OpenEdit_AssignSystemId_GlobalAnswerKeepsMain()
    var
        P: TestPage "NB OFR Global Answer List";
    begin
        Initialize(Mode::AssignSystemId);
        WarmListIn(Mode::AssignSystemId);
        P.OpenEdit();
        P.Close();
        ExpectFirstFind('F:=><=Yes');
    end;

    // Reading an assigned Date FlowFilter is measured over a temporary source only.
    [Test]
    procedure RealList_OpenView_AssignFlowFilter_ReadingBodyKeepsMain()
    var
        Row: Record "NB OFR Row";
        P: TestPage "NB OFR Real Date Filter List";
    begin
        Initialize(Mode::SecondRow);
        Log.InsertRows(Row);
        WarmListIn(Mode::AssignFlowFilter);
        P.OpenView();
        P.Close();
        ExpectFirstFind('F:=><=Yes');
    end;

    // FindLast over a count, off OpenView.
    [Test]
    procedure List_OpenEdit_CalcCountTwoLines_LastRowBodyKeepsMain()
    var
        P: TestPage "NB OFR Last List";
        Line: Record "NB OFR Line";
    begin
        Initialize(Mode::CalcCountTwoLines);
        Line.DeleteAll();
        Line."Row No." := 'R1';
        Line."Line No." := 10;
        Line.Insert();
        WarmListIn(Mode::CalcCountTwoLines);
        P.OpenEdit();
        P.Close();
        ExpectFirstFind('F:=><=Yes');
    end;

    // A count outside the counted key, off OpenView.
    [Test]
    procedure List_OpenEdit_AssignCountAltColumnKeepsMain()
    var
        P: TestPage "NB OFR List";
    begin
        Initialize(Mode::AssignCountAltColumn);
        WarmListIn(Mode::AssignCountAltColumn);
        P.OpenEdit();
        P.Close();
        ExpectFirstFind('F:=><=Yes');
    end;
}
