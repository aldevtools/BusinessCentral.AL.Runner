// Neighbors of Page.Run(card, V), V a Variant that holds a RecordRef that is not open (al-runner issue 10647, al-vm
// unopened_refs.rs `page_run_of_unopened_ref`). The Measured_ tests have the shape of a cell of corpus codeunit
// "LT RUO Page Run Tests"; every other test changes one fact the gate reads and keeps main's answer. The tests stand in this
// order: shapes main answers, measured shapes, refused shapes, because a refused step can flag the tests that run after it.

namespace NB.PR;

table 70700 "NB PR Row"
{
    DataClassification = SystemMetadata;
    LookupPageId = "NB PR List";

    fields
    {
        field(1; "No."; Code[20]) { }
    }

    keys { key(PK; "No.") { Clustered = true; } }
}

table 70701 "NB PR Other"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
    }

    keys { key(PK; Id) { Clustered = true; } }
}

page 70700 "NB PR Card"
{
    PageType = Card;
    SourceTable = "NB PR Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
        }
    }
}

page 70701 "NB PR List"
{
    PageType = List;
    SourceTable = "NB PR Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows) { field("No."; Rec."No.") { ApplicationArea = All; } }
        }
    }
}

page 70702 "NB PR No Type"
{
    SourceTable = "NB PR Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
        }
    }
}

page 70703 "NB PR No Source"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
}

page 70704 "NB PR Temp Card"
{
    PageType = Card;
    SourceTable = "NB PR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
        }
    }
}

codeunit 70702 "NB PR Subscribers"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB PR Tests", 'OnPassVariant', '', false, false)]
    local procedure PassVariant(V: Variant)
    begin
        Page.Run(Page::"NB PR Card", V);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB PR Tests", 'OnPassRecordRef', '', false, false)]
    local procedure PassRecordRef(R: RecordRef)
    var
        V: Variant;
    begin
        V := R;
        Page.Run(Page::"NB PR Card", V);
    end;
}

codeunit 70701 "NB PR Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Seen: Text;
        Kept: Variant;
        KeptRef: RecordRef;

    [PageHandler]
    procedure CardHandler(var Card: TestPage "NB PR Card")
    begin
        Seen += 'card:' + Card."No.".Value() + ';';
    end;

    [MessageHandler]
    procedure MessageHandler(Text: Text[1024])
    begin
    end;

    [TryFunction]
    local procedure TryRun(PageId: Integer; var V: Variant)
    begin
        Page.Run(PageId, V);
    end;

    [TryFunction]
    local procedure TryRunModal(PageId: Integer; var V: Variant)
    begin
        Page.RunModal(PageId, V);
    end;

    [TryFunction]
    local procedure TryRunField(PageId: Integer; var V: Variant)
    begin
        Page.Run(PageId, V, 1);
    end;

    [TryFunction]
    local procedure TryRunName(var V: Variant)
    begin
        Page.Run('NB.PR.NB PR Card', V);
    end;

    [TryFunction]
    local procedure TryOpen(var R: RecordRef; TableId: Integer)
    begin
        R.Open(TableId);
    end;

    local procedure Seed()
    var
        Row: Record "NB PR Row";
    begin
        Row.DeleteAll();
        Row."No." := 'A';
        Row.Insert();
        Seen := '';
        ClearLastError();
    end;

    local procedure IsConversion()
    var
        Got: Text;
    begin
        Got := GetLastErrorText() + '|' + GetLastErrorCode();
        if Got <> 'Unable to convert from Microsoft.Dynamics.Nav.Runtime.NavRecordRef to Microsoft.Dynamics.Nav.Runtime.INavRecordHandle.|Conversion' then
            Error('got %1', Got);
        if Seen <> '' then
            Error('a page opened: %1', Seen);
    end;

    local procedure RunByValue(V: Variant)
    begin
        Page.Run(Page::"NB PR Card", V);
    end;

    local procedure RunByVar(var V: Variant)
    begin
        Page.Run(Page::"NB PR Card", V);
    end;

    local procedure NewRef(): RecordRef
    var
        R: RecordRef;
    begin
        exit(R);
    end;

    local procedure AssignAndRun(R: RecordRef)
    var
        V: Variant;
    begin
        V := R;
        Page.Run(Page::"NB PR Card", V);
    end;

    local procedure ElementAndRun(X: array[2] of RecordRef)
    var
        V: Variant;
    begin
        V := X[1];
        Page.Run(Page::"NB PR Card", V);
    end;

    local procedure HandOut(var Source: RecordRef; var Target: RecordRef)
    begin
        Target := Source;
    end;

    local procedure CloseAndRunByVar(var V: Variant)
    begin
        KeptRef.Close();
        Page.Run(Page::"NB PR Card", V);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnPassVariant(V: Variant)
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnPassRecordRef(R: RecordRef)
    begin
    end;

    local procedure RefOf(var R: RecordRef): RecordRef
    begin
        exit(R);
    end;

    local procedure VariantOf(var R: RecordRef): Variant
    begin
        exit(R);
    end;

    local procedure RunOn(PageId: Integer; var R: RecordRef)
    var
        V: Variant;
    begin
        V := R;
        if TryRun(PageId, V) then
            Error('Page.Run raised nothing');
        IsConversion();
    end;

    [Test]
    [HandlerFunctions('CardHandler')]
    procedure Main_OpenRef_OpensTheCard()
    var
        R: RecordRef;
        V: Variant;
    begin
        Seed();
        R.Open(Database::"NB PR Row");
        R.FindFirst();
        V := R;
        Page.Run(Page::"NB PR Card", V);
        if Seen <> 'card:A;' then
            Error('got %1', Seen);
    end;

    [Test]
    [HandlerFunctions('CardHandler')]
    procedure Main_ClosedAfterAssignment_OpensTheCard()
    var
        R: RecordRef;
        V: Variant;
    begin
        Seed();
        R.Open(Database::"NB PR Row");
        R.FindFirst();
        V := R;
        R.Close();
        Page.Run(Page::"NB PR Card", V);
        if Seen <> 'card:A;' then
            Error('got %1', Seen);
    end;

    [Test]
    procedure Main_VariantInteger_Conversion()
    var
        V: Variant;
    begin
        Seed();
        V := 5;
        asserterror Page.Run(Page::"NB PR Card", V);
        if GetLastErrorCode() <> 'Conversion' then
            Error('got %1', GetLastErrorCode());
    end;

    [Test]
    procedure Measured_NeverOpened()
    var
        R: RecordRef;
    begin
        Seed();
        RunOn(Page::"NB PR Card", R);
    end;

    [Test]
    procedure Measured_OpenZero()
    var
        R: RecordRef;
    begin
        Seed();
        R.Open(0);
        RunOn(Page::"NB PR Card", R);
    end;

    [Test]
    procedure Measured_Closed()
    var
        R: RecordRef;
    begin
        Seed();
        R.Open(Database::"NB PR Row");
        R.Close();
        RunOn(Page::"NB PR Card", R);
    end;

    [Test]
    procedure Measured_GetBlank()
    var
        R: RecordRef;
        Id: RecordId;
    begin
        Seed();
        if R.Get(Id) then
            Error('found');
        RunOn(Page::"NB PR Card", R);
    end;

    [Test]
    procedure Measured_GetMissing()
    var
        R: RecordRef;
        Row: Record "NB PR Row";
        Id: RecordId;
    begin
        Seed();
        Row."No." := 'GONE';
        Id := Row.RecordId();
        if R.Get(Id) then
            Error('found');
        RunOn(Page::"NB PR Card", R);
    end;

    [Test]
    procedure Chain_AssertError()
    var
        R: RecordRef;
        V: Variant;
    begin
        Seed();
        V := R;
        asserterror Page.Run(Page::"NB PR Card", V);
        IsConversion();
    end;

    [Test]
    procedure Chain_GlobalVariant()
    var
        R: RecordRef;
    begin
        Seed();
        Kept := R;
        asserterror Page.Run(Page::"NB PR Card", Kept);
        IsConversion();
    end;

    [Test]
    procedure Chain_VariantByValue()
    var
        R: RecordRef;
        V: Variant;
    begin
        Seed();
        V := R;
        asserterror RunByValue(V);
        IsConversion();
    end;

    [Test]
    procedure Chain_PassedToVariantByValue()
    var
        R: RecordRef;
    begin
        Seed();
        asserterror RunByValue(R);
        IsConversion();
    end;

    [Test]
    procedure Chain_PassedAfterAssignment()
    var
        R: RecordRef;
        V: Variant;
    begin
        Seed();
        V := R;
        asserterror RunByValue(R);
        IsConversion();
    end;

    [Test]
    procedure Chain_ReturnedRecordRef()
    var
        R: RecordRef;
        V: Variant;
    begin
        Seed();
        V := RefOf(R);
        asserterror Page.Run(Page::"NB PR Card", V);
        IsConversion();
    end;

    [Test]
    procedure Chain_ReturnedVariant()
    var
        R: RecordRef;
        V: Variant;
    begin
        Seed();
        V := VariantOf(R);
        asserterror Page.Run(Page::"NB PR Card", V);
        IsConversion();
    end;

    [Test]
    procedure Chain_ArrayOfRecordRef()
    var
        R: RecordRef;
        Refs: array[2] of RecordRef;
        V: Variant;
    begin
        Seed();
        Refs[1] := R;
        V := Refs[1];
        asserterror Page.Run(Page::"NB PR Card", V);
        IsConversion();
    end;

    [Test]
    procedure Chain_ArrayOfVariant()
    var
        R: RecordRef;
        Variants: array[2] of Variant;
        V: Variant;
    begin
        Seed();
        Variants[1] := R;
        V := Variants[1];
        asserterror Page.Run(Page::"NB PR Card", V);
        IsConversion();
    end;

    [Test]
    procedure Chain_VariantCopied()
    var
        R: RecordRef;
        V: Variant;
        V2: Variant;
    begin
        Seed();
        V := R;
        V2 := V;
        asserterror Page.Run(Page::"NB PR Card", V2);
        IsConversion();
    end;

    [Test]
    procedure Chain_Ternary()
    var
        R: RecordRef;
        V: Variant;
    begin
        Seed();
        V := Seen = '' ? R : R;
        asserterror Page.Run(Page::"NB PR Card", V);
        IsConversion();
    end;

    [Test]
    procedure Chain_RecordRefCopied()
    var
        R: RecordRef;
        R2: RecordRef;
        V: Variant;
    begin
        Seed();
        R2 := R;
        V := R2;
        asserterror Page.Run(Page::"NB PR Card", V);
        IsConversion();
    end;

    [Test]
    procedure Chain_PassedAsRecordRef()
    var
        R: RecordRef;
    begin
        Seed();
        asserterror AssignAndRun(R);
        IsConversion();
    end;

    [Test]
    procedure Chain_ListGet()
    var
        R: RecordRef;
        L: List of [RecordRef];
        R2: RecordRef;
        V: Variant;
    begin
        Seed();
        L.Add(R);
        L.Get(1, R2);
        V := R2;
        asserterror Page.Run(Page::"NB PR Card", V);
        IsConversion();
    end;

    [Test]
    procedure Chain_ListGetResult()
    var
        R: RecordRef;
        L: List of [RecordRef];
        V: Variant;
    begin
        Seed();
        L.Add(R);
        V := L.Get(1);
        asserterror Page.Run(Page::"NB PR Card", V);
        IsConversion();
    end;

    [Test]
    procedure Chain_ListForEach()
    var
        R: RecordRef;
        L: List of [RecordRef];
        R2: RecordRef;
        V: Variant;
    begin
        Seed();
        L.Add(R);
        foreach R2 in L do
            V := R2;
        asserterror Page.Run(Page::"NB PR Card", V);
        IsConversion();
    end;

    [Test]
    procedure Chain_DictionaryGet()
    var
        R: RecordRef;
        D: Dictionary of [Integer, RecordRef];
        R2: RecordRef;
        V: Variant;
    begin
        Seed();
        D.Add(1, R);
        D.Get(1, R2);
        V := R2;
        asserterror Page.Run(Page::"NB PR Card", V);
        IsConversion();
    end;

    [Test]
    procedure Chain_DictionaryGetResult()
    var
        R: RecordRef;
        D: Dictionary of [Integer, RecordRef];
        V: Variant;
    begin
        Seed();
        D.Add(1, R);
        V := D.Get(1);
        asserterror Page.Run(Page::"NB PR Card", V);
        IsConversion();
    end;

    [Test]
    procedure Chain_ArrayCopied()
    var
        R: RecordRef;
        Refs: array[2] of RecordRef;
        Copied: array[2] of RecordRef;
        V: Variant;
    begin
        Seed();
        Refs[1] := R;
        CopyArray(Copied, Refs, 1);
        V := Copied[1];
        asserterror Page.Run(Page::"NB PR Card", V);
        IsConversion();
    end;

    [Test]
    procedure Chain_ArrayByValue()
    var
        R: RecordRef;
        Refs: array[2] of RecordRef;
    begin
        Seed();
        Refs[1] := R;
        asserterror ElementAndRun(Refs);
        IsConversion();
    end;

    [Test]
    procedure Chain_ListGetRange()
    var
        R: RecordRef;
        L: List of [RecordRef];
        V: Variant;
    begin
        Seed();
        L.Add(R);
        V := L.GetRange(1, 1).Get(1);
        asserterror Page.Run(Page::"NB PR Card", V);
        IsConversion();
    end;

    [Test]
    procedure Chain_ListSetOldValue()
    var
        R: RecordRef;
        L: List of [RecordRef];
        New: RecordRef;
        Old: RecordRef;
        V: Variant;
    begin
        Seed();
        L.Add(R);
        L.Set(1, New, Old);
        V := Old;
        asserterror Page.Run(Page::"NB PR Card", V);
        IsConversion();
    end;

    [Test]
    procedure Chain_DictionaryValues()
    var
        R: RecordRef;
        D: Dictionary of [Integer, RecordRef];
        V: Variant;
    begin
        Seed();
        D.Add(1, R);
        V := D.Values().Get(1);
        asserterror Page.Run(Page::"NB PR Card", V);
        IsConversion();
    end;

    [Test]
    procedure Chain_DictionarySetOldValue()
    var
        R: RecordRef;
        D: Dictionary of [Integer, RecordRef];
        New: RecordRef;
        Old: RecordRef;
        V: Variant;
    begin
        Seed();
        D.Add(1, R);
        D.Set(1, New, Old);
        V := Old;
        asserterror Page.Run(Page::"NB PR Card", V);
        IsConversion();
    end;

    [Test]
    procedure Chain_TakenOutOfVariant()
    var
        R: RecordRef;
        V2: Variant;
        R2: RecordRef;
        V: Variant;
    begin
        Seed();
        V2 := R;
        R2 := V2;
        V := R2;
        asserterror Page.Run(Page::"NB PR Card", V);
        IsConversion();
    end;

    [Test]
    procedure Chain_VarParameterBack()
    var
        R: RecordRef;
        R2: RecordRef;
        V: Variant;
    begin
        Seed();
        HandOut(R, R2);
        V := R2;
        asserterror Page.Run(Page::"NB PR Card", V);
        IsConversion();
    end;

    [Test]
    procedure Chain_EventVariant()
    var
        R: RecordRef;
    begin
        Seed();
        asserterror OnPassVariant(R);
        IsConversion();
    end;

    [Test]
    procedure Chain_EventRecordRef()
    var
        R: RecordRef;
    begin
        Seed();
        asserterror OnPassRecordRef(R);
        IsConversion();
    end;

    [Test]
    procedure Chain_GetMissingOnOtherTable()
    var
        R: RecordRef;
        Other: Record "NB PR Other";
        Id: RecordId;
    begin
        Seed();
        Other.Id := 1;
        Id := Other.RecordId();
        if R.Get(Id) then
            Error('found');
        RunOn(Page::"NB PR Card", R);
    end;

    [Test]
    procedure Chain_ClosedOnOtherTable()
    var
        R: RecordRef;
    begin
        Seed();
        R.Open(Database::"NB PR Other");
        R.Close();
        RunOn(Page::"NB PR Card", R);
    end;

    [Test]
    procedure State_Cleared()
    var
        R: RecordRef;
    begin
        Seed();
        R.Open(Database::"NB PR Row");
        Clear(R);
        RunOn(Page::"NB PR Card", R);
    end;

    [Test]
    procedure State_ClosedTemporary()
    var
        R: RecordRef;
    begin
        Seed();
        R.Open(Database::"NB PR Row", true);
        R.Close();
        RunOn(Page::"NB PR Card", R);
    end;

    [Test]
    procedure State_CloseOfNeverOpened()
    var
        R: RecordRef;
    begin
        Seed();
        R.Close();
        RunOn(Page::"NB PR Card", R);
    end;

    [Test]
    procedure State_CloseThenOpenZero()
    var
        R: RecordRef;
    begin
        Seed();
        R.Close();
        R.Open(0);
        RunOn(Page::"NB PR Card", R);
    end;

    [Test]
    procedure State_OpenZeroTemporary()
    var
        R: RecordRef;
    begin
        Seed();
        R.Open(0, true);
        RunOn(Page::"NB PR Card", R);
    end;

    [Test]
    procedure State_OpenOfMissingTable()
    var
        R: RecordRef;
    begin
        Seed();
        if TryOpen(R, 99999999) then
            Error('opened');
        RunOn(Page::"NB PR Card", R);
    end;

    [Test]
    procedure State_ClosedThenGetMissing()
    var
        R: RecordRef;
        Row: Record "NB PR Row";
        Id: RecordId;
    begin
        Seed();
        Row."No." := 'GONE';
        Id := Row.RecordId();
        R.Open(Database::"NB PR Row");
        R.Close();
        if R.Get(Id) then
            Error('found');
        RunOn(Page::"NB PR Card", R);
    end;

    [Test]
    procedure Call_RunModal()
    var
        R: RecordRef;
        V: Variant;
    begin
        Seed();
        V := R;
        if TryRunModal(Page::"NB PR Card", V) then
            Error('raised nothing');
        IsConversion();
    end;

    [Test]
    procedure Call_FieldNumber()
    var
        R: RecordRef;
        V: Variant;
    begin
        Seed();
        V := R;
        if TryRunField(Page::"NB PR Card", V) then
            Error('raised nothing');
        IsConversion();
    end;

    [Test]
    procedure Call_PageByName()
    var
        R: RecordRef;
        V: Variant;
    begin
        Seed();
        V := R;
        if TryRunName(V) then
            Error('raised nothing');
        IsConversion();
    end;

    [Test]
    procedure Call_UnassignedVariant()
    var
        V: Variant;
    begin
        Seed();
        if TryRun(Page::"NB PR Card", V) then
            Error('raised nothing');
        IsConversion();
    end;

    [Test]
    procedure Page_PageZero()
    var
        R: RecordRef;
    begin
        Seed();
        RunOn(0, R);
    end;

    [Test]
    procedure Page_List()
    var
        R: RecordRef;
    begin
        Seed();
        RunOn(Page::"NB PR List", R);
    end;

    [Test]
    procedure Page_NoPageType()
    var
        R: RecordRef;
    begin
        Seed();
        RunOn(Page::"NB PR No Type", R);
    end;

    [Test]
    procedure Page_NoSourceTable()
    var
        R: RecordRef;
    begin
        Seed();
        RunOn(Page::"NB PR No Source", R);
    end;

    [Test]
    procedure Page_SourceTableTemporary()
    var
        R: RecordRef;
    begin
        Seed();
        RunOn(Page::"NB PR Temp Card", R);
    end;

    [Test]
    procedure Page_MissingPage()
    var
        R: RecordRef;
    begin
        Seed();
        RunOn(70739, R);
    end;

    [Test]
    procedure Record_VariantHoldsRecordId()
    var
        H: RecordId;
        V: Variant;
    begin
        Seed();
        V := H;
        asserterror Page.Run(Page::"NB PR Card", V);
        IsConversion();
    end;

    [Test]
    procedure Record_VariantHoldsKeyRef()
    var
        H: KeyRef;
        V: Variant;
    begin
        Seed();
        V := H;
        asserterror Page.Run(Page::"NB PR Card", V);
        IsConversion();
    end;

    [Test]
    procedure Record_VariantHoldsFieldRef()
    var
        H: FieldRef;
        V: Variant;
    begin
        Seed();
        V := H;
        asserterror Page.Run(Page::"NB PR Card", V);
        IsConversion();
    end;

    [Test]
    procedure Record_VariantHoldsJsonObject()
    var
        H: JsonObject;
        V: Variant;
    begin
        Seed();
        V := H;
        asserterror Page.Run(Page::"NB PR Card", V);
        IsConversion();
    end;

    // BC does not compile RunByVar of a RecordRef (AL0133), here and in the three tests below; the runner's checker lets it through and Page.Run refuses.
    [Test]
    procedure Record_PassedToVariantByVar()
    var
        R: RecordRef;
    begin
        Seed();
        asserterror RunByVar(R);
        IsConversion();
    end;

    [Test]
    procedure Record_PassedToVariantByVar_AfterAssignment()
    var
        R: RecordRef;
        V: Variant;
    begin
        Seed();
        V := R;
        asserterror RunByVar(R);
        IsConversion();
    end;

    [Test]
    procedure Record_PassedToVariantByVar_ArrayElement()
    var
        Refs: array[2] of RecordRef;
    begin
        Seed();
        asserterror RunByVar(Refs[1]);
        IsConversion();
    end;

    [Test]
    procedure Record_PassedToVariantByVar_ClosedInTheCallee()
    begin
        Seed();
        KeptRef.Open(Database::"NB PR Row");
        asserterror CloseAndRunByVar(KeptRef);
        IsConversion();
    end;

    [Test]
    procedure Record_ArrayElementDirect()
    var
        R: array[2] of RecordRef;
    begin
        Seed();
        asserterror Page.Run(Page::"NB PR Card", R[1]);
        IsConversion();
    end;

    [Test]
    procedure Record_CallResultDirect()
    begin
        Seed();
        asserterror Page.Run(Page::"NB PR Card", NewRef());
        IsConversion();
    end;

    [Test]
    procedure Record_VariantArrayElement()
    var
        R: RecordRef;
        V: array[2] of Variant;
    begin
        Seed();
        V[1] := R;
        asserterror Page.Run(Page::"NB PR Card", V[1]);
        IsConversion();
    end;

    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure Test_TransactionModelNone()
    var
        R: RecordRef;
        V: Variant;
    begin
        V := R;
        asserterror Page.Run(Page::"NB PR Card", V);
        IsConversion();
    end;

    [Test]
    [HandlerFunctions('CardHandler')]
    procedure Test_PageHandlerBound()
    var
        R: RecordRef;
    begin
        Seed();
        RunOn(Page::"NB PR Card", R);
    end;

    [Test]
    [HandlerFunctions('MessageHandler')]
    procedure Test_MessageHandlerBound()
    var
        R: RecordRef;
    begin
        Seed();
        RunOn(Page::"NB PR Card", R);
    end;

    [Test]
    procedure Test_TrapPending()
    var
        R: RecordRef;
        Card: TestPage "NB PR Card";
    begin
        Seed();
        Card.Trap();
        RunOn(Page::"NB PR Card", R);
    end;
}
