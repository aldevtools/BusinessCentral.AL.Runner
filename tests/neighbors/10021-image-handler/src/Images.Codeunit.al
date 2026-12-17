// Image builders and the size call of the ImageHandler neighbors (not a test codeunit).
codeunit 72997 "NB10021 Images"
{
    // Writes the bytes given as hex digits into the Blob field.
    procedure Load(Hex: Text; var Holder: Record "NB10021 Holder" temporary)
    var
        OutStr: OutStream;
        B: Byte;
        I: Integer;
    begin
        Holder.Data.CreateOutStream(OutStr);
        for I := 1 to StrLen(Hex) div 2 do begin
            B := 16 * Digit(Hex[2 * I - 1]) + Digit(Hex[2 * I]);
            OutStr.Write(B);
        end;
    end;

    procedure Digit(C: Char): Integer
    begin
        exit(StrPos('0123456789ABCDEF', Format(C)) - 1);
    end;

    procedure Size(Data: Text): Text
    var
        Mgt: Codeunit "NB10021 Mgt";
        Holder: Record "NB10021 Holder" temporary;
        InStr: InStream;
        Width: Integer;
        Height: Integer;
    begin
        Load(Data, Holder);
        Holder.Data.CreateInStream(InStr);
        if not Mgt.GetImageSize(InStr, Width, Height) then
            exit('error ' + GetLastErrorCode());
        exit(Format(Width) + 'x' + Format(Height));
    end;

    procedure App0(): Text
    begin
        exit('FFD8FFE000104A46494600010100000100010000');
    end;

    procedure Bmp(Height: Text; HeaderSize: Text): Text
    begin
        exit('424D960000000000000036000000' + HeaderSize + '06000000' + Height + '01001800' + '00000000' + '0000000000000000000000000000000000000000');
    end;

    // A whole CopyStream of the stream into a row of its own.
    procedure CopyWhole(var InStr: InStream)
    var
        Holder: Record "NB10021 Holder" temporary;
        OutStr: OutStream;
    begin
        Holder.Data.CreateOutStream(OutStr);
        CopyStream(OutStr, InStr);
    end;

    // The stream of a row that holds the text (no line feed at the end).
    procedure TextStream(Txt: Text; var Holder: Record "NB10021 Holder" temporary; var InStr: InStream)
    var
        OutStr: OutStream;
    begin
        Holder.Data.CreateOutStream(OutStr);
        OutStr.WriteText(Txt);
        Holder.Data.CreateInStream(InStr);
    end;
}
