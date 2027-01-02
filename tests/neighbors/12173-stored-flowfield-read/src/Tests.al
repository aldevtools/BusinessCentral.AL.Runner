codeunit 95610 "Neighbor SFF Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Assert: Codeunit "Library Assert";
        Mock: Codeunit "Permissions Mock";
        MyName: Text;

    [Test]
    procedure StoredCount()
    var
        Parent: Record "Neighbor SFF Parent";
    begin
        Start();
        Parent.SetFilter(SumAmount, '>11');
        Assert.AreEqual(1, Parent.Count(), 'count');
        Mock.Stop();
    end;

    [Test]
    procedure StoredFindFirst()
    var
        Parent: Record "Neighbor SFF Parent";
    begin
        Start();
        Parent.SetFilter(SumAmount, '>11');
        Parent.FindFirst();
        Assert.AreEqual(2, Parent.Id, 'id');
        Mock.Stop();
    end;

    [Test]
    procedure StoredCountNoMatch()
    var
        Parent: Record "Neighbor SFF Parent";
    begin
        Start();
        Parent.SetFilter(SumAmount, '>99');
        Assert.AreEqual(0, Parent.Count(), 'count');
        Mock.Stop();
    end;

    [Test]
    procedure StoredCountFromTableProcedure()
    var
        Parent: Record "Neighbor SFF Parent";
    begin
        Start();
        Parent.SetFilter(SumAmount, '>11');
        Assert.AreEqual(1, Parent.CountHere(), 'count');
        Mock.Stop();
    end;

    [Test]
    procedure StoredFindSet()
    var
        Parent: Record "Neighbor SFF Parent";
    begin
        Start();
        Parent.SetFilter(SumAmount, '>11');
        Parent.FindSet();
        Mock.Stop();
    end;

    [Test]
    procedure StoredIsEmpty()
    var
        Parent: Record "Neighbor SFF Parent";
    begin
        Start();
        Parent.SetFilter(SumAmount, '>11');
        Assert.IsFalse(Parent.IsEmpty(), 'isempty');
        Mock.Stop();
    end;

    [Test]
    procedure StoredRecordRefCount()
    var
        Parent: Record "Neighbor SFF Parent";
        RecRef: RecordRef;
    begin
        Start();
        Parent.SetFilter(SumAmount, '>11');
        RecRef.GetTable(Parent);
        Assert.AreEqual(1, RecRef.Count(), 'count');
        Mock.Stop();
    end;

    [Test]
    procedure StoredCalcFieldsRefused()
    var
        Parent: Record "Neighbor SFF Parent";
    begin
        Start();
        Parent.Get(2);
        asserterror Parent.CalcFields(SumAmount);
        Mock.Stop();
    end;

    [Test]
    procedure StoredCountExist()
    var
        Parent: Record "Neighbor SFF Parent";
    begin
        Start();
        Parent.SetRange(HasChild, true);
        Assert.AreEqual(1, Parent.Count(), 'count');
        Mock.Stop();
    end;

    [Test]
    procedure StoredFindFirstExist()
    var
        Parent: Record "Neighbor SFF Parent";
    begin
        Start();
        Parent.SetRange(HasChild, true);
        Parent.FindFirst();
        Mock.Stop();
    end;

    [Test]
    procedure StoredCountTwoConditions()
    var
        Parent: Record "Neighbor SFF Parent";
    begin
        Start();
        Parent.SetFilter(LargeSum, '>11');
        Assert.AreEqual(1, Parent.Count(), 'count');
        Mock.Stop();
    end;

    [Test]
    procedure StoredCountTwoFilters()
    var
        Parent: Record "Neighbor SFF Parent";
    begin
        Start();
        Parent.SetFilter(SumAmount, '>11');
        Parent.SetRange(Id, 2);
        Assert.AreEqual(1, Parent.Count(), 'count');
        Mock.Stop();
    end;

    [Test]
    procedure StoredCountFilterGroup()
    var
        Parent: Record "Neighbor SFF Parent";
    begin
        Start();
        Parent.FilterGroup(2);
        Parent.SetFilter(SumAmount, '>11');
        Parent.FilterGroup(0);
        Assert.AreEqual(1, Parent.Count(), 'count');
        Mock.Stop();
    end;

    [Test]
    procedure StoredCountDescending()
    var
        Parent: Record "Neighbor SFF Parent";
    begin
        Start();
        Parent.Ascending(false);
        Parent.SetFilter(SumAmount, '>11');
        Assert.AreEqual(1, Parent.Count(), 'count');
        Mock.Stop();
    end;

    [Test]
    procedure StoredAccessControlUserName()
    var
        Access: Record "Access Control";
    begin
        Start();
        Access."User Security ID" := UserSecurityId();
        Access.CalcFields("User Name");
        Assert.AreEqual(MyName, Access."User Name", 'user name');
        Mock.Stop();
    end;

    [Test]
    procedure StoredAccessControlFieldRef()
    var
        Access: Record "Access Control";
        RecRef: RecordRef;
        FldRef: FieldRef;
    begin
        Start();
        Access."User Security ID" := UserSecurityId();
        RecRef.GetTable(Access);
        FldRef := RecRef.Field(Access.FieldNo("User Name"));
        FldRef.CalcField();
        Mock.Stop();
    end;

    [Test]
    procedure StoredPersonalizationUserId()
    var
        Personalization: Record "Page Data Personalization";
    begin
        Start();
        Personalization."User SID" := UserSecurityId();
        asserterror Personalization.CalcFields("User ID");
        Mock.Stop();
    end;

    [Test]
    procedure TemporaryAccessControlInsert()
    var
        Access: Record "Access Control" temporary;
    begin
        Start();
        Access."User Security ID" := UserSecurityId();
        Access."Role ID" := 'SFF';
        asserterror Access.Insert();
        Assert.ExpectedError('(TableData 2000000120 User Read: Base Application)');
        Mock.Stop();
    end;

    [Test]
    procedure TemporaryAccessControlInsertOfAnotherUser()
    var
        Access: Record "Access Control" temporary;
    begin
        Start();
        Access."User Security ID" := CreateGuid();
        Access."Role ID" := 'SFF';
        Access.Insert();
        Mock.Stop();
    end;

    [Test]
    procedure StoredUserGetOwnRow()
    var
        User: Record User;
    begin
        Start();
        User.Get(UserSecurityId());
        Mock.Stop();
    end;

    [Test]
    procedure StoredAccessControlOtherUser()
    var
        Access: Record "Access Control";
    begin
        Start();
        Access."User Security ID" := CreateGuid();
        Access.CalcFields("User Name");
        Mock.Stop();
    end;

    [Test]
    procedure StoredAccessControlLoadedRecord()
    var
        Access: Record "Access Control";
    begin
        Access."User Security ID" := UserSecurityId();
        Access."Role ID" := 'SFF';
        if Access.Insert() then;
        Access.SetRange("User Security ID", UserSecurityId());
        Access.FindFirst();
        Start();
        Access.CalcFields("User Name");
        Mock.Stop();
    end;

    local procedure Start()
    var
        Parent: Record "Neighbor SFF Parent";
        Child: Record "Neighbor SFF Child";
        User: Record User;
        Id: Integer;
    begin
        if User.Get(UserSecurityId()) then
            MyName := User."User Name";
        Parent.DeleteAll();
        Child.DeleteAll();
        for Id := 1 to 2 do begin
            Parent.Id := Id;
            Parent.Insert();
        end;
        Child.Id := 1;
        Child.ParentId := 2;
        Child.Amount := 12;
        Child.Insert();
        Mock.Start();
        Mock.Set('Neighbor SFF R');
    end;
}
