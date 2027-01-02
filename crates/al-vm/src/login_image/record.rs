//! A record buffer (al-builtins `RecordState`) in the arena, field by field. The state is read
//! field by field, never cloned: `Clone` blanks `own_read`, `probed_source`, `by_value_ref_source`, `globals` and the dirty base.

use super::NotImaged;
use super::arena::{Frozen, NodeId};
use super::freeze::{Holder, Walker};
use super::plain::PlainFilter;
use super::thaw::Maker;
use al_builtins::load_list::LoadList;
use al_builtins::marks::Transfer;
use al_builtins::value::{
    Buffer, ByValueRefSource, DirtyBase, FetchedRow, FieldSet, HeldVersion, LoadState, OwnRead, OwnReadAt,
    ProbedSource, RecordState, RowOrigin, RowSource, TableGlobals, Value, VersionEntry, VersionSource,
};
use std::rc::Rc;

/// What a record buffer holds. `crm` (`true` means no image) and `run_page_link` (a page's state: `Some` means no image)
/// are not kept.
#[derive(Debug)]
pub(crate) struct RecordNode {
    table: u32,
    temporary: bool,
    /// The node of its temporary table.
    temp: Option<NodeId>,
    company: Option<String>,
    change_company_called: bool,
    moved_to_session_company: bool,
    fields: Vec<Frozen>,
    filters: Vec<PlainFilter>,
    decimal_cut_filters: Vec<PlainFilter>,
    filter_generation: al_builtins::value::FilterGeneration,
    filter_group: i32,
    marks: Vec<Vec<Frozen>>,
    marked_only: bool,
    read_isolation: al_builtins::read_isolation::ReadIsolation,
    security_filtering: i32,
    declared_security_filtering: i32,
    declared_security_filtering_unpinned: bool,
    security_filtering_unpinned: bool,
    security_filtering_array: bool,
    key: usize,
    adhoc: Option<(usize, Vec<usize>)>,
    ascending: bool,
    field_descending: u32,
    position: Option<Vec<Frozen>>,
    auto_calc: Vec<usize>,
    load: LoadNode,
    touched: bool,
    assigned: bool,
    inserted: bool,
    holds_own_insert: bool,
    row_id: Option<(i64, [u8; 16])>,
    fields_from_other: bool,
    copied_in: bool,
    array_element: bool,
    dirty_base: Option<Vec<Frozen>>,
    is_dirty_base: DirtyNode,
    last_modify: Option<Vec<Frozen>>,
    failed_insert: Option<i64>,
    row_origin: Option<RowOrigin>,
    version_entry: Option<VersionNode>,
    own_read: Option<OwnReadNode>,
    probed_source: (u8, u64),
    by_value_ref_source: bool,
    /// The node of its table globals set (`None`: unset).
    globals: Option<NodeId>,
    unpinned_buffer: Option<&'static str>,
    get_table_lookup_key: bool,
    key_walk: al_builtins::key_walk::Stand,
    view_assumptions: std::collections::BTreeSet<al_builtins::assumptions::Assumption>,
    buffer_assumption: Option<al_builtins::value::BufferAssumption>,
    innermost_xrec_assumed: bool,
    auto_calc_dropped: bool,
    row_source: RowSource,
    request_page_source: bool,
    methods: al_builtins::record_op::MethodTrail,
    /// ADR-088: what `Transfer::SessionImage` carries, at the freeze and again at the thaw.
    value_marks: al_builtins::marks::Marks,
}

impl RecordNode {
    /// The heap behind the node's own vectors: its field values, filters, marks, position, dirty bases, last Modify and
    /// load buffer (`size.rs` counts the node itself).
    pub(crate) fn heap_bytes(&self) -> usize {
        use super::size::all;
        use std::mem::size_of;
        let opt = |v: &Option<Vec<Frozen>>| v.as_deref().map_or(0, all);
        let dirty = match &self.is_dirty_base {
            DirtyNode::Row { base, alt, .. } => all(base) + opt(alt),
            DirtyNode::Unknown(_) | DirtyNode::Fresh | DirtyNode::Synced => 0,
        };
        let load = self.load.list.heap_bytes()
            + self.load.buffer.as_ref().map_or(0, |b| {
                b.row.as_ref().map_or(0, String::len) + b.assigned.len() * size_of::<usize>()
            });
        all(&self.fields)
            + self.value_marks.heap_bytes()
            + self.filters.len() * size_of::<PlainFilter>()
            + self
                .marks
                .iter()
                .map(|m| size_of::<Vec<Frozen>>() + all(m))
                .sum::<usize>()
            + self.company.as_ref().map_or(0, String::len)
            + opt(&self.position)
            + opt(&self.dirty_base)
            + opt(&self.last_modify)
            + self.auto_calc.len() * size_of::<usize>()
            + self.adhoc.as_ref().map_or(0, |(_, v)| v.len() * size_of::<usize>())
            + dirty
            + load
    }
}

/// `DirtyBase`, variant by variant.
#[derive(Debug)]
enum DirtyNode {
    Unknown(&'static str),
    Fresh,
    Synced,
    Row {
        base: Vec<Frozen>,
        alt: Option<Vec<Frozen>>,
        dirty_only: bool,
        stale_store: bool,
    },
}

/// `LoadState` with its `Buffer`, field by field; the fetched row is a node (its `Rc` may be shared).
#[derive(Debug)]
struct LoadNode {
    list: LoadList,
    buffer: Option<BufferNode>,
    partial: bool,
    write_mark: al_builtins::load_write_mark::WriteMark,
}

#[derive(Debug)]
struct BufferNode {
    have: FieldSet,
    unsure: FieldSet,
    row: Option<String>,
    cleared: bool,
    assigned: Vec<usize>,
    missing_loaded: bool,
    fetched: Option<NodeId>,
    init: bool,
}

/// `HeldVersion` (al-vm `version_entry.rs`): its shared `VersionSource` with the key frozen, and the copy's own part.
/// The source's counts are the session's: `commits` and the writes (`TxState::write_counts`) travel with the image, the
/// test methods started are kept as they were, and the rollbacks are imaged only at 0, a new session's count, which
/// the thaw target keeps. The thaw gives each record a source of its own: copies that shared one get equal ones (a
/// source is never changed after its stamp, so only the sharing of memory differs).
#[derive(Debug)]
struct VersionNode {
    version: i64,
    key: Vec<Frozen>,
    how: al_builtins::value::VersionHow,
    table_written: al_builtins::value::TableWritten,
    company: Option<String>,
    tests: u32,
    commits: u64,
    rollbacks: u64,
    writes: [u64; 3],
    log: usize,
    via: al_builtins::value::VersionVia,
    failed_inserts: u32,
    failed_insert_hook: al_builtins::value::DatabaseHookEffect,
    failed_insert_before_copy: bool,
    deleted: bool,
    fields_replaced: bool,
    carried_from: Option<al_builtins::value::VersionVia>,
}

/// `OwnReadAt`, with the store's change count as the fact the render compares: whether it is the record's store's count
/// now (state_render.rs `own_read`). The thaw writes the thawn store's count where it is; else the old number, which no
/// later count equals (a count is handed out once in the process).
#[derive(Debug)]
struct OwnReadNode {
    got: bool,
    cleared: bool,
    system_id: Frozen,
    version: Option<i64>,
    commits: u64,
    store_changes: u64,
    current: bool,
}

impl RecordNode {
    /// The node of the record's temporary table.
    pub(crate) fn temp(&self) -> Option<NodeId> {
        self.temp
    }

    /// Puts `f` in the image's record, where a thaw reads field values: `"field"`, a `"mark"`, the `"saved system id"` of
    /// its own read, or the `"position"`.
    #[cfg(test)]
    pub(super) fn plant(&mut self, place: &str, f: Frozen) {
        match place {
            "field" => self.fields.push(f),
            "mark" => self.marks.push(vec![f]),
            "saved system id" => {
                self.own_read = Some(OwnReadNode {
                    got: true,
                    cleared: false,
                    system_id: f,
                    version: None,
                    commits: 0,
                    store_changes: 0,
                    current: false,
                })
            }
            _ => self.position = Some(vec![f]),
        }
    }
}

impl Walker<'_> {
    /// A record buffer. Refused: a CRM table's record, a record a page linked (`run_page_link`), a temporary table whose
    /// table is a by-value copy's or holds rows not measured (`TempId`), a filter value with no plain form.
    pub(crate) fn record(&mut self, r: &RecordState, path: &str) -> Result<RecordNode, NotImaged> {
        let RecordState {
            table,
            temporary,
            temp_id,
            company,
            change_company_called,
            moved_to_session_company,
            crm,
            // Only a record of a CRM table is opened, and those are refused.
            crm_opened: _,
            fields,
            filters,
            filter_generation,
            decimal_cut_filters,
            filter_group,
            marks,
            marked_only,
            read_isolation,
            security_filtering,
            declared_security_filtering,
            declared_security_filtering_unpinned,
            security_filtering_unpinned,
            security_filtering_array,
            key,
            adhoc,
            ascending,
            field_descending,
            position,
            auto_calc,
            load,
            touched,
            assigned,
            inserted,
            holds_own_insert,
            row_id,
            // Only a read of a test sets it (`Session::free_read_of_load`), and an image holds what the login left.
            free_read: _,
            fields_from_other,
            copied_in,
            array_element,
            dirty_base,
            is_dirty_base,
            last_modify,
            failed_insert,
            row_origin,
            version_entry,
            own_read,
            probed_source,
            by_value_ref_source,
            globals,
            unpinned_buffer,
            get_table_lookup_key,
            key_walk,
            view_assumptions,
            buffer_assumption,
            innermost_xrec_assumed,
            failed_insert_id,
            run_page_link,
            page_view,
            rolled_read,
            flow_key_read,
            auto_calc_dropped,
            methods,
            // The image thaws it unset: the group A hand-on then keeps main's refusal.
            codeunit_read: _,
            row_source,
            request_page_source,
            // The image thaws it unset: the mark in `unpinned_buffer` then refuses every use.
            uncreated_import: _,
            value_marks,
        } = r;
        let refuse = |what: &str| NotImaged::Value {
            path: path.to_string(),
            what: what.to_string(),
        };
        if *crm {
            return Err(refuse("Record of a CRM table"));
        }
        if *failed_insert_id {
            return Err(refuse("Record whose SystemId a failed Insert nulled on an assumption"));
        }
        // The frozen fields are values alone: the thaw would lose the mark (al-vm `platform/assumed_value.rs`).
        if fields.value_mark().is_some() {
            return Err(refuse("Record holding a value that rests on an assumption"));
        }
        if run_page_link.is_some() {
            return Err(refuse("Record with a page link"));
        }
        if page_view.0.is_some() {
            return Err(refuse("Record with a page's view mark"));
        }
        // The variable's own read of a row holding a rolled Time (al-vm `records/time_rollover.rs`) is not imaged.
        if flow_key_read.is_some() {
            return Err(refuse("Record holding its own read in the order of a FlowField"));
        }
        if rolled_read.0.is_some() {
            return Err(refuse("Record holding its own read of a rolled Time"));
        }
        // The source of the buffer's row version counts the session's rollbacks then, which the thaw does not carry.
        if version_entry.0.is_some() && self.session.rollbacks != 0 {
            return Err(refuse("Record holding the source of its row version after a rollback"));
        }
        let temp = match temp_id.as_ref().map(|t| (t, t.image_parts())) {
            Some((_, p)) if p.by_value_copy => return Err(refuse("temporary Record of a by-value copy's table")),
            Some((t, _)) if t.rows_watched() => {
                return Err(refuse("temporary Record whose rows rest on an assumption"));
            }
            Some((t, _)) if t.source_company().is_some() => {
                return Err(refuse("temporary Record whose FlowFields read another company"));
            }
            Some((t, _)) => Some(self.handle(Holder::TempTable(t.clone()), 1, format!("{path} temporary table"))),
            None => None,
        };
        let mut plain_filters = Vec::with_capacity(filters.len());
        for f in filters {
            plain_filters.push(PlainFilter::of(f).ok_or_else(|| super::freeze::no_form(path, "record filter"))?);
        }
        let mut plain_cut_filters = Vec::with_capacity(decimal_cut_filters.len());
        for f in decimal_cut_filters {
            plain_cut_filters.push(PlainFilter::of(f).ok_or_else(|| super::freeze::no_form(path, "record filter"))?);
        }
        let mut frozen_marks = Vec::with_capacity(marks.len());
        for m in marks {
            frozen_marks.push(self.field_values(m, &format!("{path} mark"))?);
        }
        let rows = |w: &mut Self, v: &Option<Vec<Value>>, what: &str| {
            v.as_deref()
                .map(|v| w.field_values(v, &format!("{path} {what}")))
                .transpose()
        };
        let position = (position.as_deref())
            .map(|v| self.field_values(v, &format!("{path} position")))
            .transpose()?;
        let dirty_base = rows(self, dirty_base, "dirty base")?;
        let last_modify = rows(self, last_modify, "last modify")?;
        let is_dirty_base = self.dirty(is_dirty_base, path)?;
        let load = self.load(load, path)?;
        let own_read = match &own_read.0 {
            Some(m) => Some(self.own_read(m, temp_id.as_ref().map(|t| t.id()), path)?),
            None => None,
        };
        let version_entry = match &version_entry.0 {
            Some(e) => Some(self.version_entry(e, path)?),
            None => None,
        };
        let globals =
            (!globals.is_unset()).then(|| self.handle(Holder::Globals(globals.share()), 1, format!("{path} globals")));
        Ok(RecordNode {
            table: *table,
            temporary: *temporary,
            temp,
            company: company.clone(),
            change_company_called: *change_company_called,
            moved_to_session_company: *moved_to_session_company,
            fields: self.field_values(fields, path)?,
            filters: plain_filters,
            decimal_cut_filters: plain_cut_filters,
            filter_generation: *filter_generation,
            filter_group: *filter_group,
            marks: frozen_marks,
            marked_only: *marked_only,
            read_isolation: *read_isolation,
            security_filtering: *security_filtering,
            declared_security_filtering: *declared_security_filtering,
            declared_security_filtering_unpinned: *declared_security_filtering_unpinned,
            security_filtering_unpinned: *security_filtering_unpinned,
            security_filtering_array: *security_filtering_array,
            key: *key,
            adhoc: adhoc.clone(),
            ascending: *ascending,
            field_descending: *field_descending,
            position,
            auto_calc: auto_calc.clone(),
            load,
            touched: *touched,
            assigned: *assigned,
            inserted: *inserted,
            holds_own_insert: *holds_own_insert,
            row_id: *row_id,
            fields_from_other: *fields_from_other,
            copied_in: *copied_in,
            array_element: *array_element,
            dirty_base,
            is_dirty_base,
            last_modify,
            failed_insert: failed_insert.as_ref().map(|f| f.version),
            row_origin: *row_origin,
            version_entry,
            own_read,
            probed_source: (probed_source.0, probed_source.1),
            by_value_ref_source: by_value_ref_source.0,
            globals,
            unpinned_buffer: *unpinned_buffer,
            get_table_lookup_key: *get_table_lookup_key,
            key_walk: match key_walk.stand.read == fields.read_id() {
                true => key_walk.stand.clone(),
                false => Default::default(),
            },
            view_assumptions: view_assumptions.clone(),
            buffer_assumption: buffer_assumption.clone(),
            innermost_xrec_assumed: *innermost_xrec_assumed,
            auto_calc_dropped: *auto_calc_dropped,
            row_source: *row_source,
            request_page_source: *request_page_source,
            methods: *methods,
            value_marks: value_marks.transfer(Transfer::SessionImage),
        })
    }

    fn dirty(&mut self, d: &DirtyBase, path: &str) -> Result<DirtyNode, NotImaged> {
        Ok(match d {
            DirtyBase::Unknown(why) => DirtyNode::Unknown(why),
            DirtyBase::Fresh => DirtyNode::Fresh,
            DirtyBase::Synced => DirtyNode::Synced,
            DirtyBase::Row {
                base,
                alt,
                dirty_only,
                stale_store,
            } => DirtyNode::Row {
                base: self.field_values(base, &format!("{path} dirty base row"))?,
                alt: (alt.as_deref())
                    .map(|a| self.field_values(a, &format!("{path} dirty base alt")))
                    .transpose()?,
                dirty_only: *dirty_only,
                stale_store: *stale_store,
            },
        })
    }

    fn load(&mut self, l: &LoadState, path: &str) -> Result<LoadNode, NotImaged> {
        let LoadState {
            list,
            buffer,
            partial,
            write_mark,
        } = l;
        if buffer.as_ref().is_some_and(|b| b.row_cache.0.is_some()) {
            return Err(NotImaged::Value {
                path: path.to_string(),
                what: "Record holding a row a full Get read (partial.rs `row_cache_get`)".to_string(),
            });
        }
        let buffer = buffer.as_ref().map(|b| {
            let Buffer {
                have,
                unsure,
                row,
                cleared,
                assigned,
                missing_loaded,
                fetched,
                init,
                row_cache: _,
            } = b;
            BufferNode {
                have: have.clone(),
                unsure: unsure.clone(),
                row: row.clone(),
                cleared: *cleared,
                assigned: assigned.clone(),
                missing_loaded: *missing_loaded,
                fetched: (fetched.0.as_ref())
                    .map(|r| self.handle(Holder::Row(r.clone()), 1, format!("{path} fetched row"))),
                init: *init,
            }
        });
        Ok(LoadNode {
            list: list.clone(),
            buffer,
            partial: *partial,
            write_mark: *write_mark,
        })
    }

    /// The hold of a buffer's row version, its source's key frozen.
    fn version_entry(&mut self, e: &HeldVersion, path: &str) -> Result<VersionNode, NotImaged> {
        let HeldVersion {
            source,
            via,
            failed_inserts,
            failed_insert_hook,
            failed_insert_before_copy,
            deleted,
            fields_replaced,
            carried_from,
        } = e;
        let VersionSource {
            version,
            key,
            how,
            table_written,
            company,
            tests,
            commits,
            rollbacks,
            writes,
            log,
        } = &**source;
        Ok(VersionNode {
            version: *version,
            key: self.field_values(key, &format!("{path} row version key"))?,
            how: *how,
            table_written: *table_written,
            company: company.clone(),
            tests: *tests,
            commits: *commits,
            rollbacks: *rollbacks,
            writes: *writes,
            log: *log,
            via: *via,
            failed_inserts: *failed_inserts,
            failed_insert_hook: *failed_insert_hook,
            failed_insert_before_copy: *failed_insert_before_copy,
            deleted: *deleted,
            fields_replaced: *fields_replaced,
            carried_from: *carried_from,
        })
    }

    /// `temp`: the id of the record's temporary table, `None` for the database.
    fn own_read(&mut self, m: &OwnReadAt, temp: Option<u64>, path: &str) -> Result<OwnReadNode, NotImaged> {
        let OwnReadAt {
            got,
            cleared,
            system_id,
            version,
            commits,
            store_changes,
            // Read only on the way to an import into the same local variable, which no image holds.
            statement: _,
        } = m;
        let store = match temp {
            Some(id) => self.session.temps.get(&id).map_or(0, |s| s.change_counter()),
            None => self.session.store.change_counter(),
        };
        Ok(OwnReadNode {
            got: *got,
            cleared: *cleared,
            system_id: self
                .field_values(std::slice::from_ref(system_id), &format!("{path} own read"))?
                .remove(0),
            version: *version,
            commits: *commits,
            store_changes: *store_changes,
            current: *store_changes == store,
        })
    }
}

impl Maker<'_> {
    /// The record buffer of `n`, every handle it names made already (temporary tables with their stores, rows, Blobs,
    /// table globals sets).
    pub(crate) fn record(&self, n: &RecordNode) -> RecordState {
        let RecordNode {
            table,
            temporary,
            temp,
            company,
            change_company_called,
            moved_to_session_company,
            fields,
            filters,
            decimal_cut_filters,
            filter_generation,
            filter_group,
            marks,
            marked_only,
            read_isolation,
            security_filtering,
            declared_security_filtering,
            declared_security_filtering_unpinned,
            security_filtering_unpinned,
            security_filtering_array,
            key,
            adhoc,
            ascending,
            field_descending,
            position,
            auto_calc,
            load,
            touched,
            assigned,
            inserted,
            holds_own_insert,
            row_id,
            fields_from_other,
            copied_in,
            array_element,
            dirty_base,
            is_dirty_base,
            last_modify,
            failed_insert,
            row_origin,
            version_entry,
            own_read,
            probed_source,
            by_value_ref_source,
            globals,
            unpinned_buffer,
            get_table_lookup_key,
            key_walk,
            view_assumptions,
            buffer_assumption,
            innermost_xrec_assumed,
            auto_calc_dropped,
            row_source,
            request_page_source,
            methods,
            value_marks,
        } = n;
        let temp_id = temp.and_then(|t| self.temp_id(t));
        let rows = |v: &Option<Vec<Frozen>>| v.as_ref().map(|v| self.field_values(v));
        RecordState {
            table: *table,
            temporary: *temporary,
            company: company.clone(),
            change_company_called: *change_company_called,
            moved_to_session_company: *moved_to_session_company,
            crm: false,
            crm_opened: Default::default(),
            // A buffer that shared a table's initial values is copied on its first write: an owned one reads the same.
            fields: {
                let mut fields = al_builtins::record_fields::Fields::from(self.field_values(fields));
                fields.set_read_id(key_walk.read);
                fields
            },
            filters: filters.iter().map(PlainFilter::filter).collect(),
            decimal_cut_filters: decimal_cut_filters.iter().map(PlainFilter::filter).collect(),
            filter_generation: *filter_generation,
            filter_group: *filter_group,
            marks: marks.iter().map(|m| self.field_values(m)).collect(),
            marked_only: *marked_only,
            read_isolation: *read_isolation,
            security_filtering: *security_filtering,
            declared_security_filtering: *declared_security_filtering,
            declared_security_filtering_unpinned: *declared_security_filtering_unpinned,
            security_filtering_unpinned: *security_filtering_unpinned,
            security_filtering_array: *security_filtering_array,
            key: *key,
            adhoc: adhoc.clone(),
            ascending: *ascending,
            field_descending: *field_descending,
            position: position.as_ref().map(|v| Rc::from(self.field_values(v))),
            auto_calc: auto_calc.clone(),
            load: self.load(load),
            touched: *touched,
            assigned: *assigned,
            inserted: *inserted,
            holds_own_insert: *holds_own_insert,
            row_id: *row_id,
            free_read: None,
            fields_from_other: *fields_from_other,
            copied_in: *copied_in,
            array_element: *array_element,
            dirty_base: rows(dirty_base),
            is_dirty_base: match is_dirty_base {
                DirtyNode::Unknown(why) => DirtyBase::Unknown(why),
                DirtyNode::Fresh => DirtyBase::Fresh,
                DirtyNode::Synced => DirtyBase::Synced,
                DirtyNode::Row {
                    base,
                    alt,
                    dirty_only,
                    stale_store,
                } => DirtyBase::Row {
                    base: self.field_values(base),
                    alt: alt.as_ref().map(|a| self.field_values(a)),
                    dirty_only: *dirty_only,
                    stale_store: *stale_store,
                },
            },
            last_modify: rows(last_modify),
            // The session's counters start again at the thaw: only the version goes on.
            failed_insert: failed_insert.map(|v| Rc::new(al_builtins::failed_insert::FailedInsert::of_version(v))),
            row_origin: *row_origin,
            version_entry: VersionEntry(version_entry.as_ref().map(|e| self.version_entry(e))),
            own_read: OwnRead(own_read.as_ref().map(|m| self.own_read(m, temp_id.as_ref()))),
            probed_source: ProbedSource(probed_source.0, probed_source.1),
            by_value_ref_source: ByValueRefSource(*by_value_ref_source),
            globals: globals.map_or_else(TableGlobals::default, |g| self.globals(g)),
            unpinned_buffer: *unpinned_buffer,
            get_table_lookup_key: *get_table_lookup_key,
            key_walk: key_walk.clone().into(),
            view_assumptions: view_assumptions.clone(),
            buffer_assumption: buffer_assumption.clone(),
            innermost_xrec_assumed: *innermost_xrec_assumed,
            uncreated_import: Default::default(),
            run_page_link: None,
            page_view: Default::default(),
            codeunit_read: Default::default(),
            row_source: *row_source,
            request_page_source: *request_page_source,
            value_marks: value_marks.transfer(Transfer::SessionImage),
            rolled_read: Default::default(),
            flow_key_read: None,
            failed_insert_id: false,
            auto_calc_dropped: *auto_calc_dropped,
            methods: *methods,
            temp_id,
        }
    }

    fn load(&self, l: &LoadNode) -> LoadState {
        LoadState {
            list: l.list.clone(),
            buffer: l.buffer.as_ref().map(|b| Buffer {
                have: b.have.clone(),
                unsure: b.unsure.clone(),
                row: b.row.clone(),
                cleared: b.cleared,
                assigned: b.assigned.clone(),
                missing_loaded: b.missing_loaded,
                fetched: FetchedRow(b.fetched.map(|r| self.row(r))),
                init: b.init,
                row_cache: Default::default(),
            }),
            partial: l.partial,
            write_mark: l.write_mark,
        }
    }

    fn version_entry(&self, e: &VersionNode) -> HeldVersion {
        HeldVersion {
            source: Rc::new(VersionSource {
                version: e.version,
                key: Rc::from(self.field_values(&e.key)),
                how: e.how,
                table_written: e.table_written,
                company: e.company.clone(),
                tests: e.tests,
                commits: e.commits,
                rollbacks: e.rollbacks,
                writes: e.writes,
                log: e.log,
            }),
            via: e.via,
            failed_inserts: e.failed_inserts,
            failed_insert_hook: e.failed_insert_hook,
            failed_insert_before_copy: e.failed_insert_before_copy,
            deleted: e.deleted,
            fields_replaced: e.fields_replaced,
            carried_from: e.carried_from,
        }
    }

    fn own_read(&self, m: &OwnReadNode, temp: Option<&al_builtins::value::TempId>) -> OwnReadAt {
        let store = match temp {
            Some(t) => self.session_temp_counter(t.id()),
            None => self.store_counter,
        };
        OwnReadAt {
            got: m.got,
            cleared: m.cleared,
            system_id: self.field_values(std::slice::from_ref(&m.system_id)).remove(0),
            version: m.version,
            commits: m.commits,
            store_changes: if m.current { store } else { m.store_changes },
            statement: None,
        }
    }
}
