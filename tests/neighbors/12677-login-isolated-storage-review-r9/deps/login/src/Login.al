/// A login that counts only once Company-Initialize wrote the company's row, which is after the publish of this app.
codeunit 88791 "LCR9 Final Data Login"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure CountsInACompany()
    var
        CompanyInformation: Record "Company Information";
    begin
        if not CompanyInformation.Get() then
            exit;
        if IsolatedStorage.Contains('Seen', DataScope::Module) then
            IsolatedStorage.Set('Again', '1', DataScope::Module)
        else
            IsolatedStorage.Set('Seen', '1', DataScope::Module);
    end;

    procedure LoggedInTwice(): Boolean
    begin
        exit(IsolatedStorage.Contains('Again', DataScope::Module));
    end;
}
