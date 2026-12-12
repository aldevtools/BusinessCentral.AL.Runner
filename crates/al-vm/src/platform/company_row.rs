//! The SystemId of a row of the Company table, by the name the row has: what `GetUrl(ClientType::Api, <company>)` puts into
//! `companies(...)` (assumption `geturl-public-base-urls`, corpus probe `ApiId_*` of `tests/al-language-https-geturl-hosts-*`).

use super::{pos, seed::COMPANY};
use crate::Session;
use al_builtins::native::Signal;
use al_builtins::value::Value;
use al_data::Store;

/// What the Company table holds for a name ([`Session::company_system_id`]).
pub(crate) enum CompanyRow {
    /// The program has no Company table: its rows are not readable here.
    NotLoaded,
    /// No row has exactly this name (the comparison is case-sensitive: a row with the name in another case does not count).
    Missing,
    /// The row's SystemId.
    Found([u8; 16]),
}

impl Session {
    /// The SystemId of the Company row named exactly `name`.
    pub(crate) fn company_system_id(&self, name: &str) -> Result<CompanyRow, Signal> {
        let heads = self.engine.program.objects.heads();
        let loaded = heads
            .iter()
            .position(|o| o.kind == al_ir::ObjKind::Table && o.id == Some(COMPANY))
            .and_then(|oi| self.engine.tables[oi].clone());
        let Some(t) = loaded else {
            return Ok(CompanyRow::NotLoaded);
        };
        let name_at = pos(&t, 1);
        let filters = [al_builtins::filter::FieldFilter {
            typed_equal_ends: false,
            lang: al_builtins::filter::filter_language(),
            field: name_at,
            expr: al_builtins::filter::FilterExpr::Eq(Value::Text(name.to_string().into())),
            group: 0,
        }];
        let err = |e: al_data::StoreError| Signal::unsupported(format!("{e}"));
        let scan = al_data::Scan {
            key: 0,
            filters: &filters,
            ascending: true,
            after: None,
        };
        let id_at = pos(&t, 2_000_000_000);
        // The filter ignores case; the row must carry the name as written.
        let Some(row) = self.store.next(&self.cx, &t, &scan).map_err(err)? else {
            return Ok(CompanyRow::Missing);
        };
        let exact = matches!(&row[name_at], Value::Text(n) | Value::Code(n) if n.as_str() == name);
        match (&row[id_at], exact) {
            (&Value::Guid(g), true) => Ok(CompanyRow::Found(g)),
            _ => Ok(CompanyRow::Missing),
        }
    }
}
