codeunit 95510 "Neighbor TFF Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Assert: Codeunit "Library Assert";
        Mock: Codeunit "Permissions Mock";

    [Test]
    procedure TempLookup()
    var
        Temp: Record "LT TFF Parent" temporary;
        Stored: Record "LT TFF Parent";
        RecRef: RecordRef;
        FldRef: FieldRef;
        Card: TestPage "LT TFF Temp Card";
        Buffer: TestPage "LT TFF Buffer Card";
        TempType: Record "LT TFF Temp Type";
    begin
        Seed(false);
        Temp.Id := 1;
        Temp.Insert();
        Start('LT TFF Parent R');
        Temp.CalcFields(LookupAmount);
        Assert.AreEqual('5', Format(Temp.LookupAmount), 'TempLookup');
        Mock.Stop();
    end;

    [Test]
    procedure TempExist()
    var
        Temp: Record "LT TFF Parent" temporary;
        Stored: Record "LT TFF Parent";
        RecRef: RecordRef;
        FldRef: FieldRef;
        Card: TestPage "LT TFF Temp Card";
        Buffer: TestPage "LT TFF Buffer Card";
        TempType: Record "LT TFF Temp Type";
    begin
        Seed(false);
        Temp.Id := 1;
        Temp.Insert();
        Start('LT TFF Parent R');
        Temp.CalcFields(HasChild);
        Assert.AreEqual('Yes', Format(Temp.HasChild), 'TempExist');
        Mock.Stop();
    end;

    [Test]
    procedure TempSum()
    var
        Temp: Record "LT TFF Parent" temporary;
        Stored: Record "LT TFF Parent";
        RecRef: RecordRef;
        FldRef: FieldRef;
        Card: TestPage "LT TFF Temp Card";
        Buffer: TestPage "LT TFF Buffer Card";
        TempType: Record "LT TFF Temp Type";
    begin
        Seed(false);
        Temp.Id := 1;
        Temp.Insert();
        Start('LT TFF Parent R');
        Temp.CalcFields(SumAmount);
        Assert.AreEqual('12', Format(Temp.SumAmount), 'TempSum');
        Mock.Stop();
    end;

    [Test]
    procedure TempCount()
    var
        Temp: Record "LT TFF Parent" temporary;
        Stored: Record "LT TFF Parent";
        RecRef: RecordRef;
        FldRef: FieldRef;
        Card: TestPage "LT TFF Temp Card";
        Buffer: TestPage "LT TFF Buffer Card";
        TempType: Record "LT TFF Temp Type";
    begin
        Seed(false);
        Temp.Id := 1;
        Temp.Insert();
        Start('LT TFF Parent R');
        Temp.CalcFields(CountChild);
        Assert.AreEqual('2', Format(Temp.CountChild), 'TempCount');
        Mock.Stop();
    end;

    [Test]
    procedure TempMin()
    var
        Temp: Record "LT TFF Parent" temporary;
        Stored: Record "LT TFF Parent";
        RecRef: RecordRef;
        FldRef: FieldRef;
        Card: TestPage "LT TFF Temp Card";
        Buffer: TestPage "LT TFF Buffer Card";
        TempType: Record "LT TFF Temp Type";
    begin
        Seed(false);
        Temp.Id := 1;
        Temp.Insert();
        Start('LT TFF Parent R');
        Temp.CalcFields(MinAmount);
        Assert.AreEqual('5', Format(Temp.MinAmount), 'TempMin');
        Mock.Stop();
    end;

    [Test]
    procedure TempMax()
    var
        Temp: Record "LT TFF Parent" temporary;
        Stored: Record "LT TFF Parent";
        RecRef: RecordRef;
        FldRef: FieldRef;
        Card: TestPage "LT TFF Temp Card";
        Buffer: TestPage "LT TFF Buffer Card";
        TempType: Record "LT TFF Temp Type";
    begin
        Seed(false);
        Temp.Id := 1;
        Temp.Insert();
        Start('LT TFF Parent R');
        Temp.CalcFields(MaxAmount);
        Assert.AreEqual('7', Format(Temp.MaxAmount), 'TempMax');
        Mock.Stop();
    end;

    [Test]
    procedure TempExtCount()
    var
        Temp: Record "LT TFF Parent" temporary;
        Stored: Record "LT TFF Parent";
        RecRef: RecordRef;
        FldRef: FieldRef;
        Card: TestPage "LT TFF Temp Card";
        Buffer: TestPage "LT TFF Buffer Card";
        TempType: Record "LT TFF Temp Type";
    begin
        Seed(false);
        Temp.Id := 1;
        Temp.Insert();
        Start('LT TFF Parent R');
        Temp.CalcFields(ExtCount);
        Assert.AreEqual('2', Format(Temp.ExtCount), 'TempExtCount');
        Mock.Stop();
    end;

    [Test]
    procedure TempTwoFields()
    var
        Temp: Record "LT TFF Parent" temporary;
        Stored: Record "LT TFF Parent";
        RecRef: RecordRef;
        FldRef: FieldRef;
        Card: TestPage "LT TFF Temp Card";
        Buffer: TestPage "LT TFF Buffer Card";
        TempType: Record "LT TFF Temp Type";
    begin
        Seed(false);
        Temp.Id := 1;
        Temp.Insert();
        Start('LT TFF Parent R');
        Temp.CalcFields(SumAmount, CountChild);
        Assert.AreEqual('12 2', Format(Temp.SumAmount) + ' ' + Format(Temp.CountChild), 'TempTwoFields');
        Mock.Stop();
    end;

    [Test]
    procedure TempOtherSet()
    var
        Temp: Record "LT TFF Parent" temporary;
        Stored: Record "LT TFF Parent";
        RecRef: RecordRef;
        FldRef: FieldRef;
        Card: TestPage "LT TFF Temp Card";
        Buffer: TestPage "LT TFF Buffer Card";
        TempType: Record "LT TFF Temp Type";
    begin
        Seed(false);
        Temp.Id := 1;
        Temp.Insert();
        Start('LT TFF Other');
        Temp.CalcFields(SumAmount);
        Assert.AreEqual('12', Format(Temp.SumAmount), 'TempOtherSet');
        Mock.Stop();
    end;

    [Test]
    procedure TempExcludedSet()
    var
        Temp: Record "LT TFF Parent" temporary;
        Stored: Record "LT TFF Parent";
        RecRef: RecordRef;
        FldRef: FieldRef;
        Card: TestPage "LT TFF Temp Card";
        Buffer: TestPage "LT TFF Buffer Card";
        TempType: Record "LT TFF Temp Type";
    begin
        Seed(false);
        Temp.Id := 1;
        Temp.Insert();
        Start('LT TFF Excluded');
        Temp.CalcFields(SumAmount);
        Assert.AreEqual('12', Format(Temp.SumAmount), 'TempExcludedSet');
        Mock.Stop();
    end;

    [Test]
    procedure TempTableProcedure()
    var
        Temp: Record "LT TFF Parent" temporary;
        Stored: Record "LT TFF Parent";
        RecRef: RecordRef;
        FldRef: FieldRef;
        Card: TestPage "LT TFF Temp Card";
        Buffer: TestPage "LT TFF Buffer Card";
        TempType: Record "LT TFF Temp Type";
    begin
        Seed(false);
        Temp.Id := 1;
        Temp.Insert();
        Start('LT TFF Parent R');
        Assert.AreEqual('12', Format(Temp.CalcSumHere()), 'TempTableProcedure');
        Mock.Stop();
    end;

    [Test]
    procedure TempFieldRef()
    var
        Temp: Record "LT TFF Parent" temporary;
        Stored: Record "LT TFF Parent";
        RecRef: RecordRef;
        FldRef: FieldRef;
        Card: TestPage "LT TFF Temp Card";
        Buffer: TestPage "LT TFF Buffer Card";
        TempType: Record "LT TFF Temp Type";
    begin
        Seed(false);
        Temp.Id := 1;
        Temp.Insert();
        Start('LT TFF Parent R');
        RecRef.GetTable(Temp); FldRef := RecRef.Field(4); FldRef.CalcField();
        Assert.AreEqual('12', Format(FldRef.Value), 'TempFieldRef');
        Mock.Stop();
    end;

    [Test]
    procedure TempFilterCount()
    var
        Temp: Record "LT TFF Parent" temporary;
        Stored: Record "LT TFF Parent";
        RecRef: RecordRef;
        FldRef: FieldRef;
        Card: TestPage "LT TFF Temp Card";
        Buffer: TestPage "LT TFF Buffer Card";
        TempType: Record "LT TFF Temp Type";
    begin
        Seed(false);
        Temp.Id := 1;
        Temp.Insert();
        Start('LT TFF Parent R');
        Temp.SetFilter(SumAmount, '>11');
        Assert.AreEqual('1', Format(Temp.Count()), 'TempFilterCount');
        Mock.Stop();
    end;

    [Test]
    procedure TempFilterFindFirst()
    var
        Temp: Record "LT TFF Parent" temporary;
        Stored: Record "LT TFF Parent";
        RecRef: RecordRef;
        FldRef: FieldRef;
        Card: TestPage "LT TFF Temp Card";
        Buffer: TestPage "LT TFF Buffer Card";
        TempType: Record "LT TFF Temp Type";
    begin
        Seed(false);
        Temp.Id := 1;
        Temp.Insert();
        Start('LT TFF Parent R');
        Temp.SetRange(SumAmount, 12);
        Assert.AreEqual('Yes', Format(Temp.FindFirst()), 'TempFilterFindFirst');
        Mock.Stop();
    end;

    [Test]
    procedure TempChain()
    var
        Temp: Record "LT TFF Parent" temporary;
        Stored: Record "LT TFF Parent";
        RecRef: RecordRef;
        FldRef: FieldRef;
        Card: TestPage "LT TFF Temp Card";
        Buffer: TestPage "LT TFF Buffer Card";
        TempType: Record "LT TFF Temp Type";
    begin
        Seed(false);
        Temp.Id := 1;
        Temp.Insert();
        Start('LT TFF Parent R');
        Temp.CalcFields(SumWithGrand);
        Assert.AreEqual('5', Format(Temp.SumWithGrand), 'TempChain');
        Mock.Stop();
    end;

    [Test]
    procedure TempChainChildRead()
    var
        Temp: Record "LT TFF Parent" temporary;
        Stored: Record "LT TFF Parent";
        RecRef: RecordRef;
        FldRef: FieldRef;
        Card: TestPage "LT TFF Temp Card";
        Buffer: TestPage "LT TFF Buffer Card";
        TempType: Record "LT TFF Temp Type";
    begin
        Seed(false);
        Temp.Id := 1;
        Temp.Insert();
        Start('LT TFF Child R');
        Temp.CalcFields(SumWithGrand);
        Assert.AreEqual('5', Format(Temp.SumWithGrand), 'TempChainChildRead');
        Mock.Stop();
    end;

    [Test]
    procedure TempChainGrandRead()
    var
        Temp: Record "LT TFF Parent" temporary;
        Stored: Record "LT TFF Parent";
        RecRef: RecordRef;
        FldRef: FieldRef;
        Card: TestPage "LT TFF Temp Card";
        Buffer: TestPage "LT TFF Buffer Card";
        TempType: Record "LT TFF Temp Type";
    begin
        Seed(false);
        Temp.Id := 1;
        Temp.Insert();
        Start('LT TFF Grand R');
        Temp.CalcFields(SumWithGrand);
        Assert.AreEqual('5', Format(Temp.SumWithGrand), 'TempChainGrandRead');
        Mock.Stop();
    end;

    [Test]
    procedure TempUserCount()
    var
        Temp: Record "LT TFF Parent" temporary;
        Stored: Record "LT TFF Parent";
        RecRef: RecordRef;
        FldRef: FieldRef;
        Card: TestPage "LT TFF Temp Card";
        Buffer: TestPage "LT TFF Buffer Card";
        TempType: Record "LT TFF Temp Type";
    begin
        Seed(false);
        Temp.Id := 1;
        Temp.Insert();
        Start('LT TFF Parent R');
        Temp.UserCount := 99; Temp.CalcFields(UserCount);
        Assert.AreEqual('Yes', Format(Temp.UserCount <> 99), 'TempUserCount');
        Mock.Stop();
    end;

    [Test]
    procedure TempTableType()
    var
        Temp: Record "LT TFF Parent" temporary;
        Stored: Record "LT TFF Parent";
        RecRef: RecordRef;
        FldRef: FieldRef;
        Card: TestPage "LT TFF Temp Card";
        Buffer: TestPage "LT TFF Buffer Card";
        TempType: Record "LT TFF Temp Type";
    begin
        Seed(false);
        Temp.Id := 1;
        Temp.Insert();
        Start('LT TFF Parent R');
        TempType.Id := 1; TempType.Insert(); TempType.CalcFields(SumAmount);
        Assert.AreEqual('12', Format(TempType.SumAmount), 'TempTableType');
        Mock.Stop();
    end;

    [Test]
    procedure TempPageTrigger()
    var
        Temp: Record "LT TFF Parent" temporary;
        Stored: Record "LT TFF Parent";
        RecRef: RecordRef;
        FldRef: FieldRef;
        Card: TestPage "LT TFF Temp Card";
        Buffer: TestPage "LT TFF Buffer Card";
        TempType: Record "LT TFF Temp Type";
    begin
        Seed(false);
        Temp.Id := 1;
        Temp.Insert();
        Start('LT TFF Parent R');
        Buffer.OpenView();
        Assert.AreEqual('12', Buffer.ShownCtl.Value(), 'TempPageTrigger');
        Mock.Stop();
    end;

    [Test]
    procedure TempFieldRefOpen()
    var
        Temp: Record "LT TFF Parent" temporary;
        Stored: Record "LT TFF Parent";
        RecRef: RecordRef;
        FldRef: FieldRef;
        Card: TestPage "LT TFF Temp Card";
        Buffer: TestPage "LT TFF Buffer Card";
        TempType: Record "LT TFF Temp Type";
    begin
        Seed(false);
        Temp.Id := 1;
        Temp.Insert();
        Start('LT TFF Parent R');
        RecRef.Open(Database::"LT TFF Parent", true); FldRef := RecRef.Field(1); FldRef.Value := 1; RecRef.Insert(); FldRef := RecRef.Field(4); FldRef.CalcField();
        Assert.AreEqual('12', Format(FldRef.Value), 'TempFieldRef');
        Mock.Stop();
    end;

    local procedure Start(SetName: Code[20])
    begin
        Mock.Start();
        Mock.Set(SetName);
    end;

    local procedure Seed(NoChildren: Boolean)
    var
        Parent: Record "LT TFF Parent";
        Child: Record "LT TFF Child";
        Grand: Record "LT TFF Grand";
    begin
        Mock.Stop();
        Parent.DeleteAll();
        Child.DeleteAll();
        Grand.DeleteAll();
        Parent.Id := 1;
        Parent.Insert();
        if NoChildren then
            exit;
        Child.Id := 1;
        Child.ParentId := 1;
        Child.Amount := 5;
        Child.Insert();
        Child.Id := 2;
        Child.Amount := 7;
        Child.Insert();
        Grand.Id := 1;
        Grand.ChildId := 1;
        Grand.Insert();
    end;
}

codeunit 95511 "Neighbor TFF Controls"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Assert: Codeunit "Library Assert";
        Mock: Codeunit "Permissions Mock";

    [Test]
    procedure TempSetAutoCalc()
    var
        Temp: Record "LT TFF Parent" temporary;
        Stored: Record "LT TFF Parent";
        RecRef: RecordRef;
        FldRef: FieldRef;
        Card: TestPage "LT TFF Temp Card";
        Buffer: TestPage "LT TFF Buffer Card";
        TempType: Record "LT TFF Temp Type";
    begin
        Seed(false);
        Temp.Id := 1;
        Temp.Insert();
        Start('LT TFF Parent R');
        Temp.SetAutoCalcFields(SumAmount); Temp.FindFirst();
        Assert.AreEqual('12', Format(Temp.SumAmount), 'TempSetAutoCalc');
        Mock.Stop();
    end;

    [Test]
    procedure TempPageControl()
    var
        Temp: Record "LT TFF Parent" temporary;
        Stored: Record "LT TFF Parent";
        RecRef: RecordRef;
        FldRef: FieldRef;
        Card: TestPage "LT TFF Temp Card";
        Buffer: TestPage "LT TFF Buffer Card";
        TempType: Record "LT TFF Temp Type";
    begin
        Seed(false);
        Temp.Id := 1;
        Temp.Insert();
        Start('LT TFF Parent R');
        Card.OpenView();
        asserterror Assert.AreEqual('', Card.SumCtl.Value(), 'TempPageControl');
        Assert.ExpectedErrorCode('TestFieldNotFound');
        Mock.Stop();
    end;

    [Test]
    procedure StoredSum()
    var
        Temp: Record "LT TFF Parent" temporary;
        Stored: Record "LT TFF Parent";
        RecRef: RecordRef;
        FldRef: FieldRef;
        Card: TestPage "LT TFF Temp Card";
        Buffer: TestPage "LT TFF Buffer Card";
        TempType: Record "LT TFF Temp Type";
    begin
        Seed(false);
        Temp.Id := 1;
        Temp.Insert();
        Start('LT TFF Parent R');
        asserterror Stored.CalcFields(SumAmount);
        Assert.ExpectedErrorCode('DB:ClientReadDenied');
        Mock.Stop();
    end;

    [Test]
    procedure StoredFilterCount()
    var
        Temp: Record "LT TFF Parent" temporary;
        Stored: Record "LT TFF Parent";
        RecRef: RecordRef;
        FldRef: FieldRef;
        Card: TestPage "LT TFF Temp Card";
        Buffer: TestPage "LT TFF Buffer Card";
        TempType: Record "LT TFF Temp Type";
    begin
        Seed(false);
        Temp.Id := 1;
        Temp.Insert();
        Start('LT TFF Parent R');
        Stored.SetRange(SumAmount, 12); asserterror Stored.FindFirst();
        Assert.ExpectedErrorCode('DB:ClientReadDenied');
        Mock.Stop();
    end;

    [Test]
    procedure StoredEmptyTableSum()
    var
        Temp: Record "LT TFF Parent" temporary;
        Stored: Record "LT TFF Parent";
        RecRef: RecordRef;
        FldRef: FieldRef;
        Card: TestPage "LT TFF Temp Card";
        Buffer: TestPage "LT TFF Buffer Card";
        TempType: Record "LT TFF Temp Type";
    begin
        Seed(true);
        Temp.Id := 1;
        Temp.Insert();
        Start('LT TFF Parent R');
        Stored.Get(1); Stored.SumAmount := 99; Stored.CalcFields(SumAmount);
        Assert.AreEqual('0', Format(Stored.SumAmount), 'StoredEmptyTableSum');
        Mock.Stop();
    end;

    local procedure Start(SetName: Code[20])
    begin
        Mock.Start();
        Mock.Set(SetName);
    end;

    local procedure Seed(NoChildren: Boolean)
    var
        Parent: Record "LT TFF Parent";
        Child: Record "LT TFF Child";
        Grand: Record "LT TFF Grand";
    begin
        Mock.Stop();
        Parent.DeleteAll();
        Child.DeleteAll();
        Grand.DeleteAll();
        Parent.Id := 1;
        Parent.Insert();
        if NoChildren then
            exit;
        Child.Id := 1;
        Child.ParentId := 1;
        Child.Amount := 5;
        Child.Insert();
        Child.Id := 2;
        Child.Amount := 7;
        Child.Insert();
        Grand.Id := 1;
        Grand.ChildId := 1;
        Grand.Insert();
    end;
}

codeunit 95512 "Neighbor TFF U12"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Assert: Codeunit "Library Assert";
        Mock: Codeunit "Permissions Mock";

    [Test]
    procedure TempFilterIsEmpty()
    var
        Temp: Record "LT TFF Parent" temporary;
        Stored: Record "LT TFF Parent";
        RecRef: RecordRef;
        FldRef: FieldRef;
        Card: TestPage "LT TFF Temp Card";
        Buffer: TestPage "LT TFF Buffer Card";
        TempType: Record "LT TFF Temp Type";
    begin
        Seed(true);
        Temp.Id := 1;
        Temp.Insert();
        Start('LT TFF Parent R');
        Temp.SetRange(SumAmount, 12);
        Assert.AreEqual('No', Format(Temp.IsEmpty()), 'TempFilterIsEmpty');
        Mock.Stop();
    end;

    local procedure Start(SetName: Code[20])
    begin
        Mock.Start();
        Mock.Set(SetName);
    end;

    local procedure Seed(NoChildren: Boolean)
    var
        Parent: Record "LT TFF Parent";
        Child: Record "LT TFF Child";
        Grand: Record "LT TFF Grand";
    begin
        Mock.Stop();
        Parent.DeleteAll();
        Child.DeleteAll();
        Grand.DeleteAll();
        Parent.Id := 1;
        Parent.Insert();
        if NoChildren then
            exit;
        Child.Id := 1;
        Child.ParentId := 1;
        Child.Amount := 5;
        Child.Insert();
        Child.Id := 2;
        Child.Amount := 7;
        Child.Insert();
        Grand.Id := 1;
        Grand.ChildId := 1;
        Grand.Insert();
    end;
}

codeunit 95513 "Neighbor TFF U13"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Assert: Codeunit "Library Assert";
        Mock: Codeunit "Permissions Mock";

    [Test]
    procedure TempFilterFindSet()
    var
        Temp: Record "LT TFF Parent" temporary;
        Stored: Record "LT TFF Parent";
        RecRef: RecordRef;
        FldRef: FieldRef;
        Card: TestPage "LT TFF Temp Card";
        Buffer: TestPage "LT TFF Buffer Card";
        TempType: Record "LT TFF Temp Type";
    begin
        Seed(false);
        Temp.Id := 1;
        Temp.Insert();
        Start('LT TFF Parent R');
        Temp.SetRange(SumAmount, 12);
        Assert.AreEqual('Yes', Format(Temp.FindSet()), 'TempFilterFindSet');
        Mock.Stop();
    end;

    local procedure Start(SetName: Code[20])
    begin
        Mock.Start();
        Mock.Set(SetName);
    end;

    local procedure Seed(NoChildren: Boolean)
    var
        Parent: Record "LT TFF Parent";
        Child: Record "LT TFF Child";
        Grand: Record "LT TFF Grand";
    begin
        Mock.Stop();
        Parent.DeleteAll();
        Child.DeleteAll();
        Grand.DeleteAll();
        Parent.Id := 1;
        Parent.Insert();
        if NoChildren then
            exit;
        Child.Id := 1;
        Child.ParentId := 1;
        Child.Amount := 5;
        Child.Insert();
        Child.Id := 2;
        Child.Amount := 7;
        Child.Insert();
        Grand.Id := 1;
        Grand.ChildId := 1;
        Grand.Insert();
    end;
}

codeunit 95514 "Neighbor TFF U14"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Assert: Codeunit "Library Assert";
        Mock: Codeunit "Permissions Mock";

    [Test]
    procedure TempFilterFindLast()
    var
        Temp: Record "LT TFF Parent" temporary;
        Stored: Record "LT TFF Parent";
        RecRef: RecordRef;
        FldRef: FieldRef;
        Card: TestPage "LT TFF Temp Card";
        Buffer: TestPage "LT TFF Buffer Card";
        TempType: Record "LT TFF Temp Type";
    begin
        Seed(false);
        Temp.Id := 1;
        Temp.Insert();
        Start('LT TFF Parent R');
        Temp.SetRange(SumAmount, 12);
        Assert.AreEqual('Yes', Format(Temp.FindLast()), 'TempFilterFindLast');
        Mock.Stop();
    end;

    local procedure Start(SetName: Code[20])
    begin
        Mock.Start();
        Mock.Set(SetName);
    end;

    local procedure Seed(NoChildren: Boolean)
    var
        Parent: Record "LT TFF Parent";
        Child: Record "LT TFF Child";
        Grand: Record "LT TFF Grand";
    begin
        Mock.Stop();
        Parent.DeleteAll();
        Child.DeleteAll();
        Grand.DeleteAll();
        Parent.Id := 1;
        Parent.Insert();
        if NoChildren then
            exit;
        Child.Id := 1;
        Child.ParentId := 1;
        Child.Amount := 5;
        Child.Insert();
        Child.Id := 2;
        Child.Amount := 7;
        Child.Insert();
        Grand.Id := 1;
        Grand.ChildId := 1;
        Grand.Insert();
    end;
}

codeunit 95515 "Neighbor TFF U15"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Assert: Codeunit "Library Assert";
        Mock: Codeunit "Permissions Mock";

    [Test]
    procedure TempCalcSumsFiltered()
    var
        Temp: Record "LT TFF Parent" temporary;
        Stored: Record "LT TFF Parent";
        RecRef: RecordRef;
        FldRef: FieldRef;
        Card: TestPage "LT TFF Temp Card";
        Buffer: TestPage "LT TFF Buffer Card";
        TempType: Record "LT TFF Temp Type";
    begin
        Seed(false);
        Temp.Id := 1;
        Temp.Insert();
        Start('LT TFF Parent R');
        Temp.SetRange(SumAmount, 12); Temp.CalcSums(Id);
        Assert.AreEqual('1', Format(Temp.Id), 'TempCalcSumsFiltered');
        Mock.Stop();
    end;

    local procedure Start(SetName: Code[20])
    begin
        Mock.Start();
        Mock.Set(SetName);
    end;

    local procedure Seed(NoChildren: Boolean)
    var
        Parent: Record "LT TFF Parent";
        Child: Record "LT TFF Child";
        Grand: Record "LT TFF Grand";
    begin
        Mock.Stop();
        Parent.DeleteAll();
        Child.DeleteAll();
        Grand.DeleteAll();
        Parent.Id := 1;
        Parent.Insert();
        if NoChildren then
            exit;
        Child.Id := 1;
        Child.ParentId := 1;
        Child.Amount := 5;
        Child.Insert();
        Child.Id := 2;
        Child.Amount := 7;
        Child.Insert();
        Grand.Id := 1;
        Grand.ChildId := 1;
        Grand.Insert();
    end;
}

codeunit 95516 "Neighbor TFF U16"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Assert: Codeunit "Library Assert";
        Mock: Codeunit "Permissions Mock";

    [Test]
    procedure UnmeasuredRecordRefFilterCount()
    var
        Temp: Record "LT TFF Parent" temporary;
        Stored: Record "LT TFF Parent";
        RecRef: RecordRef;
        FldRef: FieldRef;
        Card: TestPage "LT TFF Temp Card";
        Buffer: TestPage "LT TFF Buffer Card";
        TempType: Record "LT TFF Temp Type";
    begin
        Seed(false);
        Temp.Id := 1;
        Temp.Insert();
        Start('LT TFF Parent R');
        RecRef.GetTable(Temp); FldRef := RecRef.Field(4); FldRef.SetRange(12);
        Assert.AreEqual('1', Format(RecRef.Count()), 'UnmeasuredRecordRefFilterCount');
        Mock.Stop();
    end;

    local procedure Start(SetName: Code[20])
    begin
        Mock.Start();
        Mock.Set(SetName);
    end;

    local procedure Seed(NoChildren: Boolean)
    var
        Parent: Record "LT TFF Parent";
        Child: Record "LT TFF Child";
        Grand: Record "LT TFF Grand";
    begin
        Mock.Stop();
        Parent.DeleteAll();
        Child.DeleteAll();
        Grand.DeleteAll();
        Parent.Id := 1;
        Parent.Insert();
        if NoChildren then
            exit;
        Child.Id := 1;
        Child.ParentId := 1;
        Child.Amount := 5;
        Child.Insert();
        Child.Id := 2;
        Child.Amount := 7;
        Child.Insert();
        Grand.Id := 1;
        Grand.ChildId := 1;
        Grand.Insert();
    end;
}

codeunit 95522 "Neighbor TFF U22"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Mock: Codeunit "Permissions Mock";

    [Test]
    procedure UnmeasuredReportTrigger()
    begin
        Mock.Start();
        Mock.Set('LT TFF Parent R');
        Report.Run(Report::"LT TFF Report", false);
        Mock.Stop();
    end;
}

codeunit 95523 "Neighbor TFF U23"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Mock: Codeunit "Permissions Mock";

    [Test]
    procedure UnmeasuredOtherSystemTable()
    var
        Temp: Record "LT TFF Company Count" temporary;
    begin
        Mock.Start();
        Mock.Set('LT TFF Parent R');
        Temp.Id := 1;
        Temp.Insert();
        Temp.CalcFields(Companies);
        Mock.Stop();
    end;
}

codeunit 95530 "Neighbor TFF Routes"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Assert: Codeunit "Library Assert";
        Mock: Codeunit "Permissions Mock";

    [Test]
    procedure TableFieldRef()
    var
        Temp: Record "Neighbor TFF Route" temporary;
    begin
        Seed();
        Temp.Id := 1;
        Temp.Insert();
        Mock.Start();
        Mock.Set('LT TFF Parent R');
        Assert.AreEqual('12', Temp.FieldRefHere(), 'TableFieldRef');
        Mock.Stop();
    end;

    [Test]
    procedure TableCount()
    var
        Temp: Record "Neighbor TFF Route" temporary;
    begin
        Seed();
        Temp.Id := 1;
        Temp.Insert();
        Mock.Start();
        Mock.Set('LT TFF Parent R');
        Assert.AreEqual('1', Temp.CountHere(), 'TableCount');
        Mock.Stop();
    end;

    [Test]
    procedure TableFindFirst()
    var
        Temp: Record "Neighbor TFF Route" temporary;
    begin
        Seed();
        Temp.Id := 1;
        Temp.Insert();
        Mock.Start();
        Mock.Set('LT TFF Parent R');
        Assert.AreEqual('Yes 1', Temp.FindFirstHere(), 'TableFindFirst');
        Mock.Stop();
    end;

    [Test]
    procedure PageFieldRef()
    var
        Card: TestPage "Neighbor TFF Route Card";
    begin
        Seed();
        Mock.Start();
        Mock.Set('LT TFF Parent R');
        Card.OpenView();
        Card.ByFieldRef.Invoke();
        Assert.AreEqual('12', Card.ShownCtl.Value(), 'PageFieldRef');
        Mock.Stop();
    end;

    [Test]
    procedure PageCount()
    var
        Card: TestPage "Neighbor TFF Route Card";
    begin
        Seed();
        Mock.Start();
        Mock.Set('LT TFF Parent R');
        Card.OpenView();
        Card.ByCount.Invoke();
        Assert.AreEqual('1', Card.ShownCtl.Value(), 'PageCount');
        Mock.Stop();
    end;

    [Test]
    procedure PageFindFirst()
    var
        Card: TestPage "Neighbor TFF Route Card";
    begin
        Seed();
        Mock.Start();
        Mock.Set('LT TFF Parent R');
        Card.OpenView();
        Card.ByFindFirst.Invoke();
        Assert.AreEqual('Yes 1', Card.ShownCtl.Value(), 'PageFindFirst');
        Mock.Stop();
    end;

    [Test]
    procedure SystemHolderAccessControl()
    var
        Temp: Record "Access Control" temporary;
        User: Record User;
        Name: Text;
    begin
        Seed();
        if User.Get(UserSecurityId()) then
            Name := User."User Name";
        Mock.Start();
        Mock.Set('LT TFF Parent R');
        Temp."User Security ID" := UserSecurityId();
        Temp.CalcFields("User Name");
        Assert.AreEqual(Name, Temp."User Name", 'SystemHolderAccessControl');
        Mock.Stop();
    end;

    [Test]
    procedure SystemHolderPersonalization()
    var
        Temp: Record "Page Data Personalization" temporary;
        User: Record User;
        Name: Text;
    begin
        Seed();
        if User.Get(UserSecurityId()) then
            Name := User."User Name";
        Mock.Start();
        Mock.Set('LT TFF Parent R');
        Temp."User SID" := UserSecurityId();
        Temp.CalcFields("User ID");
        Assert.AreEqual(Name, Temp."User ID", 'SystemHolderPersonalization');
        Mock.Stop();
    end;

    [Test]
    procedure ReportCallsCodeunit()
    var
    begin
        Seed();
        Mock.Start();
        Mock.Set('LT TFF Parent R');
        Report.Run(Report::"Neighbor TFF Caller", false);
        Mock.Stop();
    end;

    // Only Record.CalcFields in a codeunit is measured for a system holder: another route keeps main's answer.
    [Test]
    procedure SystemHolderFieldRef()
    var
        Temp: Record "Access Control" temporary;
        RecRef: RecordRef;
        FldRef: FieldRef;
    begin
        Seed();
        Mock.Start();
        Mock.Set('LT TFF Parent R');
        Temp."User Security ID" := UserSecurityId();
        RecRef.GetTable(Temp);
        FldRef := RecRef.Field(Temp.FieldNo("User Name"));
        FldRef.CalcField();
        Mock.Stop();
    end;

    local procedure Seed()
    var
        Child: Record "LT TFF Child";
    begin
        Mock.Stop();
        Child.DeleteAll();
        Child.Id := 1;
        Child.ParentId := 1;
        Child.Amount := 5;
        Child.Insert();
        Child.Id := 2;
        Child.Amount := 7;
        Child.Insert();
    end;
}
