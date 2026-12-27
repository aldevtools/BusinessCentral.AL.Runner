// The codeunits are split so that no test that passes runs after a refused one.
codeunit 50115 "NB AWS Check"
{
    procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('actual <%1>, expected <%2>', Actual, Expected);
    end;
}

codeunit 50110 "NB AWS Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Assert: Codeunit "NB AWS Check";

    local procedure IsPublished(ObjectType: Option; ObjectId: Integer): Boolean
    var
        ApiWebService: Record "Api Web Service";
    begin
        ApiWebService.SetRange("Object Type", ObjectType);
        ApiWebService.SetRange("Object ID", ObjectId);
        ApiWebService.SetRange(Published, true);
        exit(not ApiWebService.IsEmpty());
    end;

    [Test]
    procedure ThreeFilters_ApiPage()
    var
        ApiWebService: Record "Api Web Service";
    begin
        Assert.Check(Format(IsPublished(ApiWebService."Object Type"::Page, Page::"NB AWS One")), 'Yes');
    end;

    [Test]
    procedure ThreeFilters_ApiQuery()
    var
        ApiWebService: Record "Api Web Service";
    begin
        Assert.Check(Format(IsPublished(ApiWebService."Object Type"::Query, Query::"NB AWS Query")), 'Yes');
    end;

    [Test]
    procedure ThreeFilters_CardPage()
    var
        ApiWebService: Record "Api Web Service";
    begin
        Assert.Check(Format(IsPublished(ApiWebService."Object Type"::Page, Page::"NB AWS Card")), 'No');
    end;

    [Test]
    procedure Count_TwoVersions()
    var
        ApiWebService: Record "Api Web Service";
    begin
        ApiWebService.SetRange("Object Type", ApiWebService."Object Type"::Page);
        ApiWebService.SetRange("Object ID", Page::"NB AWS Two");
        Assert.Check(Format(ApiWebService.Count()), '2');
    end;

    [Test]
    procedure FindSet_TwoVersions()
    var
        ApiWebService: Record "Api Web Service";
        Rows: Text;
    begin
        ApiWebService.SetRange("Object ID", Page::"NB AWS Two");
        if ApiWebService.FindSet() then
            repeat
                Rows += ApiWebService."Service Name" + ':' + ApiWebService.Publisher + ':' + ApiWebService.Group + ':' + ApiWebService.Version + ';';
            until ApiWebService.Next() = 0;
        Assert.Check(Rows, 'nbTwos:nbaws:nbGroup:v1.0;nbTwos:nbaws:nbGroup:v2.0;');
    end;

    [Test]
    procedure PublisherFilter_AllApps()
    var
        ApiWebService: Record "Api Web Service";
    begin
        ApiWebService.SetRange("Object ID", Page::"NB AWS One", Query::"NB AWS Query");
        ApiWebService.SetRange(Publisher, 'nbaws');
        Assert.Check(Format(ApiWebService.Count()), '4');
    end;

    [Test]
    procedure Write_Insert()
    var
        ApiWebService: Record "Api Web Service";
    begin
        ApiWebService."Object Type" := ApiWebService."Object Type"::Page;
        ApiWebService."Object ID" := Page::"NB AWS Card";
        ApiWebService."Service Name" := 'nbCards';
        asserterror ApiWebService.Insert();
        Assert.Check(GetLastErrorText(), 'The Api Web Service table is read-only.');
    end;

    [Test]
    procedure Write_ModifyAll()
    var
        ApiWebService: Record "Api Web Service";
    begin
        ApiWebService.SetRange("Object ID", Page::"NB AWS One");
        asserterror ApiWebService.ModifyAll(Published, false);
        Assert.Check(GetLastErrorText(), 'The Api Web Service table is read-only.');
    end;

    [Test]
    procedure Write_Rename()
    var
        ApiWebService: Record "Api Web Service";
    begin
        ApiWebService.SetRange("Object ID", Page::"NB AWS One");
        ApiWebService.FindFirst();
        asserterror ApiWebService.Rename(ApiWebService."Object Type", ApiWebService."Object ID", 'nbOther', ApiWebService.Publisher, ApiWebService.Group, ApiWebService.Version, ApiWebService."Package ID");
        Assert.Check(GetLastErrorText(), 'The Api Web Service table is read-only.');
    end;

    // The same write path through a RecordRef.
    [Test]
    procedure RecordRef_Insert()
    var
        Ref: RecordRef;
    begin
        Ref.Open(Database::"Api Web Service");
        asserterror Ref.Insert();
        Assert.Check(GetLastErrorText(), 'The Api Web Service table is read-only.');
    end;
}

// Every test here is a shape that no cell measured.
codeunit 50111 "NB AWS Unmeasured Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Assert: Codeunit "NB AWS Check";

    local procedure CheckReadOnly()
    begin
        Assert.Check(GetLastErrorText(), 'The Api Web Service table is read-only.');
    end;

    [Test]
    procedure Write_InsertWithTrigger()
    var
        ApiWebService: Record "Api Web Service";
    begin
        ApiWebService."Object ID" := Page::"NB AWS Card";
        asserterror ApiWebService.Insert(true);
        CheckReadOnly();
    end;

    [Test]
    procedure Write_ModifyWithTrigger()
    var
        ApiWebService: Record "Api Web Service";
    begin
        ApiWebService.SetRange("Object ID", Page::"NB AWS One");
        ApiWebService.FindFirst();
        asserterror ApiWebService.Modify(true);
        CheckReadOnly();
    end;

    [Test]
    procedure Write_DeleteWithTrigger()
    var
        ApiWebService: Record "Api Web Service";
    begin
        ApiWebService.SetRange("Object ID", Page::"NB AWS One");
        ApiWebService.FindFirst();
        asserterror ApiWebService.Delete(true);
        CheckReadOnly();
    end;

    [Test]
    procedure Write_InsertListedRow()
    var
        ApiWebService: Record "Api Web Service";
    begin
        ApiWebService.SetRange("Object ID", Page::"NB AWS One");
        ApiWebService.FindFirst();
        asserterror ApiWebService.Insert();
        CheckReadOnly();
    end;

    [Test]
    procedure Write_ModifyMissingRow()
    var
        ApiWebService: Record "Api Web Service";
    begin
        ApiWebService."Object ID" := Page::"NB AWS Card";
        asserterror ApiWebService.Modify();
        CheckReadOnly();
    end;

    [Test]
    procedure Write_RenameMissingRow()
    var
        ApiWebService: Record "Api Web Service";
    begin
        ApiWebService."Object ID" := Page::"NB AWS Card";
        asserterror ApiWebService.Rename(ApiWebService."Object Type", ApiWebService."Object ID", 'nbOther', '', '', '', ApiWebService."Package ID");
        CheckReadOnly();
    end;

    [Test]
    procedure Write_ModifyAllNoRow()
    var
        ApiWebService: Record "Api Web Service";
    begin
        ApiWebService.SetRange("Object ID", Page::"NB AWS Card");
        asserterror ApiWebService.ModifyAll(Published, false);
        CheckReadOnly();
    end;

    [Test]
    procedure Write_DeleteAllNoRow()
    var
        ApiWebService: Record "Api Web Service";
    begin
        ApiWebService.SetRange("Object ID", Page::"NB AWS Card");
        asserterror ApiWebService.DeleteAll();
        CheckReadOnly();
    end;

    [Test]
    procedure Write_DeleteAllWithTrigger()
    var
        ApiWebService: Record "Api Web Service";
    begin
        ApiWebService.SetRange("Object ID", Page::"NB AWS One");
        asserterror ApiWebService.DeleteAll(true);
        CheckReadOnly();
    end;

    [Test]
    procedure Write_Truncate()
    var
        ApiWebService: Record "Api Web Service";
    begin
        ApiWebService.SetRange("Object ID", Page::"NB AWS One");
        ApiWebService.Truncate();
        Assert.Check(Format(ApiWebService.Count()), '1');
    end;

    [Test]
    procedure RecordRef_InsertWithTrigger()
    var
        Ref: RecordRef;
    begin
        Ref.Open(Database::"Api Web Service");
        asserterror Ref.Insert(true);
        CheckReadOnly();
    end;

    [Test]
    procedure Unmeasured_NoGroup()
    var
        ApiWebService: Record "Api Web Service";
    begin
        ApiWebService.SetRange("Object ID", Page::"NB AWS No Group");
        Assert.Check(Format(ApiWebService.Count()), '1');
    end;

    [Test]
    procedure Unmeasured_NoVersion()
    var
        ApiWebService: Record "Api Web Service";
    begin
        ApiWebService.SetRange("Object ID", Page::"NB AWS No Version");
        Assert.Check(Format(ApiWebService.Count()), '1');
    end;

    // The API pages of Microsoft's apps.
    [Test]
    procedure Unmeasured_NoFilter()
    var
        ApiWebService: Record "Api Web Service";
    begin
        Assert.Check(Format(ApiWebService.Count() > 4), 'Yes');
    end;
}

codeunit 50112 "NB AWS Temporary Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Assert: Codeunit "NB AWS Check";

    [Test]
    procedure Temporary_OwnRowOnly()
    var
        TempApiWebService: Record "Api Web Service" temporary;
    begin
        TempApiWebService."Object ID" := Page::"NB AWS Card";
        TempApiWebService.Insert();
        Assert.Check(Format(TempApiWebService.Count()), '1');
    end;
}

codeunit 50113 "NB AWS Tool Page Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Assert: Codeunit "NB AWS Check";

    [Test]
    procedure CreateAPITool_ApiPage()
    var
        MCPConfig: Codeunit "MCP Config";
        ConfigId: Guid;
        ToolId: Guid;
    begin
        ConfigId := MCPConfig.CreateConfiguration('NB AWS', '');
        ToolId := MCPConfig.CreateAPITool(ConfigId, Page::"NB AWS One");
        Assert.Check(Format(IsNullGuid(ToolId)), 'No');
    end;
}

codeunit 50114 "NB AWS Tool Card Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Assert: Codeunit "NB AWS Check";

    [Test]
    procedure CreateAPITool_CardPage()
    var
        MCPConfig: Codeunit "MCP Config";
        ConfigId: Guid;
    begin
        ConfigId := MCPConfig.CreateConfiguration('NB AWS', '');
        asserterror MCPConfig.CreateAPITool(ConfigId, Page::"NB AWS Card");
        Assert.Check(GetLastErrorText(), 'Only API pages are supported.');
    end;
}
