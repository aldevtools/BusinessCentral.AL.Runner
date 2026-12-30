// Scope: in-scope (Cloud-compatible)
// Fixtures used: local behavior-defining objects
// BC versions: 27, 28, 29
// Facts: Corpus PR 2374 measures the empty display, part reads and the follow-up key and marker actions.
// Not measured: Other part types, other key shapes, and write paths outside the two AssistEdit calls.

// local object: the saved Document, linked CardPart, row trigger and layout extension are the measured shape.
table 59066 "PAG ON Assist Header"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; "Detail Code"; Code[20]) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

// local object: the saved Document, linked CardPart, row trigger and layout extension are the measured shape.
table 59067 "PAG ON Assist Detail Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Code; Code[20]) { }
        field(2; "Before Assist"; Code[20]) { }
        field(3; Marker; Integer) { }
    }
    keys { key(PK; Code) { Clustered = true; } }
}

// local object: the saved Document, linked CardPart, row trigger and layout extension are the measured shape.
page 59068 "PAG ON Assist Detail"
{
    PageType = CardPart;
    SourceTable = "PAG ON Assist Detail Row";
    ApplicationArea = All;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(Code; Rec.Code)
                {
                    Editable = false;
                    trigger OnAssistEdit()
                    var
                        Detail: Record "PAG ON Assist Detail Row";
                        FilterGroup: Integer;
                        DetailCode: Text;
                    begin
                        if Rec.Code = '' then
                            exit;
                        FilterGroup := Rec.FilterGroup();
                        Rec.FilterGroup(4);
                        DetailCode := Rec.GetFilter(Code);
                        Rec.FilterGroup(FilterGroup);

                        Detail.Code := CopyStr(DetailCode, 1, MaxStrLen(Detail.Code));
                        Detail."Before Assist" := Rec.Code;
                        Detail.Marker := 1;
                        Detail.Insert(true);
                        Rec := Detail;
                        Rec."Before Assist" := 'LOCAL';
                    end;
                }
                field(Marker; Rec.Marker)
                {
                    trigger OnAssistEdit()
                    begin
                        Rec.Marker += 1;
                        Rec.Modify();
                        CurrPage.Update(false);
                    end;
                }
            }
        }
    }

    trigger OnAfterGetCurrRecord()
    begin
        DisplayMarker := Rec.Marker;
    end;

    var
        DisplayMarker: Integer;
}

// local object: the saved Document, linked CardPart, row trigger and layout extension are the measured shape.
pageextension 59071 "PAG ON Assist Layout" extends "PAG ON Assist Detail"
{
    layout
    {
        addlast(General)
        {
            field(AssistInput; Rec."Before Assist") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetCurrRecord()
    begin
        LastCode := Rec.Code;
    end;

    var
        LastCode: Code[20];
}

// local object: the saved Document, linked CardPart, row trigger and layout extension are the measured shape.
page 59069 "PAG ON Assist Document"
{
    PageType = Document;
    SourceTable = "PAG ON Assist Header";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(Id; Rec.Id) { }
                field("Detail Code"; Rec."Detail Code") { }
            }
            part(Detail; "PAG ON Assist Detail")
            {
                SubPageLink = Code = field("Detail Code");
                UpdatePropagation = Both;
            }
        }
    }
}

// local object: the saved Document, linked CardPart, row trigger and layout extension are the measured shape.
codeunit 59070 "PAG OpenNew Assist Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure OpenNewAssistEditReceivesTheLinkedKey()
    var
        Detail: Record "PAG ON Assist Detail Row";
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        // [GIVEN] An empty CardPart linked to a stored OpenNew document.
        OpenHost(Host, 1, 'DETAIL-A');

        // [WHEN] AssistEdit runs on the part's primary key.

        Host.Detail.Code.AssistEdit();
        // [THEN] The inserted detail records the exact key that the trigger received.
        Detail.Get('DETAIL-A');
        Detail.TestField("Before Assist", 'DETAIL-A');
        Detail.TestField(Marker, 1);
        Host.Close();
    end;

    [Test]
    procedure OpenNewTrackingAssistUsesReturnedDetail()
    var
        Detail: Record "PAG ON Assist Detail Row";
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        // [GIVEN] The first AssistEdit creates and returns a detail with a different buffer value.
        OpenHost(Host, 2, 'DETAIL-B');
        Host.Detail.Code.AssistEdit();

        // [WHEN] The test invokes AssistEdit on the part's marker.
        Host.Detail.Marker.AssistEdit();

        // [THEN] The trigger updates the same stored detail.
        Host.Detail.Marker.AssertEquals(2);
        Detail.Get('DETAIL-B');
        Detail.TestField(Marker, 2);
        Host.Close();
    end;

    local procedure OpenHost(var Host: TestPage "PAG ON Assist Document"; Id: Integer; DetailCode: Code[20])
    var
        Header: Record "PAG ON Assist Header";
    begin
        Host.OpenNew();
        Host.Id.SetValue(Id);
        Host."Detail Code".SetValue(DetailCode);
        Header.Get(Id);
    end;

    local procedure Initialize()
    var
        Header: Record "PAG ON Assist Header";
        Detail: Record "PAG ON Assist Detail Row";
    begin
        Detail.DeleteAll();
        Header.DeleteAll();
    end;

    [Test]
    procedure AssistEdit_FirstCall_ShowsBlankWhileInputIsStored()
    var
        Host: TestPage "PAG ON Assist Document";
        Detail: Record "PAG ON Assist Detail Row";
    begin
        Initialize();
        // [GIVEN] A saved host links to an empty detail.
        OpenHost(Host, 1, 'DETAIL-A');

        // [WHEN] Insert the detail and assign a different buffer value.
        Host.Detail.Code.AssistEdit();

        // [THEN] The input is populated in storage while the page still displays a blank.
        Detail.Get('DETAIL-A');
        Detail.TestField("Before Assist", 'DETAIL-A');
        Host.Detail.AssistInput.AssertEquals('');
        Host.Close();
    end;

    [Test]
    procedure AssistEdit_SecondCall_PreservesStoredInput()
    var
        Host: TestPage "PAG ON Assist Document";
        Detail: Record "PAG ON Assist Detail Row";
    begin
        Initialize();
        // [GIVEN] The first action inserts DETAIL-B and returns a buffer with LOCAL.
        OpenHost(Host, 2, 'DETAIL-B');
        Host.Detail.Code.AssistEdit();

        // [WHEN] The marker action modifies the returned detail.
        Host.Detail.Marker.AssistEdit();

        // [THEN] The stored row retains the inserted input.
        Detail.Get('DETAIL-B');
        Detail.TestField("Before Assist", 'DETAIL-B');
        Host.Close();
    end;

    [Test]
    procedure AssistEdit_SecondCall_DisplaysStoredInput()
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        // [GIVEN] The first action inserts DETAIL-B and returns a buffer with LOCAL.
        OpenHost(Host, 2, 'DETAIL-B');
        Host.Detail.Code.AssistEdit();

        // [WHEN] The marker action modifies the returned detail.
        Host.Detail.Marker.AssistEdit();

        // [THEN] The page displays the stored input.
        Host.Detail.AssistInput.AssertEquals('DETAIL-B');
        Host.Close();
    end;

    [Test]
    procedure AssistEdit_OneLetter_InsertsLinkedKey()
    begin
        Initialize();
        CheckLinkedKey(1, 'A', 'A');
    end;

    [Test]
    procedure AssistEdit_NineteenLetters_InsertsLinkedKey()
    begin
        Initialize();
        CheckLinkedKey(1, 'ABCDEFGHIJKLMNOPQRS', 'ABCDEFGHIJKLMNOPQRS');
    end;

    [Test]
    procedure AssistEdit_FullWidth_InsertsLinkedKey()
    begin
        Initialize();
        CheckLinkedKey(1, 'ABCDEFGHIJKLMNOPQRST', 'ABCDEFGHIJKLMNOPQRST');
    end;

    [Test]
    procedure AssistEdit_LeadingHyphen_InsertsLinkedKey()
    begin
        Initialize();
        CheckLinkedKey(1, '-DETAIL', '-DETAIL');
    end;

    [Test]
    procedure AssistEdit_HyphenOnly_InsertsLinkedKey()
    begin
        Initialize();
        CheckLinkedKey(1, '-', '-');
    end;

    local procedure CheckLinkedKey(HeaderId: Integer; Input: Text; Expected: Code[20])
    var
        Host: TestPage "PAG ON Assist Document";
        Detail: Record "PAG ON Assist Detail Row";
    begin
        Host.OpenNew();
        Host.Id.SetValue(HeaderId);
        Host."Detail Code".SetValue(Input);
        Host.Detail.Code.AssistEdit();

        Detail.Get(Expected);
        Detail.TestField("Before Assist", Expected);
        Host.Close();
    end;

    [Test]
    procedure AssistEdit_ImmediateCodeRead_ThenMarker()
    var
        Host: TestPage "PAG ON Assist Document";
        Shown: Text;
    begin
        Initialize();
        InsertLinkedDetail(Host);
        Shown := Host.Detail.Code.Value();
        CheckMarkerAfterRead(Host, Shown);
    end;

    [Test]
    procedure AssistEdit_ImmediateMarkerRead_ThenMarker()
    var
        Host: TestPage "PAG ON Assist Document";
        Shown: Text;
    begin
        Initialize();
        InsertLinkedDetail(Host);
        Shown := Host.Detail.Marker.Value();
        CheckMarkerAfterRead(Host, Shown);
    end;

    [Test]
    procedure AssistEdit_ImmediateInputRead_ThenMarker()
    var
        Host: TestPage "PAG ON Assist Document";
        Shown: Text;
    begin
        Initialize();
        InsertLinkedDetail(Host);
        Shown := Host.Detail.AssistInput.Value();
        CheckMarkerAfterRead(Host, Shown);
    end;

    [Test]
    procedure AssistEdit_AssertCode_ThenMarker()
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        InsertLinkedDetail(Host);
        Host.Detail.Code.AssertEquals('');
        CheckStoredMarker(Host);
    end;

    [Test]
    procedure AssistEdit_AssertMarker_ThenMarker()
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        InsertLinkedDetail(Host);
        Host.Detail.Marker.AssertEquals('');
        CheckStoredMarker(Host);
    end;

    [Test]
    procedure AssistEdit_AssertAssistInput_ThenMarker()
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        InsertLinkedDetail(Host);
        Host.Detail.AssistInput.AssertEquals('');
        CheckStoredMarker(Host);
    end;

    [Test]
    procedure AssistEdit_MixedReads_ThenMarker()
    var
        Host: TestPage "PAG ON Assist Document";
        Index: Integer;
    begin
        Initialize();
        InsertLinkedDetail(Host);
        for Index := 1 to 3 do begin
            Host.Detail.Code.AssertEquals('');
            Host.Detail.Marker.AssertEquals('');
            Host.Detail.AssistInput.AssertEquals('');
        end;
        CheckStoredMarker(Host);
    end;

    [Test]
    procedure AssistEdit_SecondKey_PreservesInsertedRow()
    var
        Host: TestPage "PAG ON Assist Document";
        Detail: Record "PAG ON Assist Detail Row";
        MessageText: Text;
    begin
        Initialize();
        // [GIVEN] The linked key has already been inserted.
        InsertLinkedDetail(Host);

        // [WHEN] The same key action is invoked again without reading the part.
        ClearLastError();
        if TryRepeatKey(Host) then
            Error('The second key action completed without a duplicate-key error.');
        MessageText := GetLastErrorText();

        // [THEN] The duplicate names the detail key and leaves the original row intact.
        if (StrPos(MessageText, 'already exists') = 0) or (StrPos(MessageText, 'DETAIL-A') = 0) then
            Error('Unexpected second key error: %1', MessageText);
        Detail.Get('DETAIL-A');
        Detail.TestField("Before Assist", 'DETAIL-A');
        Detail.TestField(Marker, 1);
        Host.Close();
    end;

    [TryFunction]
    local procedure TryMarker(var Host: TestPage "PAG ON Assist Document")
    begin
        Host.Detail.Marker.AssistEdit();
    end;

    [TryFunction]
    local procedure TryRepeatKey(var Host: TestPage "PAG ON Assist Document")
    begin
        Host.Detail.Code.AssistEdit();
    end;

    local procedure InsertLinkedDetail(var Host: TestPage "PAG ON Assist Document")
    begin
        OpenHost(Host, 1, 'DETAIL-A');
        Host.Detail.Code.AssistEdit();
    end;

    local procedure CheckMarkerAfterRead(var Host: TestPage "PAG ON Assist Document"; Shown: Text)
    begin
        if Shown <> '' then
            Error('The field showed "%1" before the marker action.', Shown);
        CheckStoredMarker(Host);
    end;

    local procedure CheckStoredMarker(var Host: TestPage "PAG ON Assist Document")
    var
        Detail: Record "PAG ON Assist Detail Row";
    begin
        Host.Detail.Marker.AssistEdit();
        Host.Detail.AssistInput.AssertEquals('DETAIL-A');
        Host.Detail.Code.AssertEquals('DETAIL-A');
        Host.Detail.Marker.AssertEquals(2);
        Detail.Get('DETAIL-A');
        Detail.TestField("Before Assist", 'DETAIL-A');
        Detail.TestField(Marker, 2);
        Host.Close();
    end;

    [Test]
    procedure AssistEdit_HostIdRead_ThenMarker()
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        InsertLinkedDetail(Host);
        if Host.Id.Value() <> '1' then
            Error('Expected the saved header.');
        CheckStoredMarker(Host);
    end;

    [Test]
    procedure AssistEdit_HostIdAssertion_ThenMarker()
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        InsertLinkedDetail(Host);
        Host.Id.AssertEquals(1);
        CheckStoredMarker(Host);
    end;

    [Test]
    procedure AssistEdit_HostLinkRead_ThenMarker()
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        InsertLinkedDetail(Host);
        if Host."Detail Code".Value() <> 'DETAIL-A' then
            Error('Expected the saved link.');
        CheckStoredMarker(Host);
    end;

    [Test]
    procedure AssistEdit_HostLinkAssertion_ThenMarker()
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        InsertLinkedDetail(Host);
        Host."Detail Code".AssertEquals('DETAIL-A');
        CheckStoredMarker(Host);
    end;

    [Test]
    procedure AssistEdit_Visible_ThenMarker()
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        InsertLinkedDetail(Host);
        if not Host.Detail.Code.Visible() then
            Error('Expected a visible key.');
        CheckStoredMarker(Host);
    end;

    [Test]
    procedure AssistEdit_Enabled_ThenMarker()
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        InsertLinkedDetail(Host);
        if not Host.Detail.Marker.Enabled() then
            Error('Expected an enabled marker.');
        CheckStoredMarker(Host);
    end;

    [Test]
    procedure AssistEdit_Editable_ThenMarker()
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        InsertLinkedDetail(Host);
        if Host.Detail.Code.Editable() then
            Error('The key should be read-only.');
        CheckStoredMarker(Host);
    end;

    [Test]
    procedure AssistEdit_TypedMarker_ThenMarker()
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        InsertLinkedDetail(Host);
        if Host.Detail.Marker.AsInteger() <> 0 then
            Error('Expected the blank marker to read as zero.');
        CheckStoredMarker(Host);
    end;

    [Test]
    procedure AssistEdit_HostFirst_ThenMarker()
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        InsertLinkedDetail(Host);
        if not Host.First() then
            Error('Expected the saved header to be first.');
        CheckStoredMarker(Host);
    end;

    [Test]
    procedure AssistEdit_HostNext_ThenMarker()
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        InsertLinkedDetail(Host);
        if Host.Next() then
            Error('Expected only the saved header.');
        CheckStoredMarker(Host);
    end;

    [Test]
    procedure AssistEdit_ThirdKey_ReportsDuplicate()
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        InsertLinkedDetail(Host);
        CheckDuplicateKey(Host);
        CheckDuplicateKey(Host);
        CheckPart(Host, 'DETAIL-A', '1', 'DETAIL-A');
        CheckOriginalDetail();
        Host.Close();
    end;

    [Test]
    procedure AssistEdit_FailedKey_ThenMarker()
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        InsertLinkedDetail(Host);
        CheckDuplicateKey(Host);
        CheckStoredMarker(Host);
    end;

    [Test]
    procedure AssistEdit_ReadsAfterFailedKey_ThenMarker()
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        InsertLinkedDetail(Host);
        CheckDuplicateKey(Host);
        CheckPart(Host, 'DETAIL-A', '1', 'DETAIL-A');
        CheckStoredMarker(Host);
    end;

    [Test]
    procedure AssistEdit_MixedReads_ThenThirdKey()
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        InsertLinkedDetail(Host);
        Host.Id.AssertEquals(1);
        CheckPart(Host, '', '', '');
        CheckDuplicateKey(Host);
        CheckPart(Host, 'DETAIL-A', '1', 'DETAIL-A');
        CheckDuplicateKey(Host);
        CheckPart(Host, 'DETAIL-A', '1', 'DETAIL-A');
        CheckOriginalDetail();
        Host.Close();
    end;

    local procedure CheckDuplicateKey(var Host: TestPage "PAG ON Assist Document")
    var
        MessageText: Text;
    begin
        ClearLastError();
        if TryRepeatKey(Host) then
            Error('Expected the key action to reject the duplicate.');
        MessageText := GetLastErrorText();
        if (StrPos(MessageText, 'already exists') = 0) or (StrPos(MessageText, 'DETAIL-A') = 0) then
            Error('Unexpected duplicate error: %1', MessageText);
    end;

    local procedure CheckOriginalDetail()
    var
        Detail: Record "PAG ON Assist Detail Row";
    begin
        Detail.Get('DETAIL-A');
        Detail.TestField(Marker, 1);
        Detail.TestField("Before Assist", 'DETAIL-A');
    end;

    local procedure CheckPart(var Host: TestPage "PAG ON Assist Document"; ExpectedCode: Text; ExpectedMarker: Text; ExpectedInput: Text)
    var
        ShownCode: Text;
        ShownMarker: Text;
        ShownInput: Text;
    begin
        ShownCode := Host.Detail.Code.Value();
        ShownMarker := Host.Detail.Marker.Value();
        ShownInput := Host.Detail.AssistInput.Value();
        if (ShownCode <> ExpectedCode) or (ShownMarker <> ExpectedMarker) or (ShownInput <> ExpectedInput) then
            Error('The part shows code "%1", marker "%2", input "%3".', ShownCode, ShownMarker, ShownInput);
    end;

    [Test]
    procedure AssistEdit_Modify_ThenMarker()
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        InsertLinkedDetail(Host);
        CheckModifiedDetail(Host, false);
    end;

    [Test]
    procedure AssistEdit_ReadThenModify_ThenMarker()
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        InsertLinkedDetail(Host);
        Host.Detail.AssistInput.AssertEquals('');
        CheckModifiedDetail(Host, false);
    end;

    [Test]
    procedure AssistEdit_ModifyBothFields_ThenMarker()
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        InsertLinkedDetail(Host);
        CheckModifiedDetail(Host, true);
    end;

    [Test]
    procedure AssistEdit_ReadThenModifyBothFields_ThenMarker()
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        InsertLinkedDetail(Host);
        Host.Detail.AssistInput.AssertEquals('');
        CheckModifiedDetail(Host, true);
    end;

    [Test]
    procedure AssistEdit_Delete_ThenMarker()
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        InsertLinkedDetail(Host);
        CheckDeletedDetail(Host, false);
    end;

    [Test]
    procedure AssistEdit_ReadThenDelete_ThenMarker()
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        InsertLinkedDetail(Host);
        Host.Detail.AssistInput.AssertEquals('');
        CheckDeletedDetail(Host, false);
    end;

    [Test]
    procedure AssistEdit_DeleteAll_ThenMarker()
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        InsertLinkedDetail(Host);
        CheckDeletedDetail(Host, true);
    end;

    [Test]
    procedure AssistEdit_ReadThenDeleteAll_ThenMarker()
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        InsertLinkedDetail(Host);
        Host.Detail.AssistInput.AssertEquals('');
        CheckDeletedDetail(Host, true);
    end;

    local procedure CheckModifiedDetail(var Host: TestPage "PAG ON Assist Document"; ChangeInput: Boolean)
    var
        Detail: Record "PAG ON Assist Detail Row";
        ExpectedInput: Code[20];
    begin
        // [GIVEN] A test write after the key action, independent of the page buffer.
        Detail.Get('DETAIL-A');
        Detail.Marker := 5;
        if ChangeInput then
            Detail."Before Assist" := 'EXTERNAL';
        ExpectedInput := Detail."Before Assist";
        Detail.Modify();

        // [WHEN] Increment the marker on the linked part.
        Host.Detail.Marker.AssistEdit();

        // [THEN] Check the stored image and the page after the update.
        Detail.Get('DETAIL-A');
        if (Detail.Marker <> 6) or (Detail."Before Assist" <> ExpectedInput) then
            Error('Stored marker %1 with input "%2".', Detail.Marker, Detail."Before Assist");
        Host.Detail.Marker.AssertEquals(6);
        Host.Detail.AssistInput.AssertEquals(ExpectedInput);
        Host.Detail.Code.AssertEquals('DETAIL-A');
        Host.Close();
    end;

    local procedure CheckDeletedDetail(var Host: TestPage "PAG ON Assist Document"; AllRows: Boolean)
    var
        Detail: Record "PAG ON Assist Detail Row";
        MessageText: Text;
    begin
        // [GIVEN] Remove the inserted row outside the page.
        Detail.Get('DETAIL-A');
        if AllRows then
            Detail.DeleteAll()
        else
            Detail.Delete();

        // [WHEN] Observe the action without rolling back the deletion.
        ClearLastError();
        if TryMarker(Host) then
            Error('Marker unexpectedly succeeded after deletion.');
        MessageText := GetLastErrorText();

        // [THEN] The missing record error names the key and no row is recreated.
        if (StrPos(MessageText, 'does not exist') = 0) or (StrPos(MessageText, 'DETAIL-A') = 0) then
            Error('Unexpected marker error: %1', MessageText);
        if not Detail.IsEmpty() then
            Error('The marker action recreated the deleted detail.');
        Host.Close();
    end;

    [Test]
    procedure AssistEdit_DeleteThenKey_ReinsertsLinkedRow()
    // CLAIM: After Delete, the key action inserts the linked detail again and the controls are blank.
    var
        Host: TestPage "PAG ON Assist Document";
        Detail: Record "PAG ON Assist Detail Row";
    begin
        Initialize();
        InsertLinkedDetail(Host);
        Detail.Get('DETAIL-A');
        Detail.Delete();
        Host.Detail.Code.AssistEdit();
        CheckOriginalDetail();
        CheckPart(Host, '', '', '');
        Host.Close();
    end;

    [Test]
    procedure AssistEdit_DeleteAllThenKey_ReinsertsLinkedRow()
    // CLAIM: After DeleteAll, the key action inserts the linked detail again and the controls are blank.
    var
        Host: TestPage "PAG ON Assist Document";
        Detail: Record "PAG ON Assist Detail Row";
    begin
        Initialize();
        InsertLinkedDetail(Host);
        Detail.Get('DETAIL-A');
        Detail.DeleteAll();
        Host.Detail.Code.AssistEdit();
        CheckOriginalDetail();
        CheckPart(Host, '', '', '');
        Host.Close();
    end;

    [Test]
    procedure AssistEdit_DeleteThenFailedMarker_ShowsEmptyPart()
    // CLAIM: A failed marker action on a deleted detail leaves the table and all three controls empty.
    var
        Host: TestPage "PAG ON Assist Document";
        Detail: Record "PAG ON Assist Detail Row";
    begin
        Initialize();
        InsertLinkedDetail(Host);
        Detail.Get('DETAIL-A');
        Detail.Delete();
        ClearLastError();
        if TryMarker(Host) then
            Error('Marker unexpectedly succeeded after deletion.');
        if GetLastErrorText() <> 'The PAG ON Assist Detail Row does not exist. Identification fields and values: Code=''DETAIL-A''' then
            Error('Unexpected marker error [%1].', GetLastErrorText());
        if not Detail.IsEmpty() then
            Error('Marker recreated the detail.');
        CheckPart(Host, '', '', '');
        Host.Close();
    end;

    [Test]
    procedure AssistEdit_DeleteAllThenFailedMarker_ShowsEmptyPart()
    // CLAIM: A failed marker action after DeleteAll leaves each control and the table empty.
    var
        Host: TestPage "PAG ON Assist Document";
        Detail: Record "PAG ON Assist Detail Row";
    begin
        Initialize();
        InsertLinkedDetail(Host);
        Detail.Get('DETAIL-A');
        Detail.DeleteAll();
        ClearLastError();
        if TryMarker(Host) then
            Error('Marker unexpectedly succeeded after deletion.');
        if GetLastErrorText() <> 'The PAG ON Assist Detail Row does not exist. Identification fields and values: Code=''DETAIL-A''' then
            Error('Unexpected marker error [%1].', GetLastErrorText());
        if not Detail.IsEmpty() then
            Error('Marker recreated the detail.');
        CheckPart(Host, '', '', '');
        Host.Close();
    end;

    [Test]
    procedure AssistEdit_FailedMarkerThenKey_ReinsertsLinkedRow()
    // CLAIM: The key action after the missing-row error restores the detail with blank controls without an intervening part read.
    var
        Host: TestPage "PAG ON Assist Document";
        Detail: Record "PAG ON Assist Detail Row";
    begin
        Initialize();
        InsertLinkedDetail(Host);
        Detail.Get('DETAIL-A');
        Detail.Delete();
        ClearLastError();
        if TryMarker(Host) then
            Error('Marker unexpectedly succeeded after deletion.');
        if GetLastErrorText() <> 'The PAG ON Assist Detail Row does not exist. Identification fields and values: Code=''DETAIL-A''' then
            Error('Unexpected marker error [%1].', GetLastErrorText());
        if not Detail.IsEmpty() then
            Error('Marker recreated the detail.');
        Host.Detail.Code.AssistEdit();
        CheckOriginalDetail();
        CheckPart(Host, '', '', '');
        Host.Close();
    end;

    [Test]
    procedure AssistEdit_FailedMarkerReadThenKey_ReinsertsLinkedRow()
    // CLAIM: The key action after the missing-row error restores the detail with blank controls after reading the part.
    var
        Host: TestPage "PAG ON Assist Document";
        Detail: Record "PAG ON Assist Detail Row";
    begin
        Initialize();
        InsertLinkedDetail(Host);
        Detail.Get('DETAIL-A');
        Detail.Delete();
        ClearLastError();
        if TryMarker(Host) then
            Error('Marker unexpectedly succeeded after deletion.');
        if GetLastErrorText() <> 'The PAG ON Assist Detail Row does not exist. Identification fields and values: Code=''DETAIL-A''' then
            Error('Unexpected marker error [%1].', GetLastErrorText());
        if not Detail.IsEmpty() then
            Error('Marker recreated the detail.');
        CheckPart(Host, '', '', '');
        Host.Detail.Code.AssistEdit();
        CheckOriginalDetail();
        CheckPart(Host, '', '', '');
        Host.Close();
    end;

    [Test]
    procedure AssistEdit_ReinsertThenMarker_UpdatesNewRow()
    // CLAIM: After reinsertion the marker action updates the replacement row and displays its stored input.
    var
        Host: TestPage "PAG ON Assist Document";
        Detail: Record "PAG ON Assist Detail Row";
    begin
        Initialize();
        InsertLinkedDetail(Host);
        Detail.Get('DETAIL-A');
        Detail.Delete();
        Host.Detail.Code.AssistEdit();
        CheckOriginalDetail();
        CheckPart(Host, '', '', '');
        Host.Detail.Marker.AssistEdit();
        Detail.Get('DETAIL-A');
        Detail.TestField(Marker, 2);
        Detail.TestField("Before Assist", 'DETAIL-A');
        CheckPart(Host, 'DETAIL-A', '2', 'DETAIL-A');
        Host.Close();
    end;

    [Test]
    procedure AssistEdit_MarkerThenKey_RejectsDuplicate()
    // CLAIM: After Marker, the key action fails inside the try call and leaves the stored and displayed marker at 2.
    var
        Host: TestPage "PAG ON Assist Document";
        Detail: Record "PAG ON Assist Detail Row";
    begin
        Initialize();
        InsertLinkedDetail(Host);
        Host.Detail.Marker.AssistEdit();
        CheckDuplicateKey(Host);
        Detail.Get('DETAIL-A');
        Detail.TestField(Marker, 2);
        Detail.TestField("Before Assist", 'DETAIL-A');
        CheckPart(Host, 'DETAIL-A', '2', 'DETAIL-A');
        Host.Close();
    end;

    [Test]
    procedure AssistEdit_ModifyThenKey_RejectsDuplicate()
    // CLAIM: After Modify, the key action fails inside the try call and leaves the stored and displayed marker at 5.
    var
        Host: TestPage "PAG ON Assist Document";
        Detail: Record "PAG ON Assist Detail Row";
    begin
        Initialize();
        InsertLinkedDetail(Host);
        Detail.Get('DETAIL-A');
        Detail.Marker := 5;
        Detail."Before Assist" := 'EXTERNAL';
        Detail.Modify();
        CheckDuplicateKey(Host);
        Detail.Get('DETAIL-A');
        Detail.TestField(Marker, 5);
        Detail.TestField("Before Assist", 'EXTERNAL');
        CheckPart(Host, 'DETAIL-A', '5', 'EXTERNAL');
        Host.Close();
    end;

    [Test]
    procedure AssistEdit_PartFirstThenKey_RejectsDuplicate()
    // CLAIM: After PartFirst, the key action fails inside the try call and leaves the stored and displayed marker at 1.
    var
        Host: TestPage "PAG ON Assist Document";
        Detail: Record "PAG ON Assist Detail Row";
    begin
        Initialize();
        InsertLinkedDetail(Host);
        if not Host.Detail.First() then
            Error('First did not find the linked detail.');
        CheckDuplicateKey(Host);
        Detail.Get('DETAIL-A');
        Detail.TestField(Marker, 1);
        Detail.TestField("Before Assist", 'DETAIL-A');
        CheckPart(Host, 'DETAIL-A', '1', 'DETAIL-A');
        Host.Close();
    end;

    [Test]
    procedure AssistEdit_PartGoToKeyThenKey_RejectsDuplicate()
    // CLAIM: After PartGoToKey, the key action fails inside the try call and leaves the stored and displayed marker at 1.
    var
        Host: TestPage "PAG ON Assist Document";
        Detail: Record "PAG ON Assist Detail Row";
    begin
        Initialize();
        InsertLinkedDetail(Host);
        if not Host.Detail.GoToKey('DETAIL-A') then
            Error('GoToKey did not find the linked detail.');
        CheckDuplicateKey(Host);
        Detail.Get('DETAIL-A');
        Detail.TestField(Marker, 1);
        Detail.TestField("Before Assist", 'DETAIL-A');
        CheckPart(Host, 'DETAIL-A', '1', 'DETAIL-A');
        Host.Close();
    end;

    [Test]
    procedure AssistEdit_HostRoundTripThenKey_RejectsDuplicate()
    // CLAIM: After HostRoundTrip, the key action fails inside the try call and leaves the stored and displayed marker at 1.
    var
        Host: TestPage "PAG ON Assist Document";
        Header: Record "PAG ON Assist Header";
        Detail: Record "PAG ON Assist Detail Row";
    begin
        Initialize();
        InsertLinkedDetail(Host);
        Header.Id := 2;
        Header."Detail Code" := 'DETAIL-B';
        Header.Insert();
        if not Host.GoToKey(2) then
            Error('The second header was not found.');
        Host."Detail Code".AssertEquals('DETAIL-B');
        if not Host.GoToKey(1) then
            Error('The first header was not found.');
        Host."Detail Code".AssertEquals('DETAIL-A');
        CheckDuplicateKey(Host);
        Detail.Get('DETAIL-A');
        Detail.TestField(Marker, 1);
        Detail.TestField("Before Assist", 'DETAIL-A');
        CheckPart(Host, 'DETAIL-A', '1', 'DETAIL-A');
        Host.Close();
    end;

    [Test]
    procedure AssistEdit_MarkerThenDeleteThenKey_Reinserts()
    // CLAIM: After Marker and Delete, Key reinserts the row and leaves all controls blank.
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        InsertLinkedDetail(Host);
        Host.Detail.Marker.AssistEdit();
        RemovePositionedDetail(false, 2);
        CheckKeyAfterRemoval(Host, false);
    end;

    [Test]
    procedure AssistEdit_MarkerThenDeleteThenMarker_MissingRow()
    // CLAIM: After Marker and Delete, Marker reports the missing row and leaves all controls blank.
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        InsertLinkedDetail(Host);
        Host.Detail.Marker.AssistEdit();
        RemovePositionedDetail(false, 2);
        CheckMarkerAfterRemoval(Host);
    end;

    [Test]
    procedure AssistEdit_MarkerThenDeleteAllThenKey_Reinserts()
    // CLAIM: After Marker and DeleteAll, Key reinserts the row and leaves all controls blank.
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        InsertLinkedDetail(Host);
        Host.Detail.Marker.AssistEdit();
        RemovePositionedDetail(true, 2);
        CheckKeyAfterRemoval(Host, false);
    end;

    [Test]
    procedure AssistEdit_MarkerThenDeleteAllThenMarker_MissingRow()
    // CLAIM: After Marker and DeleteAll, Marker reports the missing row and leaves all controls blank.
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        InsertLinkedDetail(Host);
        Host.Detail.Marker.AssistEdit();
        RemovePositionedDetail(true, 2);
        CheckMarkerAfterRemoval(Host);
    end;

    [Test]
    procedure AssistEdit_DuplicateThenDeleteThenKey_Reinserts()
    // CLAIM: After Duplicate and Delete, Key reinserts the row and displays DETAIL-A, 1 and LOCAL.
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        InsertLinkedDetail(Host);
        CheckDuplicateKey(Host);
        RemovePositionedDetail(false, 1);
        CheckKeyAfterRemoval(Host, true);
    end;

    [Test]
    procedure AssistEdit_DuplicateThenDeleteThenMarker_MissingRow()
    // CLAIM: After Duplicate and Delete, Marker reports the missing row and leaves all controls blank.
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        InsertLinkedDetail(Host);
        CheckDuplicateKey(Host);
        RemovePositionedDetail(false, 1);
        CheckMarkerAfterRemoval(Host);
    end;

    [Test]
    procedure AssistEdit_DuplicateThenDeleteAllThenKey_Reinserts()
    // CLAIM: After Duplicate and DeleteAll, Key reinserts the row and displays DETAIL-A, 1 and LOCAL.
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        InsertLinkedDetail(Host);
        CheckDuplicateKey(Host);
        RemovePositionedDetail(true, 1);
        CheckKeyAfterRemoval(Host, true);
    end;

    [Test]
    procedure AssistEdit_DuplicateThenDeleteAllThenMarker_MissingRow()
    // CLAIM: After Duplicate and DeleteAll, Marker reports the missing row and leaves all controls blank.
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        InsertLinkedDetail(Host);
        CheckDuplicateKey(Host);
        RemovePositionedDetail(true, 1);
        CheckMarkerAfterRemoval(Host);
    end;

    [Test]
    procedure AssistEdit_FirstThenDeleteThenKey_Reinserts()
    // CLAIM: After First and Delete, Key reinserts the row and displays DETAIL-A, 1 and LOCAL.
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        InsertLinkedDetail(Host);
        if not Host.Detail.First() then
            Error('First did not find the linked detail.');
        RemovePositionedDetail(false, 1);
        CheckKeyAfterRemoval(Host, true);
    end;

    [Test]
    procedure AssistEdit_FirstThenDeleteThenMarker_MissingRow()
    // CLAIM: After First and Delete, Marker reports the missing row and leaves all controls blank.
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        InsertLinkedDetail(Host);
        if not Host.Detail.First() then
            Error('First did not find the linked detail.');
        RemovePositionedDetail(false, 1);
        CheckMarkerAfterRemoval(Host);
    end;

    [Test]
    procedure AssistEdit_FirstThenDeleteAllThenKey_Reinserts()
    // CLAIM: After First and DeleteAll, Key reinserts the row and displays DETAIL-A, 1 and LOCAL.
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        InsertLinkedDetail(Host);
        if not Host.Detail.First() then
            Error('First did not find the linked detail.');
        RemovePositionedDetail(true, 1);
        CheckKeyAfterRemoval(Host, true);
    end;

    [Test]
    procedure AssistEdit_FirstThenDeleteAllThenMarker_MissingRow()
    // CLAIM: After First and DeleteAll, Marker reports the missing row and leaves all controls blank.
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        InsertLinkedDetail(Host);
        if not Host.Detail.First() then
            Error('First did not find the linked detail.');
        RemovePositionedDetail(true, 1);
        CheckMarkerAfterRemoval(Host);
    end;

    [Test]
    procedure AssistEdit_GoToKeyThenDeleteThenKey_Reinserts()
    // CLAIM: After GoToKey and Delete, Key reinserts the row and displays DETAIL-A, 1 and LOCAL.
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        InsertLinkedDetail(Host);
        if not Host.Detail.GoToKey('DETAIL-A') then
            Error('GoToKey did not find the linked detail.');
        RemovePositionedDetail(false, 1);
        CheckKeyAfterRemoval(Host, true);
    end;

    [Test]
    procedure AssistEdit_GoToKeyThenDeleteThenMarker_MissingRow()
    // CLAIM: After GoToKey and Delete, Marker reports the missing row and leaves all controls blank.
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        InsertLinkedDetail(Host);
        if not Host.Detail.GoToKey('DETAIL-A') then
            Error('GoToKey did not find the linked detail.');
        RemovePositionedDetail(false, 1);
        CheckMarkerAfterRemoval(Host);
    end;

    [Test]
    procedure AssistEdit_GoToKeyThenDeleteAllThenKey_Reinserts()
    // CLAIM: After GoToKey and DeleteAll, Key reinserts the row and displays DETAIL-A, 1 and LOCAL.
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        InsertLinkedDetail(Host);
        if not Host.Detail.GoToKey('DETAIL-A') then
            Error('GoToKey did not find the linked detail.');
        RemovePositionedDetail(true, 1);
        CheckKeyAfterRemoval(Host, true);
    end;

    [Test]
    procedure AssistEdit_GoToKeyThenDeleteAllThenMarker_MissingRow()
    // CLAIM: After GoToKey and DeleteAll, Marker reports the missing row and leaves all controls blank.
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        InsertLinkedDetail(Host);
        if not Host.Detail.GoToKey('DETAIL-A') then
            Error('GoToKey did not find the linked detail.');
        RemovePositionedDetail(true, 1);
        CheckMarkerAfterRemoval(Host);
    end;

    [Test]
    procedure AssistEdit_DeleteThenEmptyFirstThenKey_Reinserts()
    // CLAIM: After deleting the current row and a failed First, the key action inserts the linked row with an empty display.
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        InsertLinkedDetail(Host);
        Host.Detail.Marker.AssistEdit();
        RemovePositionedDetail(false, 2);
        if Host.Detail.First() then
            Error('First found a detail after deletion.');
        CheckKeyAfterRemoval(Host, false);
    end;

    [Test]
    procedure AssistEdit_DeleteThenEmptyFirstThenMarker_MissingRow()
    // CLAIM: After deleting the current row and a failed First, Marker reports the missing row with an empty display.
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        InsertLinkedDetail(Host);
        Host.Detail.Marker.AssistEdit();
        RemovePositionedDetail(false, 2);
        if Host.Detail.First() then
            Error('First found a detail after deletion.');
        CheckMarkerAfterRemoval(Host);
    end;

    [Test]
    procedure AssistEdit_MarkerThenFirstThenDeleteThenKey()
    // CLAIM: After Marker then First and Delete, Key reinserts the row and shows DETAIL-A, 1 and LOCAL.
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        InsertLinkedDetail(Host);
        Host.Detail.Marker.AssistEdit();
        if not Host.Detail.First() then
            Error('First did not find the linked detail.');
        RemovePositionedDetail(false, 2);
        CheckKeyAfterRemoval(Host, true);
    end;

    [Test]
    procedure AssistEdit_MarkerThenGoToKeyThenDeleteThenKey()
    // CLAIM: After Marker then GoToKey and Delete, Key reinserts the row and shows DETAIL-A, 1 and LOCAL.
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        InsertLinkedDetail(Host);
        Host.Detail.Marker.AssistEdit();
        if not Host.Detail.GoToKey('DETAIL-A') then
            Error('GoToKey did not find the linked detail.');
        RemovePositionedDetail(false, 2);
        CheckKeyAfterRemoval(Host, true);
    end;

    [Test]
    procedure AssistEdit_MarkerThenHostRoundTripThenDeleteThenKey()
    // CLAIM: After Marker then HostRoundTrip and Delete, Key reinserts the row and shows DETAIL-A, 1 and LOCAL.
    var
        Host: TestPage "PAG ON Assist Document";
        Header: Record "PAG ON Assist Header";
    begin
        Initialize();
        InsertLinkedDetail(Host);
        Host.Detail.Marker.AssistEdit();
        Header.Id := 2;
        Header."Detail Code" := 'DETAIL-B';
        Header.Insert();
        if not Host.GoToKey(2) then
            Error('The second header was not found.');
        Host."Detail Code".AssertEquals('DETAIL-B');
        if not Host.GoToKey(1) then
            Error('The first header was not found.');
        Host."Detail Code".AssertEquals('DETAIL-A');
        RemovePositionedDetail(false, 2);
        CheckKeyAfterRemoval(Host, true);
    end;

    [Test]
    procedure AssistEdit_HostRoundTripThenDeleteThenKey()
    // CLAIM: After HostRoundTrip and Delete, Key reinserts the row and shows DETAIL-A, 1 and LOCAL.
    var
        Host: TestPage "PAG ON Assist Document";
        Header: Record "PAG ON Assist Header";
    begin
        Initialize();
        InsertLinkedDetail(Host);
        Header.Id := 2;
        Header."Detail Code" := 'DETAIL-B';
        Header.Insert();
        if not Host.GoToKey(2) then
            Error('The second header was not found.');
        Host."Detail Code".AssertEquals('DETAIL-B');
        if not Host.GoToKey(1) then
            Error('The first header was not found.');
        Host."Detail Code".AssertEquals('DETAIL-A');
        RemovePositionedDetail(false, 1);
        CheckKeyAfterRemoval(Host, true);
    end;

    [Test]
    procedure AssistEdit_DuplicateThenDeleteEmptyFirstThenKey()
    // CLAIM: After Duplicate, Delete and an empty First, Key reinserts the row and leaves the controls blank.
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        InsertLinkedDetail(Host);
        CheckDuplicateKey(Host);
        RemovePositionedDetail(false, 1);
        if Host.Detail.First() then
            Error('First found a detail after deletion.');
        CheckKeyAfterRemoval(Host, false);
    end;

    [Test]
    procedure AssistEdit_FirstThenDeleteEmptyFirstThenKey()
    // CLAIM: After First, Delete and an empty First, Key reinserts the row and leaves the controls blank.
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        InsertLinkedDetail(Host);
        if not Host.Detail.First() then
            Error('First did not find the linked detail.');
        RemovePositionedDetail(false, 1);
        if Host.Detail.First() then
            Error('First found a detail after deletion.');
        CheckKeyAfterRemoval(Host, false);
    end;

    [Test]
    procedure AssistEdit_GoToKeyThenDeleteEmptyFirstThenKey()
    // CLAIM: After GoToKey, Delete and an empty First, Key reinserts the row and leaves the controls blank.
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        InsertLinkedDetail(Host);
        if not Host.Detail.GoToKey('DETAIL-A') then
            Error('GoToKey did not find the linked detail.');
        RemovePositionedDetail(false, 1);
        if Host.Detail.First() then
            Error('First found a detail after deletion.');
        CheckKeyAfterRemoval(Host, false);
    end;

    [Test]
    procedure MarkerEmptyFirstPartNextDropsLink()
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        DeleteAfterMarker(Host);
        if Host.Detail.Next() then
            Error('Unexpected detail after deletion.');
        // The ordinary trigger uses the retained key and leaves LOCAL in the buffer.
        CheckKeyAfterRemoval(Host, true);
    end;

    [Test]
    procedure MarkerEmptyFirstHostWalkDropsLink()
    var
        Host: TestPage "PAG ON Assist Document";
        Header: Record "PAG ON Assist Header";
    begin
        DeleteAfterMarker(Host);
        Header.Id := 2;
        Header."Detail Code" := 'DETAIL-B';
        Header.Insert();
        if not Host.Next() then
            Error('Expected the second header.');
        if not Host.Previous() then
            Error('Expected the original header.');
        CheckUnlinkedKey(Host);
    end;

    [Test]
    procedure MarkerReinsertDuplicateDropsLink()
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        InsertLinkedDetail(Host);
        Host.Detail.Marker.AssistEdit();
        RemovePositionedDetail(false, 2);
        Host.Detail.Code.AssistEdit();
        CheckOriginalDetail();
        CheckDuplicateKey(Host);
        RemovePositionedDetail(false, 1);
        // An empty First distinguishes the ordinary trigger from a surviving blank-display link.
        if Host.Detail.First() then
            Error('Unexpected replacement after deletion.');
        CheckKeyAfterRemoval(Host, true);
    end;

    [Test]
    procedure AssistEdit_MarkerThenFirstThenTwoReplacements()
    // CLAIM: After Marker then First, a second Delete and Key shows DETAIL-A, 1 and LOCAL again.
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        InsertLinkedDetail(Host);
        Host.Detail.Marker.AssistEdit();
        if not Host.Detail.First() then
            Error('First did not find the linked detail.');
        ReplaceShownRow(Host, false, 2);
        ReplaceShownRow(Host, false, 1);
        Host.Close();
    end;

    [Test]
    procedure AssistEdit_MarkerThenGoToKeyThenTwoReplacementsDeleteAll()
    // CLAIM: After Marker then GoToKey, a second DeleteAll and Key shows DETAIL-A, 1 and LOCAL again.
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        InsertLinkedDetail(Host);
        Host.Detail.Marker.AssistEdit();
        if not Host.Detail.GoToKey('DETAIL-A') then
            Error('GoToKey did not find the linked detail.');
        ReplaceShownRow(Host, true, 2);
        ReplaceShownRow(Host, true, 1);
        Host.Close();
    end;

    [Test]
    procedure AssistEdit_MarkerThenHostRoundTripThenTwoReplacements()
    // CLAIM: After Marker then a host round trip, a second Delete and Key shows DETAIL-A, 1 and LOCAL again.
    var
        Host: TestPage "PAG ON Assist Document";
        Header: Record "PAG ON Assist Header";
    begin
        Initialize();
        InsertLinkedDetail(Host);
        Host.Detail.Marker.AssistEdit();
        Header.Id := 2;
        Header."Detail Code" := 'DETAIL-B';
        Header.Insert();
        if not Host.GoToKey(2) then
            Error('The second header was not found.');
        if not Host.GoToKey(1) then
            Error('The first header was not found.');
        ReplaceShownRow(Host, false, 2);
        ReplaceShownRow(Host, false, 1);
        Host.Close();
    end;

    [Test]
    procedure AssistEdit_MarkerThenTwoReplacements_StaysBlank()
    // CLAIM: After Marker without positioning, two Delete and Key rounds both leave the controls blank.
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        InsertLinkedDetail(Host);
        Host.Detail.Marker.AssistEdit();
        RemovePositionedDetail(false, 2);
        Host.Detail.Code.AssistEdit();
        CheckOriginalDetail();
        CheckPart(Host, '', '', '');
        RemovePositionedDetail(false, 1);
        CheckKeyAfterRemoval(Host, false);
    end;

    [Test]
    procedure AssistEdit_MarkerFirstShownThenFirstThenDelete()
    // CLAIM: First on a shown replacement saves LOCAL, and the next Delete and Key shows the key value as input.
    begin
        CheckMoveOnShownRow(true, false, false);
    end;

    [Test]
    procedure AssistEdit_MarkerFirstShownThenFirstThenDeleteAll()
    // CLAIM: The same with DeleteAll.
    begin
        CheckMoveOnShownRow(true, false, true);
    end;

    [Test]
    procedure AssistEdit_MarkerFirstShownThenGoToKeyThenDelete()
    // CLAIM: GoToKey on a shown replacement behaves like First.
    begin
        CheckMoveOnShownRow(true, true, false);
    end;

    [Test]
    procedure AssistEdit_MarkerFirstShownThenGoToKeyThenDeleteAll()
    // CLAIM: The same with DeleteAll.
    begin
        CheckMoveOnShownRow(true, true, true);
    end;

    [Test]
    procedure AssistEdit_FirstShownThenFirstThenDelete()
    // CLAIM: Without Marker, First on a shown replacement behaves the same.
    begin
        CheckMoveOnShownRow(false, false, false);
    end;

    [Test]
    procedure AssistEdit_FirstShownThenGoToKeyThenDelete()
    // CLAIM: Without Marker, GoToKey on a shown replacement behaves the same.
    begin
        CheckMoveOnShownRow(false, true, false);
    end;

    [Test]
    procedure AssistEdit_MarkerShownThenDeleteThenFirst()
    // CLAIM: After Delete of a shown replacement, First returns true, keeps the values and Key shows LOCAL.
    begin
        CheckFirstAfterShownRemoval(true, 1, false);
    end;

    [Test]
    procedure AssistEdit_MarkerShownThenDeleteAllThenFirst()
    // CLAIM: The same with DeleteAll.
    begin
        CheckFirstAfterShownRemoval(true, 1, true);
    end;

    [Test]
    procedure AssistEdit_MarkerTwoShownThenDeleteThenFirst()
    // CLAIM: The same after two shown replacements.
    begin
        CheckFirstAfterShownRemoval(true, 2, false);
    end;

    [Test]
    procedure AssistEdit_MarkerTwoShownThenDeleteAllThenFirst()
    // CLAIM: The same after two shown replacements and DeleteAll.
    begin
        CheckFirstAfterShownRemoval(true, 2, true);
    end;

    [Test]
    procedure AssistEdit_PlainShownThenDeleteThenFirst()
    // CLAIM: The same without Marker.
    begin
        CheckFirstAfterShownRemoval(false, 1, false);
    end;

    [Test]
    procedure AssistEdit_PlainShownThenDeleteAllThenFirst()
    // CLAIM: The same without Marker and with DeleteAll.
    begin
        CheckFirstAfterShownRemoval(false, 1, true);
    end;

    [Test]
    procedure AssistEdit_MarkerShownThenDeleteThenMarkerThenKey()
    // CLAIM: After Delete of a shown replacement, Marker raises does-not-exist, Key shows the row, and Close raises a SystemId error.
    begin
        CheckMarkerAfterShownRemoval(true, false);
    end;

    [Test]
    procedure AssistEdit_MarkerShownThenDeleteAllThenMarkerThenKey()
    // CLAIM: After DeleteAll, Key after the Marker error raises a validation error but inserts the row.
    begin
        CheckMarkerAfterShownRemoval(true, true);
    end;

    [Test]
    procedure AssistEdit_PlainShownThenDeleteThenMarkerThenKey()
    // CLAIM: The same without the first Marker.
    begin
        CheckMarkerAfterShownRemoval(false, false);
    end;

    [Test]
    procedure AssistEdit_PlainShownThenDeleteAllThenMarkerThenKey()
    // CLAIM: The same without the first Marker and with DeleteAll.
    begin
        CheckMarkerAfterShownRemoval(false, true);
    end;

    [Test]
    procedure AssistEdit_HostNextPreviousThenDeleteTwice()
    // CLAIM: After host Next and Previous, each Delete and Key shows LOCAL.
    begin
        CheckMoveBeforeRemoval('HostNextPrevious', false);
    end;

    [Test]
    procedure AssistEdit_HostNextPreviousThenDeleteAllTwice()
    // CLAIM: The same with DeleteAll.
    begin
        CheckMoveBeforeRemoval('HostNextPrevious', true);
    end;

    [Test]
    procedure AssistEdit_HostFirstSameRowThenDeleteTwice()
    // CLAIM: After host First on the same row, each Delete and Key shows LOCAL.
    begin
        CheckMoveBeforeRemoval('HostFirstSame', false);
    end;

    [Test]
    procedure AssistEdit_HostNextFirstThenDeleteTwice()
    // CLAIM: After host Next and First, each Delete and Key shows LOCAL.
    begin
        CheckMoveBeforeRemoval('HostNextFirst', false);
    end;

    [Test]
    procedure AssistEdit_HostNextFirstThenDeleteAllTwice()
    // CLAIM: The same with DeleteAll.
    begin
        CheckMoveBeforeRemoval('HostNextFirst', true);
    end;

    [Test]
    procedure AssistEdit_HostGoToKeyTripThenDeleteTwice()
    // CLAIM: After host GoToKey away and back, each Delete and Key shows LOCAL.
    begin
        CheckMoveBeforeRemoval('HostGoToKey', false);
    end;

    [Test]
    procedure AssistEdit_HostGoToKeyTripThenDeleteAllTwice()
    // CLAIM: The same with DeleteAll.
    begin
        CheckMoveBeforeRemoval('HostGoToKey', true);
    end;

    [Test]
    procedure AssistEdit_PartFirstThenDeleteTwice()
    // CLAIM: After part First, each Delete and Key shows LOCAL.
    begin
        CheckMoveBeforeRemoval('PartFirst', false);
    end;

    [Test]
    procedure AssistEdit_PartFirstThenDeleteAllTwice()
    // CLAIM: The same with DeleteAll.
    begin
        CheckMoveBeforeRemoval('PartFirst', true);
    end;

    [Test]
    procedure AssistEdit_PartGoToKeyThenDeleteTwice()
    // CLAIM: After part GoToKey, each Delete and Key shows LOCAL.
    begin
        CheckMoveBeforeRemoval('PartGoToKey', false);
    end;

    [Test]
    procedure AssistEdit_PartGoToKeyThenDeleteAllTwice()
    // CLAIM: The same with DeleteAll.
    begin
        CheckMoveBeforeRemoval('PartGoToKey', true);
    end;

    [Test]
    procedure AssistEdit_PartFilterSetRemovedThenDeleteTwice()
    // CLAIM: After a part filter is set and removed, each Delete and Key shows LOCAL.
    begin
        CheckMoveBeforeRemoval('PartFilter', false);
    end;

    [Test]
    procedure AssistEdit_PartFilterSetRemovedThenDeleteAllTwice()
    // CLAIM: The same with DeleteAll.
    begin
        CheckMoveBeforeRemoval('PartFilter', true);
    end;

    [Test]
    procedure AssistEdit_PartNextThenDeleteTwice()
    // CLAIM: Part Next returns false and shows the row; each Delete and Key shows LOCAL.
    begin
        CheckMoveBeforeRemoval('PartNext', false);
    end;

    [Test]
    procedure AssistEdit_PartNextThenDeleteAllTwice()
    // CLAIM: The same with DeleteAll.
    begin
        CheckMoveBeforeRemoval('PartNext', true);
    end;

    [Test]
    procedure AssistEdit_PartLastThenDeleteTwice()
    // CLAIM: Part Last returns false and shows the row; each Delete and Key shows LOCAL.
    begin
        CheckMoveBeforeRemoval('PartLast', false);
    end;

    [Test]
    procedure AssistEdit_PartLastThenDeleteAllTwice()
    // CLAIM: The same with DeleteAll.
    begin
        CheckMoveBeforeRemoval('PartLast', true);
    end;

    [Test]
    procedure SameVariableOpenedTwiceServesBothTimes()
    // CLAIM: The second OpenNew on one TestPage variable behaves as the first.
    var
        Host: TestPage "PAG ON Assist Document";
        Round: Integer;
    begin
        for Round := 1 to 2 do begin
            Initialize();
            InsertLinkedDetail(Host);
            CheckOriginalDetail();
            Host.Detail.Marker.AssistEdit();
            if not Host.Detail.First() then
                Error('Expected the inserted row.');
            ReplaceShownRow(Host, false, 2);
            Host.Close();
        end;
    end;

    [Test]
    procedure HostNewDropsLink()
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        InsertLinkedDetail(Host);
        Host.New();
        Host.Previous();
        RemoveAnyDetail();
        CheckUnlinkedKey(Host);
    end;

    [Test]
    procedure PartFilterStillHidingDropsLink()
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        InsertLinkedDetail(Host);
        Host.Detail.Filter.SetFilter(Code, 'ZZZ');
        RemoveAnyDetail();
        CheckUnlinkedKey(Host);
    end;

    // The cells of corpus PR 3104 without a DeleteAll after the page opened (its build D, and N without the sibling
    // row), removal by Delete. The corpus tests AssistCell_<State>_<Step> also hold the DeleteAll cells, which are not
    // served. Expected values: "<result> <part> <stored DETAIL-A><stored DETAIL-B>", the letters of that file.

    [Test]
    procedure CellD_Shown_NoStep()
    begin
        CellD(false, 0, true, '- L as', 'ok L as');
    end;

    [Test]
    procedure CellD_Shown_PartFirst()
    begin
        CellD(false, 1, true, 'Y L ls', 'ok A as');
    end;

    [Test]
    procedure CellD_Shown_PartNext()
    begin
        CellD(false, 2, true, 'N E ls', 'ok E as');
    end;

    [Test]
    procedure CellD_Shown_PartLast()
    begin
        CellD(false, 3, true, 'N L as', 'ok L as');
    end;

    [Test]
    procedure CellD_Shown_PartPrevious()
    begin
        CellD(false, 4, true, 'N E ls', 'ok E as');
    end;

    [Test]
    procedure CellD_Shown_PartGoToKeySame()
    begin
        CellD(false, 5, true, 'Y L ls', 'ok A as');
    end;

    [Test]
    procedure CellD_Shown_PartGoToKeyOther()
    begin
        CellD(false, 6, true, 'N L ls', 'ok A as');
    end;

    [Test]
    procedure CellD_Shown_HostFirst()
    begin
        CellD(false, 7, true, 'Y L as', 'ok L as');
    end;

    [Test]
    procedure CellD_Shown_HostNext()
    begin
        CellD(false, 8, true, 'Y Bs ls', 'dup Bs ns');
    end;

    [Test]
    procedure CellD_Shown_HostNext_NoSibling()
    begin
        CellD(false, 8, false, 'Y E l-', 'ok E nk');
    end;

    [Test]
    procedure CellD_Shown_HostGoToKeySame()
    begin
        CellD(false, 9, true, 'Y L as', 'ok L as');
    end;

    [Test]
    procedure CellD_Shown_HostGoToKeyOther()
    begin
        CellD(false, 10, true, 'Y Bs ls', 'dup Bs ns');
    end;

    [Test]
    procedure CellD_Shown_HostGoToKeyOther_NoSibling()
    begin
        CellD(false, 10, false, 'Y E l-', 'ok E nk');
    end;

    [Test]
    procedure CellD_Shown_PartFilterSet()
    begin
        CellD(false, 11, true, '- L ls', 'ok A as');
    end;

    [Test]
    procedure CellD_Shown_PartFilterSetRemoved()
    begin
        CellD(false, 12, true, '- L ls', 'ok A as');
    end;

    [Test]
    procedure CellD_Shown_FailedMarker()
    begin
        CellD(false, 13, true, 'M L ns', '');
    end;

    [Test]
    procedure CellD_Shown_HostClose()
    begin
        CellD(false, 14, true, '- X ls', 'closed X ns');
    end;

    [Test]
    procedure CellD_Saved_NoStep()
    begin
        CellD(true, 0, true, '- L ls', 'ok A as');
    end;

    [Test]
    procedure CellD_Saved_PartFirst()
    begin
        CellD(true, 1, true, 'Y L ls', 'ok A as');
    end;

    [Test]
    procedure CellD_Saved_PartNext()
    begin
        CellD(true, 2, true, 'N L ls', 'ok A as');
    end;

    [Test]
    procedure CellD_Saved_PartLast()
    begin
        CellD(true, 3, true, 'N L ls', 'ok A as');
    end;

    [Test]
    procedure CellD_Saved_PartPrevious()
    begin
        CellD(true, 4, true, 'N L ls', 'ok A as');
    end;

    [Test]
    procedure CellD_Saved_PartGoToKeySame()
    begin
        CellD(true, 5, true, 'Y L ls', 'ok A as');
    end;

    [Test]
    procedure CellD_Saved_PartGoToKeyOther()
    begin
        CellD(true, 6, true, 'N L ls', 'ok A as');
    end;

    [Test]
    procedure CellD_Saved_HostFirst()
    begin
        CellD(true, 7, true, 'Y L ls', 'ok A as');
    end;

    [Test]
    procedure CellD_Saved_HostNext()
    begin
        CellD(true, 8, true, 'Y Bs ls', 'dup Bs ns');
    end;

    [Test]
    procedure CellD_Saved_HostNext_NoSibling()
    begin
        CellD(true, 8, false, 'Y E l-', 'ok E nk');
    end;

    [Test]
    procedure CellD_Saved_HostGoToKeySame()
    begin
        CellD(true, 9, true, 'Y L ls', 'ok A as');
    end;

    [Test]
    procedure CellD_Saved_HostGoToKeyOther()
    begin
        CellD(true, 10, true, 'Y Bs ls', 'dup Bs ns');
    end;

    [Test]
    procedure CellD_Saved_HostGoToKeyOther_NoSibling()
    begin
        CellD(true, 10, false, 'Y E l-', 'ok E nk');
    end;

    [Test]
    procedure CellD_Saved_PartFilterSet()
    begin
        CellD(true, 11, true, '- L ls', 'ok A as');
    end;

    [Test]
    procedure CellD_Saved_PartFilterSetRemoved()
    begin
        CellD(true, 12, true, '- L ls', 'ok A as');
    end;

    [Test]
    procedure CellD_Saved_FailedMarker()
    begin
        CellD(true, 13, true, 'M E ns', '');
    end;

    [Test]
    procedure CellD_Saved_HostClose()
    begin
        CellD(true, 14, true, '- X ls', 'closed X ns');
    end;

    local procedure CellD(Saved: Boolean; Step: Integer; WithSibling: Boolean; AfterStep: Text; AfterKey: Text)
    var
        Header: Record "PAG ON Assist Header";
        Detail: Record "PAG ON Assist Detail Row";
        Host: TestPage "PAG ON Assist Document";
        Actual: Text;
    begin
        Initialize();
        Header.Id := 2;
        Header."Detail Code" := 'DETAIL-B';
        Header.Insert();
        if WithSibling then begin
            Detail.Code := 'DETAIL-B';
            Detail."Before Assist" := 'SIB';
            Detail.Marker := 7;
            Detail.Insert();
        end;
        InsertLinkedDetail(Host);
        if not Host.Detail.First() then
            Error('First did not find the linked detail.');
        RemoveDetailA();
        Host.Detail.Code.AssistEdit();
        if Saved then
            if not Host.Detail.First() then
                Error('First did not find the shown row.');

        if Step = 13 then
            RemoveDetailA();
        if Step > 100 then begin
            Detail.SetRange(Code, 'NONE');
            Detail.DeleteAll();
            Detail.Reset();
        end;
        ClearLastError();
        if not TryCellStep(Host, Step mod 100, Actual) then
            Actual := CellError();
        Actual += ' ' + CellSnapshot(Host);
        if Actual <> AfterStep then
            Error('After the step: %1 instead of %2.', Actual, AfterStep);

        if AfterKey <> '' then begin
            RemoveDetailA();
            ClearLastError();
            Actual := 'ok';
            if not TryRepeatKey(Host) then
                Actual := CellError();
            Actual += ' ' + CellSnapshot(Host);
            if Actual <> AfterKey then
                Error('After the key action: %1 instead of %2.', Actual, AfterKey);
        end;
        if TryCloseCellHost(Host) then;
    end;

    local procedure RemoveDetailA()
    var
        Detail: Record "PAG ON Assist Detail Row";
    begin
        if Detail.Get('DETAIL-A') then
            Detail.Delete();
    end;

    [TryFunction]
    local procedure TryCellStep(var Host: TestPage "PAG ON Assist Document"; Step: Integer; var Result: Text)
    begin
        Result := '-';
        case Step of
            1:
                Result := CellYesNo(Host.Detail.First());
            2:
                Result := CellYesNo(Host.Detail.Next());
            3:
                Result := CellYesNo(Host.Detail.Last());
            4:
                Result := CellYesNo(Host.Detail.Previous());
            5:
                Result := CellYesNo(Host.Detail.GoToKey('DETAIL-A'));
            6:
                Result := CellYesNo(Host.Detail.GoToKey('DETAIL-B'));
            7:
                Result := CellYesNo(Host.First());
            8:
                Result := CellYesNo(Host.Next());
            9:
                Result := CellYesNo(Host.GoToKey(1));
            10:
                Result := CellYesNo(Host.GoToKey(2));
            11:
                Host.Detail.Filter.SetFilter(Code, 'DETAIL-A');
            12:
                begin
                    Host.Detail.Filter.SetFilter(Code, 'DETAIL-A');
                    Host.Detail.Filter.SetFilter(Code, '');
                end;
            13:
                TryMarker(Host);
            14:
                Host.Close();
            15:
                Result := CellYesNo(Host.Last());
            16:
                Result := CellYesNo(Host.Previous());
            17:
                Result := CellYesNo(Host.Detail.GoToKey('detail-a'));
        end;
    end;

    // An empty DeleteAll between the replacement and the step (build G of corpus PR 3104). Next, Last and host First
    // carry BC's value. The others are not measured and carry what the page's own step gives.

    [Test]
    procedure GapDeleteAll_PartNext()
    begin
        CellDeleteAll(2, 'N L ls');
    end;

    [Test]
    procedure GapDeleteAll_PartLast()
    begin
        CellDeleteAll(3, 'N L as');
    end;

    [Test]
    procedure GapDeleteAll_HostFirst()
    begin
        CellDeleteAll(7, 'Y L ls');
    end;

    [Test]
    procedure GapDeleteAll_PartFilterSet()
    begin
        CellDeleteAll(11, '- A as');
    end;

    [Test]
    procedure GapDeleteAll_HostNext()
    begin
        CellDeleteAll(8, 'Y Bs as');
    end;

    [Test]
    procedure Gap_HostLast()
    begin
        CellD(false, 15, true, 'Y Bs as', '');
    end;

    [Test]
    procedure Gap_HostPrevious()
    begin
        CellD(false, 16, true, 'N L as', '');
    end;

    [Test]
    procedure Gap_PartGoToKeyOtherSpelling()
    begin
        CellD(false, 17, true, 'N L as', '');
    end;

    local procedure CellDeleteAll(Step: Integer; AfterStep: Text)
    begin
        CellD(false, 100 + Step, true, AfterStep, '');
    end;

    [TryFunction]
    local procedure TryCloseCellHost(var Host: TestPage "PAG ON Assist Document")
    begin
        Host.Close();
    end;

    local procedure CellYesNo(Value: Boolean): Text
    begin
        if Value then
            exit('Y');
        exit('N');
    end;

    local procedure CellError(): Text
    begin
        case GetLastErrorText() of
            'The PAG ON Assist Detail Row does not exist. Identification fields and values: Code=''DETAIL-A''':
                exit('M');
            'The record in table PAG ON Assist Detail Row already exists. Identification fields and values: Code=''DETAIL-B''':
                exit('dup');
            'The TestPage is not open.':
                exit('closed');
        end;
        exit('[' + GetLastErrorText() + ']');
    end;

    local procedure CellSnapshot(var Host: TestPage "PAG ON Assist Document"): Text
    var
        Detail: Record "PAG ON Assist Detail Row";
        Part: Text;
        Original: Text;
        Sibling: Text;
    begin
        if not TryReadCellPart(Host, Part) then
            Part := 'X';
        case Part of
            'DETAIL-A,1,LOCAL':
                Part := 'L';
            'DETAIL-A,1,DETAIL-A':
                Part := 'A';
            ',,':
                Part := 'E';
            'DETAIL-B,7,SIB':
                Part := 'Bs';
        end;
        Original := 'n';
        if Detail.Get('DETAIL-A') then
            case Detail."Before Assist" + Format(Detail.Marker) of
                'DETAIL-A1':
                    Original := 'a';
                'LOCAL1':
                    Original := 'l';
                else
                    Original := '?';
            end;
        Sibling := '-';
        if Detail.Get('DETAIL-B') then
            case Detail."Before Assist" + Format(Detail.Marker) of
                'SIB7':
                    Sibling := 's';
                'DETAIL-B1':
                    Sibling := 'k';
                else
                    Sibling := '?';
            end;
        exit(Part + ' ' + Original + Sibling);
    end;

    [TryFunction]
    local procedure TryReadCellPart(var Host: TestPage "PAG ON Assist Document"; var Part: Text)
    begin
        Part := Host.Detail.Code.Value() + ',' + Host.Detail.Marker.Value() + ',' + Host.Detail.AssistInput.Value();
    end;

    local procedure ShowReplacement(var Host: TestPage "PAG ON Assist Document"; UseMarker: Boolean; AllRows: Boolean)
    var
        Marker: Integer;
    begin
        InsertLinkedDetail(Host);
        Marker := 1;
        if UseMarker then begin
            Host.Detail.Marker.AssistEdit();
            Marker := 2;
        end;
        if not Host.Detail.First() then
            Error('First did not find the linked detail.');
        ReplaceShownRow(Host, AllRows, Marker);
    end;

    local procedure CheckMoveOnShownRow(UseMarker: Boolean; UseGoToKey: Boolean; AllRows: Boolean)
    var
        Host: TestPage "PAG ON Assist Document";
        Detail: Record "PAG ON Assist Detail Row";
    begin
        Initialize();
        ShowReplacement(Host, UseMarker, AllRows);
        if UseGoToKey then begin
            if not Host.Detail.GoToKey('DETAIL-A') then
                Error('GoToKey did not find the shown row.');
        end else
            if not Host.Detail.First() then
                Error('First did not find the shown row.');
        CheckPart(Host, 'DETAIL-A', '1', 'LOCAL');
        Detail.Get('DETAIL-A');
        Detail.TestField(Marker, 1);
        Detail.TestField("Before Assist", 'LOCAL');
        if AllRows then
            Detail.DeleteAll()
        else
            Detail.Delete();
        Host.Detail.Code.AssistEdit();
        CheckOriginalDetail();
        CheckPart(Host, 'DETAIL-A', '1', 'DETAIL-A');
        ReplaceShownRow(Host, AllRows, 1);
        Host.Close();
    end;

    local procedure CheckFirstAfterShownRemoval(UseMarker: Boolean; Replacements: Integer; AllRows: Boolean)
    var
        Host: TestPage "PAG ON Assist Document";
        Detail: Record "PAG ON Assist Detail Row";
    begin
        Initialize();
        ShowReplacement(Host, UseMarker, AllRows);
        if Replacements = 2 then
            ReplaceShownRow(Host, AllRows, 1);
        RemovePositionedDetail(AllRows, 1);
        if not Host.Detail.First() then
            Error('First returned false on the removed row.');
        CheckPart(Host, 'DETAIL-A', '1', 'LOCAL');
        if not Detail.IsEmpty() then
            Error('First stored a detail.');
        CheckKeyAfterRemoval(Host, true);
    end;

    local procedure CheckMarkerAfterShownRemoval(UseMarker: Boolean; AllRows: Boolean)
    var
        Host: TestPage "PAG ON Assist Document";
        Detail: Record "PAG ON Assist Detail Row";
    begin
        Initialize();
        ShowReplacement(Host, UseMarker, AllRows);
        RemovePositionedDetail(AllRows, 1);
        ClearLastError();
        if TryMarker(Host) then
            Error('Marker unexpectedly succeeded after deletion.');
        if GetLastErrorText() <> 'The PAG ON Assist Detail Row does not exist. Identification fields and values: Code=''DETAIL-A''' then
            Error('Unexpected marker error [%1].', GetLastErrorText());
        if not Detail.IsEmpty() then
            Error('Marker recreated the detail.');
        CheckPart(Host, 'DETAIL-A', '1', 'LOCAL');
        if AllRows then begin
            ClearLastError();
            if TryRepeatKey(Host) then
                Error('Key unexpectedly succeeded after the failed Marker.');
            if GetLastErrorText() <> 'Validation error for Field: ,  Message = ''The PAG ON Assist Detail Row does not exist. Identification fields and values: Code=''DETAIL-A''''' then
                Error('Unexpected key error [%1].', GetLastErrorText());
        end else
            Host.Detail.Code.AssistEdit();
        CheckOriginalDetail();
        CheckPart(Host, 'DETAIL-A', '1', 'LOCAL');
        CheckDuplicateKey(Host);
        if AllRows then begin
            Host.Close();
            exit;
        end;
        asserterror Host.Close();
        CheckSystemIdCloseError();
    end;

    local procedure CheckSystemIdCloseError()
    var
        MessageText: Text;
    begin
        MessageText := GetLastErrorText();
        if (GetLastErrorCode() <> 'TestWrapped') or
           (StrPos(MessageText, 'You cannot change the value of the SystemId field.') = 0) or
           (StrPos(MessageText, 'Table: PAG ON Assist Detail Row') = 0) or
           (StrPos(MessageText, 'Identification fields and values:') = 0) or
           (StrPos(MessageText, 'Code=''DETAIL-A''') = 0)
        then
            Error('Unexpected close error [%1] [%2].', GetLastErrorCode(), MessageText);
    end;

    local procedure CheckMoveBeforeRemoval(Move: Text; AllRows: Boolean)
    var
        Host: TestPage "PAG ON Assist Document";
        Header: Record "PAG ON Assist Header";
        Round: Integer;
    begin
        Initialize();
        InsertLinkedDetail(Host);
        if CopyStr(Move, 1, 4) = 'Host' then begin
            Header.Id := 2;
            Header."Detail Code" := 'DETAIL-B';
            Header.Insert();
        end;
        case Move of
            'HostNextPrevious':
                begin
                    if not Host.Next() then
                        Error('Host Next returned false.');
                    if not Host.Previous() then
                        Error('Host Previous returned false.');
                end;
            'HostFirstSame':
                if not Host.First() then
                    Error('Host First returned false.');
            'HostNextFirst':
                begin
                    if not Host.Next() then
                        Error('Host Next returned false.');
                    if not Host.First() then
                        Error('Host First returned false.');
                end;
            'HostGoToKey':
                begin
                    if not Host.GoToKey(2) then
                        Error('The second header was not found.');
                    if not Host.GoToKey(1) then
                        Error('The first header was not found.');
                end;
            'PartFirst':
                if not Host.Detail.First() then
                    Error('Part First returned false.');
            'PartGoToKey':
                if not Host.Detail.GoToKey('DETAIL-A') then
                    Error('Part GoToKey returned false.');
            'PartFilter':
                begin
                    Host.Detail.Filter.SetFilter(Code, 'DETAIL-A');
                    CheckPart(Host, 'DETAIL-A', '1', 'DETAIL-A');
                    Host.Detail.Filter.SetFilter(Code, '');
                end;
            'PartNext':
                if Host.Detail.Next() then
                    Error('Part Next returned true.');
            'PartLast':
                if Host.Detail.Last() then
                    Error('Part Last returned true.');
            else
                Error('Unknown move %1.', Move);
        end;
        CheckPart(Host, 'DETAIL-A', '1', 'DETAIL-A');
        for Round := 1 to 2 do begin
            RemovePositionedDetail(AllRows, 1);
            Host.Detail.Code.AssistEdit();
            CheckOriginalDetail();
            CheckPart(Host, 'DETAIL-A', '1', 'LOCAL');
        end;
        Host.Close();
    end;

    local procedure RemoveAnyDetail()
    var
        Detail: Record "PAG ON Assist Detail Row";
    begin
        Detail.DeleteAll();
    end;

    local procedure ReplaceShownRow(var Host: TestPage "PAG ON Assist Document"; AllRows: Boolean; ExpectedMarker: Integer)
    begin
        RemovePositionedDetail(AllRows, ExpectedMarker);
        Host.Detail.Code.AssistEdit();
        CheckOriginalDetail();
        CheckPart(Host, 'DETAIL-A', '1', 'LOCAL');
    end;

    local procedure DeleteAfterMarker(var Host: TestPage "PAG ON Assist Document")
    begin
        Initialize();
        InsertLinkedDetail(Host);
        Host.Detail.Marker.AssistEdit();
        RemovePositionedDetail(false, 2);
        if Host.Detail.First() then
            Error('Expected an empty part.');
    end;

    local procedure CheckUnlinkedKey(var Host: TestPage "PAG ON Assist Document")
    var
        Detail: Record "PAG ON Assist Detail Row";
    begin
        Host.Detail.Code.AssistEdit();
        if not Detail.IsEmpty() then
            Error('The key action still used the special link.');
        Host.Close();
    end;

    local procedure RemovePositionedDetail(AllRows: Boolean; ExpectedMarker: Integer)
    var
        Detail: Record "PAG ON Assist Detail Row";
    begin
        Detail.Get('DETAIL-A');
        Detail.TestField(Marker, ExpectedMarker);
        Detail.TestField("Before Assist", 'DETAIL-A');
        if AllRows then
            Detail.DeleteAll()
        else
            Detail.Delete();
        if not Detail.IsEmpty() then
            Error('The positioned detail was not removed.');
    end;

    local procedure CheckKeyAfterRemoval(var Host: TestPage "PAG ON Assist Document"; ShowsReturnedRow: Boolean)
    begin
        Host.Detail.Code.AssistEdit();
        CheckOriginalDetail();
        if ShowsReturnedRow then
            CheckPart(Host, 'DETAIL-A', '1', 'LOCAL')
        else
            CheckPart(Host, '', '', '');
        Host.Close();
    end;

    local procedure CheckMarkerAfterRemoval(var Host: TestPage "PAG ON Assist Document")
    var
        Detail: Record "PAG ON Assist Detail Row";
    begin
        ClearLastError();
        if TryMarker(Host) then
            Error('Marker unexpectedly succeeded after deletion.');
        if GetLastErrorText() <> 'The PAG ON Assist Detail Row does not exist. Identification fields and values: Code=''DETAIL-A''' then
            Error('Unexpected marker error [%1].', GetLastErrorText());
        if not Detail.IsEmpty() then
            Error('Marker recreated the detail.');
        CheckPart(Host, '', '', '');
        Host.Close();
    end;
}
