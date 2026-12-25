codeunit 78966 "NV Tests"
{
    Subtype = Test;

    var
        S: Codeunit "NV State";
        Cut: Option None,OtherHeads,Lines;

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

    [Test]
    procedure RefTextFirstPassHeadField()
    begin
        S.Start('P', 'HeadRef', 1, 1);
        RunShape('Ref Text', '', false, false);
    end;

    [Test]
    procedure RefTextSecondPassGroup4LinkRange()
    begin
        S.Start('P', 'Group4LinkRange', 2, 2);
        RunShape('Ref Text', '', false, false);
    end;

    [Test]
    procedure RefTextGivenGroup4LinkRange()
    begin
        S.Start('', '', 0, 0);
        RunShape('Ref Text', 'Group4LinkRange', false, false);
    end;

    [Test]
    procedure RefTextRowLinkClear()
    begin
        S.Start('G', 'LinkClear', 1, 1);
        RunShape('Ref Text', '', false, false);
    end;

    [Test]
    procedure RefTextRowGroup4LinkClear()
    begin
        S.Start('G', 'Group4LinkClear', 1, 1);
        RunShape('Ref Text', '', false, false);
    end;

    [Test]
    procedure RefTextEveryPassCount()
    begin
        S.Start('P', 'Count', 1, 9);
        RunShape('Ref Text', '', false, false);
    end;

    [Test]
    procedure RefXmlFirstPassHeadField()
    begin
        S.Start('P', 'HeadRef', 1, 1);
        RunShape('Ref Xml', '', false, false);
    end;

    [Test]
    procedure RefXmlSecondPassGroup4LinkRange()
    begin
        S.Start('P', 'Group4LinkRange', 2, 2);
        RunShape('Ref Xml', '', false, false);
    end;

    [Test]
    procedure RefXmlGivenGroup4LinkRange()
    begin
        S.Start('', '', 0, 0);
        RunShape('Ref Xml', 'Group4LinkRange', false, false);
    end;

    [Test]
    procedure RefXmlRowLinkClear()
    begin
        S.Start('G', 'LinkClear', 1, 1);
        RunShape('Ref Xml', '', false, false);
    end;

    [Test]
    procedure RefXmlEveryPassCount()
    begin
        S.Start('P', 'Count', 1, 9);
        RunShape('Ref Xml', '', false, false);
    end;

    [Test]
    procedure BetweenXmlFirstPassHeadField()
    begin
        S.Start('P', 'HeadRef', 1, 1);
        RunShape('Between Xml', '', false, false);
    end;

    [Test]
    procedure BetweenXmlFirstPassFilter()
    begin
        S.Start('P', 'Filter', 1, 1);
        RunShape('Between Xml', '', false, false);
    end;

    [Test]
    procedure BetweenXmlReadFilters()
    begin
        S.Start('P', 'Read', 1, 9);
        RunShape('Between Xml', '', false, false);
    end;

    [Test]
    procedure BetweenXmlNoCode()
    begin
        S.Start('', '', 0, 0);
        RunShape('Between Xml', '', false, false);
    end;

    [Test]
    procedure TwoUpTextFirstPassHeadField()
    begin
        S.Start('P', 'HeadRef', 1, 1);
        RunShape('Two Up Text', '', false, false);
    end;

    [Test]
    procedure TwoUpTextFirstPassFilter()
    begin
        S.Start('P', 'Filter', 1, 1);
        RunShape('Two Up Text', '', false, false);
    end;

    [Test]
    procedure TwoUpTextReadFilters()
    begin
        S.Start('P', 'Read', 1, 9);
        RunShape('Two Up Text', '', false, false);
    end;

    [Test]
    procedure TwoUpTextNoCode()
    begin
        S.Start('', '', 0, 0);
        RunShape('Two Up Text', '', false, false);
    end;

    [Test]
    procedure TwoUpXmlFirstPassHeadField()
    begin
        S.Start('P', 'HeadRef', 1, 1);
        RunShape('Two Up Xml', '', false, false);
    end;

    [Test]
    procedure TwoUpXmlFirstPassFilter()
    begin
        S.Start('P', 'Filter', 1, 1);
        RunShape('Two Up Xml', '', false, false);
    end;

    [Test]
    procedure TwoUpXmlReadFilters()
    begin
        S.Start('P', 'Read', 1, 9);
        RunShape('Two Up Xml', '', false, false);
    end;

    [Test]
    procedure TwoUpXmlNoCode()
    begin
        S.Start('', '', 0, 0);
        RunShape('Two Up Xml', '', false, false);
    end;

    [Test]
    procedure TwiceOnceTextNoCode()
    begin
        S.Start('', '', 0, 0);
        RunShape('Once Text', '', true, false);
    end;

    [Test]
    procedure TwiceOnceTextLastRowFilter()
    begin
        S.Start('G', 'Filter', 2, 2);
        RunShape('Once Text', '', true, false);
    end;

    [Test]
    procedure TwiceOnceXmlNoCode()
    begin
        S.Start('', '', 0, 0);
        RunShape('Once Xml', '', true, false);
    end;

    [Test]
    procedure TwiceOnceXmlLastRowFilter()
    begin
        S.Start('G', 'Filter', 2, 2);
        RunShape('Once Xml', '', true, false);
    end;

    [Test]
    procedure OnceTextHeldCount()
    begin
        S.Start('', '', 0, 0);
        RunShape('Once Text', '', false, true);
    end;

    [Test]
    procedure OneHeadResetText()
    begin
        Cut := Cut::OtherHeads;
        S.Start('P', 'Reset', 1, 1);
        RunText('', 0);
    end;

    [Test]
    procedure FirstPassGroup4IdFilterText()
    begin
        S.Start('P', 'Group4IdFilter', 1, 1);
        RunText('', 0);
    end;

    [Test]
    procedure OneHeadResetXml()
    begin
        Cut := Cut::OtherHeads;
        S.Start('P', 'Reset', 1, 1);
        RunXml('', 0);
    end;

    [Test]
    procedure FirstPassGroup4IdFilterXml()
    begin
        S.Start('P', 'Group4IdFilter', 1, 1);
        RunXml('', 0);
    end;

    [Test]
    procedure NoLinesHeadFieldText()
    begin
        Cut := Cut::Lines;
        S.Start('P', 'HeadRef', 1, 1);
        RunShape('Ref Text', '', false, false);
    end;

    [Test]
    procedure NoLinesHeadFieldXml()
    begin
        Cut := Cut::Lines;
        S.Start('P', 'HeadRef', 1, 1);
        RunShape('Ref Xml', '', false, false);
    end;

    [Test]
    procedure SecondPassCountSameRows()
    begin
        S.Start('P', 'Same Count', 1, 2);
        RunText('', 0);
    end;

    [Test]
    procedure SecondPassCountOtherRows()
    begin
        S.Start('P', 'Other Count', 1, 2);
        RunText('', 0);
    end;

    [Test]
    procedure SecondPassIsEmptySameRows()
    begin
        S.Start('P', 'Same IsEmpty', 1, 2);
        RunText('', 0);
    end;

    [Test]
    procedure SecondPassIsEmptyOtherRows()
    begin
        S.Start('P', 'Other IsEmpty', 1, 2);
        RunText('', 0);
    end;

    [Test]
    procedure SecondPassWalkSameRows()
    begin
        S.Start('P', 'Same Walk', 1, 2);
        RunText('', 0);
    end;

    [Test]
    procedure SecondPassWalkOtherRows()
    begin
        S.Start('P', 'Other Walk', 1, 2);
        RunText('', 0);
    end;

    [Test]
    procedure SecondPassFindLastSameRows()
    begin
        S.Start('P', 'Same FindLast', 1, 2);
        RunText('', 0);
    end;

    [Test]
    procedure SecondPassFindLastOtherRows()
    begin
        S.Start('P', 'Other FindLast', 1, 2);
        RunText('', 0);
    end;

    [Test]
    procedure SecondPassCalcSumsSameRows()
    begin
        S.Start('P', 'Same CalcSums', 1, 2);
        RunText('', 0);
    end;

    [Test]
    procedure SecondPassCalcSumsOtherRows()
    begin
        S.Start('P', 'Other CalcSums', 1, 2);
        RunText('', 0);
    end;

    [Test]
    procedure SecondPassWalkOtherRowsXml()
    begin
        S.Start('P', 'Other Walk', 1, 2);
        RunXml('', 0);
    end;

    [Test]
    procedure SecondPassWalkSameRowsXml()
    begin
        S.Start('P', 'Same Walk', 1, 2);
        RunXml('', 0);
    end;

    [Test]
    procedure SecondPassKeyBackText()
    begin
        S.Start('P', 'KeyBack', 1, 2);
        RunText('', 0);
    end;

    [Test]
    procedure SecondPassKeyBackXml()
    begin
        S.Start('P', 'KeyBack', 1, 2);
        RunXml('', 0);
    end;

    [Test]
    procedure SecondPassDirectionBackText()
    begin
        S.Start('P', 'DirectionBack', 1, 2);
        RunText('', 0);
    end;

    [Test]
    procedure SecondPassDirectionBackXml()
    begin
        S.Start('P', 'DirectionBack', 1, 2);
        RunXml('', 0);
    end;

    [Test]
    procedure SecondPassMarkedOnlyBackText()
    begin
        S.Start('P', 'MarkedOnlyBack', 1, 2);
        RunText('', 0);
    end;

    [Test]
    procedure SecondPassMarkedOnlyBackXml()
    begin
        S.Start('P', 'MarkedOnlyBack', 1, 2);
        RunXml('', 0);
    end;

    [Test]
    procedure ViewHeldFilters()
    begin
        S.Start('', '', 0, 0);
        RunHeldFilters();
    end;

    [Test]
    procedure ViewHeldFiltersGroup4Left()
    begin
        S.Start('P', 'Group4', 2, 2);
        RunHeldFilters();
    end;

    local procedure RunShape(Name: Text; Given: Text; Twice: Boolean; Held: Boolean)
    var
        Shapes: Codeunit "NV Shapes";
    begin
        Seed();
        Shapes.RunPort(Name, Given, Twice, Held);
    end;

    local procedure RunHeldFilters()
    var
        TempBlob: Codeunit "Temp Blob";
        Port: XmlPort "NV View";
        OutS: OutStream;
    begin
        Seed();
        TempBlob.CreateOutStream(OutS);
        Port.SetDestination(OutS);
        Port.Export();
        Error('rows=%1 held=%2', S.Got(), Port.HeldFilters());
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
        M: Record "NV Mid";
    begin
        H.Id := 10;
        H.Ref := 10;
        H.Insert();
        H.Id := 20;
        H.Ref := 20;
        H.Insert();
        M.Id := 1010;
        M.Parent := 10;
        M.Insert();
        M.Id := 2010;
        M.Parent := 20;
        M.Insert();
        AddLine(110, 10, 2);
        AddLine(120, 10, 1);
        AddLine(210, 20, 2);
        AddLine(220, 20, 1);
        CutRows();
    end;

    local procedure CutRows()
    var
        H: Record "NV Head";
        L: Record "NV Line";
    begin
        case Cut of
            Cut::OtherHeads:
                begin
                    H.SetFilter(Id, '<>10');
                    H.DeleteAll();
                    L.SetFilter(Parent, '<>10');
                    L.DeleteAll();
                end;
            Cut::Lines:
                L.DeleteAll();
        end;
        Clear(Cut);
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
