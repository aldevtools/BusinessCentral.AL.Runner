codeunit 50100 "Repro Internal Error"
{
    procedure RaisePlain()
    var
        PlainErrorInfo: ErrorInfo;
    begin
        PlainErrorInfo.Message('Reference internal error');
        PlainErrorInfo.ErrorType(ErrorType::Internal);
        Error(PlainErrorInfo);
    end;

    procedure RaiseSystemMetadata()
    var
        SystemMetadataErrorInfo: ErrorInfo;
    begin
        SystemMetadataErrorInfo.Message('The parameter must carry a temporary record.');
        SystemMetadataErrorInfo.DataClassification(DataClassification::SystemMetadata);
        SystemMetadataErrorInfo.ErrorType(ErrorType::Internal);
        Error(SystemMetadataErrorInfo);
    end;
}
