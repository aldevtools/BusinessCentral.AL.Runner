//! The two-part half of `part_reload_on_write.rs`: a host with exactly two linked ListParts after a host field's validate wrote
//! the table of a part (runner issues 11049, 11038). Measured by the probe branch probe-part-reload-two-parts (no open probe pull request;
//! objects 99852-99887; local BC, identical values and logs on every supported major), served under assumption
//! `host-validate-two-parts-reload` until its pull request is pinned.
//!
//! Owner of: the measured shape of a two-part host (`measured_two_parts`, `two_part_visibility`), the reload of a SetValue
//! (`reload_two_parts`), and the reload a drilldown's `CurrPage.Update(false)` leaves (`defer_parts_after_drilldown`,
//! `sync_parts_after_update`, `run_deferred_part_pass`). A group is the part's triggers for one reload of its two rows
//! (`r B;r D;r B;r B;c B`), what `sync_part` logs for a part standing on its first row.
//!
//! The rule: during the SetValue each part whose source table the validate wrote (Insert, Modify, Delete, ModifyAll; Rename and Truncate keep main's path)
//! reloads once; a part over another table keeps its rows and runs nothing; a hidden second part reloads like a shown one
//! (matrix cells `<Host>_<S|T>_<V|H|S>_R*_W*`). A second part shown by a field's DrillDown that called `CurrPage.Update(false)`
//! reads its rows at the drilldown (one group of part 2), and both parts read once more at the first call on any part or at the
//! next host SetValue, before the SetValue's own reloads (`Card_S_S_Rnone_WA` setvalue log `P1;P2;P1;P2`, `Card_S_S_Rfirst_WA`
//! before log `P1;P2` and setvalue log `P1;P2`).
//!
//! Not served, main's path stays: a validate that asked `CurrPage.Update` or `CurrPage.SaveRecord` (not measured with two
//! parts), a host with a third part or a part over a view of other than two rows, a part standing on its second row, a Document
//! host with the same page in both parts when they declare the triggers (the probe cell DocSame logs 2 groups, the one-part probe's Doc1 to Doc3 log 3: not
//! settled), a ListPlus or Worksheet host with a hidden part, parts linked by other than one field of the host's key.
use super::part_reload_reads::{PartStmt, SetValueAsks};
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;

const TWO: Assumption = Assumption::HostValidateTwoPartsReload;

/// The pair of parts of a measured two-part host, in control order, with the source table object of each.
struct TwoParts {
    parts: [(usize, St); 2],
    tables: [u32; 2],
}

/// How the second part was visible: from the open on, never (`Visible = <variable>` false), or shown by a drilldown.
#[derive(Clone, Copy, PartialEq, Eq)]
enum SecondPart {
    Shown,
    NeverShown,
    ShownByDrilldown,
}

impl Session {
    /// The two parts of `host` when the host and its parts are a measured shape (see the file header), `None` otherwise.
    fn measured_two_parts(&mut self, host: &St) -> Result<Option<TwoParts>, Signal> {
        let mut all: Vec<(usize, St)> = {
            let h = host.borrow();
            h.parts.iter().chain(h.hidden_parts.iter()).cloned().collect()
        };
        all.sort_by_key(|(i, _)| *i);
        let [first, second] = all.as_slice() else {
            return Ok(None);
        };
        let (host_type, top_level) = {
            let h = host.borrow();
            (
                self.engine.object_facts[h.object as usize].page_type.clone(),
                h.host.is_none() && h.open,
            )
        };
        let document = host_type == Some(al_ir::PageType::Document);
        let measured_host = top_level
            && matches!(
                host_type,
                Some(
                    al_ir::PageType::Card
                        | al_ir::PageType::Document
                        | al_ir::PageType::ListPlus
                        | al_ir::PageType::Worksheet
                )
            );
        if !measured_host {
            return Ok(None);
        }
        let mut tables = [0u32; 2];
        for (at, (i, child)) in [first, second].into_iter().enumerate() {
            let Some(table) = self.listpart_shape(child)? else {
                return Ok(None);
            };
            tables[at] = table;
            // SubPageLink = <part field> = field(<host key>), no provider, no view (every probe part).
            let engine = self.engine();
            let linked = page_of(&engine, host).controls[*i].part_link.as_ref().is_some_and(|l| {
                l.provider.is_none() && l.view.is_none() && matches!(l.entries.as_slice(), [ir::LinkEntry::Field(..)])
            });
            if !linked || !self.on_first_of_two_rows(child)? {
                return Ok(None);
            }
        }
        let same_page = first.1.borrow().object == second.1.borrow().object;
        // The page triggers of a part: both OnAfterGetRecord and OnAfterGetCurrRecord (every probe part), or neither (a part
        // without triggers has none to count: the value rule holds in every cell and the reporter's cells pin the trigger-free
        // step). One of the two is not measured.
        let triggers =
            |s: &Self, c: &St| match (s.declares(c, "onaftergetrecord"), s.declares(c, "onaftergetcurrrecord")) {
                (a, b) if a == b => Some(a),
                _ => None,
            };
        let (t1, t2) = (triggers(self, &first.1), triggers(self, &second.1));
        // Document host with one page twice and the triggers: the two probes disagree on the count of groups (file header).
        let triggers_ok = t1.is_some() && t2.is_some() && !(document && same_page && t1 == Some(true));
        Ok(triggers_ok.then(|| TwoParts {
            parts: [first.clone(), second.clone()],
            tables,
        }))
    }

    /// The part stands on the first row of a view of exactly two rows (the probe's rows B and D).
    fn on_first_of_two_rows(&mut self, child: &St) -> Result<bool, Signal> {
        let rec = self.page_rec(child);
        let Some(stands) = self.stored_row(&rec)? else {
            return Ok(false);
        };
        let rows = self.view_rows(&rec, 3)?;
        let table = self.table(&rec)?;
        Ok(rows.len() == 2 && Self::same_key(&table.primary_key(&stands), &table.primary_key(&rows[0])))
    }

    /// The host types that measure all three ways of showing the second part.
    fn is_card_or_document(&self, host: &St) -> bool {
        matches!(
            self.engine.object_facts[host.borrow().object as usize].page_type,
            Some(al_ir::PageType::Card | al_ir::PageType::Document)
        )
    }

    /// How the second part of a measured pair is visible now, with the host type deciding which ways are measured (Card and
    /// Document: all three; ListPlus and Worksheet: both parts shown from the open on).
    fn two_part_visibility(&mut self, host: &St, two: &TwoParts) -> Result<Option<SecondPart>, Signal> {
        let [(i1, p1), (i2, p2)] = &two.parts;
        let (first_shown, second_shown) = (self.control_visible(host, *i1)?, self.control_visible(host, *i2)?);
        let (second_at_open, shown_by) = {
            let h = host.borrow();
            let at_open = h.parts.iter().any(|(_, c)| Rc::ptr_eq(c, p2));
            (at_open, h.part_pass.shown_by_drilldown)
        };
        let first_at_open = host.borrow().parts.iter().any(|(_, c)| Rc::ptr_eq(c, p1));
        let way = match (second_at_open, second_shown) {
            (true, true) => SecondPart::Shown,
            (false, false) => SecondPart::NeverShown,
            (false, true) if shown_by == Some(*i2) => SecondPart::ShownByDrilldown,
            _ => return Ok(None),
        };
        Ok(
            (first_at_open && first_shown && (self.is_card_or_document(host) || way == SecondPart::Shown))
                .then_some(way),
        )
    }

    /// After a SetValue of a control of top-level `host` validated without an error, `SaveRecord` and `Update`: the parts of a
    /// measured two-part host reload (see the file header). `true` when this rule served the SetValue.
    pub(super) fn reload_two_parts(
        &mut self,
        host: &St,
        stmts: &[PartStmt],
        update_asked: bool,
    ) -> Result<bool, Signal> {
        if update_asked {
            return Ok(false);
        }
        let asks = SetValueAsks {
            update: update_asked,
            saved_first: host.borrow().part_pass.saved_first,
        };
        let Some(two) = self.measured_two_parts(host)? else {
            return Ok(false);
        };
        let on_table = |t: u32| stmts.iter().filter(|s| s.table == t).collect::<Vec<_>>();
        if stmts.iter().all(|s| !two.tables.contains(&s.table)) || self.two_part_visibility(host, &two)?.is_none() {
            return Ok(false);
        }
        // Every written part is planned first: a part whose statements are not measured keeps main's path with its sibling.
        let mut reads = Vec::new();
        for ((i, child), table) in two.parts.iter().zip(two.tables) {
            let own = on_table(table);
            let read = if own.is_empty() {
                None
            } else {
                match self.plan_part_read(child, &own, asks)? {
                    Some(read) => Some(read),
                    None => return Ok(false),
                }
            };
            reads.push((*i, child.clone(), read));
        }
        assume(TWO);
        self.run_deferred_part_pass(host)?;
        for (i, child, read) in reads {
            match read {
                Some(read) => self.run_part_read(host, i, &child, read)?,
                None => child.borrow_mut().host_write_served = true,
            }
        }
        Ok(true)
    }

    /// A field DrillDown of top-level `host` that called `CurrPage.Update(false)` and showed the second part of a measured pair
    /// (Card or Document): the refresh that follows reads that part only (`sync_parts_after_update`).
    pub(super) fn defer_parts_after_drilldown(&mut self, host: &St, method: PageMethod) -> Result<(), Signal> {
        if method != PageMethod::DrillDown || !host.borrow().refresh.asked_by_update_false() {
            return Ok(());
        }
        let Some(two) = self.measured_two_parts(host)? else {
            return Ok(());
        };
        let [(_, p1), (i2, p2)] = &two.parts;
        let hidden_at_open = host.borrow().hidden_parts.iter().any(|(_, c)| Rc::ptr_eq(c, p2));
        let first_at_open = host.borrow().parts.iter().any(|(_, c)| Rc::ptr_eq(c, p1));
        if self.is_card_or_document(host)
            && hidden_at_open
            && first_at_open
            && host.borrow().part_pass.shown_by_drilldown.is_none()
            && self.control_visible(host, *i2)?
        {
            let mut h = host.borrow_mut();
            h.part_pass.shown_by_drilldown = Some(*i2);
            h.part_pass.armed = true;
        }
        Ok(())
    }

    /// The parts' read at the end of a host's refresh: the second part a drilldown showed alone, the others at once.
    pub(super) fn sync_parts_after_update(&mut self, host: &St) -> Result<(), Signal> {
        let shown = {
            let mut h = host.borrow_mut();
            let armed = std::mem::take(&mut h.part_pass.armed);
            h.part_pass.shown_by_drilldown.filter(|_| armed)
        };
        let Some(control) = shown else {
            return self.sync_parts(host);
        };
        let child = host
            .borrow()
            .hidden_parts
            .iter()
            .find(|(i, _)| *i == control)
            .map(|(_, c)| c.clone());
        let Some(child) = child else {
            return self.sync_parts(host);
        };
        assume(TWO);
        self.sync_part(host, control, &child)?;
        host.borrow_mut().part_pass.deferred = true;
        Ok(())
    }

    /// The reload an Update left: every part reads its rows once, at the first call on a part or the next host SetValue.
    pub(super) fn run_deferred_part_pass(&mut self, host: &St) -> Result<(), Signal> {
        if !host.borrow().part_pass.deferred {
            return Ok(());
        }
        assume(TWO);
        self.sync_parts(host)
    }
}
