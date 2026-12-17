// The bodies of ScaleDown, SetQuality and GetImageSize of the System Application codeunit Image Handler Management, so
// the app needs no Microsoft dependency.
codeunit 72992 "NB10021 Mgt"
{
    var
        ImageQuality: Integer;

    [TryFunction]
    procedure ScaleDown(var SourceImageInStream: InStream; var ResizedImageOutStream: OutStream; NewWidth: Integer; NewHeight: Integer)
    var
        Handler: DotNet NB10021Handler;
    begin
        Handler := Handler.NB10021Handler(SourceImageInStream);

        if ImageQuality = 0 then
            ImageQuality := 90;

        if (Handler.Height <= NewHeight) and (Handler.Width <= NewWidth) then begin
            CopyStream(ResizedImageOutStream, SourceImageInStream);
            exit;
        end;

        CopyStream(ResizedImageOutStream, Handler.ResizeImage(NewWidth, NewHeight, ImageQuality));
    end;

    procedure SetQuality(NewImageQuality: Integer)
    begin
        ImageQuality := NewImageQuality;
    end;

    [TryFunction]
    procedure GetImageSize(ImageInStream: InStream; var Width: Integer; var Height: Integer)
    var
        Handler: DotNet NB10021Handler;
    begin
        Handler := Handler.NB10021Handler(ImageInStream);

        Width := Handler.Width;
        Height := Handler.Height;
    end;
}
