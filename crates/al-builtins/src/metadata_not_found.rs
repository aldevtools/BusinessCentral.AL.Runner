//! The text of BC's MetadataNotFound error for a table number no table has: each part after a real backslash and six
//! spaces, the last one after four spaces. The one owner of the text; entry point `metadata_not_found_text`.

/// The first table number of the system range, from which BC answers the system text.
const SYSTEM_TABLES_FROM: i64 = 2_000_000_000;

/// The MetadataNotFound text of table `n`. Below 2000000000 the application text (format-evaluate/
/// RecordRefGetNoTableLastError.al:119-215 for 1, 98765, 99999 and 1999999999, corpus PR 1877; the Evaluate of a
/// TableFilter of an unknown table name, number -1, corpus:"LT Y88 XmlPort Probes"/Y88_EvaluateTableFilter_UnqualifiedErrorText),
/// from 2000000000 the system text (RecordRefGetNoTableLastError.al:231, :287 for 2000000000 and 2147483647).
pub fn metadata_not_found_text(n: i64) -> String {
    if n >= SYSTEM_TABLES_FROM {
        return format!(
            "\\      The system metadata object Table {n} was not found.\\      Your database is older than what the system application compiled with the current compiler supports.\\      Please trigger a technical upgrade of the application database with the 'Force' flag set.\\    "
        );
    }
    format!(
        "\\      The metadata object Table {n} was not found.\\      The application might be incompatible with the current compiler. Please unpublish the application that contains the application object Table {n} and republish it. \\      Or, run a technical upgrade of the application database with the 'Force' flag set.\\    "
    )
}

#[cfg(test)]
mod tests {
    use super::metadata_not_found_text;

    #[test]
    fn lengths_of_both_ranges_match_bc() {
        assert_eq!(metadata_not_found_text(1).chars().count(), 311);
        assert_eq!(metadata_not_found_text(98765).chars().count(), 319);
        assert_eq!(metadata_not_found_text(1_999_999_999).chars().count(), 329);
        assert_eq!(metadata_not_found_text(2_000_000_000).chars().count(), 273);
    }
}
