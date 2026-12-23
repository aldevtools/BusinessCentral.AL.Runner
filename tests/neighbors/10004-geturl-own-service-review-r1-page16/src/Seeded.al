codeunit 78660 "NS Seeded Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure SeededTenantPage16()
    var
        Url: Text;
    begin
        Url := GetUrl(ClientType::SOAP, CompanyName(), ObjectType::Page, 16);
        if not Url.EndsWith('/Page/Chart_of_Accounts') then
            Error('SOAP: %1', Url);
        Url := GetUrl(ClientType::ODataV4, CompanyName(), ObjectType::Page, 16);
        if not Url.EndsWith('/Chart_of_Accounts') then
            Error('ODataV4: %1', Url);
        Url := GetUrl(ClientType::Api, CompanyName(), ObjectType::Page, 16);
        if Url <> '' then
            Error('Api: %1', Url);
    end;
}
