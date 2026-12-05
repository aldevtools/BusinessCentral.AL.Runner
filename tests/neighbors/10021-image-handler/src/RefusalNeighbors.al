// The refusals of the ImageHandler server class that a served shape runs before (corpus PR 1848 image sizes). Their own
// codeunit: a refused test flags every test that runs after it in the same codeunit, so they run apart from the served ones.
codeunit 72996 "NB10021 Refusals"
{
    Subtype = Test;

    // Writes the bytes given as hex digits into the Blob field.
    local procedure Load(Hex: Text; var Holder: Record "NB10021 Holder" temporary)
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

    local procedure Digit(C: Char): Integer
    begin
        exit(StrPos('0123456789ABCDEF', Format(C)) - 1);
    end;

    // Refused: the bytes of a resized image are not measured.
    [Test]
    procedure ScaleDown_Resize_Refused()
    var
        Mgt: Codeunit "NB10021 Mgt";
        Source: Record "NB10021 Holder" temporary;
        Target: Record "NB10021 Holder" temporary;
        InStr: InStream;
        OutStr: OutStream;
    begin
        Load('89504E470D0A1A0A0000000D49484452000000060000000308020000003F63E9AC', Source);
        Source.Data.CreateInStream(InStr);
        Target.Data.CreateOutStream(OutStr);
        Mgt.ScaleDown(InStr, OutStr, 3, 1);
    end;

    // Refused: a side and the quality both out of range.
    [Test]
    procedure Resize_SideAndQualityOutOfRange_Refused()
    var
        Handler: DotNet NB10021Handler;
        Holder: Record "NB10021 Holder" temporary;
        InStr: InStream;
    begin
        Load('89504E470D0A1A0A0000000D49484452000000060000000308020000003F63E9AC', Holder);
        Holder.Data.CreateInStream(InStr);
        Handler := Handler.NB10021Handler(InStr);
        Handler.ResizeImage(0, 0, 0);
    end;
}
