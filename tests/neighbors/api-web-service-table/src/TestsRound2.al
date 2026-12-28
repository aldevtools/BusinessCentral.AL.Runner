// A filter on a declared column of a page with unmeasured rows leaves its row out.
codeunit 50116 "NB AWS Excluded Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Assert: Codeunit "NB AWS Check";

    [Test]
    procedure Filter_DeclaredServiceName_LeavesOut()
    var
        ApiWebService: Record "Api Web Service";
    begin
        ApiWebService.SetRange("Object Type", ApiWebService."Object Type"::Page);
        ApiWebService.SetRange("Object ID", Page::"NB AWS No Group");
        ApiWebService.SetRange("Service Name", 'other');
        Assert.Check(Format(ApiWebService.Count()), '0');
    end;

    [Test]
    procedure Filter_PackageId_LeavesOut()
    var
        ApiWebService: Record "Api Web Service";
    begin
        ApiWebService.SetRange("Object Type", ApiWebService."Object Type"::Page);
        ApiWebService.SetRange("Object ID", Page::"NB AWS No Group");
        ApiWebService.SetRange("Package ID", CreateGuid());
        Assert.Check(Format(ApiWebService.Count()), '0');
    end;
}

// Reads that can reach a row nobody measured.
codeunit 50117 "NB AWS Refused Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Assert: Codeunit "NB AWS Check";

    local procedure Positioned(Which: Text; ServiceName: Text[250])
    var
        ApiWebService: Record "Api Web Service";
    begin
        ApiWebService.SetRange("Object Type", ApiWebService."Object Type"::Page);
        ApiWebService.SetRange("Object ID", Page::"NB AWS No Group");
        ApiWebService."Object Type" := ApiWebService."Object Type"::Page;
        ApiWebService."Object ID" := Page::"NB AWS No Group";
        ApiWebService."Service Name" := ServiceName;
        Assert.Check(Format(ApiWebService.Find(Which)), 'Yes');
    end;

    [Test]
    procedure Find_ForwardFromInsideTheKey()
    begin
        Positioned('>', '');
    end;

    [Test]
    procedure Find_BackwardFromInsideTheKey()
    begin
        Positioned('<', 'zzz');
    end;

    [Test]
    procedure Filter_UndeclaredPublisher()
    var
        ApiWebService: Record "Api Web Service";
    begin
        ApiWebService.SetRange("Object ID", Page::"NB AWS No Group");
        ApiWebService.SetRange(Publisher, 'other');
        Assert.Check(Format(ApiWebService.Count()), '0');
    end;

    [Test]
    procedure Filter_UndeclaredGroup()
    var
        ApiWebService: Record "Api Web Service";
    begin
        ApiWebService.SetRange("Object ID", Page::"NB AWS No Group");
        ApiWebService.SetRange(Group, 'other');
        Assert.Check(Format(ApiWebService.Count()), '0');
    end;

    // Columns 22 to 26 exist on newer builds only, so they are reached through a RecordRef.
    local procedure NewerColumn(FieldNo: Integer; Filter: Text)
    var
        RecRef: RecordRef;
        IdRef: FieldRef;
        ColumnRef: FieldRef;
    begin
        RecRef.Open(Database::"Api Web Service");
        IdRef := RecRef.Field(6);
        IdRef.SetRange(Page::"NB AWS No Group");
        if RecRef.FieldExist(FieldNo) then begin
            ColumnRef := RecRef.Field(FieldNo);
            ColumnRef.SetFilter(Filter);
        end;
        Assert.Check(Format(RecRef.Count()), '0');
    end;

    [Test]
    procedure Filter_ObjectName()
    begin
        NewerColumn(22, 'other');
    end;

    [Test]
    procedure Filter_ALNamespace()
    begin
        NewerColumn(23, 'other');
    end;

    [Test]
    procedure Filter_InsertAllowed()
    begin
        NewerColumn(24, 'No');
    end;

    [Test]
    procedure Filter_ModifyAllowed()
    begin
        NewerColumn(25, 'No');
    end;

    [Test]
    procedure Filter_DeleteAllowed()
    begin
        NewerColumn(26, 'No');
    end;

    [Test]
    procedure Obsolete_ExplicitNo()
    var
        ApiWebService: Record "Api Web Service";
    begin
        ApiWebService.SetRange("Object ID", Page::"NB AWS Obsolete No");
        Assert.Check(Format(ApiWebService.Count()), '1');
    end;
}

codeunit 50118 "NB AWS Pending Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Assert: Codeunit "NB AWS Check";

    [Test]
    procedure Obsolete_Pending()
    var
        ApiWebService: Record "Api Web Service";
    begin
        ApiWebService.SetRange("Object ID", Page::"NB AWS Pending");
        Assert.Check(Format(ApiWebService.Count()), '1');
    end;
}
