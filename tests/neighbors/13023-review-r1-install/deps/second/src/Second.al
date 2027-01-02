table 88720 "RV Copy"
{
    fields
    {
        field(1; K; Code[10]) { }
        field(2; V; Text[30]) { }
    }
}

codeunit 88720 "RV Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        C: Record "RV Copy";
        Api: Codeunit "RV Api";
    begin
        C.K := 'A';
        C.V := CopyStr(Api.Parity(), 1, 30);
        C.Insert();
    end;
}
