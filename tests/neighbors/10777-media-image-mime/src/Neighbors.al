table 50100 "NB Row"
{
    fields
    {
        field(4; Src; Blob) { }
        field(1; Id; Integer) { }
        field(2; Pic; Media) { }
        field(3; Pics; MediaSet) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

report 50101 "NB Rep"
{
    DefaultRenderingLayout = Rdlc;

    dataset
    {
        dataitem(Number; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(N; Number) { }
        }
    }
    rendering
    {
        layout(Rdlc)
        {
            Type = RDLC;
            LayoutFile = 'src/NB.rdl';
        }
    }
}

codeunit 50100 "NB10777 Mime"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        NotAnImage: Label 'The media object could not be loaded because it is not a valid image type, such as JPEG, GIF, or PNG.', Locked = true;

    local procedure Stream(Payload: Text; var TempBlob: Codeunit "Temp Blob"; var InS: InStream)
    var
        Base64: Codeunit "Base64 Convert";
        OutS: OutStream;
    begin
        TempBlob.CreateOutStream(OutS);
        if Payload <> '' then
            Base64.FromBase64(Payload, OutS);
        TempBlob.CreateInStream(InS);
    end;

    local procedure NewRow(var Row: Record "NB Row")
    begin
        if Row.Get(1) then
            Row.Delete();
        Row.Init();
        Row.Id := 1;
        Row.Insert();
    end;

    // The import raises BC's picture error and the field stays empty.
    local procedure ImportRaises(Payload: Text; Mime: Text; Sets: Boolean)
    var
        Row: Record "NB Row";
        TempBlob: Codeunit "Temp Blob";
        InS: InStream;
    begin
        NewRow(Row);
        Stream(Payload, TempBlob, InS);
        if Sets then begin
            asserterror Row.Pics.ImportStream(InS, 'd', Mime);
            if Row.Pics.Count() <> 0 then
                Error('MediaSet holds %1 media', Row.Pics.Count());
        end else begin
            asserterror Row.Pic.ImportStream(InS, 'd', Mime);
            if Row.Pic.HasValue() then
                Error('Media field has a value');
        end;
        AssertNotAnImage();
    end;

    local procedure AssertNotAnImage()
    begin
        if GetLastErrorText() <> NotAnImage then
            Error('error was: %1', GetLastErrorText());
        if GetLastErrorCode() <> 'ImageLoadError:Argument' then
            Error('error code was: %1', GetLastErrorCode());
    end;

    // The import is accepted and Tenant Media keeps the MIME type as given (empty: octet-stream or the picture's own).
    local procedure ImportAccepted(Payload: Text; Mime: Text; Sets: Boolean)
    var
        Row: Record "NB Row";
        TM: Record "Tenant Media";
        TempBlob: Codeunit "Temp Blob";
        InS: InStream;
        Id: Guid;
    begin
        NewRow(Row);
        Stream(Payload, TempBlob, InS);
        if Sets then
            Row.Pics.ImportStream(InS, 'd', Mime)
        else
            Id := Row.Pic.ImportStream(InS, 'd', Mime);
        Row.Modify();
        if Sets then begin
            if Row.Pics.Count() <> 1 then
                Error('MediaSet holds %1 media', Row.Pics.Count());
            exit;
        end;
        if not Row.Pic.HasValue() then
            Error('Media field has no value');
        TM.Get(Id);
        if (Mime <> '') and (TM."Mime Type" <> Mime) then
            Error('Mime Type was %1', TM."Mime Type");
    end;

    var
        Pemf: Label 'AQAAAFgAAAAAAAAAAAAAAAoAAAAKAAAAAAAAAAAAAAAIAQAACAEAACBFTUYAAAEAbAAAAAIAAAABAAAAAAAAAAAAAAAAAAAAAAQAAAADAABAAQAA8AAAAA4AAAAUAAAAAAAAABAAAAAUAAAA', Locked = true;
        Pwmfpl: Label '183GmgAAAAAAAAoACgCgBQAAAACxUgEACQAAAwwAAAAAAAMAAAAAAAMAAAAAAA==', Locked = true;
        Pwmfstd: Label 'AQAJAAADDAAAAAAAAwAAAAAAAwAAAAAA', Locked = true;
        Ppcx: Label 'CgUBCAAAAAABAAEAZABkAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP///////////////////////////////wADAgABAAIAAgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAADC/8IAwgDC/8IAwgA=', Locked = true;
        Pbom: Label '77u/aGVsbG8gd29ybGQ=', Locked = true;
        Pspacepng: Label 'IIlQTkcNChoKAAAADUlIRFIAAAACAAAAAggCAAAA/dSacwAAABZJREFUeJxj/M/AwMDAwMTAwMDAwAAADR0BA2rCm+kAAAAASUVORK5CYII=', Locked = true;
        Pgifsig: Label 'R0lGODlh', Locked = true;
        Pbmsig: Label 'Qk0=', Locked = true;
        Ppngtwo: Label 'iVA=', Locked = true;
        Pbadjpeg: Label '/9j/4GdhcmJhZ2UgZ2FyYmFnZSBnYXJiYWdl', Locked = true;
        Pbmp: Label 'Qk1GAAAAAAAAADYAAAAoAAAAAgAAAAIAAAABABgAAAAAABAAAADEDgAAxA4AAAAAAAAAAAAAPB7IPB7IAAA8Hsg8HsgAAA==', Locked = true;
        Pbmtext: Label 'Qk1XIGlzIGEgY2FyIG1ha2VyLCBub3QgYSBiaXRtYXA=', Locked = true;
        Pgif: Label 'R0lGODdhAgACAIEAAMgePAAAAAAAAAAAACwAAAAAAgACAAAIBgABCAQQEAA7', Locked = true;
        Picon: Label 'AAABAAEAEBAAAAAAIABSAAAAFgAAAIlQTkcNChoKAAAADUlIRFIAAAAQAAAAEAgCAAAAkJFoNgAAABlJREFUeJxjPCFnw0AKYCJJ9aiGUQ1DSgMAqqUBQiClls0AAAAASUVORK5CYII=', Locked = true;
        Pjpeg: Label '/9j/4AAQSkZJRgABAQAAAQABAAD/2wBDABALDA4MChAODQ4SERATGCgaGBYWGDEjJR0oOjM9PDkzODdASFxOQERXRTc4UG1RV19iZ2hnPk1xeXBkeFxlZ2P/2wBDARESEhgVGC8aGi9jQjhCY2NjY2NjY2NjY2NjY2NjY2NjY2NjY2NjY2NjY2NjY2NjY2NjY2NjY2NjY2NjY2NjY2P/wAARCAACAAIDASIAAhEBAxEB/8QAHwAAAQUBAQEBAQEAAAAAAAAAAAECAwQFBgcICQoL/8QAtRAAAgEDAwIEAwUFBAQAAAF9AQIDAAQRBRIhMUEGE1FhByJxFDKBkaEII0KxwRVS0fAkM2JyggkKFhcYGRolJicoKSo0NTY3ODk6Q0RFRkdISUpTVFVWV1hZWmNkZWZnaGlqc3R1dnd4eXqDhIWGh4iJipKTlJWWl5iZmqKjpKWmp6ipqrKztLW2t7i5usLDxMXGx8jJytLT1NXW19jZ2uHi4+Tl5ufo6erx8vP09fb3+Pn6/8QAHwEAAwEBAQEBAQEBAQAAAAAAAAECAwQFBgcICQoL/8QAtREAAgECBAQDBAcFBAQAAQJ3AAECAxEEBSExBhJBUQdhcRMiMoEIFEKRobHBCSMzUvAVYnLRChYkNOEl8RcYGRomJygpKjU2Nzg5OkNERUZHSElKU1RVVldYWVpjZGVmZ2hpanN0dXZ3eHl6goOEhYaHiImKkpOUlZaXmJmaoqOkpaanqKmqsrO0tba3uLm6wsPExcbHyMnK0tPU1dbX2Nna4uPk5ebn6Onq8vP09fb3+Pn6/9oADAMBAAIRAxEAPwDJooorA+nP/9k=', Locked = true;
        Pjpegsig: Label '/9j/', Locked = true;
        Ppng: Label 'iVBORw0KGgoAAAANSUhEUgAAAAIAAAACCAIAAAD91JpzAAAAFklEQVR4nGM8IWfDwMDAxMDAwMDAAAAOTgEmR2hJIgAAAABJRU5ErkJggg==', Locked = true;
        Ppngsig: Label 'iVBORw0KGgo=', Locked = true;
        Prandom: Label 'pU3KGCUwux1tEyze1iN7LtkeP3IfyxlxF0SU1kk8nVw0YL4xIB5p/tqg7ui5mX9cfCmZ/a/lkyU81lSvTfrXFA==', Locked = true;
        Psvg: Label 'PHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHdpZHRoPSI0IiBoZWlnaHQ9IjMiPjxyZWN0IHdpZHRoPSI0IiBoZWlnaHQ9IjMiIGZpbGw9InJlZCIvPjwvc3ZnPg==', Locked = true;
        Ptext: Label 'dGhpcyBpcyBub3QgYW4gaW1hZ2UsIGp1c3QgcGxhaW4gdGV4dCBieXRlcw==', Locked = true;
        Ptiff: Label 'SUkqAAgAAAAKAAABBAABAAAAAgAAAAEBBAABAAAAAgAAAAIBAwADAAAAhgAAAAMBAwABAAAAAQAAAAYBAwABAAAAAgAAABEBBAABAAAAjAAAABUBAwABAAAAAwAAABYBBAABAAAAAgAAABcBBAABAAAADAAAABwBAwABAAAAAQAAAAAAAAAIAAgACADIHjzIHjzIHjzIHjw=', Locked = true;
        Pwebp: Label 'UklGRh4AAABXRUJQVlA4TBEAAAAvAAAAAAfQ//73v/+BiOh/AAA=', Locked = true;
        Pwebptrunc: Label 'UklGRoARAQBXRUJQVlA4WAoAAAAoAAAAHwMA3wMASUNDUKgBAAAAAAGobGNtcwIQAABtbnRyUkdCIFhZWiAH3AABABkAAwApADlhY3NwQVBQTAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA9tYAAQAAAADTLWxj', Locked = true;

    [Test]
    procedure R_Media_Text_ImagePng()
    begin
        ImportRaises(Ptext, 'image/png', false);
    end;

    [Test]
    procedure R_Media_RandomBytes_ImageJpeg()
    begin
        ImportRaises(Prandom, 'image/jpeg', false);
    end;

    [Test]
    procedure R_Media_ValidWebp_ImageWebp()
    begin
        ImportRaises(Pwebp, 'image/webp', false);
    end;

    [Test]
    procedure R_Media_TruncatedWebp_ImageWebp()
    begin
        ImportRaises(Pwebptrunc, 'image/webp', false);
    end;

    [Test]
    procedure R_Media_SvgBytes_ImageGif()
    begin
        ImportRaises(Psvg, 'image/gif', false);
    end;

    [Test]
    procedure R_Media_ThreeJpegBytes_ImageJpeg()
    begin
        ImportRaises(Pjpegsig, 'image/jpeg', false);
    end;

    [Test]
    procedure R_Media_Text_UpperCaseImagePng()
    begin
        ImportRaises(Ptext, 'IMAGE/PNG', false);
    end;

    [Test]
    procedure R_Media_Text_ImageXIcon()
    begin
        ImportRaises(Ptext, 'image/x-icon', false);
    end;

    [Test]
    procedure R_Media_Text_ImageTiff()
    begin
        ImportRaises(Ptext, 'image/tiff', false);
    end;

    [Test]
    procedure R_MediaSet_Text_ImagePng()
    begin
        ImportRaises(Ptext, 'image/png', true);
    end;

    [Test]
    procedure R_MediaSet_ValidWebp_ImageWebp()
    begin
        ImportRaises(Pwebp, 'image/webp', true);
    end;

    [Test]
    procedure A_Media_ValidWebp_ImageSvgXml()
    begin
        ImportAccepted(Pwebp, 'image/svg+xml', false);
    end;

    [Test]
    procedure A_Media_Text_TextPlain()
    begin
        ImportAccepted(Ptext, 'text/plain', false);
    end;

    [Test]
    procedure A_Media_Text_ApplicationPdf()
    begin
        ImportAccepted(Ptext, 'application/pdf', false);
    end;

    [Test]
    procedure A_Media_Text_ImageJpgSpelling()
    begin
        ImportAccepted(Ptext, 'image/jpg', false);
    end;

    [Test]
    procedure A_Media_Text_MixedCaseImagePng()
    begin
        ImportAccepted(Ptext, 'Image/Png', false);
    end;

    [Test]
    procedure A_Media_Text_UnknownImageType()
    begin
        ImportAccepted(Ptext, 'image/x-foo', false);
    end;

    [Test]
    procedure A_Media_Png_ImageJpeg()
    begin
        ImportAccepted(Ppng, 'image/jpeg', false);
    end;

    [Test]
    procedure A_Media_Jpeg_ImagePng()
    begin
        ImportAccepted(Pjpeg, 'image/png', false);
    end;

    [Test]
    procedure A_Media_Gif_ImagePng()
    begin
        ImportAccepted(Pgif, 'image/png', false);
    end;

    [Test]
    procedure A_Media_Bmp_ImageGif()
    begin
        ImportAccepted(Pbmp, 'image/gif', false);
    end;

    [Test]
    procedure A_Media_Tiff_ImagePng()
    begin
        ImportAccepted(Ptiff, 'image/png', false);
    end;

    [Test]
    procedure A_Media_Icon_ImagePng()
    begin
        ImportAccepted(Picon, 'image/png', false);
    end;

    [Test]
    procedure A_Media_TextStartingWithB_ImagePng()
    begin
        ImportAccepted(Pbmtext, 'image/png', false);
    end;

    [Test]
    procedure A_Media_CorruptJpegAfterMagic_ImageJpeg()
    begin
        ImportAccepted(Pbadjpeg, 'image/jpeg', false);
    end;

    [Test]
    procedure A_Media_PngSignatureOnly_ImagePng()
    begin
        ImportAccepted(Ppngsig, 'image/png', false);
    end;

    [Test]
    procedure A_Media_ValidWebp_EmptyMime()
    begin
        ImportAccepted(Pwebp, '', false);
    end;

    [Test]
    procedure A_MediaSet_Png_ImagePng()
    begin
        ImportAccepted(Ppng, 'image/png', true);
    end;

    [Test]
    procedure A_MediaSet_Text_TextPlain()
    begin
        ImportAccepted(Ptext, 'text/plain', true);
    end;

    [Test]
    procedure A_Media_TwoArgs_ValidWebp()
    var
        Row: Record "NB Row";
        TempBlob: Codeunit "Temp Blob";
        InS: InStream;
    begin
        NewRow(Row);
        Stream(Pwebp, TempBlob, InS);
        Row.Pic.ImportStream(InS, 'd');
        Row.Modify();
        if not Row.Pic.HasValue() then
            Error('Media field has no value');
    end;

    [Test]
    procedure A_Media_Emf_ImagePng()
    begin
        ImportAccepted(Pemf, 'image/png', false);
    end;

    [Test]
    procedure A_Media_PlaceableWmf_ImagePng()
    begin
        ImportAccepted(Pwmfpl, 'image/png', false);
    end;

    [Test]
    procedure R_Media_PlainWmf_ImagePng()
    begin
        ImportRaises(Pwmfstd, 'image/png', false);
    end;

    [Test]
    procedure R_Media_Pcx_ImagePng()
    begin
        ImportRaises(Ppcx, 'image/png', false);
    end;

    [Test]
    procedure R_Media_BomText_ImagePng()
    begin
        ImportRaises(Pbom, 'image/png', false);
    end;

    [Test]
    procedure R_Media_SpaceBeforePng_ImagePng()
    begin
        ImportRaises(Pspacepng, 'image/png', false);
    end;

    [Test]
    procedure R_Media_Gif89aAlone_ImagePng()
    begin
        ImportRaises(Pgifsig, 'image/png', false);
    end;

    [Test]
    procedure R_Media_BmAlone_ImagePng()
    begin
        ImportRaises(Pbmsig, 'image/png', false);
    end;

    [Test]
    procedure R_Media_TwoBytesOfPngSignature_ImagePng()
    begin
        ImportRaises(Ppngtwo, 'image/png', false);
    end;

    [Test]
    procedure R_Media_PngDivergent_ImagePng()
    begin
        ImportRaises('iVBOAHp6eg==', 'image/png', false);
    end;

    [Test]
    procedure R_Media_GifDivergent_ImagePng()
    begin
        ImportRaises('R0lGOXp6', 'image/png', false);
    end;

    [Test]
    procedure R_Media_BigTiffII_ImagePng()
    begin
        ImportRaises('SUkrAHp6', 'image/png', false);
    end;

    [Test]
    procedure R_Media_BigTiffMM_ImagePng()
    begin
        ImportRaises('TU0AK3p6', 'image/png', false);
    end;

    [Test]
    procedure R_Media_TiffIIZero_ImagePng()
    begin
        ImportRaises('SUkAeno=', 'image/png', false);
    end;

    [Test]
    procedure R_Media_WmfDivergent_ImagePng()
    begin
        ImportRaises('180Aeno=', 'image/png', false);
    end;

    // The used result of a failed import on a MediaSet with `Members` media: the null Guid, the set kept.
    local procedure SetUsedResult(Members: Integer)
    var
        Row: Record "NB Row";
        TempBlob: Codeunit "Temp Blob";
        InS: InStream;
        Old: Guid;
        Id: Guid;
        I: Integer;
    begin
        NewRow(Row);
        for I := 1 to Members do begin
            Stream(Ppng, TempBlob, InS);
            Row.Pics.ImportStream(InS, 'd', 'image/png');
        end;
        Old := Row.Pics.MediaId();
        Stream(Ptext, TempBlob, InS);
        ClearLastError();
        Id := Row.Pics.ImportStream(InS, 'd', 'image/png');
        if not IsNullGuid(Id) or (Row.Pics.MediaId() <> Old) or (Row.Pics.Count() <> Members) then
            Error('the set changed or the import answered an id');
        AssertNotAnImage();
    end;

    [Test]
    procedure R_MediaSet_ReturnUsed_Empty_ImagePng()
    begin
        SetUsedResult(0);
    end;

    [Test]
    procedure R_MediaSet_ReturnUsed_OneMember_ImagePng()
    begin
        SetUsedResult(1);
    end;

    [Test]
    procedure R_MediaSet_ReturnUsed_TwoMembers_ImagePng()
    begin
        SetUsedResult(2);
    end;

    [Test]
    procedure R_Media_ReturnUsed_FieldHoldsPng_ImagePng()
    var
        Row: Record "NB Row";
        TempBlob: Codeunit "Temp Blob";
        InS: InStream;
        Old: Guid;
        Id: Guid;
    begin
        NewRow(Row);
        Stream(Ppng, TempBlob, InS);
        Row.Pic.ImportStream(InS, 'd', 'image/png');
        Old := Row.Pic.MediaId();
        Stream(Ptext, TempBlob, InS);
        ClearLastError();
        Id := Row.Pic.ImportStream(InS, 'd', 'image/png');
        if not IsNullGuid(Id) or (Row.Pic.MediaId() <> Old) then
            Error('the field changed or the import answered an id');
        AssertNotAnImage();
    end;

    [Test]
    procedure R_Media_ReturnUsed_Text_ImagePng()
    var
        Row: Record "NB Row";
        TempBlob: Codeunit "Temp Blob";
        InS: InStream;
        Id: Guid;
    begin
        NewRow(Row);
        Stream(Ptext, TempBlob, InS);
        ClearLastError();
        Id := Row.Pic.ImportStream(InS, 'd', 'image/png');
        if not IsNullGuid(Id) or Row.Pic.HasValue() then
            Error('the import made a media');
        AssertNotAnImage();
    end;

    [Test]
    procedure R_Media_ReturnUsed_EmptyDescription_ImagePng()
    var
        Row: Record "NB Row";
        TempBlob: Codeunit "Temp Blob";
        InS: InStream;
        Id: Guid;
    begin
        NewRow(Row);
        Stream(Ptext, TempBlob, InS);
        ClearLastError();
        Id := Row.Pic.ImportStream(InS, '', 'image/png');
        if not IsNullGuid(Id) or Row.Pic.HasValue() then
            Error('the import made a media');
        AssertNotAnImage();
    end;

    [Test]
    procedure R_Media_FieldHoldsPng_KeepsIt()
    var
        Row: Record "NB Row";
        TempBlob: Codeunit "Temp Blob";
        InS: InStream;
        TextBlob: Codeunit "Temp Blob";
        TextS: InStream;
        Old: Guid;
    begin
        NewRow(Row);
        Stream(Ppng, TempBlob, InS);
        Row.Pic.ImportStream(InS, 'd', 'image/png');
        Old := Row.Pic.MediaId();
        Stream(Ptext, TextBlob, TextS);
        asserterror Row.Pic.ImportStream(TextS, 'd', 'image/png');
        if (Row.Pic.MediaId() <> Old) or not Row.Pic.HasValue() then
            Error('the field changed');
        AssertNotAnImage();
    end;

    [Test]
    procedure R_MediaSet_FieldHoldsPng_KeepsIt()
    var
        Row: Record "NB Row";
        TempBlob: Codeunit "Temp Blob";
        InS: InStream;
        TextBlob: Codeunit "Temp Blob";
        TextS: InStream;
        Old: Guid;
    begin
        NewRow(Row);
        Stream(Ppng, TempBlob, InS);
        Row.Pics.ImportStream(InS, 'd', 'image/png');
        Old := Row.Pics.MediaId();
        Stream(Ptext, TextBlob, TextS);
        asserterror Row.Pics.ImportStream(TextS, 'd', 'image/png');
        if (Row.Pics.MediaId() <> Old) or (Row.Pics.Count() <> 1) then
            Error('the field changed');
        AssertNotAnImage();
    end;

    [Test]
    procedure R_Media_TemporaryRecord_Text_ImagePng()
    var
        Row: Record "NB Row" temporary;
        TempBlob: Codeunit "Temp Blob";
        InS: InStream;
    begin
        Row.Id := 1;
        Row.Insert();
        Stream(Ptext, TempBlob, InS);
        asserterror Row.Pic.ImportStream(InS, 'd', 'image/png');
        AssertNotAnImage();
    end;

    [Test]
    procedure R_Media_UninsertedRecord_Text_ImagePng()
    var
        Row: Record "NB Row";
        TempBlob: Codeunit "Temp Blob";
        InS: InStream;
    begin
        Row.Id := 44;
        Stream(Ptext, TempBlob, InS);
        asserterror Row.Pic.ImportStream(InS, 'd', 'image/png');
        AssertNotAnImage();
    end;

    [Test]
    procedure R_Media_BlobFieldInStream_ImagePng()
    var
        Row: Record "NB Row";
        TempBlob: Codeunit "Temp Blob";
        InS: InStream;
        OutS: OutStream;
    begin
        NewRow(Row);
        Row.Src.CreateOutStream(OutS);
        OutS.WriteText('plain words');
        Row.Src.CreateInStream(InS);
        asserterror Row.Pic.ImportStream(InS, 'd', 'image/png');
        AssertNotAnImage();
    end;

    [Test]
    procedure R_Media_HttpContentInStream_ImagePng()
    var
        Row: Record "NB Row";
        TempBlob: Codeunit "Temp Blob";
        InS: InStream;
        Content: HttpContent;
    begin
        NewRow(Row);
        Content.WriteFrom('plain words');
        Content.ReadAs(InS);
        asserterror Row.Pic.ImportStream(InS, 'd', 'image/png');
        AssertNotAnImage();
    end;

    [Test]
    procedure R_Media_PartlyReadStream_JunkLeft_ImagePng()
    var
        Row: Record "NB Row";
        TempBlob: Codeunit "Temp Blob";
        InS: InStream;
        Base64: Codeunit "Base64 Convert";
        OutS: OutStream;
        B: Byte;
    begin
        NewRow(Row);
        TempBlob.CreateOutStream(OutS);
        Base64.FromBase64(Ppng, OutS);
        OutS.WriteText('tail');
        TempBlob.CreateInStream(InS);
        InS.Read(B);
        asserterror Row.Pic.ImportStream(InS, 'd', 'image/png');
        AssertNotAnImage();
    end;

    // Position is what it was before the import (al-runner issue 10777: the import never moves the InStream).
    local procedure AssertAt(var InS: InStream; Expected: Integer)
    begin
        if InS.EOS then
            Error('EOS after the import');
        if InS.Position <> Expected then
            Error('position %1, expected %2', InS.Position, Expected);
    end;

    // Kind: 0 used result, 1 statement, 2 asserterror, 3 MediaSet used result, 4 MediaSet 2 arguments, 5 Media 2 arguments.
    local procedure Keeps(Payload: Text; Mime: Text; Kind: Integer; Skip: Integer)
    var
        Row: Record "NB Row";
        TempBlob: Codeunit "Temp Blob";
        InS: InStream;
        Id: Guid;
        B: Byte;
        I: Integer;
    begin
        NewRow(Row);
        Stream(Payload, TempBlob, InS);
        for I := 1 to Skip do
            InS.Read(B);
        case Kind of
            0:
                Id := Row.Pic.ImportStream(InS, 'd', Mime);
            1:
                Row.Pic.ImportStream(InS, 'd', Mime);
            2:
                asserterror Row.Pic.ImportStream(InS, 'd', Mime);
            3:
                Id := Row.Pics.ImportStream(InS, 'd', Mime);
            4:
                Id := Row.Pics.ImportStream(InS, 'd');
            5:
                Id := Row.Pic.ImportStream(InS, 'd');
        end;
        AssertAt(InS, Skip + 1);
    end;

    // These two run first: they start from the same stored row on main and on head.
    // ResetPosition after an import gives main's result: a clean pass.
    [Test]
    procedure M_ResetAfterImport()
    var
        Row: Record "NB Row" temporary;
        TempBlob: Codeunit "Temp Blob";
        InS: InStream;
        B: Byte;
    begin
        Stream(Ptext, TempBlob, InS);
        Row.Pic.ImportStream(InS, 'd', 'text/plain');
        InS.ResetPosition();
        InS.Read(B);
        if InS.Position <> 2 then
            Error('position %1', InS.Position);
    end;

    [Test]
    procedure K_Failed_AssertError_PartlyRead()
    begin
        Keeps(Ptext, 'image/png', 2, 3);
    end;

    [Test]
    procedure K_Used_Png()
    begin
        Keeps(Ppng, 'image/png', 0, 0);
    end;

    [Test]
    procedure K_Statement_Png()
    begin
        Keeps(Ppng, 'image/png', 1, 0);
    end;

    [Test]
    procedure K_Used_Png_PartlyRead()
    begin
        Keeps(Ptext, 'text/plain', 0, 3);
    end;

    [Test]
    procedure K_MediaSet_Png()
    begin
        Keeps(Ppng, 'image/png', 3, 0);
    end;

    [Test]
    procedure K_MediaSetTwoArgs()
    begin
        Keeps(Ptext, '', 4, 0);
    end;

    [Test]
    procedure K_MediaTwoArgs()
    begin
        Keeps(Ptext, '', 5, 0);
    end;

    [Test]
    procedure K_Failed_Used()
    begin
        Keeps(Ptext, 'image/png', 0, 0);
    end;

    [Test]
    procedure K_Failed_MediaSet()
    begin
        Keeps(Ptext, 'image/png', 3, 0);
    end;

    // A second import takes the same bytes again, and the next read gets the first of them.
    [Test]
    procedure K_SecondImport_SameBytes()
    var
        Row: Record "NB Row";
        TM: Record "Tenant Media";
        TempBlob: Codeunit "Temp Blob";
        InS: InStream;
        Id: Guid;
        B: Byte;
    begin
        NewRow(Row);
        Stream(Ptext, TempBlob, InS);
        Row.Pic.ImportStream(InS, 'd', 'text/plain');
        Id := Row.Pic.ImportStream(InS, 'd', 'text/plain');
        if IsNullGuid(Id) then
            Error('second import made no media');
        InS.Read(B);
        if InS.Position <> 2 then
            Error('position %1 after one byte', InS.Position);
    end;

    // One row per reader that borrows the position directly; none of them asks for Position, so only the reader can flag.
    local procedure Imported(var Row: Record "NB Row"; var TempBlob: Codeunit "Temp Blob"; var InS: InStream)
    begin
        Stream(Ppng, TempBlob, InS);
        Row.Pic.ImportStream(InS, 'd', 'image/png');
    end;

    [Test]
    procedure K_Reader_ReadByte()
    var
        Row: Record "NB Row" temporary;
        TempBlob: Codeunit "Temp Blob";
        InS: InStream;
        B: Byte;
        Code: Integer;
    begin
        Imported(Row, TempBlob, InS);
        InS.Read(B);
        Code := B;
        if Code <> 137 then
            Error('first byte %1', Code);
    end;

    [Test]
    procedure K_Reader_Base64()
    var
        Row: Record "NB Row" temporary;
        TempBlob: Codeunit "Temp Blob";
        Base64: Codeunit "Base64 Convert";
        InS: InStream;
    begin
        Imported(Row, TempBlob, InS);
        if Base64.ToBase64(InS) = '' then
            Error('nothing');
    end;

    [Test]
    procedure K_Reader_DotNetStream()
    var
        Row: Record "NB Row" temporary;
        TempBlob: Codeunit "Temp Blob";
        Zip: Codeunit "Data Compression";
        InS: InStream;
    begin
        Imported(Row, TempBlob, InS);
        Zip.CreateZipArchive();
        Zip.AddEntry(InS, 'a.png');
        Zip.CloseZipArchive();
    end;

    [Test]
    procedure K_Reader_PlaceholderCopy()
    var
        Row: Record "NB Row" temporary;
        Pdf: Codeunit "Temp Blob";
        Copy: Codeunit "Temp Blob";
        InS: InStream;
        OutS: OutStream;
    begin
        Pdf.CreateOutStream(OutS);
        Report.SaveAs(Report::"NB Rep", '', ReportFormat::Pdf, OutS);
        Pdf.CreateInStream(InS);
        Row.Pic.ImportStream(InS, 'd', 'application/pdf');
        Copy.CreateOutStream(OutS);
        CopyStream(OutS, InS);
        if Copy.Length() = 0 then
            Error('nothing copied');
    end;

    // The 4-argument form of Media checks the bytes too (corpus-pr2577:"LT MSP Position").
    local procedure FourFails(Mime: Text; FileName: Text)
    var
        Row: Record "NB Row";
        TempBlob: Codeunit "Temp Blob";
        InS: InStream;
        Id: Guid;
    begin
        NewRow(Row);
        Stream(Ptext, TempBlob, InS);
        Id := Row.Pic.ImportStream(InS, 'd', Mime, FileName);
        if not IsNullGuid(Id) then
            Error('media %1 made', Id);
        AssertAt(InS, 1);
    end;

    local procedure FourImports(Mime: Text; FileName: Text)
    var
        Row: Record "NB Row";
        TempBlob: Codeunit "Temp Blob";
        InS: InStream;
        Id: Guid;
    begin
        NewRow(Row);
        Stream(Ptext, TempBlob, InS);
        Id := Row.Pic.ImportStream(InS, 'd', Mime, FileName);
        if IsNullGuid(Id) then
            Error('no media');
        AssertAt(InS, 1);
    end;

    [Test]
    procedure F_Four_ImagePng()
    begin
        FourFails('image/png', 'a.png');
    end;

    [Test]
    procedure F_Four_ImageJpeg_TextName()
    begin
        FourFails('image/jpeg', 'a.txt');
    end;

    [Test]
    procedure F_Four_Statement()
    var
        Row: Record "NB Row";
        TempBlob: Codeunit "Temp Blob";
        InS: InStream;
    begin
        NewRow(Row);
        Stream(Ptext, TempBlob, InS);
        asserterror Row.Pic.ImportStream(InS, 'd', 'image/png', 'a.png');
        AssertNotAnImage();
        AssertAt(InS, 1);
    end;

    [Test]
    procedure F_Four_Octet()
    begin
        FourImports('application/octet-stream', 'a.png');
    end;

    [Test]
    procedure F_Four_NoMime_PngName()
    begin
        FourFails('', 'a.png');
    end;

    [Test]
    procedure F_Four_NoMime_TextName()
    begin
        FourImports('', 'a.txt');
    end;

    [Test]
    procedure K_Reader_DotNetArgument()
    var
        Row: Record "NB Row" temporary;
        TempBlob: Codeunit "Temp Blob";
        Zip: Codeunit "Data Compression";
        InS: InStream;
        OutS: OutStream;
        Names: List of [Text];
    begin
        Stream('', TempBlob, InS);
        Zip.CreateZipArchive();
        Zip.AddEntry(InS, 'a.txt');
        TempBlob.CreateOutStream(OutS);
        Zip.SaveZipArchive(OutS);
        Zip.CloseZipArchive();
        TempBlob.CreateInStream(InS);
        Row.Pic.ImportStream(InS, 'd', 'application/zip');
        Zip.OpenZipArchive(InS, false);
        Zip.GetEntryList(Names);
        if Names.Count() <> 1 then
            Error('entries %1', Names.Count());
    end;
}
