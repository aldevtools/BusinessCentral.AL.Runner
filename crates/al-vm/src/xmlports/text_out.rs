//! The text a VariableText or FixedText export writes: values, and one pending separator that the next write puts before itself.
//!
//! A column, a record and a table element each leave their separator pending when they end. The end of a record takes the place of
//! a pending field separator, the end of a table element that of a pending record separator; any other pending separator is
//! written first. So a table element without a record leaves its separator behind, but not when TableSeparator and
//! RecordSeparator are the same text: BC tells the pending one by its text. What is pending at the end of the export is not
//! written. (Two sibling elements and an empty pair: corpus:"LT DG XmlPort Leads":Item106_TwoTablesDefaultSeparator,
//! corpus:"LT R6924e Link Text Tests"/VT_Export_NoHeader; a nested pair: corpus:"LT DF XmlPort Leads"/VariableText_Nested_Export;
//! the other states: assumption `xmlport-text-table-without-record`.)

#[derive(Default)]
pub(super) struct TextOut {
    text: String,
    pending: Option<String>,
    /// The values written and the records ended so far: a table element that adds none has no record in the text.
    pub(super) steps: usize,
}

impl TextOut {
    pub(super) fn write(&mut self, value: &str) {
        self.write_pending();
        self.text.push_str(value);
        self.steps += 1;
    }

    pub(super) fn end_field(&mut self, field_separator: &str) {
        self.pending = Some(field_separator.to_string());
    }

    pub(super) fn end_record(&mut self, field_separator: &str, record_separator: &str) {
        self.end(field_separator, record_separator);
        self.steps += 1;
    }

    pub(super) fn end_table(&mut self, record_separator: &str, table_separator: &str) {
        self.end(record_separator, table_separator);
    }

    /// The text written so far, without the pending separator.
    pub(super) fn text(&self) -> &str {
        &self.text
    }

    /// Leaves `separator` pending; a pending `replaced` is dropped for it.
    fn end(&mut self, replaced: &str, separator: &str) {
        if self.pending.as_deref() != Some(replaced) {
            self.write_pending();
        }
        self.pending = Some(separator.to_string());
    }

    fn write_pending(&mut self) {
        if let Some(separator) = self.pending.take() {
            self.text.push_str(&separator);
        }
    }
}
