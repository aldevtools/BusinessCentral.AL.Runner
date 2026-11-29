codeunit 50076 "NB WL Tests"
{
    Subtype = Test;

    local procedure AnswerIn(Kind: Text; Company: Text): Text
    var
        Log: Record "NB WL Log";
    begin
        Log.SetRange(Kind, Kind);
        Log.SetRange(Company, Company);
        if not Log.FindFirst() then
            exit('no log row');
        exit(Log.Answer);
    end;

    local procedure SessionRead(): Text
    var
        Subs: Codeunit "NB WL Subs";
    begin
        exit(Subs.ReadPinned());
    end;

    local procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('expected %1, got %2', Expected, Actual);
    end;

    [Test]
    procedure OtherCompany_CompanyOpenRead()
    begin
        Check(AnswerIn('company open', 'My Company'), SessionRead());
    end;

    [Test]
    procedure OtherCompany_InstallPerCompanyRead()
    begin
        Check(AnswerIn('install per company', 'My Company'), SessionRead());
    end;

    [Test]
    procedure SessionCompany_InstallPerCompanyRead()
    begin
        Check(AnswerIn('install per company', CompanyName()), SessionRead());
    end;

    [Test]
    procedure BlankCompany_InstallPerDatabaseRead()
    begin
        Check(AnswerIn('install per database', ''), SessionRead());
    end;

    [Test]
    procedure BlankCompany_InstallPerDatabaseRecordRef()
    begin
        Check(AnswerIn('install per database recordref', ''), 'rows=248,fields=16');
    end;

    [Test]
    procedure OtherCompany_InstallRangeFilterAndFindLast()
    var
        Subs: Codeunit "NB WL Subs";
    begin
        Check(AnswerIn('install per company filters', 'My Company'), Subs.ReadOtherShapes());
    end;

    [Test]
    procedure OtherCompany_TestSessionRead_Refused()
    var
        WindowsLanguage: Record "Windows Language";
    begin
        WindowsLanguage.ChangeCompany('My Company');
        if WindowsLanguage.FindFirst() then;
    end;
}
