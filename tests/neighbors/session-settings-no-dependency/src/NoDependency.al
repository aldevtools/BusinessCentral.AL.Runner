// SessionSettings.Init in an app without dependencies in which nothing names table User Personalization. BC reads the row
// (corpus-pr3215:"LT SSI Tests"/SessionSettings_Init_GlobalLanguageOtherThanRow_ReadsTheRow); al-runner does not compile a table
// that nothing names and answers the running session, main and head alike.
codeunit 50110 "NB SN Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure GlobalLanguage_Without_The_Table()
    var
        SS: SessionSettings;
        Old: Integer;
    begin
        Old := GlobalLanguage();
        GlobalLanguage(1031);
        SS.Init();
        GlobalLanguage(Old);
        if SS.LanguageId() <> 1031 then
            Error('got %1', SS.LanguageId());
    end;
}
