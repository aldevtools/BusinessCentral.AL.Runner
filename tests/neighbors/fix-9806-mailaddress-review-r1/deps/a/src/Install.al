// Review of PR 9812, round 1 (MED 1): a Company Triggers subscriber of a partner dependency app calls the MailAddress
// members of ADR-079 amendment 2 in its install session and then stops on a statement the runner refuses. The stop
// counts these calls as host calls, as on main.
dotnet
{
    assembly("System")
    {
        type("System.Net.Mail.MailAddress"; "FP MailAddr Stop MA") { }
    }
}

table 54260 "FP MailAddr Stop T"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; "Value"; Text[250]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

codeunit 54261 "FP MailAddr Stop Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Row: Record "FP MailAddr Stop T";
    begin
        Row.Code := 'INSTALL';
        Row.Insert();
    end;
}

codeunit 54262 "FP MailAddr Stop Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure OnOpen()
    var
        Row: Record "FP MailAddr Stop T";
        MailAddress: DotNet "FP MailAddr Stop MA";
    begin
        if Session.GetExecutionContext() <> ExecutionContext::Install then
            exit;
        MailAddress := MailAddress.MailAddress('john.doe@example.com');
        Row.Code := 'OPEN';
        Row.Value := MailAddress.Address;
        GlobalLanguage(-5);
        Row.Insert();
    end;
}
