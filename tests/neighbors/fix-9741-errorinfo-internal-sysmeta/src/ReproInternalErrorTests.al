codeunit 50120 "Repro Internal Error Tests"
{
    Subtype = Test;

    [Test]
    procedure SystemMetadataInternalErrorHasTheSameTextAsAPlainOne()
    var
        InternalError: Codeunit "Repro Internal Error";
        PlainText: Text;
        SystemMetadataText: Text;
    begin
        asserterror InternalError.RaisePlain();
        PlainText := GetLastErrorText();
        asserterror InternalError.RaiseSystemMetadata();
        SystemMetadataText := GetLastErrorText();

        // Both end in a correlation id of 36 characters that differs per raise; the rest must match.
        if (StrLen(SystemMetadataText) <> StrLen(PlainText)) or
           (CopyStr(SystemMetadataText, 1, StrLen(SystemMetadataText) - 36) <> CopyStr(PlainText, 1, StrLen(PlainText) - 36))
        then
            Error('Plain: <%1>. SystemMetadata: <%2>.', PlainText, SystemMetadataText);
    end;

    [Test]
    procedure SystemMetadataInternalErrorEndsInABareCorrelationId()
    var
        InternalError: Codeunit "Repro Internal Error";
        SystemMetadataText: Text;
    begin
        asserterror InternalError.RaiseSystemMetadata();
        SystemMetadataText := GetLastErrorText();

        if not IsBareGuid(CopyStr(SystemMetadataText, StrLen(SystemMetadataText) - 35)) then
            Error('The text does not end in a bare lower-case correlation id: <%1>.', SystemMetadataText);
    end;

    local procedure IsBareGuid(Candidate: Text): Boolean
    var
        Position: Integer;
        Character: Text[1];
    begin
        if StrLen(Candidate) <> 36 then
            exit(false);
        for Position := 1 to 36 do begin
            Character := CopyStr(Candidate, Position, 1);
            if Position in [9, 14, 19, 24] then begin
                if Character <> '-' then
                    exit(false);
            end else
                if StrPos('0123456789abcdef', Character) = 0 then
                    exit(false);
        end;
        exit(true);
    end;
}
