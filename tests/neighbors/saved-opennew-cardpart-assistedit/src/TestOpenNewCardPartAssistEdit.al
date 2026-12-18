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
}
