//! Parts over the table of a part that saved its row before a host SetValue: what they read, when that is refused, and the
//! read such a part catches up with when its host closes.

use super::*;

impl Session {
    /// Part `child` saved a row just before a host SetValue: an unlinked ListPart of the host over the same table reads that
    /// row, twice for an inserted row and once for a modified one, then runs OnAfterGetCurrRecord with a blank xRec
    /// (corpus:"LT QI SP Tests"/QI_PartNewRow_ThenHostSetValue `U.AGR(D1/30000 x=D1/10000);U.AGR(D1/30000 x=D1/30000);
    /// U.AGCR(D1/30000 x=/0)`, corpus:"LT QI SP Tests"/QI_PartEditedRow_ThenHostSetValue `U.AGR(D1/10000 x=D1/10000);U.AGCR(D1/10000 x=/0)`, the row
    /// the unlinked part stood on). Its cursor stays on its own row: the next refresh or the host's Close reads it again (corpus:"LT QI SP Tests"/QI_PartNewRow_ThenHostSetValue,
    /// corpus:"LT QI SP Tests"/QI_PartNewRow_ThenHostSaveRecord). Any other sibling over that table is refused.
    pub(super) fn siblings_read_saved_row(&mut self, host: &St, child: &St, inserted: bool) -> Result<(), Signal> {
        let siblings = match self.siblings_of_saved_row(host, child, inserted)? {
            Ok(siblings) => siblings,
            Err(refusal) => return unsupported(refusal),
        };
        for sib in siblings {
            let srec = self.page_rec(&sib);
            let at = srec.borrow().fields.clone();
            let saved = self.page_rec(child).borrow().fields.clone();
            for _ in 0..if inserted { 2 } else { 1 } {
                srec.borrow_mut().fields = saved.clone();
                self.populate_current(&sib)?;
            }
            let blank = self.blank_fetch_xrec(&sib, true)?;
            sib.borrow_mut().agcr_xrec = Some(blank);
            self.page_trigger(&sib, "onaftergetcurrrecord", vec![])?;
            self.page_event(&sib, "onaftergetcurrrecordevent", None, None)?;
            if inserted {
                let mut s = sib.borrow_mut();
                s.shows_sibling_save = Some(at.into_vec());
                s.unpinned_state = Some(
                    "a part that shows a row another part saved, other than the row it stands on (what it reads next is not pinned)".into(),
                );
            } else {
                self.set_xrec(&sib);
            }
        }
        Ok(())
    }

    /// The siblings of part `child` that read the row it saves before a host SetValue, or why that save is refused.
    pub(super) fn siblings_of_saved_row(
        &mut self,
        host: &St,
        child: &St,
        inserted: bool,
    ) -> Result<Result<Vec<St>, &'static str>, Signal> {
        let mut readers = Vec::new();
        if !self.has_source(child) {
            return Ok(Ok(readers));
        }
        let saved = self.page_rec(child).borrow().fields.clone();
        let table = self.page_rec(child).borrow().table;
        let engine = self.engine();
        let page = page_of(&engine, host);
        let siblings: Vec<(usize, St)> = {
            let h = host.borrow();
            h.parts
                .iter()
                .chain(h.hidden_parts.iter())
                .filter(|(_, c)| !Rc::ptr_eq(c, child) && c.borrow().open)
                .cloned()
                .collect()
        };
        for (i, sib) in siblings {
            if !self.has_source(&sib) || self.page_rec(&sib).borrow().table != table {
                continue;
            }
            let o = sib.borrow().object as usize;
            let list_part =
                matches!(&self.engine.object_facts[o].page_type, Some(al_ir::PageType::Other(t)) if t == "listpart");
            let linked = page.controls[i]
                .part_link
                .as_ref()
                .is_some_and(|l| !l.entries.is_empty() || l.provider.is_some());
            let (cursor, draft, dirty, stale, hidden) = {
                let c = sib.borrow();
                let hidden = host.borrow().hidden_parts.iter().any(|(h, _)| *h == i);
                (c.cursor, c.draft, c.dirty, c.shows_sibling_save.is_some(), hidden)
            };
            if linked
                || !list_part
                || hidden
                || cursor != Cursor::Row
                || draft
                || dirty
                || stale
                || self.declares(&sib, "onfindrecord")
                || self.declares(&sib, "onnextrecord")
            {
                return Ok(Err(
                    "a part row saved before a host SetValue while another part over the same table is not an unlinked ListPart on a stored row (its reads are not pinned)",
                ));
            }
            let srec = self.page_rec(&sib);
            let tdef = self.table(&srec)?;
            let same_row = Self::same_key(&tdef.primary_key(&srec.borrow().fields), &tdef.primary_key(&saved));
            if inserted == same_row {
                return Ok(Err(
                    "a part row saved before a host SetValue that is a modified row other than the one an unlinked sibling part stands on (not pinned)",
                ));
            }
            readers.push(sib);
        }
        Ok(Ok(readers))
    }

    /// The host closes after it saved its row: an unlinked part that shows a row a sibling saved reads the row it stands on
    /// once (corpus:"LT QI SP Tests"/QI_PartNewRow_ThenHostSetValue `H.MOD(D1);T.HeadModify(D1);U.AGR(D1/10000 x=D1/30000)`). A close that saves no
    /// host row is refused.
    pub(super) fn stale_parts_read_at_close(&mut self, host: &St, host_saved: bool) -> Result<(), Signal> {
        let parts: Vec<St> = host.borrow().parts.iter().map(|(_, c)| c.clone()).collect();
        for part in parts {
            let Some(at) = part.borrow_mut().shows_sibling_save.take() else {
                continue;
            };
            part.borrow_mut().unpinned_state = None;
            if !host_saved {
                return unsupported(
                    "closing a host that saves nothing while a part shows a row another part saved (not pinned)",
                );
            }
            self.page_rec(&part).borrow_mut().fields = at.into();
            self.populate_current(&part)?;
        }
        Ok(())
    }
}
