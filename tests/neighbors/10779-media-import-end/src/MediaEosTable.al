codeunit 97761 "REC MediaEos Type Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Row: Record "REC MediaEos Row";
        Src: Record "REC MediaEos Row";
        Old: Record "REC MediaEos Row";
        Cut: Record "REC MediaEos Row";
        Assert: Codeunit Assert;

#if not BC29PLUS
    [Test]
    procedure Nl_PngLo_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('image/png', false, 'ret=null err=ImageLoadError:Argument/The media object could not be loaded because it is not a valid '
            + 'image type, such as JPEG, GIF, or PNG. | field hasvalue=0 id=null');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Nl_PngUp_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('IMAGE/PNG', false, 'ret=null err=ImageLoadError:Argument/The media object could not be loaded because it is not a valid '
            + 'image type, such as JPEG, GIF, or PNG. | field hasvalue=0 id=null');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Nl_PngMx_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('Image/Png', false, 'ret=null err=ImageLoadError:Argument/The media object could not be loaded because it is not a valid '
            + 'image type, such as JPEG, GIF, or PNG. | field hasvalue=0 id=null');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Nl_JpegLo_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('image/jpeg', false, 'ret=null err=ImageLoadError:Argument/The media object could not be loaded because it is not a valid '
            + 'image type, such as JPEG, GIF, or PNG. | field hasvalue=0 id=null');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Nl_JpegUp_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('IMAGE/JPEG', false, 'ret=null err=ImageLoadError:Argument/The media object could not be loaded because it is not a valid '
            + 'image type, such as JPEG, GIF, or PNG. | field hasvalue=0 id=null');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Nl_JpegMx_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('Image/Jpeg', false, 'ret=null err=ImageLoadError:Argument/The media object could not be loaded because it is not a valid '
            + 'image type, such as JPEG, GIF, or PNG. | field hasvalue=0 id=null');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Nl_JpgLo_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('image/jpg', false, 'ret=null err=ImageLoadError:Argument/The media object could not be loaded because it is not a valid '
            + 'image type, such as JPEG, GIF, or PNG. | field hasvalue=0 id=null');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Nl_JpgUp_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('IMAGE/JPG', false, 'ret=null err=ImageLoadError:Argument/The media object could not be loaded because it is not a valid '
            + 'image type, such as JPEG, GIF, or PNG. | field hasvalue=0 id=null');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Nl_JpgMx_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('Image/Jpg', false, 'ret=null err=ImageLoadError:Argument/The media object could not be loaded because it is not a valid '
            + 'image type, such as JPEG, GIF, or PNG. | field hasvalue=0 id=null');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Nl_GifLo_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('image/gif', false, 'ret=null err=ImageLoadError:Argument/The media object could not be loaded because it is not a valid '
            + 'image type, such as JPEG, GIF, or PNG. | field hasvalue=0 id=null');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Nl_GifUp_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('IMAGE/GIF', false, 'ret=null err=ImageLoadError:Argument/The media object could not be loaded because it is not a valid '
            + 'image type, such as JPEG, GIF, or PNG. | field hasvalue=0 id=null');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Nl_GifMx_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('Image/Gif', false, 'ret=null err=ImageLoadError:Argument/The media object could not be loaded because it is not a valid '
            + 'image type, such as JPEG, GIF, or PNG. | field hasvalue=0 id=null');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Nl_BmpLo_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('image/bmp', false, 'ret=null err=ImageLoadError:Argument/The media object could not be loaded because it is not a valid '
            + 'image type, such as JPEG, GIF, or PNG. | field hasvalue=0 id=null');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Nl_BmpUp_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('IMAGE/BMP', false, 'ret=null err=ImageLoadError:Argument/The media object could not be loaded because it is not a valid '
            + 'image type, such as JPEG, GIF, or PNG. | field hasvalue=0 id=null');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Nl_BmpMx_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('Image/Bmp', false, 'ret=null err=ImageLoadError:Argument/The media object could not be loaded because it is not a valid '
            + 'image type, such as JPEG, GIF, or PNG. | field hasvalue=0 id=null');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Nl_TiffLo_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('image/tiff', false, 'ret=null err=ImageLoadError:Argument/The media object could not be loaded because it is not a valid '
            + 'image type, such as JPEG, GIF, or PNG. | field hasvalue=0 id=null');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Nl_TiffUp_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('IMAGE/TIFF', false, 'ret=null err=ImageLoadError:Argument/The media object could not be loaded because it is not a valid '
            + 'image type, such as JPEG, GIF, or PNG. | field hasvalue=0 id=null');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Nl_TiffMx_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('Image/Tiff', false, 'ret=null err=ImageLoadError:Argument/The media object could not be loaded because it is not a valid '
            + 'image type, such as JPEG, GIF, or PNG. | field hasvalue=0 id=null');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Nl_WebpLo_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('image/webp', false, 'ret=null err=ImageLoadError:Argument/The media object could not be loaded because it is not a valid '
            + 'image type, such as JPEG, GIF, or PNG. | field hasvalue=0 id=null');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Nl_WebpUp_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('IMAGE/WEBP', false, 'ret=null err=ImageLoadError:Argument/The media object could not be loaded because it is not a valid '
            + 'image type, such as JPEG, GIF, or PNG. | field hasvalue=0 id=null');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Nl_WebpMx_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('Image/Webp', false, 'ret=null err=ImageLoadError:Argument/The media object could not be loaded because it is not a valid '
            + 'image type, such as JPEG, GIF, or PNG. | field hasvalue=0 id=null');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Nl_IconLo_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('image/x-icon', false, 'ret=null err=ImageLoadError:Argument/The media object could not be loaded because it is not a valid '
            + 'image type, such as JPEG, GIF, or PNG. | field hasvalue=0 id=null');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Nl_IconUp_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('IMAGE/X-ICON', false, 'ret=null err=ImageLoadError:Argument/The media object could not be loaded because it is not a valid '
            + 'image type, such as JPEG, GIF, or PNG. | field hasvalue=0 id=null');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Nl_IconMx_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('Image/X-icon', false, 'ret=null err=ImageLoadError:Argument/The media object could not be loaded because it is not a valid '
            + 'image type, such as JPEG, GIF, or PNG. | field hasvalue=0 id=null');
    end;
#endif

    [Test]
    procedure Nl_SvgLo_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('image/svg+xml', false, 'ret=field-id err=/ | field hasvalue=1 id=field-id (size=0,text=,mime=image/svg+xml,desc=new)');
    end;

#if not BC29PLUS
    [Test]
    procedure Nl_SvgUp_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('IMAGE/SVG+XML', false, 'ret=null err=ImageLoadError:Argument/The media object could not be loaded because it is not a valid '
            + 'image type, such as JPEG, GIF, or PNG. | field hasvalue=0 id=null');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Nl_SvgMx_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('Image/Svg+xml', false, 'ret=null err=ImageLoadError:Argument/The media object could not be loaded because it is not a valid '
            + 'image type, such as JPEG, GIF, or PNG. | field hasvalue=0 id=null');
    end;
#endif

    [Test]
    procedure Nl_DocxLo_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('application/vnd.openxmlformats-officedocument.wordprocessingml.document', false, 'ret=null err=MediaUnsupportedFormat/Microsoft Office document cannot be imported. File header is cor'
            + 'rupt (MIME type: application/vnd.openxmlformats-officedocument.wordprocessingml.document. | field ha'
            + 'svalue=0 id=null');
    end;

    [Test]
    procedure Nl_DocxUp_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('APPLICATION/VND.OPENXMLFORMATS-OFFICEDOCUMENT.WORDPROCESSINGML.DOCUMENT', false, 'ret=null err=MediaUnsupportedFormat/Microsoft Office document cannot be imported. File header is cor'
            + 'rupt (MIME type: APPLICATION/VND.OPENXMLFORMATS-OFFICEDOCUMENT.WORDPROCESSINGML.DOCUMENT. | field ha'
            + 'svalue=0 id=null');
    end;

    [Test]
    procedure Nl_DocxMx_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('Application/Vnd.openxmlformats-officedocument.wordprocessingml.document', false, 'ret=null err=MediaUnsupportedFormat/Microsoft Office document cannot be imported. File header is cor'
            + 'rupt (MIME type: Application/Vnd.openxmlformats-officedocument.wordprocessingml.document. | field ha'
            + 'svalue=0 id=null');
    end;

    [Test]
    procedure Nl_DotxLo_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('application/vnd.openxmlformats-officedocument.wordprocessingml.template', false, 'ret=null err=MediaUnsupportedFormat/Microsoft Office document cannot be imported. File header is cor'
            + 'rupt (MIME type: application/vnd.openxmlformats-officedocument.wordprocessingml.template. | field ha'
            + 'svalue=0 id=null');
    end;

    [Test]
    procedure Nl_DotxUp_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('APPLICATION/VND.OPENXMLFORMATS-OFFICEDOCUMENT.WORDPROCESSINGML.TEMPLATE', false, 'ret=null err=MediaUnsupportedFormat/Microsoft Office document cannot be imported. File header is cor'
            + 'rupt (MIME type: APPLICATION/VND.OPENXMLFORMATS-OFFICEDOCUMENT.WORDPROCESSINGML.TEMPLATE. | field ha'
            + 'svalue=0 id=null');
    end;

    [Test]
    procedure Nl_DotxMx_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('Application/Vnd.openxmlformats-officedocument.wordprocessingml.template', false, 'ret=null err=MediaUnsupportedFormat/Microsoft Office document cannot be imported. File header is cor'
            + 'rupt (MIME type: Application/Vnd.openxmlformats-officedocument.wordprocessingml.template. | field ha'
            + 'svalue=0 id=null');
    end;

    [Test]
    procedure Nl_DocmLo_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('application/vnd.ms-word.document.macroenabled.12', false, 'ret=null err=MediaUnsupportedFormat/Microsoft Office document cannot be imported. File header is cor'
            + 'rupt (MIME type: application/vnd.ms-word.document.macroenabled.12. | field hasvalue=0 id=null');
    end;

    [Test]
    procedure Nl_DocmUp_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('APPLICATION/VND.MS-WORD.DOCUMENT.MACROENABLED.12', false, 'ret=null err=MediaUnsupportedFormat/Microsoft Office document cannot be imported. File header is cor'
            + 'rupt (MIME type: APPLICATION/VND.MS-WORD.DOCUMENT.MACROENABLED.12. | field hasvalue=0 id=null');
    end;

    [Test]
    procedure Nl_DocmMx_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('Application/Vnd.ms-word.document.macroenabled.12', false, 'ret=null err=MediaUnsupportedFormat/Microsoft Office document cannot be imported. File header is cor'
            + 'rupt (MIME type: Application/Vnd.ms-word.document.macroenabled.12. | field hasvalue=0 id=null');
    end;

    [Test]
    procedure Nl_DocmCanon_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('application/vnd.ms-word.document.macroEnabled.12', false, 'ret=null err=MediaUnsupportedFormat/Microsoft Office document cannot be imported. File header is cor'
            + 'rupt (MIME type: application/vnd.ms-word.document.macroEnabled.12. | field hasvalue=0 id=null');
    end;

    [Test]
    procedure Nl_XlsxLo_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('application/vnd.openxmlformats-officedocument.spreadsheetml.sheet', false, 'ret=null err=MediaUnsupportedFormat/Microsoft Office document cannot be imported. File header is cor'
            + 'rupt (MIME type: application/vnd.openxmlformats-officedocument.spreadsheetml.sheet. | field hasvalue'
            + '=0 id=null');
    end;

    [Test]
    procedure Nl_XlsxUp_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('APPLICATION/VND.OPENXMLFORMATS-OFFICEDOCUMENT.SPREADSHEETML.SHEET', false, 'ret=null err=MediaUnsupportedFormat/Microsoft Office document cannot be imported. File header is cor'
            + 'rupt (MIME type: APPLICATION/VND.OPENXMLFORMATS-OFFICEDOCUMENT.SPREADSHEETML.SHEET. | field hasvalue'
            + '=0 id=null');
    end;

    [Test]
    procedure Nl_XlsxMx_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('Application/Vnd.openxmlformats-officedocument.spreadsheetml.sheet', false, 'ret=null err=MediaUnsupportedFormat/Microsoft Office document cannot be imported. File header is cor'
            + 'rupt (MIME type: Application/Vnd.openxmlformats-officedocument.spreadsheetml.sheet. | field hasvalue'
            + '=0 id=null');
    end;

    [Test]
    procedure Nl_PptxLo_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('application/vnd.openxmlformats-officedocument.presentationml.presentation', false, 'ret=null err=MediaUnsupportedFormat/Microsoft Office document cannot be imported. File header is cor'
            + 'rupt (MIME type: application/vnd.openxmlformats-officedocument.presentationml.presentation. | field '
            + 'hasvalue=0 id=null');
    end;

    [Test]
    procedure Nl_PptxUp_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('APPLICATION/VND.OPENXMLFORMATS-OFFICEDOCUMENT.PRESENTATIONML.PRESENTATION', false, 'ret=null err=MediaUnsupportedFormat/Microsoft Office document cannot be imported. File header is cor'
            + 'rupt (MIME type: APPLICATION/VND.OPENXMLFORMATS-OFFICEDOCUMENT.PRESENTATIONML.PRESENTATION. | field '
            + 'hasvalue=0 id=null');
    end;

    [Test]
    procedure Nl_PptxMx_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('Application/Vnd.openxmlformats-officedocument.presentationml.presentation', false, 'ret=null err=MediaUnsupportedFormat/Microsoft Office document cannot be imported. File header is cor'
            + 'rupt (MIME type: Application/Vnd.openxmlformats-officedocument.presentationml.presentation. | field '
            + 'hasvalue=0 id=null');
    end;

    [Test]
    procedure Nl_XlsmLo_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('application/vnd.ms-excel.sheet.macroenabled.12', false, 'ret=null err=MediaUnsupportedFormat/Microsoft Office document cannot be imported. File header is cor'
            + 'rupt (MIME type: application/vnd.ms-excel.sheet.macroenabled.12. | field hasvalue=0 id=null');
    end;

    [Test]
    procedure Nl_XlsmUp_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('APPLICATION/VND.MS-EXCEL.SHEET.MACROENABLED.12', false, 'ret=null err=MediaUnsupportedFormat/Microsoft Office document cannot be imported. File header is cor'
            + 'rupt (MIME type: APPLICATION/VND.MS-EXCEL.SHEET.MACROENABLED.12. | field hasvalue=0 id=null');
    end;

    [Test]
    procedure Nl_XlsmMx_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('Application/Vnd.ms-excel.sheet.macroenabled.12', false, 'ret=null err=MediaUnsupportedFormat/Microsoft Office document cannot be imported. File header is cor'
            + 'rupt (MIME type: Application/Vnd.ms-excel.sheet.macroenabled.12. | field hasvalue=0 id=null');
    end;

    [Test]
    procedure Nl_XlsmCanon_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('application/vnd.ms-excel.sheet.macroEnabled.12', false, 'ret=null err=MediaUnsupportedFormat/Microsoft Office document cannot be imported. File header is cor'
            + 'rupt (MIME type: application/vnd.ms-excel.sheet.macroEnabled.12. | field hasvalue=0 id=null');
    end;

    [Test]
    procedure Nl_MswordLo_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('application/msword', false, 'ret=null err=MediaUnsupportedFormat/Microsoft Office document cannot be imported. File header is cor'
            + 'rupt (MIME type: application/msword. | field hasvalue=0 id=null');
    end;

    [Test]
    procedure Nl_MswordUp_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('APPLICATION/MSWORD', false, 'ret=null err=MediaUnsupportedFormat/Microsoft Office document cannot be imported. File header is cor'
            + 'rupt (MIME type: APPLICATION/MSWORD. | field hasvalue=0 id=null');
    end;

    [Test]
    procedure Nl_MswordMx_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('Application/Msword', false, 'ret=null err=MediaUnsupportedFormat/Microsoft Office document cannot be imported. File header is cor'
            + 'rupt (MIME type: Application/Msword. | field hasvalue=0 id=null');
    end;

    [Test]
    procedure Nl_MsexcelLo_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('application/vnd.ms-excel', false, 'ret=null err=MediaUnsupportedFormat/Microsoft Office document cannot be imported. File header is cor'
            + 'rupt (MIME type: application/vnd.ms-excel. | field hasvalue=0 id=null');
    end;

    [Test]
    procedure Nl_MsexcelUp_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('APPLICATION/VND.MS-EXCEL', false, 'ret=null err=MediaUnsupportedFormat/Microsoft Office document cannot be imported. File header is cor'
            + 'rupt (MIME type: APPLICATION/VND.MS-EXCEL. | field hasvalue=0 id=null');
    end;

    [Test]
    procedure Nl_MsexcelMx_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('Application/Vnd.ms-excel', false, 'ret=null err=MediaUnsupportedFormat/Microsoft Office document cannot be imported. File header is cor'
            + 'rupt (MIME type: Application/Vnd.ms-excel. | field hasvalue=0 id=null');
    end;

    [Test]
    procedure Nl_MspptLo_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('application/vnd.ms-powerpoint', false, 'ret=null err=MediaUnsupportedFormat/Microsoft Office document cannot be imported. File header is cor'
            + 'rupt (MIME type: application/vnd.ms-powerpoint. | field hasvalue=0 id=null');
    end;

    [Test]
    procedure Nl_MspptUp_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('APPLICATION/VND.MS-POWERPOINT', false, 'ret=null err=MediaUnsupportedFormat/Microsoft Office document cannot be imported. File header is cor'
            + 'rupt (MIME type: APPLICATION/VND.MS-POWERPOINT. | field hasvalue=0 id=null');
    end;

    [Test]
    procedure Nl_MspptMx_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('Application/Vnd.ms-powerpoint', false, 'ret=null err=MediaUnsupportedFormat/Microsoft Office document cannot be imported. File header is cor'
            + 'rupt (MIME type: Application/Vnd.ms-powerpoint. | field hasvalue=0 id=null');
    end;

    [Test]
    procedure Nl_PdfLo_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('application/pdf', false, 'ret=field-id err=/ | field hasvalue=1 id=field-id (size=0,text=,mime=application/pdf,desc=new)');
    end;

    [Test]
    procedure Nl_PdfUp_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('APPLICATION/PDF', false, 'ret=field-id err=/ | field hasvalue=1 id=field-id (size=0,text=,mime=APPLICATION/PDF,desc=new)');
    end;

    [Test]
    procedure Nl_PdfMx_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('Application/Pdf', false, 'ret=field-id err=/ | field hasvalue=1 id=field-id (size=0,text=,mime=Application/Pdf,desc=new)');
    end;

    [Test]
    procedure Nl_OctetLo_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('application/octet-stream', false, 'ret=field-id err=/ | field hasvalue=1 id=field-id (size=0,text=,mime=application/octet-stream,desc=n'
            + 'ew)');
    end;

    [Test]
    procedure Nl_OctetUp_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('APPLICATION/OCTET-STREAM', false, 'ret=field-id err=/ | field hasvalue=1 id=field-id (size=0,text=,mime=APPLICATION/OCTET-STREAM,desc=n'
            + 'ew)');
    end;

    [Test]
    procedure Nl_OctetMx_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('Application/Octet-stream', false, 'ret=field-id err=/ | field hasvalue=1 id=field-id (size=0,text=,mime=Application/Octet-stream,desc=n'
            + 'ew)');
    end;

    [Test]
    procedure Nl_TextLo_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('text/plain', false, 'ret=field-id err=/ | field hasvalue=1 id=field-id (size=0,text=,mime=text/plain,desc=new)');
    end;

    [Test]
    procedure Nl_TextUp_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('TEXT/PLAIN', false, 'ret=field-id err=/ | field hasvalue=1 id=field-id (size=0,text=,mime=TEXT/PLAIN,desc=new)');
    end;

    [Test]
    procedure Nl_TextMx_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('Text/Plain', false, 'ret=field-id err=/ | field hasvalue=1 id=field-id (size=0,text=,mime=Text/Plain,desc=new)');
    end;

    [Test]
    procedure Nl_UnknownLo_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('application/x-unknown', false, 'ret=field-id err=/ | field hasvalue=1 id=field-id (size=0,text=,mime=application/x-unknown,desc=new)');
    end;

    [Test]
    procedure Nl_UnknownUp_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('APPLICATION/X-UNKNOWN', false, 'ret=field-id err=/ | field hasvalue=1 id=field-id (size=0,text=,mime=APPLICATION/X-UNKNOWN,desc=new)');
    end;

    [Test]
    procedure Nl_UnknownMx_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('Application/X-unknown', false, 'ret=field-id err=/ | field hasvalue=1 id=field-id (size=0,text=,mime=Application/X-unknown,desc=new)');
    end;

#if not BC29PLUS
    [Test]
    procedure Nl_Blank_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('', false, 'ret=field-id err=ImageLoadError:Argument/The media object could not be loaded because it is not a va'
            + 'lid image type, such as JPEG, GIF, or PNG. | field hasvalue=1 id=field-id (size=0,text=,mime=applica'
            + 'tion/octet-stream,desc=new)');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Nl_Omit_A2_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('<omitted>', false, 'ret=field-id err=ImageLoadError:Argument/The media object could not be loaded because it is not a va'
            + 'lid image type, such as JPEG, GIF, or PNG. | field hasvalue=1 id=field-id (size=0,text=,mime=applica'
            + 'tion/octet-stream,desc=new)');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Nl_PngLo_A3_ME_Drop()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaRaises('image/png', false, 'The media object could not be loaded because it is not a valid image type, such as JPEG, GIF, or PNG'
            + '.');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Nl_PngLo_A3_MF()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('image/png', true, 'ret=null err=ImageLoadError:Argument/The media object could not be loaded because it is not a valid '
            + 'image type, such as JPEG, GIF, or PNG. | field hasvalue=1 id=old (size=14,text=old-content-12,mime=t'
            + 'ext/plain,desc=old)');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Nl_PngLo_A3_MF_Drop()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaRaises('image/png', true, 'The media object could not be loaded because it is not a valid image type, such as JPEG, GIF, or PNG'
            + '.');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Nl_PngLo_A3_SE()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        SetUsed('image/png', false, 'ret=null err=ImageLoadError:Argument/The media object could not be loaded because it is not a valid '
            + 'image type, such as JPEG, GIF, or PNG. | field count=0 id=null');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Nl_PngLo_A3_SE_Drop()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        SetRaises('image/png', false, 'The media object could not be loaded because it is not a valid image type, such as JPEG, GIF, or PNG'
            + '.');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Nl_PngLo_A3_SF()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        SetUsed('image/png', true, 'ret=null err=ImageLoadError:Argument/The media object could not be loaded because it is not a valid '
            + 'image type, such as JPEG, GIF, or PNG. | field count=1 id=old member1 (size=14,text=old-content-12,m'
            + 'ime=text/plain,desc=old)');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Nl_PngLo_A3_SF_Drop()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        SetRaises('image/png', true, 'The media object could not be loaded because it is not a valid image type, such as JPEG, GIF, or PNG'
            + '.');
    end;
#endif

    [Test]
    procedure Nl_DocxLo_A3_ME_Drop()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaRaises('application/vnd.openxmlformats-officedocument.wordprocessingml.document', false, 'Microsoft Office document cannot be imported. File header is corrupt (MIME type: application/vnd.ope'
            + 'nxmlformats-officedocument.wordprocessingml.document.');
    end;

    [Test]
    procedure Nl_DocxLo_A3_MF()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('application/vnd.openxmlformats-officedocument.wordprocessingml.document', true, 'ret=null err=MediaUnsupportedFormat/Microsoft Office document cannot be imported. File header is cor'
            + 'rupt (MIME type: application/vnd.openxmlformats-officedocument.wordprocessingml.document. | field ha'
            + 'svalue=1 id=old (size=14,text=old-content-12,mime=text/plain,desc=old)');
    end;

    [Test]
    procedure Nl_DocxLo_A3_MF_Drop()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaRaises('application/vnd.openxmlformats-officedocument.wordprocessingml.document', true, 'Microsoft Office document cannot be imported. File header is corrupt (MIME type: application/vnd.ope'
            + 'nxmlformats-officedocument.wordprocessingml.document.');
    end;

    [Test]
    procedure Nl_DocxLo_A3_SE()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        SetUsed('application/vnd.openxmlformats-officedocument.wordprocessingml.document', false, 'ret=null err=MediaUnsupportedFormat/Microsoft Office document cannot be imported. File header is cor'
            + 'rupt (MIME type: application/vnd.openxmlformats-officedocument.wordprocessingml.document. | field co'
            + 'unt=0 id=null');
    end;

    [Test]
    procedure Nl_DocxLo_A3_SE_Drop()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        SetRaises('application/vnd.openxmlformats-officedocument.wordprocessingml.document', false, 'Microsoft Office document cannot be imported. File header is corrupt (MIME type: application/vnd.ope'
            + 'nxmlformats-officedocument.wordprocessingml.document.');
    end;

    [Test]
    procedure Nl_DocxLo_A3_SF()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        SetUsed('application/vnd.openxmlformats-officedocument.wordprocessingml.document', true, 'ret=null err=MediaUnsupportedFormat/Microsoft Office document cannot be imported. File header is cor'
            + 'rupt (MIME type: application/vnd.openxmlformats-officedocument.wordprocessingml.document. | field co'
            + 'unt=1 id=old member1 (size=14,text=old-content-12,mime=text/plain,desc=old)');
    end;

    [Test]
    procedure Nl_DocxLo_A3_SF_Drop()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        SetRaises('application/vnd.openxmlformats-officedocument.wordprocessingml.document', true, 'Microsoft Office document cannot be imported. File header is corrupt (MIME type: application/vnd.ope'
            + 'nxmlformats-officedocument.wordprocessingml.document.');
    end;

    [Test]
    procedure Nl_XlsxLo_A3_ME_Drop()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaRaises('application/vnd.openxmlformats-officedocument.spreadsheetml.sheet', false, 'Microsoft Office document cannot be imported. File header is corrupt (MIME type: application/vnd.ope'
            + 'nxmlformats-officedocument.spreadsheetml.sheet.');
    end;

    [Test]
    procedure Nl_XlsxLo_A3_MF()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('application/vnd.openxmlformats-officedocument.spreadsheetml.sheet', true, 'ret=null err=MediaUnsupportedFormat/Microsoft Office document cannot be imported. File header is cor'
            + 'rupt (MIME type: application/vnd.openxmlformats-officedocument.spreadsheetml.sheet. | field hasvalue'
            + '=1 id=old (size=14,text=old-content-12,mime=text/plain,desc=old)');
    end;

    [Test]
    procedure Nl_XlsxLo_A3_MF_Drop()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaRaises('application/vnd.openxmlformats-officedocument.spreadsheetml.sheet', true, 'Microsoft Office document cannot be imported. File header is corrupt (MIME type: application/vnd.ope'
            + 'nxmlformats-officedocument.spreadsheetml.sheet.');
    end;

    [Test]
    procedure Nl_XlsxLo_A3_SE()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        SetUsed('application/vnd.openxmlformats-officedocument.spreadsheetml.sheet', false, 'ret=null err=MediaUnsupportedFormat/Microsoft Office document cannot be imported. File header is cor'
            + 'rupt (MIME type: application/vnd.openxmlformats-officedocument.spreadsheetml.sheet. | field count=0 '
            + 'id=null');
    end;

    [Test]
    procedure Nl_XlsxLo_A3_SE_Drop()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        SetRaises('application/vnd.openxmlformats-officedocument.spreadsheetml.sheet', false, 'Microsoft Office document cannot be imported. File header is corrupt (MIME type: application/vnd.ope'
            + 'nxmlformats-officedocument.spreadsheetml.sheet.');
    end;

    [Test]
    procedure Nl_XlsxLo_A3_SF()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        SetUsed('application/vnd.openxmlformats-officedocument.spreadsheetml.sheet', true, 'ret=null err=MediaUnsupportedFormat/Microsoft Office document cannot be imported. File header is cor'
            + 'rupt (MIME type: application/vnd.openxmlformats-officedocument.spreadsheetml.sheet. | field count=1 '
            + 'id=old member1 (size=14,text=old-content-12,mime=text/plain,desc=old)');
    end;

    [Test]
    procedure Nl_XlsxLo_A3_SF_Drop()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        SetRaises('application/vnd.openxmlformats-officedocument.spreadsheetml.sheet', true, 'Microsoft Office document cannot be imported. File header is corrupt (MIME type: application/vnd.ope'
            + 'nxmlformats-officedocument.spreadsheetml.sheet.');
    end;

    [Test]
    procedure Nl_PdfLo_A3_ME_Drop()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaDropped('application/pdf', false, 'ret=dropped err=/ | field hasvalue=1 id=field-id (size=0,text=,mime=application/pdf,desc=new)');
    end;

    [Test]
    procedure Nl_PdfLo_A3_MF()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('application/pdf', true, 'ret=field-id err=/ | field hasvalue=1 id=field-id (size=0,text=,mime=application/pdf,desc=new)');
    end;

    [Test]
    procedure Nl_PdfLo_A3_MF_Drop()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaDropped('application/pdf', true, 'ret=dropped err=/ | field hasvalue=1 id=field-id (size=0,text=,mime=application/pdf,desc=new)');
    end;

    [Test]
    procedure Nl_PdfLo_A3_SE()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        SetUsed('application/pdf', false, 'ret=field-id err=/ | field count=1 id=field-id member1 (size=0,text=,mime=application/pdf,desc=new)');
    end;

    [Test]
    procedure Nl_PdfLo_A3_SE_Drop()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        SetDropped('application/pdf', false, 'ret=dropped err=/ | field count=1 id=field-id member1 (size=0,text=,mime=application/pdf,desc=new)');
    end;

    [Test]
    procedure Nl_PdfLo_A3_SF()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        SetUsed('application/pdf', true, 'ret=old err=/ | field count=2 id=old member1 (size=14,text=old-content-12,mime=text/plain,desc=old) '
            + 'member2 (size=0,text=,mime=application/pdf,desc=new)');
    end;

    [Test]
    procedure Nl_PdfLo_A3_SF_Drop()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        SetDropped('application/pdf', true, 'ret=dropped err=/ | field count=2 id=old member1 (size=14,text=old-content-12,mime=text/plain,desc=o'
            + 'ld) member2 (size=0,text=,mime=application/pdf,desc=new)');
    end;

#if not BC29PLUS
    [Test]
    procedure Nl_Blank_A3_ME_Drop()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaDropped('', false, 'ret=dropped err=ImageLoadError:Argument/The media object could not be loaded because it is not a val'
            + 'id image type, such as JPEG, GIF, or PNG. | field hasvalue=1 id=field-id (size=0,text=,mime=applicat'
            + 'ion/octet-stream,desc=new)');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Nl_Blank_A3_MF()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('', true, 'ret=field-id err=ImageLoadError:Argument/The media object could not be loaded because it is not a va'
            + 'lid image type, such as JPEG, GIF, or PNG. | field hasvalue=1 id=field-id (size=0,text=,mime=applica'
            + 'tion/octet-stream,desc=new)');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Nl_Blank_A3_MF_Drop()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaDropped('', true, 'ret=dropped err=ImageLoadError:Argument/The media object could not be loaded because it is not a val'
            + 'id image type, such as JPEG, GIF, or PNG. | field hasvalue=1 id=field-id (size=0,text=,mime=applicat'
            + 'ion/octet-stream,desc=new)');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Nl_Blank_A3_SE()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        SetUsed('', false, 'ret=field-id err=ImageLoadError:Argument/The media object could not be loaded because it is not a va'
            + 'lid image type, such as JPEG, GIF, or PNG. | field count=1 id=field-id member1 (size=0,text=,mime=ap'
            + 'plication/octet-stream,desc=new)');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Nl_Blank_A3_SE_Drop()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        SetDropped('', false, 'ret=dropped err=ImageLoadError:Argument/The media object could not be loaded because it is not a val'
            + 'id image type, such as JPEG, GIF, or PNG. | field count=1 id=field-id member1 (size=0,text=,mime=app'
            + 'lication/octet-stream,desc=new)');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Nl_Blank_A3_SF()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        SetUsed('', true, 'ret=old err=ImageLoadError:Argument/The media object could not be loaded because it is not a valid i'
            + 'mage type, such as JPEG, GIF, or PNG. | field count=2 id=old member1 (size=14,text=old-content-12,mi'
            + 'me=text/plain,desc=old) member2 (size=0,text=,mime=application/octet-stream,desc=new)');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Nl_Blank_A3_SF_Drop()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        SetDropped('', true, 'ret=dropped err=ImageLoadError:Argument/The media object could not be loaded because it is not a val'
            + 'id image type, such as JPEG, GIF, or PNG. | field count=2 id=old member1 (size=14,text=old-content-1'
            + '2,mime=text/plain,desc=old) member2 (size=0,text=,mime=application/octet-stream,desc=new)');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Nl_Omit_A2_ME_Drop()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaDropped('<omitted>', false, 'ret=dropped err=ImageLoadError:Argument/The media object could not be loaded because it is not a val'
            + 'id image type, such as JPEG, GIF, or PNG. | field hasvalue=1 id=field-id (size=0,text=,mime=applicat'
            + 'ion/octet-stream,desc=new)');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Nl_Omit_A2_MF()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('<omitted>', true, 'ret=field-id err=ImageLoadError:Argument/The media object could not be loaded because it is not a va'
            + 'lid image type, such as JPEG, GIF, or PNG. | field hasvalue=1 id=field-id (size=0,text=,mime=applica'
            + 'tion/octet-stream,desc=new)');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Nl_Omit_A2_MF_Drop()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaDropped('<omitted>', true, 'ret=dropped err=ImageLoadError:Argument/The media object could not be loaded because it is not a val'
            + 'id image type, such as JPEG, GIF, or PNG. | field hasvalue=1 id=field-id (size=0,text=,mime=applicat'
            + 'ion/octet-stream,desc=new)');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Nl_Omit_A2_SE()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        SetUsed('<omitted>', false, 'ret=field-id err=ImageLoadError:Argument/The media object could not be loaded because it is not a va'
            + 'lid image type, such as JPEG, GIF, or PNG. | field count=1 id=field-id member1 (size=0,text=,mime=ap'
            + 'plication/octet-stream,desc=new)');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Nl_Omit_A2_SE_Drop()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        SetDropped('<omitted>', false, 'ret=dropped err=ImageLoadError:Argument/The media object could not be loaded because it is not a val'
            + 'id image type, such as JPEG, GIF, or PNG. | field count=1 id=field-id member1 (size=0,text=,mime=app'
            + 'lication/octet-stream,desc=new)');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Nl_Omit_A2_SF()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        SetUsed('<omitted>', true, 'ret=old err=ImageLoadError:Argument/The media object could not be loaded because it is not a valid i'
            + 'mage type, such as JPEG, GIF, or PNG. | field count=2 id=old member1 (size=14,text=old-content-12,mi'
            + 'me=text/plain,desc=old) member2 (size=0,text=,mime=application/octet-stream,desc=new)');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Nl_Omit_A2_SF_Drop()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        SetDropped('<omitted>', true, 'ret=dropped err=ImageLoadError:Argument/The media object could not be loaded because it is not a val'
            + 'id image type, such as JPEG, GIF, or PNG. | field count=2 id=old member1 (size=14,text=old-content-1'
            + '2,mime=text/plain,desc=old) member2 (size=0,text=,mime=application/octet-stream,desc=new)');
    end;
#endif

    [Test]
    procedure Nl_BlankAllTxt_A4_ME_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        Att('a.txt', false, 'ret=dropped err=/ | att mime=text/plain|file=a.txt|desc=|len=0|h=0|w=0');
    end;

    [Test]
    procedure Nl_BlankAllTxt_A4_MF_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        Att('a.txt', true, 'ret=dropped err=/ | att mime=text/plain|file=a.txt|desc=|len=0|h=0|w=0');
    end;

    [Test]
    procedure Nl_BlankAllPdf_A4_ME_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        Att('a.pdf', false, 'ret=dropped err=/ | att mime=application/pdf|file=a.pdf|desc=|len=0|h=0|w=0');
    end;

    [Test]
    procedure Nl_BlankAllPdf_A4_MF_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        Att('a.pdf', true, 'ret=dropped err=/ | att mime=application/pdf|file=a.pdf|desc=|len=0|h=0|w=0');
    end;

#if not BC29PLUS
    [Test]
    procedure Nl_BlankAllPng_A4_ME_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        AttRaises('a.png', false, 'The media object could not be loaded because it is not a valid image type, such as JPEG, GIF, or PNG'
            + '.');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Nl_BlankAllPng_A4_MF_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        AttRaises('a.png', true, 'The media object could not be loaded because it is not a valid image type, such as JPEG, GIF, or PNG'
            + '.');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Nl_BlankAllPngUp_A4_ME_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        AttRaises('a.PNG', false, 'The media object could not be loaded because it is not a valid image type, such as JPEG, GIF, or PNG'
            + '.');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Nl_BlankAllPngUp_A4_MF_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        AttRaises('a.PNG', true, 'The media object could not be loaded because it is not a valid image type, such as JPEG, GIF, or PNG'
            + '.');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Nl_BlankAllJpg_A4_ME_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        AttRaises('a.jpg', false, 'The media object could not be loaded because it is not a valid image type, such as JPEG, GIF, or PNG'
            + '.');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Nl_BlankAllJpg_A4_MF_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        AttRaises('a.jpg', true, 'The media object could not be loaded because it is not a valid image type, such as JPEG, GIF, or PNG'
            + '.');
    end;
#endif

    [Test]
    procedure Nl_BlankAllDocx_A4_ME_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        AttRaises('a.docx', false, 'Microsoft Office document cannot be imported. File header is corrupt (MIME type: application/vnd.ope'
            + 'nxmlformats-officedocument.wordprocessingml.document.');
    end;

    [Test]
    procedure Nl_BlankAllDocx_A4_MF_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        AttRaises('a.docx', true, 'Microsoft Office document cannot be imported. File header is corrupt (MIME type: application/vnd.ope'
            + 'nxmlformats-officedocument.wordprocessingml.document.');
    end;

    [Test]
    procedure Nl_BlankAllDocxUp_A4_ME_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        AttRaises('a.DOCX', false, 'Microsoft Office document cannot be imported. File header is corrupt (MIME type: application/vnd.ope'
            + 'nxmlformats-officedocument.wordprocessingml.document.');
    end;

    [Test]
    procedure Nl_BlankAllDocxUp_A4_MF_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        AttRaises('a.DOCX', true, 'Microsoft Office document cannot be imported. File header is corrupt (MIME type: application/vnd.ope'
            + 'nxmlformats-officedocument.wordprocessingml.document.');
    end;

    [Test]
    procedure Nl_BlankAllXlsx_A4_ME_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        AttRaises('a.xlsx', false, 'Microsoft Office document cannot be imported. File header is corrupt (MIME type: application/vnd.ope'
            + 'nxmlformats-officedocument.spreadsheetml.sheet.');
    end;

    [Test]
    procedure Nl_BlankAllXlsx_A4_MF_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        AttRaises('a.xlsx', true, 'Microsoft Office document cannot be imported. File header is corrupt (MIME type: application/vnd.ope'
            + 'nxmlformats-officedocument.spreadsheetml.sheet.');
    end;

    [Test]
    procedure Nl_BlankAllXlsxUp_A4_ME_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        AttRaises('a.XLSX', false, 'Microsoft Office document cannot be imported. File header is corrupt (MIME type: application/vnd.ope'
            + 'nxmlformats-officedocument.spreadsheetml.sheet.');
    end;

    [Test]
    procedure Nl_BlankAllXlsxUp_A4_MF_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        AttRaises('a.XLSX', true, 'Microsoft Office document cannot be imported. File header is corrupt (MIME type: application/vnd.ope'
            + 'nxmlformats-officedocument.spreadsheetml.sheet.');
    end;

    [Test]
    procedure Nl_BlankAllPptx_A4_ME_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        AttRaises('a.pptx', false, 'Microsoft Office document cannot be imported. File header is corrupt (MIME type: application/vnd.ope'
            + 'nxmlformats-officedocument.presentationml.presentation.');
    end;

    [Test]
    procedure Nl_BlankAllPptx_A4_MF_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        AttRaises('a.pptx', true, 'Microsoft Office document cannot be imported. File header is corrupt (MIME type: application/vnd.ope'
            + 'nxmlformats-officedocument.presentationml.presentation.');
    end;

    [Test]
    procedure Nl_BlankAllDotx_A4_ME_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        AttRaises('a.dotx', false, 'Microsoft Office document cannot be imported. File header is corrupt (MIME type: application/vnd.ope'
            + 'nxmlformats-officedocument.wordprocessingml.template.');
    end;

    [Test]
    procedure Nl_BlankAllDotx_A4_MF_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        AttRaises('a.dotx', true, 'Microsoft Office document cannot be imported. File header is corrupt (MIME type: application/vnd.ope'
            + 'nxmlformats-officedocument.wordprocessingml.template.');
    end;

    [Test]
    procedure Nl_BlankAllDocm_A4_ME_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        AttRaises('a.docm', false, 'Microsoft Office document cannot be imported. File header is corrupt (MIME type: application/vnd.ms-'
            + 'word.document.macroEnabled.12.');
    end;

    [Test]
    procedure Nl_BlankAllDocm_A4_MF_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        AttRaises('a.docm', true, 'Microsoft Office document cannot be imported. File header is corrupt (MIME type: application/vnd.ms-'
            + 'word.document.macroEnabled.12.');
    end;

    [Test]
    procedure Nl_BlankAllXlsm_A4_ME_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        AttRaises('a.xlsm', false, 'Microsoft Office document cannot be imported. File header is corrupt (MIME type: application/vnd.ms-'
            + 'excel.sheet.macroEnabled.12.');
    end;

    [Test]
    procedure Nl_BlankAllXlsm_A4_MF_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        AttRaises('a.xlsm', true, 'Microsoft Office document cannot be imported. File header is corrupt (MIME type: application/vnd.ms-'
            + 'excel.sheet.macroEnabled.12.');
    end;

    [Test]
    procedure Nl_BlankAllDoc_A4_ME_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        AttRaises('a.doc', false, 'Microsoft Office document cannot be imported. File header is corrupt (MIME type: application/msword.');
    end;

    [Test]
    procedure Nl_BlankAllDoc_A4_MF_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        AttRaises('a.doc', true, 'Microsoft Office document cannot be imported. File header is corrupt (MIME type: application/msword.');
    end;

    [Test]
    procedure Nl_BlankAllXls_A4_ME_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        AttRaises('a.xls', false, 'Microsoft Office document cannot be imported. File header is corrupt (MIME type: application/vnd.ms-'
            + 'excel.');
    end;

    [Test]
    procedure Nl_BlankAllXls_A4_MF_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        AttRaises('a.xls', true, 'Microsoft Office document cannot be imported. File header is corrupt (MIME type: application/vnd.ms-'
            + 'excel.');
    end;

    [Test]
    procedure Nl_BlankAllPpt_A4_ME_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        AttRaises('a.ppt', false, 'Microsoft Office document cannot be imported. File header is corrupt (MIME type: application/vnd.ms-'
            + 'powerpoint.');
    end;

    [Test]
    procedure Nl_BlankAllPpt_A4_MF_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        AttRaises('a.ppt', true, 'Microsoft Office document cannot be imported. File header is corrupt (MIME type: application/vnd.ms-'
            + 'powerpoint.');
    end;

    [Test]
    procedure Nl_BlankAllNoExt_A4_ME_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        Att('a', false, 'ret=dropped err=/ | att mime=application/octet-stream|file=a|desc=|len=0|h=0|w=0');
    end;

    [Test]
    procedure Nl_BlankAllNoExt_A4_MF_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        Att('a', true, 'ret=dropped err=/ | att mime=application/octet-stream|file=a|desc=|len=0|h=0|w=0');
    end;

#if not BC29PLUS
    [Test]
    procedure Nl_ImgEmfLo_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('image/emf', false, 'ret=null err=ImageLoadError:Argument/The media object could not be loaded because it is not a valid '
            + 'image type, such as JPEG, GIF, or PNG. | field hasvalue=0 id=null');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Nl_ImgWmfLo_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('image/wmf', false, 'ret=null err=ImageLoadError:Argument/The media object could not be loaded because it is not a valid '
            + 'image type, such as JPEG, GIF, or PNG. | field hasvalue=0 id=null');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Nl_ImgXEmfLo_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('image/x-emf', false, 'ret=null err=ImageLoadError:Argument/The media object could not be loaded because it is not a valid '
            + 'image type, such as JPEG, GIF, or PNG. | field hasvalue=0 id=null');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Nl_ImgXWmfLo_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('image/x-wmf', false, 'ret=null err=ImageLoadError:Argument/The media object could not be loaded because it is not a valid '
            + 'image type, such as JPEG, GIF, or PNG. | field hasvalue=0 id=null');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Nl_ImgAvifLo_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('image/avif', false, 'ret=null err=ImageLoadError:Argument/The media object could not be loaded because it is not a valid '
            + 'image type, such as JPEG, GIF, or PNG. | field hasvalue=0 id=null');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Nl_ImgHeicLo_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('image/heic', false, 'ret=null err=ImageLoadError:Argument/The media object could not be loaded because it is not a valid '
            + 'image type, such as JPEG, GIF, or PNG. | field hasvalue=0 id=null');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Nl_ImgNoneLo_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('image/x-nothing', false, 'ret=null err=ImageLoadError:Argument/The media object could not be loaded because it is not a valid '
            + 'image type, such as JPEG, GIF, or PNG. | field hasvalue=0 id=null');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Nl_ImgPjpegLo_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('image/pjpeg', false, 'ret=null err=ImageLoadError:Argument/The media object could not be loaded because it is not a valid '
            + 'image type, such as JPEG, GIF, or PNG. | field hasvalue=0 id=null');
    end;
#endif

    [Test]
    procedure Nl_VideoLo_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('video/mp4', false, 'ret=field-id err=/ | field hasvalue=1 id=field-id (size=0,text=,mime=video/mp4,desc=new)');
    end;

    [Test]
    procedure Nl_OdtLo_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('application/vnd.oasis.opendocument.text', false, 'ret=field-id err=/ | field hasvalue=1 id=field-id (size=0,text=,mime=application/vnd.oasis.opendocum'
            + 'ent.text,desc=new)');
    end;

    [Test]
    procedure Nl_XltxLo_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('application/vnd.openxmlformats-officedocument.spreadsheetml.template', false, 'ret=null err=MediaUnsupportedFormat/Microsoft Office document cannot be imported. File header is cor'
            + 'rupt (MIME type: application/vnd.openxmlformats-officedocument.spreadsheetml.template. | field hasva'
            + 'lue=0 id=null');
    end;

    [Test]
    procedure Nl_PpsxLo_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('application/vnd.openxmlformats-officedocument.presentationml.slideshow', false, 'ret=null err=MediaUnsupportedFormat/Microsoft Office document cannot be imported. File header is cor'
            + 'rupt (MIME type: application/vnd.openxmlformats-officedocument.presentationml.slideshow. | field has'
            + 'value=0 id=null');
    end;

    [Test]
    procedure Nl_PotxLo_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('application/vnd.openxmlformats-officedocument.presentationml.template', false, 'ret=null err=MediaUnsupportedFormat/Microsoft Office document cannot be imported. File header is cor'
            + 'rupt (MIME type: application/vnd.openxmlformats-officedocument.presentationml.template. | field hasv'
            + 'alue=0 id=null');
    end;

    [Test]
    procedure Nl_OoNoneLo_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('application/vnd.openxmlformats-officedocument.nothing', false, 'ret=field-id err=/ | field hasvalue=1 id=field-id (size=0,text=,mime=application/vnd.openxmlformats-'
            + 'officedocument.nothing,desc=new)');
    end;

    [Test]
    procedure Nl_WordNoneLo_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('application/vnd.openxmlformats-officedocument.wordprocessingml.nothing', false, 'ret=field-id err=/ | field hasvalue=1 id=field-id (size=0,text=,mime=application/vnd.openxmlformats-'
            + 'officedocument.wordprocessingml.nothing,desc=new)');
    end;

    [Test]
    procedure Nl_XlsbLo_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('application/vnd.ms-excel.sheet.binary.macroenabled.12', false, 'ret=null err=MediaUnsupportedFormat/Microsoft Office document cannot be imported. File header is cor'
            + 'rupt (MIME type: application/vnd.ms-excel.sheet.binary.macroenabled.12. | field hasvalue=0 id=null');
    end;

    [Test]
    procedure Nl_DotmLo_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('application/vnd.ms-word.template.macroenabled.12', false, 'ret=null err=MediaUnsupportedFormat/Microsoft Office document cannot be imported. File header is cor'
            + 'rupt (MIME type: application/vnd.ms-word.template.macroenabled.12. | field hasvalue=0 id=null');
    end;

    [Test]
    procedure Nl_PptmLo_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('application/vnd.ms-powerpoint.presentation.macroenabled.12', false, 'ret=null err=MediaUnsupportedFormat/Microsoft Office document cannot be imported. File header is cor'
            + 'rupt (MIME type: application/vnd.ms-powerpoint.presentation.macroenabled.12. | field hasvalue=0 id=n'
            + 'ull');
    end;

    [Test]
    procedure Nl_MsNoneLo_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('application/vnd.ms-nothing', false, 'ret=field-id err=/ | field hasvalue=1 id=field-id (size=0,text=,mime=application/vnd.ms-nothing,desc'
            + '=new)');
    end;

    [Test]
    procedure Nl_VisioLo_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('application/vnd.visio', false, 'ret=field-id err=/ | field hasvalue=1 id=field-id (size=0,text=,mime=application/vnd.visio,desc=new)');
    end;

    [Test]
    procedure Nl_RtfLo_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('application/rtf', false, 'ret=field-id err=/ | field hasvalue=1 id=field-id (size=0,text=,mime=application/rtf,desc=new)');
    end;

#if not BC29PLUS
    [Test]
    procedure Nl_PngParamLo_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('image/png; q=1', false, 'ret=null err=ImageLoadError:Argument/The media object could not be loaded because it is not a valid '
            + 'image type, such as JPEG, GIF, or PNG. | field hasvalue=0 id=null');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Nl_PngSpaceLo_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('image/png ', false, 'ret=null err=ImageLoadError:Argument/The media object could not be loaded because it is not a valid '
            + 'image type, such as JPEG, GIF, or PNG. | field hasvalue=0 id=null');
    end;
#endif

    [Test]
    procedure Nl_DocxSpaceLo_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('application/vnd.openxmlformats-officedocument.wordprocessingml.document ', false, 'ret=field-id err=/ | field hasvalue=1 id=field-id (size=0,text=,mime=application/vnd.openxmlformats-'
            + 'officedocument.wordprocessingml.document ,desc=new)');
    end;

#if not BC29PLUS
    [Test]
    procedure Nl_BlankAllJpeg_A4_ME_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        AttRaises('a.jpeg', false, 'The media object could not be loaded because it is not a valid image type, such as JPEG, GIF, or PNG'
            + '.');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Nl_BlankAllJpe_A4_ME_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        AttRaises('a.jpe', false, 'The media object could not be loaded because it is not a valid image type, such as JPEG, GIF, or PNG'
            + '.');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Nl_BlankAllJfif_A4_ME_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        AttRaises('a.jfif', false, 'The media object could not be loaded because it is not a valid image type, such as JPEG, GIF, or PNG'
            + '.');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Nl_BlankAllGif_A4_ME_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        AttRaises('a.gif', false, 'The media object could not be loaded because it is not a valid image type, such as JPEG, GIF, or PNG'
            + '.');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Nl_BlankAllBmp_A4_ME_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        AttRaises('a.bmp', false, 'The media object could not be loaded because it is not a valid image type, such as JPEG, GIF, or PNG'
            + '.');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Nl_BlankAllDib_A4_ME_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        AttRaises('a.dib', false, 'The media object could not be loaded because it is not a valid image type, such as JPEG, GIF, or PNG'
            + '.');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Nl_BlankAllTif_A4_ME_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        AttRaises('a.tif', false, 'The media object could not be loaded because it is not a valid image type, such as JPEG, GIF, or PNG'
            + '.');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Nl_BlankAllTiff_A4_ME_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        AttRaises('a.tiff', false, 'The media object could not be loaded because it is not a valid image type, such as JPEG, GIF, or PNG'
            + '.');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Nl_BlankAllWebp_A4_ME_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        AttRaises('a.webp', false, 'The media object could not be loaded because it is not a valid image type, such as JPEG, GIF, or PNG'
            + '.');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Nl_BlankAllIco_A4_ME_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        AttRaises('a.ico', false, 'The media object could not be loaded because it is not a valid image type, such as JPEG, GIF, or PNG'
            + '.');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Nl_BlankAllEmf_A4_ME_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        AttRaises('a.emf', false, 'The media object could not be loaded because it is not a valid image type, such as JPEG, GIF, or PNG'
            + '.');
    end;
#endif

#if not BC29PLUS
    [Test]
    procedure Nl_BlankAllWmf_A4_ME_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        AttRaises('a.wmf', false, 'The media object could not be loaded because it is not a valid image type, such as JPEG, GIF, or PNG'
            + '.');
    end;
#endif

    [Test]
    procedure Nl_BlankAllSvg_A4_ME_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        Att('a.svg', false, 'ret=dropped err=/ | att mime=image/svg+xml|file=a.svg|desc=|len=0|h=0|w=0');
    end;

#if not BC29PLUS
    [Test]
    procedure Nl_BlankAllAvif_A4_ME_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        AttRaises('a.avif', false, 'The media object could not be loaded because it is not a valid image type, such as JPEG, GIF, or PNG'
            + '.');
    end;
#endif

    [Test]
    procedure Nl_BlankAllHeic_A4_ME_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        Att('a.heic', false, 'ret=dropped err=/ | att mime=application/octet-stream|file=a.heic|desc=|len=0|h=0|w=0');
    end;

    [Test]
    procedure Nl_BlankAllXltx_A4_ME_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        AttRaises('a.xltx', false, 'Microsoft Office document cannot be imported. File header is corrupt (MIME type: application/vnd.ope'
            + 'nxmlformats-officedocument.spreadsheetml.template.');
    end;

    [Test]
    procedure Nl_BlankAllXltm_A4_ME_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        AttRaises('a.xltm', false, 'Microsoft Office document cannot be imported. File header is corrupt (MIME type: application/vnd.ms-'
            + 'excel.template.macroEnabled.12.');
    end;

    [Test]
    procedure Nl_BlankAllPpsx_A4_ME_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        AttRaises('a.ppsx', false, 'Microsoft Office document cannot be imported. File header is corrupt (MIME type: application/vnd.ope'
            + 'nxmlformats-officedocument.presentationml.slideshow.');
    end;

    [Test]
    procedure Nl_BlankAllPotx_A4_ME_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        AttRaises('a.potx', false, 'Microsoft Office document cannot be imported. File header is corrupt (MIME type: application/vnd.ope'
            + 'nxmlformats-officedocument.presentationml.template.');
    end;

    [Test]
    procedure Nl_BlankAllPptm_A4_ME_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        AttRaises('a.pptm', false, 'Microsoft Office document cannot be imported. File header is corrupt (MIME type: application/vnd.ms-'
            + 'powerpoint.presentation.macroEnabled.12.');
    end;

    [Test]
    procedure Nl_BlankAllDotm_A4_ME_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        AttRaises('a.dotm', false, 'Microsoft Office document cannot be imported. File header is corrupt (MIME type: application/vnd.ms-'
            + 'word.template.macroEnabled.12.');
    end;

    [Test]
    procedure Nl_BlankAllXlsb_A4_ME_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        AttRaises('a.xlsb', false, 'Microsoft Office document cannot be imported. File header is corrupt (MIME type: application/vnd.ms-'
            + 'excel.sheet.binary.macroEnabled.12.');
    end;

    [Test]
    procedure Nl_BlankAllRtf_A4_ME_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        Att('a.rtf', false, 'ret=dropped err=/ | att mime=application/rtf|file=a.rtf|desc=|len=0|h=0|w=0');
    end;

    [Test]
    procedure Nl_BlankAllOdt_A4_ME_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        Att('a.odt', false, 'ret=dropped err=/ | att mime=application/vnd.oasis.opendocument.text|file=a.odt|desc=|len=0|h=0|w=0');
    end;

    [Test]
    procedure Nl_BlankAllVsdx_A4_ME_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        Att('a.vsdx', false, 'ret=dropped err=/ | att mime=application/octet-stream|file=a.vsdx|desc=|len=0|h=0|w=0');
    end;

    [Test]
    procedure Nl_BlankAllOne_A4_ME_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        Att('a.one', false, 'ret=dropped err=/ | att mime=application/msonenote|file=a.one|desc=|len=0|h=0|w=0');
    end;

    [Test]
    procedure Nl_BlankAllMp4_A4_ME_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        Att('a.mp4', false, 'ret=dropped err=/ | att mime=video/mp4|file=a.mp4|desc=|len=0|h=0|w=0');
    end;

    [Test]
    procedure Nl_BlankAllJson_A4_ME_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        Att('a.json', false, 'ret=dropped err=/ | att mime=application/json|file=a.json|desc=|len=0|h=0|w=0');
    end;

    [Test]
    procedure Nl_BlankAllXml_A4_ME_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        Att('a.xml', false, 'ret=dropped err=/ | att mime=text/xml|file=a.xml|desc=|len=0|h=0|w=0');
    end;

    [Test]
    procedure Nl_BlankAllCsv_A4_ME_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        Att('a.csv', false, 'ret=dropped err=/ | att mime=text/csv|file=a.csv|desc=|len=0|h=0|w=0');
    end;

    [Test]
    procedure Nl_BlankAllHtml_A4_ME_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        Att('a.html', false, 'ret=dropped err=/ | att mime=text/html|file=a.html|desc=|len=0|h=0|w=0');
    end;

    [Test]
    procedure Nl_BlankAllZip_A4_ME_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        Att('a.zip', false, 'ret=dropped err=/ | att mime=application/x-zip-compressed|file=a.zip|desc=|len=0|h=0|w=0');
    end;

    [Test]
    procedure Nl_BlankAllMsg_A4_ME_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        Att('a.msg', false, 'ret=dropped err=/ | att mime=application/octet-stream|file=a.msg|desc=|len=0|h=0|w=0');
    end;

    [Test]
    procedure Nl_BlankAllEml_A4_ME_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        Att('a.eml', false, 'ret=dropped err=/ | att mime=message/rfc822|file=a.eml|desc=|len=0|h=0|w=0');
    end;

    [Test]
    procedure Nl_BlankAllDot_A4_ME_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        Att('a.', false, 'ret=dropped err=/ | att mime=application/octet-stream|file=a.|desc=|len=0|h=0|w=0');
    end;

    [Test]
    procedure Nl_BlankAllBare_A4_ME_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        AttRaises('.docx', false, 'Microsoft Office document cannot be imported. File header is corrupt (MIME type: application/vnd.ope'
            + 'nxmlformats-officedocument.wordprocessingml.document.');
    end;

    [Test]
    procedure Nl_BlankAllTwo_A4_ME_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        Att('a.docx.txt', false, 'ret=dropped err=/ | att mime=text/plain|file=a.docx.txt|desc=|len=0|h=0|w=0');
    end;

    [Test]
    procedure Nl_XlamLo_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('application/vnd.ms-excel.addin.macroenabled.12', false, 'ret=null err=MediaUnsupportedFormat/Microsoft Office document cannot be imported. File header is cor'
            + 'rupt (MIME type: application/vnd.ms-excel.addin.macroenabled.12. | field hasvalue=0 id=null');
    end;

    [Test]
    procedure Nl_PpamLo_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('application/vnd.ms-powerpoint.addin.macroenabled.12', false, 'ret=null err=MediaUnsupportedFormat/Microsoft Office document cannot be imported. File header is cor'
            + 'rupt (MIME type: application/vnd.ms-powerpoint.addin.macroenabled.12. | field hasvalue=0 id=null');
    end;

    [Test]
    procedure Nl_PotmLo_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('application/vnd.ms-powerpoint.template.macroenabled.12', false, 'ret=null err=MediaUnsupportedFormat/Microsoft Office document cannot be imported. File header is cor'
            + 'rupt (MIME type: application/vnd.ms-powerpoint.template.macroenabled.12. | field hasvalue=0 id=null');
    end;

    [Test]
    procedure Nl_PpsmLo_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('application/vnd.ms-powerpoint.slideshow.macroenabled.12', false, 'ret=null err=MediaUnsupportedFormat/Microsoft Office document cannot be imported. File header is cor'
            + 'rupt (MIME type: application/vnd.ms-powerpoint.slideshow.macroenabled.12. | field hasvalue=0 id=null');
    end;

    [Test]
    procedure Nl_SldxLo_A3_ME()
    // CLAIM: what ImportStream of a source read to its end gives for this MIME type.
    begin
        MediaUsed('application/vnd.openxmlformats-officedocument.presentationml.slide', false, 'ret=null err=MediaUnsupportedFormat/Microsoft Office document cannot be imported. File header is cor'
            + 'rupt (MIME type: application/vnd.openxmlformats-officedocument.presentationml.slide. | field hasvalu'
            + 'e=0 id=null');
    end;

    [Test]
    procedure Nl_BlankAllDot_A4_ME_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        AttRaises('a.dot', false, 'Microsoft Office document cannot be imported. File header is corrupt (MIME type: application/msword.');
    end;

    [Test]
    procedure Nl_BlankAllXlt_A4_ME_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        AttRaises('a.xlt', false, 'Microsoft Office document cannot be imported. File header is corrupt (MIME type: application/vnd.ms-'
            + 'excel.');
    end;

    [Test]
    procedure Nl_BlankAllPot_A4_ME_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        AttRaises('a.pot', false, 'Microsoft Office document cannot be imported. File header is corrupt (MIME type: application/vnd.ms-'
            + 'powerpoint.');
    end;

    [Test]
    procedure Nl_BlankAllPps_A4_ME_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        AttRaises('a.pps', false, 'Microsoft Office document cannot be imported. File header is corrupt (MIME type: application/vnd.ms-'
            + 'powerpoint.');
    end;

    [Test]
    procedure Nl_BlankAllXla_A4_ME_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        AttRaises('a.xla', false, 'Microsoft Office document cannot be imported. File header is corrupt (MIME type: application/vnd.ms-'
            + 'excel.');
    end;

    [Test]
    procedure Nl_BlankAllPpa_A4_ME_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        Att('a.ppa', false, 'ret=dropped err=/ | att mime=application/octet-stream|file=a.ppa|desc=|len=0|h=0|w=0');
    end;

    [Test]
    procedure Nl_BlankAllPotm_A4_ME_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        AttRaises('a.potm', false, 'Microsoft Office document cannot be imported. File header is corrupt (MIME type: application/vnd.ms-'
            + 'powerpoint.template.macroEnabled.12.');
    end;

    [Test]
    procedure Nl_BlankAllPpsm_A4_ME_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        AttRaises('a.ppsm', false, 'Microsoft Office document cannot be imported. File header is corrupt (MIME type: application/vnd.ms-'
            + 'powerpoint.slideshow.macroEnabled.12.');
    end;

    [Test]
    procedure Nl_BlankAllPpam_A4_ME_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        AttRaises('a.ppam', false, 'Microsoft Office document cannot be imported. File header is corrupt (MIME type: application/vnd.ms-'
            + 'powerpoint.addin.macroEnabled.12.');
    end;

    [Test]
    procedure Nl_BlankAllXlam_A4_ME_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        AttRaises('a.xlam', false, 'Microsoft Office document cannot be imported. File header is corrupt (MIME type: application/vnd.ms-'
            + 'excel.addin.macroEnabled.12.');
    end;

    [Test]
    procedure Nl_BlankAllSldx_A4_ME_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        AttRaises('a.sldx', false, 'Microsoft Office document cannot be imported. File header is corrupt (MIME type: application/vnd.ope'
            + 'nxmlformats-officedocument.presentationml.slide.');
    end;

    [Test]
    procedure Nl_BlankAllSldm_A4_ME_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        AttRaises('a.sldm', false, 'Microsoft Office document cannot be imported. File header is corrupt (MIME type: application/vnd.ms-'
            + 'powerpoint.slide.macroEnabled.12.');
    end;

    [Test]
    procedure Nl_BlankAllThmx_A4_ME_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        Att('a.thmx', false, 'ret=dropped err=/ | att mime=application/vnd.ms-officetheme|file=a.thmx|desc=|len=0|h=0|w=0');
    end;

    [Test]
    procedure Nl_BlankAllVsd_A4_ME_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        Att('a.vsd', false, 'ret=dropped err=/ | att mime=application/vnd.visio|file=a.vsd|desc=|len=0|h=0|w=0');
    end;

    [Test]
    procedure Nl_BlankAllPub_A4_ME_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        Att('a.pub', false, 'ret=dropped err=/ | att mime=application/x-mspublisher|file=a.pub|desc=|len=0|h=0|w=0');
    end;

    [Test]
    procedure Nl_BlankAllMpp_A4_ME_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        Att('a.mpp', false, 'ret=dropped err=/ | att mime=application/vnd.ms-project|file=a.mpp|desc=|len=0|h=0|w=0');
    end;

    [Test]
    procedure Nl_BlankAllXps_A4_ME_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        Att('a.xps', false, 'ret=dropped err=/ | att mime=application/vnd.ms-xpsdocument|file=a.xps|desc=|len=0|h=0|w=0');
    end;

    [Test]
    procedure Nl_BlankAllDocb_A4_ME_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        Att('a.docb', false, 'ret=dropped err=/ | att mime=application/octet-stream|file=a.docb|desc=|len=0|h=0|w=0');
    end;

    [Test]
    procedure Nl_BlankAllWbk_A4_ME_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        Att('a.wbk', false, 'ret=dropped err=/ | att mime=application/octet-stream|file=a.wbk|desc=|len=0|h=0|w=0');
    end;

    [Test]
    procedure Nl_BlankAllXll_A4_ME_Drop()
    // CLAIM: the file name decides the type of a blank MIME type when the source is read to its end.
    begin
        Att('a.xll', false, 'ret=dropped err=/ | att mime=application/octet-stream|file=a.xll|desc=|len=0|h=0|w=0');
    end;

    local procedure MediaUsed(Mime: Text; Filled: Boolean; Expected: Text)
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Obs: Text;
    begin
        Initialize();
        if Filled then begin
            Row.Pic.ImportStream(OldStream(), 'old', 'text/plain');
            OldId := Row.Pic.MediaId();
        end;
        PrepareReadToEnd(InS);
        ClearLastError();
        if Mime = '<omitted>' then
            Result := Row.Pic.ImportStream(InS, 'new')
        else
            Result := Row.Pic.ImportStream(InS, 'new', Mime);
        Obs := 'ret=' + IdKind(Result, Row.Pic.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaState(OldId);

        Assert.AreEqual(Expected, Obs, 'Result, error and field after ImportStream');
    end;

    local procedure MediaDropped(Mime: Text; Filled: Boolean; Expected: Text)
    var
        InS: InStream;
        OldId: Guid;
        Obs: Text;
    begin
        Initialize();
        if Filled then begin
            Row.Pic.ImportStream(OldStream(), 'old', 'text/plain');
            OldId := Row.Pic.MediaId();
        end;
        PrepareReadToEnd(InS);
        ClearLastError();
        if Mime = '<omitted>' then
            Row.Pic.ImportStream(InS, 'new')
        else
            Row.Pic.ImportStream(InS, 'new', Mime);
        Obs := 'ret=dropped';
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaState(OldId);

        Assert.AreEqual(Expected, Obs, 'Result, error and field after ImportStream');
    end;

    local procedure MediaRaises(Mime: Text; Filled: Boolean; Expected: Text)
    var
        InS: InStream;
        OldId: Guid;
    begin
        Initialize();
        if Filled then begin
            Row.Pic.ImportStream(OldStream(), 'old', 'text/plain');
            OldId := Row.Pic.MediaId();
        end;
        PrepareReadToEnd(InS);
        ClearLastError();
        if Mime = '<omitted>' then
            asserterror Row.Pic.ImportStream(InS, 'new')
        else
            asserterror Row.Pic.ImportStream(InS, 'new', Mime);

        Assert.AreEqual(Expected, GetLastErrorText(), 'Error of ImportStream');
    end;

    local procedure SetUsed(Mime: Text; Filled: Boolean; Expected: Text)
    var
        InS: InStream;
        OldId: Guid;
        Result: Guid;
        Obs: Text;
    begin
        Initialize();
        if Filled then begin
            Row.Pics.ImportStream(OldStream(), 'old', 'text/plain');
            OldId := Row.Pics.MediaId();
        end;
        PrepareReadToEnd(InS);
        ClearLastError();
        if Mime = '<omitted>' then
            Result := Row.Pics.ImportStream(InS, 'new')
        else
            Result := Row.Pics.ImportStream(InS, 'new', Mime);
        Obs := 'ret=' + IdKind(Result, Row.Pics.MediaId(), OldId);
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaSetState(OldId);

        Assert.AreEqual(Expected, Obs, 'Result, error and field after ImportStream');
    end;

    local procedure SetDropped(Mime: Text; Filled: Boolean; Expected: Text)
    var
        InS: InStream;
        OldId: Guid;
        Obs: Text;
    begin
        Initialize();
        if Filled then begin
            Row.Pics.ImportStream(OldStream(), 'old', 'text/plain');
            OldId := Row.Pics.MediaId();
        end;
        PrepareReadToEnd(InS);
        ClearLastError();
        if Mime = '<omitted>' then
            Row.Pics.ImportStream(InS, 'new')
        else
            Row.Pics.ImportStream(InS, 'new', Mime);
        Obs := 'ret=dropped';
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | field ' + MediaSetState(OldId);

        Assert.AreEqual(Expected, Obs, 'Result, error and field after ImportStream');
    end;

    local procedure SetRaises(Mime: Text; Filled: Boolean; Expected: Text)
    var
        InS: InStream;
        OldId: Guid;
    begin
        Initialize();
        if Filled then begin
            Row.Pics.ImportStream(OldStream(), 'old', 'text/plain');
            OldId := Row.Pics.MediaId();
        end;
        PrepareReadToEnd(InS);
        ClearLastError();
        if Mime = '<omitted>' then
            asserterror Row.Pics.ImportStream(InS, 'new')
        else
            asserterror Row.Pics.ImportStream(InS, 'new', Mime);

        Assert.AreEqual(Expected, GetLastErrorText(), 'Error of ImportStream');
    end;

    local procedure Att(FileName: Text; Filled: Boolean; Expected: Text)
    var
        Attachment: Record "Document Attachment";
        InS: InStream;
        OldId: Guid;
        Obs: Text;
    begin
        Initialize();
        Attachment.SetRange("No.", 'EOS10779');
        Attachment.DeleteAll();
        Attachment.Init();
        Attachment."Table ID" := Database::Customer;
        Attachment."No." := 'EOS10779';
        Attachment.Insert();
        if Filled then begin
            Attachment.ImportAttachment(OldStream(), 'old.txt');
            OldId := Attachment."Document Reference ID".MediaId();
        end;
        PrepareReadToEnd(InS);
        ClearLastError();
        Attachment.ImportAttachment(InS, FileName);
        Obs := 'ret=dropped';
        Obs += ' err=' + GetLastErrorCode() + '/' + GetLastErrorText();
        Obs += ' | att ' + AttState(Attachment, OldId);

        Assert.AreEqual(Expected, Obs, 'Result, error and attachment after ImportAttachment');
    end;

    local procedure AttRaises(FileName: Text; Filled: Boolean; Expected: Text)
    var
        Attachment: Record "Document Attachment";
        InS: InStream;
        OldId: Guid;
    begin
        Initialize();
        Attachment.SetRange("No.", 'EOS10779');
        Attachment.DeleteAll();
        Attachment.Init();
        Attachment."Table ID" := Database::Customer;
        Attachment."No." := 'EOS10779';
        Attachment.Insert();
        if Filled then begin
            Attachment.ImportAttachment(OldStream(), 'old.txt');
            OldId := Attachment."Document Reference ID".MediaId();
        end;
        PrepareReadToEnd(InS);
        ClearLastError();
        asserterror Attachment.ImportAttachment(InS, FileName);

        Assert.AreEqual(Expected, GetLastErrorText(), 'Error of ImportAttachment');
    end;

    local procedure AttState(var Att: Record "Document Attachment"; OldId: Guid): Text
    var
        TM: Record "Tenant Media";
    begin
        if not TM.Get(Att."Document Reference ID".MediaId()) then
            exit('no media');
        if TM.ID = OldId then
            exit('old');
        TM.CalcFields(Content);
        exit('mime=' + TM."Mime Type" + '|file=' + TM."File Name" + '|desc=' + TM.Description + '|len=' + Format(TM.Content.Length()) + '|h=' + Format(TM.Height) + '|w=' + Format(TM.Width));
    end;

    local procedure Initialize()
    begin
        Row.Reset();
        Row.DeleteAll();
        Clear(Row);
        Clear(Src);
        Clear(Cut);
        Clear(Old);
        Row.Id := 1;
        Row.Insert();
    end;

    local procedure OldStream() Result: InStream
    var
        Out: OutStream;
    begin
        Old.Source.CreateOutStream(Out);
        Out.WriteText('old-content-12');
        Old.Source.CreateInStream(Result);
    end;

    local procedure IdKind(Id: Guid; Current: Guid; OldId: Guid): Text
    begin
        if IsNullGuid(Id) then
            exit('null');
        if Id = OldId then
            exit('old');
        if Id = Current then
            exit('field-id');
        exit('other-id');
    end;

    local procedure MediaState(OldId: Guid): Text
    begin
        exit('hasvalue=' + Format(Row.Pic.HasValue(), 0, 2) + ' id=' + IdKind(Row.Pic.MediaId(), Row.Pic.MediaId(), OldId) + Content(Row.Pic.MediaId()));
    end;

    local procedure MediaSetState(OldId: Guid): Text
    var
        T: Text;
        i: Integer;
    begin
        T := 'count=' + Format(Row.Pics.Count()) + ' id=' + IdKind(Row.Pics.MediaId(), Row.Pics.MediaId(), OldId);
        for i := 1 to Row.Pics.Count() do
            T += ' member' + Format(i) + Content(Row.Pics.Item(i));
        exit(T);
    end;

    local procedure Content(Id: Guid): Text
    var
        TenantMedia: Record "Tenant Media";
        InS: InStream;
        Part: Text;
    begin
        if IsNullGuid(Id) then
            exit('');
        if not TenantMedia.Get(Id) then
            exit(' (no Tenant Media row)');
        TenantMedia.CalcFields(Content);
        TenantMedia.Content.CreateInStream(InS);
        if TenantMedia.Content.HasValue() then
            InS.ReadText(Part);
        exit(' (size=' + Format(TenantMedia.Content.Length()) + ',text=' + Part + ',mime=' + TenantMedia."Mime Type" + ',desc=' + TenantMedia.Description + ')');
    end;

    local procedure PrepareUnread(var InS: InStream)
    var
        Out: OutStream;
    begin
        Src.Source.CreateOutStream(Out);
        Out.WriteText('0123456789');
        Src.Source.CreateInStream(InS);
    end;

    local procedure PrepareReadToEnd(var InS: InStream)
    var
        Part: Text;
    begin
        PrepareUnread(InS);
        InS.ReadText(Part);
    end;
}
