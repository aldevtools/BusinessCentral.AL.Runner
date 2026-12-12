//! Media and MediaSet fields. The stream source is a Blob field (the corpus uses the "Temp Blob"
//! codeunit, which lives outside the workspace). Each test names the corpus test it follows.

use al_builtins::native::Signal;
use al_builtins::value::Value;
use al_vm::{Engine, Session};

const TABLE: &str = r#"
table 60980 "ALT Media"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Description; Text[100]) { }
        field(3; Picture; Media) { }
        field(4; Images; MediaSet) { }
        field(5; Src; Blob) { }
    }
    keys { key(PK; "Code") { } }
}
// The platform table is not in the test workspace: a table of its id, name, fields and key stands in. The MediaSet methods
// keep the items of a set in its rows (al-vm `records/tenant_media_set_rows.rs`).
table 2000000183 "Tenant Media Set"
{
    fields
    {
        field(1; ID; Guid) { } field(2; "Media ID"; Media) { } field(3; "Company Name"; Text[30]) { }
        field(4; "Media Index"; BigInteger) { }
    }
    keys { key(PK; ID, "Media ID") { } }
}
"#;

fn text(vars: &str, body: &str) -> Result<String, Signal> {
    let src = format!(
        "{TABLE}codeunit 50100 C {{ procedure F(): Text var Rec: Record \"ALT Media\"; Rec2: Record \"ALT Media\"; Tmp: Record \"ALT Media\" temporary; a: Text; id: Guid; ins: InStream; outs: OutStream; {vars} begin {body} end; }}"
    );
    let l = al_testkit::compile(&src);
    let blocked = l
        .unsupported
        .iter()
        .map(|o| o.iter().map(|r| r.first().map(|r| r.to_string())).collect())
        .collect();
    let oi = l
        .program
        .objects
        .iter()
        .position(|o| o.routines.iter().any(|r| r.name == "F"))
        .expect("object");
    let ri = l.program.objects[oi]
        .routines
        .iter()
        .position(|r| r.name == "F")
        .unwrap();
    let engine = Engine::new(l.program, blocked);
    let mut s = Session::new(engine);
    let inst = s.instance(oi);
    match s.call(oi, ri, inst, vec![])?.0 {
        Value::Text(t) => Ok(t.to_string()),
        other => panic!("{other:?}"),
    }
}

/// Writes `bytes` into the Src blob of `Rec` and opens `ins` over it.
fn feed(rec: &str, bytes: &str) -> String {
    format!("{rec}.Src.CreateOutStream(outs); outs.WriteText('{bytes}'); {rec}.Src.CreateInStream(ins);")
}

fn yn(b: &str) -> String {
    format!("a += Format({b});")
}

#[test]
fn an_empty_media_and_media_set_answer_a_null_media_id() {
    // corpus:"Test Media Empty MediaId": Init without Insert, after Insert, and read back by
    // Get into two variables.
    let body = format!(
        "Rec.Init(); Rec.Code := 'E0'; {} {}
         Rec.Insert(); {} {}
         Rec2.Get('E0'); {} {} {}",
        yn("IsNullGuid(Rec.Picture.MediaId())"),
        yn("IsNullGuid(Rec.Images.MediaId())"),
        yn("IsNullGuid(Rec.Picture.MediaId())"),
        yn("IsNullGuid(Rec.Images.MediaId())"),
        yn("IsNullGuid(Rec2.Picture.MediaId())"),
        yn("IsNullGuid(Rec2.Images.MediaId())"),
        yn("Rec.Picture.MediaId() = Rec2.Picture.MediaId()"),
    ) + " exit(a);";
    assert_eq!(text("", &body).unwrap(), "YesYesYesYesYesYesYes");
}

#[test]
fn a_media_set_nothing_was_added_to_counts_zero_and_removes_nothing() {
    // corpus:"Test MediaSet Persistence"/MediaSet_Count_NeverTouched_ReturnsZero (Count) and corpus:"Test MediaSet Persistence"/MediaSet_Remove_NeverInserted_ReturnsFalse, corpus:"Test MediaSet Persistence"/MediaSet_Temporary_ImportStream_Get_CountIsOne (Remove of an id never inserted).
    let body = format!(
        "Rec.Code := 'C1'; Rec.Insert(); a += Format(Rec.Images.Count()); {} exit(a);",
        yn("Rec.Images.Remove(CreateGuid())")
    );
    assert_eq!(text("", &body).unwrap(), "0No");
}

#[test]
fn an_imported_media_survives_modify_and_get() {
    // corpus:"Test MediaSet Persistence"/Media_ImportStream_ModifyThenGet_HasValueTrue (Media_ImportStream_ModifyThenGet_HasValueTrue).
    let body = format!(
        "Rec.Code := 'M1'; Rec.Insert(); {} id := Rec.Picture.ImportStream(ins, 'a picture'); Rec.Modify();
         {} Rec.Get('M1'); {} exit(a);",
        feed("Rec", "bytes"),
        yn("IsNullGuid(id)"),
        yn("Rec.Picture.HasValue()")
    );
    assert_eq!(text("", &body).unwrap(), "NoYes");
}

#[test]
fn an_import_with_a_file_name_fills_the_field_like_the_other_forms() {
    // Base Application's Document Attachment imports with `ImportStream(Stream, '', '', FileName)`
    // ("description and mime-type are set empty and will be automatically set by platform code from
    // the filename"). What the file name changes is visible only in the Tenant Media row, which this
    // runtime does not read (ADR-017); the field and the bytes behave as in the three argument form
    // (corpus:"Test MediaSet Persistence"/Media_ImportStream_ModifyThenGet_HasValueTrue).
    let body = format!(
        "Rec.Code := 'F1'; Rec.Insert(); {} id := Rec.Picture.ImportStream(ins, '', '', 'doc.pdf'); Rec.Modify();
         {} Rec.Get('F1'); {} exit(a);",
        feed("Rec", "bytes"),
        yn("IsNullGuid(id)"),
        yn("Rec.Picture.HasValue()")
    );
    assert_eq!(text("", &body).unwrap(), "NoYes");
}

#[test]
fn an_import_is_not_saved_until_the_record_is() {
    // The field holds the media's id only once Modify wrote it: a second Get without it reads an
    // empty field (corpus:"Test Media Empty MediaId"/Media_MediaId_EmptyField_GetIntoTwoVariables_IsNullAndEqual reads an empty field after Insert).
    let body = format!(
        "Rec.Code := 'M2'; Rec.Insert(); {} id := Rec.Picture.ImportStream(ins, 'x'); {} Rec2.Get('M2'); {} exit(a);",
        feed("Rec", "bytes"),
        yn("Rec.Picture.HasValue()"),
        yn("Rec2.Picture.HasValue()")
    );
    assert_eq!(text("", &body).unwrap(), "YesNo");
}

#[test]
fn an_imported_media_set_has_one_item_whose_id_differs_from_the_set_id() {
    // corpus:"Test MediaSet Persistence"/MediaSet_ImportStream_ModifyThenGet_CountIsOne, corpus:"Test MediaSet Persistence"/MediaSet_ImportStream_ModifyThenGetSecondVariable_CountIsOne, corpus:"Test MediaSet Persistence"/MediaSet_ImportStream_MediaId_EqualsReturnedId, corpus:"Test MediaSet Persistence"/MediaSet_ImportStream_Item_DiffersFromMediaId (CountIsOne, MediaId_EqualsReturnedId, Item_DiffersFromMediaId)
    // and corpus:"Test MediaSet Persistence"/MediaSet_ImportStream_ModifyThenGetSecondVariable_CountIsOne (read through a second record variable).
    let body = format!(
        "Rec.Code := 'MS1'; Rec.Insert(); {} id := Rec.Images.ImportStream(ins, 'sample image'); Rec.Modify();
         {} Rec2.Get('MS1'); a += Format(Rec2.Images.Count()); {} {} {} exit(a);",
        feed("Rec", "bytes"),
        yn("IsNullGuid(id)"),
        yn("Rec2.Images.MediaId() = id"),
        yn("Rec2.Images.Item(1) = id"),
        yn("IsNullGuid(Rec2.Images.Item(1))"),
    );
    assert_eq!(text("", &body).unwrap(), "No1YesNoNo");
}

#[test]
fn removing_an_item_empties_the_set_after_modify_and_get() {
    // corpus:"Test MediaSet Persistence"/MediaSet_Remove_ModifyThenGet_CountIsZero, corpus:"Test MediaSet Persistence"/MediaSet_Remove_NeverInserted_ReturnsFalse (MediaSet_Remove_ModifyThenGet_CountIsZero).
    let body = format!(
        "Rec.Code := 'MS6'; Rec.Insert(); {} Rec.Images.ImportStream(ins, 'to be removed'); Rec.Modify();
         Rec.Get('MS6'); id := Rec.Images.Item(1); {} Rec.Modify(); Rec.Get('MS6'); a += Format(Rec.Images.Count()); exit(a);",
        feed("Rec", "bytes"),
        yn("Rec.Images.Remove(id)")
    );
    assert_eq!(text("", &body).unwrap(), "Yes0");
}

#[test]
fn a_temporary_record_keeps_its_media_set() {
    // streams/media/TestMediaSetPersistence.al:265-285.
    let body = format!(
        "Tmp.Code := 'TMP1'; Tmp.Insert(); {} id := Tmp.Images.ImportStream(ins, 'temp record'); Tmp.Modify();
         {} Tmp.Get('TMP1'); a += Format(Tmp.Images.Count()); exit(a);",
        feed("Tmp", "bytes"),
        yn("IsNullGuid(id)")
    );
    assert_eq!(text("", &body).unwrap(), "No1");
}

#[test]
fn a_look_at_the_exported_bytes_is_refused() {
    // corpus:"W7 Media Probes"/ExportStream_OfAnImportedPicture (corpus bump 34): BC re-encodes an imported PNG on every major, into bytes the corpus does not
    // pin, so reading what ExportStream wrote is refused (corpus:"Test Media Png Import"/Media_ExportStream_ValidPng_RoundTripsPreservingDimensions asserts only the signature and
    // the dimensions, which the runtime cannot produce without the encoder).
    let body = format!(
        "Rec.Code := 'PNG2'; Rec.Insert(); {} Rec.Picture.ImportStream(ins, 'png', 'image/png'); Rec.Modify(); Rec.Get('PNG2');
         Rec2.Src.CreateOutStream(outs); Rec.Picture.ExportStream(outs); Rec2.Src.CreateInStream(ins); ins.ReadText(a); exit(a);",
        feed("Rec", "PNG-signature-and-1x1")
    );
    assert!(matches!(text("", &body), Err(Signal::Unsupported(_))));
}

#[test]
fn what_the_corpus_does_not_pin_is_refused() {
    let refused = |body: String, why: &str| {
        let r = text("", &body);
        assert!(
            matches!(&r, Err(Signal::Unsupported(m)) if m.contains(why)),
            "{body}: {r:?}"
        );
    };
    // A MediaSet that already has members takes another (corpus:"LT StT Media"/MediaSetImportTwiceAdds `count` 2).
    let body = format!(
        "Rec.Code := 'R2'; Rec.Insert(); {} Rec.Images.ImportStream(ins, 'a'); {} Rec.Images.ImportStream(ins, 'b'); exit(Format(Rec.Images.Count()));",
        feed("Rec", "x"),
        feed("Rec", "y")
    );
    assert_eq!(text("", &body).unwrap(), "2");
    // An item index past the members of an empty set raises (corpus:"LT StT Media"/MediaSetEmpty `item1`); a negative one is not
    // pinned.
    let r = text(
        "",
        "Rec.Code := 'R3'; Rec.Insert(); id := Rec.Images.Item(1); exit('');",
    );
    assert!(
        matches!(&r, Err(Signal::Error(e)) if e.message == "Argument was out of range: index."),
        "{r:?}"
    );
    refused(
        "Rec.Code := 'R3'; Rec.Insert(); id := Rec.Images.Item(-1); exit('');".into(),
        "outside the set",
    );
}

// al-runner issue 5993: ExportStream of an empty Media field answers false and writes nothing (corpus:"LT StT Media"
// SO_MediaExportStream_InitNotInserted, SO_MediaExportStream_InsertedEmpty).
#[test]
fn export_of_an_empty_field_answers_false() {
    assert_eq!(
        text(
            "",
            "Rec.Code := 'R4'; Rec.Insert(); Rec2.Src.CreateOutStream(outs); exit(Format(Rec.Picture.ExportStream(outs)));"
        )
        .unwrap(),
        "No"
    );
}

// The Layout of a Report Layout List row that names no layout of a report (here: a row never read) refuses when its export runs;
// the export of a layout is in reporting/report_layout_list_export.rs. The platform table is not in the test workspace: a table of
// that name stands in.
#[test]
fn export_of_a_report_layout_list_layout_is_refused() {
    let src = "table 2000000234 \"Report Layout List\" { fields { field(1; \"Report ID\"; Integer) { } field(4; Layout; Media) { } } keys { key(PK; \"Report ID\") { } } }
        table 60981 B { fields { field(1; K; Integer) { } field(2; Src; Blob) { } } keys { key(PK; K) { } } }
        codeunit 50102 C { procedure F(): Text var L: Record \"Report Layout List\"; B: Record B; outs: OutStream; begin
            B.Src.CreateOutStream(outs); L.Layout.ExportStream(outs); exit(''); end; }";
    let r = al_testkit::run_in(src, "C", "F");
    assert!(
        matches!(&r, Err(Signal::Unsupported(m)) if m.contains("Report Layout List")),
        "{r:?}"
    );
}

// al-runner issue 5993. corpus:"LT StT Media"/MediaExportStreamEmpty MediaExportStreamEmpty and corpus:"W7 Media Probes"/ExportStream_OfAnEmptyField ExportStream_OfAnEmptyField:
// ExportStream of an empty Media field raises no error and writes nothing.
#[test]
fn export_of_an_empty_field_writes_nothing() {
    let body = "Rec.Init(); Rec.Code := 'E1'; Rec2.Code := 'B'; Rec2.Insert(); Rec2.Src.CreateOutStream(outs); \
         Rec.Picture.ExportStream(outs); Rec2.Modify(); Rec2.Get('B'); Rec2.CalcFields(Src); \
         exit(Format(Rec2.Src.Length()) + '|' + Format(Rec.Picture.HasValue()));";
    assert_eq!(text("", body).unwrap(), "0|No");
}

// corpus:"PX Media Probe": importing into a Media field that already holds a value replaces it. The exported bytes cannot
// show it any more (they are refused, corpus:"W7 Media Probes"/ExportStream_OfAnImportedPicture); the second import still runs.
#[test]
fn importing_into_a_media_that_holds_a_value_replaces_it() {
    let body = format!(
        "Rec.Code := 'R1'; Rec.Insert(); {} Rec.Picture.ImportStream(ins, 'a'); {} Rec.Picture.ImportStream(ins, 'b');
         exit(Format(Rec.Picture.HasValue()));",
        feed("Rec", "x"),
        feed("Rec", "y")
    );
    assert_eq!(text("", &body).unwrap(), "Yes");
}

// ---- Media.ImportFile of a file that exists --------------------------------------------------------------------------

const TENANT_MEDIA: &str = r#"
table 2000000184 "Tenant Media"
{
    fields
    {
        field(1; ID; Guid) { } field(2; Description; Text[250]) { } field(3; Content; Blob) { }
        field(4; "Mime Type"; Text[100]) { } field(5; Height; Integer) { } field(6; Width; Integer) { }
        field(11; "File Name"; Text[250]) { }
    }
    keys { key(PK; ID) { } }
}
"#;

/// A JPEG of 3 x 2 pixels as far as its size goes: SOI, APP0, SOF0, EOI.
fn jpeg() -> Vec<u8> {
    let mut b = vec![0xFF, 0xD8, 0xFF, 0xE0, 0x00, 0x10];
    b.extend_from_slice(b"JFIF\0\x01\x01\x00\x00\x01\x00\x01\x00\x00");
    b.extend_from_slice(&[0xFF, 0xC0, 0x00, 0x11, 0x08, 0x00, 0x02, 0x00, 0x03, 0x03]);
    b.extend_from_slice(&[1, 0x22, 0, 2, 0x11, 1, 3, 0x11, 1]);
    b.extend_from_slice(&[0xFF, 0xD9]);
    b
}

/// `jpeg()` with the JFIF header of the DemoTool's pictures: units 1 (dots per inch), density 300 x 300.
fn jpeg_300dpi() -> Vec<u8> {
    let mut b = jpeg();
    b[13..18].copy_from_slice(&[0x01, 0x01, 0x2C, 0x01, 0x2C]);
    b
}

/// A PNG of 4 x 5 pixels as far as its size goes.
fn png() -> Vec<u8> {
    let mut b = vec![0x89, b'P', b'N', b'G', 0x0d, 0x0a, 0x1a, 0x0a, 0, 0, 0, 13];
    b.extend_from_slice(b"IHDR");
    b.extend_from_slice(&[0, 0, 0, 4, 0, 0, 0, 5, 8, 6, 0, 0, 0, 0, 0, 0, 0]);
    b
}

fn import_file(body: &str) -> Result<String, Signal> {
    import_file_on(None, body)
}

/// The 911-byte Word package every cell of corpus PR 1469 imports (onprem streams/media/MediaDocxRezip.al:46-57 DocxBase64, the
/// RdDocxBase64 of corpus:"LT S Media Files"): `[Content_Types].xml`, `_rels/.rels` and `word/document.xml`, deflated.
pub(crate) fn word_package() -> Vec<u8> {
    al_host::inproc::from_base64(WORD_PACKAGE_BASE64).unwrap()
}

const WORD_PACKAGE_BASE64: &str = "UEsDBBQAAAAIAAAAIVx5bjPX6AAAAK0BAAATAAAAW0NvbnRlbnRfVHlwZXNdLnhtbH1QyU7DMBD9FWuuKHHggBCK0wPLETiUDxjZk8SqN3nc0v49Tlt6QIXjzFv1+tXeO7GjzDYGBbdtB4KCjsaGScHn+rV5AMEFg0EXAyk4EMNq6NeHRCyqNrCCuZT0KCXrmTxyGxOFiowxeyz1zJNMqDc4kbzrunupYygUSlMWDxj6Zxpx64p42df3qUcmxyCeTsQlSwGm5KzGUnG5C+ZXSnNOaKvyyOHZJr6pBJBXExbk74Cz7r0Ok60h8YG5vKGvLPkVs5Em6q2vyvZ/mys94zhaTRf94pZy1MRcF/euvSAebfjpL49zD99QSwMEFAAAAAgAAAAhXJv9N+qtAAAAKQEAAAsAAABfcmVscy8ucmVsc43POw7CMAwG4KtE3mlaBoRQ0y4IqSsqB7ASN61oHkrCo7cnAwNFDIy2f3+W6/ZpZnanECdnBVRFCYysdGqyWsClP232wGJCq3B2lgQsFKFt6jPNmPJKHCcfWTZsFDCm5A+cRzmSwVg4TzZPBhcMplwGzT3KK2ri27Lc8fBpwNpknRIQOlUB6xdP/9huGCZJRydvhmz6ceIrkWUMmpKAhwuKq3e7yCzwpuarF5sXUEsDBBQAAAAIAAAAIVzXDGLpogAAANcAAAARAAAAd29yZC9kb2N1bWVudC54bWxFjkEOwiAQRa9C2FuqC2Oa0m6MK1emHgBhbJvADAG09vZCXbh5PzOT/zJt/3GWvSHEmVDyfVVzBqjJzDhKfh8uuxNnMSk0yhKC5CtE3nft0hjSLweYWBZgbBbJp5R8I0TUEzgVK/KA+fak4FTKYxjFQsH4QBpizH5nxaGuj8KpGXlRPsisJX1BKEjddWC3M0vgvFUJWlF2hWGj3/jrif9P3RdQSwECFAMUAAAACAAAACFceW4z1+gAAACtAQAAEwAAAAAAAAAAAAAAgAEAAAAAW0NvbnRlbnRfVHlwZXNdLnhtbFBLAQIUAxQAAAAIAAAAIVyb/TfqrQAAACkBAAALAAAAAAAAAAAAAACAARkBAABfcmVscy8ucmVsc1BLAQIUAxQAAAAIAAAAIVzXDGLpogAAANcAAAARAAAAAAAAAAAAAACAAe8BAAB3b3JkL2RvY3VtZW50LnhtbFBLBQYAAAAAAwADALkAAADAAgAAAAA=";

/// One zip local file header for the entry `first`, with no data and no central directory: a cut package.
pub(crate) fn local_header(first: &str) -> Vec<u8> {
    let mut b = b"PK\x03\x04".to_vec();
    b.extend_from_slice(&[20, 0, 0, 0, 8, 0, 0, 0, 0, 0]);
    b.extend_from_slice(&[0; 12]);
    b.extend_from_slice(&u16::try_from(first.len()).unwrap().to_le_bytes());
    b.extend_from_slice(&[0, 0]);
    b.extend_from_slice(first.as_bytes());
    b
}

fn docx() -> Vec<u8> {
    word_package()
}

fn import_file_on(bc: Option<&str>, body: &str) -> Result<String, Signal> {
    import_with_files(bc, &[], body)
}

/// Runs `body` as the procedure F of a codeunit with `Rec`, `T` (Tenant Media) and `id`, over the files below plus `extra`.
pub(crate) fn import_with_files(bc: Option<&str>, extra: &[(&str, Vec<u8>)], body: &str) -> Result<String, Signal> {
    use al_host::FileSystem;
    let src = format!(
        "{TABLE}{TENANT_MEDIA}codeunit 50101 C {{ procedure F(): Text var Rec: Record \"ALT Media\"; T: Record \"Tenant Media\"; id: Guid; {body} }}"
    );
    let l = al_testkit::compile(&src);
    let oi = l.program.objects.iter().position(|o| o.name == "C").unwrap();
    let ri = l.program.objects[oi]
        .routines
        .iter()
        .position(|r| r.name == "F")
        .unwrap();
    let mut files = al_host::MemFileSystem::default();
    files.write("\\TEMP\\a.jpg", &jpeg()).unwrap();
    files.write("\\TEMP\\dpi.jpg", &jpeg_300dpi()).unwrap();
    files.write("\\TEMP\\p.jpg", &png()).unwrap();
    files.write("\\TEMP\\b.png", &png()).unwrap();
    files.write("\\TEMP\\c.png", &jpeg()).unwrap();
    files.write("\\TEMP\\d.gif", &png()).unwrap();
    files.write("\\TEMP\\E.PNG", &png()).unwrap();
    files.write("\\TEMP\\t.docx", &docx()).unwrap();
    files.write("\\TEMP\\u.docx", &jpeg()).unwrap();
    for (name, bytes) in extra {
        files.write(name, bytes).unwrap();
    }
    let target = bc.map(|bc| al_version::Target::for_bc(al_version::BcVersion::parse(bc).unwrap()));
    let engine = al_vm::Engine::with_target(l.program.clone(), al_testkit::blocked(&l), target);
    let mut s = Session::with_host(engine, al_host::Host::default().with_files(files));
    let inst = s.instance(oi);
    match s.call(oi, ri, inst, vec![])?.0 {
        Value::Text(t) => Ok(t.to_string()),
        other => panic!("{other:?}"),
    }
}

const DESCRIBE: &str = "Rec.Code := 'A'; Rec.Insert(); T.Get(id); exit(Format(Rec.Picture.HasValue()) + '|' + T.Description + '|' + \
                        T.\"Mime Type\" + '|' + Format(T.Width) + 'x' + Format(T.Height) + '|' + T.\"File Name\");";

// onprem corpus:"LT S Media Files"/QX_MediaAndMediaSet_ImportFile_Jpeg QX_MediaAndMediaSet_ImportFile_Jpeg: the returned id is the media's, image/jpeg from a
// .jpg (and .JPG) file, the picture's size, and the File Name is the path as given ('<tmp><name>').
#[test]
fn import_file_of_a_jpeg_file_fills_the_tenant_media_row() {
    let r = import_file(&format!(
        "begin id := Rec.Picture.ImportFile('\\TEMP\\a.jpg', 'Cronus'); {DESCRIBE} end;"
    ));
    assert_eq!(r.unwrap(), "Yes|Cronus|image/jpeg|3x2|\\TEMP\\a.jpg");
}

// Not pinned: a .png file (Microsoft's DemoTool, Create Getting Started Data through Media Resources Mgt.InsertMediaFromFile).
// Answered as a PNG imported from a stream, under the assumption `media-importfile-png`.
#[test]
fn import_file_of_a_png_file_takes_its_assumption() {
    use al_builtins::assumptions::{Assumption, take_hits};
    take_hits();
    let r = import_file(&format!(
        "begin id := Rec.Picture.ImportFile('\\TEMP\\b.png', 'P'); {DESCRIBE} end;"
    ));
    assert_eq!(r.unwrap(), "Yes|P|image/png|4x5|\\TEMP\\b.png");
    assert!(take_hits().contains(&Assumption::MediaImportFilePng));
}

// onprem corpus:"LT RE Media Jpg Holding Png"/RE_MediaAndMediaSet_ImportFile_JpgHoldingPng RE_MediaAndMediaSet_ImportFile_JpgHoldingPng: a .jpg file holding a PNG is
// image/jpeg (the name decides) with the PNG's size, in a Media and in a MediaSet. BC stores re-encoded content (not
// pinned): a look at the Tenant Media Content is refused.
#[test]
fn import_file_of_a_jpg_holding_a_png_takes_the_mime_type_from_the_name() {
    let r = import_file(&format!(
        "begin id := Rec.Picture.ImportFile('\\TEMP\\p.jpg', 'P'); {DESCRIBE} end;"
    ));
    assert_eq!(r.unwrap(), "Yes|P|image/jpeg|4x5|\\TEMP\\p.jpg");
    let r = import_file(
        "begin Rec.Images.ImportFile('\\TEMP\\p.jpg', 'Item picture'); Rec.Code := 'A'; Rec.Insert(); Rec.Get('A'); \
         T.Get(Rec.Images.Item(1)); exit(Format(Rec.Images.Count()) + '|' + T.Description + '|' + T.\"Mime Type\" + '|' + \
         Format(T.Width) + 'x' + Format(T.Height)); end;",
    );
    assert_eq!(r.unwrap(), "1|Item picture|image/jpeg|4x5");
    let r = import_file(
        "begin id := Rec.Picture.ImportFile('\\TEMP\\p.jpg', 'P'); Rec.Code := 'A'; Rec.Insert(); T.Get(id); T.CalcFields(Content); \
         exit(Format(T.Content.Length())); end;",
    );
    assert!(matches!(&r, Err(Signal::Unsupported(_))), "{r:?}");
}

#[test]
fn import_file_of_other_content_or_a_media_set_stays_refused() {
    for body in [
        "begin Rec.Picture.ImportFile('\\TEMP\\c.png', 'x'); exit(''); end;",
        "begin Rec.Picture.ImportFile('\\TEMP\\d.gif', 'x'); exit(''); end;",
        "begin Rec.Images.ImportFile('\\TEMP\\c.png', 'x'); exit(''); end;",
    ] {
        let r = import_file(body);
        assert!(matches!(&r, Err(Signal::Unsupported(_))), "{body}: {r:?}");
    }
}

// onprem streams/media/MediaFiles.al:317-344 QX_MediaAndMediaSet_ImportFile_Jpeg: a .jpg imported into an empty MediaSet gives the set
// one member whose Tenant Media row has the description, image/jpeg and the picture's size ('mediaset count',
// 'mediaset item 1 tenant').
#[test]
fn media_set_import_file_of_a_jpeg_fills_the_set() {
    let r = import_file(
        "begin Rec.Images.ImportFile('\\TEMP\\a.jpg', 'Item picture'); Rec.Code := 'A'; Rec.Insert(); Rec.Get('A'); \
         T.Get(Rec.Images.Item(1)); exit(Format(Rec.Images.Count()) + '|' + T.Description + '|' + T.\"Mime Type\" + '|' + \
         Format(T.Width) + 'x' + Format(T.Height)); end;",
    );
    assert_eq!(r.unwrap(), "1|Item picture|image/jpeg|3x2");
}

// onprem streams/media/MediaFiles.al:394-447 RD_MediaSet_ImportFile_JpegThenUpperCasePng: both ImportFile calls return the set's
// id (MediaId, not an item's), a second file joins the set as Item(2) and a `.PNG` file holding a PNG is image/png with its
// size; Count 2 and the order stay after Modify and Get.
#[test]
fn media_set_import_file_returns_the_set_id_and_a_png_joins_as_the_second_item() {
    use al_builtins::assumptions::take_hits;
    take_hits();
    let r = import_file(
        "id2: Guid; begin id := Rec.Images.ImportFile('\\TEMP\\a.jpg', 'jpeg item'); Rec.Code := 'A'; Rec.Insert(); \
         id2 := Rec.Images.ImportFile('\\TEMP\\E.PNG', 'png item'); Rec.Modify(); Rec.Get('A'); \
         T.Get(Rec.Images.Item(2)); exit(Format(id = id2) + '|' + Format(id = Rec.Images.MediaId()) + '|' + \
         Format(id = Rec.Images.Item(1)) + '|' + Format(Rec.Images.Count()) + '|' + T.Description + '|' + T.\"Mime Type\" + '|' + \
         Format(T.Width) + 'x' + Format(T.Height)); end;",
    );
    assert_eq!(r.unwrap(), "Yes|Yes|No|2|png item|image/png|4x5");
    assert!(take_hits().is_empty());
}

// onprem streams/media/MediaFiles.al:335, :351 QX_MediaAndMediaSet_ImportFile_Jpeg 'mediaset file name' = '<name>' and :256-259 (corpus
// bump 62): the File Name of a member's Tenant Media row is the bare file name, without the folder.
#[test]
fn media_set_import_file_stores_the_bare_file_name() {
    let r = import_file(
        "R: Text; begin Rec.Images.ImportFile('\\TEMP\\a.jpg', 'x'); Rec.Images.ImportFile('\\TEMP\\E.PNG', 'y'); \
         T.Get(Rec.Images.Item(1)); R := T.\"File Name\"; T.Get(Rec.Images.Item(2)); exit(R + '|' + T.\"File Name\"); end;",
    );
    assert_eq!(r.unwrap(), "a.jpg|E.PNG");
}

#[test]
fn media_set_import_file_third_member_is_refused() {
    let r = import_file(
        "begin Rec.Images.ImportFile('\\TEMP\\a.jpg', 'x'); Rec.Images.ImportFile('\\TEMP\\E.PNG', 'y'); \
         Rec.Images.ImportFile('\\TEMP\\a.jpg', 'z'); exit(''); end;",
    );
    assert!(
        matches!(&r, Err(Signal::Unsupported(w)) if w.contains("not pinned")),
        "{r:?}"
    );
}

// onprem corpus:"LT S Media Files"/RD_Media_ImportFile_Docx RD_Media_ImportFile_Docx pins the import of a .docx file (HasValue Yes). What BC stores is
// a re-zipped package (on BC 27 and 28 neither the Tenant Media content nor the export is the file, corpus:"LT S Media Files"/RD_Media_ImportFile_Docx; BC 29 ignores both cells,
// corpus:"LT S Media Files"/RD_Media_ImportFile_Docx; corpus PR 1469, MediaDocxRezip.al:392 Docx_MediaImportFile_Stored, measured on Windows BC 27.5, 28.5 and 29.0): a look at the
// row or at the export is refused on every major.
const DOCX_ROW: &str =
    "Rec.Code := 'A'; Rec.Insert(); T.Get(id); T.CalcFields(Content); exit(Format(T.Content.Length()));";

#[test]
fn import_file_of_a_docx_file_refuses_a_look_at_its_bytes_on_every_major() {
    for bc in ["27.5", "28.5", "29.0"] {
        let ok = import_file_on(
            Some(bc),
            "begin id := Rec.Picture.ImportFile('\\TEMP\\t.docx', 'Template'); Rec.Code := 'A'; Rec.Insert(); \
             exit(Format(Rec.Picture.HasValue())); end;",
        );
        assert_eq!(ok.unwrap(), "Yes", "{bc}");
        for body in [
            format!("begin id := Rec.Picture.ImportFile('\\TEMP\\t.docx', 'Template'); {DOCX_ROW} end;"),
            "Out: OutStream; InS: InStream; B: Record \"ALT Media\" temporary; s: Text; begin Rec.Picture.ImportFile('\\TEMP\\t.docx', 'x'); \
             B.Src.CreateOutStream(Out); Rec.Picture.ExportStream(Out); B.Src.CreateInStream(InS); InS.ReadText(s); exit(s); end;"
                .into(),
            // A .docx name over content that is neither a zip package nor plain text.
            "begin Rec.Picture.ImportFile('\\TEMP\\u.docx', 'x'); exit(''); end;".into(),
        ] {
            let r = import_file_on(Some(bc), &body);
            assert!(
                matches!(&r, Err(Signal::Unsupported(w)) if !w.contains("no callee")),
                "{bc} {body}: {r:?}"
            );
        }
    }
}

// onprem corpus:"LT S Media Files"/RD_Media_ImportFile_Docx RD_Media_ImportFile_Docx: ExportStream of the imported .docx runs without an error, as
// Config. XML Exchange.ExportMedia needs it in the DemoTool company build (ConfigXMLExchange.Codeunit.al:1486). The stream is marked:
// a look at what it holds stays refused.
// Windows BC 29.0 probe (winprobe-wc6 cu 61288 SC_DemoTool_Media_ExportStream, case JD): Media.ExportStream of a JPEG that
// Media.ImportFile read, with a JFIF header of units 1 and density 300 x 300 (the DemoTool's Person and item pictures), gives the
// file's bytes. A JFIF header of units 0 is rewritten (case JS), so it stays refused, as on BC 28.
#[test]
fn export_stream_of_a_300_dpi_jfif_jpeg_gives_the_file_bytes_on_bc_29() {
    let body = |file: &str| {
        format!(
            "Out: OutStream; InS: InStream; B: Record \"ALT Media\" temporary; t: Text; begin Rec.Picture.ImportFile('\\TEMP\\{file}', 'x'); \
             B.Code := 'B'; B.Insert(); B.Src.CreateOutStream(Out); Rec.Picture.ExportStream(Out); B.Modify(); B.Get('B'); \
             B.CalcFields(Src); B.Src.CreateInStream(InS); exit(Format(InS.Length)); end;"
        )
    };
    al_builtins::assumptions::take_hits();
    assert_eq!(
        import_file_on(Some("29.0"), &body("dpi.jpg")).unwrap(),
        jpeg_300dpi().len().to_string()
    );
    assert!(
        al_builtins::assumptions::take_hits()
            .contains(&al_builtins::assumptions::Assumption::MediaExportStreamJfif300DpiKept)
    );
    for (bc, file) in [("29.0", "a.jpg"), ("28.0", "dpi.jpg")] {
        let r = import_file_on(Some(bc), &body(file));
        assert!(matches!(r, Err(Signal::Unsupported(_))), "{bc} {file}: {r:?}");
    }
}

#[test]
fn export_stream_of_a_docx_file_runs_and_a_look_at_the_bytes_is_refused() {
    let ok = import_file_on(
        Some("27.5"),
        "Out: OutStream; B: Record \"ALT Media\" temporary; begin Rec.Picture.ImportFile('\\TEMP\\t.docx', 'x'); \
         B.Code := 'B'; B.Insert(); B.Src.CreateOutStream(Out); Rec.Picture.ExportStream(Out); B.Modify(); exit('ran'); end;",
    );
    assert_eq!(ok.unwrap(), "ran");
    let r = import_file_on(
        Some("29.0"),
        "Out: OutStream; InS: InStream; B: Record \"ALT Media\" temporary; t: Text; begin Rec.Picture.ImportFile('\\TEMP\\t.docx', 'x'); \
         B.Code := 'B'; B.Insert(); B.Src.CreateOutStream(Out); Rec.Picture.ExportStream(Out); B.Modify(); B.Get('B'); \
         B.CalcFields(Src); B.Src.CreateInStream(InS); InS.ReadText(t); exit(t); end;",
    );
    assert!(
        matches!(&r, Err(Signal::Unsupported(m)) if m.contains(".docx")),
        "{r:?}"
    );
}

// ---- MediaSet.ExportFile in the company build ----------------------------------------------------------------------

/// The company build's file system as far as ExportFile asks it (al-testrun company_data.rs): `\TEMP\` is served, the
/// folder `\TEMP\M` exists.
struct BuildFolder(al_host::MemFileSystem);

impl al_host::FileSystem for BuildFolder {
    fn read(&self, p: &str) -> Option<Vec<u8>> {
        self.0.read(p)
    }
    fn write(&mut self, p: &str, b: &[u8]) -> Result<(), String> {
        self.0.write(p, b)
    }
    fn exists(&self, p: &str) -> bool {
        self.0.exists(p)
    }
    fn remove(&mut self, p: &str) -> bool {
        self.0.remove(p)
    }
    fn serves_path(&self, p: &str) -> bool {
        p.starts_with("\\TEMP\\")
    }
    fn dir_exists(&self, p: &str) -> bool {
        p == "\\TEMP\\M"
    }
}

fn export_file_on(bc: &str, serve: bool, body: &str) -> Result<String, Signal> {
    export_file_in(bc, serve, false, body)
}

fn export_file_in(bc: &str, serve: bool, company_build: bool, body: &str) -> Result<String, Signal> {
    use al_host::FileSystem;
    let src = format!(
        "{TABLE}codeunit 50101 C {{ procedure F(): Text var Rec: Record \"ALT Media\"; P: Text; n: Integer; {body} {LEN} }}"
    );
    let l = al_testkit::compile(&src);
    let oi = l.program.objects.iter().position(|o| o.name == "C").unwrap();
    let ri = l.program.objects[oi]
        .routines
        .iter()
        .position(|r| r.name == "F")
        .unwrap();
    let mut files = al_host::MemFileSystem::default();
    files.write("\\TEMP\\a.jpg", &jpeg()).unwrap();
    let mut longer = jpeg();
    longer.extend_from_slice(&[0, 0, 0]);
    files.write("\\TEMP\\a2.jpg", &longer).unwrap();
    files.write("\\TEMP\\E.PNG", &png()).unwrap();
    let target = Some(al_version::Target::for_bc(al_version::BcVersion::parse(bc).unwrap()));
    let engine = al_vm::Engine::with_target(l.program.clone(), al_testkit::blocked(&l), target);
    let host = al_host::Host::default();
    let host = if serve {
        host.with_files(BuildFolder(files))
    } else {
        host.with_files(files)
    };
    let mut s = Session::with_host(engine, host);
    s.set_company_build(company_build);
    let inst = s.instance(oi);
    match s.call(oi, ri, inst, vec![])?.0 {
        Value::Text(t) => Ok(t.to_string()),
        other => panic!("{other:?}"),
    }
}

const LEN: &str = "local procedure Len(Name: Text): Integer var G: File; begin if not Exists(Name) then exit(-1); \
                   G.Open(Name); exit(G.Len()); end;";

// onprem streams/media/MediaFiles.al:776 RJ_MediaSet_ExportFile_ConfigPackageShape (Config. XML Exchange.ExportMediaSet): ExportFile
// returns the number of items and writes <prefix>-1 with no extension. Whether a JPEG's bytes are kept is not pinned since corpus
// bump 62 (Windows BC 29.0 re-encodes it, the Linux image keeps it; corpus issue 723): the file is written with a mark and a look
// at its bytes is refused, on BC 29 too.
#[test]
fn media_set_export_file_of_one_jpeg_writes_prefix_dash_1() {
    let set = "begin Rec.Images.ImportFile('\\TEMP\\a.jpg', 'jpeg item'); Rec.Code := 'A'; Rec.Insert(); Rec.Get('A'); \
               P := '\\TEMP\\M\\' + Format(Rec.Images); n := Rec.Images.ExportFile(P); ";
    let r = export_file_on(
        "29.0",
        true,
        &format!(
            "{set}exit(Format(n) + '|' + Format(Len(P)) + '|' + Format(Len(P + '-1.jpg')) + '|' + Format(Len(P + '-2'))); end;"
        ),
    );
    assert_eq!(r.unwrap(), "1|-1|-1|-1");
    let r = export_file_on("29.0", true, &format!("{set}exit(Format(Len(P + '-1'))); end;"));
    assert!(matches!(r, Err(Signal::Unsupported(_))), "{r:?}");
}

// corpus:"LT S Media Files"/RjTryList: file -n holds the n-th Tenant Media Set row in primary key order (ID, Media ID); how BC orders the Media
// ID Guids is not pinned, so a set of two items is refused.
#[test]
fn media_set_export_file_of_two_items_is_refused() {
    let r = export_file_on(
        "29.0",
        true,
        "begin Rec.Images.ImportFile('\\TEMP\\a.jpg', 'one'); Rec.Code := 'A'; Rec.Insert(); \
         Rec.Images.ImportFile('\\TEMP\\a2.jpg', 'two'); Rec.Modify(); Rec.Get('A'); \
         exit(Format(Rec.Images.ExportFile('\\TEMP\\M\\x'))); end;",
    );
    assert!(matches!(r, Err(Signal::Unsupported(_))), "{r:?}");
}

// corpus:"LT S Media Files"/RjTryList: a PNG item is re-encoded (corpus:"W7 Media Probes"/ExportStream_OfAnImportedPicture, every major), a JPEG on BC 27 and 28 (corpus bump 61):
// the count and the name are pinned, the bytes are not, so the file is written with a mark and any look at it is refused.
#[test]
fn media_set_export_file_of_a_re_encoded_item_counts_it_and_refuses_a_look_at_the_file() {
    let png = "begin Rec.Images.ImportFile('\\TEMP\\E.PNG', 'png'); Rec.Code := 'A'; Rec.Insert(); Rec.Get('A'); \
               P := '\\TEMP\\M\\' + Format(Rec.Images); n := Rec.Images.ExportFile(P); ";
    let jpeg = "begin Rec.Images.ImportFile('\\TEMP\\a.jpg', 'jpeg'); Rec.Code := 'A'; Rec.Insert(); Rec.Get('A'); \
               P := '\\TEMP\\M\\' + Format(Rec.Images); n := Rec.Images.ExportFile(P); ";
    for (bc, set) in [("29.0", png), ("28.0", jpeg)] {
        assert_eq!(
            export_file_on(bc, true, &format!("{set}exit(Format(n)); end;")).unwrap(),
            "1",
            "{bc}"
        );
        let r = export_file_on(bc, true, &format!("{set}exit(Format(Len(P + '-1'))); end;"));
        assert!(matches!(r, Err(Signal::Unsupported(_))), "{bc}: {r:?}");
    }
}

// Owner decision 2026-10-23 "Carry bytes unread": in the company build, the file of a re-encoded item moves unread through
// File.Exists, File.Open and CreateInStream, CopyStream, a Blob field and a file written from it (Config. XML Exchange.
// ImportMediaSetFromFile via File Management.BLOBImportFromServerFile, FileManagement.Codeunit.al:444; the package export).
// Any read of its bytes, length or text is still refused with the mark.
#[test]
fn a_re_encoded_export_file_moves_unread_through_file_stream_and_blob_in_the_company_build() {
    let png = "G: File; H: File; Ins: InStream; Outs: OutStream; Q: Text; \
               begin Rec.Images.ImportFile('\\TEMP\\E.PNG', 'png'); Rec.Code := 'A'; Rec.Insert(); Rec.Get('A'); \
               P := '\\TEMP\\M\\' + Format(Rec.Images); n := Rec.Images.ExportFile(P); Q := P + '-1'; \
               if not Exists(Q) then exit('missing'); \
               G.Open(Q); G.CreateInStream(Ins); Rec.Src.CreateOutStream(Outs); CopyStream(Outs, Ins); G.Close(); \
               Rec.Modify(); Clear(Rec); Rec.Get('A'); Rec.CalcFields(Src); Rec.Src.CreateInStream(Ins); \
               H.Create(P + '-copy'); H.CreateOutStream(Outs); CopyStream(Outs, Ins); H.Close(); ";
    let ok = |body: &str| export_file_in("29.0", true, true, &format!("{png}{body} end;"));
    assert_eq!(ok("exit(Format(Exists(P + '-copy')));").unwrap(), "Yes");
    // Never empty (assumption company-build-carried-content-not-empty): HasValue Yes, Format `*`.
    assert_eq!(
        ok("exit(Format(Rec.Src.HasValue()) + Format(Rec.Src));").unwrap(),
        "Yes*"
    );
    for look in [
        "exit(Format(Len(Q)));",
        "exit(Format(Len(P + '-copy')));",
        "Rec.Src.CreateInStream(Ins); Ins.ReadText(Q); exit(Q);",
        "exit(Format(Ins.Length));",
        "exit(Format(Ins.EOS));",
        "G.Open(P + '-copy'); G.CreateInStream(Ins); Ins.ReadText(Q); exit(Q);",
    ] {
        let r = ok(look);
        let why = match &r {
            Err(Signal::Unsupported(why)) => why.clone(),
            other => panic!("{look}: {other:?}"),
        };
        assert!(why.contains("MediaSet.ExportFile"), "{look}: {why}");
    }
    // Outside the company build nothing changes: File.Exists of the file is refused.
    let r = export_file_in("29.0", true, false, &format!("{png}exit('ran'); end;"));
    assert!(matches!(r, Err(Signal::Unsupported(_))), "{r:?}");
}

// Not pinned, so refused: what a file system outside the company build's gets, a folder that does not exist, an empty
// prefix, an empty set and an item a stream import read.
#[test]
fn media_set_export_file_that_is_not_pinned_is_refused() {
    let jpeg_set = "begin Rec.Images.ImportFile('\\TEMP\\a.jpg', 'one'); Rec.Code := 'A'; Rec.Insert(); Rec.Get('A'); ";
    let cases = [
        ("29.0", false, format!("{jpeg_set}exit(Format(Rec.Images.ExportFile('\\TEMP\\M\\x'))); end;")),
        ("29.0", true, format!("{jpeg_set}exit(Format(Rec.Images.ExportFile('\\TEMP\\N\\x'))); end;")),
        ("29.0", true, format!("{jpeg_set}exit(Format(Rec.Images.ExportFile(''))); end;")),
        (
            "29.0",
            true,
            "ins: InStream; outs: OutStream; begin Rec.Src.CreateOutStream(outs); outs.Write('x'); Rec.Src.CreateInStream(ins); \
             Rec.Images.ImportStream(ins, 'stream'); exit(Format(Rec.Images.ExportFile('\\TEMP\\M\\x'))); end;"
                .to_string(),
        ),
        ("29.0", true, "begin exit(Format(Rec.Images.ExportFile('\\TEMP\\M\\x'))); end;".to_string()),
    ];
    for (bc, serve, body) in cases {
        let r = export_file_on(bc, serve, &body);
        assert!(matches!(r, Err(Signal::Unsupported(_))), "{bc} {serve} {body}: {r:?}");
    }
}

// corpus:"Test Media Png Import"/MediaSet_Remove_KeepsTheTenantMediaRow MediaSet_Remove_KeepsTheTenantMediaRow: the Delete of a row removes the Tenant Media rows of
// the items still in its MediaSet ('kept_item_after_delete' No) and keeps an item removed from the set earlier
// ('removed_item_after_delete' Yes).
#[test]
fn delete_of_a_row_removes_the_tenant_media_rows_of_the_items_still_in_its_media_set() {
    let r = import_file(
        "i1: Guid; i2: Guid; begin Rec.Code := 'A'; Rec.Insert(); Rec.Images.ImportFile('\\TEMP\\a.jpg', 'one'); \
         Rec.Images.ImportFile('\\TEMP\\E.PNG', 'two'); Rec.Modify(); Rec.Get('A'); i1 := Rec.Images.Item(1); \
         i2 := Rec.Images.Item(2); Rec.Images.Remove(i1); Rec.Modify(); Rec.Get('A'); Rec.Delete(); \
         exit(Format(T.Get(i1)) + '|' + Format(T.Get(i2))); end;",
    );
    assert_eq!(r.unwrap(), "Yes|No");
}

// corpus:"LT StT Media" TR_MediaImportStream_TextContent_ExportStream (writer TR, corpus branch al-runtime-rs-staging-tr, real BC 29):
// UTF-8 text imported with the two argument ImportStream exports as the same bytes, and ReadText gives the text back.
#[test]
fn text_imported_into_a_media_exports_the_same_bytes() {
    let body = format!(
        "Rec.Code := 'TXT'; Rec.Insert(); {} Rec.Picture.ImportStream(ins, 'receipt'); Rec.Modify(); Rec2.Get('TXT'); \
         Tmp.Code := 'O'; Tmp.Src.CreateOutStream(outs); a := Format(Rec2.Picture.ExportStream(outs)); Tmp.Insert(); \
         Tmp.CalcFields(Src); Tmp.Src.CreateInStream(ins); ins.ReadText(Rec.Description); exit(a + '|' + Rec.Description);",
        feed("Rec", "Fiscal line 1: 12,50")
    );
    assert_eq!(text("", &body).unwrap(), "Yes|Fiscal line 1: 12,50");
}
