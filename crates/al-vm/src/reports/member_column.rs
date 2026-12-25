//! The text an Option or Enum column writes in a report dataset, in the language of the report.

use super::*;
use al_builtins::assumptions::{Assumption, assume};

/// Where an Option or Enum column takes its text from.
enum Members<'a> {
    /// The OptionCaptionML the column states.
    Column(&'a str),
    /// The captions of a field of the column's own data item: bare, or `Item.Field` for an Enum field.
    OwnField(&'a Arc<al_data::TableDef>, usize),
    /// The names of the members: a variable, or a field of another data item.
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
        own: bool,
        value: &Value,
    ) -> Result<MemberText, Signal> {
        let members = match value {
            Value::Option(..) if c.option_caption_ml.is_some() => {
                Members::Column(c.option_caption_ml.as_deref().expect("checked"))
            }
            Value::Option(..) => match blob_column::option_field(t, c) {
                Some((t, pos)) => Members::OwnField(t, pos),
                None => Members::Names,
            },
            _ => match (t.as_ref(), c.field.or(c.item_field)) {
                (Some(t), Some(pos)) => Members::OwnField(t, pos),
                _ => Members::Names,
            },
        };
        self.member_column_language(c, own, value, &members)?;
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
                match found {
                    // A SaveAsXml data file: `xs:string`, the member, pinned for an Option field without captions
                    // (corpus:"LT AQ OP SaveAsXml Tests"/SaveAsXml_ColumnTypes_DataFile `<KindC>Gamma</KindC>`).
                    Some((enum_field, (_, name, caption))) => {
                        let schema_type = (!enum_field && name == caption).then_some("xs:string");
                        Ok((dataset::escape(&caption)?, schema_type))
                    }
                    None => Ok((n.to_string(), None)),
                }
            }
            (Value::Enum(id, n), Members::Names) if own => {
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

    /// Refuses a column in a language only the report has (its variable or a trigger set it) in a shape no probe measures;
    /// a measured one marks its assumption.
    fn member_column_language(
        &self,
        c: &ir::ReportColumn,
        own: bool,
        value: &Value,
        members: &Members,
    ) -> Result<(), Signal> {
        let of_report = self.report.curr_report_language.or(self.report.run_language);
        let Some(l) = self.report.dataset.as_ref().and_then(|d| d.language.clone()) else {
            return Ok(());
        };
        if of_report.is_none_or(|r| r == self.global_language()) {
            return Ok(());
        }
        let measured = own
            && self.report.format_region.is_none()
            && match (value, members) {
                (Value::Option(..), Members::Column(_) | Members::OwnField(..)) => true,
                (Value::Enum(..), Members::OwnField(..) | Members::Names) => true,
                _ => false,
            };
        if !measured {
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
