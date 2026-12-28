// Backward searches over page 50105, whose rows nobody measured: refused when they pass its key, else answered. In key
// order it comes after page 50101 and before query 50104.
codeunit 50119 "NB AWS Backward Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        ApiWebService: Record "Api Web Service";
        Assert: Codeunit "NB AWS Check";

    [Test]
    procedure FindLast_UnmeasuredIsLast()
    begin
        ApiWebService.SetFilter("Object ID", '%1|%2', Page::"NB AWS One", Page::"NB AWS No Group");
        ApiWebService.FindLast();
        Assert.Check(Format(ApiWebService."Object ID"), Format(Page::"NB AWS One"));
    end;

    [Test]
    procedure Next_BackFromQueryToPages()
    begin
        ApiWebService.SetFilter("Object ID", '%1|%2', Page::"NB AWS One", Page::"NB AWS No Group");
        ApiWebService."Object Type" := ApiWebService."Object Type"::Query;
        ApiWebService."Object ID" := Query::"NB AWS Query";
        Assert.Check(Format(ApiWebService.Next(-1)), '-1');
    end;
}

// The answered one is on its own: a pass after a refused test of the same codeunit is marked for that.
codeunit 50122 "NB AWS Backward Pass Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Assert: Codeunit "NB AWS Check";

    [Test]
    procedure FindLast_UnmeasuredIsBefore()
    var
        ApiWebService: Record "Api Web Service";
    begin
        ApiWebService.SetFilter("Object ID", '%1|%2', Page::"NB AWS No Group", Query::"NB AWS Query");
        ApiWebService.FindLast();
        Assert.Check(Format(ApiWebService."Object ID"), Format(Query::"NB AWS Query"));
    end;
}
