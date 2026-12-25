//! The text an Option or Enum column writes in a report dataset, in the language of the report.

use super::*;
use al_builtins::assumptions::{Assumption, assume};

/// Where an Option or Enum column takes its text from.
enum Members<'a> {
    /// The OptionCaptionML the column states.
    Column(&'a str),
    /// The captions of a field of the column's own data item: bare, or `Item.Field`; also in a column a reportextension adds.
    OwnField(&'a Arc<al_data::TableDef>, usize),
    /// `"A. B".Field` of the own data item in a report whose dotted columns no probe measures: main's answer, `Format`.
    DottedOwnField,
    /// The names of the members: a variable, a function, a literal, a field of a global record or of another data item.
    Names,
}

/// The text of the column and, where a data file writes it as `xs:string`, that type.
type MemberText = (String, Option<&'static str>);

impl Session {
    /// The text of column `c`, whose value `value` is an Option or an Enum: the one place that decides between the caption and
    /// the name of the member. The captions are those of the language `FormatCtx::language` answers, the report's while it runs.
    pub(super) fn member_column_text(
        &mut self,
        c: &ir::ReportColumn,
        t: &Option<Arc<al_data::TableDef>>,
        value: &Value,
    ) -> Result<MemberText, Signal> {
        let own_field = t.as_ref().zip(c.field.or(c.item_field));
        let members = match (value, c.option_caption_ml.as_deref(), own_field) {
            (Value::Option(..), Some(ml), _) => Members::Column(ml),
            (_, _, Some((t, pos))) => Members::OwnField(t, pos),
            _ if c.measured_field == ir::MeasuredField::DottedOwnField => Members::DottedOwnField,
            _ => Members::Names,
        };
        self.member_column_language(c, value, &members)?;
        match (value, members) {
            // ENU where the OptionCaptionML has not the language
            // (corpus:"LT X Table Props Tests"/ReportColumn_OptionCaptionML_CaptionPerLanguage, `EnuOnly` shows `Only B` in 1031).
            (Value::Option(n, _), Members::Column(ml)) => {
                let list =
                    al_builtins::format::ml_text_in_language(ml, al_builtins::format::FormatCtx::language(&*self))
                        .map_err(|e| Signal::unsupported(format!("OptionCaptionML of report column {} {e}", c.name)))?;
                match usize::try_from(*n).ok().and_then(|i| list.split(',').nth(i)) {
                    Some(caption) => Ok((dataset::escape(caption)?, None)),
                    None => Ok((n.to_string(), None)),
                }
            }
            // An Option field shows its OptionCaption (`Beta cap`), the way Format(Opt) does; its OptionCaptionML the caption of the
            // language (corpus:"LT X Table Props Tests"/ReportColumn_OptionCaptionML_CaptionPerLanguage, `Plain` shows `Zwei` in 1031).
            (Value::Option(n, _), Members::OwnField(t, pos)) => {
                let members = self.members_of_field_in(t, pos, Some(CaptionRead::Member(*n)))?;
                let found = members.and_then(|(enum_field, m)| {
                    let member = m.into_iter().find(|(ord, _, _)| ord == n)?;
                    Some((enum_field, member))
                });
                // `Item.Field`: only the shape of `option_field` was served before; the others wrote the member name.
                let served = blob_column::option_field(&Some(t.clone()), c).is_some();
                match found {
                    // A SaveAsXml data file: `xs:string`, the member, pinned for an Option field without captions
                    // (corpus:"LT AQ OP SaveAsXml Tests"/SaveAsXml_ColumnTypes_DataFile `<KindC>Gamma</KindC>`).
                    Some((enum_field, (_, name, caption))) => {
                        if !served && name != caption {
                            assume(Assumption::ReportLanguageMemberColumn);
                        }
                        let schema_type = (served && !enum_field && name == caption).then_some("xs:string");
                        Ok((dataset::escape(&caption)?, schema_type))
                    }
                    None => Ok((n.to_string(), None)),
                }
            }
            (Value::Enum(id, n), Members::Names) => {
                let name = self.enum_member_name(*id, *n);
                if name != al_builtins::format::FormatCtx::enum_name(&*self, *id, *n) {
                    assume(Assumption::ReportLanguageMemberColumn);
                }
                Ok((dataset::escape(&name)?, None))
            }
            _ => {
                let text = al_builtins::format::try_format(value, 0, 0, self).map_err(Signal::unsupported)?;
                Ok((dataset::escape(&text)?, None))
            }
        }
    }

    /// Marks the assumption for a column in a language only the report has (its variable or a trigger set it), and refuses the
    /// shapes no probe measures: a dotted item name, and a FormatRegion next to the language.
    fn member_column_language(&self, c: &ir::ReportColumn, value: &Value, members: &Members) -> Result<(), Signal> {
        let of_report = self.report.curr_report_language.or(self.report.run_language);
        let Some(l) = self.report.dataset.as_ref().and_then(|d| d.language.clone()) else {
            return Ok(());
        };
        if of_report.is_none_or(|r| r == self.global_language()) {
            return Ok(());
        }
        if self.report.format_region.is_some() || matches!(members, Members::DottedOwnField) {
            return unsupported(format!(
                "report column {} holds {} in a dataset in {l} (not pinned)",
                c.name,
                value.describe()
            ));
        }
        assume(Assumption::ReportLanguageMemberColumn);
        Ok(())
    }
}
