//! Steps P (position), F (filter text) and E (escaping) of `GetUrl`: the `bookmark=` or `filter=` part for a record. The
//! bookmark is that of the key at the current position of the record, whatever its state: stored or not, temporary
//! (`Record` or `RecordRef.Open(.., true)`), filtered, marked, marked only, on any page (corpus PR 2365,
//! `GetUrlRecordStates.al`, assumption `geturl-record-states`). The key bytes are `al_builtins::bookmark` (step K). Filters show only
//! with UseFilters true. A filter with UseFilters true shows its text on a temporary, marked or marked-only record too, and a mark or
//! marked only changes neither the bookmark nor the filter text (probe cells M3, `GetUrlMissingIdsAndStates.al` of the probe
//! branch on corpus PR 2365, local corpus commit d65e697d0, not pushed while corpus pushes are on hold; assumption
//! `geturl-record-states`).

use super::{base64, encode};
use crate::Session;
use crate::records::Rec;
use al_builtins::native::{Signal, unsupported};
use al_builtins::value::{RtType, Value};

impl Session {
    /// The `bookmark=` or `filter=` part for a record: the filters when `use_filters` and there are some, nothing when
    /// `use_filters` and there are none, else the bookmark of the key (corpus:"LT GUB GetUrl Bookmark Filter"/GetUrl_Filter_Text,
    /// GetUrl_Bookmark_TwoFieldKey `usefilters_true_not_inserted`).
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
            let (groups_ok, mut fields) = {
                let r = rec.borrow();
                (
                    r.filter_group == 0 && r.filters.iter().all(|f| f.group == 0),
                    r.filters.iter().map(|f| f.field).collect::<Vec<_>>(),
                )
            };
            if !groups_ok {
                return unsupported("GetUrl with filters in a filter group other than 0 (not pinned)");
            }
            if fields.is_empty() {
                if record_state {
                    assume_record_states();
                }
                return Ok(None);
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
                if self.field_caption(&t, pos) != f.name {
                    return unsupported("GetUrl filter on a field whose caption differs from its name (not pinned)");
                }
                let text = self.field_filter_text(rec, pos)?;
                parts.push(format!("'{}' IS '{}'", f.name, text.replace('\'', "''")));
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

/// Marks a run through assumption `geturl-record-states` (corpus PR 2365, GetUrlRecordStates.al).
fn assume_record_states() {
    al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::GetUrlRecordStates);
}
