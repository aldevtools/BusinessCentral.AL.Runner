table 50200 "LC Row"
{
    fields { field(1; "No."; Code[20]) { } field(2; Value; Text[250]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}

// An own OnCompanyOpenCompleted subscriber stores what login code reads, in a table a test reads (a TryFunction each, so a
// refusal shows as a row).
codeunit 50201 "LC Login"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure OnOpen()
    begin
        Put('1', TryType());
        Put('2', TryPlain());
        Put('3', TryCompany());
    end;

    local procedure Put(No: Code[20]; Text: Text)
    var
        Row: Record "LC Row";
    begin
        Row."No." := No;
        Row.Value := CopyStr(Text, 1, 250);
        if not Row.Insert() then
            Row.Modify();
    end;

    local procedure TryType(): Text
    var
        Value: Text;
    begin
        if TryTypeFunction(Value) then
            exit(Value);
        exit('ERROR ' + GetLastErrorText());
    end;

    local procedure TryPlain(): Text
    var
        Value: Text;
    begin
        if TryPlainFunction(Value) then
            exit(Value);
        exit('ERROR ' + GetLastErrorText());
    end;

    local procedure TryCompany(): Text
    var
        Value: Text;
    begin
        if TryCompanyFunction(Value) then
            exit(Value);
        exit('ERROR ' + GetLastErrorText());
    end;

    [TryFunction]
    local procedure TryTypeFunction(var Value: Text)
    begin
        Value := Format(CurrentClientType());
    end;

    [TryFunction]
    local procedure TryPlainFunction(var Value: Text)
    begin
        Value := GetUrl(ClientType::Current);
    end;

    [TryFunction]
    local procedure TryCompanyFunction(var Value: Text)
    begin
        Value := GetUrl(ClientType::Current, CompanyName());
    end;
}

// Each test fails with the row the login code stored, so the table shows the value.
codeunit 50202 "LC Tests"
{
    Subtype = Test;

    local procedure Show(No: Code[20])
    var
        Row: Record "LC Row";
    begin
        if not Row.Get(No) then
            Error('LOGIN row %1 missing', No);
        Error('LOGIN %1', Row.Value);
    end;

    [Test] procedure LoginCurrentClientType() begin Show('1'); end;
    [Test] procedure LoginGetUrlCurrent() begin Show('2'); end;
    [Test] procedure LoginGetUrlCurrentCompany() begin Show('3'); end;
}
