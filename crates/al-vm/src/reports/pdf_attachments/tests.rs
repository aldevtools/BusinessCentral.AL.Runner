//! What the corpus cannot reach: the parts a read of the PDF's own bytes would show (that read is refused), and which bytes are
//! taken for a placeholder with known attachments.

use super::*;

fn text(t: &str) -> Kind {
    Kind::Text(t.to_string())
}

fn attachment(name: &str, path: &str, relationship: Option<Kind>) -> Kind {
    let mut members = vec![
        ("name".to_string(), text(name)),
        ("description".to_string(), text("d")),
        ("mimetype".to_string(), text("text/xml")),
        ("filename".to_string(), text(path)),
    ];
    members.extend(relationship.map(|r| ("relationship".to_string(), r)));
    Kind::Object(members)
}

/// The plan of a payload; the only file on the disk is `C:\t\a`, with the content `x`.
fn planned(members: Vec<(&str, Kind)>) -> Reading {
    let members: Vec<(String, Kind)> = members.into_iter().map(|(n, k)| (n.to_string(), k)).collect();
    plan(&members, &mut |path| {
        Ok(match path {
            r"C:\t\a" => OnDisk::Content(b"x".to_vec()),
            p if p.starts_with(r"C:\t\") => OnDisk::NoFile,
            _ => OnDisk::NoFolder,
        })
    })
    .unwrap_or_else(|_| panic!("the disk of the test raises nothing"))
}

fn files(members: Vec<(&str, Kind)>) -> Attachments {
    match planned(members) {
        Reading::Known(list) => list,
        other => panic!("not known: {other:?}"),
    }
}

fn one(relationship: Option<Kind>) -> Attachments {
    let list = Kind::Array(vec![attachment("a.xml", r"C:\t\a", relationship)]);
    files(vec![("attachments", list)])
}

fn holds(pdf: &[u8], part: &str) -> bool {
    pdf.windows(part.len()).any(|w| w == part.as_bytes())
}

/// The server swaps the first two relationships
/// (corpus-pr3107:"PAT Pdf Attachment Tests"/Report_SaveAsPdf_FiveRelationships_AreWrittenToTheFileSpecifications).
#[test]
fn a_data_relationship_is_written_as_source() {
    for data in [Some(Kind::Integer(0)), Some(text("Data")), Some(text("0")), None] {
        let pdf = one(data).append_to(placeholder_pdf());
        assert!(holds(&pdf, "/AFRelationship /Source"));
    }
    let pdf = one(Some(Kind::Integer(1))).append_to(placeholder_pdf());
    assert!(holds(&pdf, "/AFRelationship /Data"));
    let pdf = one(Some(Kind::Integer(9))).append_to(placeholder_pdf());
    assert!(holds(&pdf, "/AFRelationship /Unspecified"));
}

/// No test measured an empty description text; a missing description and an empty mimetype are measured.
#[test]
fn an_empty_description_text_is_not_read() {
    let with = |name: &str, value: &str| {
        let Kind::Object(mut members) = attachment("a.xml", r"C:\t\a", None) else {
            unreachable!()
        };
        members.retain(|(n, _)| n != name);
        members.push((name.to_string(), text(value)));
        planned(vec![("attachments", Kind::Array(vec![Kind::Object(members)]))])
    };
    assert_eq!(with("description", ""), Reading::Unmeasured);
    assert!(matches!(with("mimetype", ""), Reading::Known(_)));
}

#[test]
fn a_payload_without_files_is_known_to_embed_none() {
    assert_eq!(files(vec![]), Attachments::default());
    assert_eq!(
        files(vec![("attachments", Kind::Array(vec![]))]),
        Attachments::default()
    );
}

#[test]
fn unmeasured_payloads_are_not_read() {
    let list = |path: &str| Kind::Array(vec![attachment("a.xml", path, None)]);
    for members in [
        vec![("saveformat", Kind::Integer(2))],
        vec![("saveformat", text("einvoice")), ("attachments", list(r"C:\t\a"))],
        vec![("protection", Kind::Object(vec![])), ("attachments", list(r"C:\t\a"))],
        vec![("version", text("1")), ("attachments", list(r"C:\t\a"))],
        vec![("attachments", list(r"C:\t\missing"))],
        vec![("attachments", Kind::Null)],
    ] {
        assert_eq!(planned(members), Reading::Unmeasured);
    }
}

#[test]
fn two_different_errors_are_unmeasured_and_one_is_raised() {
    let missing = || attachment("a.xml", r"C:\no\a", None);
    let no_path = || attachment("b.xml", "", None);
    assert_eq!(
        planned(vec![("attachments", Kind::Array(vec![missing()]))]),
        Reading::Refused(r"Could not find a part of the path 'C:\no\a'.".into())
    );
    assert_eq!(
        planned(vec![("attachments", Kind::Array(vec![missing(), no_path()]))]),
        Reading::Unmeasured
    );
}

/// Every offset of the update's table names its object, so a PDF reader finds the files.
#[test]
fn the_update_is_well_formed_and_recognized() {
    let plain = placeholder_pdf();
    let pdf = one(None).append_to(plain.clone());
    assert!(pdf.starts_with(&plain));
    assert!(is_ours(&pdf));
    let xref: usize = xref_of(&pdf).parse().expect("an offset");
    let table = String::from_utf8(pdf[xref..].to_vec()).expect("text");
    let lines: Vec<&str> = table.lines().skip(1).take_while(|l| *l != "trailer").collect();
    assert!(lines.len() >= 8);
    for pair in lines.chunks(2) {
        let number = pair[0].split(' ').next().expect("an object number");
        let at: usize = pair[1].split(' ').next().expect("an offset").parse().expect("digits");
        assert!(pdf[at..].starts_with(format!("{number} 0 obj\n").as_bytes()));
    }
    assert!(is_ours(&Attachments::default().append_to(plain)));
}

/// What `PDF Document`.ToJson writes beside the attachments, and nothing else, is read as no protection and no other files.
#[test]
fn the_members_every_document_writes_are_read() {
    let passwords = |user: &str| Kind::Object(vec![("user".into(), text(user)), ("admin".into(), text(""))]);
    let with = |protection: Kind, more: Kind| {
        planned(vec![
            ("version", text("1.0")),
            ("attachments", Kind::Array(vec![attachment("a.xml", r"C:\t\a", None)])),
            ("additionalDocuments", more),
            ("protection", protection),
        ])
    };
    assert_eq!(with(passwords(""), Kind::Array(vec![])), Reading::Known(one(None)));
    assert_eq!(with(passwords("u"), Kind::Array(vec![])), Reading::Unmeasured);
    assert_eq!(with(passwords(""), Kind::Array(vec![text("a")])), Reading::Unmeasured);
}

/// What a buffer that holds `old` holds after a save of `list` into it: a write leaves the bytes behind its end.
fn saved_over(old: &[u8], list: Option<&Attachments>) -> Vec<u8> {
    let mut buffer = old.to_vec();
    let new = saved_bytes(list, placeholder_pdf(), old);
    buffer.splice(..new.len().min(old.len()), new);
    buffer
}

/// A save over an earlier PDF shows its own files, and the buffer keeps the longer length
/// (corpus-pr3107:"PAT Pdf Attachment Tests"/Report_SaveAsPdf_OverALongerBlob_KeepsTheEarlierBytesAfterTheNewFile).
#[test]
fn a_save_over_an_earlier_pdf_has_its_own_attachments() {
    let none = Attachments::default();
    let ours = |list: &Attachments| saved_over(b"", Some(list));
    for old in [
        ours(&none),
        ours(&one(None)),
        saved_over(&ours(&one(None)), Some(&none)),
    ] {
        for list in [&none, &one(None)] {
            let new = saved_over(&old, Some(list));
            assert!(is_ours(&new));
            assert_eq!(new.len(), old.len().max(ours(list).len()));
            assert_eq!(holds(&new, "/EmbeddedFiles"), !list.files.is_empty());
        }
    }
}

/// Every difference of the lengths is filled, down to one byte.
#[test]
fn the_filler_has_every_length() {
    let short = Attachments::default().append_to(placeholder_pdf());
    for more in 0..1200 {
        let padded = Attachments::default().filled(placeholder_pdf(), short.len() + more);
        assert_eq!(padded.len(), short.len() + more);
        assert!(is_ours(&padded));
    }
}

/// Not measured: a save whose own files are not known, and one over content that is no PDF with known attachments.
#[test]
fn other_saves_over_old_content_have_no_known_attachments() {
    let ours = one(None).append_to(placeholder_pdf());
    assert!(!is_ours(&saved_over(&ours, None)));
    for old in [placeholder_pdf(), b"text".to_vec(), [ours.as_slice(), b"x"].concat()] {
        assert!(!is_ours(&saved_over(&old, Some(&one(None)))));
    }
    assert!(!is_ours(&[ours.as_slice(), ours.as_slice()].concat()));
}

#[test]
fn a_foreign_or_damaged_pdf_is_not_ours() {
    let plain = placeholder_pdf();
    let ours = one(None).append_to(plain.clone());
    assert!(!is_ours(b""));
    assert!(!is_ours(&plain));
    assert!(!is_ours(b"%PDF-1.7\n1 0 obj\n<< >>\nendobj\nstartxref\n9\n%%EOF\n"));
    for cut in [1, 7, 40, ours.len() - plain.len() - 1] {
        assert!(!is_ours(&ours[..ours.len() - cut]), "{cut} bytes cut off");
    }
    let with = |tail: &[u8]| [ours.as_slice(), tail].concat();
    assert!(!is_ours(&with(b"x")));
    assert!(!is_ours(&with(b"startxref\n0\n%%EOF\n")));
    let foreign = [plain.as_slice(), b"5 0 obj\n<< >>\nendobj\nstartxref\n12\n%%EOF\n"].concat();
    assert!(!is_ours(&foreign));
    let past_the_end = [plain.as_slice(), b"startxref\n99999999\n%%EOF\n"].concat();
    assert!(!is_ours(&past_the_end));
    let mut other_header = ours;
    other_header[7] = b'7';
    assert!(!is_ours(&other_header));
}
