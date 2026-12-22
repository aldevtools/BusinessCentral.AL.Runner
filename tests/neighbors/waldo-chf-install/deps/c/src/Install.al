table 61830 "FP CHF TC"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Description; Text[100]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

codeunit 61832 "FP CHF C Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Row: Record "FP CHF TC";
    begin
        Row."Code" := 'C';
        if TryJson('missing.json') then
            Row.Description := 'found'
        else
            Row.Description := 'not found';
        Row.Insert();
    end;

    [TryFunction]
    local procedure TryJson(Name: Text)
    var
        Json: JsonObject;
    begin
        Json := NavApp.GetResourceAsJson(Name);
    end;
}
