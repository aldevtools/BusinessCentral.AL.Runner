table 50000 "Logo Holder"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Pic; Media) { }
        field(3; Raw; Blob) { }
    }
    keys { key(PK; "No.") { } }
}

codeunit 50001 "Logo Neighbors"
{
    Subtype = Test;

    [Test]
    procedure PublishedLogoRow()
    var
        Media: Record Media;
    begin
        LogoRow(Media);
        if (Media.Width <> 24) or (Media.Height <> 16) then
            Error('size %1 x %2', Media.Width, Media.Height);
        if Media."Mime Type" <> 'image/jpeg' then
            Error('mime %1', Media."Mime Type");
    end;

    [Test]
    procedure IconWithAGuidDescription()
    var
        Holder: Record "Logo Holder";
    begin
        Import(Holder, CreateGuid());
        CheckIcon(Holder, 24, 16, 'image/jpeg');
    end;

    [Test]
    procedure IconHasAValueAndTheFileLength()
    var
        Holder: Record "Logo Holder";
        TenantMedia: Record "Tenant Media";
    begin
        Import(Holder, CreateGuid());
        TenantMedia.Get(Holder.Pic.MediaId());
        TenantMedia.CalcFields(Content);
        if not TenantMedia.Content.HasValue() then
            Error('no content');
        if TenantMedia.Content.Length() <> 637 then
            Error('length %1', TenantMedia.Content.Length());
    end;

    // Without CalcFields the length is the stored size (assumption blob-stored-size-rule), as before this change.
    [Test]
    procedure IconLengthWithoutCalcFields()
    var
        Holder: Record "Logo Holder";
        TenantMedia: Record "Tenant Media";
    begin
        Import(Holder, CreateGuid());
        TenantMedia.Get(Holder.Pic.MediaId());
        if TenantMedia.Content.Length() <= 0 then
            Error('length %1', TenantMedia.Content.Length());
    end;

    // The app is built for the 29 series. 24 x 16: the file's bytes, units 0 and density 1 x 1.
    [Test]
    procedure IconBytesRead24x16()
    var
        Holder: Record "Logo Holder";
    begin
        Import(Holder, CreateGuid());
        CheckHeader(Holder, 0, 1);
    end;

    // 16 x 8 is a size of assumption app-logo-jpeg-sizes: the bytes Windows BC stores.
    [Test]
    procedure IconBytesRead16x8()
    var
        Holder: Record "Logo Holder";
    begin
        ImportPatched(Holder, 0, 1, true);
        CheckHeader(Holder, 1, 0);
    end;

    [Test]
    procedure IconOfUnits1At96IsTheFile()
    var
        Holder: Record "Logo Holder";
    begin
        ImportPatched(Holder, 1, 96, false);
        CheckIcon(Holder, 24, 16, 'image/jpeg');
        CheckHeader(Holder, 1, 96);
    end;

    // Not a measured header: the answer without the logo rule, no size.
    [Test]
    procedure IconOfUnits1At150HasNoSize()
    var
        Holder: Record "Logo Holder";
    begin
        ImportPatched(Holder, 1, 150, false);
        CheckIcon(Holder, 0, 0, 'application/octet-stream');
    end;

    [Test]
    procedure IconOfUnits0At72HasNoSize()
    var
        Holder: Record "Logo Holder";
    begin
        ImportPatched(Holder, 0, 72, false);
        CheckIcon(Holder, 0, 0, 'application/octet-stream');
    end;

    [Test]
    procedure ImportWithATextDescription()
    var
        Holder: Record "Logo Holder";
        TenantMedia: Record "Tenant Media";
        Published: Record Media;
        InS: InStream;
    begin
        LogoRow(Published);
        Published.CalcFields(Content);
        Published.Content.CreateInStream(InS);
        Holder.Pic.ImportStream(InS, 'a logo');
        TenantMedia.Get(Holder.Pic.MediaId());
        if (TenantMedia.Width <> 0) or (TenantMedia.Height <> 0) then
            Error('size %1 x %2', TenantMedia.Width, TenantMedia.Height);
    end;

    local procedure LogoRow(var Media: Record Media)
    var
        App: Record "Published Application";
    begin
        App.SetRange(ID, '3f0d7a91-52c4-4a8e-9b16-6c2e8d4f1a70');
        App.SetRange("Tenant Visible", true);
        App.FindFirst();
        if not App.Logo.HasValue() then
            Error('no logo');
        Media.SetRange(ID, App.Logo.MediaId());
        Media.FindFirst();
    end;

    local procedure Import(var Holder: Record "Logo Holder"; Description: Guid)
    var
        Published: Record Media;
        InS: InStream;
    begin
        LogoRow(Published);
        Published.CalcFields(Content);
        Published.Content.CreateInStream(InS);
        Holder.Pic.ImportStream(InS, Description);
    end;

    // The logo with the JFIF units and density replaced and, on request, a frame of 16 x 8 in place of 24 x 16.
    local procedure ImportPatched(var Holder: Record "Logo Holder"; Units: Integer; Density: Integer; Small: Boolean)
    var
        Published: Record Media;
        InS: InStream;
        OutS: OutStream;
        B: Byte;
        Value: Integer;
        Previous: Integer;
        Frame: Integer;
        I: Integer;
    begin
        LogoRow(Published);
        Published.CalcFields(Content);
        Published.Content.CreateInStream(InS);
        Holder.Raw.CreateOutStream(OutS);
        while not InS.EOS() do begin
            InS.Read(B, 1);
            I += 1;
            Value := B;
            if I = 14 then
                Value := Units;
            if (I = 16) or (I = 18) then
                Value := Density;
            if (Previous = 255) and (Value = 192) then
                Frame := I;
            if Small and (Frame > 0) then begin
                if I = Frame + 5 then
                    Value := 8;
                if I = Frame + 7 then
                    Value := 16;
            end;
            Previous := Value;
            B := Value;
            OutS.Write(B, 1);
        end;
        Holder.Raw.CreateInStream(InS);
        Holder.Pic.ImportStream(InS, CreateGuid());
    end;

    local procedure CheckHeader(var Holder: Record "Logo Holder"; Units: Integer; Density: Integer)
    var
        TenantMedia: Record "Tenant Media";
        InS: InStream;
        B: Byte;
        Value: array[18] of Integer;
        I: Integer;
    begin
        TenantMedia.Get(Holder.Pic.MediaId());
        TenantMedia.CalcFields(Content);
        TenantMedia.Content.CreateInStream(InS);
        for I := 1 to 18 do begin
            InS.Read(B, 1);
            Value[I] := B;
        end;
        if (Value[14] <> Units) or (Value[16] <> Density) or (Value[18] <> Density) then
            Error('units %1 density %2 x %3', Value[14], Value[16], Value[18]);
    end;

    local procedure CheckIcon(var Holder: Record "Logo Holder"; Width: Integer; Height: Integer; Mime: Text)
    var
        TenantMedia: Record "Tenant Media";
    begin
        TenantMedia.Get(Holder.Pic.MediaId());
        if (TenantMedia.Width <> Width) or (TenantMedia.Height <> Height) then
            Error('size %1 x %2', TenantMedia.Width, TenantMedia.Height);
        if TenantMedia."Mime Type" <> Mime then
            Error('mime %1', TenantMedia."Mime Type");
    end;
}
