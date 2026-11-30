// Review of al-runner PR 9816 (round 1): the readers of the two new assumption marks. A ListResources with a filter and a
// GetResourceAsJson that answers an object run through their entries; the list without a filter and the pinned errors
// keep main's clean result.
codeunit 61960 "FP CHF Review Tests"
{
    Subtype = Test;

    [Test]
    procedure ListWithFilterIsAssumed()
    var
        Names: List of [Text];
    begin
        Names := NavApp.ListResources('*.xml');
        if Names.Count() <> 2 then
            Error('count %1', Names.Count());
    end;

    [Test]
    procedure ListWithoutFilterIsMains()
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

    // The filter language measured by corpus PR 1757 ("LT NRS Resource Tests"): letter case counts, `?` is no wildcard,
    // an empty filter lists every name. Main matched without case, read `?` as one character and listed nothing for ''.
    [Test]
    procedure FilterComparesCase()
    var
        Names: List of [Text];
    begin
        Names := NavApp.ListResources('*.XML');
        if Names.Count() <> 0 then
            Error('count %1', Names.Count());
    end;

    [Test]
    procedure QuestionMarkIsNoWildcard()
    var
        Names: List of [Text];
    begin
        Names := NavApp.ListResources('evals/?.xml');
        if Names.Count() <> 0 then
            Error('count %1', Names.Count());
    end;

    [Test]
    procedure EmptyFilterListsAll()
    var
        Names: List of [Text];
    begin
        Names := NavApp.ListResources('');
        if Names.Count() <> 4 then
            Error('count %1', Names.Count());
    end;

    // A filter with no folder and no leading `*` finds a file in a folder on BC (`a.yaml` finds `nrs/a.yaml`); the rule
    // is not measured, so head refuses. Main listed nothing.
    [Test]
    procedure BareNameRefuses()
    var
        Names: List of [Text];
    begin
        Names := NavApp.ListResources('a.xml');
        if Names.Count() <> 1 then
            Error('count %1', Names.Count());
    end;
}
