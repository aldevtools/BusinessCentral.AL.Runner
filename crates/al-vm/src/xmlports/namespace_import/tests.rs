use super::*;

/// A port from its entries (`ns1=urn:1`, `=urn:e` for the `""` entry), its used default namespace and its nodes: `depth kind
/// prefix name`, kind `x` text, `t` table, `f` field (`f?` with MinOccurs Zero), `a` attribute, prefix `-` for none.
fn port(entries: &str, default: &str, nodes: &str) -> ir::XmlPort {
    let mut above: Vec<usize> = Vec::new();
    let nodes = nodes.split(';').enumerate().map(|(i, node)| {
        let part: Vec<&str> = node.split(' ').collect();
        above.truncate(part[0].parse().unwrap());
        let parent = above.last().copied();
        above.push(i);
        let kind = match part[1] {
            "x" => ir::XmlNodeKind::Text,
            "t" => ir::XmlNodeKind::Table,
            "f" | "f?" => ir::XmlNodeKind::Field,
            _ => ir::XmlNodeKind::TextAttr,
        };
        let prefix = (part[2] != "-").then(|| part[2].to_string());
        let mut node = node_of(kind, part[3], prefix, parent);
        node.min_zero = part[1] == "f?";
        node
    });
    ir::XmlPort {
        direction: ir::XmlDirection::Import,
        format: ir::XmlFormat::Xml,
        field_separator: None,
        field_delimiter: None,
        record_separator: None,
        table_separator: None,
        utf8: true,
        xml_utf8: true,
        inline_schema: false,
        use_lax: false,
        xml_v11: false,
        namespaces: entries
            .split_whitespace()
            .filter_map(|e| e.split_once('='))
            .map(|(p, u)| (p.to_string(), u.to_string()))
            .collect(),
        default_ns: (!default.is_empty()).then(|| default.to_string()),
        default_ns_declared: false,
        udn_root_prefix: false,
        text_encoding_declared: false,
        text_encoding: None,
        format_evaluate_xml: false,
        format_evaluate_declared: false,
        no_default_fields_validation: false,
        preserve_whitespace: false,
        nodes: nodes.collect(),
        source_slot: 0,
        destination_slot: 0,
        unsupported: Vec::new(),
        run_unsupported: Vec::new(),
        export_unsupported: Vec::new(),
        import_unsupported: Vec::new(),
        assumes: Vec::new(),
        request_page: false,
        without_rule: None,
    }
}

fn node_of(kind: ir::XmlNodeKind, name: &str, ns_prefix: Option<String>, parent: Option<usize>) -> ir::XmlNode {
    ir::XmlNode {
        name: name.to_string(),
        xml_name: name.to_string(),
        kind,
        parent,
        slot: None,
        table: None,
        table_node: None,
        field: None,
        link_node: None,
        link_fields: Vec::new(),
        auto_save: true,
        auto_update: false,
        auto_replace: false,
        use_temporary: false,
        min_zero: false,
        min_once: false,
        max_unbounded: None,
        width: None,
        ns_prefix,
        auto_calc: None,
        unbound: false,
        required: None,
        field_validate: None,
        big_text: false,
        source_view: None,
        calc_fields: Vec::new(),
        after_assign_layout: false,
        plain_import_layout: false,
        text_attr_export: false,
        triggers: Vec::new(),
    }
}

/// `OK`, `main` for a document this rule leaves to main, or `code: message` of the error.
fn answer(port: &ir::XmlPort, text: &str) -> String {
    fn stop(e: &Elem) -> Option<Signal> {
        stopped(e).or_else(|| elements_of(e).find_map(|(_, c)| stop(c)))
    }
    let error = match document(port, 0, text) {
        Ok(None) => return "main".to_string(),
        Ok(Some(root)) => stop(&root),
        Err(e) => Some(e),
    };
    match error {
        None => "OK".to_string(),
        Some(Signal::Error(e)) => format!("{}: {}", e.code, e.message),
        Some(_) => "another signal".to_string(),
    }
}

/// One measured document per answer of the rule: entries, used default namespace, nodes, document, BC's answer.
const CELLS: &[[&str; 5]] = &[
    [
        "=urn:ee v=urn:aa",
        "",
        "0 x - Root;1 x - Fox2;2 t v Fox3;1 t - Mike4;2 a - Alpha5",
        r#"<Root xmlns:v="urn:aa"><Fox2><v:Fox3>t</v:Fox3></Fox2><Mike4 Alpha5="7">t</Mike4></Root>"#,
        "OK",
    ],
    [
        "Item=urn:dflt",
        "urn:dflt",
        "0 t Item Env;1 x - India2;2 a - Cargo3;2 x Item Alpha4;1 f Item Golf5",
        r#"<Item:Env xmlns:Item="urn:dflt"><India2 Cargo3="7"><Item:Alpha4>t</Item:Alpha4></India2><Item:Golf5>7</Item:Golf5></Item:Env>"#,
        "XmlPortNodeProcess: The prefix  is not defined in the Namespaces property of the XMLPort.",
    ],
    [
        "=urn:own Hdr=urn:aa a=urn:bb",
        "urn:own",
        "0 t a Root;1 a - Cargo2;1 x - Root;2 a - Mike4;1 x a Bravo5;2 a - Cargo6",
        r#"<a:Root xmlns="urn:bb" xmlns:Hdr="urn:aa" xmlns:a="urn:bb" Cargo2="7"><Root Mike4="7">t</Root><a:Bravo5 Cargo6="7">t</a:Bravo5></a:Root>"#,
        "XmlPortImport:XmlSchema: The global element 'urn:own:Root' has already been declared.",
    ],
    [
        "=urn:ee a=urn:aa",
        "",
        "0 x - Root;1 a - Alpha2;1 t - Fox3;2 a - Fox4;1 t - Delta5;2 x a Echo6;3 x - Delta7",
        r#"<Root xmlns:a="urn:aa" Alpha2="7"><Fox3 Fox4="7">t</Fox3><Delta5><a:Echo6><Delta7>t</Delta7></a:Echo6></Delta5></Root>"#,
        "XmlPortImport:XmlSchema: The 'urn:ee:Delta7' element is not declared.",
    ],
    [
        "data=urn:bb Hdr=urn:bb a=urn:bb",
        "urn:dflt",
        "0 x a Root;1 x a India2",
        r#"<a:Root xmlns="urn:dflt" xmlns:data="urn:bb" xmlns:Hdr="urn:bb" xmlns:a="urn:bb"><a:India2>t</a:India2></a:Root>"#,
        "XmlPortInvalidXml: Imported XML cannot validate with the schema: The 'urn:bb:Root' element is not declared.",
    ],
    [
        "",
        "",
        "0 t - Doc;1 f - Golf2;1 x - Kilo3",
        r#"<Doc xmlns="urn:wrong"><Golf2>7</Golf2><Kilo3>t</Kilo3></Doc>"#,
        "XmlPortElementNotFound: The element <Doc> cannot be found in the object description.",
    ],
    [
        "=urn:ee pq=urn:aa",
        "",
        "0 t pq Root;1 f pq Echo2",
        r#"<pq:Root xmlns:pq="urn:aa" xmlns="urn:wrong"><pq:Echo2>7</pq:Echo2></pq:Root>"#,
        "XmlPortUnexpectedAttribute: The Attribute <xmlns> is unexpected.",
    ],
    [
        "",
        "",
        "0 t - Root;1 x - Fox2;1 x - Bravo3;2 x - Alpha4",
        r#"<Root><Fox2>t</Fox2><Bravo3 xmlns="urn:wrong"><Alpha4>t</Alpha4></Bravo3></Root>"#,
        "XmlPortInvalidXml: Imported XML cannot validate with the schema: The element 'Root' has invalid child element 'Bravo3' in namespace 'urn:wrong'. List of possible elements expected: 'Fox2, Bravo3'.",
    ],
    [
        "=urn:ee a=urn:aa",
        "",
        "0 t a Doc;1 x a Bravo2;1 f - Alpha3",
        r#"<a:Doc xmlns:a="urn:aa"><a:Bravo2>t</a:Bravo2><Alpha3>7</Alpha3></a:Doc>"#,
        "XmlPortInvalidXml: Imported XML cannot validate with the schema: The element 'Doc' in namespace 'urn:aa' has invalid child element 'Alpha3'. List of possible elements expected: 'Bravo2' in namespace 'urn:aa' as well as 'Alpha3' in namespace 'urn:ee'.",
    ],
    [
        "z_1=urn:cc a=urn:aa xs2=urn:cc",
        "",
        "0 x - Env;1 t - Lima2;2 a - Lima3;2 a - Golf4",
        r#"<Env xmlns:z_1="urn:cc" xmlns:a="urn:aa" xmlns:xs2="urn:cc"><Lima2 Lima3="7" Golf4="7">t</Lima2></Env>"#,
        "XmlPortInvalidXml: Imported XML cannot validate with the schema: The element cannot contain text. Content model is empty.",
    ],
    [
        "=urn:ee xs2=urn:ee",
        "",
        "0 t - Doc;1 f xs2 Cargo2",
        r#"<Doc xmlns:xs2="urn:ee"><xs2:Cargo2 xmlns:xs2="urn:dflt">7</xs2:Cargo2></Doc>"#,
        "XmlPortMetadata: The Element <Cargo2> is expected by Min Occurs value: Once. Element received: <Doc>.",
    ],
    [
        "Item=urn:aa",
        "",
        "0 x Item Env;1 x Item Alpha2;2 x Item Golf3;3 x Item Kilo4;4 a - Kilo5;1 t Item Mike6",
        r#"<Item:Env xmlns:Item="urn:aa"><Item:Alpha2><Item:Golf3><Item:Kilo4 Kilo5="q" />w</Item:Golf3></Item:Alpha2><Item:Mike6 /></Item:Env>"#,
        "XmlPortMetadata: The Element <Mike6> is expected by Min Occurs value: Once. Element received: <Item:Alpha2>.",
    ],
    // Elements are missing too: the first child's namespace stops the import before that.
    [
        "ns1=urn:xn",
        "",
        "0 x - Root;1 t - Row;2 f - Id;2 f - Val",
        r#"<Root xmlns:ns1="urn:xn"><ns1:Row><Id>1</Id></ns1:Row></Root>"#,
        "XmlPortInvalidXml: Imported XML cannot validate with the schema: The element 'Root' has invalid child element 'Row' in namespace 'urn:xn'. List of possible elements expected: 'Row'.",
    ],
    // Rows_TextAfterTheLastField: one row.
    [
        "=urn:e",
        "",
        ROWS,
        r#"<Root xmlns="urn:e"><R><RId>11</RId><RA>ra11</RA>xtra</R><Tail>tail</Tail></Root>"#,
        "XmlPortInvalidXml: Imported XML cannot validate with the schema: The element 'R' in namespace 'urn:e' cannot contain text.",
    ],
    // Rows_TextBetweenFields: the second row.
    [
        "=urn:e",
        "",
        ROWS,
        r#"<Root xmlns="urn:e"><R><RId>11</RId><RA>ra11</RA></R><R><RId>12</RId>xtra<RA>ra12</RA></R><Tail>tail</Tail></Root>"#,
        "XmlPortInvalidXml: Imported XML cannot validate with the schema: The element 'R' in namespace 'urn:e' cannot contain text. List of possible elements expected: 'RA' in namespace 'urn:e'.",
    ],
    // Rows_Three.
    [
        "=urn:e",
        "",
        ROWS,
        r#"<Root xmlns="urn:e"><R><RId>11</RId><RA>a</RA></R><R><RId>12</RId><RA>b</RA></R><R><RId>13</RId><RA>c</RA></R><Tail>tail</Tail></Root>"#,
        "OK",
    ],
    // Rows_TextAfterTheLastRow.
    [
        "=urn:e",
        "",
        ROWS,
        r#"<Root xmlns="urn:e"><R><RId>11</RId><RA>ra11</RA></R>xtra<R><RId>12</RId><RA>ra12</RA></R><Tail>tail</Tail></Root>"#,
        "XmlPortMetadata: The Element <Tail> is expected by Min Occurs value: Once. Element received: <>.",
    ],
    // Rows_TextEndsTheRowsWithoutFollower.
    [
        "=urn:e",
        "",
        "0 x - Root;1 t - R;2 f - RId;2 f - RA",
        r#"<Root xmlns="urn:e"><R><RId>11</RId><RA>ra11</RA></R>xtra<R><RId>12</RId><RA>ra12</RA></R></Root>"#,
        "OK",
    ],
    // Rows_None, without the follower.
    [
        "=urn:e",
        "",
        ROWS,
        r#"<Root xmlns="urn:e"></Root>"#,
        "XmlPortInvalidXml: Imported XML cannot validate with the schema: The element 'Root' in namespace 'urn:e' has incomplete content. List of possible elements expected: 'R' in namespace 'urn:e'.",
    ],
    // LateEntry_SecondRowInOtherNamespace: the `""` entry stands after the named one.
    [
        "ns1=urn:1 =urn:e",
        "",
        "0 x - Root;1 t ns1 R;2 f ns1 RId;2 f ns1 RA;1 x - Tail",
        r#"<Root xmlns="urn:e" xmlns:ns1="urn:1"><ns1:R><ns1:RId>11</ns1:RId><ns1:RA>a</ns1:RA></ns1:R><R><ns1:RId>12</ns1:RId><ns1:RA>b</ns1:RA></R><Tail>tail</Tail></Root>"#,
        "XmlPortInvalidXml: Imported XML cannot validate with the schema: The element 'Root' in namespace 'urn:e' has invalid child element 'R' in namespace 'urn:e'. List of possible elements expected: 'R' in namespace 'urn:1' as well as 'Tail' in namespace 'urn:e'.",
    ],
];

/// A table element with two fields and a follower (xmlport 69661 of corpus PR 3111).
const ROWS: &str = "0 x - Root;1 t - R;2 f - RId;2 f - RA;1 x - Tail";

#[test]
fn the_rule_answers_what_bc_answered() {
    for [entries, default, nodes, text, want] in CELLS {
        assert_eq!(answer(&port(entries, default, nodes), text), *want, "{nodes} {text}");
    }
}

#[test]
fn a_document_the_rule_does_not_decide_is_unmeasured() {
    let plain = port("ns1=urn:1", "", "0 x ns1 Root;1 x ns1 A;1 x ns1 B;2 x ns1 C");
    let root = |inner: &str| format!(r#"<ns1:Root xmlns:ns1="urn:1">{inner}</ns1:Root>"#);
    let served = root("<ns1:A>t</ns1:A><ns1:B><ns1:C>t</ns1:C></ns1:B>");
    assert_eq!(answer(&plain, &served), "OK");
    for inner in [
        // Text before the first child element.
        "text<ns1:A>t</ns1:A><ns1:B><ns1:C>t</ns1:C></ns1:B>",
        // An attribute with a prefix.
        r#"<ns1:A ns1:x="1">t</ns1:A><ns1:B><ns1:C>t</ns1:C></ns1:B>"#,
        // A child element in an element the port gives none.
        "<ns1:A><ns1:C>t</ns1:C></ns1:A><ns1:B><ns1:C>t</ns1:C></ns1:B>",
        // Elements after the text that ends an element below the root.
        "<ns1:A>t</ns1:A><ns1:B><ns1:C>t</ns1:C>text<ns1:C>t</ns1:C></ns1:B>",
        // A required child that is missing below the root.
        "<ns1:A>t</ns1:A><ns1:B></ns1:B>",
        // A repeated element with another prefix of the same namespace.
        r#"<ns1:A>t</ns1:A><p:A xmlns:p="urn:1">t</p:A><ns1:B><ns1:C>t</ns1:C></ns1:B>"#,
        // A repeat of a text element that has child elements: the import does not take it.
        "<ns1:A>t</ns1:A><ns1:B><ns1:C>t</ns1:C></ns1:B><ns1:B><ns1:C>t</ns1:C></ns1:B>",
    ] {
        assert_eq!(answer(&plain, &root(inner)), "main", "{inner}");
    }
    // A leaf text element repeats.
    let twice = root("<ns1:A>t</ns1:A><ns1:A>t</ns1:A><ns1:B><ns1:C>t</ns1:C></ns1:B>");
    assert_eq!(answer(&plain, &twice), "OK");
}

/// What is read before the import stops: the measured trigger logs have the rows before the place, and none after it.
#[test]
fn a_document_is_read_up_to_the_place_of_the_stop() {
    let rows = port("=urn:e", "", "0 x - Root;1 t - R;2 f - Id");
    let read = |nodes: &ir::XmlPort, inner: &str| {
        let text = format!(r#"<Root xmlns="urn:e">{inner}</Root>"#);
        let root = document(nodes, 0, &text).unwrap().unwrap();
        let names = elements_of(&root).map(|(_, x)| match stopped(x) {
            Some(_) => "stop".to_string(),
            None => x.name.clone(),
        });
        names.collect::<Vec<_>>().join(" ")
    };
    let row = "<R><Id>1</Id></R>";
    // A text after the last required child ends the import without an error.
    assert_eq!(read(&rows, &format!("{row}text{row}")), "R");
    let tail = port("=urn:e", "", "0 x - Root;1 t - R;2 f - Id;1 x - Tail");
    assert_eq!(read(&tail, &format!("{row}text<Tail>t</Tail>")), "R stop Tail");
    assert_eq!(read(&tail, &format!("{row}{row}")), "R R stop");
    assert_eq!(read(&tail, ""), "stop");
}
