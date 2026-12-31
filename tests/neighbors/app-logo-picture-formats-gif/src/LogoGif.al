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

    // The values of the 29 series, which the CI job of the neighbor apps runs.
    [Test]
    procedure PublishedLogoRow()
    var
        Media: Record Media;
    begin
        LogoRow(Media);
        if (Media.Width <> 16) or (Media.Height <> 8) then
            Error('size %1 x %2', Media.Width, Media.Height);
        if Media."Mime Type" <> 'image/gif' then
            Error('mime %1', Media."Mime Type");
    end;

    [Test]
    procedure IconWithAGuidDescription()
    var
        Holder: Record "Logo Holder";
        TenantMedia: Record "Tenant Media";
        Published: Record Media;
        InS: InStream;
    begin
        LogoRow(Published);
        Published.CalcFields(Content);
        Published.Content.CreateInStream(InS);
        Holder.Pic.ImportStream(InS, CreateGuid());
        TenantMedia.Get(Holder.Pic.MediaId());
        if (TenantMedia.Width <> 16) or (TenantMedia.Height <> 8) then
            Error('size %1 x %2', TenantMedia.Width, TenantMedia.Height);
        if TenantMedia."Mime Type" <> 'image/gif' then
            Error('mime %1', TenantMedia."Mime Type");
    end;

    local procedure LogoRow(var Media: Record Media)
    var
        App: Record "Published Application";
    begin
        App.SetRange(ID, '8b2a4c06-1d9f-4e37-a5c8-0f7b3e9d6a21');
        App.SetRange("Tenant Visible", true);
        App.FindFirst();
        if not App.Logo.HasValue() then
            Error('no logo');
        Media.SetRange(ID, App.Logo.MediaId());
        Media.FindFirst();
    end;
}
