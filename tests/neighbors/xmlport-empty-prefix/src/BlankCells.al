// The ports of XpBlankNs*.al with the values BC 28.5 gives (scratch 12531-cells/bc.json). A pair is the port with '' and the same
// port without the property. Where a refused port would hide the other one, each has its own test.
// Settings: N none, U unused DefaultNamespace, D used DefaultNamespace, G UseDefaultNamespace alone, E "" entry.
codeunit 69261 "NB31 Cells"
{
    Subtype = Test;
    Permissions = tabledata "LT XN1 Row" = rimd, tabledata "LT XN1 Sub" = rimd;

    [Test]
    procedure PrefixedRootN()
    begin
        Nested(69220, 'ns1:Root', '', '');
        Nested(69221, 'ns1:Root', '', '');
    end;

    [Test]
    procedure PrefixedRootU()
    begin
        Nested(69224, 'ns1:Root', '', '');
        Nested(69225, 'ns1:Root', '', '');
    end;

    [Test]
    procedure PrefixedRootDBlank()
    begin
        Nested(69228, 'Root', 'urn:lt-xn', 'urn:lt-xn-d');
    end;

    [Test]
    procedure PrefixedRootDOmitted()
    begin
        Nested(69229, 'Root', 'urn:lt-xn', 'urn:lt-xn-d');
    end;

    [Test]
    procedure PrefixedRootGBlank()
    begin
        Nested(69232, 'Root', 'urn:lt-xn', Own(69232));
    end;

    [Test]
    procedure PrefixedRootGOmitted()
    begin
        Nested(69233, 'Root', 'urn:lt-xn', Own(69233));
    end;

    [Test]
    procedure PrefixedRootEBlank()
    begin
        Nested(69236, 'Root', 'urn:lt-xn', '');
    end;

    [Test]
    procedure PrefixedRootEOmitted()
    begin
        Nested(69237, 'Root', 'urn:lt-xn', '');
    end;

    [Test]
    procedure PrefixedRootEUBlank()
    begin
        Nested(69240, 'Root', 'urn:lt-xn', '');
    end;

    [Test]
    procedure PrefixedRootEUOmitted()
    begin
        Nested(69241, 'Root', 'urn:lt-xn', '');
    end;

    [Test]
    procedure PrefixedRootEDBlank()
    begin
        Nested(69244, 'Root', 'urn:lt-xn', 'urn:lt-xn-d');
    end;

    [Test]
    procedure PrefixedRootEDOmitted()
    begin
        Nested(69245, 'Root', 'urn:lt-xn', 'urn:lt-xn-d');
    end;

    [Test]
    procedure PrefixedRootEGBlank()
    begin
        Nested(69248, 'Root', 'urn:lt-xn', Own(69248));
    end;

    [Test]
    procedure PrefixedRootEGOmitted()
    begin
        Nested(69249, 'Root', 'urn:lt-xn', Own(69249));
    end;

    [Test]
    procedure PlainRootN()
    begin
        Nested(69222, 'Root', '', '');
        Nested(69223, 'Root', '', '');
    end;

    [Test]
    procedure PlainRootU()
    begin
        Nested(69226, 'Root', '', '');
        Nested(69227, 'Root', '', '');
    end;

    [Test]
    procedure PlainRootD()
    begin
        Nested(69230, 'Root', 'urn:lt-xn-d', '');
        Nested(69231, 'Root', 'urn:lt-xn-d', '');
    end;

    [Test]
    procedure PlainRootG()
    begin
        Nested(69234, 'Root', Own(69234), '');
        Nested(69235, 'Root', Own(69235), '');
    end;

    [Test]
    procedure PlainRootE()
    begin
        Nested(69238, 'Root', 'urn:lt-xn-e', '');
        Nested(69239, 'Root', 'urn:lt-xn-e', '');
    end;

    [Test]
    procedure PlainRootEU()
    begin
        Nested(69242, 'Root', 'urn:lt-xn-e', '');
        Nested(69243, 'Root', 'urn:lt-xn-e', '');
    end;

    [Test]
    procedure PlainRootED()
    begin
        Nested(69246, 'Root', 'urn:lt-xn-d', '');
        Nested(69247, 'Root', 'urn:lt-xn-d', '');
    end;

    [Test]
    procedure PlainRootEGBlank()
    begin
        Nested(69250, 'Root', Own(69250), '');
    end;

    [Test]
    procedure PlainRootEGOmitted()
    begin
        Nested(69251, 'Root', Own(69251), '');
    end;

    [Test]
    procedure TableRootN()
    begin
        TableRoot(69252, '');
        TableRoot(69253, '');
    end;

    [Test]
    procedure TableRootU()
    begin
        TableRoot(69254, '');
        TableRoot(69255, '');
    end;

    [Test]
    procedure TableRootD()
    begin
        TableRoot(69256, 'urn:lt-xn-d');
        TableRoot(69257, 'urn:lt-xn-d');
    end;

    [Test]
    procedure TableRootG()
    begin
        TableRoot(69258, Own(69258));
        TableRoot(69259, Own(69259));
    end;

    [Test]
    procedure TableRootE()
    begin
        TableRoot(69260, 'urn:lt-xn-e');
        TableRoot(69261, 'urn:lt-xn-e');
    end;

    [Test]
    procedure TableRootEU()
    begin
        TableRoot(69262, 'urn:lt-xn-e');
        TableRoot(69263, 'urn:lt-xn-e');
    end;

    [Test]
    procedure TableRootED()
    begin
        TableRoot(69264, 'urn:lt-xn-d');
        TableRoot(69265, 'urn:lt-xn-d');
    end;

    [Test]
    procedure TableRootEGBlank()
    begin
        TableRoot(69266, Own(69266));
    end;

    [Test]
    procedure TableRootEGOmitted()
    begin
        TableRoot(69267, Own(69267));
    end;

    [Test]
    procedure BothExport()
    begin
        Export(69268, Header() + '<ns1:Root xmlns:ns1="urn:lt-xn">|  <C>c</C>|</ns1:Root>|');
        Export(69269, Header() + '<ns1:Root xmlns:ns1="urn:lt-xn">|  <C>c</C>|</ns1:Root>|');
        Export(69270, Header() + '<Root xmlns:ns1="urn:lt-xn">|  <C>c</C>|</Root>|');
        Export(69271, Header() + '<Root xmlns:ns1="urn:lt-xn">|  <C>c</C>|</Root>|');
        Export(69272, Header() + '<ns1:Root xmlns:ns1="urn:lt-xn">|  <C>c</C>|</ns1:Root>|');
        Export(69273, Header() + '<ns1:Root xmlns:ns1="urn:lt-xn">|  <C>c</C>|</ns1:Root>|');
    end;

    [Test]
    procedure BothImportPrefixedRootPort()
    var
        Id: Integer;
    begin
        for Id := 69268 to 69273 do
            if not (Id in [69270, 69271]) then begin
                Import(Id, '<ns1:Root xmlns:ns1="urn:lt-xn"><C>x</C></ns1:Root>', NodeProcess());
                Import(Id, '<ns1:Root xmlns:ns1="urn:lt-xn"><ns1:C>x</ns1:C></ns1:Root>', NodeProcess());
                Import(Id, '<Root><C>x</C></Root>', NodeProcess());
            end;
    end;

    [Test]
    procedure BothImportPlainRootPort_PrefixedRoot()
    begin
        Import(69270, '<ns1:Root xmlns:ns1="urn:lt-xn"><C>x</C></ns1:Root>', NotDeclared());
        Import(69271, '<ns1:Root xmlns:ns1="urn:lt-xn"><C>x</C></ns1:Root>', NotDeclared());
    end;

    [Test]
    procedure BothImportPlainRootPort_PrefixedBoth()
    begin
        Import(69270, '<ns1:Root xmlns:ns1="urn:lt-xn"><ns1:C>x</ns1:C></ns1:Root>', NotDeclared());
        Import(69271, '<ns1:Root xmlns:ns1="urn:lt-xn"><ns1:C>x</ns1:C></ns1:Root>', NotDeclared());
    end;

    [Test]
    procedure BothImportPlainRootPort_Unprefixed()
    begin
        Import(69270, '<Root><C>x</C></Root>', 'Dialog: got x');
        Import(69271, '<Root><C>x</C></Root>', 'Dialog: got x');
    end;

    [Test]
    procedure ImportDNone()
    begin
        Import(69280, Plain(''), NotFound());
        Import(69281, Plain(''), NotFound());
    end;

    [Test]
    procedure ImportDDefault()
    begin
        Import(69280, Plain('urn:lt-xn-d'), 'Dialog: got x');
        Import(69281, Plain('urn:lt-xn-d'), 'Dialog: got x');
    end;

    [Test]
    procedure ImportDNamedUri()
    begin
        Import(69280, Plain('urn:lt-xn'), NotDeclared());
        Import(69281, Plain('urn:lt-xn'), NotDeclared());
    end;

    [Test]
    procedure ImportDOtherUri()
    begin
        Import(69280, Plain('urn:lt-xn-e'), NotFound());
        Import(69281, Plain('urn:lt-xn-e'), NotFound());
    end;

    [Test]
    procedure ImportGNone()
    begin
        Import(69282, Plain(''), NotFound());
        Import(69283, Plain(''), NotFound());
    end;

    [Test]
    procedure ImportGDefault()
    begin
        Import(69282, Plain('urn:lt-xn-d'), NotFound());
        Import(69283, Plain('urn:lt-xn-d'), NotFound());
    end;

    [Test]
    procedure ImportGNamedUri()
    begin
        Import(69282, Plain('urn:lt-xn'), NotDeclared());
        Import(69283, Plain('urn:lt-xn'), NotDeclared());
    end;

    [Test]
    procedure ImportGOtherUri()
    begin
        Import(69282, Plain('urn:lt-xn-e'), NotFound());
        Import(69283, Plain('urn:lt-xn-e'), NotFound());
    end;

    [Test]
    procedure ImportENone()
    begin
        Import(69284, Plain(''), 'Dialog: got x');
        Import(69285, Plain(''), 'Dialog: got x');
    end;

    [Test]
    procedure ImportEDefault()
    begin
        Import(69284, Plain('urn:lt-xn-d'), NotFound());
        Import(69285, Plain('urn:lt-xn-d'), NotFound());
    end;

    [Test]
    procedure ImportENamedUri()
    begin
        Import(69284, Plain('urn:lt-xn'), NotDeclared());
        Import(69285, Plain('urn:lt-xn'), NotDeclared());
    end;

    [Test]
    procedure ImportEEntryUri()
    begin
        Import(69284, Plain('urn:lt-xn-e'), 'Dialog: got x');
        Import(69285, Plain('urn:lt-xn-e'), 'Dialog: got x');
    end;

    [Test]
    procedure TableImportBlank()
    begin
        ImportRows(69274);
    end;

    [Test]
    procedure TableImportOmitted()
    begin
        ImportRows(69275);
    end;

    [Test]
    procedure TableBothBlank()
    begin
        ImportRows(69276);
    end;

    [Test]
    procedure TableBothOmitted()
    begin
        ImportRows(69277);
    end;

    [Test]
    procedure TablePrefixedRowBlank()
    begin
        Import(69274, PrefixedRow(), InvalidChild());
        Import(69276, PrefixedRow(), InvalidChild());
    end;

    [Test]
    procedure TablePrefixedRowOmitted()
    begin
        Import(69275, PrefixedRow(), InvalidChild());
        Import(69277, PrefixedRow(), InvalidChild());
    end;

    [Test]
    procedure TableBothExport()
    var
        Row: Record "LT XN1 Row";
        Sub: Record "LT XN1 Sub";
        Expected: Text;
    begin
        Row.DeleteAll();
        Sub.DeleteAll();
        Row.Code := 'a';
        Row.Id := 1;
        Row.Val := 'v';
        Row.Att := 't';
        Row.Note := 'n';
        Row.Insert();
        Sub.Code := 's';
        Sub.Val := 'w';
        Sub.Insert();
        Expected := Header() + '<Root xmlns:ns1="urn:lt-xn">|  <Row K="A" A="t">|    <Id>1</Id>|    <Val>v</Val>|    <Note>n</Note>|    <Sub SK="S">|      <SV>w</SV>|    </Sub>|  </Row>|</Root>|';
        Export(69276, Expected);
        Export(69277, Expected);
    end;

    local procedure Header(): Text
    begin
        exit('<?xml version="1.0" encoding="UTF-8" standalone="no"?>|');
    end;

    local procedure Own(Id: Integer): Text
    begin
        exit('urn:microsoft-dynamics-nav/xmlports/x' + Format(Id, 0, 9));
    end;

    local procedure Xmlns(Uri: Text): Text
    begin
        if Uri = '' then
            exit('');
        exit(' xmlns="' + Uri + '"');
    end;

    local procedure Nested(Id: Integer; RootName: Text; RootUri: Text; ChildUri: Text)
    begin
        Export(Id, Header() + '<' + RootName + ' xmlns:ns1="urn:lt-xn" RA=""' + Xmlns(RootUri) + '>|  <T TA=""' + Xmlns(ChildUri) + ' />|  <R FA="1" RTA=""' + Xmlns(ChildUri) + '>|    <F>1</F>|    <I />|    <S>|      <G>2</G>|    </S>|  </R>|</' + RootName + '>|');
    end;

    local procedure TableRoot(Id: Integer; RootUri: Text)
    begin
        Export(Id, Header() + '<Root xmlns:ns1="urn:lt-xn" A=""' + Xmlns(RootUri) + '>|  <F>1</F>|</Root>|');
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
        if Actual <> Expected then
            Error('%1 got %2', Id, Actual);
    end;

    local procedure Plain(Uri: Text): Text
    begin
        exit('<Root' + Xmlns(Uri) + '><C>x</C></Root>');
    end;

    local procedure PrefixedRow(): Text
    begin
        exit('<Root xmlns:ns1="urn:lt-xn"><ns1:Row K="a"><Id>1</Id></ns1:Row></Root>');
    end;

    local procedure NodeProcess(): Text
    begin
        exit('XmlPortNodeProcess: The prefix  is not defined in the Namespaces property of the XMLPort.');
    end;

    local procedure NotDeclared(): Text
    begin
        exit('XmlPortInvalidXml: Imported XML cannot validate with the schema: The ''urn:lt-xn:Root'' element is not declared.');
    end;

    local procedure NotFound(): Text
    begin
        exit('XmlPortElementNotFound: The element <Root> cannot be found in the object description.');
    end;

    local procedure InvalidChild(): Text
    begin
        exit('XmlPortInvalidXml: Imported XML cannot validate with the schema: The element ''Root'' has invalid child element ''Row'' in namespace ''urn:lt-xn''. List of possible elements expected: ''Row''.');
    end;

    [TryFunction]
    local procedure TryImport(Id: Integer; Document: Text)
    var
        TempBlob: Codeunit "Temp Blob";
        OutS: OutStream;
        InS: InStream;
    begin
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        OutS.WriteText(Document);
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
            Error('%1 outcome %2', Id, Actual);
    end;

    local procedure ImportRows(Id: Integer)
    var
        Row: Record "LT XN1 Row";
        Sub: Record "LT XN1 Sub";
        TempBlob: Codeunit "Temp Blob";
        OutS: OutStream;
        InS: InStream;
        Actual: Text;
    begin
        Row.DeleteAll();
        Sub.DeleteAll();
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        OutS.WriteText('<Root><Row K="a" A="t"><Id>1</Id><Val>v</Val><Note>n</Note><Sub SK="s"><SV>w</SV></Sub></Row><Row K="b" A="u"><Id>2</Id><Val>x</Val><Note>m</Note><Sub SK="s2"><SV>y</SV></Sub></Row></Root>');
        TempBlob.CreateInStream(InS, TextEncoding::UTF8);
        Xmlport.Import(Id, InS);
        if Row.FindSet() then
            repeat
                Actual += 'row(' + Row.Code + ',' + Format(Row.Id) + ',' + Row.Val + ',' + Row.Att + ',' + Row.Note + ')';
            until Row.Next() = 0;
        if Sub.FindSet() then
            repeat
                Actual += 'sub(' + Sub.Code + ',' + Sub.Val + ')';
            until Sub.Next() = 0;
        if Actual <> 'row(A,1,v,t,n)row(B,2,x,u,m)sub(S,w)sub(S2,y)' then
            Error('%1 got %2', Id, Actual);
    end;
}
