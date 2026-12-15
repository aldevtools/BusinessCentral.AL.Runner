table 55190 "Neutral Transfer Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Marker; Integer)
        {
            trigger OnValidate()
            begin
                VerifyPrevious(Rec, xRec);
            end;
        }
        field(3; "Group Code"; Code[10]) { }
        field(4; "Batch Code"; Code[10]) { }
        field(5; Amount; Decimal)
        {
            trigger OnValidate()
            begin
                VerifyCurrent(Rec, xRec);
            end;
        }
        field(6; Token; Code[20])
        {
            trigger OnValidate()
            begin
                VerifyCode(Rec, xRec);
            end;
        }
        field(7; Tag; Code[10])
        {
            trigger OnValidate()
            begin
                VerifyCode(Rec, xRec);
            end;
        }
    }

    keys
    {
        key(PK; Id, "Group Code", "Batch Code") { Clustered = true; }
    }

    procedure VerifyCode(Current: Record "Neutral Transfer Row"; Previous: Record "Neutral Transfer Row")
    var
        Ref: RecordRef;
        Relay: Codeunit "Neutral Reference Relay";
        Actual: Code[20];
        Id: Integer;
        Marker: Integer;
        Amount: Decimal;
        View: Text;
        Fresh: Record "Neutral Transfer Row";
    begin
        if Current.Tag <> Previous.Tag then begin
            if (Previous.Tag <> 'OLD') or (Current.Tag <> 'NEW') then
                Error('Expected distinct short codes.');
        end else
            if (Previous.Token <> 'OLD') or (Current.Token <> 'NEW') then
                Error('Expected distinct old and new values.');
        Ref.GetTable(Previous);
        Relay.ReadThroughEvent(Ref, Id, Marker, View, Amount, Actual);
        if (Id <> Previous.Id) or (Actual <> 'OLD') then
            Error('Expected the previous code and key.');
        if View <> Fresh.GetView(false) then
            Error('Expected a fresh view after Code validation.');
    end;

    local procedure VerifyPrevious(Current: Record "Neutral Transfer Row"; Previous: Record "Neutral Transfer Row")
    var
        Ref: RecordRef;
        Relay: Codeunit "Neutral Reference Relay";
        ObservedId: Integer;
        Observed: Integer;
        ObservedView: Text;
        ObservedAmount: Decimal;
        ObservedToken: Code[20];
        Fresh: Record "Neutral Transfer Row";
    begin
        if Current.Marker = Previous.Marker then
            Error('Expected validation to change the value.');
        if Previous.GetView(false) <> Fresh.GetView(false) then
            Error('A by-value previous row must have a fresh view.');
        Ref.GetTable(Previous);
        Relay.ReadThroughEvent(Ref, ObservedId, Observed, ObservedView, ObservedAmount, ObservedToken);
        if (ObservedId <> Previous.Id) or (Observed <> Previous.Marker) then
            Error('Expected the transferred record to preserve the previous field values.');
        if ObservedView <> Previous.GetView(false) then
            Error('Expected the transferred record to preserve its view. Actual %1, expected %2.', ObservedView, Previous.GetView(false));
    end;

    local procedure VerifyCurrent(Current: Record "Neutral Transfer Row"; Previous: Record "Neutral Transfer Row")
    var
        Ref: RecordRef;
        Relay: Codeunit "Neutral Reference Relay";
        ObservedId: Integer;
        ObservedMarker: Integer;
        ObservedView: Text;
        ObservedAmount: Decimal;
        ObservedToken: Code[20];
        Fresh: Record "Neutral Transfer Row";
    begin
        if Current.Amount = Previous.Amount then
            Error('Expected validation to change the value.');
        if Current.GetView(false) <> Fresh.GetView(false) then
            Error('A by-value current row must have a fresh view.');
        Ref.GetTable(Current);
        Relay.ReadThroughEvent(Ref, ObservedId, ObservedMarker, ObservedView, ObservedAmount, ObservedToken);
        if (ObservedId <> Current.Id) or (ObservedAmount <> Current.Amount) then
            Error('Expected SetTable to preserve the validated amount and current key.');
        if ObservedView <> Fresh.GetView(false) then
            Error('Expected SetTable to preserve the current copy''s fresh view.');
    end;
}

codeunit 55191 "Neutral Reference Relay"
{
    procedure ReadThroughEvent(Ref: RecordRef; var ObservedId: Integer; var Observed: Integer; var ObservedView: Text; var ObservedAmount: Decimal; var ObservedToken: Code[20])
    begin
        OnReadReference(Ref, ObservedId, Observed, ObservedView, ObservedAmount, ObservedToken);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnReadReference(var Ref: RecordRef; var ObservedId: Integer; var Observed: Integer; var ObservedView: Text; var ObservedAmount: Decimal; var ObservedToken: Code[20])
    begin
    end;
}

codeunit 55192 "Neutral Reference Reader"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Neutral Reference Relay", 'OnReadReference', '', false, false)]
    local procedure ReadReference(var Ref: RecordRef; var ObservedId: Integer; var Observed: Integer; var ObservedView: Text; var ObservedAmount: Decimal; var ObservedToken: Code[20])
    var
        CopyRow: Record "Neutral Transfer Row";
    begin
        Ref.SetTable(CopyRow);
        ObservedId := CopyRow.Id;
        Observed := CopyRow.Marker;
        ObservedAmount := CopyRow.Amount;
        if CopyRow.Tag <> '' then
            ObservedToken := CopyRow.Tag
        else
            ObservedToken := CopyRow.Token;
        ObservedView := CopyRow.GetView(false);
    end;
}

codeunit 55193 "Previous Row Controls"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure RecordRefOfPreviousRowThroughTableProcedureAndVarEvent()
    var
        Row: Record "Neutral Transfer Row";
    begin
        Initialize();
        Row.Get(1);
        Row.Validate(Marker, 21);
    end;

    [Test]
    procedure RecordRefOfPreviousRowDuringValidateOfNewUnfilteredRow()
    var
        Row: Record "Neutral Transfer Row";
    begin
        Initialize();
        Row.Id := 2;
        Row.Init();
        Row.Validate(Marker, 21);
    end;

    [Test]
    procedure RecordRefOfPreviousRowAfterUnfilteredFindLastAndInit()
    var
        Row: Record "Neutral Transfer Row";
    begin
        Initialize();
        Row.FindLast();
        Row.Id := 2;
        Row.Init();
        Row.Validate(Marker, 21);
    end;

    [Test]
    procedure RecordRefOfLocalRowThroughVarEvent()
    var
        Row: Record "Neutral Transfer Row";
        Ref: RecordRef;
        Relay: Codeunit "Neutral Reference Relay";
        ObservedId: Integer;
        Observed: Integer;
        ObservedView: Text;
        ObservedAmount: Decimal;
        ObservedToken: Code[20];
    begin
        Initialize();
        Row.Get(1);
        Ref.GetTable(Row);
        Relay.ReadThroughEvent(Ref, ObservedId, Observed, ObservedView, ObservedAmount, ObservedToken);
        if Observed <> 12 then
            Error('Expected the reference to preserve the stored marker.');
    end;

    local procedure Initialize()
    var
        Row: Record "Neutral Transfer Row";
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Marker := 12;
        Row.Insert();
    end;
}

codeunit 55194 "Previous Row SetTable Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure RecordRefOfPreviousRowDuringValidateOfLoadedFilteredRow()
    var
        Row: Record "Neutral Transfer Row";
    begin
        Initialize();
        Row.SetRange(Marker, 12);
        Row.FindLast();
        Row.Validate(Marker, 21);
    end;

    [Test]
    procedure RecordRefOfPreviousRowDuringValidateOfNewFilteredRow()
    var
        Row: Record "Neutral Transfer Row";
    begin
        Initialize();
        Row.SetRange(Id, 2);
        if Row.IsEmpty() then
            Row.Id := 2;
        Row.Init();
        Row.Validate(Marker, 21);
    end;

    [Test]
    procedure RecordRefOfPreviousRowAfterFindLastAndInit()
    var
        Row: Record "Neutral Transfer Row";
    begin
        Initialize();
        Row.SetRange(Marker, 12);
        Row.FindLast();
        Row.Id := 2;
        Row.Init();
        Row.Validate(Marker, 21);
    end;

    [Test]
    procedure RecordRefOfPreviousRowUnderTwoKeyRangesWithoutRead()
    var
        Row: Record "Neutral Transfer Row";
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
    end;

    [Test]
    procedure RecordRefOfPreviousRowUnderTwoKeyRangesAfterFindLastAndInit()
    var
        Row: Record "Neutral Transfer Row";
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
    end;

    [Test]
    procedure RecordRefOfCurrentRowUnderTwoKeyRangesWithoutRead()
    var
        Row: Record "Neutral Transfer Row";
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
    end;

    [Test]
    procedure RecordRefOfCurrentRowUnderTwoKeyRangesAfterFindLastAndInit()
    var
        Row: Record "Neutral Transfer Row";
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
    end;

    [Test]
    procedure RecordRef_SetTable_CodeValidateTwoRanges_KeepsXRecAndView()
    // CLAIM: The subscriber sees the previous Code value and default view without reading the view first.
    var
        Row: Record "Neutral Transfer Row";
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
    end;

    [Test]
    procedure RecordRef_SetTable_CodeValidateTwoRangesAfterFindLast_KeepsXRecAndView()
    // CLAIM: The subscriber sees the previous Code value and default view without reading the view first.
    var
        Row: Record "Neutral Transfer Row";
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
    end;

    [Test]
    procedure RecordRef_SetTable_TagValidateTwoRanges_KeepsXRecAndView()
    // CLAIM: The subscriber sees the previous Code[10] value and default view without reading the view first.
    var
        Row: Record "Neutral Transfer Row";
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
    end;

    [Test]
    procedure RecordRef_SetTable_TagValidateTwoRangesAfterFindLast_KeepsXRecAndView()
    // CLAIM: The subscriber sees the previous Code[10] value and default view without reading the view first.
    var
        Row: Record "Neutral Transfer Row";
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
    end;

    [Test]
    procedure RecordRef_SetTable_SuccessiveCodeValidations_KeepsXRecAndView()
    // CLAIM: Two successive validations each transfer their own previous code and a default view.
    var
        Row: Record "Neutral Transfer Row";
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
        Row.Tag := 'OLD';
        Row.Validate(Tag, 'NEW');
    end;

    [Test]
    procedure RecordRefOfCurrentRowUnderOneRange()
    var
        Row: Record "Neutral Transfer Row";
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
    end;

    [Test]
    procedure RecordRefOfPreviousRowDuringValidateInGroupTwo()
    var
        Row: Record "Neutral Transfer Row";
    begin
        Initialize();
        Row.FilterGroup(2);
        Row.SetRange(Marker, 12);
        Row.FindLast();
        Row.Validate(Marker, 21);
    end;

    [Test]
    procedure RecordRefOfPreviousRowDuringValidateWithOpenEndedFilter()
    var
        Row: Record "Neutral Transfer Row";
    begin
        Initialize();
        Row.SetFilter(Marker, '>=%1', 12);
        Row.FindLast();
        Row.Validate(Marker, 21);
    end;

    [Test]
    procedure RecordRef_SetTable_CodeValidateOneRange_KeepsXRecAndView()
    // CLAIM: The subscriber sees the previous Code value and default view without reading the view first.
    var
        Row: Record "Neutral Transfer Row";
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
    end;

    [Test]
    procedure RecordRef_SetTable_TagValidateOneRange_KeepsXRecAndView()
    // CLAIM: The subscriber sees the previous Code[10] value and default view without reading the view first.
    var
        Row: Record "Neutral Transfer Row";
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
    end;

    local procedure Initialize()
    var
        Row: Record "Neutral Transfer Row";
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Marker := 12;
        Row.Insert();
    end;
}
