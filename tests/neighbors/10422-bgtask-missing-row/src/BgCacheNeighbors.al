// Neighbors of al-runner issue 10422 that corpus PR 2017 does not measure, on its table and worker (BgCacheFixtures.al).
// A first read of a missing row, then a commit of another row, then a worker's read.
// Not served and refused: a commit of a Rename of the other row and a commit of a Truncate of the table in between. A Truncate keeps its
// table locked to a worker's reads for the rest of the test codeunit on BC, so it has a codeunit of its own. Both refused
// neighbors have the lowest codeunit ids on purpose: the tests run in id order, and a refused step flags every later test
// (ran-after-refused-step, ADR-083) on main and on head alike, so the table shows only what the change does.

page 50240 "BgCache List"
{
    PageType = List;
    SourceTable = "BgCache Row";
    UsageCategory = None;
    ApplicationArea = All;
    layout { area(Content) { repeater(Rows) { field("Code"; Rec."Code") { ApplicationArea = All; } } } }
}

codeunit 50203 "BgCache Refused"
{
    // The Card page's worker after a first read of a missing row, a commit of an insert of another row and a commit of its Rename:
    // refused on main and head (a committed Rename ends the Absent answer).
    procedure Attempt()
    var
        Row: Record "BgCache Row";
        Page: TestPage "BgCache Card";
        Params: Dictionary of [Text, Text];
        Results: Dictionary of [Text, Text];
    begin
        Row.DeleteAll();
        Commit();
        if Row.Get('KR01') then;
        Row.Code := 'KR01L';
        Row.Insert();
        Commit();
        Row.Rename('KR01M');
        Commit();
        Params.Add('Key', 'KR01');
        Params.Add('Mode', 'Get');
        Page.OpenView();
        Results := Page.RunPageBackgroundTask(Codeunit::"BgCache Worker", Params, false);
        Page.Close();
    end;
}

codeunit 50202 "BgCache Neighbors"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Assert: Codeunit Assert;

    [Test]
    procedure ListPage_TestGetMissing_InsertOtherCommit_WorkerGet()
    var
        Row: Record "BgCache Row";
        Card: TestPage "BgCache List";
        Params: Dictionary of [Text, Text];
        Results: Dictionary of [Text, Text];
        Value: Text;
    begin
        Row.DeleteAll();
        Commit();
        Assert.IsFalse(Row.Get('KN01'), 'first read');
        Row.Code := 'KN01L';
        Row.Insert();
        Commit();
        Params.Add('Key', 'KN01');
        Params.Add('Mode', 'Get');
        Card.OpenView();
        Results := Card.RunPageBackgroundTask(Codeunit::"BgCache Worker", Params, false);
        Card.Close();
        Results.Get('Read', Value);
        Assert.AreEqual('missing', Value, 'worker read');
    end;

    [Test]
    procedure ControlCardPage_TestGetMissing_InsertOtherCommit_WorkerGet()
    var
        Row: Record "BgCache Row";
        Card: TestPage "BgCache Card";
        Params: Dictionary of [Text, Text];
        Results: Dictionary of [Text, Text];
        Value: Text;
    begin
        Row.DeleteAll();
        Commit();
        Assert.IsFalse(Row.Get('KN02'), 'first read');
        Row.Code := 'KN02L';
        Row.Insert();
        Commit();
        Params.Add('Key', 'KN02');
        Params.Add('Mode', 'Get');
        Card.OpenView();
        Results := Card.RunPageBackgroundTask(Codeunit::"BgCache Worker", Params, false);
        Card.Close();
        Results.Get('Read', Value);
        Assert.AreEqual('missing', Value, 'worker read');
    end;
}

codeunit 50201 "BgCache Neighbors Truncate"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Assert: Codeunit Assert;

    [Test]
    procedure TestGetMissing_TruncateCommit_WorkerGet()
    var
        Row: Record "BgCache Row";
        Card: TestPage "BgCache Card";
        Params: Dictionary of [Text, Text];
        Results: Dictionary of [Text, Text];
        Value: Text;
    begin
        Row.DeleteAll();
        Commit();
        Assert.IsFalse(Row.Get('KN03'), 'first read');
        Row.Code := 'KN03L';
        Row.Insert();
        Commit();
        Row.Reset();
        Row.Truncate();
        Commit();
        Params.Add('Key', 'KN03');
        Params.Add('Mode', 'Get');
        Card.OpenView();
        Results := Card.RunPageBackgroundTask(Codeunit::"BgCache Worker", Params, false);
        Card.Close();
        Results.Get('Read', Value);
        Assert.AreEqual('missing', Value, 'worker read');
    end;
}
