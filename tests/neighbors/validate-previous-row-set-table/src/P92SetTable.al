codeunit 72213 "LT P92 SetTable"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Run the seven unfiltered controls before any filtered refusal on main.
    // Their results then describe their own assertions on both builds.
    [Test]
    procedure RecordRef_SetTable_LoadedXRec_KeepsFieldsAndFreshView()
    // CLAIM: SetTable keeps xRec's fields and view for a row loaded by Get without filters.
    var
        Relay: Codeunit "REC SetTable Relay";
        Row: Record "REC SetTable Previous Row";
    begin
        Initialize();
        Row.Get(1);
        Row.Validate(Marker, 21);
        Relay.Expect('Marker=12');
    end;

    [Test]
    procedure RecordRef_SetTable_NewXRec_KeepsFieldsAndFreshView()
    // CLAIM: SetTable keeps xRec's fields and view when validating a new unfiltered row.
    var
        Relay: Codeunit "REC SetTable Relay";
        Row: Record "REC SetTable Previous Row";
    begin
        Initialize();
        Row.Id := 2;
        Row.Init();
        Row.Validate(Marker, 21);
        Relay.Expect('Marker=0');
    end;

    [Test]
    procedure RecordRef_SetTable_UnfilteredXRecAfterInit_KeepsFieldsAndFreshView()
    // CLAIM: SetTable keeps xRec's fields and view after an unfiltered FindLast followed by Init.
    var
        Relay: Codeunit "REC SetTable Relay";
        Row: Record "REC SetTable Previous Row";
    begin
        Initialize();
        Row.FindLast();
        Row.Id := 2;
        Row.Init();
        Row.Validate(Marker, 21);
        Relay.Expect('Marker=0');
    end;

    [Test]
    procedure RecordRef_SetTable_LocalRowEvent_KeepsMarker()
    // CLAIM: SetTable returns the stored marker via the same subscriber for an unfiltered local record.
    var
        Row: Record "REC SetTable Previous Row";
        Ref: RecordRef;
        Relay: Codeunit "REC SetTable Relay";
        ObservedId: Integer;
        Observed: Integer;
        ObservedView: Text;
        ObservedAmount: Decimal;
        ObservedToken: Code[20];
        GroupValue: Code[10];
        BatchValue: Code[10];
    begin
        Initialize();
        Row.Get(1);
        Ref.GetTable(Row);
        Relay.ReadThroughEvent(Ref, ObservedId, Observed, ObservedView, ObservedAmount, ObservedToken, GroupValue, BatchValue);
        if Observed <> 12 then
            Error('Expected the reference to preserve the stored marker.');
    end;

    [Test]
    procedure RecordRef_SetTable_UnitsNoFilter_KeepsBothRows()
    // CLAIM: Validating Units without filters transfers both field images with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.Validate(Units, 23);
        Relay.Expect('Rec=4/A/B/3.5/23/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_MediumValueNoFilter_KeepsBothRows()
    // CLAIM: Validating MediumValue without filters transfers both field images with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.Validate(MediumValue, 'LONGER-THAN-TWENTY-CHARS');
        Relay.Expect('Rec=4/A/B/3.5/12/2.5/X/LONGER-THAN-TWENTY-CHARS/PRIOR/7/13/4.5/BEFORE;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_AmountNoFilter_KeepsBothRows()
    // CLAIM: Validating Amount without filters transfers both field images with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.Validate(Amount, 9.5);
        Relay.Expect('Rec=4/A/B/3.5/12/9.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_FilteredLoadedXRec_KeepsFieldsAndFreshView()
    // CLAIM: SetTable keeps xRec's fields and view when validating a row loaded under a range.
    var
        Relay: Codeunit "REC SetTable Relay";
        Row: Record "REC SetTable Previous Row";
    begin
        Initialize();
        Row.SetRange(Marker, 12);
        Row.FindLast();
        Row.Validate(Marker, 21);
        Relay.Expect('Marker=12');
    end;

    [Test]
    procedure RecordRef_SetTable_FilteredNewXRec_KeepsFieldsAndFreshView()
    // CLAIM: SetTable keeps xRec's fields and view when validating a new row under a range.
    var
        Relay: Codeunit "REC SetTable Relay";
        Row: Record "REC SetTable Previous Row";
    begin
        Initialize();
        Row.SetRange(Id, 2);
        if Row.IsEmpty() then
            Row.Id := 2;
        Row.Init();
        Row.Validate(Marker, 21);
        Relay.Expect('Marker=0');
    end;

    [Test]
    procedure RecordRef_SetTable_FilteredXRecAfterInit_KeepsFieldsAndFreshView()
    // CLAIM: SetTable keeps xRec's fields and view after a filtered FindLast followed by Init.
    var
        Relay: Codeunit "REC SetTable Relay";
        Row: Record "REC SetTable Previous Row";
    begin
        Initialize();
        Row.SetRange(Marker, 12);
        Row.FindLast();
        Row.Id := 2;
        Row.Init();
        Row.Validate(Marker, 21);
        Relay.Expect('Marker=0');
    end;

    [Test]
    procedure RecordRef_SetTable_XRecTwoCodeRanges_KeepsFieldsAndFreshView()
    // CLAIM: SetTable keeps xRec's fields and fresh view for an initialized row under two Code key ranges.
    var
        Relay: Codeunit "REC SetTable Relay";
        Row: Record "REC SetTable Previous Row";
    begin
        Initialize();
        Row.SetRange("Group Code", 'A');
        Row.SetRange("Batch Code", 'B');
        if not Row.IsEmpty() then
            Error('Expected an empty search.');
        Row.Id := 2;
        Row."Group Code" := 'A';
        Row."Batch Code" := 'B';
        Row.Init();
        Row.Validate(Marker, 21);
        Relay.Expect('Marker=0');
    end;

    [Test]
    procedure RecordRef_SetTable_XRecTwoCodeRangesAfterInit_KeepsFieldsAndFreshView()
    // CLAIM: SetTable keeps xRec's fields and fresh view after FindLast and Init under two Code key ranges.
    var
        Relay: Codeunit "REC SetTable Relay";
        Row: Record "REC SetTable Previous Row";
    begin
        Initialize();
        Row.Id := 2;
        Row."Group Code" := 'A';
        Row."Batch Code" := 'B';
        Row.Marker := 12;
        Row.Insert();
        Row.SetRange("Group Code", 'A');
        Row.SetRange("Batch Code", 'B');
        Row.FindLast();
        Row.Id += 1;
        Row.Init();
        Row.Validate(Marker, 21);
        Relay.Expect('Marker=0');
    end;

    [Test]
    procedure RecordRef_SetTable_RecTwoCodeRanges_KeepsFieldsAndFreshView()
    // CLAIM: SetTable keeps the validated Decimal value and fresh view for an initialized row under two Code key ranges.
    var
        Relay: Codeunit "REC SetTable Relay";
        Row: Record "REC SetTable Previous Row";
    begin
        Initialize();
        Row.SetRange("Group Code", 'A');
        Row.SetRange("Batch Code", 'B');
        if not Row.IsEmpty() then
            Error('Expected an empty search.');
        Row.Id := 2;
        Row."Group Code" := 'A';
        Row."Batch Code" := 'B';
        Row.Init();
        Row.Validate(Amount, 21.5);
        Relay.Expect('Amount=21.5');
    end;

    [Test]
    procedure RecordRef_SetTable_RecTwoCodeRangesAfterInit_KeepsFieldsAndFreshView()
    // CLAIM: SetTable keeps the validated Decimal value and fresh view after FindLast and Init under two Code key ranges.
    var
        Relay: Codeunit "REC SetTable Relay";
        Row: Record "REC SetTable Previous Row";
    begin
        Initialize();
        Row.Id := 2;
        Row."Group Code" := 'A';
        Row."Batch Code" := 'B';
        Row.Insert();
        Row.SetRange("Group Code", 'A');
        Row.SetRange("Batch Code", 'B');
        Row.FindLast();
        Row.Id += 1;
        Row.Init();
        Row.Validate(Amount, 21.5);
        Relay.Expect('Amount=21.5');
    end;

    [Test]
    procedure RecordRef_SetTable_RecOneCodeRange_KeepsFieldsAndFreshView()
    // CLAIM: A single Code range leaves the validated Decimal value and fresh view on the current copy.
    var
        Relay: Codeunit "REC SetTable Relay";
        Row: Record "REC SetTable Previous Row";
    begin
        Initialize();
        Row.SetRange("Group Code", 'A');
        if not Row.IsEmpty() then
            Error('Expected an empty search.');
        Row.Id := 2;
        Row."Group Code" := 'A';
        Row."Batch Code" := 'B';
        Row.Init();
        Row.Validate(Amount, 21.5);
        Relay.Expect('Amount=21.5');
    end;

    [Test]
    procedure RecordRef_SetTable_XRecGroupTwo_KeepsFieldsAndFreshView()
    // CLAIM: A group-two range leaves the previous fields and fresh view on the copy.
    var
        Relay: Codeunit "REC SetTable Relay";
        Row: Record "REC SetTable Previous Row";
    begin
        Initialize();
        Row.FilterGroup(2);
        Row.SetRange(Marker, 12);
        Row.FindLast();
        Row.Validate(Marker, 21);
        Relay.Expect('Marker=12');
    end;

    [Test]
    procedure RecordRef_SetTable_XRecOpenEndedFilter_KeepsFieldsAndFreshView()
    // CLAIM: An open-ended filter leaves the previous fields and fresh view on the copy.
    var
        Relay: Codeunit "REC SetTable Relay";
        Row: Record "REC SetTable Previous Row";
    begin
        Initialize();
        Row.SetFilter(Marker, '>=%1', 12);
        Row.FindLast();
        Row.Validate(Marker, 21);
        Relay.Expect('Marker=12');
    end;

    [Test]
    procedure RecordRef_SetTable_CodeValidateTwoRanges_KeepsXRecAndView()
    // CLAIM: The subscriber sees the previous Code value and default view without reading the view first.
    var
        Relay: Codeunit "REC SetTable Relay";
        Row: Record "REC SetTable Previous Row";
    begin
        Initialize();
        Row.SetRange("Group Code", 'A');
        Row.SetRange("Batch Code", 'B');
        if not Row.IsEmpty() then
            Error('Expected an empty search.');
        Row.Id := 2;
        Row."Group Code" := 'A';
        Row."Batch Code" := 'B';
        Row.Init();
        Row.Token := 'OLD';
        Row.Validate(Token, 'NEW');
        Relay.Expect('Token=OLD');
    end;

    [Test]
    procedure RecordRef_SetTable_CodeValidateTwoRangesAfterFindLast_KeepsXRecAndView()
    // CLAIM: The subscriber sees the previous Code value and default view without reading the view first.
    var
        Relay: Codeunit "REC SetTable Relay";
        Row: Record "REC SetTable Previous Row";
    begin
        Initialize();
        Row.Id := 2;
        Row."Group Code" := 'A';
        Row."Batch Code" := 'B';
        Row.Insert();
        Row.SetRange("Group Code", 'A');
        Row.SetRange("Batch Code", 'B');
        Row.FindLast();
        Row.Id += 1;
        Row.Init();
        Row.Token := 'OLD';
        Row.Validate(Token, 'NEW');
        Relay.Expect('Token=OLD');
    end;

    [Test]
    procedure RecordRef_SetTable_CodeValidateOneRange_KeepsXRecAndView()
    // CLAIM: The subscriber sees the previous Code value and default view without reading the view first.
    var
        Relay: Codeunit "REC SetTable Relay";
        Row: Record "REC SetTable Previous Row";
    begin
        Initialize();
        Row.SetRange("Group Code", 'A');
        if not Row.IsEmpty() then
            Error('Expected an empty search.');
        Row.Id := 2;
        Row."Group Code" := 'A';
        Row."Batch Code" := 'B';
        Row.Init();
        Row.Token := 'OLD';
        Row.Validate(Token, 'NEW');
        Relay.Expect('Token=OLD');
    end;

    [Test]
    procedure RecordRef_SetTable_TagValidateTwoRanges_KeepsXRecAndView()
    // CLAIM: The subscriber sees the previous Code[10] value and default view without reading the view first.
    var
        Relay: Codeunit "REC SetTable Relay";
        Row: Record "REC SetTable Previous Row";
    begin
        Initialize();
        Row.SetRange("Group Code", 'A');
        Row.SetRange("Batch Code", 'B');
        if not Row.IsEmpty() then
            Error('Expected an empty search.');
        Row.Id := 2;
        Row."Group Code" := 'A';
        Row."Batch Code" := 'B';
        Row.Init();
        Row.Tag := 'OLD';
        Row.Validate(Tag, 'NEW');
        Relay.Expect('Tag=OLD');
    end;

    [Test]
    procedure RecordRef_SetTable_TagValidateTwoRangesAfterFindLast_KeepsXRecAndView()
    // CLAIM: The subscriber sees the previous Code[10] value and default view without reading the view first.
    var
        Relay: Codeunit "REC SetTable Relay";
        Row: Record "REC SetTable Previous Row";
    begin
        Initialize();
        Row.Id := 2;
        Row."Group Code" := 'A';
        Row."Batch Code" := 'B';
        Row.Insert();
        Row.SetRange("Group Code", 'A');
        Row.SetRange("Batch Code", 'B');
        Row.FindLast();
        Row.Id += 1;
        Row.Init();
        Row.Tag := 'OLD';
        Row.Validate(Tag, 'NEW');
        Relay.Expect('Tag=OLD');
    end;

    [Test]
    procedure RecordRef_SetTable_TagValidateOneRange_KeepsXRecAndView()
    // CLAIM: The subscriber sees the previous Code[10] value and default view without reading the view first.
    var
        Relay: Codeunit "REC SetTable Relay";
        Row: Record "REC SetTable Previous Row";
    begin
        Initialize();
        Row.SetRange("Group Code", 'A');
        if not Row.IsEmpty() then
            Error('Expected an empty search.');
        Row.Id := 2;
        Row."Group Code" := 'A';
        Row."Batch Code" := 'B';
        Row.Init();
        Row.Tag := 'OLD';
        Row.Validate(Tag, 'NEW');
        Relay.Expect('Tag=OLD');
    end;

    [Test]
    procedure RecordRef_SetTable_SuccessiveCodeValidations_KeepsXRecAndView()
    // CLAIM: Two successive validations each transfer their own previous code and a default view.
    var
        Relay: Codeunit "REC SetTable Relay";
        Row: Record "REC SetTable Previous Row";
    begin
        Initialize();
        Row.SetRange("Group Code", 'A');
        Row.SetRange("Batch Code", 'B');
        if not Row.IsEmpty() then
            Error('Expected an empty search.');
        Row.Id := 2;
        Row."Group Code" := 'A';
        Row."Batch Code" := 'B';
        Row.Init();
        Row.Token := 'OLD';
        Row.Validate(Token, 'NEW');
        Relay.Expect('Token=OLD');
        Row.Tag := 'OLD';
        Row.Validate(Tag, 'NEW');
        Relay.Expect('Token=OLDTag=OLD');
    end;

    [Test]
    procedure RecordRef_SetTable_UnitsOneInteger_KeepsBothRows()
    // CLAIM: Validating Units with one Integer range transfers both field images with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.SetRange(Id, 4);
        Row.Validate(Units, 23);
        Relay.Expect('Rec=4/A/B/3.5/23/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_UnitsTwoIntegers_KeepsBothRows()
    // CLAIM: Validating Units with two Integer ranges transfers both field images with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.SetRange(Id, 4);
        Row.SetRange(SequenceNo, 7);
        Row.Validate(Units, 23);
        Relay.Expect('Rec=4/A/B/3.5/23/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_UnitsThreeIntegers_KeepsBothRows()
    // CLAIM: Validating Units with three Integer ranges transfers both field images with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.SetRange(Id, 4);
        Row.SetRange(SequenceNo, 7);
        Row.SetRange(Units, 12);
        Row.Validate(Units, 23);
        Relay.Expect('Rec=4/A/B/3.5/23/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_UnitsOneCode_KeepsBothRows()
    // CLAIM: Validating Units with one Code range transfers both field images with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.SetRange(GroupKey, 'A');
        Row.Validate(Units, 23);
        Relay.Expect('Rec=4/A/B/3.5/23/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_UnitsTwoCodes_KeepsBothRows()
    // CLAIM: Validating Units with two Code ranges transfers both field images with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.SetRange(GroupKey, 'A');
        Row.SetRange(BatchKey, 'B');
        Row.Validate(Units, 23);
        Relay.Expect('Rec=4/A/B/3.5/23/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_UnitsThreeCodes_KeepsBothRows()
    // CLAIM: Validating Units with three Code ranges transfers both field images with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.SetRange(GroupKey, 'A');
        Row.SetRange(BatchKey, 'B');
        Row.SetRange(MediumValue, 'OLD');
        Row.Validate(Units, 23);
        Relay.Expect('Rec=4/A/B/3.5/23/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_UnitsFirstTwoKeys_KeepsBothRows()
    // CLAIM: Validating Units with ranges on the first two key fields transfers both field images with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.SetRange(Id, 4);
        Row.SetRange(GroupKey, 'A');
        Row.Validate(Units, 23);
        Relay.Expect('Rec=4/A/B/3.5/23/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_UnitsOuterKeys_KeepsBothRows()
    // CLAIM: Validating Units with ranges on nonadjacent key fields transfers both field images with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.SetRange(Id, 4);
        Row.SetRange(BatchKey, 'B');
        Row.Validate(Units, 23);
        Relay.Expect('Rec=4/A/B/3.5/23/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_UnitsThreeKeys_KeepsBothRows()
    // CLAIM: Validating Units with three key ranges transfers both field images with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.SetRange(Id, 4);
        Row.SetRange(GroupKey, 'A');
        Row.SetRange(BatchKey, 'B');
        Row.Validate(Units, 23);
        Relay.Expect('Rec=4/A/B/3.5/23/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_UnitsGroupTwo_KeepsBothRows()
    // CLAIM: Validating Units in filter group 2 transfers both field images with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.FilterGroup(2);
        Row.SetRange(GroupKey, 'A');
        Row.SetRange(BatchKey, 'B');
        Row.Validate(Units, 23);
        Relay.Expect('Rec=4/A/B/3.5/23/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_UnitsOpenInteger_KeepsBothRows()
    // CLAIM: Validating Units with an open Integer filter transfers both field images with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.SetFilter(Id, '>=%1', 4);
        Row.Validate(Units, 23);
        Relay.Expect('Rec=4/A/B/3.5/23/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_UnitsOpenCode_KeepsBothRows()
    // CLAIM: Validating Units with an open Code filter transfers both field images with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.SetFilter(GroupKey, '>=%1', 'A');
        Row.Validate(Units, 23);
        Relay.Expect('Rec=4/A/B/3.5/23/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_UnitsOutsideRange_KeepsBothRows()
    // CLAIM: Validating Units after changing a filtered field on the loaded row transfers both field images with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.SetRange(GroupKey, 'A');
        Row.SetRange(BatchKey, 'B');
        Row.FindLast();
        Row.GroupKey := 'Z';
        Row.Validate(Units, 23);
        Relay.Expect('Rec=4/Z/B/3.5/23/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=4/Z/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_UnitsOpenGroupTwo_KeepsBothRows()
    // CLAIM: Validating Units with an open filter in group 2 transfers both field images with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.FilterGroup(2);
        Row.SetFilter(Id, '>=%1', 4);
        Row.Validate(Units, 23);
        Relay.Expect('Rec=4/A/B/3.5/23/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_MediumValueOneInteger_KeepsBothRows()
    // CLAIM: Validating MediumValue with one Integer range transfers both field images with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.SetRange(Id, 4);
        Row.Validate(MediumValue, 'LONGER-THAN-TWENTY-CHARS');
        Relay.Expect('Rec=4/A/B/3.5/12/2.5/X/LONGER-THAN-TWENTY-CHARS/PRIOR/7/13/4.5/BEFORE;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_MediumValueTwoIntegers_KeepsBothRows()
    // CLAIM: Validating MediumValue with two Integer ranges transfers both field images with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.SetRange(Id, 4);
        Row.SetRange(SequenceNo, 7);
        Row.Validate(MediumValue, 'LONGER-THAN-TWENTY-CHARS');
        Relay.Expect('Rec=4/A/B/3.5/12/2.5/X/LONGER-THAN-TWENTY-CHARS/PRIOR/7/13/4.5/BEFORE;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_MediumValueThreeIntegers_KeepsBothRows()
    // CLAIM: Validating MediumValue with three Integer ranges transfers both field images with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.SetRange(Id, 4);
        Row.SetRange(SequenceNo, 7);
        Row.SetRange(Units, 12);
        Row.Validate(MediumValue, 'LONGER-THAN-TWENTY-CHARS');
        Relay.Expect('Rec=4/A/B/3.5/12/2.5/X/LONGER-THAN-TWENTY-CHARS/PRIOR/7/13/4.5/BEFORE;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_MediumValueOneCode_KeepsBothRows()
    // CLAIM: Validating MediumValue with one Code range transfers both field images with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.SetRange(GroupKey, 'A');
        Row.Validate(MediumValue, 'LONGER-THAN-TWENTY-CHARS');
        Relay.Expect('Rec=4/A/B/3.5/12/2.5/X/LONGER-THAN-TWENTY-CHARS/PRIOR/7/13/4.5/BEFORE;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_MediumValueTwoCodes_KeepsBothRows()
    // CLAIM: Validating MediumValue with two Code ranges transfers both field images with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.SetRange(GroupKey, 'A');
        Row.SetRange(BatchKey, 'B');
        Row.Validate(MediumValue, 'LONGER-THAN-TWENTY-CHARS');
        Relay.Expect('Rec=4/A/B/3.5/12/2.5/X/LONGER-THAN-TWENTY-CHARS/PRIOR/7/13/4.5/BEFORE;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_MediumValueThreeCodes_KeepsBothRows()
    // CLAIM: Validating MediumValue with three Code ranges transfers both field images with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.SetRange(GroupKey, 'A');
        Row.SetRange(BatchKey, 'B');
        Row.SetRange(MediumValue, 'OLD');
        Row.Validate(MediumValue, 'LONGER-THAN-TWENTY-CHARS');
        Relay.Expect('Rec=4/A/B/3.5/12/2.5/X/LONGER-THAN-TWENTY-CHARS/PRIOR/7/13/4.5/BEFORE;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_MediumValueFirstTwoKeys_KeepsBothRows()
    // CLAIM: Validating MediumValue with ranges on the first two key fields transfers both field images with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.SetRange(Id, 4);
        Row.SetRange(GroupKey, 'A');
        Row.Validate(MediumValue, 'LONGER-THAN-TWENTY-CHARS');
        Relay.Expect('Rec=4/A/B/3.5/12/2.5/X/LONGER-THAN-TWENTY-CHARS/PRIOR/7/13/4.5/BEFORE;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_MediumValueOuterKeys_KeepsBothRows()
    // CLAIM: Validating MediumValue with ranges on nonadjacent key fields transfers both field images with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.SetRange(Id, 4);
        Row.SetRange(BatchKey, 'B');
        Row.Validate(MediumValue, 'LONGER-THAN-TWENTY-CHARS');
        Relay.Expect('Rec=4/A/B/3.5/12/2.5/X/LONGER-THAN-TWENTY-CHARS/PRIOR/7/13/4.5/BEFORE;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_MediumValueThreeKeys_KeepsBothRows()
    // CLAIM: Validating MediumValue with three key ranges transfers both field images with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.SetRange(Id, 4);
        Row.SetRange(GroupKey, 'A');
        Row.SetRange(BatchKey, 'B');
        Row.Validate(MediumValue, 'LONGER-THAN-TWENTY-CHARS');
        Relay.Expect('Rec=4/A/B/3.5/12/2.5/X/LONGER-THAN-TWENTY-CHARS/PRIOR/7/13/4.5/BEFORE;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_MediumValueGroupTwo_KeepsBothRows()
    // CLAIM: Validating MediumValue in filter group 2 transfers both field images with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.FilterGroup(2);
        Row.SetRange(GroupKey, 'A');
        Row.SetRange(BatchKey, 'B');
        Row.Validate(MediumValue, 'LONGER-THAN-TWENTY-CHARS');
        Relay.Expect('Rec=4/A/B/3.5/12/2.5/X/LONGER-THAN-TWENTY-CHARS/PRIOR/7/13/4.5/BEFORE;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_MediumValueOpenInteger_KeepsBothRows()
    // CLAIM: Validating MediumValue with an open Integer filter transfers both field images with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.SetFilter(Id, '>=%1', 4);
        Row.Validate(MediumValue, 'LONGER-THAN-TWENTY-CHARS');
        Relay.Expect('Rec=4/A/B/3.5/12/2.5/X/LONGER-THAN-TWENTY-CHARS/PRIOR/7/13/4.5/BEFORE;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_MediumValueOpenCode_KeepsBothRows()
    // CLAIM: Validating MediumValue with an open Code filter transfers both field images with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.SetFilter(GroupKey, '>=%1', 'A');
        Row.Validate(MediumValue, 'LONGER-THAN-TWENTY-CHARS');
        Relay.Expect('Rec=4/A/B/3.5/12/2.5/X/LONGER-THAN-TWENTY-CHARS/PRIOR/7/13/4.5/BEFORE;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_MediumValueOutsideRange_KeepsBothRows()
    // CLAIM: Validating MediumValue after changing a filtered field on the loaded row transfers both field images with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.SetRange(GroupKey, 'A');
        Row.SetRange(BatchKey, 'B');
        Row.FindLast();
        Row.GroupKey := 'Z';
        Row.Validate(MediumValue, 'LONGER-THAN-TWENTY-CHARS');
        Relay.Expect('Rec=4/Z/B/3.5/12/2.5/X/LONGER-THAN-TWENTY-CHARS/PRIOR/7/13/4.5/BEFORE;xRec=4/Z/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_MediumValueOpenGroupTwo_KeepsBothRows()
    // CLAIM: Validating MediumValue with an open filter in group 2 transfers both field images with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.FilterGroup(2);
        Row.SetFilter(Id, '>=%1', 4);
        Row.Validate(MediumValue, 'LONGER-THAN-TWENTY-CHARS');
        Relay.Expect('Rec=4/A/B/3.5/12/2.5/X/LONGER-THAN-TWENTY-CHARS/PRIOR/7/13/4.5/BEFORE;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_AmountOneInteger_KeepsBothRows()
    // CLAIM: Validating Amount with one Integer range transfers both field images with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.SetRange(Id, 4);
        Row.Validate(Amount, 9.5);
        Relay.Expect('Rec=4/A/B/3.5/12/9.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_AmountTwoIntegers_KeepsBothRows()
    // CLAIM: Validating Amount with two Integer ranges transfers both field images with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.SetRange(Id, 4);
        Row.SetRange(SequenceNo, 7);
        Row.Validate(Amount, 9.5);
        Relay.Expect('Rec=4/A/B/3.5/12/9.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_AmountThreeIntegers_KeepsBothRows()
    // CLAIM: Validating Amount with three Integer ranges transfers both field images with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.SetRange(Id, 4);
        Row.SetRange(SequenceNo, 7);
        Row.SetRange(Units, 12);
        Row.Validate(Amount, 9.5);
        Relay.Expect('Rec=4/A/B/3.5/12/9.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_AmountOneCode_KeepsBothRows()
    // CLAIM: Validating Amount with one Code range transfers both field images with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.SetRange(GroupKey, 'A');
        Row.Validate(Amount, 9.5);
        Relay.Expect('Rec=4/A/B/3.5/12/9.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_AmountTwoCodes_KeepsBothRows()
    // CLAIM: Validating Amount with two Code ranges transfers both field images with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.SetRange(GroupKey, 'A');
        Row.SetRange(BatchKey, 'B');
        Row.Validate(Amount, 9.5);
        Relay.Expect('Rec=4/A/B/3.5/12/9.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_AmountThreeCodes_KeepsBothRows()
    // CLAIM: Validating Amount with three Code ranges transfers both field images with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.SetRange(GroupKey, 'A');
        Row.SetRange(BatchKey, 'B');
        Row.SetRange(MediumValue, 'OLD');
        Row.Validate(Amount, 9.5);
        Relay.Expect('Rec=4/A/B/3.5/12/9.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_AmountFirstTwoKeys_KeepsBothRows()
    // CLAIM: Validating Amount with ranges on the first two key fields transfers both field images with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.SetRange(Id, 4);
        Row.SetRange(GroupKey, 'A');
        Row.Validate(Amount, 9.5);
        Relay.Expect('Rec=4/A/B/3.5/12/9.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_AmountOuterKeys_KeepsBothRows()
    // CLAIM: Validating Amount with ranges on nonadjacent key fields transfers both field images with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.SetRange(Id, 4);
        Row.SetRange(BatchKey, 'B');
        Row.Validate(Amount, 9.5);
        Relay.Expect('Rec=4/A/B/3.5/12/9.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_AmountThreeKeys_KeepsBothRows()
    // CLAIM: Validating Amount with three key ranges transfers both field images with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.SetRange(Id, 4);
        Row.SetRange(GroupKey, 'A');
        Row.SetRange(BatchKey, 'B');
        Row.Validate(Amount, 9.5);
        Relay.Expect('Rec=4/A/B/3.5/12/9.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_AmountGroupTwo_KeepsBothRows()
    // CLAIM: Validating Amount in filter group 2 transfers both field images with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.FilterGroup(2);
        Row.SetRange(GroupKey, 'A');
        Row.SetRange(BatchKey, 'B');
        Row.Validate(Amount, 9.5);
        Relay.Expect('Rec=4/A/B/3.5/12/9.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_AmountOpenInteger_KeepsBothRows()
    // CLAIM: Validating Amount with an open Integer filter transfers both field images with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.SetFilter(Id, '>=%1', 4);
        Row.Validate(Amount, 9.5);
        Relay.Expect('Rec=4/A/B/3.5/12/9.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_AmountOpenCode_KeepsBothRows()
    // CLAIM: Validating Amount with an open Code filter transfers both field images with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.SetFilter(GroupKey, '>=%1', 'A');
        Row.Validate(Amount, 9.5);
        Relay.Expect('Rec=4/A/B/3.5/12/9.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_AmountOutsideRange_KeepsBothRows()
    // CLAIM: Validating Amount after changing a filtered field on the loaded row transfers both field images with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.SetRange(GroupKey, 'A');
        Row.SetRange(BatchKey, 'B');
        Row.FindLast();
        Row.GroupKey := 'Z';
        Row.Validate(Amount, 9.5);
        Relay.Expect('Rec=4/Z/B/3.5/12/9.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=4/Z/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_AmountOpenGroupTwo_KeepsBothRows()
    // CLAIM: Validating Amount with an open filter in group 2 transfers both field images with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.FilterGroup(2);
        Row.SetFilter(Id, '>=%1', 4);
        Row.Validate(Amount, 9.5);
        Relay.Expect('Rec=4/A/B/3.5/12/9.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_LocalUnitsOneInteger_KeepsBothRows()
    // CLAIM: Validating LocalUnits with one Integer range transfers both field images with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.SetRange(Id, 4);
        Row.Validate(LocalUnits, 23);
        Relay.Expect('Rec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/23/4.5/BEFORE;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_LocalUnitsTwoCodes_KeepsBothRows()
    // CLAIM: Validating LocalUnits with two Code ranges transfers both field images with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.SetRange(GroupKey, 'A');
        Row.SetRange(BatchKey, 'B');
        Row.Validate(LocalUnits, 23);
        Relay.Expect('Rec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/23/4.5/BEFORE;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_LocalUnitsOutsideRange_KeepsBothRows()
    // CLAIM: Validating LocalUnits after changing a filtered field on the loaded row transfers both field images with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.SetRange(GroupKey, 'A');
        Row.SetRange(BatchKey, 'B');
        Row.FindLast();
        Row.GroupKey := 'Z';
        Row.Validate(LocalUnits, 23);
        Relay.Expect('Rec=4/Z/B/3.5/12/2.5/X/OLD/PRIOR/7/23/4.5/BEFORE;xRec=4/Z/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_LocalAmountOneInteger_KeepsBothRows()
    // CLAIM: Validating LocalAmount with one Integer range transfers both field images with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.SetRange(Id, 4);
        Row.Validate(LocalAmount, 9.5);
        Relay.Expect('Rec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/9.5/BEFORE;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_LocalAmountTwoCodes_KeepsBothRows()
    // CLAIM: Validating LocalAmount with two Code ranges transfers both field images with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.SetRange(GroupKey, 'A');
        Row.SetRange(BatchKey, 'B');
        Row.Validate(LocalAmount, 9.5);
        Relay.Expect('Rec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/9.5/BEFORE;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_LocalAmountOutsideRange_KeepsBothRows()
    // CLAIM: Validating LocalAmount after changing a filtered field on the loaded row transfers both field images with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.SetRange(GroupKey, 'A');
        Row.SetRange(BatchKey, 'B');
        Row.FindLast();
        Row.GroupKey := 'Z';
        Row.Validate(LocalAmount, 9.5);
        Relay.Expect('Rec=4/Z/B/3.5/12/2.5/X/OLD/PRIOR/7/13/9.5/BEFORE;xRec=4/Z/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_LocalCodeOneInteger_KeepsBothRows()
    // CLAIM: Validating LocalCode with one Integer range transfers both field images with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.SetRange(Id, 4);
        Row.Validate(LocalCode, 'Y');
        Relay.Expect('Rec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/Y;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_LocalCodeTwoCodes_KeepsBothRows()
    // CLAIM: Validating LocalCode with two Code ranges transfers both field images with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.SetRange(GroupKey, 'A');
        Row.SetRange(BatchKey, 'B');
        Row.Validate(LocalCode, 'Y');
        Relay.Expect('Rec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/Y;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_LocalCodeOutsideRange_KeepsBothRows()
    // CLAIM: Validating LocalCode after changing a filtered field on the loaded row transfers both field images with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.SetRange(GroupKey, 'A');
        Row.SetRange(BatchKey, 'B');
        Row.FindLast();
        Row.GroupKey := 'Z';
        Row.Validate(LocalCode, 'Y');
        Relay.Expect('Rec=4/Z/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/Y;xRec=4/Z/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_ShortValueOneInteger_KeepsBothRows()
    // CLAIM: Validating ShortValue with one Integer range transfers both field images with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.SetRange(Id, 4);
        Row.Validate(ShortValue, 'Y');
        Relay.Expect('Rec=4/A/B/3.5/12/2.5/Y/OLD/PRIOR/7/13/4.5/BEFORE;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_ShortValueTwoCodes_KeepsBothRows()
    // CLAIM: Validating ShortValue with two Code ranges transfers both field images with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.SetRange(GroupKey, 'A');
        Row.SetRange(BatchKey, 'B');
        Row.Validate(ShortValue, 'Y');
        Relay.Expect('Rec=4/A/B/3.5/12/2.5/Y/OLD/PRIOR/7/13/4.5/BEFORE;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_ShortValueOutsideRange_KeepsBothRows()
    // CLAIM: Validating ShortValue after changing a filtered field on the loaded row transfers both field images with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.SetRange(GroupKey, 'A');
        Row.SetRange(BatchKey, 'B');
        Row.FindLast();
        Row.GroupKey := 'Z';
        Row.Validate(ShortValue, 'Y');
        Relay.Expect('Rec=4/Z/B/3.5/12/2.5/Y/OLD/PRIOR/7/13/4.5/BEFORE;xRec=4/Z/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_LongValueOneInteger_KeepsBothRows()
    // CLAIM: Validating LongValue with one Integer range transfers both field images with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.SetRange(Id, 4);
        Row.Validate(LongValue, 'A-VALUE-LONGER-THAN-THIRTY-CHARACTERS');
        Relay.Expect('Rec=4/A/B/3.5/12/2.5/X/OLD/A-VALUE-LONGER-THAN-THIRTY-CHARACTERS/7/13/4.5/BEFORE;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_LongValueTwoCodes_KeepsBothRows()
    // CLAIM: Validating LongValue with two Code ranges transfers both field images with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.SetRange(GroupKey, 'A');
        Row.SetRange(BatchKey, 'B');
        Row.Validate(LongValue, 'A-VALUE-LONGER-THAN-THIRTY-CHARACTERS');
        Relay.Expect('Rec=4/A/B/3.5/12/2.5/X/OLD/A-VALUE-LONGER-THAN-THIRTY-CHARACTERS/7/13/4.5/BEFORE;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_LongValueOutsideRange_KeepsBothRows()
    // CLAIM: Validating LongValue after changing a filtered field on the loaded row transfers both field images with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.SetRange(GroupKey, 'A');
        Row.SetRange(BatchKey, 'B');
        Row.FindLast();
        Row.GroupKey := 'Z';
        Row.Validate(LongValue, 'A-VALUE-LONGER-THAN-THIRTY-CHARACTERS');
        Relay.Expect('Rec=4/Z/B/3.5/12/2.5/X/OLD/A-VALUE-LONGER-THAN-THIRTY-CHARACTERS/7/13/4.5/BEFORE;xRec=4/Z/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_IdOneInteger_KeepsBothRows()
    // CLAIM: Validating Id with one Integer range transfers both field images with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.SetRange(Id, 4);
        Row.Validate(Id, 23);
        Relay.Expect('Rec=23/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_IdTwoCodes_KeepsBothRows()
    // CLAIM: Validating Id with two Code ranges transfers both field images with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.SetRange(GroupKey, 'A');
        Row.SetRange(BatchKey, 'B');
        Row.Validate(Id, 23);
        Relay.Expect('Rec=23/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_IdOutsideRange_KeepsBothRows()
    // CLAIM: Validating Id after changing a filtered field on the loaded row transfers both field images with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.SetRange(GroupKey, 'A');
        Row.SetRange(BatchKey, 'B');
        Row.FindLast();
        Row.GroupKey := 'Z';
        Row.Validate(Id, 23);
        Relay.Expect('Rec=23/Z/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=4/Z/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_PriceKeyOneInteger_KeepsBothRows()
    // CLAIM: Validating PriceKey with one Integer range transfers both field images with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.SetRange(Id, 4);
        Row.Validate(PriceKey, 9.5);
        Relay.Expect('Rec=4/A/B/9.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_PriceKeyTwoCodes_KeepsBothRows()
    // CLAIM: Validating PriceKey with two Code ranges transfers both field images with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.SetRange(GroupKey, 'A');
        Row.SetRange(BatchKey, 'B');
        Row.Validate(PriceKey, 9.5);
        Relay.Expect('Rec=4/A/B/9.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_PriceKeyOutsideRange_KeepsBothRows()
    // CLAIM: Validating PriceKey after changing a filtered field on the loaded row transfers both field images with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.SetRange(GroupKey, 'A');
        Row.SetRange(BatchKey, 'B');
        Row.FindLast();
        Row.GroupKey := 'Z';
        Row.Validate(PriceKey, 9.5);
        Relay.Expect('Rec=4/Z/B/9.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=4/Z/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_GroupKeyUnfiltered_KeepsBothRows()
    // CLAIM: After GroupKeyUnfiltered, SetTable returns both validation images and fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.Validate(GroupKey, 'Z');
        Relay.Expect('Rec=4/Z/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_GroupKeyOwnRange_KeepsBothRows()
    // CLAIM: After GroupKeyOwnRange, SetTable returns both validation images and fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.SetRange(GroupKey, 'A');
        Row.Validate(GroupKey, 'Z');
        Relay.Expect('Rec=4/Z/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_GroupKeyTwoRanges_KeepsBothRows()
    // CLAIM: After GroupKeyTwoRanges, SetTable returns both validation images and fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.SetRange(GroupKey, 'A');
        Row.SetRange(BatchKey, 'B');
        Row.Validate(GroupKey, 'Z');
        Relay.Expect('Rec=4/Z/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_BatchKeyUnfiltered_KeepsBothRows()
    // CLAIM: After BatchKeyUnfiltered, SetTable returns both validation images and fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.Validate(BatchKey, 'Z');
        Relay.Expect('Rec=4/A/Z/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_BatchKeyOwnRange_KeepsBothRows()
    // CLAIM: After BatchKeyOwnRange, SetTable returns both validation images and fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.SetRange(BatchKey, 'B');
        Row.Validate(BatchKey, 'Z');
        Relay.Expect('Rec=4/A/Z/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_BatchKeyTwoRanges_KeepsBothRows()
    // CLAIM: After BatchKeyTwoRanges, SetTable returns both validation images and fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.SetRange(GroupKey, 'A');
        Row.SetRange(BatchKey, 'B');
        Row.Validate(BatchKey, 'Z');
        Relay.Expect('Rec=4/A/Z/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_UnitsImplicitValuePlain_KeepsBothRows()
    // CLAIM: After UnitsImplicitValuePlain, SetTable returns both validation images and fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.Units := 23;
        Row.Validate(Units);
        Relay.Expect('Rec=4/A/B/3.5/23/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=4/A/B/3.5/23/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_UnitsImplicitValueRange_KeepsBothRows()
    // CLAIM: After UnitsImplicitValueRange, SetTable returns both validation images and fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.SetRange(GroupKey, 'A');
        Row.Units := 23;
        Row.Validate(Units);
        Relay.Expect('Rec=4/A/B/3.5/23/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=4/A/B/3.5/23/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_LocalCodeImplicitValuePlain_KeepsBothRows()
    // CLAIM: After LocalCodeImplicitValuePlain, SetTable returns both validation images and fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.LocalCode := 'AFTER';
        Row.Validate(LocalCode);
        Relay.Expect('Rec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/AFTER;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/AFTER;');
    end;

    [Test]
    procedure RecordRef_SetTable_LocalCodeImplicitValueRange_KeepsBothRows()
    // CLAIM: After LocalCodeImplicitValueRange, SetTable returns both validation images and fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.SetRange(GroupKey, 'A');
        Row.LocalCode := 'AFTER';
        Row.Validate(LocalCode);
        Relay.Expect('Rec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/AFTER;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/AFTER;');
    end;

    [Test]
    procedure RecordRef_SetTable_Assignment_KeepsBothRows()
    // CLAIM: After Assignment, SetTable returns both validation images and fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Source: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Source);
        Row := Source;
        Row.SetRange(GroupKey, 'A');
        Row.Validate(Units, 23);
        Relay.Expect('Rec=4/A/B/3.5/23/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_Copy_KeepsBothRows()
    // CLAIM: After Copy, SetTable returns both validation images and fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Source: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Source);
        Row.Copy(Source);
        Row.SetRange(GroupKey, 'A');
        Row.Validate(Units, 23);
        Relay.Expect('Rec=4/A/B/3.5/23/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_ByValue_KeepsBothRows()
    // CLAIM: After ByValue, SetTable returns both validation images and fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.SetRange(GroupKey, 'A');
        ValidateParameter(Row);
        Relay.Expect('Rec=4/A/B/3.5/23/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    // Keep the four refusals on main last so they cannot flag unrelated controls.
    [Test]
    procedure RecordRef_SetTable_FindEqual_KeepsBothRows()
    // CLAIM: After FindEqual, SetTable returns both validation images and fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.Find('=');
        Row.SetRange(GroupKey, 'A');
        Row.Validate(Units, 23);
        Relay.Expect('Rec=4/A/B/3.5/23/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_NextTwo_KeepsBothRows()
    // CLAIM: After NextTwo, SetTable returns both validation images and fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.Id := 5;
        Row.Insert();
        Row.Id := 6;
        Row.Insert();
        Row.FindFirst();
        if Row.Next(2) <> 2 then Error('Expected two steps.');
        Row.SetRange(GroupKey, 'A');
        Row.Validate(Units, 23);
        Relay.Expect('Rec=6/A/B/3.5/23/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=6/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_Rename_KeepsBothRows()
    // CLAIM: After Rename, SetTable returns both validation images and fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.Rename(6, 'A', 'B', 3.5);
        Row.SetRange(GroupKey, 'A');
        Row.Validate(Units, 23);
        Relay.Expect('Rec=6/A/B/3.5/23/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=6/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_TransferFields_KeepsBothRows()
    // CLAIM: After TransferFields, SetTable returns both validation images and fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Source: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Source);
        Row.TransferFields(Source);
        Row.SetRange(GroupKey, 'A');
        Row.Validate(Units, 23);
        Relay.Expect('Rec=4/A/B/3.5/23/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_FindFirstNextOne_KeepsBothRows()
    // CLAIM: After FindFirst and Next(1), both transfers retain row 5 with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PrepareForwardRows(Row, 3);
        Row.FindFirst();
        if Row.Next(1) <> 1 then
            Error('Expected a displacement of 1.');
        Row.SetRange(GroupKey, 'A');
        Row.Validate(Units, 23);
        Relay.Expect('Rec=5/A/B/3.5/23/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=5/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_FindFirstNextThree_KeepsBothRows()
    // CLAIM: After FindFirst and Next(3), both transfers retain row 7 with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PrepareForwardRows(Row, 3);
        Row.FindFirst();
        if Row.Next(3) <> 3 then
            Error('Expected a displacement of 3.');
        Row.SetRange(GroupKey, 'A');
        Row.Validate(Units, 23);
        Relay.Expect('Rec=7/A/B/3.5/23/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=7/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_FindFirstNextLarge_KeepsBothRows()
    // CLAIM: After FindFirst and Next(64), both transfers retain row 68 with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PrepareForwardRows(Row, 65);
        Row.FindFirst();
        if Row.Next(64) <> 64 then
            Error('Expected a displacement of 64.');
        Row.SetRange(GroupKey, 'A');
        Row.Validate(Units, 23);
        Relay.Expect('Rec=68/A/B/3.5/23/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=68/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_FindFirstNextPastEnd_KeepsBothRows()
    // CLAIM: After FindFirst and Next(1000), both transfers retain row 7 with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PrepareForwardRows(Row, 3);
        Row.FindFirst();
        if Row.Next(1000) <> 3 then
            Error('Expected a displacement of 3.');
        Row.SetRange(GroupKey, 'A');
        Row.Validate(Units, 23);
        Relay.Expect('Rec=7/A/B/3.5/23/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=7/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_FindFirstNextBack_KeepsBothRows()
    // CLAIM: After FindFirst and Next(-1), both transfers retain row 4 with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PrepareForwardRows(Row, 3);
        Row.FindFirst();
        if Row.Next() <> 1 then
            Error('Expected to move off the first row.');
        if Row.Next(-1) <> -1 then
            Error('Expected a displacement of -1.');
        Row.SetRange(GroupKey, 'A');
        Row.Validate(Units, 23);
        Relay.Expect('Rec=4/A/B/3.5/23/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_FindSetNextOne_KeepsBothRows()
    // CLAIM: After FindSet and Next(1), both transfers retain row 5 with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PrepareForwardRows(Row, 3);
        Row.FindSet();
        if Row.Next(1) <> 1 then
            Error('Expected a displacement of 1.');
        Row.SetRange(GroupKey, 'A');
        Row.Validate(Units, 23);
        Relay.Expect('Rec=5/A/B/3.5/23/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=5/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_FindSetNextTwo_KeepsBothRows()
    // CLAIM: After FindSet and Next(2), both transfers retain row 6 with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PrepareForwardRows(Row, 3);
        Row.FindSet();
        if Row.Next(2) <> 2 then
            Error('Expected a displacement of 2.');
        Row.SetRange(GroupKey, 'A');
        Row.Validate(Units, 23);
        Relay.Expect('Rec=6/A/B/3.5/23/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=6/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_FindSetNextThree_KeepsBothRows()
    // CLAIM: After FindSet and Next(3), both transfers retain row 7 with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PrepareForwardRows(Row, 3);
        Row.FindSet();
        if Row.Next(3) <> 3 then
            Error('Expected a displacement of 3.');
        Row.SetRange(GroupKey, 'A');
        Row.Validate(Units, 23);
        Relay.Expect('Rec=7/A/B/3.5/23/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=7/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_FindSetNextLarge_KeepsBothRows()
    // CLAIM: After FindSet and Next(64), both transfers retain row 68 with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PrepareForwardRows(Row, 65);
        Row.FindSet();
        if Row.Next(64) <> 64 then
            Error('Expected a displacement of 64.');
        Row.SetRange(GroupKey, 'A');
        Row.Validate(Units, 23);
        Relay.Expect('Rec=68/A/B/3.5/23/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=68/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_FindSetNextPastEnd_KeepsBothRows()
    // CLAIM: After FindSet and Next(1000), both transfers retain row 7 with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PrepareForwardRows(Row, 3);
        Row.FindSet();
        if Row.Next(1000) <> 3 then
            Error('Expected a displacement of 3.');
        Row.SetRange(GroupKey, 'A');
        Row.Validate(Units, 23);
        Relay.Expect('Rec=7/A/B/3.5/23/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=7/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_FindSetNextBack_KeepsBothRows()
    // CLAIM: After FindSet and Next(-1), both transfers retain row 4 with fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PrepareForwardRows(Row, 3);
        Row.FindSet();
        if Row.Next() <> 1 then
            Error('Expected to move off the first row.');
        if Row.Next(-1) <> -1 then
            Error('Expected a displacement of -1.');
        Row.SetRange(GroupKey, 'A');
        Row.Validate(Units, 23);
        Relay.Expect('Rec=4/A/B/3.5/23/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_FindFirstCountedTwice_KeepsBothRows()
    // CLAIM: After FindFirstCountedTwice, the pair keeps key 6, Units 23 and 12 and fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PrepareForwardRows(Row, 3);
        Row.FindFirst();
        if Row.Next(1) <> 1 then
            Error('Expected to advance by one row.');
        if Row.Next(1) <> 1 then
            Error('Expected to advance by one row.');
        Row.SetRange(GroupKey, 'A');
        Row.Validate(Units, 23);
        Relay.Expect('Rec=6/A/B/3.5/23/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=6/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_FindFirstCountedThenPlain_KeepsBothRows()
    // CLAIM: After FindFirstCountedThenPlain, the pair keeps key 6, Units 23 and 12 and fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PrepareForwardRows(Row, 3);
        Row.FindFirst();
        if Row.Next(1) <> 1 then
            Error('Expected to advance by one row.');
        if Row.Next() <> 1 then
            Error('Expected to advance by one row.');
        Row.SetRange(GroupKey, 'A');
        Row.Validate(Units, 23);
        Relay.Expect('Rec=6/A/B/3.5/23/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=6/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_FindSetCountedTwice_KeepsBothRows()
    // CLAIM: After FindSetCountedTwice, the pair keeps key 6, Units 23 and 12 and fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PrepareForwardRows(Row, 3);
        Row.FindSet();
        if Row.Next(1) <> 1 then
            Error('Expected to advance by one row.');
        if Row.Next(1) <> 1 then
            Error('Expected to advance by one row.');
        Row.SetRange(GroupKey, 'A');
        Row.Validate(Units, 23);
        Relay.Expect('Rec=6/A/B/3.5/23/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=6/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_FindSetCountedThenPlain_KeepsBothRows()
    // CLAIM: After FindSetCountedThenPlain, the pair keeps key 6, Units 23 and 12 and fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PrepareForwardRows(Row, 3);
        Row.FindSet();
        if Row.Next(1) <> 1 then
            Error('Expected to advance by one row.');
        if Row.Next() <> 1 then
            Error('Expected to advance by one row.');
        Row.SetRange(GroupKey, 'A');
        Row.Validate(Units, 23);
        Relay.Expect('Rec=6/A/B/3.5/23/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=6/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_ThreeMoves_KeepsBothRows()
    // CLAIM: After ThreeMoves, the pair keeps key 7, Units 23 and 12 and fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PrepareForwardRows(Row, 3);
        Row.FindFirst();
        if Row.Next(1) <> 1 then
            Error('Expected to advance by one row.');
        if Row.Next() <> 1 then
            Error('Expected to advance by one row.');
        if Row.Next(1) <> 1 then
            Error('Expected to advance by one row.');
        Row.SetRange(GroupKey, 'A');
        Row.Validate(Units, 23);
        Relay.Expect('Rec=7/A/B/3.5/23/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=7/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_RenameTwice_KeepsBothRows()
    // CLAIM: After RenameTwice, the pair keeps key 7, Units 23 and 12 and fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.Rename(6, 'A', 'B', 3.5);
        Row.Rename(7, 'A', 'B', 3.5);
        Row.SetRange(GroupKey, 'A');
        Row.Validate(Units, 23);
        Relay.Expect('Rec=7/A/B/3.5/23/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=7/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_EqualThenRename_KeepsBothRows()
    // CLAIM: After EqualThenRename, the pair keeps key 6, Units 23 and 12 and fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.Find('=');
        Row.Rename(6, 'A', 'B', 3.5);
        Row.SetRange(GroupKey, 'A');
        Row.Validate(Units, 23);
        Relay.Expect('Rec=6/A/B/3.5/23/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=6/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_CountedThenRename_KeepsBothRows()
    // CLAIM: After CountedThenRename, the pair keeps key 8, Units 23 and 12 and fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PrepareForwardRows(Row, 3);
        Row.FindFirst();
        if Row.Next(1) <> 1 then
            Error('Expected to advance by one row.');
        Row.Rename(8, 'A', 'B', 3.5);
        Row.SetRange(GroupKey, 'A');
        Row.Validate(Units, 23);
        Relay.Expect('Rec=8/A/B/3.5/23/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=8/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_EqualThenTransfer_KeepsBothRows()
    // CLAIM: After EqualThenTransfer, the pair keeps key 4, Units 23 and 12 and fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Source: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Source);
        Source.Find('=');
        Row.TransferFields(Source);
        Row.SetRange(GroupKey, 'A');
        Row.Validate(Units, 23);
        Relay.Expect('Rec=4/A/B/3.5/23/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_CountedThenTransfer_KeepsBothRows()
    // CLAIM: After CountedThenTransfer, the pair keeps key 5, Units 23 and 12 and fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Source: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PrepareForwardRows(Source, 3);
        Source.FindFirst();
        if Source.Next(1) <> 1 then
            Error('Expected to advance by one row.');
        Row.TransferFields(Source);
        Row.SetRange(GroupKey, 'A');
        Row.Validate(Units, 23);
        Relay.Expect('Rec=5/A/B/3.5/23/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=5/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_RenameThenTransfer_KeepsBothRows()
    // CLAIM: After RenameThenTransfer, the pair keeps key 6, Units 23 and 12 and fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Source: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Source);
        Source.Rename(6, 'A', 'B', 3.5);
        Row.TransferFields(Source);
        Row.SetRange(GroupKey, 'A');
        Row.Validate(Units, 23);
        Relay.Expect('Rec=6/A/B/3.5/23/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=6/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_TransferThenTransfer_KeepsBothRows()
    // CLAIM: After TransferThenTransfer, the pair keeps key 4, Units 23 and 12 and fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Source: Record "REC SetTable Pair Row";
        Seed: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Seed);
        Source.TransferFields(Seed);
        Row.TransferFields(Source);
        Row.SetRange(GroupKey, 'A');
        Row.Validate(Units, 23);
        Relay.Expect('Rec=4/A/B/3.5/23/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_TransferTwiceThenRename_KeepsBothRows()
    // CLAIM: After TransferTwiceThenRename, the pair keeps key 8, Units 23 and 12 and fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Source: Record "REC SetTable Pair Row";
        Seed: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Seed);
        Source.TransferFields(Seed);
        Row.TransferFields(Source);
        Row.Rename(8, 'A', 'B', 3.5);
        Row.SetRange(GroupKey, 'A');
        Row.Validate(Units, 23);
        Relay.Expect('Rec=8/A/B/3.5/23/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=8/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_RenameAfterUnmeasuredRead()
    // CLAIM: After a GetBySystemId and Rename, SetTable returns both validation images and fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Row);
        Row.GetBySystemId(Row.SystemId);
        Row.Rename(6, 'A', 'B', 3.5);
        Row.SetRange(GroupKey, 'A');
        Row.Validate(Units, 23);
        Relay.Expect('Rec=6/A/B/3.5/23/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=6/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_TransferFieldsFromPage()
    // CLAIM: After TransferFields from a page, SetTable returns both validation images and fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Card: Page "Pair Source Card";
        Source: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Source);
        Card.TransferTo(Row);
        Row.SetRange(GroupKey, 'A');
        Row.Validate(Units, 23);
        Relay.Expect('Rec=4/A/B/3.5/23/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_EqualThenNext_KeepsBothRows()
    // CLAIM: After EqualThenNext, the pair keeps key 5, Units 23 and 12 and fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PrepareForwardRows(Row, 3);
        Row.Get(4, 'A', 'B', 3.5);
        Row.Find('=');
        if Row.Next(1) <> 1 then
            Error('Expected to advance by one row.');
        Row.SetRange(GroupKey, 'A');
        Row.Validate(Units, 23);
        Relay.Expect('Rec=5/A/B/3.5/23/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=5/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_TransferFieldsFromPageXRec()
    // CLAIM: After TransferFields from page xRec, SetTable returns both validation images and fresh views.
    var
        Row: Record "REC SetTable Pair Row";
        Card: Page "Pair Source Card";
        Source: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Source);
        Card.TransferPreviousTo(Row);
        Row.SetRange(GroupKey, 'A');
        Row.Validate(Units, 23);
        Relay.Expect('Rec=4/A/B/3.5/23/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_FilterBetweenCountedMoves()
    // CLAIM: Changing the filter during the second Next(1) keeps main's refusal.
    var
        Row: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PrepareForwardRows(Row, 3);
        Row.FindFirst();
        if Row.Next(1) <> 1 then
            Error('Expected to advance by one row.');
        Row.SetRange(Id, 7);
        if Row.Next(1) <> 1 then
            Error('Expected to advance by one row.');
        Row.SetRange(Id);
        if Row.Id <> 7 then
            Error('Expected the filtered row.');
        Row.SetRange(GroupKey, 'A');
        Row.Validate(Units, 23);
        Relay.Expect('Rec=7/A/B/3.5/23/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=7/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    [Test]
    procedure RecordRef_SetTable_TransferFieldsFromAssignedPageXRec()
    // CLAIM: Assigning page xRec to a local before TransferFields keeps main's refusal.
    var
        Row: Record "REC SetTable Pair Row";
        Card: Page "Pair Source Card";
        Source: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Initialize();
        PreparePair(Source);
        Card.TransferAssignedPreviousTo(Row);
        Row.SetRange(GroupKey, 'A');
        Row.Validate(Units, 23);
        Relay.Expect('Rec=4/A/B/3.5/23/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;xRec=4/A/B/3.5/12/2.5/X/OLD/PRIOR/7/13/4.5/BEFORE;');
    end;

    local procedure PrepareForwardRows(var Row: Record "REC SetTable Pair Row"; ExtraRows: Integer)
    var
        Offset: Integer;
    begin
        PreparePair(Row);
        for Offset := 1 to ExtraRows do begin
            Row.Id := 4 + Offset;
            Row.Insert();
        end;
    end;

    local procedure ValidateParameter(Row: Record "REC SetTable Pair Row")
    begin
        Row.SetRange(GroupKey, 'A');
        Row.Validate(Units, 23);
    end;

    local procedure PreparePair(var Row: Record "REC SetTable Pair Row")
    begin
        Row.Id := 4;
        Row.GroupKey := 'A';
        Row.BatchKey := 'B';
        Row.PriceKey := 3.5;
        Row.Units := 12;
        Row.Amount := 2.5;
        Row.ShortValue := 'X';
        Row.MediumValue := 'OLD';
        Row.LongValue := 'PRIOR';
        Row.SequenceNo := 7;
        Row.LocalUnits := 13;
        Row.LocalAmount := 4.5;
        Row.LocalCode := 'BEFORE';
        Row.Insert();
    end;

    local procedure Initialize()
    var
        Row: Record "REC SetTable Previous Row";
        Pair: Record "REC SetTable Pair Row";
        Relay: Codeunit "REC SetTable Relay";
    begin
        Relay.ResetObservations();
        Pair.DeleteAll();
        Row.DeleteAll();
        Row.Id := 1;
        Row.Marker := 12;
        Row.Insert();
    end;
}
