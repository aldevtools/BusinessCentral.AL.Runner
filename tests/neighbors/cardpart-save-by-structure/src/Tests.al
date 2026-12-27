// Each test expects the value the head should show: SECOND where the host reads its row again before the second
// scan, FIRST where it keeps its old row.
codeunit 78622 "Nb Tests"
{
    Subtype = Test;

    [Test]
    procedure Served_PlainPageNoExtension()
    var
        Page: TestPage "Nb Plain";
    begin
        Page.OpenNew();
        Page.No.SetValue('A');
        Page.Description.SetValue('READY');
        Page.Scan.Value('ORDER-1');
        Page.Cue.NewPackage.DrillDown();
        Page.Scan.Value('ORDER-2');
        Expect(Page.ScannedPackage.Value(), 'SECOND');
    end;

    [Test]
    procedure Served_ExtensionAddsAField()
    var
        Page: TestPage "Nb Extended";
    begin
        Page.OpenNew();
        Page.No.SetValue('B');
        Page.Description.SetValue('READY');
        Page.Scan.Value('ORDER-1');
        Page.Cue.NewPackage.DrillDown();
        Page.Scan.Value('ORDER-2');
        Expect(Page.ScannedPackage.Value(), 'SECOND');
    end;

    [Test]
    procedure Main_ScanWithoutUpdate()
    var
        Page: TestPage "Nb Plain";
    begin
        Page.OpenNew();
        Page.No.SetValue('C');
        Page.Description.SetValue('READY');
        Page.Scan.Value('NOUPDATE');
        Page.Cue.NewPackage.DrillDown();
        Page.Scan.Value('ORDER-2');
        Expect(Page.ScannedPackage.Value(), 'FIRST');
    end;

    [Test]
    procedure Main_ScanWithoutModify()
    var
        Page: TestPage "Nb Plain";
    begin
        Page.OpenNew();
        Page.No.SetValue('D');
        Page.Description.SetValue('READY');
        Page.Scan.Value('NOMODIFY');
        Page.Cue.NewPackage.DrillDown();
        Page.Scan.Value('ORDER-2');
        Expect(Page.ScannedPackage.Value(), 'FIRST');
    end;

    [Test]
    procedure Main_HostOnAfterGetRecord()
    var
        Page: TestPage "Nb Host Row Trigger";
    begin
        Page.OpenNew();
        Page.No.SetValue('E');
        Page.Description.SetValue('READY');
        Page.Scan.Value('ORDER-1');
        Page.Cue.NewPackage.DrillDown();
        Page.Scan.Value('ORDER-2');
        Expect(Page.ScannedPackage.Value(), 'FIRST');
    end;

    [Test]
    procedure Main_PartWithRowTrigger()
    var
        Page: TestPage "Nb Part Row Trigger";
    begin
        Page.OpenNew();
        Page.No.SetValue('F');
        Page.Description.SetValue('READY');
        Page.Scan.Value('ORDER-1');
        Page.Cue.NewPackage.DrillDown();
        Page.Scan.Value('ORDER-2');
        Expect(Page.ScannedPackage.Value(), 'FIRST');
    end;

    [Test]
    procedure Main_UnlinkedPart()
    var
        Page: TestPage "Nb Unlinked Part";
    begin
        Page.OpenNew();
        Page.No.SetValue('G');
        Page.Description.SetValue('READY');
        Page.Scan.Value('ORDER-1');
        Page.Cue.NewPackage.DrillDown();
        Page.Scan.Value('ORDER-2');
        Expect(Page.ScannedPackage.Value(), 'FIRST');
    end;

    [Test]
    procedure Main_HiddenPart()
    var
        Page: TestPage "Nb Hidden Part";
    begin
        Page.OpenNew();
        Page.No.SetValue('H');
        Page.Description.SetValue('READY');
        Page.Scan.Value('ORDER-1');
        Page.Cue.NewPackage.DrillDown();
        Page.Scan.Value('ORDER-2');
        Expect(Page.ScannedPackage.Value(), 'FIRST');
    end;

    [Test]
    procedure Main_Subscriber()
    var
        Page: TestPage "Nb Subscribed";
    begin
        Page.OpenNew();
        Page.No.SetValue('I');
        Page.Description.SetValue('READY');
        Page.Scan.Value('ORDER-1');
        Page.Cue.NewPackage.DrillDown();
        Page.Scan.Value('ORDER-2');
        Expect(Page.ScannedPackage.Value(), 'FIRST');
    end;

    [Test]
    procedure Main_ExtensionWithTrigger()
    var
        Page: TestPage "Nb Extension Trigger";
    begin
        Page.OpenNew();
        Page.No.SetValue('J');
        Page.Description.SetValue('READY');
        Page.Scan.Value('ORDER-1');
        Page.Cue.NewPackage.DrillDown();
        Page.Scan.Value('ORDER-2');
        Expect(Page.ScannedPackage.Value(), 'FIRST');
    end;

    [Test]
    procedure Main_ExtensionAddsAVariable()
    var
        Page: TestPage "Nb Extension Variable";
    begin
        Page.OpenNew();
        Page.No.SetValue('K');
        Page.Description.SetValue('READY');
        Page.Scan.Value('ORDER-1');
        Page.Cue.NewPackage.DrillDown();
        Page.Scan.Value('ORDER-2');
        Expect(Page.ScannedPackage.Value(), 'FIRST');
    end;

    [Test]
    procedure Main_SetValueAfterDrilldown()
    var
        Page: TestPage "Nb Plain";
    begin
        Page.OpenNew();
        Page.No.SetValue('L');
        Page.Description.SetValue('READY');
        Page.Scan.Value('ORDER-1');
        Page.Cue.NewPackage.DrillDown();
        Page.Scan.SetValue('ORDER-2');
        Expect(Page.ScannedPackage.Value(), 'FIRST');
    end;

    local procedure Expect(Actual: Text; Wanted: Text)
    begin
        if Actual <> Wanted then
            Error('Scanned Package is %1, wanted %2', Actual, Wanted);
    end;
}
