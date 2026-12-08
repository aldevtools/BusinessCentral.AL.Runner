// B1, the same fact for arrays: a builtin that takes an array by value and writes it in place gives it its marks.
codeunit 53185 "RR3 Array Tests"
{
    Subtype = Test;

    local procedure Open(var R: Record "RR3 Row")
    begin
        R.ChangeCompany('My Company');
        R.Get('M');
    end;

    // HttpHeaders.GetValues writes the marked header values into the caller's array.
    [Test]
    procedure Reach_HttpHeadersGetValuesFromMarked_Jump()
    var
        R: Record "RR3 Row";
        Headers: HttpHeaders;
        Request: HttpRequestMessage;
        Values: array[2] of Text;
    begin
        Open(R);
        Request.GetHeaders(Headers);
        Headers.Add('X-Probe', R.V);
        Headers.GetValues('X-Probe', Values);
        if Values[1] <> '' then
            exit;
    end;
}
