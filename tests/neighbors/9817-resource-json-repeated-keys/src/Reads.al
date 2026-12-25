codeunit 78640 "NB RJ Reads"
{
    procedure Read(Name: Text) Result: Text
    begin
        NavApp.GetResourceAsJson(Name).WriteTo(Result);
    end;

    procedure ReadUtf8(Name: Text) Result: Text
    begin
        NavApp.GetResourceAsJson(Name, TextEncoding::UTF8).WriteTo(Result);
    end;

    procedure ReadWindows(Name: Text) Result: Text
    begin
        NavApp.GetResourceAsJson(Name, TextEncoding::Windows).WriteTo(Result);
    end;

    procedure ReadFromText(JsonText: Text) Result: Text
    var
        Json: JsonObject;
    begin
        Json.ReadFrom(JsonText);
        Json.WriteTo(Result);
    end;

    procedure ReadError(Name: Text): Text
    var
        Json: JsonObject;
    begin
        if TryRead(Name, Json) then
            exit('no error');
        exit(GetLastErrorCode() + '|' + GetLastErrorText());
    end;

    procedure ReadErrorUtf8(Name: Text): Text
    var
        Json: JsonObject;
    begin
        if TryReadUtf8(Name, Json) then
            exit('no error');
        exit(GetLastErrorCode() + '|' + GetLastErrorText());
    end;

    procedure Equal(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('expected %1, got %2', Expected, Actual);
    end;

    [TryFunction]
    local procedure TryRead(Name: Text; var Json: JsonObject)
    begin
        Json := NavApp.GetResourceAsJson(Name);
    end;

    [TryFunction]
    local procedure TryReadUtf8(Name: Text; var Json: JsonObject)
    begin
        Json := NavApp.GetResourceAsJson(Name, TextEncoding::UTF8);
    end;
}
