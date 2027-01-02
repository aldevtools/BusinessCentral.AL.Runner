// SessionSettings.Init under a test runner whose TestIsolation is Function, in a codeunit without RequiredTestIsolation.
// Not measured in BC: main and the head answer the language of the running session.
codeunit 50110 "NB SF Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure GlobalLanguage_Other_Than_Row()
    var
        Pers: Record "User Personalization";
        SS: SessionSettings;
        Old: Integer;
    begin
        if not Pers.Get(UserSecurityId()) then begin
            Pers.Init();
            Pers."User SID" := UserSecurityId();
            Pers.Insert();
        end;
        Pers."Language ID" := 1033;
        Pers.Modify();
        Old := GlobalLanguage();
        GlobalLanguage(1031);
        SS.Init();
        GlobalLanguage(Old);
        if SS.LanguageId() <> 1031 then
            Error('got %1', SS.LanguageId());
    end;
}
