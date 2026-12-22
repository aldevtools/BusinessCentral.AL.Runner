// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/testpage/testpage-new-method
// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/record/record-validate-method
// Scope: Cloud-compatible
// BC versions: 27.5+
// Fixtures: PG Trapped Card Header, Detail, Target, Card, Part, Kind and Trace.

codeunit 50867 "PG Trapped Card Edit Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure TestPage_New_EmptyLinkedParts_SkipsPartCurrentRecord()
    // CLAIM: New starts a new Card row without reading the current record of either empty linked part.
    var
        Card: TestPage "PG Trapped Card";
        Trace: Codeunit "PG Trapped Card Trace";
        PartReads: Integer;
        HostNewCalls: Integer;
    begin
        Initialize();
        OpenCard(Card);
        Trace.Reset();

        Card.New();
        PartReads := Trace.PartCurrentCount();
        HostNewCalls := Trace.HostNewCount();
        Card.Close();

        if HostNewCalls <> 1 then
            Error('Expected one host OnNewRecord call. Actual %1.', HostNewCalls);
        if PartReads <> 0 then
            Error('Expected no empty part current-record calls. Actual %1.', PartReads);
    end;

    [Test]
    procedure TestField_SetValue_SavedCardWithRelinkedParts_AcceptsNextEdit()
    // CLAIM: After the host gets its assigned key, the next edit and linked part reads use the saved row.
    var
        Card: TestPage "PG Trapped Card";
        Header: Record "PG Trapped Card Header";
        Detail: Record "PG Trapped Card Detail";
    begin
        Initialize();
        AddDetail(0, 100, 'Blank link');
        AddDetail(10, 200, 'Assigned link');
        OpenCard(Card);
        Card.New();

        Card.Title.SetValue('First edit');
        Card.Note.SetValue('Second edit');
        Card.Description.SetValue('After save');
        Card.Entries.First();
        Card.Entries.DetailText.AssertEquals('Assigned link');
        Card.Close();

        Header.Get(10);
        Header.TestField(Description, 'After save');
        Detail.Get(0, 100);
        Detail.TestField(DetailText, 'Blank link');
    end;

    [Test]
    procedure Record_Validate_NestedFromCard_AcceptsLinkedEnumMember()
    // CLAIM: A nested Record.Validate on the card buffer accepts the target selected by its group-2 enum FlowFilter.
    var
        Card: TestPage "PG Trapped Card";
        Header: Record "PG Trapped Card Header";
    begin
        Initialize();
        AddTarget('MATCH', Enum::"PG Trapped Card Kind"::Selected);
        OpenCard(Card);
        Card.New();
        Card.Title.SetValue('Create record');
        Card.Note.SetValue('Save record');

        Card.Choice.SetValue('MATCH');
        Card.Close();

        Header.Get(10);
        Header.TestField(Target, 'MATCH');
    end;

    [Test]
    procedure Record_Validate_NestedFromCard_RejectsOtherEnumMember()
    // CLAIM: The same nested validation rejects an existing target outside the selected enum member.
    var
        Card: TestPage "PG Trapped Card";
        ErrorText: Text;
        ExpectedErrorLbl: Label 'Validation error for Field: Choice,  Message = ''The field Target of table PG Trapped Card Header contains a value (OTHER) that cannot be found in the related table (PG Trapped Card Target). (Select Refresh to discard errors)''', Locked = true;
    begin
        Initialize();
        AddTarget('OTHER', Enum::"PG Trapped Card Kind"::Other);
        OpenCard(Card);
        Card.New();
        Card.Title.SetValue('Create record');
        Card.Note.SetValue('Save record');

        asserterror Card.Choice.SetValue('OTHER');
        ErrorText := GetLastErrorText();
        if ErrorText <> ExpectedErrorLbl then
            Error('Expected <%1>. Actual <%2>.', ExpectedErrorLbl, ErrorText);
        Card.Close();
    end;

    [Test]
    procedure TestPage_New_AgainOnDraft()
    var
        Card: TestPage "PG Trapped Card";
        Trace: Codeunit "PG Trapped Card Trace";
    begin
        Initialize();
        OpenCard(Card);
        Card.New();
        Trace.Reset();

        Card.New();

        if Trace.HostNewCount() <> 1 then
            Error('Expected the second New to start one draft.');
        Card.Close();
    end;

    [Test]
    procedure TestPage_New_PartWithCurrentRecordSubscriberOnly()
    var
        Card: TestPage "PG Card Subscriber Part";
        Header: Record "PG Trapped Card Header";
        Trace: Codeunit "PG Trapped Card Trace";
    begin
        Initialize();
        GetFilteredHeader(Header);
        Card.Trap();
        Page.Run(Page::"PG Card Subscriber Part", Header);
        Trace.Reset();

        Card.New();

        if Trace.PartCurrentCount() <> 0 then
            Error('Expected no empty part current-record calls.');
        Card.Close();
    end;

    [Test]
    procedure TestPage_New_PartWithAutoSplitKey()
    var
        Card: TestPage "PG Card Split Part";
        Header: Record "PG Trapped Card Header";
        Trace: Codeunit "PG Trapped Card Trace";
    begin
        Initialize();
        GetFilteredHeader(Header);
        Card.Trap();
        Page.Run(Page::"PG Card Split Part", Header);
        Trace.Reset();

        Card.New();

        if Trace.PartCurrentCount() <> 0 then
            Error('Expected no empty part current-record calls.');
        Card.Close();
    end;

    [Test]
    procedure TestField_SetValue_DraftWithControlValidation()
    var
        Card: TestPage "PG Card Control Validate";
        Header: Record "PG Trapped Card Header";
    begin
        Initialize();
        AddDetail(0, 100, 'Blank link');
        AddDetail(10, 200, 'Assigned link');
        GetFilteredHeader(Header);
        Card.Trap();
        Page.Run(Page::"PG Card Control Validate", Header);
        Card.New();

        Card.Title.SetValue('First edit');
        Card.Note.SetValue('Second edit');
        Card.Entries.First();
        Card.Entries.DetailText.AssertEquals('Assigned link');
        Card.Close();

        Header.Get(10);
        Header.TestField(Description, 'Changed by control');
    end;

    [Test]
    procedure Record_Validate_NestedFromCard_WithViewOnlyFilter()
    var
        Card: TestPage "PG Card View Filter";
        Header: Record "PG Trapped Card Header";
    begin
        Initialize();
        AddTarget('MATCH', Enum::"PG Trapped Card Kind"::Selected);
        Header.Get(1);
        Card.Trap();
        Page.Run(Page::"PG Card View Filter", Header);
        Card.New();
        Card.Title.SetValue('Create record');
        Card.Note.SetValue('Save record');

        Card.Choice.SetValue('MATCH');
        Card.Close();

        Header.Get(10);
        Header.TestField(Target, 'MATCH');
    end;

    [Test]
    procedure TestField_SetValue_TargetDirectly()
    var
        Card: TestPage "PG Trapped Card";
        Header: Record "PG Trapped Card Header";
    begin
        Initialize();
        AddTarget('MATCH', Enum::"PG Trapped Card Kind"::Selected);
        OpenCard(Card);
        Card.New();
        Card.Title.SetValue('Create record');
        Card.Note.SetValue('Save record');

        Card.Target.SetValue('MATCH');
        Card.Close();

        Header.Get(10);
        Header.TestField(Target, 'MATCH');
    end;

    local procedure Initialize()
    var
        Header: Record "PG Trapped Card Header";
        Detail: Record "PG Trapped Card Detail";
        Target: Record "PG Trapped Card Target";
        Trace: Codeunit "PG Trapped Card Trace";
    begin
        Header.DeleteAll();
        Detail.DeleteAll();
        Target.DeleteAll();
        Trace.Reset();

        Header.Id := 1;
        Header.Title := 'Existing';
        Header.Insert();
    end;

    local procedure OpenCard(var Card: TestPage "PG Trapped Card")
    var
        Header: Record "PG Trapped Card Header";
    begin
        GetFilteredHeader(Header);
        Card.Trap();
        Page.Run(Page::"PG Trapped Card", Header);
    end;

    local procedure GetFilteredHeader(var Header: Record "PG Trapped Card Header")
    begin
        Header.Get(1);
        Header.FilterGroup(2);
        Header.SetRange("Kind Filter", Header."Kind Filter"::Selected);
        Header.FilterGroup(0);
    end;

    local procedure AddDetail(HeaderId: Integer; Id: Integer; TextValue: Text[30])
    var
        Detail: Record "PG Trapped Card Detail";
    begin
        Detail."Header Id" := HeaderId;
        Detail.Id := Id;
        Detail.DetailText := TextValue;
        Detail.Insert();
    end;

    local procedure AddTarget(CodeValue: Code[10]; Kind: Enum "PG Trapped Card Kind")
    var
        Target: Record "PG Trapped Card Target";
    begin
        Target.Code := CodeValue;
        Target.Kind := Kind;
        Target.Insert();
    end;
}
