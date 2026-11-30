// Review of al-runner PR 9816 (rounds 1 and 2): the readers of the two new assumption marks. A ListResources without a
// filter and a GetResourceAsJson that answers an object run through their entries; the filtered list (its match rule is
// al-runner issue 9823) and the pinned errors keep main's clean result.
codeunit 61960 "FP CHF Review Tests"
{
    Subtype = Test;

    [Test]
    procedure ListWithFilterIsMains()
    var
        Names: List of [Text];
    begin
        Names := NavApp.ListResources('*.xml');
        if Names.Count() <> 2 then
            Error('count %1', Names.Count());
    end;

    [Test]
    procedure ListWithoutFilterIsAssumed()
    var
        Names: List of [Text];
    begin
        Names := NavApp.ListResources();
        if Names.Count() = 0 then
            Error('no resources');
    end;

    [Test]
    procedure JsonObjectIsAssumed()
    var
        Json: JsonObject;
        Token: JsonToken;
    begin
        Json := NavApp.GetResourceAsJson('evals/suite.json');
        Json.Get('count', Token);
        if Token.AsValue().AsInteger() <> 2 then
            Error('count %1', Token.AsValue().AsInteger());
    end;

    [Test]
    procedure JsonNotJsonIsMains()
    var
        Json: JsonObject;
    begin
        asserterror Json := NavApp.GetResourceAsJson('note.txt');
        if GetLastErrorCode() <> 'InvalidJsonData' then
            Error('code %1', GetLastErrorCode());
    end;

    [Test]
    procedure JsonMissingIsMains()
    var
        Json: JsonObject;
    begin
        asserterror Json := NavApp.GetResourceAsJson('missing.json');
    end;
}
