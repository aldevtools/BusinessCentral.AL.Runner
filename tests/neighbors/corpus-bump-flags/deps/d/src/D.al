// A dependency app whose Company Triggers subscriber writes a table: the install session of the app under test runs it
// (assumption install-company-triggers-all-apps), so a read of the table in the test session marks.
table 52960 "NF D Row"
{
    fields { field(1; Id; Integer) { } field(2; Note; Text[30]) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 52961 "NF D Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure CompanyOpen()
    var
        Row: Record "NF D Row";
    begin
        if not Row.Get(1) then begin
            Row.Id := 1;
            Row.Note := 'from D';
            Row.Insert();
        end;
    end;
}
