codeunit 50421 "Logo Neighbor Tests"
{
    Subtype = Test;

    var
        Probe: Codeunit "Logo Probe";

    [Test]
    procedure MediaRow_jpeg()
    begin
        Probe.MediaRow('8061a000-0000-4000-9000-000000000001', 20, 12, 'image/jpeg', 323);
    end;

    [Test]
    procedure MediaRow_exif()
    begin
        Probe.MediaRow('8061a000-0000-4000-9000-000000000002', 20, 12, 'image/jpeg', 347);
    end;

    [Test]
    procedure MediaRow_prog()
    begin
        Probe.MediaRow('8061a000-0000-4000-9000-000000000003', 96, 64, 'image/jpeg', 1040);
    end;

    [Test]
    procedure MediaRow_sofone()
    begin
        Probe.MediaRow('8061a000-0000-4000-9000-000000000004', 20, 12, 'image/jpeg', 323);
    end;

    [Test]
    procedure MediaRow_png()
    begin
        Probe.MediaRow('8061a000-0000-4000-9000-000000000005', 7, 5, 'image/png', 99);
    end;

    [Test]
    procedure MediaRow_pngjpg()
    begin
        Probe.MediaRow('8061a000-0000-4000-9000-000000000006', 7, 5, 'image/png', 99);
    end;

    [Test]
    procedure MediaRow_gif()
    begin
        Probe.MediaRow('8061a000-0000-4000-9000-000000000007', 9, 6, 'image/gif', 75);
    end;

    [Test]
    procedure MediaRow_bmp()
    begin
        Probe.MediaRow('8061a000-0000-4000-9000-000000000008', 11, 4, 'image/bmp', 198);
    end;

    [Test]
    procedure MediaRow_cut()
    begin
        Probe.MediaRow('8061a000-0000-4000-9000-000000000009', 20, 12, 'image/jpeg', 107);
    end;

    [Test]
    procedure MediaRow_jpgbare()
    begin
        Probe.MediaRow('8061a000-0000-4000-9000-000000000012', 20, 12, 'image/jpeg', 291);
    end;

    [Test]
    procedure MediaRow_gifbare()
    begin
        Probe.MediaRow('8061a000-0000-4000-9000-000000000013', 9, 6, 'image/gif', 37);
    end;

    [Test]
    procedure MediaRow_bmpbare()
    begin
        Probe.MediaRow('8061a000-0000-4000-9000-000000000014', 11, 4, 'image/bmp', 54);
    end;

    [Test]
    procedure MediaRow_webp()
    begin
        Probe.MediaRow('8061a000-0000-4000-9000-000000000010', 8, 8, 'image/webp', 88);
    end;

    [Test]
    procedure NoLogo_none()
    begin
        Probe.NoLogo('8061a000-0000-4000-9000-000000000011');
    end;

    [Test]
    procedure LogoExportStream_jpeg()
    begin
        Probe.Export('8061a000-0000-4000-9000-000000000001', 323);
    end;

    [Test]
    procedure LogoExportStream_png()
    begin
        Probe.Export('8061a000-0000-4000-9000-000000000005', 99);
    end;

    [Test]
    procedure LogoExportStream_gif()
    begin
        Probe.Export('8061a000-0000-4000-9000-000000000007', 75);
    end;

    [Test]
    procedure LogoExportStream_bmp()
    begin
        Probe.Export('8061a000-0000-4000-9000-000000000008', 198);
    end;

    [Test]
    procedure LogoExportStream_cut()
    begin
        Probe.Export('8061a000-0000-4000-9000-000000000009', 107);
    end;

    [Test]
    procedure LogoExportStream_none()
    begin
        Probe.ExportNone('8061a000-0000-4000-9000-000000000011');
    end;

    [Test]
    procedure ImportText_jpeg()
    begin
        Probe.ImportText('8061a000-0000-4000-9000-000000000001', 20, 12, 'image/jpeg');
    end;

    [Test]
    procedure ImportGuidNotRead_jpeg()
    begin
        Probe.ImportGuid('8061a000-0000-4000-9000-000000000001');
    end;

    [Test]
    procedure ImportGuidRead_jpeg()
    begin
        Probe.ImportGuidRead('8061a000-0000-4000-9000-000000000001', 20, 12, 'image/jpeg');
    end;

    [Test]
    procedure ImportText_prog()
    begin
        Probe.ImportText('8061a000-0000-4000-9000-000000000003', 96, 64, 'image/jpeg');
    end;

    [Test]
    procedure ImportGuidNotRead_prog()
    begin
        Probe.ImportGuid('8061a000-0000-4000-9000-000000000003');
    end;

    [Test]
    procedure ImportGuidRead_prog()
    begin
        Probe.ImportGuidRead('8061a000-0000-4000-9000-000000000003', 96, 64, 'image/jpeg');
    end;

    [Test]
    procedure ImportText_gif()
    begin
        Probe.ImportText('8061a000-0000-4000-9000-000000000007', 9, 6, 'image/gif');
    end;

    [Test]
    procedure ImportGuidNotRead_gif()
    begin
        Probe.ImportGuid('8061a000-0000-4000-9000-000000000007');
    end;

    [Test]
    procedure ImportGuidRead_gif()
    begin
        Probe.ImportGuidRead('8061a000-0000-4000-9000-000000000007', 9, 6, 'image/gif');
    end;

    [Test]
    procedure ImportText_bmp()
    begin
        Probe.ImportText('8061a000-0000-4000-9000-000000000008', 11, 4, 'image/bmp');
    end;

    [Test]
    procedure ImportGuidNotRead_bmp()
    begin
        Probe.ImportGuid('8061a000-0000-4000-9000-000000000008');
    end;

    [Test]
    procedure ImportGuidRead_bmp()
    begin
        Probe.ImportGuidRead('8061a000-0000-4000-9000-000000000008', 11, 4, 'image/bmp');
    end;

    [Test]
    procedure ImportText_png()
    begin
        Probe.ImportText('8061a000-0000-4000-9000-000000000005', 7, 5, 'image/png');
    end;

    [Test]
    procedure ImportGuidNotRead_png()
    begin
        Probe.ImportGuid('8061a000-0000-4000-9000-000000000005');
    end;

    [Test]
    procedure ImportGuidRead_png()
    begin
        Probe.ImportGuidRead('8061a000-0000-4000-9000-000000000005', 7, 5, 'image/png');
    end;

    [Test]
    procedure ImportMimeGiven_jpeg()
    begin
        Probe.ImportMime('8061a000-0000-4000-9000-000000000001');
    end;

    [Test]
    procedure ImportIntoMediaSet_jpeg()
    begin
        Probe.ImportSet('8061a000-0000-4000-9000-000000000001');
    end;

    [Test]
    procedure IconExport_jpeg()
    begin
        Probe.IconExport('8061a000-0000-4000-9000-000000000001');
    end;

    [Test]
    procedure IconExport_prog()
    begin
        Probe.IconExport('8061a000-0000-4000-9000-000000000003');
    end;

    [Test]
    procedure IconExport_gif()
    begin
        Probe.IconExport('8061a000-0000-4000-9000-000000000007');
    end;

    [Test]
    procedure IconExport_bmp()
    begin
        Probe.IconExport('8061a000-0000-4000-9000-000000000008');
    end;

    [Test]
    procedure IconExport_png()
    begin
        Probe.IconExport('8061a000-0000-4000-9000-000000000005');
    end;

    [Test]
    procedure IconBytes_jpeg()
    begin
        Probe.ImportedBytes('8061a000-0000-4000-9000-000000000001', 1, '14;16;18;');
    end;

    [Test]
    procedure TextBytes_jpeg()
    begin
        Probe.ImportedBytes('8061a000-0000-4000-9000-000000000001', 0, '');
    end;

    [Test]
    procedure IconBytes_exif()
    begin
        Probe.ImportedBytes('8061a000-0000-4000-9000-000000000002', 1, '');
    end;

    [Test]
    procedure IconBytes_gif()
    begin
        Probe.ImportedBytes('8061a000-0000-4000-9000-000000000007', 1, '');
    end;
}
