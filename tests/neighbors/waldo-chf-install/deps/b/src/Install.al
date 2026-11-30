table 61820 "FP CHF TB"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Description; Text[100]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

codeunit 61822 "FP CHF B Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Row: Record "FP CHF TB";
    begin
        Row."Code" := 'B';
        Row.Description := NavApp.GetResourceAsText('note.txt');
        Row.Insert();
    end;
}
