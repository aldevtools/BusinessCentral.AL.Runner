// Shapes the deleted assumption entries covered, now pinned by the corpus bump.
codeunit 58701 "PBCB Pin Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // A ReadFromYaml with the result used of a text no older pin reads (read-from-yaml-probed-shapes; pinned by
    // tests/al-language/json/JsonYamlRemaining.al).
    [Test]
    procedure Yaml_ResultUsed_BlockList()
    var
        JO: JsonObject;
    begin
        if not JO.ReadFromYaml('q:' + Chr10() + '  - a' + Chr10() + '  - b') then
            Error('no yaml');
    end;

    local procedure Chr10(): Text
    var
        C: Text[1];
    begin
        C[1] := 10;
        exit(C);
    end;

    // The memo a partner dependency app's login subscriber filled (partner-login-memo-kept; pinned by
    // tests/al-language/events/platform-triggers/P2LoginMemoTests.al).
    [Test]
    procedure PartnerLoginMemo_Read()
    var
        Memo: Codeunit "PBCB Partner Memo";
    begin
        if not Memo.RawInitialized() then
            Error('not filled');
        if Memo.RawFills() <> 1 then
            Error('fills %1', Memo.RawFills());
    end;
}
