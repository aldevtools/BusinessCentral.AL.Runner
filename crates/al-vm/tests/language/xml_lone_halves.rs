//! Half of a surrogate pair in XML and names with characters XML does not allow (al-runner issue 10171): what the corpus did not
//! measure stays refused. The measured calls are run by the corpus itself (corpus:"Xml Invalid Chars Location",
//! corpus:"Xml Invalid Chars Elem Paths", corpus:"LT Xml Invalid Chars").

const HEAD: &str = r#"
codeunit 69977 C
{
    var
        Doc: XmlDocument;
        El: XmlElement;
        El2: XmlElement;
        At: XmlAttribute;
        Tx: XmlText;
        CD: XmlCData;
        Cm: XmlComment;
        PI: XmlProcessingInstruction;
        Decl: XmlDeclaration;
        Node: XmlNode;
        Opt: XmlWriteOptions;
        OutS: OutStream;
        OutS2: OutStream;
        InS: InStream;
        S: Text;
        H: Text;
        V: Text;
        Same: Boolean;
        Row: Record T;
        Row2: Record T;

    local procedure C(Code: Integer): Text
    var
        T: Text[1];
    begin
        T[1] := Code;
        exit(T);
    end;

    [TryFunction]
    local procedure TryWrite()
    begin
        Doc.WriteTo(OutS);
    end;

    [TryFunction]
    local procedure TryElement()
    begin
        El.WriteTo(OutS);
    end;
"#;

const TAIL: &str = r#"
}
table 69977 T
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Data; Blob) { }
    }
}
"#;

/// `V` is `x`, U+D800, `y`; `H` is U+D800 alone.
const REFUSED: &[(&str, &str)] = &[
    ("Name_OtherCharacter", "El := XmlElement.Create('x' + C(2) + 'y');"),
    ("Name_NoBreakSpace", "El := XmlElement.Create('x' + C(160) + 'y');"),
    ("Name_FirstCharacter", "El := XmlElement.Create(C(1) + 'y');"),
    ("Name_AfterDigit", "El := XmlElement.Create('x1' + C(1) + 'y');"),
    ("Name_TwoBad", "El := XmlElement.Create('x' + C(1) + ':y');"),
    ("Name_OtherAtTheEnd", "El := XmlElement.Create('x' + C(8));"),
    ("Name_LineFeedAtTheEnd", "El := XmlElement.Create('x' + C(10));"),
    (
        "Name_SetAttributeAtTheEnd",
        "El := XmlElement.Create('a'); El.SetAttribute('x' + C(9), 'z');",
    ),
    (
        "Name_SetAttributeAtTheEndText",
        "El := XmlElement.Create('a'); asserterror El.SetAttribute('x' + C(1), 'z'); S := GetLastErrorText();",
    ),
    ("Name_HighHalfAtTheEnd", "El := XmlElement.Create('x' + C(55296));"),
    (
        "Name_HighHalfBeforeOther",
        "El := XmlElement.Create('x' + C(55296) + 'z');",
    ),
    ("Name_OtherHalf", "El := XmlElement.Create('x' + C(56319) + 'y');"),
    (
        "Name_ElementNamespace",
        "El := XmlElement.Create('x' + C(1) + 'y', 'urn:x');",
    ),
    (
        "Name_ElementContent",
        "El := XmlElement.Create('x' + C(1) + 'y', '', 'c');",
    ),
    (
        "Name_AttributeNamespace",
        "At := XmlAttribute.Create('x' + C(1) + 'y', 'urn:x', 'z');",
    ),
    (
        "Name_SetAttributeNamespace",
        "El := XmlElement.Create('a'); El.SetAttribute('x' + C(1) + 'y', 'urn:x', 'z');",
    ),
    (
        "Name_SetAttributeEmptyNamespace",
        "El := XmlElement.Create('a'); El.SetAttribute('x' + C(1) + 'y', '', 'z');",
    ),
    (
        "Name_CollectionSet",
        "El := XmlElement.Create('a'); El.Attributes().Set('x' + C(1) + 'y', 'z');",
    ),
    (
        "Name_SetTarget",
        "PI := XmlProcessingInstruction.Create('t', 'd'); PI.SetTarget('x' + C(1) + 'y');",
    ),
    (
        "Name_RemoveAttribute",
        "El := XmlElement.Create('a'); El.RemoveAttribute('x' + C(1) + 'y');",
    ),
    ("Half_AtTheStart", "Tx := XmlText.Create(H + 'y');"),
    ("Half_AtTheEnd", "Tx := XmlText.Create('x' + H);"),
    ("Half_Two", "Tx := XmlText.Create('x' + H + 'y' + H + 'z');"),
    ("Half_OtherHalf", "Tx := XmlText.Create('x' + C(55297) + 'y');"),
    ("Half_WithDigit", "Tx := XmlText.Create('1' + H + 'y');"),
    ("Half_AddText", "El := XmlElement.Create('a'); El.Add(V);"),
    ("Half_CreateNameAndContent", "El := XmlElement.Create('a', '', 'b', V);"),
    (
        "Half_CreateNamespaceAndContent",
        "El := XmlElement.Create('a', 'urn:x', V);",
    ),
    ("Half_Namespace", "El := XmlElement.Create('a', V);"),
    ("Half_AttributeNamespace", "At := XmlAttribute.Create('b', 'urn:x', V);"),
    (
        "Half_SetAttributeOtherNamespace",
        "El := XmlElement.Create('a'); El.SetAttribute('b', 'urn:z', V);",
    ),
    (
        "Half_SetAttributeAgain",
        "El := XmlElement.Create('a'); El.SetAttribute('b', '1'); El.SetAttribute('b', V);",
    ),
    (
        "Half_CollectionSet",
        "El := XmlElement.Create('a'); El.Attributes().Set('b', V);",
    ),
    ("Half_ValueSet", "Tx := XmlText.Create('q'); Tx.Value(V);"),
    (
        "Half_SetData",
        "PI := XmlProcessingInstruction.Create('t', 'd'); PI.SetData(V);",
    ),
    ("Half_Declaration", "Decl := XmlDeclaration.Create(V, 'utf-8', '');"),
    (
        "Half_InnerXml",
        "El := XmlElement.Create('a', '', V); S := El.InnerXml();",
    ),
    (
        "Half_ValueOfAttached",
        "Tx := XmlText.Create(V); El := XmlElement.Create('a'); El.Add(Tx); S := Tx.Value();",
    ),
    (
        "Half_InnerTextOfRoot",
        "Doc := XmlDocument.Create(); Doc.Add(XmlElement.Create('a', '', V)); Doc.GetRoot(El); S := El.InnerText();",
    ),
    (
        "Half_InnerTextOfTwo",
        "El := XmlElement.Create('a', '', V); El.Add(XmlComment.Create('c')); S := El.InnerText();",
    ),
    (
        "Half_InnerTextOfCData",
        "El := XmlElement.Create('a'); El.Add(XmlCData.Create(V)); S := El.InnerText();",
    ),
    (
        "Half_InnerTextOfParent",
        "El := XmlElement.Create('p'); El.Add(XmlElement.Create('a', '', V)); S := El.InnerText();",
    ),
    (
        "Half_TextAddedBehind",
        "El := XmlElement.Create('a', '', V); El.Add('more'); S := El.InnerText();",
    ),
    (
        "Half_SelectNodes",
        r#"Doc := XmlDocument.Create(); Doc.Add(XmlElement.Create('a', '', V)); Doc.GetRoot(El); Same := Doc.SelectSingleNode('/a[.="q"]', Node);"#,
    ),
    (
        "Half_Moved",
        "Tx := XmlText.Create(V); El := XmlElement.Create('a'); El.Add(Tx); Tx.Remove(); S := Tx.Value();",
    ),
    (
        "Half_Copied",
        "Tx := XmlText.Create(V); El := XmlElement.Create('a'); El.Add(Tx); El2 := XmlElement.Create('b'); El2.Add(Tx); El2.WriteTo(S);",
    ),
    (
        "Half_WriteToUsed",
        "El := XmlElement.Create('a', '', V); Same := El.WriteTo(S);",
    ),
    (
        "Half_WriteToWithSibling",
        "El := XmlElement.Create('a', '', V); El.Add(XmlComment.Create('c')); El.WriteTo(S);",
    ),
    (
        "Half_WriteToWithAttribute",
        "El := XmlElement.Create('a', '', V); El.SetAttribute('b', '1'); El.WriteTo(S);",
    ),
    (
        "Half_WriteToOfParent",
        "El := XmlElement.Create('p'); El.Add(XmlElement.Create('a', '', V)); El.WriteTo(S);",
    ),
    (
        "Half_WriteToOfChild",
        "El := XmlElement.Create('p'); El2 := XmlElement.Create('a', '', V); El.Add(El2); El2.WriteTo(S);",
    ),
    (
        "Half_ElementOptions",
        "El := XmlElement.Create('a', '', V); Opt.PreserveWhitespace(true); El.WriteTo(Opt, S);",
    ),
    (
        "Half_DocumentOptionsFalse",
        "Doc := XmlDocument.Create(); Doc.Add(XmlElement.Create('a', '', V)); Doc.GetRoot(El); Opt.PreserveWhitespace(false); Doc.WriteTo(Opt, S);",
    ),
    (
        "Half_DocumentNode",
        "Doc := XmlDocument.Create(); Doc.Add(XmlElement.Create('a', '', V)); Doc.GetRoot(El); Doc.AsXmlNode().WriteTo(S);",
    ),
    (
        "Half_DocumentWithDeclaration",
        "Doc := XmlDocument.Create(); Doc.Add(XmlElement.Create('a', '', V)); Doc.GetRoot(El); Doc.SetDeclaration(XmlDeclaration.Create('1.0', 'utf-8', '')); Doc.WriteTo(S);",
    ),
    ("Half_CDataAlone", "XmlCData.Create(V).WriteTo(S);"),
    ("Half_CommentAlone", "XmlComment.Create(V).WriteTo(S);"),
    ("Half_AttributeAlone", "XmlAttribute.Create('b', V).WriteTo(S);"),
    (
        "Half_AttributeStream",
        "At := XmlAttribute.Create('b', V); Row.Data.CreateOutStream(OutS); At.WriteTo(OutS);",
    ),
    (
        "Half_TextStream",
        "Tx := XmlText.Create(V); Row.Data.CreateOutStream(OutS); Tx.WriteTo(OutS);",
    ),
    ("Half_TextNode", "XmlText.Create(V).AsXmlNode().WriteTo(S);"),
    (
        "Half_CommentStream",
        "El := XmlElement.Create('a'); El.Add(XmlComment.Create(V)); Row.Data.CreateOutStream(OutS); El.WriteTo(OutS);",
    ),
    (
        "Half_AttributeNamedXmlns",
        "El := XmlElement.Create('a'); El.SetAttribute('xmlns', V); El.WriteTo(S);",
    ),
    (
        "Half_StreamWithEncoding",
        "Doc := XmlDocument.Create(); Doc.Add(XmlElement.Create('a', '', V)); Doc.GetRoot(El); Row.Data.CreateOutStream(OutS, TextEncoding::UTF8); Doc.WriteTo(OutS);",
    ),
    (
        "Half_StreamAfterText",
        "Doc := XmlDocument.Create(); Doc.Add(XmlElement.Create('a', '', V)); Doc.GetRoot(El); Row.Data.CreateOutStream(OutS); OutS.WriteText('abc'); Doc.WriteTo(OutS);",
    ),
    (
        "Half_StreamOpenedTwice",
        "Doc := XmlDocument.Create(); Doc.Add(XmlElement.Create('a', '', V)); Doc.GetRoot(El); Row.Data.CreateOutStream(OutS); Row.Data.CreateOutStream(OutS); Doc.WriteTo(OutS);",
    ),
    (
        "Half_ThenWriteText",
        "Doc := XmlDocument.Create(); Doc.Add(XmlElement.Create('a', '', V)); Doc.GetRoot(El); Row.Data.CreateOutStream(OutS); if TryWrite() then; OutS.WriteText('abc');",
    ),
    (
        "Half_ThenSameWrite",
        "Doc := XmlDocument.Create(); Doc.Add(XmlElement.Create('a', '', V)); Doc.GetRoot(El); Row.Data.CreateOutStream(OutS); if TryWrite() then; Doc.WriteTo(OutS);",
    ),
    (
        "Half_ThenOtherXml",
        "Doc := XmlDocument.Create(); Doc.Add(XmlElement.Create('a', '', V)); Doc.GetRoot(El); Row.Data.CreateOutStream(OutS); if TryWrite() then; XmlElement.Create('q').WriteTo(OutS);",
    ),
    (
        "Half_ThenOtherAttribute",
        "Doc := XmlDocument.Create(); Doc.Add(XmlElement.Create('a', '', V)); Doc.GetRoot(El); Row.Data.CreateOutStream(OutS); if TryWrite() then; XmlAttribute.Create('q', '1').WriteTo(OutS);",
    ),
    (
        "Half_ThenReopened",
        "Doc := XmlDocument.Create(); Doc.Add(XmlElement.Create('a', '', V)); Doc.GetRoot(El); Row.Data.CreateOutStream(OutS); if TryWrite() then; Row.Data.CreateOutStream(OutS); OutS.WriteText('abc');",
    ),
    (
        "Half_ThenCopyStream",
        "Doc := XmlDocument.Create(); Doc.Add(XmlElement.Create('a', '', V)); Doc.GetRoot(El); Row.Data.CreateOutStream(OutS); if TryWrite() then; Row2.Data.CreateOutStream(OutS2); OutS2.WriteText('abc'); Row2.Data.CreateInStream(InS); CopyStream(OutS, InS);",
    ),
    (
        "Plain_SetAttribute",
        "El := XmlElement.Create('a'); El.SetAttribute('b', V); El.SetAttribute('b', 'plain');",
    ),
    (
        "Plain_SetAttributeNamespace",
        "El := XmlElement.Create('a'); El.SetAttribute('b', 'urn:x', V); El.SetAttribute('b', 'urn:x', 'plain');",
    ),
    (
        "Plain_CollectionSet",
        "El := XmlElement.Create('a'); El.SetAttribute('b', V); El.Attributes().Set('b', 'plain');",
    ),
    (
        "Plain_RemoveAttribute",
        "El := XmlElement.Create('a'); El.SetAttribute('b', V); El.RemoveAttribute('b');",
    ),
    (
        "Plain_RemoveAllAttributes",
        "El := XmlElement.Create('a'); El.SetAttribute('b', V); El.RemoveAllAttributes();",
    ),
    (
        "Plain_ReplaceNodes",
        "El := XmlElement.Create('a', '', V); El.ReplaceNodes('plain');",
    ),
    (
        "Plain_RemoveNodes",
        "El := XmlElement.Create('a', '', V); El.RemoveNodes();",
    ),
    ("Plain_TextValue", "Tx := XmlText.Create(V); Tx.Value('plain');"),
    ("Plain_CDataValue", "CD := XmlCData.Create(V); CD.Value('plain');"),
    ("Plain_CommentValue", "Cm := XmlComment.Create(V); Cm.Value('plain');"),
    (
        "Plain_AttributeValue",
        "At := XmlAttribute.Create('b', V); At.Value('plain');",
    ),
    (
        "Plain_SetData",
        "PI := XmlProcessingInstruction.Create('t', V); PI.SetData('plain');",
    ),
    (
        "Bytes_ElementD800",
        "El := XmlElement.Create('a', '', V); Row.Data.CreateOutStream(OutS); if TryElement() then; if Row.Data.Length() = 0 then;",
    ),
    (
        "Bytes_ElementDC00",
        "El := XmlElement.Create('a', '', 'x' + C(56320) + 'y'); Row.Data.CreateOutStream(OutS); if TryElement() then; if Row.Data.Length() = 0 then;",
    ),
    (
        "Bytes_ElementDBFF",
        "El := XmlElement.Create('a', '', 'x' + C(56319) + 'y'); Row.Data.CreateOutStream(OutS); if TryElement() then; if Row.Data.Length() = 0 then;",
    ),
    (
        "Bytes_ElementDFFF",
        "El := XmlElement.Create('a', '', 'x' + C(57343) + 'y'); Row.Data.CreateOutStream(OutS); if TryElement() then; if Row.Data.Length() = 0 then;",
    ),
    (
        "Bytes_ElementReversed",
        "El := XmlElement.Create('a', '', 'x' + C(56832) + C(55357) + 'y'); Row.Data.CreateOutStream(OutS); if TryElement() then; if Row.Data.Length() = 0 then;",
    ),
    (
        "Bytes_DocumentDBFF",
        "Doc := XmlDocument.Create(); Doc.Add(XmlElement.Create('a', '', 'x' + C(56319) + 'y')); Row.Data.CreateOutStream(OutS); if TryWrite() then; if Row.Data.Length() = 0 then;",
    ),
    (
        "Bytes_DocumentDFFF",
        "Doc := XmlDocument.Create(); Doc.Add(XmlElement.Create('a', '', 'x' + C(57343) + 'y')); Row.Data.CreateOutStream(OutS); if TryWrite() then; if Row.Data.Length() = 0 then;",
    ),
    (
        "Bytes_DocumentReversed",
        "Doc := XmlDocument.Create(); Doc.Add(XmlElement.Create('a', '', 'x' + C(56832) + C(55357) + 'y')); Row.Data.CreateOutStream(OutS); if TryWrite() then; if Row.Data.Length() = 0 then;",
    ),
    (
        "Bytes_HasValue",
        "El := XmlElement.Create('a', '', V); Row.Data.CreateOutStream(OutS); if TryElement() then; Same := Row.Data.HasValue();",
    ),
    (
        "Bytes_Read",
        "El := XmlElement.Create('a', '', V); Row.Data.CreateOutStream(OutS); if TryElement() then; Row.Data.CreateInStream(InS); InS.ReadText(S);",
    ),
    (
        "Bytes_Reopened",
        "El := XmlElement.Create('a', '', V); Row.Data.CreateOutStream(OutS); if TryElement() then; Row.Data.CreateOutStream(OutS2); if Row.Data.Length() = 0 then;",
    ),
    (
        "Bytes_OfACopy",
        "El := XmlElement.Create('a', '', V); Row.Data.CreateOutStream(OutS); if TryElement() then; Row2 := Row; if Row2.Data.Length() = 0 then;",
    ),
    (
        "Bytes_WrittenOn",
        "El := XmlElement.Create('a', '', V); Row.Data.CreateOutStream(OutS); if TryElement() then; OutS.WriteText('abc');",
    ),
];

/// The error itself is measured where the bytes are not: the call raises, and only a look into the Blob refuses.
#[test]
fn a_stop_with_unknown_bytes_raises() {
    let mut source = HEAD.to_string();
    source.push_str(
        "    procedure Raises()\n    begin\n        El := XmlElement.Create('a', '', 'x' + C(55296) + 'y');\n        \
         Row.Data.CreateOutStream(OutS);\n        if TryElement() then\n            Error('no error');\n        \
         if GetLastErrorCode() <> 'Argument' then\n            Error('other error');\n    end;\n",
    );
    source.push_str(TAIL);
    let mut b = al_testkit::Built::from_source(&source);
    let (object, routine) = b.routine_in("C", "Raises");
    let answer = b.call(object, routine, vec![]).err();
    assert!(answer.is_none(), "{answer:?}");
}

#[test]
fn shapes_outside_the_measured_cells_are_refused() {
    let mut source = HEAD.to_string();
    for (name, body) in REFUSED {
        source.push_str(&format!(
            "    procedure {name}()\n    begin\n        H := C(55296);\n        V := 'x' + H + 'y';\n        {body}\n    end;\n"
        ));
    }
    source.push_str(TAIL);
    let mut served = Vec::new();
    for (name, _) in REFUSED {
        let mut b = al_testkit::Built::from_source(&source);
        let (object, routine) = b.routine_in("C", name);
        let answer = format!("{:?}", b.call(object, routine, vec![]).err());
        if !answer.contains("Unsupported") {
            served.push(format!("{name}: {answer}"));
        }
    }
    assert!(served.is_empty(), "{served:#?}");
}
