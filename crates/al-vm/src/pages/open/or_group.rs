//! FilterGroup(-1) (the OR group) on a page's Rec (gap G5-21).
//!
//! FilterGroup(-1) on a page's Rec: dropped from a handed record before OnOpenPage, and after it (gap
//! G5-21). Entry points: `drop_handed_or_group`, `or_group_drop_pinned`, `cut_rec_after_onopenpage`.

use super::*;

impl Session {
    /// A record handed to the page with filters in FilterGroup(-1) (Page.Run(Id, Rec), SetTableView) reaches OnOpenPage
    /// without them; its marks and MarkedOnly stay (corpus:"LT Y50 OG Tests"/G521_PageRunRec_OrMarks
    /// G521_PageRunRec_OrMarks `open g0=Marked: Yes gm1=Marked: Yes`, corpus:"LT Y50 OG Tests"/G521_SetTableView_GroupMinus1Current_Lookup `open g0=
    /// gm1= n=5`: the page shows every row).
    pub(super) fn drop_handed_or_group(&mut self, st: &St, has_source: bool) {
        st.borrow_mut().or_group_handed.clear();
        if !has_source {
            return;
        }
        let rec = self.page_rec(st);
        let in_or_group = |f: &al_builtins::filter::FieldFilter| f.group == al_builtins::filter::OR_GROUP;
        let dropped = rec
            .borrow()
            .filters
            .iter()
            .filter(|f| in_or_group(f))
            .cloned()
            .collect();
        rec.borrow_mut().filters.retain(|f| !in_or_group(f));
        st.borrow_mut().or_group_handed = dropped;
    }

    /// `filter_stamps` of a page over an empty view (`empty_view_open.rs`): the handed record's one FilterGroup(-1) filter on a
    /// key field is copied too (corpus PR 1873 :1749 RunModal0_Empty_PkFgMinus1 `S.BVNo(ORD-X)`), although the page's Rec no
    /// longer holds it.
    pub(super) fn filter_stamps_with_handed_or_group(
        &mut self,
        st: &St,
    ) -> Result<(bool, Vec<(usize, Value)>), Signal> {
        let handed = st.borrow().or_group_handed.clone();
        let rec = self.page_rec(st);
        let kept = rec.borrow().filters.len();
        rec.borrow_mut().filters.extend(handed);
        let stamps = self.filter_stamps(st);
        // A field whose one filter is a SetFilter text range with two equal ends is not stamped (corpus PR 1873
        // EmptyLookupValidate.al:1789 RunModal0_Empty_PkSetFilterEqualRange `L.New(Quote//,below=Yes)`); next to another filter
        // of the field it keeps main's stamp (not measured).
        let typed_alone: Vec<usize> = {
            let r = rec.borrow();
            r.filters
                .iter()
                .filter(|f| {
                    f.equal_ends == Some(al_builtins::filter::EqualEnds::Text)
                        && r.filters.iter().filter(|g| g.field == f.field).count() == 1
                })
                .map(|f| f.field)
                .collect()
        };
        rec.borrow_mut().filters.truncate(kept);
        let (populate_all, mut stamped) = stamps?;
        stamped.retain(|(pos, _)| !typed_alone.contains(pos));
        Ok((populate_all, stamped))
    }

    /// A list handed a record on a stored row whose FilterGroup(-1) filters were dropped (`drop_handed_or_group`) opens on that
    /// row as a list opens on a row its OnOpenPage left Rec on (`open_on_rec_moved_by_onopenpage`): the row, the rows after it,
    /// the row again, the rows above it, the row twice more (corpus:"LT Y50 OG Tests"/G521_PageRunRec_OrMarks `R:4;R:2;R:1;R:4;R:4;C:4` on the marked
    /// rows 1, 2, 4; corpus:"LT Y50 OG Tests"/G521_SetTableView_GroupMinus1Current_Lookup run modally in lookup mode after SetRecord(2), `R:2;R:3;R:4;R:5;R:2;R:1;R:2;R:2;C:2`).
    pub(super) fn handed_or_group_list_on_row(&mut self, st: &St) -> Result<bool, Signal> {
        if !(!st.borrow().or_group_handed.is_empty() || st.borrow().lookup_held_row)
            || !self.is_list(st)
            || st.borrow().host.is_some()
        {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        Ok(self.stored_row(&rec)?.is_some())
    }

    /// Whether the FilterGroup(-1) filters OnOpenPage left may be dropped on a page whose code runs later: pinned with marks
    /// and MarkedOnly (the page shows the marked rows; later code reads `Marked: Yes` in every group and MarkedOnly true,
    /// corpus:"LT Y50 OG Tests"/G521_OnOpenPage_OrMarks_Walk, corpus:"LT Y50 OG Tests"/G521_OnOpenPage_OrMarks_Action _Action, corpus:"LT Y50 OG Tests"/G521_OnOpenPage_OrMarks_Empty _Empty), and without marks and MarkedOnly
    /// (every row shows, later code reads no filter, corpus:"LT Y50 OG Tests"/G521_OnOpenPage_OrOnly_LaterCode). MarkedOnly with no row marked is
    /// the empty page (corpus:"LT Y50 OG Tests"/G521_OnOpenPage_OrMarks_Empty). Marks without MarkedOnly are not pinned.
    pub(super) fn or_group_drop_pinned(&self, st: &St) -> bool {
        let rec = self.page_rec(st);
        let r = rec.borrow();
        r.marked_only || r.marks.is_empty()
    }

    /// After OnOpenPage: the FilterGroup(-1) filters it left go (`drop_or_group`), then a tree's cut (`apply_tree_cut`).
    pub(super) fn cut_rec_after_onopenpage(&mut self, st: &St, has_source: bool) -> Result<(), Signal> {
        if has_source {
            self.drop_or_group(st)?;
            self.apply_tree_cut(st)?;
        }
        Ok(())
    }
}
