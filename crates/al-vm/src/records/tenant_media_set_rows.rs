//! The stored rows of the platform table Tenant Media Set (2000000183): one row per item of a MediaSet, key (ID, Media ID),
//! Company Name and Media Index. The MediaSet methods of al-builtins `media.rs` read and write them through the `Ctx` methods
//! this module implements (`media_set_items`, `media_set_add`, `media_set_remove`, `media_set_holds_item`, `media_sets`); the
//! rows roll back with the transaction as every stored row does. AL code reads and writes the table under assumption
//! `media-text-guid-and-tenant-media` (corpus PR 2085 TenantMediaInsertAndSetReads.al, TenantMediaSetIndexWritesAndRollback.al):
//! `tenant_media_set_row_check` is the entry of every Record call on it.

use super::*;
use crate::platform::{blank, pos};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::media::SetRows;
use al_builtins::native::Ctx as _;

type Id = [u8; 16];

const F_SET: u32 = 1;
const F_ITEM: u32 = 2;
const F_COMPANY: u32 = 3;
const F_INDEX: u32 = 4;

impl Session {
    fn tenant_media_set_table(&self) -> Result<Arc<TableDef>, Signal> {
        match self.table_def(crate::permissions::TENANT_MEDIA_SET) {
            Some(t) => Ok(t),
            None => unsupported("MediaSet: the program has no Tenant Media Set table (no platform symbols)"),
        }
    }

    /// The (set, item, Media Index) of the stored rows, of one set or of every set.
    fn tenant_media_set_rows(&self, set: Option<Id>) -> Result<Vec<(Id, Id, i64)>, Signal> {
        let t = self.tenant_media_set_table()?;
        let (set_at, item_at, index_at) = (pos(&t, F_SET), pos(&t, F_ITEM), pos(&t, F_INDEX));
        let filters: Vec<FieldFilter> = set.map(|id| guid_filter(set_at, id)).into_iter().collect();
        self.rows_matching(&self.cx, &t, &filters)?
            .iter()
            .map(|row| match (&row[set_at], &row[item_at], &row[index_at]) {
                (Value::Guid(s), Value::Guid(i), Value::BigInteger(n)) => Ok((*s, *i, *n)),
                _ => unsupported("a Tenant Media Set row whose ID, Media ID or Media Index has another type"),
            })
            .collect()
    }

    pub(crate) fn media_set_items(&self, set: Id) -> Result<SetRows, Signal> {
        let mut rows = self.tenant_media_set_rows(Some(set))?;
        rows.sort_by_key(|&(_, item, index)| (index, item));
        let issued = self.media.issued.borrow();
        Ok(SetRows {
            runtime_indexed: rows.iter().all(|(s, i, n)| issued.get(&(*s, *i)) == Some(n)),
            items: rows.into_iter().map(|(_, item, _)| item).collect(),
        })
    }

    pub(crate) fn media_set_add(&mut self, set: Id, item: Id) -> Result<(), Signal> {
        let t = self.tenant_media_set_table()?;
        let mut row = blank(&t);
        row[pos(&t, F_SET)] = Value::Guid(set);
        row[pos(&t, F_ITEM)] = Value::Guid(item);
        row[pos(&t, F_COMPANY)] = Value::Text(self.cx.company.to_string().into());
        row[pos(&t, F_INDEX)] = Value::BigInteger(self.media.issue_index(set, item));
        if let Some(p) = t.fields.iter().position(|f| f.id == 2_000_000_000) {
            row[p] = Value::Guid(self.new_guid());
        }
        let cx = self.cx.clone();
        match self.store.insert(&cx, &t, row)? {
            al_data::InsertOutcome::Inserted => {
                self.media_set_added.push(item);
                Ok(())
            }
            al_data::InsertOutcome::AlreadyExists => {
                unsupported("a MediaSet item whose Tenant Media Set row is there already (not measured)")
            }
        }
    }

    pub(crate) fn media_set_remove(&mut self, set: Id, item: Id) -> Result<bool, Signal> {
        let t = self.tenant_media_set_table()?;
        let cx = self.cx.clone();
        let key = [Value::Guid(set), Value::Guid(item)];
        if self.store.get(&cx, &t, &key)?.is_none() {
            return Ok(false);
        }
        self.store.delete(&cx, &t, &key)?;
        Ok(true)
    }

    /// The rows of `set` go; its items are returned.
    pub(crate) fn media_set_delete_rows(&mut self, set: Id) -> Result<Vec<Id>, Signal> {
        let items = self.media_set_items(set)?.items;
        for item in &items {
            self.media_set_remove(set, *item)?;
        }
        Ok(items)
    }

    pub(crate) fn media_set_holds_item(&self, item: Id) -> Result<bool, Signal> {
        Ok(self.tenant_media_set_rows(None)?.iter().any(|(_, i, _)| *i == item))
    }

    pub(crate) fn media_sets(&self) -> Result<al_builtins::media::SetItems, Signal> {
        let mut sets = al_builtins::media::SetItems::new();
        // In key order (ID, Media ID): the rows of a set follow each other.
        for (set, item, _) in self.tenant_media_set_rows(None)? {
            match sets.last_mut() {
                Some((last, items)) if *last == set => items.push(item),
                _ => sets.push((set, vec![item])),
            }
        }
        Ok(sets)
    }

    /// A Record call on the stored table Tenant Media Set. On main every read and write of it was refused (no provider); the
    /// calls corpus PR 2085 measures run under assumption `media-text-guid-and-tenant-media`
    /// (TenantMediaInsertAndSetReads.al:804 TMS_ImportedSet_FindSetLoop, :846 TMS_Filters, :926 TMS_InsertAndDeleteRowFromCode;
    /// TenantMediaSetIndexWritesAndRollback.al:670 'ins dup', :672 'ins new', :687 'del one', 'mod index'), and every other call
    /// that reads or writes rows is refused. The row of an item whose Tenant Media row a Delete of that row removed stays and
    /// reads as any other (:907 Matrix 'import2 delete1' `count=2 rows=2 tm1=No`). Every other table and a temporary record keep
    /// their path.
    pub(super) fn tenant_media_set_row_check(
        &mut self,
        t: &TableDef,
        rec: &Rec,
        method: RecordOp,
    ) -> Result<(), Signal> {
        if rec.borrow().temporary || self.table_id(t) != Some(crate::permissions::TENANT_MEDIA_SET) {
            return Ok(());
        }
        use RecordOp as O;
        match method {
            O::Insert
            | O::Modify
            | O::Delete
            | O::DeleteAll
            | O::Find
            | O::FindFirst
            | O::FindLast
            | O::FindSet
            | O::Next
            | O::Get
            | O::Count
            | O::IsEmpty => {
                assume(Assumption::MediaTextGuidAndTenantMedia);
                Ok(())
            }
            O::ModifyAll
            | O::Rename
            | O::Truncate
            | O::CalcFields
            | O::CalcSums
            | O::CountApprox
            | O::GetBySystemId
            | O::LockTable
            | O::ChangeCompany
            | O::AddLink
            | O::CopyLinks
            | O::DeleteLink
            | O::DeleteLinks
            | O::HasLinks => unsupported(format!("{method} on Tenant Media Set (not measured)")),
            // A call that reads and writes no row.
            _ => Ok(()),
        }
    }
}

/// The filter that keeps the rows whose field at `field` is the Guid `id`.
pub(super) fn guid_filter(field: usize, id: Id) -> FieldFilter {
    FieldFilter {
        typed_equal_ends: false,
        lang: al_builtins::filter::filter_language(),
        field,
        expr: FilterExpr::Eq(Value::Guid(id)),
        group: 0,
    }
}
