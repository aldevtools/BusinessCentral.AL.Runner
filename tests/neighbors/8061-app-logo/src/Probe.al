table 50422 "Logo Holder"
{
    fields
    {
        field(1; K; Integer) { }
        field(2; Pic; Media) { }
        field(3; Pics; MediaSet) { }
    }
    keys
    {
        key(PK; K) { }
    }
}

codeunit 50420 "Logo Probe"
{
    procedure Find(AppId: Guid; var App: Record "Published Application")
    begin
        App.SetRange(ID, AppId);
        App.SetRange("Tenant Visible", true);
        if not App.FindFirst() then
            Error('no row');
    end;

    local procedure Logo(AppId: Guid; var Media: Record Media)
    var
        App: Record "Published Application";
    begin
        Find(AppId, App);
        if not App.Logo.HasValue() then
            Error('no logo');
        Media.SetRange(ID, App.Logo.MediaId());
        if not Media.FindFirst() then
            Error('no media row');
    end;

    local procedure Length(var InS: InStream) N: Integer
    var
        B: Byte;
    begin
        while not InS.EOS() do begin
            InS.Read(B);
            N += 1;
        end;
    end;

    procedure MediaRow(AppId: Guid; W: Integer; H: Integer; Mime: Text; Size: Integer)
    var
        Media: Record Media;
        InS: InStream;
        N: Integer;
    begin
        Logo(AppId, Media);
        if (Media."Mime Type" <> Mime) or (Media.Width <> W) or (Media.Height <> H) then
            Error('%1 %2 x %3', Media."Mime Type", Media.Width, Media.Height);
        Media.CalcFields(Content);
        Media.Content.CreateInStream(InS);
        N := Length(InS);
        if N <> Size then
            Error('length %1', N);
    end;

    procedure NoLogo(AppId: Guid)
    var
        App: Record "Published Application";
    begin
        Find(AppId, App);
        if App.Logo.HasValue() then
            Error('logo');
    end;

    procedure Export(AppId: Guid; Size: Integer)
    var
        App: Record "Published Application";
        Blob: Codeunit "Logo Blob";
    begin
        Find(AppId, App);
        Blob.Check(App, Size);
    end;

    procedure ExportNone(AppId: Guid)
    var
        App: Record "Published Application";
        Holder: Record "Logo Buffer" temporary;
        OutS: OutStream;
    begin
        Find(AppId, App);
        Holder.Data.CreateOutStream(OutS);
        if App.Logo.ExportStream(OutS) then
            Error('exported');
    end;

    local procedure Import(AppId: Guid; var Holder: Record "Logo Holder"; Kind: Integer)
    var
        Media: Record Media;
        InS: InStream;
    begin
        Logo(AppId, Media);
        Media.CalcFields(Content);
        Media.Content.CreateInStream(InS);
        Holder.DeleteAll();
        Holder.K := 1;
        case Kind of
            0:
                Holder.Pic.ImportStream(InS, 'probe');
            1:
                Holder.Pic.ImportStream(InS, AppId);
            2:
                Holder.Pic.ImportStream(InS, 'probe', 'image/x-own');
            3:
                Holder.Pics.ImportStream(InS, 'probe');
        end;
        Holder.Insert();
    end;

    local procedure Row(MediaId: Guid; W: Integer; H: Integer; Mime: Text)
    var
        TenantMedia: Record "Tenant Media";
    begin
        TenantMedia.SetRange(ID, MediaId);
        TenantMedia.FindFirst();
        if (TenantMedia."Mime Type" <> Mime) or (TenantMedia.Width <> W) or (TenantMedia.Height <> H) then
            Error('%1 %2 x %3', TenantMedia."Mime Type", TenantMedia.Width, TenantMedia.Height);
    end;

    procedure ImportText(AppId: Guid; W: Integer; H: Integer; Mime: Text)
    var
        Holder: Record "Logo Holder";
    begin
        Import(AppId, Holder, 0);
        Row(Holder.Pic.MediaId(), W, H, Mime);
    end;

    procedure ImportGuid(AppId: Guid)
    var
        Holder: Record "Logo Holder";
    begin
        Import(AppId, Holder, 1);
        if not Holder.Pic.HasValue() then
            Error('no value');
    end;

    procedure ImportGuidRead(AppId: Guid; W: Integer; H: Integer; Mime: Text)
    var
        Holder: Record "Logo Holder";
    begin
        Import(AppId, Holder, 1);
        Row(Holder.Pic.MediaId(), W, H, Mime);
    end;

    procedure IconExport(AppId: Guid)
    var
        Holder: Record "Logo Holder";
        Buffer: Record "Logo Buffer" temporary;
        OutS: OutStream;
    begin
        Import(AppId, Holder, 1);
        Buffer.Data.CreateOutStream(OutS);
        if not Holder.Pic.ExportStream(OutS) then
            Error('not exported');
    end;

    // The 1-based positions where the imported media's content differs from the logo file.
    procedure ImportedBytes(AppId: Guid; Kind: Integer; Expected: Text)
    var
        Holder: Record "Logo Holder";
        Media: Record Media;
        Stored: Record "Tenant Media";
        SourceIn: InStream;
        StoredIn: InStream;
        X: Byte;
        Y: Byte;
        I: Integer;
        Positions: Text;
    begin
        Import(AppId, Holder, Kind);
        Logo(AppId, Media);
        Media.CalcFields(Content);
        Media.Content.CreateInStream(SourceIn);
        Stored.SetRange(ID, Holder.Pic.MediaId());
        Stored.FindFirst();
        Stored.CalcFields(Content);
        Stored.Content.CreateInStream(StoredIn);
        while not (SourceIn.EOS() or StoredIn.EOS()) do begin
            SourceIn.Read(X);
            StoredIn.Read(Y);
            I += 1;
            if X <> Y then
                Positions += Format(I) + ';';
        end;
        if Positions <> Expected then
            Error('differs at %1', Positions);
    end;

    procedure ImportMime(AppId: Guid)
    var
        Holder: Record "Logo Holder";
    begin
        Import(AppId, Holder, 2);
        Row(Holder.Pic.MediaId(), 0, 0, 'image/x-own');
    end;

    procedure ImportSet(AppId: Guid)
    var
        Holder: Record "Logo Holder";
    begin
        Import(AppId, Holder, 3);
        // main: a two argument import with no MIME type into a set (al-vm platform/tenant_media_row.rs)
        Row(Holder.Pics.Item(1), 0, 0, 'application/octet-stream');
    end;
}

table 50423 "Logo Buffer"
{
    fields
    {
        field(1; K; Integer) { }
        field(2; Data; Blob) { }
    }
    keys
    {
        key(PK; K) { }
    }
}

codeunit 50424 "Logo Blob"
{
    procedure Check(App: Record "Published Application"; Size: Integer)
    var
        Holder: Record "Logo Buffer" temporary;
        OutS: OutStream;
        InS: InStream;
        B: Byte;
        N: Integer;
    begin
        Holder.Data.CreateOutStream(OutS);
        if not App.Logo.ExportStream(OutS) then
            Error('not exported');
        Holder.Data.CreateInStream(InS);
        while not InS.EOS() do begin
            InS.Read(B);
            N += 1;
        end;
        if N <> Size then
            Error('length %1', N);
    end;
}
