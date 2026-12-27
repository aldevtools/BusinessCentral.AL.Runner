//! Steps P (position), F (filter text) and E (escaping) of `GetUrl`: the `bookmark=` or `filter=` part for a record. The
//! bookmark is that of the key at the current position of the record, whatever its state: stored or not, temporary
//! (`Record` or `RecordRef.Open(.., true)`), filtered, marked, marked only, on any page (corpus PR 2365,
//! `GetUrlRecordStates.al`, assumption `geturl-record-states`). The key bytes are `al_builtins::bookmark` (step K). Filters show only
//! with UseFilters true. A filter with UseFilters true shows its text on a temporary, marked or marked-only record too, and a mark or
//! marked only changes neither the bookmark nor the filter text (probe cells M3, corpus PR 2365,
//! `GetUrlMissingIdsAndStates.al`; assumption `geturl-record-states`).

use super::{base64, encode};
use crate::Session;
use crate::records::Rec;
use al_builtins::native::{Signal, unsupported};
use al_builtins::value::{RtType, Value};

impl Session {
    /// The `bookmark=` or `filter=` part for a record. With `use_filters`: the filters of the current filter group, and
    /// nothing when that group has none, whatever the other groups hold. Else the bookmark of the key
    /// (corpus:"LT GUB GetUrl Bookmark Filter"/GetUrl_Filter_Text, GetUrl_Bookmark_TwoFieldKey
    /// `usefilters_true_not_inserted`).
    pub(super) fn url_record_part(&mut self, rec: &Rec, use_filters: bool) -> Result<Option<String>, Signal> {
        let t = self.table(rec)?;
        // A temporary record, a RecordRef.Open(.., true), a marked record and marked only each alone with UseFilters false: the
        // bookmark of the key (flagged pass); with UseFilters true and no filter no bookmark, with a filter its text.
        let record_state = {
            let r = rec.borrow();
            let marked = !r.marks.is_empty();
            r.temporary || r.marked_only || marked && use_filters
        };
        if use_filters {
            // Only the filters of the current filter group show (corpus PR 2973, GetUrlFilterFieldNames.al, "GUF Filter Field
            // Names"; assumption `geturl-filter-field-names`). The served states:
            // - current group 0, filters in groups 0 and 2: GUF_Group2Filter_CurrentGroup0_NotShown,
            //   GUF_Groups0And2_CurrentGroup0_ShowsGroup0, GUF_Groups0And2_SameField_ShowsGroup0;
            // - current group 0, filters in group 4 alone: GUF_Group4Filter_CurrentGroup0_NotShown;
            // - current group 2 with a filter in it, others only in group 0 and on other fields:
            //   GUF_CurrentGroup2_NoGroup0Filter_Shown, GUF_CurrentGroup2_ShowsGroup2Only.
            let (groups_served, main_groups, mut fields, shown) = {
                let r = rec.borrow();
                let current = r.filter_group;
                let shown: Vec<_> = r
                    .filters
                    .iter()
                    .filter(|f| f.group == current)
                    .map(|f| f.field)
                    .collect();
                let groups_served = match current {
                    0 => {
                        r.filters.iter().all(|f| matches!(f.group, 0 | 2)) || r.filters.iter().all(|f| f.group == 4)
                    }
                    2 => {
                        !shown.is_empty()
                            && r.filters
                                .iter()
                                .all(|f| f.group == 2 || f.group == 0 && !shown.contains(&f.field))
                    }
                    _ => false,
                };
                (
                    groups_served,
                    current == 0 && r.filters.iter().all(|f| f.group == 0),
                    r.filters.iter().map(|f| f.field).collect::<Vec<_>>(),
                    shown,
                )
            };
            if !groups_served {
                return unsupported(
                    "GetUrl filter with this current filter group and these filtered groups (not pinned)",
                );
            }
            if !main_groups {
                assume_field_names();
            }
            if record_state {
                assume_record_states();
            }
            fields.sort_unstable();
            fields.dedup();
            let mut parts = Vec::new();
            for pos in fields {
                let f = &t.fields[pos];
                if !f.stored || !matches!(f.ty, RtType::Code(_) | RtType::Text(_) | RtType::Integer) {
                    return unsupported(format!(
                        "GetUrl filter on field {} (only Code, Text and Integer fields of the table are pinned)",
                        f.name
                    ));
                }
                if !shown.contains(&pos) {
                    continue;
                }
                // The field is named by its name, whatever its caption or the language, and a quote in the name doubles
                // (corpus PR 2973, "GUF Filter Field Names": GUF_OtherCaption_WritesName,
                // GUF_CustomerNo_German_WritesName, GUF_QuoteInName_IsDoubled).
                if self.field_caption(&t, pos) != f.name || f.name.contains('\'') {
                    assume_field_names();
                }
                let text = self.field_filter_text(rec, pos)?;
                parts.push(format!("'{}' IS '{}'", doubled(&f.name), doubled(&text)));
            }
            if parts.is_empty() {
                return Ok(None);
            }
            return Ok(Some(format!("filter={}", encode(&parts.join(" AND "))?)));
        }
        // The bookmark: the table number, then the primary key fields (al_builtins::bookmark, which names the served keys).
        let table_id = match self.engine.program.objects[t.object as usize].id {
            Some(id) => id,
            None => return unsupported("GetUrl bookmark of a table without an id"),
        };
        let r = rec.borrow();
        let key = &t.keys[0];
        let shape: Vec<&RtType> = key.iter().map(|&p| &t.fields[p].ty).collect();
        if !al_builtins::bookmark::url_key_served(&shape) {
            return unsupported(
                "GetUrl bookmark of a primary key with a field that is no Code, Integer, Enum, Option or Guid (not pinned)",
            );
        }
        let values: Vec<&Value> = key.iter().map(|&p| &r.fields[p]).collect();
        let (size, data) =
            al_builtins::bookmark::encode(table_id, &shape, &values, al_builtins::bookmark::CodeChars::Any)
                .map_err(Signal::unsupported)?;
        // The keys main pins are a clean pass; every other served key is flagged.
        if !al_builtins::bookmark::url_shape_pinned(&shape) || al_builtins::bookmark::has_non_ascii_code(&values) {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::GetUrlGuidKeyBookmark);
        }
        if record_state {
            assume_record_states();
        }
        let b64 = base64(&data)
            .replace('+', "%2b")
            .replace('/', "%2f")
            .replace('=', "%3d");
        Ok(Some(format!("bookmark={size}%3b{b64}")))
    }
}

/// A field name or filter text inside its quotes.
fn doubled(s: &str) -> String {
    s.replace('\'', "''")
}

/// Marks a run through assumption `geturl-filter-field-names` (corpus PR 2973, GetUrlFilterFieldNames.al).
fn assume_field_names() {
    al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::GetUrlFilterFieldNames);
}

/// Marks a run through assumption `geturl-record-states` (corpus PR 2365, GetUrlRecordStates.al).
fn assume_record_states() {
    al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::GetUrlRecordStates);
}
