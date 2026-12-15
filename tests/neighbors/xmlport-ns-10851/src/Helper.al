codeunit 74781 "LT XNS Helper"
{
    // local object: exports a port into a stream and reads the text back, imports a text, both with the error text kept
    procedure TryExportRaw(XmlPortId: Integer; Enc: TextEncoding): Text
    var
        Result: Text;
    begin
        ClearLastError();
        if DoExportRaw(XmlPortId, Enc, Result) then
            exit(Result);
        exit('error:' + GetLastErrorText() + '|' + GetLastErrorCode());
    end;

    [TryFunction]
    local procedure DoExportRaw(XmlPortId: Integer; Enc: TextEncoding; var Result: Text)
    var
        TempBlob: Record "XNS Blob" temporary;
        OutS: OutStream;
        InS: InStream;
        Big: BigText;
    begin
        TempBlob.B.CreateOutStream(OutS);
        Xmlport.Export(XmlPortId, OutS);
        TempBlob.B.CreateInStream(InS, Enc);
        Big.Read(InS);
        if Big.Length() > 0 then
            Big.GetSubText(Result, 1, Big.Length());
    end;

    procedure TryImport(XmlPortId: Integer; Content: Text; Enc: TextEncoding): Text
    begin
        ClearLastError();
        if DoImport(XmlPortId, Content, Enc) then
            exit('ok');
        exit('error:' + GetLastErrorText() + '|' + GetLastErrorCode());
    end;

    [TryFunction]
    local procedure DoImport(XmlPortId: Integer; Content: Text; Enc: TextEncoding)
    var
        TempBlob: Record "XNS Blob" temporary;
        OutS: OutStream;
        InS: InStream;
    begin
        TempBlob.B.CreateOutStream(OutS, Enc);
        OutS.WriteText(Content);
        TempBlob.B.CreateInStream(InS, Enc);
        Xmlport.Import(XmlPortId, InS);
    end;

    procedure WithoutDeclarations(Doc: Text): Text
    var
        Start: Integer;
        Quote: Integer;
        Close: Integer;
        Rest: Text;
    begin
        // the document without its ` xmlns:prefix="uri"` declarations
        Start := StrPos(Doc, ' xmlns:');
        while Start > 0 do begin
            Rest := CopyStr(Doc, Start);
            Quote := StrPos(Rest, '"');
            Close := StrPos(CopyStr(Rest, Quote + 1), '"');
            Doc := CopyStr(Doc, 1, Start - 1) + CopyStr(Rest, Quote + Close + 1);
            Start := StrPos(Doc, ' xmlns:');
        end;
        exit(Doc);
    end;
}
