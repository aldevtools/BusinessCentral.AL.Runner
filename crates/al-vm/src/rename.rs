//! Rename propagation: renaming a primary key rewrites the fields of other tables whose
//! `TableRelation` points at the renamed row.
//!
//! Pinned by corpus:"Test Rename Propagation", corpus:"Test Rename Propagation Cond" and
//! corpus:"Test Rename Key Relation": a field follows the rename unless it has no relation or says
//! `ValidateTableRelation = false`; an `if` arm applies only to rows whose conditions hold, while
//! an `else` arm carries no condition at all; a `where()` on the related table limits which
//! renamed rows count; a referencing field inside the child's primary key re-keys the child, and
//! the child's own OnRename does not run.
//!
//! For a database record of another company ([`Session::renames_in_another_company`]) the order between the renamed
//! row and its `OnAfterRenameEvent` is: the table extensions' `OnAfterRename`, then the related rows, each with its
//! `OnAfterModifyEvent` or `OnAfterRenameEvent` (corpus PR 2687, codeunit "WB7 Rename Cascade Tests"). Every other
//! Rename rewrites the related rows first and raises no event for them.
//!
//! Rename propagation to related tables. Entry points: `rename_references`, `rename_related_rows_first`,
//! `ext_after_rename_then_related_rows`, `tables_a_rename_rewrites`, `events_a_rename_raises`.

use crate::records::{Rec, row_record};
use crate::rename_blank_key::changes_to_or_from_blank;
use crate::rename_short_field::RenameCall;
use crate::{RECORD_LINK, Session};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::{FieldFilter, FilterExpr};
use al_builtins::native::{Signal, unsupported};
use al_builtins::ops;
use al_builtins::value::{RtType, TableGlobals, Value};
use al_data::{RenameOutcome, Scan, Store, TableDef, WriteOutcome, position};
use al_ir as ir;
use std::cmp::Ordering;
use std::collections::BTreeSet;

/// A field (of table object `table`, at `pos`) whose relation arm `arm` points at the renamed table.
pub(crate) struct RenameRef {
    table: usize,
    pos: usize,
    arm: ir::RelationArm,
    /// The field's relation has this one arm.
    sole_arm: bool,
}

impl RenameRef {
    /// The referencing table object, the position of its field and the arm.
    pub(crate) fn parts(&self) -> (usize, usize, &ir::RelationArm) {
        (self.table, self.pos, &self.arm)
    }

    /// The field's relation has this one arm.
    pub(crate) fn sole_arm(&self) -> bool {
        self.sole_arm
    }

    /// The field of the renamed table `t` the arm relates to: the one it names, or the first primary key field.
    pub(crate) fn related_field(&self, t: &TableDef) -> usize {
        self.arm.field.unwrap_or(t.keys[0][0])
    }
}

/// A rename to another key whose related rows are still to be rewritten.
pub(crate) struct Cascade<'a> {
    pub refs: &'a References,
    /// The renamed row before and after.
    pub old: &'a [Value],
    pub new: &'a [Value],
    /// The company the renamed record names; none: the session's.
    pub switched: Option<String>,
    /// [`Session::renames_in_another_company`].
    pub other_company: bool,
    /// AL code called the statement form of Rename (read in the Rename arm before the triggers run).
    pub statement_from_al: bool,
}

/// A field (of table object `table`, of type `ty`) whose relation to the renamed table the runner cannot read, and why.
struct UnreadRef {
    table: u32,
    ty: RtType,
    why: String,
}

/// An arm that an earlier text of a relation has for the renamed table, while the runner cannot read the relation as a
/// whole and its last text does not name the table.
struct EarlierRef {
    arm: RenameRef,
    why: String,
}

/// Every relation to a renamed table (`Session::rename_references`). A rule that asks how many relations the table has
/// counts the unread ones too.
#[derive(Default)]
pub(crate) struct References {
    read: Vec<RenameRef>,
    unread: Vec<UnreadRef>,
    /// No rule that asks how many relations the table has counts these.
    earlier: Vec<EarlierRef>,
    /// The assumptions the relations rest on.
    assumes: Vec<Assumption>,
}

impl References {
    /// `renamed` and the tables with a relation to it.
    fn tables_with(&self, renamed: u32) -> Vec<u32> {
        let read = self.read.iter().map(|r| r.table as u32);
        let unread = self.unread.iter().map(|u| u.table);
        std::iter::once(renamed).chain(read).chain(unread).collect()
    }

    /// No field relates to the table.
    pub(crate) fn is_empty(&self) -> bool {
        self.read.is_empty() && self.unread.is_empty()
    }

    /// The one relation to the table, or `None` with none, with several and with an unread one.
    pub(crate) fn sole(&self) -> Option<&RenameRef> {
        match (self.read.as_slice(), self.unread.as_slice()) {
            ([r], []) => Some(r),
            _ => None,
        }
    }

    /// The relations the runner reads.
    pub(crate) fn read(&self) -> &[RenameRef] {
        &self.read
    }
}

/// Every relation arm that points at table object `table`, named `name`, and the fields whose relation to it cannot be read.
fn relations_to(program: &ir::Program, table: u32, name: &str) -> References {
    let name = name.to_lowercase();
    let mut refs = References::default();
    for (oi, o) in program.objects.heads().iter().enumerate() {
        let Some(schema) = &o.table else { continue };
        for (pos, f) in schema.fields.iter().enumerate() {
            if !f.relation {
                continue;
            }
            let unread = |why: String| UnreadRef {
                table: oi as u32,
                ty: f.ty.clone(),
                why,
            };
            // The arms with `Field = filter(x)` conditions are kept apart (`relation_runtime`); a rename follows them as
            // validation does (assumption rename-follows-filter-condition-arms).
            let arms = if f.relation_arms.is_empty() {
                &f.relation_runtime
            } else {
                &f.relation_arms
            };
            if arms.is_empty() {
                let why = || {
                    format!(
                        "{}.{} relates to it through a TableRelation shape that is not understood yet (TableRelation = {})",
                        o.name,
                        f.name,
                        relation_shape(f)
                    )
                };
                let mentions = f
                    .properties
                    .iter()
                    .any(|(k, v)| k.eq_ignore_ascii_case("TableRelation") && crate::recmeta::mentions_table(v, &name));
                if mentions {
                    refs.unread.push(unread(why()));
                } else if ir::FieldFacts::of(f).validate_relation {
                    let earlier = f.relation_by_text.iter().filter(|a| a.table == Some(table as usize));
                    refs.earlier
                        .extend(earlier.filter(|a| a.wheres.is_some()).map(|arm| EarlierRef {
                            arm: RenameRef {
                                table: oi,
                                pos,
                                arm: arm.clone(),
                                sole_arm: false,
                            },
                            why: why(),
                        }));
                }
                continue;
            }
            for arm in arms {
                match arm.table {
                    Some(a) if a == table as usize => {
                        if arm.wheres.is_none() {
                            refs.unread.push(unread(format!(
                                "the where() of {}.{}'s relation is not understood yet (TableRelation = {})",
                                o.name,
                                f.name,
                                relation_shape(f)
                            )));
                            continue;
                        }
                        refs.assumes.extend(&arm.assumes);
                        refs.read.push(RenameRef {
                            table: oi,
                            pos,
                            arm: arm.clone(),
                            sole_arm: arms.len() == 1,
                        });
                    }
                    // An arm whose target the workspace does not declare may still be this table
                    // through a name we could not resolve.
                    None if crate::recmeta::mentions_table(&arm.table_name, &name) => {
                        refs.unread.push(unread(format!(
                            "{}.{} relates to a table of the same name this workspace cannot resolve",
                            o.name, f.name
                        )));
                    }
                    _ => {}
                }
            }
        }
    }
    refs
}

/// The schema of the related table of `r`, when a Rename follows that relation: its field validates it.
fn followed_schema<'a>(program: &'a ir::Program, r: &RenameRef) -> Option<&'a ir::Table> {
    let schema = program.objects.heads()[r.table].table.as_ref()?;
    let follows = ir::FieldFacts::of(&schema.fields[r.pos]).validate_relation;
    follows.then_some(schema)
}

/// The tables whose rows the Rename of a row of table object `table` can rewrite ([`relations_to`], the fields that
/// [`Session::propagate_rename`] follows, and those whose relation the runner cannot read): for a static reach.
pub fn tables_a_rename_rewrites(program: &ir::Program, table: usize) -> BTreeSet<u32> {
    let objects = program.objects.heads();
    let refs = relations_to(program, table as u32, &objects[table].name);
    (refs.read.iter().chain(refs.earlier.iter().map(|e| &e.arm)))
        .filter(|r| followed_schema(program, r).is_some())
        .map(|r| r.table as u32)
        .chain(refs.unread.iter().map(|u| u.table))
        .collect()
}

/// Whether a Rename in another company raises the events of the related rows in `program`: it compiles the Record Link
/// table ([`Session::renames_in_another_company`]).
fn raises_related_row_events(program: &ir::Program) -> bool {
    program.objects.table(RECORD_LINK).is_some()
}

/// The events of a related row that follows a rename, before and after its write: of a rename when the relation field is
/// in the row's primary key, else of a modify.
fn related_row_events(in_key: bool) -> (&'static str, &'static str) {
    if in_key {
        ("onbeforerenameevent", "onafterrenameevent")
    } else {
        ("onbeforemodifyevent", "onaftermodifyevent")
    }
}

/// The events the Rename of a row of table object `table` raises when the record names another company, as related table
/// and event ([`Session::follow_rows`]): for a static reach. In the session company it raises none.
pub fn events_a_rename_raises(program: &ir::Program, table: usize) -> BTreeSet<(u32, &'static str)> {
    if !raises_related_row_events(program) {
        return BTreeSet::new();
    }
    let objects = program.objects.heads();
    let refs = relations_to(program, table as u32, &objects[table].name);
    (refs.read.iter())
        .filter_map(|r| {
            let schema = followed_schema(program, r)?;
            let in_key = schema.keys.first().is_some_and(|k| k.contains(&r.pos));
            Some((r.table as u32, related_row_events(in_key).1))
        })
        .collect()
}

/// The field's TableRelation as written: the text of each declaration and `modify()`.
fn relation_shape(f: &ir::Field) -> String {
    if !f.relation_texts.is_empty() {
        return f.relation_texts.join(" / ");
    }
    f.properties
        .iter()
        .find(|(k, _)| k.eq_ignore_ascii_case("TableRelation"))
        .map_or_else(String::new, |(_, v)| v.clone())
}

impl Session {
    /// Refuses the rename of a row of `t` from `old` to `new` where the outcome depends on what an unread relation says.
    /// It does not when the field's table holds no row (nothing follows; corpus:"LT Y65 Rename Const Relation"/Y65_Rename_Reporter_Item
    /// renames Item while "MD RelTwo XA Host", which holds such fields, is empty) and neither error that the declared
    /// relation raises without a row can come: the one of a key that changes to or from blank (`rename_blank_key.rs`) and
    /// the one of a key that does not convert to the field (`rename_short_field.rs`). Asked before the triggers and again
    /// before the rows follow, as a trigger can insert a row or change the key.
    pub(crate) fn refuse_unread_references(
        &self,
        t: &TableDef,
        refs: &References,
        old: &[Value],
        new: &[Value],
    ) -> Result<(), Signal> {
        let changed = |k: &&usize| ops::compare(&old[**k], &new[**k]).ok() != Some(Ordering::Equal);
        // Which key field an unread relation targets is not known, so each one that changes counts.
        let changed: Vec<usize> = t.keys[0].iter().filter(changed).copied().collect();
        for u in &refs.unread {
            let converts = |v: &Value| ops::convert(v.clone(), &u.ty).is_ok();
            let matters = if self.store.has_rows(u.table) {
                "its table holds rows"
            } else if changed.iter().any(|&k| changes_to_or_from_blank(t, k, old, new)) {
                "the key changes to or from a blank or zero value"
            } else if !changed.iter().all(|&k| converts(&old[k]) && converts(&new[k])) {
                "the old or new key value does not convert to that field"
            } else {
                continue;
            };
            return unsupported(format!("Rename of {}: {}, and {matters}", t.name, u.why));
        }
        Ok(())
    }

    /// Refuses the rename of a row of `t` when a row holds the old value and an arm of an earlier relation text applies to
    /// it (`rows_that_follow`): which rows follow a rename through mixed texts is not measured, and the row would stay as
    /// it is without a word (al-runner issue 11752). No other rename is refused. An arm the runner cannot evaluate shows
    /// no such row. Asked only once the row is renamed, so a rename that fails keeps its error.
    fn refuse_earlier_references(
        &self,
        switched: Option<&str>,
        t: &TableDef,
        refs: &References,
        old: &[Value],
        new: &[Value],
    ) -> Result<(), Signal> {
        for EarlierRef { arm: r, why } in &refs.earlier {
            let Some(child) = self.engine.tables[r.table].clone() else {
                continue;
            };
            let rel = r.related_field(t);
            if rename_equal(&old[rel], &new[rel])? {
                continue;
            }
            let Ok(held) = ops::convert(old[rel].clone(), &child.fields[r.pos].ty) else {
                continue;
            };
            // The rename of a row that every company shares reaches the rows of every company, as in `propagate_rename`.
            let companies = if !t.per_company && child.per_company {
                self.store.companies_with_rows(child.object)
            } else {
                vec![switched.unwrap_or(&self.cx.company).to_string()]
            };
            for company in companies {
                let cx = al_data::AccessContext {
                    company: company.as_str().into(),
                    user: self.cx.user.clone(),
                };
                // The reading marks no assumption: a rename that goes on does not rest on it.
                let (follows, _) = al_builtins::assumptions::with_marks_apart(|| -> Result<bool, Signal> {
                    Ok(self.arm_takes_renamed_row(t, &r.arm, None, new)?
                        && !self.rows_that_follow(&cx, t, &child, r, held.clone(), new)?.is_empty())
                });
                if follows.unwrap_or(false) {
                    return unsupported(format!(
                        "Rename of {}: {why}, and a row holds the old key value",
                        t.name
                    ));
                }
            }
        }
        Ok(())
    }

    /// Whether the renamed row, now `new`, passes the constants and filters of the arm's where() on the related table (the
    /// `field()` links are per referencing row: `rows_that_follow`). With `old`, a primary key field of a measured type
    /// is read against the row before the rename, however its condition is spelled (`reads_row_before`), and a literal
    /// reading (`where_literal`) replaces the filter text there and on another field the rename leaves unchanged.
    pub(crate) fn arm_takes_renamed_row(
        &self,
        t: &TableDef,
        arm: &ir::RelationArm,
        old: Option<&[Value]>,
        new: &[Value],
    ) -> Result<bool, Signal> {
        let mut takes = true;
        for w in arm.wheres.iter().flatten() {
            if let ir::RelationWhere::Value {
                related, text, literal, ..
            } = w
            {
                let row = match old {
                    Some(old) if reads_row_before(t, *related) => old,
                    _ => new,
                };
                let literal = match old {
                    // A key field is read as it was; another field only where the rename leaves it as it was.
                    Some(old) if t.keys[0].contains(related) || rename_equal(&old[*related], &new[*related])? => {
                        self.where_literal(t, *related, text, literal.as_deref())
                    }
                    _ => None,
                };
                let expr = match literal {
                    Some(expr) => expr,
                    None => self
                        .parse_filter_text(text, &t.fields[*related].ty)
                        .map_err(|e| Signal::unsupported(format!("where() of a relation: {e}")))?,
                };
                // A value the filter cannot compare does not count as failing it (hard rule 4; issue 6924).
                if let Some(e) = expr.compare_error(&row[*related]) {
                    return Err(rename_refusal(e));
                }
                takes &= expr.matches(&row[*related])?;
            }
        }
        Ok(takes)
    }

    /// The rows of `child` whose field holds `old_value` and to which the arm of `r` applies, read before any is rewritten.
    pub(crate) fn rows_that_follow(
        &self,
        cx: &al_data::AccessContext,
        t: &TableDef,
        child: &TableDef,
        r: &RenameRef,
        old_value: Value,
        new: &[Value],
    ) -> Result<Vec<Vec<Value>>, Signal> {
        let schema = self.engine.program.objects[r.table].table.as_ref().expect("table");
        let filters = [FieldFilter {
            equal_ends: None,
            lang: al_builtins::filter::filter_language(),
            field: r.pos,
            expr: FilterExpr::Eq(old_value),
            group: 0,
        }];
        let mut rows = Vec::new();
        let mut after: Option<Vec<Value>> = None;
        loop {
            let next = self
                .store
                .next(
                    cx,
                    child,
                    &Scan {
                        key: 0,
                        filters: &filters,
                        ascending: true,
                        after: after.as_deref(),
                    },
                )
                .map_err(|e| Signal::unsupported(format!("{e}")))?;
            let Some(row) = next else { break };
            after = Some(position(child, 0, &row));
            // A `Field = filter(<> X)` condition is pinned (corpus:"LT TR Arms"/Rename_FollowsOnlyTheArmsThatApply: the
            // rows the filter takes follow the rename, the others stay); any other filter form is the assumption. Only a
            // row that holds the old key asks the filter, so only then does the Rename rest on it.
            if r.arm.conditions.iter().any(|c| c.filter && !single_not_equal(&c.value)) {
                assume(Assumption::RenameFollowsFilterConditionArms);
            }
            if self.arm_applies_to(t, child, &schema.fields, r, &row, new)? {
                rows.push(row);
            }
        }
        Ok(rows)
    }

    /// Whether the arm of `r` applies to `row`: an `if` arm applies to rows whose conditions hold (a condition on a
    /// FlowFilter field is not evaluated), and the `field()` links of its where() must match the renamed row.
    fn arm_applies_to(
        &self,
        t: &TableDef,
        child: &TableDef,
        fields: &[ir::Field],
        r: &RenameRef,
        row: &[Value],
        new: &[Value],
    ) -> Result<bool, Signal> {
        for c in &r.arm.conditions {
            if ir::FieldFacts::of(&fields[c.field]).class == ir::FieldClass::FlowFilter {
                continue;
            }
            let quotes = crate::relations::quote_value_shape(&fields[r.pos], r.pos, c);
            if !self.relation_cond_holds(child, &fields[r.pos].name, c, &row[c.field], quotes)? {
                return Ok(false);
            }
        }
        let mut linked = true;
        for w in r.arm.wheres.iter().flatten() {
            if let ir::RelationWhere::Field { related, own } = w {
                let want = ops::convert(row[*own].clone(), &t.fields[*related].ty)?;
                linked &= rename_equal(&new[*related], &want)?;
            }
        }
        Ok(linked)
    }

    /// The relations to table `t` ([`relations_to`]), with the assumptions they rest on.
    pub(crate) fn rename_references(&self, t: &TableDef) -> Result<References, Signal> {
        let refs = relations_to(&self.engine.program, t.object, &t.name);
        refs.assumes.iter().for_each(|a| assume(*a));
        Ok(refs)
    }

    /// Whether a `Rename` of `rec` rewrites the related rows as corpus PR 2687 ("WB7 Rename Cascade Tests") measured: after
    /// the extensions' `OnAfterRename`, with their events and links. Only for a database record of another company, in a
    /// program that compiles the Record Link table. Every other Rename rewrites them first, with no event of theirs.
    pub(crate) fn renames_in_another_company(&self, rec: &Rec) -> bool {
        let r = rec.borrow();
        r.company.is_some() && !r.temporary && raises_related_row_events(&self.engine.program)
    }

    /// The related rows of a Rename from `old` to `new`, read before the view comes back: they are those of the company
    /// the record names now.
    pub(crate) fn cascade_of<'a>(
        &self,
        rec: &Rec,
        refs: &'a References,
        (old, new): (&'a [Value], &'a [Value]),
        statement_from_al: bool,
    ) -> Cascade<'a> {
        Cascade {
            refs,
            old,
            new,
            switched: rec.borrow().company.clone(),
            other_company: self.renames_in_another_company(rec),
            statement_from_al,
        }
    }

    /// Rewrites the related rows of a Rename that is not [`Self::renames_in_another_company`]; gives back the other one.
    pub(crate) fn rename_related_rows_first<'a>(
        &mut self,
        rec: &Rec,
        t: &TableDef,
        cascade: Option<Cascade<'a>>,
    ) -> Result<Option<Cascade<'a>>, Signal> {
        match cascade {
            Some(cascade) if !cascade.other_company => {
                self.propagate_rename(rec, t, cascade)?;
                Ok(None)
            }
            later => Ok(later),
        }
    }

    /// The table extensions' `OnAfterRename`, then the related rows still to be rewritten: the trigger finds them holding
    /// the old value (corpus PR 2687, "WB7 Rename Cascade Tests": `Triggers_*`, `ExtOnAfterRename_Stored_*`). What a
    /// trigger that writes the renamed table or a related one leaves is not measured, and refused there.
    pub(crate) fn ext_after_rename_then_related_rows(
        &mut self,
        rec: &Rec,
        t: &TableDef,
        xrec: &Rec,
        cascade: Option<Cascade>,
    ) -> Result<(), Signal> {
        let Some(cascade) = cascade else {
            return self.run_ext_trigger(t, "OnAfterRename", rec, Some(xrec));
        };
        if !cascade.refs.is_empty() && !self.ext_triggers(t, "OnAfterRename").is_empty() {
            assume(Assumption::RenameExtAfterRunsBeforeRelatedRows);
        }
        let watched = cascade.refs.tables_with(t.object);
        let writes = self.tx.write_counts.of_tables(&watched);
        // Compared before the trigger's own error is returned: a trigger that writes and then raises is refused too.
        let ran = self.run_ext_trigger(t, "OnAfterRename", rec, Some(xrec));
        if self.tx.write_counts.of_tables(&watched) != writes {
            return unsupported(format!(
                "Rename of {} in another company: an extension's OnAfterRename wrote the renamed table or a related one (not pinned)",
                t.name
            ));
        }
        ran?;
        self.propagate_rename(rec, t, cascade)
    }

    /// Rewrites every row that refers to the renamed one.
    fn propagate_rename(&mut self, rec: &Rec, t: &TableDef, cascade: Cascade) -> Result<(), Signal> {
        let Cascade {
            refs,
            old,
            new,
            switched,
            other_company,
            statement_from_al,
        } = cascade;
        self.refuse_unread_references(t, refs, old, new)?;
        self.refuse_earlier_references(switched.as_deref(), t, refs, old, new)?;
        for r in refs.read() {
            let Some(child) = self.engine.tables[r.table].clone() else {
                continue;
            };
            let own = self.cx_in(switched.as_deref(), false, &child)?;
            // The rename of a row of a table that is not per company reaches the referencing rows of every company
            // (assumption `rename-shared-row-walks-every-company`, corpus PR 2687; the file header of
            // corpus:"Test Company Rename Cascade" for the Company table). The record's company is walked first. Only
            // for a record of another company: from the session company such a rename is refused.
            let mut others = Vec::new();
            if !t.per_company && child.per_company {
                others = self.store.companies_with_rows(child.object);
                others.retain(|c| !c.eq_ignore_ascii_case(&own.company));
                others.sort();
            }
            if !others.is_empty() {
                if !other_company {
                    return unsupported(holds_other_companies(t, &child));
                }
                assume(Assumption::RenameSharedRowWalksEveryCompany);
            }
            if !self.engine.field_facts[r.table][r.pos].validate_relation {
                continue;
            }
            let rel = r.related_field(t);
            if rename_equal(&old[rel], &new[rel])? {
                continue;
            }
            let (takes, by_filter) = self.rename_arm_takes(t, &r.arm, old, new)?;
            if by_filter != Some(takes) {
                let companies = std::iter::once(&*own.company).chain(others.iter().map(String::as_str));
                self.mark_literal_rename(t, &child, r, companies, &old[rel], new);
            }
            let ty = &child.fields[r.pos].ty;
            let converted = (ops::convert(old[rel].clone(), ty), ops::convert(new[rel].clone(), ty));
            // A key that does not convert, where the filter reading takes the arm, keeps that reading's answer below.
            if !takes && (by_filter != Some(true) || matches!(converted, (Ok(_), Ok(_)))) {
                continue;
            }
            let (old_value, new_value) = match converted {
                (Ok(o), Ok(n)) => (o, n),
                (old_value, new_value) => {
                    // Only the reading of the row before takes the arm: what a key that does not convert does there is
                    // not measured, and the rows stay, in every company.
                    if by_filter == Some(false) {
                        continue;
                    }
                    // What the other companies' rows do with a key that does not convert is not measured.
                    if !others.is_empty() {
                        return unsupported(holds_other_companies(t, &child));
                    }
                    // Owned by `rename_short_field.rs`: a measured skip, the measured error, or a refusal.
                    let call = RenameCall {
                        rec,
                        old,
                        new,
                        old_converts: old_value.is_ok(),
                        new_converts: new_value.is_ok(),
                        statement_from_al,
                    };
                    self.rename_unconvertible_reference(&own, t, &child, r, &call)?;
                    continue;
                }
            };
            let others = others
                .into_iter()
                .map(|c| self.cx_in((c != *self.cx.company).then_some(c.as_str()), false, &child))
                .collect::<Result<Vec<_>, _>>()?;
            for cx in std::iter::once(own).chain(others) {
                let values = (old_value.clone(), new_value.clone());
                self.follow_rows(&cx, t, &child, r, values, (new, other_company))?;
            }
        }
        Ok(())
    }

    /// Rewrites the rows of `child` in the company of `cx` that hold `old_value` and follow the rename to `new`; in
    /// another company, raises each one's table event after its write and moves the links of a re-keyed one.
    fn follow_rows(
        &mut self,
        cx: &al_data::AccessContext,
        t: &TableDef,
        child: &TableDef,
        r: &RenameRef,
        (old_value, new_value): (Value, Value),
        (new, other_company): (&[Value], bool),
    ) -> Result<(), Signal> {
        // The company of a row as a record variable holds it: none for the session's.
        let company = (cx.company != self.cx.company).then(|| cx.company.to_string());
        let in_key = child.keys[0].contains(&r.pos);
        let (before, after_event) = related_row_events(in_key);
        let raises = other_company && self.listened(child, after_event, None)?;
        // The Before events are not measured and are not raised: a subscriber of one flags the pass too.
        let flagged = raises || other_company && self.listened(child, before, None)?;
        for mut row in self.rows_that_follow(cx, t, child, r, old_value.clone(), new)? {
            // A subscriber of an earlier row may have written or removed this one.
            if raises {
                let held = self
                    .store
                    .get(cx, child, &child.primary_key(&row))
                    .map_err(|e| Signal::unsupported(format!("{e}")))?;
                match held {
                    Some(held) if rename_equal(&held[r.pos], &old_value)? => row = held,
                    _ => continue,
                }
            }
            if flagged {
                assume(Assumption::RenameRaisesRelatedRowEvents);
            }
            let old_pk = child.primary_key(&row);
            let mut changed = row.clone();
            changed[r.pos] = new_value.clone();
            let mut mark = None;
            if let Some(i) = child.fields.iter().position(|f| f.id == 2_000_000_005) {
                self.next_row_version += 1;
                mark = Some(self.writes.write());
                // A row version of the database the open transaction's Inserts and Modifies do not account for
                // (`Session::last_used_row_version`).
                self.tx.open.row_versions.handed_out += 1;
                self.tx.open.row_versions.last = self.next_row_version;
                if let Value::BigInteger(stored) = row[i] {
                    self.note_followed_row_kept(child.object, &company, (stored, self.next_row_version));
                }
                changed[i] = Value::BigInteger(self.next_row_version);
            }
            self.stamp_row_modified(child, &mut changed);
            let changed = self.stored_view(child, &changed);
            // The write gives the related row the stamp's write mark (`row_writes.rs`).
            self.store.mark_next_write(mark);
            let after = self.cap_row_copy(&changed);
            let written = (raises || in_key).then(|| changed.clone());
            let done = if in_key {
                match self
                    .store
                    .rename(cx, child, &old_pk, changed)
                    .map_err(|e| Signal::unsupported(format!("{e}")))?
                {
                    RenameOutcome::Renamed => true,
                    RenameOutcome::NotFound => true,
                    RenameOutcome::AlreadyExists => false,
                }
            } else {
                matches!(
                    self.store
                        .modify(cx, child, changed)
                        .map_err(|e| Signal::unsupported(format!("{e}")))?,
                    WriteOutcome::Done | WriteOutcome::NotFound
                )
            };
            if !done {
                return unsupported(format!(
                    "Rename of {}: re-keying a related row of {} collides with an existing row (not pinned)",
                    t.name, child.name
                ));
            }
            self.cap_related_row(child, &row, after, in_key);
            let Some(written) = written else { continue };
            if in_key && other_company {
                let of = child.per_company.then(|| cx.company.to_string());
                self.move_followed_row_links(child, r.table, (&row, &written), of)?;
            }
            if raises {
                // On a rename xRec has the old key; on a modify it has what Rec has.
                let xrec = if in_key { row } else { written.clone() };
                self.related_row_event(child, r.table, after_event, &company, (written, xrec))?;
            }
        }
        Ok(())
    }

    /// Raises `event` of the related table `child` (object `table`) for the rewritten row, RunTrigger false; the table's
    /// own triggers do not run (corpus PR 2687, "WB7 Rename Cascade Tests": `Triggers_*`).
    fn related_row_event(
        &mut self,
        child: &TableDef,
        table: usize,
        event: &str,
        company: &Option<String>,
        (mut row, mut xrow): (Vec<Value>, Vec<Value>),
    ) -> Result<(), Signal> {
        // Rec and xRec hold their Blobs as two records read from the database do, not yet loaded: `Length` is the stored
        // size, a stream reads empty until `CalcFields`, and a write to one does not show in the other
        // (corpus-pr2687:"WB7 Rename Cascade Tests" Blob_*).
        self.database_row_blobs(child, &mut row);
        self.database_row_blobs(child, &mut xrow);
        let Value::Record(blank) = self.default_value(&RtType::Record(table as u32, false)) else {
            unreachable!("a record type makes a record")
        };
        blank.borrow_mut().company = company.clone();
        let rec = row_record(child, &blank, row, &TableGlobals::new_shared());
        let xrec = Self::xrec_handle(&rec, xrow);
        self.table_event(child, event, &rec, Some(&xrec), false, None)
    }
}

fn holds_other_companies(t: &TableDef, child: &TableDef) -> String {
    format!(
        "Rename of {}: {} holds rows in another company, which the rename must also walk (not modelled)",
        t.name, child.name
    )
}

/// Whether a `filter(...)` condition's text is one `<> value` (no `&`, `|`, range or wildcard).
fn single_not_equal(v: &al_ir::Const) -> bool {
    match v {
        al_ir::Const::Text(t) => t.trim().strip_prefix("<>").is_some_and(|rest| {
            !rest.trim().is_empty() && !rest.contains(['&', '|', '.', '<', '>', '=', '*', '?', '@', '(', ')'])
        }),
        _ => false,
    }
}

/// Whether a where() condition on field `pos` of the renamed table reads the row before the rename: a primary key field
/// of a type that was measured (corpus PR 3255 and corpus PR 3283). A Date or another key type is not.
fn reads_row_before(t: &TableDef, pos: usize) -> bool {
    use al_builtins::value::RtType::{Boolean, Code, Enum, Integer, Option, Text};
    t.keys[0].contains(&pos)
        && matches!(
            t.fields[pos].ty,
            Code(_) | Text(_) | Option(_) | Enum(_) | Integer | Boolean
        )
}

/// Whether two values of a relation are equal; a comparison that cannot be answered is refused, never counted as "differ"
/// (hard rule 4; issue 6924).
fn rename_equal(a: &Value, b: &Value) -> Result<bool, Signal> {
    ops::compare(a, b).map(|o| o == Ordering::Equal).map_err(rename_refusal)
}

fn rename_refusal(e: Signal) -> Signal {
    // A refusal keeps its key behind the prefix (ADR-071).
    let why: al_builtins::refusal::Refusal = match e {
        Signal::Unsupported(why) => why,
        Signal::Error(e) => e.message.into(),
        _ => "the comparison did not give an order".into(),
    };
    Signal::Unsupported(why.map_reason(|why| format!("a rename cannot evaluate a TableRelation condition: {why}")))
}
