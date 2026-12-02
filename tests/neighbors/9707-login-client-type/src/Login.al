// An own OnCompanyOpenCompleted subscriber stores what login code reads in a single-instance codeunit (no database write: the
// runner does not run a test that may read the writes of login code); a TryFunction each, so a refusal shows as a text.
codeunit 50201 "LC Login"
{
    SingleInstance = true;

    var
        TypeText: Text;
        PlainText: Text;
        CompanyText: Text;
        Raised: Integer;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure OnOpen()
    begin
        Raised += 1;
        TypeText := Run(1);
        PlainText := Run(2);
        CompanyText := Run(3);
    end;

    procedure Stored(No: Integer): Text
    begin
        case No of
            1:
                exit(TypeText);
            2:
                exit(PlainText);
            3:
                exit(CompanyText);
        end;
    end;

    procedure RaisedCount(): Integer
    begin
        exit(Raised);
    end;

    local procedure Run(No: Integer): Text
    var
        Value: Text;
    begin
        if TryRead(No, Value) then
            exit(Value);
        exit('ERROR ' + GetLastErrorText());
    end;

    [TryFunction]
    local procedure TryRead(No: Integer; var Value: Text)
    begin
        case No of
            1:
                Value := Format(CurrentClientType());
            2:
                Value := GetUrl(ClientType::Current);
            3:
                Value := GetUrl(ClientType::Current, CompanyName());
        end;
    end;
}

// Each test fails with what the login code stored, so the table shows the value.
codeunit 50202 "LC Tests"
{
    Subtype = Test;

    local procedure Show(No: Integer)
    var
        Login: Codeunit "LC Login";
    begin
        if Login.RaisedCount() = 0 then
            Error('LOGIN not raised');
        Error('LOGIN %1', Login.Stored(No));
    end;

    [Test] procedure LoginCurrentClientType() begin Show(1); end;
    [Test] procedure LoginGetUrlCurrent() begin Show(2); end;
    [Test] procedure LoginGetUrlCurrentCompany() begin Show(3); end;
}
