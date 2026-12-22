dotnet
{
    assembly("System")
    {
        type("System.Net.Mail.MailAddress"; "FP MailAddrNk MA B") { }
    }
}

table 54250 "FP MailAddrNk TB"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; "Value"; Text[250]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

codeunit 54251 "FP MailAddrNk B Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Row: Record "FP MailAddrNk TB";
        Addr: DotNet "FP MailAddrNk MA B";
    begin
        Addr := Addr.MailAddress('john.doe@example.com');
        if Addr.GetHashCode() = Addr.GetHashCode() then
            Row.Value := 'same hash'
        else
            Row.Value := 'other hash';
        Row.Code := 'B';
        Row.Insert();
    end;
}
