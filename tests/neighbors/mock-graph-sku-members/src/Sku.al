dotnet
{
    assembly("Microsoft.Dynamics.Nav.AzureADGraphClient")
    {
        type("Microsoft.Dynamics.Nav.AzureADGraphClient.MockGraphQuery"; NbMockGraphQuery) { }
        type("Microsoft.Dynamics.Nav.AzureADGraphClient.GraphQuery"; NbGraphQuery) { }
    }
    assembly("Microsoft.Dynamics.Nav.LicensingService.Model")
    {
        type("Microsoft.Dynamics.Nav.LicensingService.Model.UserInfo"; NbUserInfo) { }
        type("Microsoft.Dynamics.Nav.LicensingService.Model.SkuInfo"; NbSkuInfo) { }
        type("Microsoft.Dynamics.Nav.LicensingService.Model.LicenseUnitsInfo"; NbUnits) { }
        type("Microsoft.Dynamics.Nav.LicensingService.Model.ServicePlanInfo"; NbPlan) { }
    }
    assembly("mscorlib")
    {
        type("System.Collections.IEnumerator"; NbEnumerator) { }
        type("System.Text.StringBuilder"; NbStringBuilder) { }
        type("System.Collections.Generic.IEnumerable`1"; NbEnumerable) { }
        type("System.Collections.ArrayList"; NbArrayList) { }
    }
}

codeunit 50700 "Nb Mock Graph Sku"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Mock: DotNet NbMockGraphQuery;
        Graph: DotNet NbGraphQuery;
        GlobalId: Text[50];
        HeldSkus: array[1] of DotNet NbSkuInfo;

    [Test]
    procedure Pinned_NewSkuDefaults()
    var
        Sku: DotNet NbSkuInfo;
        Walk: DotNet NbEnumerator;
        IdValue: Variant;
        IdText: Text;
    begin
        Sku := Sku.SkuInfo();
        IdValue := Sku.SkuId;
        IdText := Sku.SkuId;
        CheckText('Yes', Format(IdValue.IsGuid()));
        CheckText('{00000000-0000-0000-0000-000000000000}', IdText);
        CheckText('<||>0', '<' + Format(Sku.SkuPartNumber) + '|' + Format(Sku.CapabilityStatus) + '|' + Format(Sku.ObjectId) + '>' + Format(Sku.ConsumedUnits));
        CheckText('Yes', Format(IsNull(Sku.PrepaidUnits())));
        CheckText('No', Format(IsNull(Sku.ServicePlans())));
        Walk := Sku.ServicePlans().GetEnumerator();
        CheckText('No', Format(Walk.MoveNext()));
    end;

    [Test]
    procedure Pinned_ReadOfNullPrepaidUnits()
    var
        Sku: DotNet NbSkuInfo;
        Units: Integer;
    begin
        Sku := Sku.SkuInfo();
        if TryReadEnabled(Sku, Units) then
            Error('read %1', Units);
        CheckText('DotNetVariableNotCreated', GetLastErrorCode());
    end;

    [Test]
    procedure Pinned_SkuIdFromGuidAndVariant()
    var
        Sku: DotNet NbSkuInfo;
        IdVariant: Variant;
        Expected: Guid;
        IdText: Text;
    begin
        Sku := Sku.SkuInfo();
        Evaluate(Expected, '{22222222-0000-0000-0000-00000000000a}');
        IdVariant := Expected;
        Sku.SkuId := IdVariant;
        IdText := Sku.SkuId;
        CheckText('{22222222-0000-0000-0000-00000000000A}', IdText);
        IdVariant := Sku.SkuId;
        CheckText('Yes', Format(IdVariant.IsGuid()));
        Evaluate(Expected, '{33333333-0000-0000-0000-00000000000b}');
        Sku.SkuId := Expected;
        CheckText('{33333333-0000-0000-0000-00000000000B}', Format(Sku.SkuId));
    end;

    [Test]
    procedure Pinned_Scalars()
    var
        Sku: DotNet NbSkuInfo;
        Value: Variant;
    begin
        Sku := Sku.SkuInfo();
        Sku.SkuPartNumber := 'SKU-PART';
        Sku.CapabilityStatus := 'Enabled';
        Sku.ObjectId := 'sku-object-1';
        Sku.ConsumedUnits := 7;
        CheckText('SKU-PART/Enabled/sku-object-1/7', Format(Sku.SkuPartNumber()) + '/' + Format(Sku.CapabilityStatus()) + '/' + Format(Sku.ObjectId()) + '/' + Format(Sku.ConsumedUnits()));
        Value := 'SKU-VARIANT';
        Sku.SkuPartNumber := Value;
        Value := 9;
        Sku.ConsumedUnits := Value;
        Sku.ObjectId := '';
        CheckText('SKU-VARIANT//9', Format(Sku.SkuPartNumber) + '/' + Format(Sku.ObjectId) + '/' + Format(Sku.ConsumedUnits));
    end;

    [Test]
    procedure Pinned_PrepaidUnitsSameInstance()
    var
        Sku: DotNet NbSkuInfo;
        Units: DotNet NbUnits;
        ReadUnits: DotNet NbUnits;
    begin
        Sku := Sku.SkuInfo();
        Units := Units.LicenseUnitsInfo();
        CheckText('0/0/0', Format(Units.Enabled) + '/' + Format(Units.Suspended) + '/' + Format(Units.Warning));
        Units.Enabled := 25;
        Units.Suspended := 3;
        Units.Warning := 2;
        Sku.PrepaidUnits := Units;
        CheckText('No', Format(IsNull(Sku.PrepaidUnits())));
        CheckText('25/3/2', Format(Sku.PrepaidUnits().Enabled()) + '/' + Format(Sku.PrepaidUnits().Suspended()) + '/' + Format(Sku.PrepaidUnits().Warning()));
        Units.Enabled := 30;
        CheckText('30', Format(Sku.PrepaidUnits.Enabled));
        ReadUnits := Sku.PrepaidUnits();
        ReadUnits.Warning := 11;
        CheckText('11/11', Format(Units.Warning) + '/' + Format(Sku.PrepaidUnits().Warning()));
    end;

    [Test]
    procedure Pinned_EnumeratorThroughGraphResets()
    var
        First: DotNet NbSkuInfo;
        Second: DotNet NbSkuInfo;
        Item: DotNet NbSkuInfo;
        Plan: DotNet NbPlan;
        Skus: DotNet NbEnumerable;
        Walk: DotNet NbEnumerator;
        Line: Text;
        Pass: Integer;
    begin
        NewMock();
        Skus := Graph.GetDirectorySubscribedSkus();
        Walk := Skus.GetEnumerator();
        CheckText('No', Format(Walk.MoveNext()));
        First := First.SkuInfo();
        First.SkuPartNumber := 'PART-1';
        First.SkuId := CreateGuid();
        Plan := Plan.ServicePlanInfo();
        Plan.ServicePlanName := 'Sku Plan';
        First.ServicePlans().Add(Plan);
        Mock.AddDirectorySubscribedSku(First);
        Second := Second.SkuInfo();
        Second.SkuPartNumber := 'PART-2';
        Mock.AddDirectorySubscribedSku(Second);
        Skus := Graph.GetDirectorySubscribedSkus();
        Walk := Skus.GetEnumerator();
        First.ConsumedUnits := 5;
        for Pass := 1 to 2 do begin
            while Walk.MoveNext() do begin
                Item := Walk.Current();
                Line += Format(Item.SkuPartNumber()) + ':' + Format(Item.ConsumedUnits) + ';';
            end;
            Walk.Reset();
        end;
        CheckText('PART-1:5;PART-2:0;PART-1:5;PART-2:0;', Line);
    end;

    [Test]
    procedure Pinned_DuplicateSkuIdRaises()
    var
        First: DotNet NbSkuInfo;
        SameId: DotNet NbSkuInfo;
        EmptyId: DotNet NbSkuInfo;
        SecondEmptyId: DotNet NbSkuInfo;
        Item: DotNet NbSkuInfo;
        Line: Text;
        SkuId: Guid;
    begin
        NewMock();
        Evaluate(SkuId, '{22222222-0000-0000-0000-00000000000a}');
        First := First.SkuInfo();
        First.SkuId := SkuId;
        First.SkuPartNumber := 'FIRST';
        Mock.AddDirectorySubscribedSku(First);
        asserterror Mock.AddDirectorySubscribedSku(First);
        CheckRaised();
        SameId := SameId.SkuInfo();
        SameId.SkuId := SkuId;
        asserterror Mock.AddDirectorySubscribedSku(SameId);
        CheckRaised();
        EmptyId := EmptyId.SkuInfo();
        EmptyId.SkuPartNumber := 'EMPTY-ID';
        Mock.AddDirectorySubscribedSku(EmptyId);
        SecondEmptyId := SecondEmptyId.SkuInfo();
        asserterror Mock.AddDirectorySubscribedSku(SecondEmptyId);
        CheckRaised();
        foreach Item in Mock.GetDirectorySubscribedSkus() do
            Line += Format(Item.SkuPartNumber()) + ';';
        CheckText('FIRST;EMPTY-ID;', Line);
    end;

    // A SkuId changed after the add: the current one of every held SKU counts, the one at the add does not.

    [Test]
    procedure Pinned_DuplicateOfAnIdChangedAfterAdd()
    var
        First: DotNet NbSkuInfo;
        Second: DotNet NbSkuInfo;
        OldId: DotNet NbSkuInfo;
    begin
        NewMock();
        First := First.SkuInfo();
        Mock.AddDirectorySubscribedSku(First);
        First.SkuId := CreateGuid();
        Second := Second.SkuInfo();
        Second.SkuId := First.SkuId;
        asserterror Mock.AddDirectorySubscribedSku(Second);
        CheckRaised();
        asserterror Mock.AddDirectorySubscribedSku(First);
        CheckRaised();
        OldId := OldId.SkuInfo();
        Mock.AddDirectorySubscribedSku(OldId);
        asserterror Mock.AddDirectorySubscribedSku(Second);
        CheckRaised();
        CheckText('2', Format(HeldSkus()));
    end;

    [Test]
    procedure Pinned_IdChangedThroughTheWalkedItem()
    var
        First: DotNet NbSkuInfo;
        Second: DotNet NbSkuInfo;
        Item: DotNet NbSkuInfo;
        SkuId: Guid;
    begin
        NewMock();
        First := First.SkuInfo();
        Mock.AddDirectorySubscribedSku(First);
        SkuId := CreateGuid();
        foreach Item in Mock.GetDirectorySubscribedSkus() do
            Item.SkuId := SkuId;
        Second := Second.SkuInfo();
        Second.SkuId := SkuId;
        asserterror Mock.AddDirectorySubscribedSku(Second);
        CheckRaised();
        CheckText('1', Format(HeldSkus()));
    end;

    [Test]
    procedure Pinned_IdChangedToAnotherHeldId()
    var
        First: DotNet NbSkuInfo;
        Second: DotNet NbSkuInfo;
        Third: DotNet NbSkuInfo;
        Fourth: DotNet NbSkuInfo;
    begin
        NewMock();
        First := First.SkuInfo();
        First.SkuId := CreateGuid();
        Mock.AddDirectorySubscribedSku(First);
        Second := Second.SkuInfo();
        Second.SkuId := CreateGuid();
        Mock.AddDirectorySubscribedSku(Second);
        Second.SkuId := First.SkuId;
        Third := Third.SkuInfo();
        Third.SkuId := CreateGuid();
        Mock.AddDirectorySubscribedSku(Third);
        Fourth := Fourth.SkuInfo();
        Fourth.SkuId := CreateGuid();
        Mock.AddDirectorySubscribedSku(Fourth);
        CheckText('4', Format(HeldSkus()));
    end;

    // Neighbors: shapes no pinned test measures.

    [Test]
    procedure Neighbor_SkuIdFromText()
    var
        Sku: DotNet NbSkuInfo;
    begin
        Sku := Sku.SkuInfo();
        Sku.SkuId := '{22222222-0000-0000-0000-00000000000a}';
    end;

    [Test]
    procedure Neighbor_PrepaidUnitsSetToNull()
    var
        Sku: DotNet NbSkuInfo;
        Units: DotNet NbUnits;
    begin
        Sku := Sku.SkuInfo();
        Sku.PrepaidUnits := Units;
    end;

    [Test]
    procedure Neighbor_NullUnitsInAVariable()
    var
        Sku: DotNet NbSkuInfo;
        Units: DotNet NbUnits;
    begin
        Sku := Sku.SkuInfo();
        Units := Sku.PrepaidUnits();
        if Units.Enabled() = 0 then;
    end;

    [Test]
    procedure Neighbor_NullUnitsInAParameter()
    var
        Sku: DotNet NbSkuInfo;
    begin
        Sku := Sku.SkuInfo();
        ReadEnabled(Sku.PrepaidUnits());
    end;

    [Test]
    procedure Pinned_NullUnitsChainTexts()
    var
        Sku: DotNet NbSkuInfo;
        Result: Integer;
    begin
        Sku := Sku.SkuInfo();
        if TryReadEnabled(Sku, Result) then
            Error('read');
        CheckNoInstance('Enabled', 'TryReadEnabled');
        if TryReadSuspended(Sku, Result) then
            Error('read');
        CheckNoInstance('Suspended', 'TryReadSuspended');
        if TryReadWarning(Sku, Result) then
            Error('read');
        CheckNoInstance('Warning', 'TryReadWarning');
        if TrySetEnabled(Sku) then
            Error('set');
        CheckNoInstance('Enabled', 'TrySetEnabled');
    end;

    // A Guid from a host collection does not take the text form of a SkuId read before it.
    [Test]
    procedure Neighbor_ArrayListGuidAfterSkuIdRead()
    var
        Sku: DotNet NbSkuInfo;
        List: DotNet NbArrayList;
        Item: Text;
        G: Guid;
    begin
        Sku := Sku.SkuInfo();
        List := List.ArrayList();
        G := CreateGuid();
        List.Add(G);
        if Format(Sku.SkuId) = '' then;
        foreach Item in List do
            Error('read %1', Item);
    end;

    [Test]
    procedure Neighbor_CurrentBeforeMoveNext()
    var
        Sku: DotNet NbSkuInfo;
        Plan: DotNet NbPlan;
        Walk: DotNet NbEnumerator;
    begin
        Sku := Sku.SkuInfo();
        Walk := Sku.ServicePlans().GetEnumerator();
        Plan := Walk.Current();
    end;

    [Test]
    procedure Neighbor_TwoServicePlansWalk()
    var
        Sku: DotNet NbSkuInfo;
        Plan: DotNet NbPlan;
        Walk: DotNet NbEnumerator;
    begin
        Sku := Sku.SkuInfo();
        Plan := Plan.ServicePlanInfo();
        Sku.ServicePlans().Add(Plan);
        Plan := Plan.ServicePlanInfo();
        Sku.ServicePlans().Add(Plan);
        Walk := Sku.ServicePlans().GetEnumerator();
        while Walk.MoveNext() do;
    end;

    [Test]
    procedure Neighbor_UserPlansEnumerator()
    var
        User: DotNet NbUserInfo;
        Walk: DotNet NbEnumerator;
    begin
        NewMock();
        User := User.UserInfo();
        Mock.AddUser(User);
        Walk := User.AssignedPlans().GetEnumerator();
        CheckText('No', Format(Walk.MoveNext()));
    end;

    [Test]
    procedure Neighbor_AddAfterEnumerator()
    var
        Sku: DotNet NbSkuInfo;
        Skus: DotNet NbEnumerable;
        Walk: DotNet NbEnumerator;
    begin
        NewMock();
        Skus := Mock.GetDirectorySubscribedSkus();
        Walk := Skus.GetEnumerator();
        Sku := Sku.SkuInfo();
        Mock.AddDirectorySubscribedSku(Sku);
        if Walk.MoveNext() then;
    end;

    // ROUTES: other places a read SkuId can go. BC's answers: corpus PR 3056, codeunits 61431 and 61433.
    [Test]
    procedure Pinned_SkuIdIntoSizedList()
    var
        Sku: DotNet NbSkuInfo;
        Texts: List of [Text[5]];
    begin
        Sku := Sku.SkuInfo();
        Texts.Add(Sku.SkuId);
        CheckText('{00000000-0000-0000-0000-000000000000}', Texts.Get(1));
    end;

    [Test]
    procedure Pinned_SkuIdAsSizedDictionaryKeyAndValue()
    var
        Sku: DotNet NbSkuInfo;
        ByKey: Dictionary of [Code[5], Integer];
        ByNumber: Dictionary of [Integer, Text[5]];
    begin
        Sku := Sku.SkuInfo();
        ByKey.Add(Sku.SkuId, 1);
        ByNumber.Add(1, Sku.SkuId);
        if not ByKey.ContainsKey(Sku.SkuId) then
            Error('key not found');
        CheckText('{00000000-0000-0000-0000-000000000000}', ByNumber.Get(1));
    end;

    [Test]
    procedure Pinned_NetStringAsCodeDictionaryKey()
    var
        Builder: DotNet NbStringBuilder;
        ByKey: Dictionary of [Code[50], Integer];
    begin
        Builder := Builder.StringBuilder('abc');
        ByKey.Add(Builder.ToString(), 1);
        CheckText('ABC', ByKey.Keys().Get(1));
    end;

    [Test]
    procedure Pinned_NetStringAsCodeDictionaryValue()
    var
        Builder: DotNet NbStringBuilder;
        ByNumber: Dictionary of [Integer, Code[50]];
    begin
        Builder := Builder.StringBuilder('abc');
        ByNumber.Add(1, Builder.ToString());
        CheckText('ABC', ByNumber.Get(1));
    end;

    [Test]
    procedure Pinned_SkuIdIntoStrLenAndCopyStr()
    var
        Sku: DotNet NbSkuInfo;
    begin
        Sku := Sku.SkuInfo();
        CheckText('38', Format(StrLen(Sku.SkuId)));
        CheckText('{0000', CopyStr(Sku.SkuId, 1, 5));
    end;

    [Test]
    procedure Pinned_SkuIdReturnedByExitAndName()
    var
        Sku: DotNet NbSkuInfo;
    begin
        Sku := Sku.SkuInfo();
        CheckText('{00000000-0000-0000-0000-000000000000}', ExitText(Sku));
    end;

    local procedure ExitText(Sku: DotNet NbSkuInfo): Text
    begin
        exit(Sku.SkuId);
    end;

    // Text without a length, also in an array element: held, all 38 characters.
    [Test]
    procedure Pinned_SkuIdIntoUnsizedLocal()
    var
        Sku: DotNet NbSkuInfo;
        Id: Text;
        Ids: array[2] of Text;
    begin
        Sku := Sku.SkuInfo();
        Id := Sku.SkuId;
        Ids[2] := Sku.SkuId;
        CheckText('{00000000-0000-0000-0000-000000000000}', Id);
        CheckText('{00000000-0000-0000-0000-000000000000}', Ids[2]);
    end;

    // A local variable, a local array element and a return value with a length are refused, as on main. BC holds all 38
    // characters there at any length and answers MaxStrLen 2048 (corpus PR 3056, codeunit 61434); not served.
    [Test]
    procedure Neighbor_SkuIdIntoSizedVariable()
    var
        Sku: DotNet NbSkuInfo;
        Id: Text[50];
    begin
        Sku := Sku.SkuInfo();
        Id := Sku.SkuId;
    end;

    [Test]
    procedure Neighbor_SkuIdIntoSizedCodeVariable()
    var
        Sku: DotNet NbSkuInfo;
        Id: Code[50];
    begin
        Sku := Sku.SkuInfo();
        Id := Sku.SkuId;
    end;

    [Test]
    procedure Neighbor_SkuIdIntoSizedArrayElement()
    var
        Sku: DotNet NbSkuInfo;
        Short: array[2] of Text[10];
    begin
        Sku := Sku.SkuInfo();
        Short[2] := Sku.SkuId;
    end;

    [Test]
    procedure Neighbor_SkuIdIntoElementWithCallIndex()
    var
        Sku: DotNet NbSkuInfo;
        Short: array[2] of Text[10];
    begin
        Sku := Sku.SkuInfo();
        Short[NextIndex()] := Sku.SkuId;
        CheckText('{00000000-0000-0000-0000-000000000000}', Short[1]);
    end;

    local procedure NextIndex(): Integer
    begin
        exit(1);
    end;

    // A store with a length inside the right side (a helper's argument, a field store in the helper) says nothing
    // about the outer destination: a sized local stays refused.
    [Test]
    procedure Neighbor_SkuIdAfterHelperArgumentStoreShort()
    var
        Other: DotNet NbSkuInfo;
        Short: Text[10];
    begin
        Other := Other.SkuInfo();
        HeldSkus[1] := HeldSkus[1].SkuInfo();
        Short := HeldSkus[FindSku(Other.SkuId)].SkuId;
        CheckText('{00000000-0000-0000-0000-000000000000}', Short);
    end;

    [Test]
    procedure Neighbor_SkuIdAfterHelperArgumentStoreLong()
    var
        Other: DotNet NbSkuInfo;
        Long: Text[50];
    begin
        Other := Other.SkuInfo();
        HeldSkus[1] := HeldSkus[1].SkuInfo();
        Long := HeldSkus[FindSku(Other.SkuId)].SkuId;
        CheckText('{00000000-0000-0000-0000-000000000000}', Long);
    end;

    [Test]
    procedure Neighbor_SkuIdAfterHelperFieldStoreShort()
    var
        Short: Text[10];
    begin
        HeldSkus[1] := HeldSkus[1].SkuInfo();
        Short := HeldSkus[FindSkuAfterFieldStore()].SkuId;
        CheckText('{00000000-0000-0000-0000-000000000000}', Short);
    end;

    [Test]
    procedure Neighbor_SkuIdAfterHelperFieldStoreLong()
    var
        Long: Text[50];
    begin
        HeldSkus[1] := HeldSkus[1].SkuInfo();
        Long := HeldSkus[FindSkuAfterFieldStore()].SkuId;
        CheckText('{00000000-0000-0000-0000-000000000000}', Long);
    end;

    // The helpers return no .NET value: no .NET step runs between their store and the `SkuId` read.
    local procedure FindSku(Part: Text[50]): Integer
    begin
        exit(1);
    end;

    local procedure FindSkuAfterFieldStore(): Integer
    var
        Holder: Record "Nb Sku Id Holder";
    begin
        Holder.Fits := HeldSkus[1].SkuId;
        exit(1);
    end;

    [Test]
    procedure Neighbor_SkuIdInParentheses()
    var
        Sku: DotNet NbSkuInfo;
        Id: Text[50];
    begin
        Sku := Sku.SkuInfo();
        Id := (Sku.SkuId);
        CheckText('2048', Format(MaxStrLen(Id), 0, 9));
    end;

    [Test]
    procedure Neighbor_SkuIdByQuotedName()
    var
        Sku: DotNet NbSkuInfo;
        Id: Text[50];
    begin
        Sku := Sku.SkuInfo();
        Id := Sku."SkuId";
        CheckText('2048', Format(MaxStrLen(Id), 0, 9));
    end;

    [Test]
    procedure Neighbor_SkuIdMaxStrLenThroughVarParameter()
    var
        Sku: DotNet NbSkuInfo;
        Id: Text[50];
    begin
        Sku := Sku.SkuInfo();
        Id := Sku.SkuId;
        CheckMaxLen(Id);
    end;

    local procedure CheckMaxLen(var Id: Text[50])
    begin
        CheckText('2048', Format(MaxStrLen(Id), 0, 9));
    end;

    [Test]
    procedure Neighbor_SkuIdByExitWithLength()
    var
        Sku: DotNet NbSkuInfo;
    begin
        Sku := Sku.SkuInfo();
        CheckText('{00000000-0000-0000-0000-000000000000}', ExitText10(Sku));
    end;

    local procedure ExitText10(Sku: DotNet NbSkuInfo): Text[10]
    begin
        exit(Sku.SkuId);
    end;

    [Test]
    procedure Neighbor_SkuIdByNamedReturnWithLength()
    var
        Sku: DotNet NbSkuInfo;
    begin
        Sku := Sku.SkuInfo();
        CheckText('{00000000-0000-0000-0000-000000000000}', NamedText50(Sku));
    end;

    local procedure NamedText50(Sku: DotNet NbSkuInfo) Result: Text[50]
    begin
        Result := Sku.SkuId;
    end;

    // A table field checks the length: 37 raises, 38 holds (corpus PR 3056, codeunit 61434).
    [Test]
    procedure Pinned_SkuIdAssignedToTableField()
    var
        Sku: DotNet NbSkuInfo;
        Holder: Record "Nb Sku Id Holder" temporary;
    begin
        Sku := Sku.SkuInfo();
        asserterror Holder.Short := Sku.SkuId;
        CheckTooLong();
        Holder.Fits := Sku.SkuId;
        CheckText('{00000000-0000-0000-0000-000000000000}', Holder.Fits);
    end;

    [Test]
    procedure Pinned_SkuIdValidatedIntoTableField()
    var
        Sku: DotNet NbSkuInfo;
        Holder: Record "Nb Sku Id Holder" temporary;
    begin
        Sku := Sku.SkuInfo();
        asserterror Holder.Validate(Short, Sku.SkuId);
        CheckTooLong();
        Holder.Validate(Fits, Sku.SkuId);
        CheckText('{00000000-0000-0000-0000-000000000000}', Holder.Fits);
    end;

    [Test]
    procedure Pinned_SkuIdIntoFieldRefValue()
    var
        Sku: DotNet NbSkuInfo;
        Holder: Record "Nb Sku Id Holder" temporary;
        Reference: RecordRef;
        ShortRef: FieldRef;
        FitsRef: FieldRef;
    begin
        Sku := Sku.SkuInfo();
        Reference.GetTable(Holder);
        ShortRef := Reference.Field(2);
        FitsRef := Reference.Field(3);
        asserterror ShortRef.Value := Sku.SkuId;
        CheckTooLong();
        FitsRef.Value := Sku.SkuId;
        CheckText('{00000000-0000-0000-0000-000000000000}', Format(FitsRef.Value));
    end;

    local procedure CheckTooLong()
    begin
        if StrPos(GetLastErrorText(), 'less than or equal to 37 characters') = 0 then
            Error(GetLastErrorText());
    end;

    [Test]
    procedure Neighbor_DotNetStringIntoShortArrayAndExit()
    var
        List: DotNet NbArrayList;
        Short: array[2] of Text[10];
    begin
        List := List.ArrayList();
        List.Add('elevenchars');
        asserterror Short[1] := List.Item(0);
        if StrPos(GetLastErrorText(), 'less than or equal to 10 characters') = 0 then
            Error(GetLastErrorText());
        asserterror ExitItem10(List);
        if StrPos(GetLastErrorText(), 'less than or equal to 10 characters') = 0 then
            Error(GetLastErrorText());
    end;

    local procedure ExitItem10(List: DotNet NbArrayList): Text[10]
    begin
        exit(List.Item(0));
    end;

    // Not measured: a global, a `var` parameter and a parameter assigned in the routine, each with a length.
    [Test]
    procedure Neighbor_SkuIdIntoGlobal()
    var
        Sku: DotNet NbSkuInfo;
    begin
        Sku := Sku.SkuInfo();
        GlobalId := Sku.SkuId;
    end;

    [Test]
    procedure Neighbor_SkuIdIntoVarParameter()
    var
        Sku: DotNet NbSkuInfo;
        Id: Text[50];
    begin
        Sku := Sku.SkuInfo();
        SetVarId(Sku, Id);
    end;

    local procedure SetVarId(Sku: DotNet NbSkuInfo; var Id: Text[50])
    begin
        Id := Sku.SkuId;
    end;

    [Test]
    procedure Neighbor_SkuIdIntoAssignedParameter()
    var
        Sku: DotNet NbSkuInfo;
    begin
        Sku := Sku.SkuInfo();
        AssignParameter(Sku, '');
    end;

    local procedure AssignParameter(Sku: DotNet NbSkuInfo; Id: Text[50])
    begin
        Id := Sku.SkuId;
    end;

    [Test]
    procedure Neighbor_SkuIdIntoParameterUnder38()
    var
        Sku: DotNet NbSkuInfo;
    begin
        Sku := Sku.SkuInfo();
        TakeText10(Sku.SkuId);
    end;

    local procedure TakeText10(Value: Text[10])
    begin
    end;

    [Test]
    procedure Pinned_SkuIdAsTextArgument()
    var
        Sku: DotNet NbSkuInfo;
    begin
        Sku := Sku.SkuInfo();
        CheckText('{00000000-0000-0000-0000-000000000000}', Sku.SkuId);
    end;

    [Test]
    procedure Pinned_SkuIdIntoText50Parameter()
    var
        Sku: DotNet NbSkuInfo;
    begin
        Sku := Sku.SkuInfo();
        TakeText50(Sku.SkuId);
    end;

    local procedure TakeText50(Value: Text[50])
    begin
    end;

    [Test]
    procedure Pinned_SameInstanceAgainAfterIdChange()
    var
        First: DotNet NbSkuInfo;
    begin
        NewMock();
        First := First.SkuInfo();
        Mock.AddDirectorySubscribedSku(First);
        First.SkuId := CreateGuid();
        asserterror Mock.AddDirectorySubscribedSku(First);
        CheckRaised();
        CheckText('1', Format(HeldSkus()));
    end;

    local procedure HeldSkus() Count: Integer
    var
        Item: DotNet NbSkuInfo;
    begin
        foreach Item in Mock.GetDirectorySubscribedSkus() do
            Count += 1;
    end;

    local procedure ReadEnabled(Units: DotNet NbUnits)
    begin
        if Units.Enabled() = 0 then;
    end;

    [TryFunction]
    local procedure TryReadSuspended(Sku: DotNet NbSkuInfo; var Result: Integer)
    begin
        Result := Sku.PrepaidUnits().Suspended();
    end;

    [TryFunction]
    local procedure TryReadWarning(Sku: DotNet NbSkuInfo; var Result: Integer)
    begin
        Result := Sku.PrepaidUnits().Warning();
    end;

    [TryFunction]
    local procedure TrySetEnabled(Sku: DotNet NbSkuInfo)
    begin
        Sku.PrepaidUnits().Enabled := 1;
    end;

    local procedure CheckNoInstance(Member: Text; ProcName: Text)
    begin
        CheckText('DotNetVariableNotCreated', GetLastErrorCode());
        CheckText('A DotNet variable has not been instantiated. Attempting to call ' + Member + ' in CodeUnit Nb Mock Graph Sku: ' + ProcName, GetLastErrorText());
    end;

    local procedure NewMock()
    begin
        Mock := Mock.MockGraphQuery();
        Graph := Graph.GraphQuery(Mock);
    end;

    [TryFunction]
    local procedure TryReadEnabled(Sku: DotNet NbSkuInfo; var Result: Integer)
    begin
        Result := Sku.PrepaidUnits().Enabled();
    end;

    local procedure CheckRaised()
    begin
        CheckText('DotNetInvoke:Argument', GetLastErrorCode());
        if not GetLastErrorText().EndsWith('SubscribedSku already exists.') then
            Error('text: %1', GetLastErrorText());
    end;

    local procedure CheckText(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('Expected %1, got %2', Expected, Actual);
    end;
}
