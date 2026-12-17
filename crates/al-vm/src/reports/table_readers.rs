//! The data items of a report that read one table: the one resolver `report_set_view` (a view or a RecordRef handed to the
//! report) and the save table's `record` fact (`report_save::facts::Record`) share, so the two never disagree on whether a
//! RecordRef reaches an item.

use super::{Schema, Session};
use crate::report_save::{Record, SaveRecord};
use al_builtins::value::{LibraryValue, Value};
use al_ir as ir;

/// The data items over one table: those of the report itself in declaration order, and those a reportextension adds, each
/// with the object index of its extension.
pub(super) struct TableReaders<'a> {
    pub(super) base: Vec<&'a ir::ReportItem>,
    pub(super) added: Vec<(usize, &'a ir::ReportItem)>,
}

impl Schema {
    /// The items that read `table` (corpus:"LT P136 Report Tests"/P136_Report_ViewOverTableWithoutDataItem,
    /// corpus:"LT Y17 Ext SetTableView Tests"/ExtItem_SetTableView_Header: an item a reportextension adds is reached like a base item).
    pub(super) fn readers_of(&self, table: u32) -> TableReaders<'_> {
        let table = Some(table as usize);
        let base = self.report().items.iter().filter(|i| i.table == table).collect();
        let added = self
            .report()
            .extensions
            .iter()
            .flat_map(|&e| {
                self.engine.program.objects[e]
                    .report_ext
                    .as_ref()
                    .into_iter()
                    .flat_map(move |x| x.added.iter().map(move |a| (e, &a.item)))
            })
            .filter(|(_, i)| i.table == table)
            .collect();
        TableReaders { base, added }
    }
}

impl Session {
    /// The `record` fact of a save that hands `record_ref` (`None`: no argument). A value `report_set_view` refuses stays
    /// `NotGiven`: it refuses at its own site.
    pub(super) fn record_fact(&self, schema: &Schema, record_ref: Option<&Value>) -> SaveRecord {
        let table = match record_ref {
            Some(Value::Record(r)) => r.borrow().table,
            Some(Value::Library(_, h)) => match &*h.borrow() {
                LibraryValue::RecordRef(rec) => rec.borrow().table,
                _ => return SaveRecord::NONE,
            },
            _ => return SaveRecord::NONE,
        };
        let readers = schema.readers_of(table);
        let fact = if readers.base.is_empty() && readers.added.is_empty() {
            Record::NoItem
        } else {
            Record::ReadByItem
        };
        SaveRecord { fact, table }
    }
}
