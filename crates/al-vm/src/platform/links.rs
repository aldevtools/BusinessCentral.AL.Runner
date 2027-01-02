//! `Record.AddLink`, `HasLinks`, `DeleteLink`, `DeleteLinks` and `CopyLinks`: they read and write the
//! rows of the Record Link table (2000000068), an ordinary stored table with its real declaration.
//!
//! Pinned by corpus:"Test Record Link Table" (rows written to the table are the links;
//! `AddLink` writes one row, returns its Link ID and shares the table's sequence with direct
//! inserts; a rolled back transaction takes the link with it; `CopyLinks` copies rows and leaves
//! the source alone, also when source and target are one record) and corpus:"Test Record Link Columns"
//! (`User ID` is the user without a domain, `Created` the current date and time, `Company` the
//! company for a per-company table and empty for another, each row has its own SystemId, a copy
//! keeps `Type`, `User ID`, `To User ID`, `Notify`, `Created`, `Company` and the note).

use crate::Session;
use crate::platform::{column, set};
use crate::records::Rec;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::describe::Describe;
use al_builtins::native::{Signal, unsupported};
use al_builtins::record_op::RecordOp;
use al_builtins::value::{RtType, Value};
use al_data::TableDef;

/// Table "Record Link" (al-builtins platform.rs); the reach walk of al-testrun names it too.
pub const RECORD_LINK: u32 = 2_000_000_068;

/// The Record Link rows a rename moves: a filtered variable, the two fields it filters and writes, and the new RecordId.
struct Links {
    rows: Rec,
    record_id: Value,
    company: Value,
    new_rid: Value,
}

/// Whether the links of `rec`, of table `t`, belong to a company. Those of a row of a TableType = CRM table are stored without one, as
/// those of a table that is not per company (AddLinkRow and DeleteLink of CrmRecordLinks.al; assumption `crm-open-and-record-reads`).
fn links_per_company(t: &TableDef, rec: &Rec) -> bool {
    let r = rec.borrow();
    t.per_company && (!r.crm || r.temporary)
}

impl Session {
    /// A rename moves the record's links to its new key: the current company's rows of a
    /// per-company table, every row of another table (corpus:"Test Record Link Columns"
    /// `Rename_OnAPerCompanyTable_MovesOnlyTheCurrentCompanysRows`). A record that `ChangeCompany` or `RecordRef.Open` moved
    /// to another company takes that company's rows in place of the current company's (assumption
    /// `rename-other-company-moves-links`, corpus PR 2687, codeunit "WB6 Rename Company Tests"). A temporary record there with links is refused.
    pub(crate) fn move_record_links(&mut self, t: &TableDef, rec: &Rec, old_fields: &[Value]) -> Result<(), Signal> {
        let old = std::rc::Rc::new(std::cell::RefCell::new(rec.borrow().working_copy()));
        old.borrow_mut().fields = old_fields.to_vec().into();
        let other = rec.borrow().company.clone();
        // Marked before the link move and what follows it. The before-rename triggers, `OnRename` and the store rename
        // run earlier and fail unmarked, with main's error.
        if other.is_some() && self.compiled_table(RECORD_LINK).is_some() {
            assume(Assumption::RenameOtherCompanyMovesLinks);
        }
        self.with_system_rights(|s| {
            let Some(links) = s.links_of(t, &old, rec)? else {
                return Ok(());
            };
            if other.is_some() && rec.borrow().temporary && !s.no_link(&links)? {
                return unsupported("Rename of a temporary record in another company with record links (not pinned)");
            }
            let company =
                links_per_company(t, rec).then(|| other.map_or_else(|| s.cx.company.to_string(), |c| c.to_string()));
            if s.only_links_of(&links, company)? {
                if rec.borrow().crm && !rec.borrow().temporary {
                    return unsupported(
                        "Rename of a row of a TableType = CRM table that has record links (not pinned)",
                    );
                }
                s.point_links(links)?;
            }
            Ok(())
        })
    }

    /// The links of a row that a rename's relation cascade re-keyed follow it: the rows of `company` for a per-company
    /// table, every row (`None`) for another (assumption `rename-followed-row-moves-links`, corpus PR 2687, codeunit
    /// "WB7 Rename Cascade Tests"). A `TableType = CRM` table keeps them, as before (not measured).
    pub(crate) fn move_followed_row_links(
        &mut self,
        t: &TableDef,
        object: usize,
        (old_row, new_row): (&[Value], &[Value]),
        company: Option<String>,
    ) -> Result<(), Signal> {
        if self.compiled_table(RECORD_LINK).is_none() {
            return Ok(());
        }
        let record = |s: &mut Self, row: &[Value]| {
            let Value::Record(rec) = s.default_value(&RtType::Record(object as u32, false)) else {
                unreachable!("a record type makes a record")
            };
            rec.borrow_mut().fields = row.to_vec().into();
            rec
        };
        let (old, new) = (record(self, old_row), record(self, new_row));
        if new.borrow().crm {
            return Ok(());
        }
        self.with_system_rights(|s| {
            let Some(links) = s.links_of(t, &old, &new)? else {
                return Ok(());
            };
            if s.only_links_of(&links, company)? {
                assume(Assumption::RenameFollowedRowMovesLinks);
                s.point_links(links)?;
            }
            Ok(())
        })
    }

    /// The platform moves record links with system rights: a set without any grant on Record Link renames
    /// (corpus:"LT Y19 Perm Writes" Y19_P1_Rename, rename_rim), so the session's sets do not apply (ADR-062).
    fn with_system_rights(&mut self, run: impl FnOnce(&mut Self) -> Result<(), Signal>) -> Result<(), Signal> {
        let sets = self.permissions.take();
        let done = run(self);
        self.permissions = sets;
        done
    }

    /// The links on `old`'s RecordId of a row of `t` that becomes `new`; `None` without a Record Link table, and for that
    /// table's own rows.
    fn links_of(&mut self, t: &TableDef, old: &Rec, new: &Rec) -> Result<Option<Links>, Signal> {
        let Some(link_obj) = self.compiled_table(RECORD_LINK) else {
            return Ok(None);
        };
        if t.object as usize == link_obj {
            return Ok(None);
        }
        let link_def = self.engine.tables[link_obj]
            .clone()
            .expect("a compiled table has a schema");
        let pos = |id: u32| {
            crate::platform::pos(&link_def, id)
                .map(|p| Value::Integer(p as i32))
                .or_else(unsupported)
        };
        let (record_id, company) = (pos(2)?, pos(12)?);
        let old_rid = self.record_op(RecordOp::RecordId, old, &mut [])?;
        let new_rid = self.record_op(RecordOp::RecordId, new, &mut [])?;
        let Value::Record(rows) = self.default_value(&RtType::Record(link_obj as u32, false)) else {
            unreachable!("a record type makes a record")
        };
        self.record_op(RecordOp::SetRange, &rows, &mut [record_id.clone(), old_rid])?;
        Ok(Some(Links {
            rows,
            record_id,
            company,
            new_rid,
        }))
    }

    fn no_link(&mut self, links: &Links) -> Result<bool, Signal> {
        let empty = self.record_op(RecordOp::IsEmpty, &links.rows, &mut [])?;
        al_builtins::ops::truthy(&empty)
    }

    /// Keeps the links of `company` (`None`: every one), and says whether there is one.
    fn only_links_of(&mut self, links: &Links, company: Option<String>) -> Result<bool, Signal> {
        if let Some(company) = company {
            let args = &mut [links.company.clone(), Value::Text(company.into())];
            self.record_op(RecordOp::SetRange, &links.rows, args)?;
        }
        Ok(!self.no_link(links)?)
    }

    fn point_links(&mut self, links: Links) -> Result<(), Signal> {
        let args = &mut [links.record_id, links.new_rid, Value::Boolean(false)];
        self.record_op(RecordOp::ModifyAll, &links.rows, args)?;
        Ok(())
    }

    /// The object index of the table with platform id `id`, if the program compiled it.
    pub(crate) fn compiled_table(&self, id: u32) -> Option<usize> {
        self.engine.program.objects.table(id)
    }

    pub(crate) fn record_links(
        &mut self,
        method: RecordOp,
        rec: &Rec,
        t: &TableDef,
        args: &mut [Value],
    ) -> Result<Value, Signal> {
        // The Record Link reads below are the platform's own: they use their results, whether or not the statement
        // `CopyLinks(..)` uses its (none) (Bank Account Ledger Entry.CopyLinks in every journal posting).
        let used = std::mem::replace(&mut self.ret_used, true);
        let r = self.record_links_inner(method, rec, t, args);
        self.ret_used = used;
        r
    }

    fn record_links_inner(
        &mut self,
        method: RecordOp,
        rec: &Rec,
        t: &TableDef,
        args: &mut [Value],
    ) -> Result<Value, Signal> {
        if rec.borrow().company.is_some() {
            return unsupported(format!("{method} on a record in another company (not pinned)"));
        }
        let Some(link_obj) = self.compiled_table(RECORD_LINK) else {
            return unsupported(format!("{method}: the Record Link table was not compiled"));
        };
        let link_def = self.engine.tables[link_obj]
            .clone()
            .expect("a compiled table has a schema");
        let pos = |id: u32| crate::platform::pos(&link_def, id).or_else(unsupported);
        let rid = self.record_op(RecordOp::RecordId, rec, &mut [])?;
        // A fresh Record Link record, filtered to the links of record `of`, and to `company` when
        // one is given.
        let linked = |s: &mut Session, of: &Value, company: Option<&str>| -> Result<Rec, Signal> {
            let Value::Record(link) = s.default_value(&RtType::Record(link_obj as u32, false)) else {
                unreachable!("a record type makes a record")
            };
            s.record_op(
                RecordOp::SetRange,
                &link,
                &mut [Value::Integer(pos(2)? as i32), of.clone()],
            )?;
            if let Some(c) = company {
                s.record_op(
                    RecordOp::SetRange,
                    &link,
                    &mut [Value::Integer(pos(12)? as i32), Value::Text(c.to_string().into())],
                )?;
            }
            Ok(link)
        };
        let has_link = |s: &mut Session, of: &Value| -> Result<bool, Signal> {
            let link = linked(s, of, None)?;
            Ok(!al_builtins::ops::truthy(&s.record_op(
                RecordOp::IsEmpty,
                &link,
                &mut [],
            )?)?)
        };
        // HasLinks and DeleteLinks look at the current company's rows of a per-company table and at
        // every row of another table (corpus:"Test Record Link Columns", `HasLinks_*`, `DeleteLinks_*`).
        let own_company = self.cx.company.clone();
        let per_company = links_per_company(t, rec);
        let scoped = per_company.then_some(&*own_company);
        if t.per_company && !per_company && (method == RecordOp::AddLink || has_link(self, &rid)?) {
            assume(Assumption::CrmOpenAndRecordReads);
        }
        match method {
            RecordOp::HasLinks => {
                let link = linked(self, &rid, scoped)?;
                let empty = self.record_op(RecordOp::IsEmpty, &link, &mut [])?;
                Ok(Value::Boolean(!al_builtins::ops::truthy(&empty)?))
            }
            RecordOp::DeleteLinks => {
                let link = linked(self, &rid, scoped)?;
                self.record_op(RecordOp::DeleteAll, &link, &mut [Value::Boolean(false)])?;
                Ok(Value::Null)
            }
            // DeleteLink compares the company with the session company even for a table that is not
            // per company, so it leaves the row AddLink wrote there (same file, `DeleteLink_*`).
            RecordOp::DeleteLink => {
                let id = args.first().cloned().unwrap_or(Value::Null);
                let link = linked(self, &rid, Some(&*own_company))?;
                self.record_op(RecordOp::SetRange, &link, &mut [Value::Integer(pos(1)? as i32), id])?;
                self.record_op(RecordOp::DeleteAll, &link, &mut [Value::Boolean(false)])?;
                Ok(Value::Null)
            }
            RecordOp::AddLink => {
                let text = |i: usize, max: usize| {
                    al_builtins::native::text_of(args.get(i).unwrap_or(&Value::Null))
                        .unwrap_or_default()
                        .chars()
                        .take(max)
                        .collect::<String>()
                };
                let (url, description) = (text(0, 2048), text(1, 250));
                let user = self.host.identity.user_id();
                let user = user.rsplit('\\').next().unwrap_or(&user).to_string();
                let created = crate::hostvalues::datetime_of_unix_millis(self.now_millis());
                let Value::Record(link) = self.default_value(&RtType::Record(link_obj as u32, false)) else {
                    unreachable!("a record type makes a record")
                };
                {
                    let mut l = link.borrow_mut();
                    set!(l.fields, &link_def, 2, rid);
                    set!(l.fields, &link_def, 3, Value::Text(url.into()));
                    set!(l.fields, &link_def, 7, Value::Text(description.into()));
                    set!(l.fields, &link_def, 10, created);
                    set!(l.fields, &link_def, 11, Value::Text(user.into()));
                    set!(
                        l.fields,
                        &link_def,
                        12,
                        Value::Text(if per_company {
                            own_company.clone().into()
                        } else {
                            String::new().into()
                        })
                    );
                }
                self.record_op(RecordOp::Insert, &link, &mut [Value::Boolean(false)])?;
                let id = link.borrow().fields[pos(1)?].clone();
                Ok(id)
            }
            RecordOp::CopyLinks => {
                let from = match args.first() {
                    Some(Value::Record(from)) => from.clone(),
                    Some(Value::Library(_, lib)) => match &*lib.borrow() {
                        al_builtins::value::LibraryValue::RecordRef(from) => {
                            // A RecordRef that took the mark of a by-value copy (al-runner issue 9112) refuses every
                            // method outside the allowlist of `by_value_ref_runs`, and CopyLinks is not on it.
                            Self::by_value_ref_runs("RecordRef", "CopyLinks", from)?;
                            from.clone()
                        }
                        other => return unsupported(format!("CopyLinks from {}", other.describe())),
                    },
                    other => return unsupported(format!("CopyLinks from {}", other.describe())),
                };
                self.crm_company_check(&from)?;
                let from_t = self.table(&from)?;
                let from_per_company = links_per_company(&from_t, &from);
                let from_scope = from_per_company.then_some(&*own_company);
                let from_rid = self.record_op(RecordOp::RecordId, &from, &mut [])?;
                if (t.per_company, from_t.per_company) != (per_company, from_per_company) && has_link(self, &from_rid)?
                {
                    assume(Assumption::CrmOpenAndRecordReads);
                }
                // Copying a record's links onto itself changes nothing
                // (corpus:"Test Record Link Table" `CopyLinks_SourceOntoItself_DoesNotDuplicateTheRows`).
                if al_builtins::ops::compare(&from_rid, &rid).is_ok_and(|o| o.is_eq()) {
                    return Ok(Value::Null);
                }
                let source = linked(self, &from_rid, from_scope)?;
                self.record_op(RecordOp::SetCurrentKey, &source, &mut [Value::Integer(pos(1)? as i32)])?;
                // Read the rows first, then write: the copies must not join the scan.
                let mut rows = Vec::new();
                if al_builtins::ops::truthy(&self.record_op(RecordOp::FindSet, &source, &mut [])?)? {
                    loop {
                        self.record_op(RecordOp::CalcFields, &source, &mut [Value::Integer(pos(9)? as i32)])?;
                        rows.push(source.borrow().fields.clone());
                        if !matches!(self.record_op(RecordOp::Next, &source, &mut [])?, Value::Integer(n) if n != 0) {
                            break;
                        }
                    }
                }
                for fields in rows {
                    let Value::Record(link) = self.default_value(&RtType::Record(link_obj as u32, false)) else {
                        unreachable!("a record type makes a record")
                    };
                    {
                        let mut l = link.borrow_mut();
                        for id in [3, 7, 8, 9, 10, 11, 13, 14] {
                            if let Some(at) = column(&link_def, id) {
                                l.fields[at] = fields[at].clone();
                            }
                        }
                        set!(l.fields, &link_def, 2, rid.clone());
                        // The copy belongs to the company of the target (same file,
                        // `CopyLinks_OntoAPerCompanyTable_WritesTheCompany`, `..._LeavesCompanyEmpty`).
                        set!(
                            l.fields,
                            &link_def,
                            12,
                            Value::Text(if per_company {
                                own_company.clone().into()
                            } else {
                                String::new().into()
                            })
                        );
                    }
                    self.record_op(RecordOp::Insert, &link, &mut [Value::Boolean(false)])?;
                }
                Ok(Value::Null)
            }
            other => unsupported(format!("Record.{other}")),
        }
    }
}
