// The keys exist before every test codeunit (install code), as install codeunit 79389 of corpus PR 1749 sets them.
codeunit 98150 "N15 Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    begin
        IsolatedStorage.Set('NB00', 'v0', DataScope::Module);
        IsolatedStorage.Set('NB01', 'v0', DataScope::Company);
        IsolatedStorage.Set('NB02', 'v0', DataScope::Module);
        IsolatedStorage.Set('NB03', 'v0', DataScope::Company);
        IsolatedStorage.Set('NB04', 'v0', DataScope::Module);
        IsolatedStorage.Set('NB05', 'v0', DataScope::Company);
        IsolatedStorage.Set('NB06', 'v0', DataScope::User);
        IsolatedStorage.Set('NB07', 'v0', DataScope::CompanyAndUser);
        IsolatedStorage.Set('NB08', 'v0', DataScope::Company);
        IsolatedStorage.Set('NB09', 'v0', DataScope::Company);
        IsolatedStorage.Set('NB10', 'v0', DataScope::Company);
        IsolatedStorage.Set('NB11', 'v0', DataScope::Company);
        IsolatedStorage.Set('NB12', 'v0', DataScope::Company);
        IsolatedStorage.Set('NB13', 'v0', DataScope::Module);
        IsolatedStorage.Set('NB14', 'v0', DataScope::Company);
        IsolatedStorage.SetEncrypted('NB15', 'v0', DataScope::Module);
        IsolatedStorage.Set('NB16', 'v0', DataScope::Company);
        IsolatedStorage.Set('NB30', 'v0', DataScope::Company);
        IsolatedStorage.Set('NB31', 'v0', DataScope::Company);
        IsolatedStorage.Set('NB33', 'v0', DataScope::Company);
        IsolatedStorage.Set('NB34', 'v0', DataScope::Company);
        IsolatedStorage.Set('NB35', 'v0', DataScope::Company);
        IsolatedStorage.Set('NB36', 'v0', DataScope::Module);
        IsolatedStorage.Set('NB37', 'v0', DataScope::Company);
        IsolatedStorage.Set('NB38', 'v0', DataScope::Company);
        IsolatedStorage.Set('NB39', 'v0', DataScope::Company);
        IsolatedStorage.Set('NB40', 'v0', DataScope::Company);
        IsolatedStorage.Set('NB41', 'v0', DataScope::Company);
    end;
}
