// Round-2 review neighbors of the TableFilter table part (al-runner issue 10179): a number in form (an optional sign, then
// digits) never reaches the name prefix stage, a number too large for 64 bits keeps main's English text under
// GlobalLanguage 1031, and two tables of one name keep main's English text under 1031.
table 50430 "-5 Days"
{
    DataClassification = SystemMetadata;
    fields { field(1; "No."; Code[20]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 50431 "88888888888888888888 Big"
{
    DataClassification = SystemMetadata;
    fields { field(1; "No."; Code[20]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 50432 "NR2 Holder"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Flt; TableFilter) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 50435 "NR2 Neighbors"
{
    Subtype = Test;

    local procedure Ret(Value: Text): Text
    var
        H: Record "NR2 Holder";
        Ok: Boolean;
        Result: Text;
    begin
        ClearLastError();
        Ok := Evaluate(H.Flt, Value);
        // Yes or No in every language: Format of a Boolean follows GlobalLanguage.
        if Ok then
            Result := 'Yes'
        else
            Result := 'No';
        exit(Result + '|[' + Format(H.Flt) + ']|' + GetLastErrorText() + '|' + GetLastErrorCode());
    end;

    local procedure RetDeu(Value: Text): Text
    var
        Old: Integer;
        Got: Text;
    begin
        Old := GlobalLanguage();
        GlobalLanguage(1031);
        Got := Ret(Value);
        GlobalLanguage(Old);
        exit(Got);
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got [%1], want [%2]', Got, Want);
    end;

    local procedure HeadOnly(Value: Text): Text
    begin
        exit('No|[]|The value "' + Value + '" can''t be evaluated into type TableFilter.|Evaluate:MetadataNotFound');
    end;

    local procedure TableMinusOne(Value: Text): Text
    begin
        exit('No|[]|The value "' + Value + '" can''t be evaluated into type TableFilter. \      The metadata object Table -1 was not found.\      The application might be incompatible with the current compiler. Please unpublish the application that contains the application object Table -1 and republish it. \      Or, run a technical upgrade of the application database with the ''Force'' flag set.\    |Evaluate:MetadataNotFound');
    end;

    [Test]
    procedure SignedNumber_NoPrefix_KeepsMain()
    begin
        Check(Ret('-5: No.=A'), HeadOnly('-5: No.=A'));
    end;

    [Test]
    procedure SignedNumber_ExactName_KeepsMain()
    begin
        Check(Ret('-5 Days: No.=A'), 'Yes|[-5 Days: No.=A]||');
    end;

    [Test]
    procedure TooLargeNumber_NoPrefix_KeepsMain()
    begin
        Check(Ret('88888888888888888888: No.=A'), TableMinusOne('88888888888888888888: No.=A'));
    end;

    [Test]
    procedure TooLargeNumber_Deu_KeepsMainEnglish()
    begin
        Check(RetDeu('99999999999999999999: No.=A'), TableMinusOne('99999999999999999999: No.=A'));
    end;

    [Test]
    procedure TwoTablesOneName_Deu_KeepsMainEnglish()
    begin
        Check(RetDeu('NR2 Twin: No.=A'), TableMinusOne('NR2 Twin: No.=A'));
    end;
}
