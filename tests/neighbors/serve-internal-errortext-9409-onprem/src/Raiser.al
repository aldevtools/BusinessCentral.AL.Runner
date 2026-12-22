// Copy of the Raiser fixture of ErrorInfoInternalText.al (corpus PR 1666), used by GetLastErrorObjectInternal.al.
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
