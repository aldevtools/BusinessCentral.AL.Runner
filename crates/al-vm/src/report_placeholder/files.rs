//! The bytes of a placeholder output, one small valid file per format. Only the kind is meant to match BC: the file
//! signature a test can tell (corpus:"LT AM Report Output Tests"/Head `Head`: `%PDF-`, `PK`, `<`) and that it is
//! not empty. The content is never BC's, and a read of it is refused (`al_builtins::placeholder_output`).

use std::sync::LazyLock;

/// A rendered format a placeholder stands in for.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub enum Format {
    Pdf,
    Word,
    Excel,
    Html,
}

impl Format {
    /// The `ReportFormat` member name.
    pub fn from_name(name: &str) -> Option<Format> {
        match name {
            "Pdf" => Some(Format::Pdf),
            "Word" => Some(Format::Word),
            "Excel" => Some(Format::Excel),
            "Html" => Some(Format::Html),
            _ => None,
        }
    }

    pub fn name(self) -> &'static str {
        match self {
            Format::Pdf => "Pdf",
            Format::Word => "Word",
            Format::Excel => "Excel",
            Format::Html => "Html",
        }
    }

    /// The `documenttype` of the ObjectPayload the platform hands a document event for this format
    /// (corpus:"LT RptMrg Payload"/SaveAs_Pdf_CustomLayout_PayloadText Pdf, corpus-pr3091:"Test Report Document Ready").
    pub fn content_type(self) -> &'static str {
        match self {
            Format::Pdf => "application/pdf",
            Format::Word => "application/vnd.openxmlformats-officedocument.wordprocessingml.document",
            Format::Excel => "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
            Format::Html => "text/html",
        }
    }

    /// The bytes of the placeholder file.
    pub fn bytes(self) -> Vec<u8> {
        match self {
            Format::Pdf => placeholder_pdf(),
            Format::Word => placeholder_docx(),
            Format::Excel => placeholder_xlsx(),
            Format::Html => placeholder_html(),
        }
    }
}

/// The format of the placeholder whose header `bytes` start with: a file the runtime wrote, whole, cut short after the
/// header, or with bytes after it (al-runner issues 8702, 8703). The header is the shortest start of the image that the
/// other files this runtime meets do not share: the html page through its empty `<title></title>` (the start before it is
/// every HTML5 page's), the PDF through its first object (the catalog, written as this runtime writes it), the zip through
/// the first entry's name (its DOS date field is 0, which is no valid date). Any other file that starts with a header is
/// read as that placeholder and its content refused, unless AL code of the reading session wrote it with those bytes
/// (al-vm `Session::outside_output_mark`). A file shorter than the header is not told apart from other content.
pub fn outside_format(bytes: &[u8]) -> Option<Format> {
    // Built once: the zip images take a CRC each.
    static HEADERS: LazyLock<Vec<(Format, Vec<u8>)>> = LazyLock::new(|| {
        [Format::Pdf, Format::Word, Format::Excel, Format::Html]
            .into_iter()
            .map(|f| {
                let mut image = f.bytes();
                image.truncate(header_len(f, &image));
                (f, image)
            })
            .collect()
    });
    HEADERS
        .iter()
        .find(|(_, header)| bytes.starts_with(header))
        .map(|&(f, _)| f)
}

/// The length of the header of `image`, the placeholder of `f` ([`outside_format`]).
fn header_len(f: Format, image: &[u8]) -> usize {
    let end_of = |part: &[u8]| {
        image
            .windows(part.len())
            .position(|w| w == part)
            .map(|i| i + part.len())
    };
    let len = match f {
        Format::Html => end_of(b"<title></title>"),
        Format::Pdf => end_of(b"endobj\n"),
        // The local file header (30 bytes) and the name, whose length is at offset 26.
        Format::Word | Format::Excel => Some(30 + usize::from(u16::from_le_bytes([image[26], image[27]]))),
    };
    len.expect("the placeholder images hold their header")
}

/// A small valid PDF: the `%PDF-1.4` header, a catalog, a page tree and one blank Letter page, with a correct
/// cross-reference table.
pub fn placeholder_pdf() -> Vec<u8> {
    let objects = [
        "<< /Type /Catalog /Pages 2 0 R >>",
        "<< /Type /Pages /Kids [3 0 R] /Count 1 >>",
        "<< /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792] /Resources << >> >>",
    ];
    let mut out = String::from("%PDF-1.4\n");
    let mut offsets = Vec::with_capacity(objects.len());
    for (i, body) in objects.iter().enumerate() {
        offsets.push(out.len());
        out.push_str(&format!("{} 0 obj\n{body}\nendobj\n", i + 1));
    }
    let xref = out.len();
    out.push_str(&format!("xref\n0 {}\n0000000000 65535 f \n", objects.len() + 1));
    for at in offsets {
        out.push_str(&format!("{at:010} 00000 n \n"));
    }
    out.push_str(&format!(
        "trailer\n<< /Size {} /Root 1 0 R >>\nstartxref\n{xref}\n%%EOF\n",
        objects.len() + 1
    ));
    out.into_bytes()
}

const XML_HEAD: &str = r#"<?xml version="1.0" encoding="UTF-8" standalone="yes"?>"#;

/// A minimal valid .docx: a zip with `[Content_Types].xml`, the package relationships and `word/document.xml` holding one
/// empty paragraph (corpus:"LT AM Report Output Tests"/WordLayout_SaveAsWord `main_part` Yes/No: the main part is `word/document.xml`).
pub fn placeholder_docx() -> Vec<u8> {
    let types = format!(
        "{XML_HEAD}<Types xmlns=\"http://schemas.openxmlformats.org/package/2006/content-types\">\
         <Default Extension=\"rels\" ContentType=\"application/vnd.openxmlformats-package.relationships+xml\"/>\
         <Default Extension=\"xml\" ContentType=\"application/xml\"/>\
         <Override PartName=\"/word/document.xml\" \
         ContentType=\"application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml\"/></Types>"
    );
    let rels = package_rels(
        "http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument",
        "word/document.xml",
    );
    let document = format!(
        "{XML_HEAD}<w:document xmlns:w=\"http://schemas.openxmlformats.org/wordprocessingml/2006/main\">\
         <w:body><w:p/></w:body></w:document>"
    );
    stored_zip(&[
        ("[Content_Types].xml", types.as_bytes()),
        ("_rels/.rels", rels.as_bytes()),
        ("word/document.xml", document.as_bytes()),
    ])
}

/// A minimal valid .xlsx: a zip with `[Content_Types].xml`, the package relationships, `xl/workbook.xml`, its relationships
/// and one empty sheet (corpus:"LT AM Report Output Tests"/ExcelLayout_SaveAsExcel `main_part` No/Yes: the main part is `xl/workbook.xml`).
pub fn placeholder_xlsx() -> Vec<u8> {
    let types = format!(
        "{XML_HEAD}<Types xmlns=\"http://schemas.openxmlformats.org/package/2006/content-types\">\
         <Default Extension=\"rels\" ContentType=\"application/vnd.openxmlformats-package.relationships+xml\"/>\
         <Default Extension=\"xml\" ContentType=\"application/xml\"/>\
         <Override PartName=\"/xl/workbook.xml\" \
         ContentType=\"application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml\"/>\
         <Override PartName=\"/xl/worksheets/sheet1.xml\" \
         ContentType=\"application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml\"/></Types>"
    );
    let rels = package_rels(
        "http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument",
        "xl/workbook.xml",
    );
    let workbook = format!(
        "{XML_HEAD}<workbook xmlns=\"http://schemas.openxmlformats.org/spreadsheetml/2006/main\" \
         xmlns:r=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships\">\
         <sheets><sheet name=\"Sheet1\" sheetId=\"1\" r:id=\"rId1\"/></sheets></workbook>"
    );
    let workbook_rels = format!(
        "{XML_HEAD}<Relationships xmlns=\"http://schemas.openxmlformats.org/package/2006/relationships\">\
         <Relationship Id=\"rId1\" \
         Type=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet\" \
         Target=\"worksheets/sheet1.xml\"/></Relationships>"
    );
    let sheet = format!(
        "{XML_HEAD}<worksheet xmlns=\"http://schemas.openxmlformats.org/spreadsheetml/2006/main\"><sheetData/></worksheet>"
    );
    stored_zip(&[
        ("[Content_Types].xml", types.as_bytes()),
        ("_rels/.rels", rels.as_bytes()),
        ("xl/workbook.xml", workbook.as_bytes()),
        ("xl/_rels/workbook.xml.rels", workbook_rels.as_bytes()),
        ("xl/worksheets/sheet1.xml", sheet.as_bytes()),
    ])
}

/// A minimal valid html page (corpus:"LT AM Report Output Tests"/WordLayout_SaveAsHtml `kind` markup: it starts with `<`).
pub fn placeholder_html() -> Vec<u8> {
    al_builtins::placeholder_output::HTML.to_vec()
}

fn package_rels(kind: &str, target: &str) -> String {
    format!(
        "{XML_HEAD}<Relationships xmlns=\"http://schemas.openxmlformats.org/package/2006/relationships\">\
         <Relationship Id=\"rId1\" Type=\"{kind}\" Target=\"{target}\"/></Relationships>"
    )
}

/// A zip archive of `entries`, each stored without compression.
fn stored_zip(entries: &[(&str, &[u8])]) -> Vec<u8> {
    let mut out = Vec::new();
    let mut central = Vec::new();
    for (name, data) in entries {
        let mut crc = flate2::Crc::new();
        crc.update(data);
        let (crc, size, at) = (crc.sum(), data.len() as u32, out.len() as u32);
        // Local file header: version 2.0, no flags, method 0 (stored), no time stamp.
        out.extend_from_slice(&0x0403_4b50u32.to_le_bytes());
        out.extend_from_slice(&[20, 0, 0, 0, 0, 0, 0, 0, 0, 0]);
        for v in [crc, size, size] {
            out.extend_from_slice(&v.to_le_bytes());
        }
        out.extend_from_slice(&(name.len() as u16).to_le_bytes());
        out.extend_from_slice(&0u16.to_le_bytes());
        out.extend_from_slice(name.as_bytes());
        out.extend_from_slice(data);
        // Central directory header.
        central.extend_from_slice(&0x0201_4b50u32.to_le_bytes());
        central.extend_from_slice(&[20, 0, 20, 0, 0, 0, 0, 0, 0, 0, 0, 0]);
        for v in [crc, size, size] {
            central.extend_from_slice(&v.to_le_bytes());
        }
        central.extend_from_slice(&(name.len() as u16).to_le_bytes());
        // Extra field, comment, disk number, internal and external attributes.
        central.extend_from_slice(&[0; 12]);
        central.extend_from_slice(&at.to_le_bytes());
        central.extend_from_slice(name.as_bytes());
    }
    let (dir_at, dir_len, count) = (out.len() as u32, central.len() as u32, entries.len() as u16);
    out.extend_from_slice(&central);
    out.extend_from_slice(&0x0605_4b50u32.to_le_bytes());
    out.extend_from_slice(&[0, 0, 0, 0]);
    out.extend_from_slice(&count.to_le_bytes());
    out.extend_from_slice(&count.to_le_bytes());
    out.extend_from_slice(&dir_len.to_le_bytes());
    out.extend_from_slice(&dir_at.to_le_bytes());
    out.extend_from_slice(&0u16.to_le_bytes());
    out
}

#[cfg(test)]
mod tests {
    use super::*;

    /// The entries of a stored zip, read back with `report_layout_export`'s reader.
    fn entries(bytes: &[u8]) -> Vec<String> {
        crate::report_layout_export::zip_entries(bytes)
            .expect("a zip")
            .into_iter()
            .map(|(name, _)| name)
            .collect()
    }

    #[test]
    fn the_docx_is_a_zip_whose_main_part_is_the_word_document() {
        let bytes = placeholder_docx();
        assert!(bytes.starts_with(b"PK"));
        assert_eq!(
            entries(&bytes),
            ["[Content_Types].xml", "_rels/.rels", "word/document.xml"]
        );
    }

    #[test]
    fn the_xlsx_is_a_zip_whose_main_part_is_the_workbook() {
        let bytes = placeholder_xlsx();
        assert!(bytes.starts_with(b"PK"));
        assert!(entries(&bytes).contains(&"xl/workbook.xml".to_string()));
        assert!(entries(&bytes).contains(&"xl/worksheets/sheet1.xml".to_string()));
    }

    #[test]
    fn a_file_that_starts_with_a_placeholder_header_is_that_format() {
        for f in [Format::Pdf, Format::Word, Format::Excel, Format::Html] {
            let image = f.bytes();
            assert_eq!(outside_format(&image), Some(f), "{f:?} whole");
            let mut longer = image.clone();
            longer.extend_from_slice(b"more");
            assert_eq!(outside_format(&longer), Some(f), "{f:?} with bytes after it");
            let n = header_len(f, &image);
            assert_eq!(outside_format(&image[..n]), Some(f), "{f:?} header only");
            assert_eq!(outside_format(&image[..n - 1]), None, "{f:?} shorter than the header");
        }
    }

    #[test]
    fn the_headers_reach_past_what_other_files_share() {
        // The html header ends after the empty title, the PDF header after its first object, the zip header after the
        // first entry's name (its date field is 0, which no zip writer writes).
        let html = placeholder_html();
        assert!(html[..header_len(Format::Html, &html)].ends_with(b"<title></title>"));
        let pdf = placeholder_pdf();
        assert!(pdf[..header_len(Format::Pdf, &pdf)].ends_with(b"endobj\n"));
        assert_eq!(
            outside_format(b"<!DOCTYPE html>\n<html><head><meta charset=\"utf-8\"><title>T</title>"),
            None
        );
        assert_eq!(outside_format(b"%PDF-1.4\n"), None);
        assert_eq!(outside_format(b"PK\x03\x04\x14\0\0\0\0\0\0\0\0\0"), None);
    }

    #[test]
    fn the_html_is_markup() {
        assert!(placeholder_html().starts_with(b"<"));
    }
}
