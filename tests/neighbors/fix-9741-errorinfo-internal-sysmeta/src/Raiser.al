// Copy of codeunit 77401 of corpus tests/al-language/errors/errorinfo/ErrorInfoInternalText.al (merged corpus PR 1666).
codeunit 77401 "LT EIT Raiser"
{
    // Raises the ErrorInfo given to SetInfo when it runs (Codeunit.Run form of the probe).
    var
        Info: ErrorInfo;

    trigger OnRun()
    begin
        Error(Info);
    end;

    procedure SetInfo(NewInfo: ErrorInfo)
    begin
        Info := NewInfo;
    end;
}
