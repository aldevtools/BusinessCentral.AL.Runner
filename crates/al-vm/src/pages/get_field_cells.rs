//! The `TestPage.GetField` / `TestPart.GetField` shapes the corpus pins one by one (al-runner issue 10807). Each gate admits
//! what its cell has and nothing next to it; every other shape stays with `get_field.rs` and `cue_value.rs`, which refuse it.
//! Every page, part page and extension of a cell belongs to the app of the calling code.
//! Entry points: `owner_cell` (by `get_field_by_id`), `role_center_cue_cell` (by `get_field_by_id` and `cue_value_shown`) and
//! `part_id_read` (by `by_id_call`).

use super::*;
use al_builtins::page_op::PageMethod;

/// What an id gives that is no id of a field, a part or a group the page itself declares ([`Session::owner_cell`]).
pub(super) enum OwnerCell {
    NotFound,
    /// The actionref with this control index: a field whose Value is empty.
    ActionRef(usize),
}

/// Whether control `c` states `ApplicationArea = All` itself.
fn area_all(c: &ir::Control) -> bool {
    matches!(c.prop("applicationarea"), Some(ir::PropVal::Lit(v)) if v.trim().eq_ignore_ascii_case("All"))
}

/// Whether `c` states nothing but an ApplicationArea and no page extension modifies it.
fn plain(c: &ir::Control) -> bool {
    c.props.iter().all(|(k, _)| k == "applicationarea") && c.ext_modifies.is_empty()
}

/// Whether the test opened page `st` with OpenView, still as it opened, and it stands on a row.
fn viewed_on_row(st: &St) -> bool {
    let s = st.borrow();
    s.test_open_view() && s.still_as_opened() && s.cursor == Cursor::Row
}

/// The same with OpenEdit.
fn edited_on_row(st: &St) -> bool {
    let s = st.borrow();
    s.test_open_edit() && s.still_as_opened() && s.cursor == Cursor::Row
}

impl Session {
    /// The page type of `st`, lower case.
    fn page_type_name(&self, st: &St) -> String {
        self.engine().object_facts[st.borrow().object as usize]
            .page_type_lower()
            .to_string()
    }

    /// Whether object `object` belongs to the app of the code that runs, as every object of the cells does.
    fn in_calling_app(&self, object: usize) -> bool {
        let objects = &self.engine.program.objects;
        self.frames
            .last()
            .is_some_and(|&f| objects[f].app == objects[object].app)
    }

    /// Whether no page extension extends the page of `st`, as in the RoleCenter cells.
    fn unextended(&self, st: &St) -> bool {
        page_of(&self.engine(), st).extensions.is_empty()
    }

    /// Whether exactly one page extension extends the page of `st` and it belongs to the app of the code that runs, as in the
    /// other cells. Another number, or an extension of another app, is not measured.
    fn one_own_extension(&self, st: &St) -> bool {
        matches!(page_of(&self.engine(), st).extensions[..], [ext] if self.in_calling_app(ext))
    }

    /// What `GetField(id)` on `st` gives where the owner of the id is pinned:
    /// - on a Worksheet opened with OpenEdit that stands on a row (corpus:"LT GFI Owner Tests"/Worksheet_GetFieldExtensionActionIds): an actionref by
    ///   the id of the object that declares it (`extref`, `ownref`) is a field whose Value is empty; an extension's actionref by
    ///   the base page's id (`extrefbase`) and an extension's action by the extension's id (`extact`) are not found;
    /// - on the CardPart a Card opened with OpenEdit that stands on a row shows (corpus:"LT GFI Owner Tests"/CardPartOfHost_GetFieldHostExtensionFieldIds):
    ///   a field an extension adds to the Card, by the extension's id (`ext`) or the Card's (`base`), is not found;
    /// - on a RoleCenter opened with OpenView (corpus:"LT GFI Owner Tests"/RoleCenter_GetFieldPartExtensionFieldIds): a field an
    ///   extension adds to the CardPart it shows, by the extension's id (`ext`) or the part page's (`base`), is not found.
    ///
    /// `None` for every other id and page.
    pub(super) fn owner_cell(&self, st: &St, id: i32) -> Result<Option<OwnerCell>, Signal> {
        let kind = self.page_type_name(st);
        let host = (st.borrow().host.as_ref()).and_then(|(h, idx)| Some((h.upgrade()?, *idx)));
        match host {
            None if kind == "worksheet" && edited_on_row(st) => self.worksheet_action_cell(st, id),
            None if kind == "rolecenter" && st.borrow().test_open_view() && st.borrow().still_as_opened() => {
                if !self.in_calling_app(st.borrow().object as usize)
                    || !self.unextended(st)
                    || self.page_source_table(st).is_some()
                {
                    return Ok(None);
                }
                let parts: Vec<(usize, St)> = st.borrow().parts.iter().map(|(i, p)| (*i, p.clone())).collect();
                for (idx, part) in &parts {
                    if self.page_type_name(part) == "cardpart"
                        && self.own_plain_part(st, *idx, false)
                        && self.adds_field_with_id(part, id)?
                    {
                        return Ok(Some(OwnerCell::NotFound));
                    }
                }
                Ok(None)
            }
            Some((host, idx))
                if kind == "cardpart"
                    && self.page_type_name(&host) == "card"
                    && edited_on_row(&host)
                    && self.in_calling_app(st.borrow().object as usize)
                    && self.one_own_extension(st)
                    && self.own_plain_part(&host, idx, true)
                    && self.adds_field_with_id(&host, id)? =>
            {
                Ok(Some(OwnerCell::NotFound))
            }
            _ => Ok(None),
        }
    }

    /// Whether part control `idx` of `page` is as in the cells of [`Self::owner_cell`]: declared by the page itself (not by a
    /// page extension), directly in the content area, `ApplicationArea = All` and nothing else stated but, when `linked`, a
    /// SubPageLink of one `field(..)`.
    fn own_plain_part(&self, page: &St, idx: usize, linked: bool) -> bool {
        let engine = self.engine();
        let c = &page_of(&engine, page).controls[idx];
        let link = match &c.part_link {
            Some(l) if linked => {
                matches!(l.entries[..], [ir::LinkEntry::Field(..)]) && l.view.is_none() && l.provider.is_none()
            }
            _ => !linked && c.part_unlinked(),
        };
        let stated = (c.props.iter()).all(|(k, _)| k == "applicationarea" || (linked && k == "subpagelink"));
        c.owner.is_none()
            && c.parent.is_none()
            && !c.factbox
            && area_all(c)
            && stated
            && c.ext_modifies.is_empty()
            && link
    }

    /// Whether `id` is the id, by the extension or by the page, of a field with `ApplicationArea = All` that a page extension
    /// adds to page `st` as the cells do: bound to a field of Rec, directly in a plain group, nothing else stated.
    fn adds_field_with_id(&self, st: &St, id: i32) -> Result<bool, Signal> {
        if !self.one_own_extension(st) {
            return Ok(false);
        }
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let page = page_of(&engine, st);
        for c in &page.controls {
            let Some(ext) = c.owner else { continue };
            let in_plain_group = c.parent.map(|p| &page.controls[p]).is_some_and(|g| {
                g.kind == ir::ControlKind::Group
                    && !g.fixed_or_grid
                    && g.parent.is_none()
                    && g.owner.is_none()
                    && g.props.is_empty()
                    && g.ext_modifies.is_empty()
            });
            if c.kind != ir::ControlKind::Field
                || !matches!(c.binding, ir::Binding::Field(_))
                || !in_plain_group
                || !area_all(c)
                || !plain(c)
            {
                continue;
            }
            let id = i64::from(id);
            if control_id(self.object_id_of(ext as u32)?, &c.name) == id
                || control_id(self.object_id_of(object as u32)?, &c.name) == id
            {
                return Ok(self.in_calling_app(object) && self.in_calling_app(ext));
            }
        }
        Ok(false)
    }

    /// The Worksheet cells of [`Self::owner_cell`]. Their actions have an empty OnAction and state `ApplicationArea = All`; their
    /// actionrefs stand directly in `area(Promoted)`, state nothing, and name an action of the object that declares them.
    fn worksheet_action_cell(&self, st: &St, id: i32) -> Result<Option<OwnerCell>, Signal> {
        if !self.one_own_extension(st) {
            return Ok(None);
        }
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let page = page_of(&engine, st);
        let cell_action = |c: &ir::Control| {
            c.kind == ir::ControlKind::Action
                && c.action_ref.is_none()
                && c.run_object.is_none()
                && c.trigger("onaction").is_some()
                && c.parent.is_none()
                && area_all(c)
                && plain(c)
        };
        for (idx, c) in page.controls.iter().enumerate() {
            if c.kind != ir::ControlKind::Action {
                continue;
            }
            let declaring = c.owner.unwrap_or(object);
            let by_declaring = control_id(self.object_id_of(declaring as u32)?, &c.name) == i64::from(id);
            let by_page = control_id(self.object_id_of(object as u32)?, &c.name) == i64::from(id);
            if !by_declaring && !by_page {
                continue;
            }
            let shape = match &c.action_ref {
                Some(ir::ActionRef::Target(t)) => {
                    let target = &page.controls[*t];
                    c.parent.is_none()
                        && c.props.is_empty()
                        && c.ext_modifies.is_empty()
                        && target.owner == c.owner
                        && cell_action(target)
                }
                Some(ir::ActionRef::Unresolved(_)) => false,
                // The page's own action is `get_field_by_id`'s.
                None => c.owner.is_some() && by_declaring && cell_action(c),
            };
            if !shape || self.off_page(st, idx) || !self.in_calling_app(object) || !self.in_calling_app(declaring) {
                return Ok(None);
            }
            return Ok(Some(if c.action_ref.is_some() && by_declaring {
                OwnerCell::ActionRef(idx)
            } else {
                OwnerCell::NotFound
            }));
        }
        Ok(None)
    }

    /// Whether control `idx` is a field BC does not find on a RoleCenter, by its name and by its id: the page's own field control
    /// in a cuegroup, on a RoleCenter opened with OpenView that stands on a row, bound to a Text field of Rec (`TextWord`) or, in
    /// a cuegroup with `CuegroupLayout = Wide`, to an Integer one (`WideIntValue`;
    /// corpus:"LT GFI Tests"/CueTypesRoleCenter_ValueByNameAndById). Only Value() is measured.
    pub(super) fn role_center_cue_cell(&self, st: &St, idx: usize) -> Result<bool, Signal> {
        if !viewed_on_row(st)
            || self.page_type_name(st) != "rolecenter"
            || !self.unextended(st)
            || !self.in_cue_group(st, idx)
        {
            return Ok(false);
        }
        let engine = self.engine();
        let page = page_of(&engine, st);
        let c = &page.controls[idx];
        let ir::Binding::Field(field) = c.binding else {
            return Ok(false);
        };
        // The cuegroup stands directly in the content area and states nothing but its layout.
        let group = c.parent.map(|p| &page.controls[p]).is_some_and(|g| {
            g.kind == ir::ControlKind::CueGroup
                && g.parent.is_none()
                && g.owner.is_none()
                && g.ext_modifies.is_empty()
                && g.props.iter().all(|(k, _)| k == "cuegrouplayout")
        });
        if c.kind != ir::ControlKind::Field
            || c.owner.is_some()
            || !plain(c)
            || !group
            || self.off_page(st, idx)
            || !self.in_calling_app(st.borrow().object as usize)
        {
            return Ok(false);
        }
        let table = self.table(&self.page_rec(st))?;
        let ty = table.fields.get(field).map(|f| &f.ty);
        Ok(match self.in_wide_cue_group(st, idx) {
            false => matches!(ty, Some(RtType::Text(_))),
            true => matches!(ty, Some(RtType::Integer)),
        })
    }

    /// `Caption` and `Visible` of what GetField gives for the id of part control `idx` of `st`: the part page's name and Yes
    /// (corpus:"LT GFI Tests"/Card_PartIdCaptionAndVisible), on a Card with one page extension, opened with OpenView, that stands on a row, for a part the
    /// page itself declares in the content area that states no property, whose page is a ListPart without a caption of its own. `None` for every other
    /// shape and call.
    pub(super) fn part_id_read(&self, st: &St, idx: usize, m: PageMethod) -> Option<Value> {
        if !viewed_on_row(st) || self.page_type_name(st) != "card" || !self.one_own_extension(st) {
            return None;
        }
        let engine = self.engine();
        let c = &page_of(&engine, st).controls[idx];
        let bare = c.kind == ir::ControlKind::Part
            && c.owner.is_none()
            && c.parent.is_none()
            && !c.factbox
            && c.props.is_empty()
            && c.ext_modifies.is_empty()
            && c.part_unlinked();
        let part_page = c.part_page.filter(|_| bare)?;
        let part = &engine.program.objects[part_page];
        let captioned = part.properties.iter().any(|(k, _)| {
            ["Caption", "CaptionML", "DataCaptionExpression", "DataCaptionFields"]
                .iter()
                .any(|p| k.eq_ignore_ascii_case(p))
        });
        let set_by_code = st
            .borrow()
            .parts
            .iter()
            .any(|(i, p)| *i == idx && p.borrow().caption.is_some());
        if engine.object_facts[part_page].page_type_lower() != "listpart"
            || captioned
            || set_by_code
            || part.page.as_ref().is_none_or(|p| !p.extensions.is_empty())
            || !self.in_calling_app(st.borrow().object as usize)
            || !self.in_calling_app(part_page)
        {
            return None;
        }
        match m {
            PageMethod::Caption => {
                let translated = self.translated_read_refusal(part_page, || "the caption of a part".to_string());
                translated.is_none().then(|| Value::Text(part.name.clone().into()))
            }
            PageMethod::Visible => Some(Value::Boolean(true)),
            _ => None,
        }
    }
}
