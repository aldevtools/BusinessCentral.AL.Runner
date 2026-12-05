// Neighbors of the ImageHandler server class (al-runner issue 10021, corpus PR 1848). Images are made for this app: a
// 33-byte PNG of signature and header (6 x 3, RGB), the same with a palette, a GIF89a, a big-endian TIFF header and
// five other bytes.
codeunit 72990 "NB10021 Image Handler"
{
    Subtype = Test;

    dotnet
    {
        assembly("Microsoft.Dynamics.Nav.ImageProcessing")
        {
            type("Microsoft.Dynamics.Nav.ImageProcessing.ImageHandler"; "NB10021Handler") { }
        }
    }

    local procedure Load(Data: Text; var TempBlob: Codeunit "Temp Blob")
    var
        Base64Convert: Codeunit "Base64 Convert";
        OutStr: OutStream;
    begin
        TempBlob.CreateOutStream(OutStr);
        if Data <> '' then
            Base64Convert.FromBase64(Data, OutStr);
    end;

    local procedure Size(Data: Text): Text
    var
        Mgt: Codeunit "Image Handler Management";
        TempBlob: Codeunit "Temp Blob";
        InStr: InStream;
        Width: Integer;
        Height: Integer;
    begin
        Load(Data, TempBlob);
        TempBlob.CreateInStream(InStr);
        if not Mgt.GetImageSize(InStr, Width, Height) then
            exit('error ' + GetLastErrorCode());
        exit(Format(Width) + 'x' + Format(Height));
    end;

    local procedure Expect(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected %1, got %2', Expected, Actual);
    end;

    // Measured shape (ImageHandlerErrors.al:101, a PNG of signature and header): its size.
    [Test]
    procedure PngHeaderOnly_Size()
    begin
        Expect('6x3', Size('iVBORw0KGgoAAAANSUhEUgAAAAYAAAADCAIAAAA/Y+ms'));
    end;

    // Measured shape (ImageHandlerGetSize.al:336): bytes that are no image give 1 x 1.
    [Test]
    procedure PlainText_OneByOne()
    begin
        Expect('1x1', Size('dGV4dCBvbmx5'));
    end;

    // Measured shape (ImageHandlerGetSize.al:361): an InStream never created.
    [Test]
    procedure NeverCreatedStream_NotInitialized()
    var
        Mgt: Codeunit "Image Handler Management";
        InStr: InStream;
        Width: Integer;
        Height: Integer;
    begin
        Expect('false', Format(Mgt.GetImageSize(InStr, Width, Height), 0, 2));
        Expect('NotInitialized', GetLastErrorCode());
    end;

    // Measured shape (ImageHandlerScale.al:137): within the limit the bytes are copied.
    [Test]
    procedure ScaleDown_WithinLimit_Copies()
    var
        Mgt: Codeunit "Image Handler Management";
        Source: Codeunit "Temp Blob";
        Target: Codeunit "Temp Blob";
        InStr: InStream;
        OutStr: OutStream;
    begin
        Load('iVBORw0KGgoAAAANSUhEUgAAAAYAAAADCAIAAAA/Y+ms', Source);
        Source.CreateInStream(InStr);
        Target.CreateOutStream(OutStr);
        Expect('true', Format(Mgt.ScaleDown(InStr, OutStr, 6, 3), 0, 2));
        Expect('33', Format(Target.Length()));
    end;

    // Measured shape (ImageHandlerScale.al:245): a limit of 0 raises ArgumentOutOfRange.
    [Test]
    procedure ScaleDown_ZeroLimit_Error()
    var
        Mgt: Codeunit "Image Handler Management";
        Source: Codeunit "Temp Blob";
        Target: Codeunit "Temp Blob";
        InStr: InStream;
        OutStr: OutStream;
    begin
        Load('iVBORw0KGgoAAAANSUhEUgAAAAYAAAADCAIAAAA/Y+ms', Source);
        Source.CreateInStream(InStr);
        Target.CreateOutStream(OutStr);
        Expect('false', Format(Mgt.ScaleDown(InStr, OutStr, 0, 2), 0, 2));
        Expect('DotNetInvoke:ArgumentOutOfRange', GetLastErrorCode());
    end;

    // Measured shape (ImageHandlerScale.al:364): a quality of 101 raises ArgumentOutOfRange.
    [Test]
    procedure ScaleDown_Quality101_Error()
    var
        Mgt: Codeunit "Image Handler Management";
        Source: Codeunit "Temp Blob";
        Target: Codeunit "Temp Blob";
        InStr: InStream;
        OutStr: OutStream;
    begin
        Load('iVBORw0KGgoAAAANSUhEUgAAAAYAAAADCAIAAAA/Y+ms', Source);
        Source.CreateInStream(InStr);
        Target.CreateOutStream(OutStr);
        Mgt.SetQuality(101);
        Expect('false', Format(Mgt.ScaleDown(InStr, OutStr, 3, 1), 0, 2));
        Expect('DotNetInvoke:ArgumentOutOfRange', GetLastErrorCode());
    end;

    // Refused: the bytes of a resized image are not measured.
    [Test]
    procedure ScaleDown_Resize_Refused()
    var
        Mgt: Codeunit "Image Handler Management";
        Source: Codeunit "Temp Blob";
        Target: Codeunit "Temp Blob";
        InStr: InStream;
        OutStr: OutStream;
    begin
        Load('iVBORw0KGgoAAAANSUhEUgAAAAYAAAADCAIAAAA/Y+ms', Source);
        Source.CreateInStream(InStr);
        Target.CreateOutStream(OutStr);
        Mgt.ScaleDown(InStr, OutStr, 3, 1);
    end;

    // Refused: a side and the quality both out of range.
    [Test]
    procedure Resize_SideAndQualityOutOfRange_Refused()
    var
        Handler: DotNet NB10021Handler;
        TempBlob: Codeunit "Temp Blob";
        InStr: InStream;
    begin
        Load('iVBORw0KGgoAAAANSUhEUgAAAAYAAAADCAIAAAA/Y+ms', TempBlob);
        TempBlob.CreateInStream(InStr);
        Handler := Handler.NB10021Handler(InStr);
        Handler.ResizeImage(0, 0, 0);
    end;

    // Refused: the position after the constructor on a stream that was read from is not measured.
    [Test]
    procedure StreamNotAtStart_Refused()
    var
        Handler: DotNet NB10021Handler;
        TempBlob: Codeunit "Temp Blob";
        InStr: InStream;
        Skipped: Text[4];
    begin
        Load('iVBORw0KGgoAAAANSUhEUgAAAAYAAAADCAIAAAA/Y+ms', TempBlob);
        TempBlob.CreateInStream(InStr);
        InStr.Read(Skipped, 4);
        Handler := Handler.NB10021Handler(InStr);
        Expect('6', Format(Handler.Width));
    end;

    // Refused: a cleared stream is not measured.
    [Test]
    procedure ClearedStream_Refused()
    var
        Handler: DotNet NB10021Handler;
        TempBlob: Codeunit "Temp Blob";
        InStr: InStream;
    begin
        Load('dGV4dCBvbmx5', TempBlob);
        TempBlob.CreateInStream(InStr);
        Clear(InStr);
        Handler := Handler.NB10021Handler(InStr);
    end;

    // Refused: header shapes the probe does not measure.
    [Test]
    procedure PalettePng_Refused()
    begin
        Size('iVBORw0KGgoAAAANSUhEUgAAAAYAAAADCAMAAACH347J');
    end;

    [Test]
    procedure Gif89a_Refused()
    begin
        Size('R0lGODlhBgADAIAAAAAAAAAAACwAAAAABgADAAACAkQBADs=');
    end;

    [Test]
    procedure BigEndianTiff_Refused()
    begin
        Size('TU0AKgAAAAgAAAAAAAAAAA==');
    end;

    [Test]
    procedure OtherBinaryBytes_Refused()
    begin
        Size('AQID+vs=');
    end;
}
