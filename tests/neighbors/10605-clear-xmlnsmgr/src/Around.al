// AddNamespace('xmlns', ...) in code around the tests: an install and the company open. Main declares the prefix there and the
// code goes on; that answer stays.

table 61209 "CXM Around"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
    }
    keys
    {
        key(PK; "Code") { Clustered = true; }
    }
}

codeunit 61210 "CXM Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Around: Record "CXM Around";
        Declare: Codeunit "CXM Declare";
    begin
        Declare.Declare();
        Around.Code := 'INSTALL';
        if Around.Insert() then;
    end;
}

codeunit 61211 "CXM Company Open"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure DeclareOnOpen()
    var
        Around: Record "CXM Around";
        Declare: Codeunit "CXM Declare";
    begin
        Declare.Declare();
        Around.Code := 'OPEN';
        if Around.Insert() then;
    end;
}

codeunit 61215 "CXM Around Tests"
{
    Subtype = Test;

    [Test]
    procedure InstallGoesOn()
    var
        Around: Record "CXM Around";
    begin
        Around.Get('INSTALL');
    end;

    [Test]
    procedure CompanyOpenGoesOn()
    var
        Around: Record "CXM Around";
    begin
        Around.Get('OPEN');
    end;
}
