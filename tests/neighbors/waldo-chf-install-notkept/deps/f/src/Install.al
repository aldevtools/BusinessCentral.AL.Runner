table 61860 "FP CHF TF"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Description; Text[250]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

// NavApp.IsInstalling is not kept: it still touches everything.
codeunit 61862 "FP CHF F Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Row: Record "FP CHF TF";
    begin
        Row."Code" := 'F';
        Row.Description := Format(NavApp.IsInstalling());
        Row.Insert();
    end;
}
