//! An xmlport whose Namespaces no element uses, in the Direction = Both table layout of corpus PR 1663
//! (xmlports/shapes-properties/XpUnusedNsPrefix.al XUP_Both_ExportImport :486, assumption `xmlport-unused-namespace-prefix`):
//! the import of its own export, of a document with the default namespace alone and of documents whose root is not in the
//! port's namespace run (corpus PR 2280 XpNestedNsImportTests.al XNS_B1_Import); every other document and every error after
//! the root is read are refused.

use al_testrun::Outcome;

const SRC: &str = r#"
table 50260 "XU Item" { fields { field(1; Id; Integer) { } field(2; Name; Text[30]) { } } keys { key(PK; Id) { } } }
table 50261 "XU Blob" { fields { field(1; K; Integer) { } field(2; B; Blob) { } } keys { key(PK; K) { } } }
xmlport 50262 "XU Both" { Direction = Both; Format = Xml; UseRequestPage = false; Encoding = UTF8;
    DefaultNamespace = 'urn:xu'; UseDefaultNamespace = true;
    Namespaces = "xsd" = 'http://www.w3.org/2001/XMLSchema', "xsi" = 'http://www.w3.org/2001/XMLSchema-instance';
    schema { textelement(Items) { tableelement(Rw; "XU Item") { XmlName = 'Item';
        fieldattribute(Id; Rw.Id) { } fieldelement(Name; Rw.Name) { } } } } }
codeunit 50263 T { Subtype = Test;
    local procedure Import(Xml: Text)
    var R: Record "XU Blob" temporary; OutS: OutStream; InS: InStream;
    begin
        R.B.CreateOutStream(OutS, TextEncoding::UTF8);
        OutS.WriteText(Xml);
        R.B.CreateInStream(InS, TextEncoding::UTF8);
        Xmlport.Import(Xmlport::"XU Both", InS);
    end;
    [Test] procedure OwnExport()
    var I: Record "XU Item";
    begin
        Import('<Items xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns="urn:xu"><Item Id="1"><Name>one</Name></Item></Items>');
        if I.Count() <> 1 then Error('rows %1', I.Count());
    end;
    [Test] procedure Plain()
    begin
        asserterror Import('<Items><Item Id="7"><Name>seven</Name></Item></Items>');
        if GetLastErrorText() <> 'The element <Items> cannot be found in the object description.' then Error(GetLastErrorText());
    end;
    [Test] procedure DefaultOnly()
    begin
        Import('<Items xmlns="urn:xu"><Item Id="2"><Name>two</Name></Item></Items>');
    end;
    [Test] procedure PlainWithDeclarations()
    begin
        asserterror Import('<Items xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"><Item Id="7"><Name>seven</Name></Item></Items>');
    end;
    [Test] procedure ChildInNoNamespace()
    begin
        asserterror Import('<Items xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns="urn:xu"><Item xmlns="" Id="7"><Name>seven</Name></Item></Items>');
    end;
    [Test] procedure ErrorAfterTheRoot()
    begin
        asserterror Import('<Items xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns="urn:xu"><Item Id="7"><Other>x</Other></Item></Items>');
    end;
}
"#;

#[test]
fn an_unused_prefix_port_imports_only_the_measured_documents() {
    let got = al_testkit::outcomes_in(SRC, "T");
    let get = |name: &str| got.iter().find(|(n, _)| n == name).map(|(_, o)| o.clone()).unwrap();
    assert_eq!(get("OwnExport"), Outcome::Pass);
    for name in ["Plain", "DefaultOnly", "PlainWithDeclarations"] {
        assert_eq!(get(name), Outcome::Pass, "{name}");
    }
    let other =
        "an XmlPort document other than the measured ones, for a port whose Namespaces no element uses (not pinned)";
    assert!(
        matches!(get("ChildInNoNamespace"), Outcome::NotRun(ref w) if w.contains(other)),
        "ChildInNoNamespace: {:?}",
        get("ChildInNoNamespace")
    );
    assert!(
        matches!(get("ErrorAfterTheRoot"), Outcome::NotRun(ref w)
            if w.contains("XmlPort import error in a port whose Namespaces no element uses (not pinned)")),
        "{:?}",
        get("ErrorAfterTheRoot")
    );
}

/// HIGH 8 of the round-1 review: a table element with a hyphenated XmlName is main's step, not Namespaces'. The port
/// with unused prefixes runs exactly as the same port without `Namespaces` (neighbor test XNS_H1_Export).
#[test]
fn a_hyphenated_table_xml_name_keeps_mains_path() {
    let src = |namespaces: &str| {
        format!(
            r#"
table 50270 "XH Item" {{ fields {{ field(1; Id; Integer) {{ }} field(2; Name; Text[30]) {{ }} }} keys {{ key(PK; Id) {{ }} }} }}
xmlport 50271 "XH Out" {{ Direction = Export; Format = Xml; UseRequestPage = false; Encoding = UTF8;
    DefaultNamespace = 'urn:xh'; UseDefaultNamespace = true; {namespaces}
    schema {{ textelement(Items) {{ tableelement(Rw; "XH Item") {{ XmlName = 'Line-Item';
        fieldattribute(Id; Rw.Id) {{ }} fieldelement(Name; Rw.Name) {{ }} }} }} }} }}
codeunit 50272 T {{ Subtype = Test;
    [Test] procedure Export()
    var I: Record "XH Item"; R: Record "XH Item" temporary; OutS: OutStream;
    begin
        I.Id := 1; I.Name := 'one'; I.Insert();
        Xmlport.Export(Xmlport::"XH Out", OutS);
    end;
}}
"#
        )
    };
    let with = src("Namespaces = \"xsd\" = 'http://www.w3.org/2001/XMLSchema';");
    let without = src("");
    let a = al_testkit::outcomes_in(&with, "T");
    let b = al_testkit::outcomes_in(&without, "T");
    assert_eq!(a, b, "the hyphenated table XmlName decides, not Namespaces");
}
