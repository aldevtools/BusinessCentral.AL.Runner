// The refusals of the ImageHandler server class and its image inputs (corpus PR 1848 and 1978 image sizes). Their own
// codeunit: a refused test flags every test that runs after it in the same codeunit, so they run apart from the served ones.
codeunit 72996 "NB10021 Refusals"
{
    Subtype = Test;

    var
        Images: Codeunit "NB10021 Images";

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
        Images.Load('89504E470D0A1A0A0000000D49484452000000060000000308020000003F63E9AC', Source);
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
        Images.Load('89504E470D0A1A0A0000000D49484452000000060000000308020000003F63E9AC', Holder);
        Holder.Data.CreateInStream(InStr);
        Handler := Handler.NB10021Handler(InStr);
        Handler.ResizeImage(0, 0, 0);
    end;

    // Refused: a cleared stream is not measured.
    [Test]
    procedure ClearedStream_Refused()
    var
        Handler: DotNet NB10021Handler;
        Holder: Record "NB10021 Holder" temporary;
        InStr: InStream;
    begin
        Images.Load('74657874206F6E6C79', Holder);
        Holder.Data.CreateInStream(InStr);
        Clear(InStr);
        Handler := Handler.NB10021Handler(InStr);
    end;

    // Refused: header shapes the probe does not measure.
    [Test]
    procedure PalettePng_Refused()
    begin
        Images.Size('89504E470D0A1A0A0000000D494844520000000600000003080300000087DF8EC9');
    end;

    [Test]
    procedure Gif89a_Refused()
    begin
        Images.Size('474946383961060003008000000000000000002C00000000060003000002024401003B');
    end;

    [Test]
    procedure BigEndianTiff_Refused()
    begin
        Images.Size('4D4D002A000000080000000000000000');
    end;

    [Test]
    procedure OtherBinaryBytes_Refused()
    begin
        Images.Size('010203FAFB');
    end;

    // Refused: a JPEG cut at another place of the frame header than the probe cut.
    [Test]
    procedure Jpeg_CutInFrameElsewhere_Refused()
    begin
        Images.Size(Images.App0() + 'FFC0001108');
    end;

    // Refused: signatures that gave 1 x 1 or a misread size on the Linux host that measured them (Windows nightly check open).
    [Test]
    procedure LittleEndianTiff_Refused()
    begin
        Images.Size('49492A0008000000');
    end;

    [Test]
    procedure Ico_Refused()
    begin
        Images.Size('000001000100');
    end;

    [Test]
    procedure WebP_Refused()
    begin
        Images.Size('524946461000000057454250');
    end;

    [Test]
    procedure Os2CoreBmp_Refused()
    begin
        Images.Size(Images.Bmp('04000000', '0C000000'));
    end;

    // Refused: binary PBM, text with a byte beyond printable ASCII.
    [Test]
    procedure BinaryPbm_Refused()
    begin
        Images.Size('500A3420320AA050');
    end;
}
