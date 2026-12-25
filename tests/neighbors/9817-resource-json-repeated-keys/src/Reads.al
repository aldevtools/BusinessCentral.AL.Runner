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

    procedure ReadUtf16(Name: Text) Result: Text
    begin
        NavApp.GetResourceAsJson(Name, TextEncoding::UTF16).WriteTo(Result);
    end;

    procedure ReadError(Name: Text): Text
    var
        Json: JsonObject;
    begin
        if TryRead(Name, Json) then
            exit('no error');
        exit(LastError());
    end;

    procedure ReadErrorUtf8(Name: Text): Text
    var
        Json: JsonObject;
    begin
        if TryReadUtf8(Name, Json) then
            exit('no error');
        exit(LastError());
    end;

    procedure ReadErrorUtf16(Name: Text): Text
    var
        Json: JsonObject;
    begin
        if TryReadUtf16(Name, Json) then
            exit('no error');
        exit(LastError());
    end;

    procedure ReadErrorWindows(Name: Text): Text
    var
        Json: JsonObject;
    begin
        if TryReadWindows(Name, Json) then
            exit('no error');
        exit(LastError());
    end;

    procedure ReadFromText(JsonText: Text) Result: Text
    var
        Json: JsonObject;
    begin
        Json.ReadFrom(JsonText);
        Json.WriteTo(Result);
    end;

    procedure ReadFromTextError(JsonText: Text): Text
    var
        Json: JsonObject;
    begin
        asserterror Json.ReadFrom(JsonText);
        exit(LastError());
    end;

    procedure ReadTokenFromText(JsonText: Text) Result: Text
    var
        Token: JsonToken;
    begin
        Token.ReadFrom(JsonText);
        Token.WriteTo(Result);
    end;

    procedure ReadFromStream(Name: Text) Result: Text
    var
        Json: JsonObject;
        Source: InStream;
    begin
        NavApp.GetResource(Name, Source, TextEncoding::UTF8);
        Json.ReadFrom(Source);
        Json.WriteTo(Result);
    end;

    procedure Equal(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('expected %1, got %2', Expected, Actual);
    end;

    local procedure LastError(): Text
    begin
        exit(GetLastErrorCode() + '|' + GetLastErrorText());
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

    [TryFunction]
    local procedure TryReadUtf16(Name: Text; var Json: JsonObject)
    begin
        Json := NavApp.GetResourceAsJson(Name, TextEncoding::UTF16);
    end;

    [TryFunction]
    local procedure TryReadWindows(Name: Text; var Json: JsonObject)
    begin
        Json := NavApp.GetResourceAsJson(Name, TextEncoding::Windows);
    end;
}
