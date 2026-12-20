codeunit 50803 "NXE CreateVsAdd Refused"
{
    // Round 3: shapes of Create(Name, Node, ...) that keep main's answer. BC values: corpus branch probe-10977-xml-attr-create-cells,
    // tests/al-language/xml/XmlEmptyStringCreateVsAdd.al (not pushed); BC 27.5, 28.5 and 29.0 the same. A test that is refused or
    // fails on both binaries does not differ and has no row.
    Subtype = Test;

    var
        H: Codeunit "NXE Helpers";

    local procedure Children(): XmlNodeList
    var
        P: XmlElement;
    begin
        P := XmlElement.Create('p');
        P.Add(XmlElement.Create('ce'));
        exit(P.GetChildNodes());
    end;

    [Test]
    procedure Served_TextNamespaceThenList_Round4()
    begin
        // Served since round 4 (cells F7, F8 of XmlElementCreateNodeList.al): the text is the namespace, the list is content: <n xmlns="x">&lt;ce /&gt;</n>
        H.Check(H.Shape(XmlElement.Create('n', 'x', Children())), '1|T|No|<n xmlns="x">&lt;ce /&gt;</n>');
    end;

    [Test]
    procedure Served_EmptyTextThenList_Round4()
    begin
        H.Check(H.Shape(XmlElement.Create('n', '', Children())), '1|T|No|<n>&lt;ce /&gt;</n>');
    end;

    [Test]
    procedure Refused_UnassignedListAsContent()
    var
        L: XmlNodeList;
    begin
        // Not measured: no value to compare; the test stays refused on both binaries.
        H.Check(H.Shape(XmlElement.Create('n', L)), 'unmeasured');
    end;

    [Test]
    procedure Refused_ElementThenUnassignedList()
    var
        L: XmlNodeList;
    begin
        H.Check(H.Shape(XmlElement.Create('n', XmlElement.Create('e'), L)), 'unmeasured');
    end;

    [Test]
    procedure Refused_AddOfAList()
    var
        P: XmlElement;
    begin
        // Add of a list is the same as Create of it in BC (cell L.el1); only Create is served by this change.
        P := XmlElement.Create('n');
        P.Add(Children());
        H.Check(H.Shape(P), '1|T|No|<n>&lt;ce /&gt;</n>');
    end;
}
