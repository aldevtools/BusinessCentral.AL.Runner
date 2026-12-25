codeunit 78966 "NV Tests"
{
    Subtype = Test;

    var
        S: Codeunit "NV State";

    [Test]
    procedure FirstPassFilter()
    begin
        S.Start('P', 'Filter', 1, 1);
        RunXml('', 0);
    end;

    [Test]
    procedure FirstPassKey()
    begin
        S.Start('P', 'Key', 1, 1);
        RunXml('', 0);
    end;

    [Test]
    procedure FirstPassDescending()
    begin
        S.Start('P', 'Descending', 1, 1);
        RunXml('', 0);
    end;

    [Test]
    procedure FirstPassReset()
    begin
        S.Start('P', 'Reset', 1, 1);
        RunXml('', 0);
    end;

    [Test]
    procedure FirstPassLinkField()
    begin
        S.Start('P', 'LinkField', 1, 1);
        RunXml('', 0);
    end;

    [Test]
    procedure FirstPassGroup2Filter()
    begin
        S.Start('P', 'Group2Filter', 1, 1);
        RunXml('', 0);
    end;

    [Test]
    procedure EveryPassFilter()
    begin
        S.Start('P', 'Filter', 1, 9);
        RunXml('', 0);
    end;

    [Test]
    procedure EveryPassFilterText()
    begin
        S.Start('P', 'Filter', 1, 9);
        RunText('', 0);
    end;

    [Test]
    procedure FirstPassFilterText()
    begin
        S.Start('P', 'Filter', 1, 1);
        RunText('', 0);
    end;

    [Test]
    procedure FirstPassFilterView()
    begin
        S.Start('P', 'Filter', 1, 1);
        RunView('', 0);
    end;

    [Test]
    procedure RowTriggerFilter()
    begin
        S.Start('G', 'Filter', 1, 1);
        RunXml('', 0);
    end;

    [Test]
    procedure HeadTriggerFilter()
    begin
        S.Start('A', 'Filter', 1, 1);
        RunXml('', 0);
    end;

    [Test]
    procedure PreXmlPortFilter()
    begin
        S.Start('I', 'Filter', 1, 1);
        RunXml('', 0);
    end;

    [Test]
    procedure NoCode()
    begin
        S.Start('', '', 0, 0);
        RunXml('', 0);
    end;

    [Test]
    procedure GivenFilter()
    begin
        S.Start('', '', 0, 0);
        RunXml('Filter', 0);
    end;

    [Test]
    procedure GivenLinkFieldFilter()
    begin
        S.Start('', '', 0, 0);
        RunXml('LinkField', 0);
    end;

    [Test]
    procedure GivenGroup2Filter()
    begin
        S.Start('', '', 0, 0);
        RunXml('Group2Filter', 0);
    end;

    [Test]
    procedure ReadFilters()
    begin
        S.Start('P', 'Read', 1, 9);
        RunXml('', 0);
    end;

    [Test]
    procedure ReadFiltersOfCopy()
    begin
        S.Start('P', 'CopyRead', 1, 9);
        RunXml('', 0);
    end;

    [Test]
    procedure ReadGivenFilters()
    begin
        S.Start('P', 'Read', 1, 9);
        RunXml('Filter', 0);
    end;

    [Test]
    procedure TwiceNoCode()
    begin
        S.Start('', '', 0, 0);
        RunXml('', 1);
    end;

    [Test]
    procedure TwiceGivenGroup2()
    begin
        S.Start('', '', 0, 0);
        RunXml('Group2Filter', 1);
    end;

    [Test]
    procedure TwiceGivenGroup2Stay()
    begin
        S.Start('', '', 0, 0);
        RunXml('Group2Stay', 1);
    end;

    [Test]
    procedure TwiceLastPassFilter()
    begin
        S.Start('P', 'Filter', 2, 2);
        RunXml('', 1);
    end;

    [Test]
    procedure TwiceLastPassGroup2Filter()
    begin
        S.Start('P', 'Group2Filter', 2, 2);
        RunXml('', 1);
    end;

    [Test]
    procedure TwiceLastPassGroup2Stay()
    begin
        S.Start('P', 'Group2Stay', 2, 2);
        RunXml('', 1);
    end;

    [Test]
    procedure TwiceLastPassGroup2FilterStay()
    begin
        S.Start('P', 'Group2FilterStay', 2, 2);
        RunXml('', 1);
    end;

    [Test]
    procedure TwiceLastPassDescending()
    begin
        S.Start('P', 'Descending', 2, 2);
        RunXml('', 1);
    end;

    [Test]
    procedure TwiceLastPassGroup2FilterText()
    begin
        S.Start('P', 'Group2Filter', 2, 2);
        RunText('', 1);
    end;

    [Test]
    procedure TwiceGivenGroup2LastPassReset()
    begin
        S.Start('P', 'Reset', 2, 2);
        RunXml('Group2Filter', 1);
    end;

    [Test]
    procedure TwiceGivenBetween()
    begin
        S.Start('P', 'Filter', 2, 2);
        RunXml('Group2Filter', 2);
    end;

    [Test]
    procedure ThriceFilterThenGroup2Filter()
    begin
        S.Start('P', 'FilterThenGroup2Filter', 2, 4);
        RunXml('', 3);
    end;

    [Test]
    procedure TwiceLastPassGroup2FilterKey()
    begin
        S.Start('P', 'Group2FilterKey', 2, 2);
        RunXml('', 1);
    end;

    [Test]
    procedure TwiceGivenLinkRangeLastPassLinkText()
    begin
        S.Start('P', 'Group2FilterLinkText', 2, 2);
        RunXml('LinkRange', 1);
    end;

    [Test]
    procedure TwiceGivenLinkRangeLastPassLinkEnds()
    begin
        S.Start('P', 'Group2FilterLinkEnds', 2, 2);
        RunXml('LinkRange', 1);
    end;

    [Test]
    procedure TwiceLastPassGroup4()
    begin
        S.Start('P', 'Group4', 2, 2);
        RunXml('', 1);
    end;

    [Test]
    procedure TwiceLastPassGroup2FilterGroup4()
    begin
        S.Start('P', 'Group2FilterGroup4', 2, 2);
        RunXml('', 1);
    end;

    [Test]
    procedure ThriceFilterThenGroup2FilterText()
    begin
        S.Start('P', 'FilterThenGroup2Filter', 2, 4);
        RunText('', 3);
    end;

    [Test]
    procedure TwiceLastPassGroup2FilterKeyText()
    begin
        S.Start('P', 'Group2FilterKey', 2, 2);
        RunText('', 1);
    end;

    [Test]
    procedure TwiceGivenLinkRangeLastPassLinkTextText()
    begin
        S.Start('P', 'Group2FilterLinkText', 2, 2);
        RunText('LinkRange', 1);
    end;

    [Test]
    procedure TwiceGivenLinkRangeLastPassLinkEndsText()
    begin
        S.Start('P', 'Group2FilterLinkEnds', 2, 2);
        RunText('LinkRange', 1);
    end;

    [Test]
    procedure TwiceLastPassGroup4Text()
    begin
        S.Start('P', 'Group4', 2, 2);
        RunText('', 1);
    end;

    [Test]
    procedure TwiceLastPassGroup2FilterGroup4Text()
    begin
        S.Start('P', 'Group2FilterGroup4', 2, 2);
        RunText('', 1);
    end;

    local procedure RunXml(Given: Text; More: Integer)
    var
        L: Record "NV Line";
        TempBlob: Codeunit "Temp Blob";
        Port: XmlPort "NV Xml";
        OutS: OutStream;
    begin
        Seed();
        S.Act(Given, L);
        Port.SetTableView(L);
        TempBlob.CreateOutStream(OutS);
        Port.SetDestination(OutS);
        Port.Export();
        if More = 2 then
            Port.SetTableView(L);
        if More > 0 then begin
            Port.SetDestination(OutS);
            Port.Export();
        end;
        if More = 3 then begin
            Port.SetDestination(OutS);
            Port.Export();
        end;
        Error('rows=%1', S.Got());
    end;

    local procedure RunText(Given: Text; More: Integer)
    var
        L: Record "NV Line";
        TempBlob: Codeunit "Temp Blob";
        Port: XmlPort "NV Text";
        OutS: OutStream;
    begin
        Seed();
        S.Act(Given, L);
        Port.SetTableView(L);
        TempBlob.CreateOutStream(OutS);
        Port.SetDestination(OutS);
        Port.Export();
        if More = 2 then
            Port.SetTableView(L);
        if More > 0 then begin
            Port.SetDestination(OutS);
            Port.Export();
        end;
        if More = 3 then begin
            Port.SetDestination(OutS);
            Port.Export();
        end;
        Error('rows=%1', S.Got());
    end;

    local procedure RunView(Given: Text; More: Integer)
    var
        L: Record "NV Line";
        TempBlob: Codeunit "Temp Blob";
        Port: XmlPort "NV View";
        OutS: OutStream;
    begin
        Seed();
        S.Act(Given, L);
        Port.SetTableView(L);
        TempBlob.CreateOutStream(OutS);
        Port.SetDestination(OutS);
        Port.Export();
        if More = 2 then
            Port.SetTableView(L);
        if More > 0 then begin
            Port.SetDestination(OutS);
            Port.Export();
        end;
        Error('rows=%1', S.Got());
    end;

    local procedure Seed()
    var
        H: Record "NV Head";
    begin
        H.Id := 10;
        H.Insert();
        H.Id := 20;
        H.Insert();
        AddLine(110, 10, 2);
        AddLine(120, 10, 1);
        AddLine(210, 20, 2);
        AddLine(220, 20, 1);
    end;

    local procedure AddLine(Id: Integer; Parent: Integer; Other: Integer)
    var
        L: Record "NV Line";
    begin
        L.Id := Id;
        L.Parent := Parent;
        L.Other := Other;
        L.Insert();
    end;
}
