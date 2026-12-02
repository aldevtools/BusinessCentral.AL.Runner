// The reporter's repro of al-runner issue 9322 (temporary table Blob, 100 'A', ToBase64(InStream, true)) on the measured
// versions 27.5, 28.5 and 29.0: the line-break answer the unmeasured-major inheritance now reaches on 27 and 29.
table 69791 "VIN Holder"
{
    TableType = Temporary;
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Data; Blob) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

codeunit 69792 "VIN Line Breaks"
{
    Subtype = Test;

    [Test]
    procedure TemporaryTableBlobInStreamToBase64LineBreaks()
    var
        Holder: Record "VIN Holder";
        Converter: Codeunit "Base64 Convert";
        OutS: OutStream;
        InS: InStream;
        Result: Text;
    begin
        Holder.Data.CreateOutStream(OutS);
        OutS.WriteText(PadStr('', 100, 'A'));
        Holder.Data.CreateInStream(InS);
        Result := Converter.ToBase64(InS, true);
        Error('MEASURED instream: crlfAt=%1 length=%2', StrPos(Result, CRLF()), StrLen(Result));
    end;

    local procedure CRLF(): Text[2]
    var
        T: Text[2];
    begin
        T[1] := 13;
        T[2] := 10;
        exit(T);
    end;
}
