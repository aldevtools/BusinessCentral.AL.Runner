// The round 3 cells of issue 12531 (BC 28.5): XpBlankNsCountPorts.al and XpBlankNsBodyPorts.al. `"U` stands for `"urn:lt-xn`.
codeunit 69264 "NB31 Count Cells"
{
    Subtype = Test;

    [Test]
    procedure E3Root1()
    begin
        Export(69320, '<Root xmlns:ns1="U" xmlns:ns2="U2" xmlns:ns3="U3" xmlns="U">|  <ns1:N1 />|  <ns2:N2 />|  <ns3:N3 />|  <B />|  <O />|  <ns2:G>|    <ns3:GN />|    <GB />|    <GO />|  </ns2:G>|</Root>|');
    end;

    [Test]
    procedure E3Root3()
    begin
        Export(69321, '<Root xmlns:ns1="U" xmlns:ns2="U2" xmlns:ns3="U3" xmlns="U3">|  <ns1:N1 />|  <ns2:N2 />|  <ns3:N3 />|  <B />|  <O />|</Root>|');
    end;

    [Test]
    procedure E3RootBlank()
    begin
        Export(69322, '<Root xmlns:ns1="U" xmlns:ns2="U2" xmlns:ns3="U3" xmlns="U-e">|  <ns1:N1 />|  <ns2:N2 />|  <ns3:N3 />|  <B />|  <O />|  <ns2:G>|    <ns3:GN />|    <GB />|    <GO />|  </ns2:G>|</Root>|');
    end;

    [Test]
    procedure E3RootOmitted()
    begin
        Export(69323, '<Root xmlns:ns1="U" xmlns:ns2="U2" xmlns:ns3="U3" xmlns="U-e">|  <ns1:N1 />|  <ns2:N2 />|  <ns3:N3 />|  <B />|  <O />|  <ns2:G>|    <ns3:GN />|    <GB />|    <GO />|  </ns2:G>|</Root>|');
    end;

    [Test]
    procedure E4Root1SharedUri()
    begin
        Export(69324, '<Root xmlns:ns1="U" xmlns:ns2="U2" xmlns:ns3="U" xmlns:ns4="U4" xmlns="U">|  <ns1:N1 />|  <ns2:N2 />|  <ns3:N3 />|  <ns4:N4 />|  <B />|  <O />|</Root>|');
    end;

    [Test]
    procedure E4Root4SharedUri()
    begin
        Export(69325, '<Root xmlns:ns1="U" xmlns:ns2="U2" xmlns:ns3="U2" xmlns:ns4="U4" xmlns="U4">|  <ns1:N1 />|  <ns2:N2 />|  <ns3:N3 />|  <ns4:N4 />|  <B />|  <O />|</Root>|');
    end;

    [Test]
    procedure E4RootBlankSharedUri()
    begin
        Export(69326, '<Root xmlns:ns1="U" xmlns:ns2="U2" xmlns:ns3="U2" xmlns:ns4="U4" xmlns="U-e">|  <ns1:N1 />|  <ns2:N2 />|  <ns3:N3 />|  <ns4:N4 />|  <B />|  <O />|</Root>|');
    end;

    [Test]
    procedure E2Root1()
    begin
        Export(69327, '<Root xmlns:ns1="U" xmlns:ns2="U2" xmlns="U">|  <ns1:N1 />|  <ns2:N2 />|  <B />|  <O />|</Root>|');
    end;

    [Test]
    procedure E2Root2SharedUri()
    begin
        Export(69328, '<Root xmlns:ns1="U" xmlns:ns2="U" xmlns="U">|  <ns1:N1 />|  <ns2:N2 />|  <B />|  <O />|</Root>|');
    end;

    [Test]
    procedure E2RootBlank()
    begin
        Export(69329, '<Root xmlns:ns1="U" xmlns:ns2="U2" xmlns="U-e">|  <ns1:N1 />|  <ns2:N2 />|  <B />|  <O />|</Root>|');
    end;

    [Test]
    procedure E1RootBlank()
    begin
        Export(69330, '<Root xmlns:ns1="U" xmlns="U-e">|  <ns1:N1 />|  <B />|  <O />|</Root>|');
    end;

    [Test]
    procedure EntryUriRoot1()
    begin
        Export(69331, '<Root xmlns:ns1="U-e" xmlns="U-e">|  <ns1:N1 />|  <B />|  <O />|</Root>|');
    end;

    [Test]
    procedure EntryUriRootBlank()
    begin
        Export(69332, '<Root xmlns:ns1="U-e" xmlns="U-e">|  <ns1:N1 />|  <B />|  <O />|</Root>|');
    end;

    [Test]
    procedure EntryUriOfTwoRoot1()
    begin
        Export(69333, '<Root xmlns:ns1="U-e" xmlns:ns2="U2" xmlns:ns3="U-e" xmlns="U-e">|  <ns1:N1 />|  <ns2:N2 />|  <ns3:N3 />|  <B />|  <O />|</Root>|');
    end;

    [Test]
    procedure EntryUriOfTwoRoot2()
    begin
        Export(69334, '<Root xmlns:ns1="U-e" xmlns:ns2="U2" xmlns:ns3="U-e" xmlns="U2">|  <ns1:N1 />|  <ns2:N2 />|  <ns3:N3 />|  <B />|  <O />|</Root>|');
    end;

    [Test]
    procedure EntryUriOfTwoRootBlank()
    begin
        Export(69335, '<Root xmlns:ns1="U-e" xmlns:ns2="U2" xmlns:ns3="U-e" xmlns="U-e">|  <ns1:N1 />|  <ns2:N2 />|  <ns3:N3 />|  <B />|  <O />|</Root>|');
    end;

    [Test]
    procedure E3Tables()
    begin
        Export(69336, '<Root xmlns:ns1="U" xmlns:ns2="U2" xmlns:ns3="U3" xmlns="U">|  <ns2:RN K="1">|    <ns1:F1>1</ns1:F1>|    <ns3:F3>1</ns3:F3>|    <FB>1</FB>|    <FO>1</FO>|  </ns2:RN>|  <RB>|    <ns2:BN>2</ns2:BN>|    <BB>2</BB>|  </RB>|</Root>|');
    end;

    [Test]
    procedure E1TableRoot()
    begin
        Export(69337, '<Root xmlns:ns1="U" xmlns="U">|  <ns1:FN>1</ns1:FN>|  <FB>1</FB>|  <FO>1</FO>|</Root>|');
    end;

    [Test]
    procedure E3TableRootBlank()
    begin
        Export(69338, '<Root xmlns:ns1="U" xmlns:ns2="U2" xmlns:ns3="U3" xmlns="U-e">|  <ns1:F1>1</ns1:F1>|  <ns3:F3>1</ns3:F3>|  <FB>1</FB>|  <FO>1</FO>|</Root>|');
    end;

    [Test]
    procedure N3Root3()
    begin
        Export(69340, '<ns3:Root xmlns:ns1="U" xmlns:ns2="U2" xmlns:ns3="U3">|  <ns1:N1 />|  <ns2:N2 />|  <ns3:N3 />|  <B />|  <O />|</ns3:Root>|');
    end;

    [Test]
    procedure N3RootBlankSharedUri()
    begin
        Export(69341, '<Root xmlns:ns1="U" xmlns:ns2="U2" xmlns:ns3="U">|  <ns1:N1 />|  <ns2:N2 />|  <ns3:N3 />|  <B />|  <O />|</Root>|');
    end;

    [Test]
    procedure U2Root1()
    begin
        Export(69342, '<ns1:Root xmlns:ns1="U" xmlns:ns2="U2">|  <ns1:N1 />|  <ns2:N2 />|  <B />|  <O />|</ns1:Root>|');
    end;

    [Test]
    procedure D3Root1()
    begin
        Export(69343, '<Root xmlns:ns1="U" xmlns:ns2="U2" xmlns:ns3="U3" xmlns="U">|  <ns1:N1 />|  <ns2:N2 />|  <ns3:N3 />|  <B xmlns="U-d" />|  <O xmlns="U-d" />|  <ns2:G>|    <ns3:GN />|    <GB xmlns="U-d" />|    <GO xmlns="U-d" />|  </ns2:G>|</Root>|');
    end;

    // BC writes N1, which names ns1, with ns2: the last prefix of the uri. Not served.
    [Test]
    procedure D2RootBlankSharedUri()
    begin
        Export(69344, '<Root xmlns:ns1="U" xmlns:ns2="U" xmlns="U-d">|  <ns2:N1 />|  <ns2:N2 />|  <B />|  <O />|</Root>|');
    end;

    [Test]
    procedure G2Root1()
    begin
        Export(69345, '<Root xmlns:ns1="U" xmlns:ns2="U2" xmlns="U">|  <ns1:N1 />|  <ns2:N2 />|  <B xmlns="urn:microsoft-dynamics-nav/xmlports/x69345" />|  <O xmlns="urn:microsoft-dynamics-nav/xmlports/x69345" />|</Root>|');
    end;

    [Test]
    procedure EU2Root1()
    begin
        Export(69346, '<Root xmlns:ns1="U" xmlns:ns2="U2" xmlns="U">|  <ns1:N1 />|  <ns2:N2 />|  <B />|  <O />|</Root>|');
    end;

    [Test]
    procedure EU2RootBlank()
    begin
        Export(69347, '<Root xmlns:ns1="U" xmlns:ns2="U2" xmlns="U-e">|  <ns1:N1 />|  <ns2:N2 />|  <B />|  <O />|</Root>|');
    end;

    [Test]
    procedure ED3Root1()
    begin
        Export(69348, '<Root xmlns:ns1="U" xmlns:ns2="U2" xmlns:ns3="U3" xmlns="U">|  <ns1:N1 />|  <ns2:N2 />|  <ns3:N3 />|  <B xmlns="U-d" />|  <O xmlns="U-d" />|  <ns2:G>|    <ns3:GN />|    <GB xmlns="U-d" />|    <GO xmlns="U-d" />|  </ns2:G>|</Root>|');
    end;

    [Test]
    procedure ED3RootBlank()
    begin
        Export(69349, '<Root xmlns:ns1="U" xmlns:ns2="U2" xmlns:ns3="U3" xmlns="U-d">|  <ns1:N1 />|  <ns2:N2 />|  <ns3:N3 />|  <B />|  <O />|  <ns2:G>|    <ns3:GN />|    <GB />|    <GO />|  </ns2:G>|</Root>|');
    end;

    [Test]
    procedure ED1Root1()
    begin
        Export(69350, '<Root xmlns:ns1="U" xmlns="U">|  <ns1:N1 />|  <B xmlns="U-d" />|  <O xmlns="U-d" />|</Root>|');
    end;

    [Test]
    procedure EDTables()
    begin
        Export(69351, '<Root xmlns:ns1="U" xmlns:ns2="U2" xmlns="U">|  <ns2:RN>|    <ns1:F1>1</ns1:F1>|    <FB xmlns="U-d">1</FB>|    <FO xmlns="U-d">1</FO>|  </ns2:RN>|  <RB xmlns="U-d">|    <ns2:BN>2</ns2:BN>|    <BB>2</BB>|  </RB>|</Root>|');
    end;

    [Test]
    procedure D1TableRoot()
    begin
        Export(69352, '<Root xmlns:ns1="U" xmlns="U">|  <ns1:FN>1</ns1:FN>|  <FB xmlns="U-d">1</FB>|  <FO xmlns="U-d">1</FO>|</Root>|');
    end;

    [Test]
    procedure BothExport()
    begin
        Export(69360, '<Root xmlns:ns1="U" xmlns="U-d">|  <C>c</C>|</Root>|');
        Export(69361, '<Root xmlns:ns1="U" xmlns="U-d">|  <C>c</C>|</Root>|');
        Export(69362, '<Root xmlns:ns1="U" xmlns="urn:microsoft-dynamics-nav/xmlports/x69362">|  <C>c</C>|</Root>|');
        Export(69363, '<Root xmlns:ns1="U" xmlns="urn:microsoft-dynamics-nav/xmlports/x69363">|  <C>c</C>|</Root>|');
    end;

    [Test]
    procedure EntryBothExport()
    begin
        Export(69372, '<Root xmlns:ns1="U" xmlns="U">|  <C>c</C>|</Root>|');
    end;

    [Test]
    procedure OwnTextEntry()
    begin
        Export(69380, '<Root xmlns:ns1="U" xmlns="U">|  <G xmlns="U-d">|    <C>c</C>own</G>|</Root>|');
    end;

    [Test]
    procedure OwnTextNoEntry()
    begin
        Export(69381, '<Root xmlns:ns1="U" xmlns="U">|  <G xmlns="U-d">|    <C>c</C>own</G>|</Root>|');
    end;

    [Test]
    procedure OwnTextRootOmitted()
    begin
        Export(69382, '<Root xmlns:ns1="U" xmlns="U-d">|  <G>|    <C>c</C>own</G>|</Root>|');
    end;

    [Test]
    procedure OwnTextPrefixedContainer()
    begin
        Export(69383, '<Root xmlns:ns1="U" xmlns="U">|  <ns1:G>|    <C xmlns="U-d">c</C>own</ns1:G>|</Root>|');
    end;

    // Own text of a nested container and of the root: main and head refuse both. OwnTextEntryAlone has a "" entry and no default
    // namespace: head exports it, main does not.
    [Test]
    procedure OwnTextNested()
    begin
        Export(69384, '<Root xmlns:ns1="U" xmlns="U">|  <G xmlns="U-d">|    <H>|      <C>c</C>in&amp;ner</H>own</G>|</Root>|');
    end;

    [Test]
    procedure OwnTextRoot()
    begin
        Export(69385, '<Root xmlns:ns1="U" xmlns="U">|  <C xmlns="U-d">c</C>own</Root>|');
    end;

    [Test]
    procedure OwnTextEntryAlone()
    begin
        Export(69386, '<Root xmlns:ns1="U" xmlns="U">|  <G>|    <C>c</C>own</G>|</Root>|');
    end;

    [Test]
    procedure ImportDBothText()
    begin
        TextDocuments(69360);
    end;

    // The document in the DefaultNamespace is read and the port's trigger raises an error. BC shows that error; main and
    // head refuse any import error in such a port, so each of these documents has a test of its own.
    [Test]
    procedure GotBothText()
    begin
        Import(69360, '<Root xmlns="U-d"><C>x</C></Root>', 'Dialog: got x');
    end;

    [Test]
    procedure ImportDBothBlank()
    begin
        TextDocuments(69361);
    end;

    [Test]
    procedure GotBothBlank()
    begin
        Import(69361, '<Root xmlns="U-d"><C>x</C></Root>', 'Dialog: got x');
    end;

    [Test]
    procedure ImportGBothText()
    begin
        TextDocuments(69362);
        Import(69362, '<Root xmlns="U-d"><C>x</C></Root>', NotFound());
    end;

    [Test]
    procedure ImportGBothBlank()
    begin
        TextDocuments(69363);
        Import(69363, '<Root xmlns="U-d"><C>x</C></Root>', NotFound());
    end;

    [Test]
    procedure ImportDTable()
    begin
        TableDocuments(69364);
    end;

    [Test]
    procedure GotTable()
    begin
        Import(69364, '<Root xmlns="U-d"><Row><F>7</F></Row></Root>', 'Dialog: got 7');
    end;

    [Test]
    procedure ImportDTableBlank()
    begin
        TableDocuments(69365);
    end;

    [Test]
    procedure GotTableBlank()
    begin
        Import(69365, '<Root xmlns="U-d"><Row><F>7</F></Row></Root>', 'Dialog: got 7');
    end;

    [Test]
    procedure ImportDBothTable()
    begin
        TableDocuments(69366);
    end;

    [Test]
    procedure GotBothTable()
    begin
        Import(69366, '<Root xmlns="U-d"><Row><F>7</F></Row></Root>', 'Dialog: got 7');
    end;

    [Test]
    procedure ImportGTable()
    begin
        TableDocuments(69367);
        Import(69367, '<Root xmlns="U-d"><Row><F>7</F></Row></Root>', NotFound());
    end;

    [Test]
    procedure ImportGBothTableBlank()
    begin
        TableDocuments(69368);
        Import(69368, '<Root xmlns="U-d"><Row><F>7</F></Row></Root>', NotFound());
    end;

    [Test]
    procedure ImportDTwoPrefixes()
    begin
        Import(69369, '<Root><C>x</C></Root>', NotFound());
        Import(69369, '<Root xmlns="U"><C>x</C></Root>', NotDeclared('urn:lt-xn'));
        Import(69369, '<Root xmlns="U2"><C>x</C></Root>', NotDeclared('urn:lt-xn2'));
        Import(69369, '<Root xmlns="U-e"><C>x</C></Root>', NotFound());
    end;

    [Test]
    procedure GotTwoPrefixes()
    begin
        Import(69369, '<Root xmlns="U-d"><C>x</C></Root>', 'Dialog: got x');
    end;

    [Test]
    procedure ImportDTableRoot()
    begin
        Import(69370, '<Root xmlns="U"><F>7</F></Root>', NotDeclared('urn:lt-xn'));
    end;

    [Test]
    procedure ImportDNamedRoot()
    begin
        Import(69371, '<Root><C>x</C></Root>', 'XmlPortNodeProcess: The prefix  is not defined in the Namespaces property of the XMLPort.');
    end;

    [Test]
    procedure ImportEntryBoth()
    begin
        Import(69372, '<Root><C>x</C></Root>', NotFound());
    end;

    local procedure TextDocuments(Id: Integer)
    begin
        Documents(Id, '<C>x</C>');
    end;

    local procedure TableDocuments(Id: Integer)
    begin
        Documents(Id, '<Row><F>7</F></Row>');
    end;

    local procedure Documents(Id: Integer; Inner: Text)
    begin
        Import(Id, '<Root>' + Inner + '</Root>', NotFound());
        Import(Id, '<Root xmlns="U">' + Inner + '</Root>', NotDeclared('urn:lt-xn'));
        Import(Id, '<Root xmlns="U2">' + Inner + '</Root>', NotFound());
        Import(Id, '<Root xmlns="U-e">' + Inner + '</Root>', NotFound());
    end;

    // Main and head refuse a document whose root is written with the prefix.
    [Test]
    procedure ImportPrefixedDocument()
    begin
        Import(69360, '<ns1:Root xmlns:ns1="U"><C>x</C></ns1:Root>', NotDeclared('urn:lt-xn'));
    end;

    local procedure NotFound(): Text
    begin
        exit('XmlPortElementNotFound: The element <Root> cannot be found in the object description.');
    end;

    local procedure NotDeclared(Uri: Text): Text
    begin
        exit('XmlPortInvalidXml: Imported XML cannot validate with the schema: The ''' + Uri + ':Root'' element is not declared.');
    end;

    local procedure Export(Id: Integer; Expected: Text)
    var
        TempBlob: Codeunit "Temp Blob";
        OutS: OutStream;
        InS: InStream;
        Line: Text;
        Actual: Text;
    begin
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        Xmlport.Export(Id, OutS);
        TempBlob.CreateInStream(InS, TextEncoding::UTF8);
        while not InS.EOS() do begin
            InS.ReadText(Line);
            Actual += Line + '|';
        end;
        if Actual <> '<?xml version="1.0" encoding="UTF-8" standalone="no"?>|' + Expected.Replace('"U', '"urn:lt-xn') then
            Error('%1 got %2', Id, Actual);
    end;

    [TryFunction]
    local procedure TryImport(Id: Integer; Document: Text)
    var
        TempBlob: Codeunit "Temp Blob";
        OutS: OutStream;
        InS: InStream;
    begin
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        OutS.WriteText(Document.Replace('"U', '"urn:lt-xn'));
        TempBlob.CreateInStream(InS, TextEncoding::UTF8);
        Xmlport.Import(Id, InS);
    end;

    local procedure Import(Id: Integer; Document: Text; Expected: Text)
    var
        Actual: Text;
    begin
        ClearLastError();
        Actual := 'no error';
        if not TryImport(Id, Document) then
            Actual := GetLastErrorCode() + ': ' + GetLastErrorText();
        if Actual <> Expected then
            Error('%1 %2 outcome %3', Id, Document, Actual);
    end;
}
