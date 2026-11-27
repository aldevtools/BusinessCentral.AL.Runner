codeunit 50072 "NB ULS Tests"
{
    Subtype = Test;

    [Test]
    procedure SessionCompany_InstallCodeRead_MainKept()
    var
        Log: Record "NB ULS Log";
    begin
        Log.SetRange(Company, CompanyName());
        Log.FindFirst();
    end;
}
