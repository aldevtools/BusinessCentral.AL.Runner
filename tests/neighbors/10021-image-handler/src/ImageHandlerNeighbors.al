// Neighbors of the ImageHandler server class, called through "NB10021 Mgt" (a copy of Image Handler Management) (al-runner issue 10021, corpus PR 1848). Images are made for this app: a
// 33-byte PNG of signature and header (6 x 3, RGB), the same with a palette, a GIF89a, a big-endian TIFF header and
// five other bytes.
codeunit 72990 "NB10021 Image Handler"
{
    Subtype = Test;

    var
        Images: Codeunit "NB10021 Images";

    local procedure Expect(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected %1, got %2', Expected, Actual);
    end;

    // Measured shape (ImageHandlerErrors.al:101, a PNG of signature and header): its size.
    [Test]
    procedure PngHeaderOnly_Size()
    begin
        Expect('6x3', Images.Size('89504E470D0A1A0A0000000D49484452000000060000000308020000003F63E9AC'));
    end;

    // Measured shape (ImageHandlerGetSize.al:336): bytes that are no image give 1 x 1.
    [Test]
    procedure PlainText_OneByOne()
    begin
        Expect('1x1', Images.Size('74657874206F6E6C79'));
    end;

    // Measured shape (ImageHandlerGetSize.al:361): an InStream never created.
    [Test]
    procedure NeverCreatedStream_NotInitialized()
    var
        Mgt: Codeunit "NB10021 Mgt";
        InStr: InStream;
        Width: Integer;
        Height: Integer;
    begin
        Expect('false', Format(Mgt.GetImageSize(InStr, Width, Height), 0, 9));
        Expect('NotInitialized', GetLastErrorCode());
    end;

    // Measured shape (ImageHandlerScale.al:137): within the limit the bytes are copied.
    [Test]
    procedure ScaleDown_WithinLimit_Copies()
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
        Expect('true', Format(Mgt.ScaleDown(InStr, OutStr, 6, 3), 0, 9));
        Expect('33', Format(Target.Data.Length()));
    end;

    // Measured shape (ImageHandlerScale.al:245): a limit of 0 raises ArgumentOutOfRange.
    [Test]
    procedure ScaleDown_ZeroLimit_Error()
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
        Expect('false', Format(Mgt.ScaleDown(InStr, OutStr, 0, 2), 0, 9));
        Expect('DotNetInvoke:ArgumentOutOfRange', GetLastErrorCode());
    end;

    // Measured shape (ImageHandlerScale.al:364): a quality of 101 raises ArgumentOutOfRange.
    [Test]
    procedure ScaleDown_Quality101_Error()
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
        Mgt.SetQuality(101);
        Expect('false', Format(Mgt.ScaleDown(InStr, OutStr, 3, 1), 0, 9));
        Expect('DotNetInvoke:ArgumentOutOfRange', GetLastErrorCode());
    end;

    // Served (ImageHandlerGetSize.al GetImageSize_Png_StreamNotAtStart): the constructor reads the whole content from a stream that was read from.
    [Test]
    procedure StreamNotAtStart_Size()
    var
        Handler: DotNet NB10021Handler;
        Holder: Record "NB10021 Holder" temporary;
        InStr: InStream;
        Skipped: Text[4];
    begin
        Images.Load('89504E470D0A1A0A0000000D49484452000000060000000308020000003F63E9AC', Holder);
        Holder.Data.CreateInStream(InStr);
        InStr.Read(Skipped, 4);
        Handler := Handler.NB10021Handler(InStr);
        Expect('6', Format(Handler.Width));
    end;

    // Served (ImageHandlerInputs.al GetImageSize_Jpeg_Part1/2): a JPEG of SOI alone, of SOI and the whole first segment, and a whole frame header.
    [Test]
    procedure Jpeg_SoiAlone_OneByOne()
    begin
        Expect('1x1', Images.Size('FFD8'));
    end;

    [Test]
    procedure Jpeg_FirstSegmentOnly_OneByOne()
    begin
        Expect('1x1', Images.Size(Images.App0()));
    end;

    [Test]
    procedure Jpeg_WholeFrameHeader_Size()
    begin
        Expect('6x3', Images.Size(Images.App0() + 'FFC0001108000300060301220002110103110' + '1'));
    end;

    // Served (ImageHandlerInputs.al GetImageSize_Gif_Part1/2): the screen descriptor gives the size, 13 bytes suffice.
    [Test]
    procedure Gif87a_ScreenDescriptorOnly_Size()
    begin
        Expect('6x3', Images.Size('47494638376106000300840000'));
    end;

    // Served (GetImageSize_Bmp_Part1): the 54 bytes of the headers, and a top-down bitmap (negative height).
    [Test]
    procedure Bmp_HeadersOnly_Size()
    begin
        Expect('6x3', Images.Size(Images.Bmp('03000000', '28000000')));
    end;

    [Test]
    procedure Bmp_TopDown_Size()
    begin
        Expect('6x3', Images.Size(Images.Bmp('FDFFFFFF', '28000000')));
    end;

    // Served (GetImageSize_Text_Part1/2): text with line feeds (a multi-line SVG).
    [Test]
    procedure TextWithLineFeeds_OneByOne()
    begin
        Expect('1x1', Images.Size('3C7376673E0A3C2F7376673E0A'));
    end;

}
