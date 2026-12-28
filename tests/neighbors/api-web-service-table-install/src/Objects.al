// Not measured: a read of Api Web Service in an install session. It keeps the answer of a table without a provider.
codeunit 50150 "NB AWS Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        ApiWebService: Record "Api Web Service";
    begin
        if ApiWebService.IsEmpty() then;
    end;
}

codeunit 50151 "NB AWS Install Tests"
{
    Subtype = Test;

    [Test]
    procedure AfterInstallRead()
    begin
    end;
}
