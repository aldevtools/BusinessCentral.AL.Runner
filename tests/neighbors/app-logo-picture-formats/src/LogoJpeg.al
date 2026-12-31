table 50000 "Logo Holder"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Pic; Media) { }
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

    // Valid on the 29 series, the default target of this app: a read of the icon's bytes depends on the host.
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

    [Test]
    procedure IconBytesRead()
    var
        Holder: Record "Logo Holder";
        TenantMedia: Record "Tenant Media";
        InS: InStream;
        B: Byte;
    begin
        Import(Holder, CreateGuid());
        TenantMedia.Get(Holder.Pic.MediaId());
        TenantMedia.CalcFields(Content);
        TenantMedia.Content.CreateInStream(InS);
        InS.Read(B);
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
