//! An import takes the namespace rule or the port without it before its first trigger (al-vm `xmlports/import_route.rs`):
//! object trigger x document x schema. A declined import has the refusal, the trigger order and the error of the port without
//! the rule, and no mark of the rule. No measured port of the rule has an object trigger, so each such port is declined.

use al_builtins::assumptions::Assumption;
use al_testrun::Outcome;

const REFUSED: &str = "NamespacePrefix `` is not a declared namespace (not pinned)";
/// What both schemas answer at the end: BC cannot write the empty prefix (corpus:"LT XDN Namespace Tests"/XDN_TextLeaf_Import).
const EMPTY_PREFIX: &str = "The prefix  is not defined in the Namespaces property of the XMLPort.";

/// The object triggers of a port, what they log, and whether they raise or end the import of a port that has no rule.
const TRIGGERS: &[(&str, &str, &str, Ends)] = &[
    ("None", "", "", Ends::No),
    (
        "InitLogs",
        "trigger OnInitXmlPort() begin L.Add('init;'); end;",
        "init;",
        Ends::No,
    ),
    (
        "PreLogs",
        "trigger OnPreXmlPort() begin L.Add('pre;'); end;",
        "pre;",
        Ends::No,
    ),
    (
        "InitRaises",
        "trigger OnInitXmlPort() begin L.Add('init;'); Error('raised'); end;",
        "init;",
        Ends::Raises,
    ),
    (
        "PreRaises",
        "trigger OnPreXmlPort() begin L.Add('pre;'); Error('raised'); end;",
        "pre;",
        Ends::Raises,
    ),
    (
        "InitQuits",
        "trigger OnInitXmlPort() begin L.Add('init;'); currXMLport.Quit(); end;",
        "init;",
        Ends::Quits,
    ),
    (
        "PreQuits",
        "trigger OnPreXmlPort() begin L.Add('pre;'); currXMLport.Quit(); end;",
        "pre;",
        Ends::Quits,
    ),
    (
        "PostLogs",
        "trigger OnPostXmlPort() begin L.Add('post;'); end;",
        "",
        Ends::No,
    ),
];

#[derive(Clone, Copy, PartialEq)]
enum Ends {
    No,
    Raises,
    Quits,
}

/// The documents: name, one for the port whose schema builds, one for the port whose blank prefix has no `""` entry.
const DOCUMENTS: &[(&str, &str, &str)] = &[
    (
        "Accepted",
        r#"<Root xmlns="urn:d" xmlns:ns1="urn:1"><ns1:A>a</ns1:A><B>b</B></Root>"#,
        r#"<ns1:Root xmlns:ns1="urn:1"><R><ns1:K>1</ns1:K></R></ns1:Root>"#,
    ),
    ("OtherRoot", r#"<Other xmlns="urn:d"/>"#, "<Other/>"),
    ("Unreadable", "<Root", "<Root"),
    (
        "Missing",
        r#"<Root xmlns="urn:d" xmlns:ns1="urn:1"><ns1:A>a</ns1:A></Root>"#,
        r#"<ns1:Root xmlns:ns1="urn:1"/>"#,
    ),
];

fn source() -> String {
    let mut ports = String::new();
    let mut tests = String::new();
    for (i, (name, trigger, ..)) in TRIGGERS.iter().enumerate() {
        let (builds, blank) = (50300 + i, 50320 + i);
        ports.push_str(&format!(
            r#"
xmlport {builds} "XR Builds {name}" {{ Direction = Both; Format = Xml; UseRequestPage = false; Encoding = UTF8;
    DefaultNamespace = 'urn:d'; UseDefaultNamespace = true; Namespaces = ns1 = 'urn:1', ns2 = 'urn:1';
    schema {{ textelement(Root) {{ textelement(A) {{ NamespacePrefix = ns1; }} textelement(B) {{ }} }} }}
    {trigger} var L: Codeunit "XR Log"; }}
xmlport {blank} "XR Blank {name}" {{ Direction = Import; Format = Xml; UseRequestPage = false; Encoding = UTF8;
    Namespaces = ns1 = 'urn:1';
    schema {{ textelement(Root) {{ NamespacePrefix = ns1; tableelement(R; "XR Blob") {{ NamespacePrefix = ''; UseTemporary = true;
        fieldelement(K; R.K) {{ NamespacePrefix = ns1; }} }} }} }}
    {trigger} var L: Codeunit "XR Log"; }}
"#
        ));
        for (document, for_builds, for_blank) in DOCUMENTS {
            tests.push_str(&format!(
                "[Test] procedure Builds_{name}_{document}() begin Answer({builds}, '{for_builds}'); end;\n\
                 [Test] procedure Blank_{name}_{document}() begin Answer({blank}, '{for_blank}'); end;\n"
            ));
        }
    }
    format!(
        r#"
table 50280 "XR Blob" {{ fields {{ field(1; K; Integer) {{ }} field(2; B; Blob) {{ }} }} keys {{ key(PK; K) {{ }} }} }}
codeunit 50281 "XR Log" {{ SingleInstance = true; var T: Text;
    procedure Add(V: Text) begin T += V; end;
    procedure Take(): Text var V: Text; begin V := T; T := ''; exit(V); end; }}
{ports}
codeunit 50283 T {{ Subtype = Test;
    local procedure ImportThenOk(Id: Integer; Xml: Text)
    var R: Record "XR Blob" temporary; OutS: OutStream; InS: InStream;
    begin
        R.B.CreateOutStream(OutS, TextEncoding::UTF8);
        OutS.WriteText(Xml);
        R.B.CreateInStream(InS, TextEncoding::UTF8);
        Xmlport.Import(Id, InS);
        Error('imported');
    end;
    local procedure Answer(Id: Integer; Xml: Text)
    var L: Codeunit "XR Log"; E: Text;
    begin
        L.Take();
        asserterror ImportThenOk(Id, Xml);
        E := GetLastErrorText();
        Error('%1|%2', L.Take(), E);
    end;
{tests}
}}
"#
    )
}

/// The log and the last error of an import into the port whose schema builds, and whether the rule answered it.
fn builds(log: &str, ends: Ends, trigger: &str, document: &str) -> (String, bool) {
    if trigger == "None" && document == "Accepted" {
        return ("|imported".to_string(), true);
    }
    if trigger == "None" && document == "Missing" {
        let missing = "Imported XML cannot validate with the schema: The element 'Root' in namespace 'urn:d' has incomplete \
                       content. List of possible elements expected: 'A' in namespace 'urn:1' as well as 'B' in namespace 'urn:d'.";
        return (format!("|{missing}"), true);
    }
    let end = match ends {
        Ends::No => EMPTY_PREFIX,
        Ends::Raises => "raised",
        Ends::Quits => "imported",
    };
    (format!("{log}|{end}"), false)
}

#[test]
fn an_import_has_one_route_from_before_its_first_trigger() {
    let got = al_testkit::outcomes_and_marks_alone_in(&source(), "T");
    assert_eq!(got.len(), 2 * TRIGGERS.len() * DOCUMENTS.len());
    let mut wrong = Vec::new();
    for (name, outcome, marks) in got {
        let part: Vec<&str> = name.split('_').collect();
        let (_, _, log, ends) = TRIGGERS.iter().find(|t| t.0 == part[1]).unwrap();
        let ruled = marks.contains(&Assumption::XmlportEmptyNamespacePrefix);
        let by_rule = part[1] == "None" && ["Accepted", "Missing"].contains(&part[2]);
        let ok = match part[0] {
            "Builds" => {
                let (want, rule) = builds(log, *ends, part[1], part[2]);
                ruled == rule && matches!(&outcome, Outcome::Fail(f) if f.contains(&want))
            }
            _ if by_rule => ruled && matches!(&outcome, Outcome::Fail(f) if f.contains(&format!("|{EMPTY_PREFIX}"))),
            _ => !ruled && matches!(&outcome, Outcome::NotRun(why) if why.contains(REFUSED)),
        };
        if !ok {
            wrong.push(format!("{name}: {outcome:?} {marks:?}"));
        }
    }
    assert!(wrong.is_empty(), "{}", wrong.join("\n"));
}
