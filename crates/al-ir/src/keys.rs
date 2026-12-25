//! What a table's key declarations say as text: the names a property lists, and which tables' rows the Key virtual table
//! measured. Entry points: `listed_names`, `key_rows_measured`.

/// Whether the Key virtual table rows of a table with this `TableType` value were measured for Removed and disabled
/// keys: none written, Normal and Temporary.
pub fn key_rows_measured(table_type: Option<&str>) -> bool {
    table_type.is_none_or(|v| ["Normal", "Temporary"].iter().any(|t| v.trim().eq_ignore_ascii_case(t)))
}

/// The names of a property that lists fields (a key's field list, `SumIndexFields`, `SQLIndex`): cut at the commas outside
/// double quotes, each name without its blanks and quotes, a doubled quote inside them read as one.
pub fn listed_names(text: &str) -> Vec<String> {
    let (mut names, mut name, mut quoted) = (Vec::new(), String::new(), false);
    let mut chars = text.chars().peekable();
    while let Some(c) = chars.next() {
        match c {
            '"' if quoted && chars.peek() == Some(&'"') => name.extend(chars.next()),
            '"' => quoted = !quoted,
            ',' if !quoted => names.push(std::mem::take(&mut name).trim().to_string()),
            c => name.push(c),
        }
    }
    names.push(name.trim().to_string());
    names
}
