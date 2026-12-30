//! AssistEdit on the primary-key control of an empty linked CardPart.
//!
//! Measured shape (pages/parts/TestCardPartAssistEditKey.al:11-38, fixtures TestCardPartAssistEditKey1Fixture*.al): a CardPart
//! with InsertAllowed = false, a stored source table keyed by one Code field, no OnAfterGetRecord or OnAfterGetCurrRecord, no
//! page extension and no subscriber, on a Document the test opened with OpenEdit (:52) linked by one `field(...)` entry on
//! that key; AssistEdit reads the filter's key in Rec before the row exists (:17-18). The part lands on the row
//! the trigger inserted only when Rec equals that stored row.
//!
//! OpenNew (corpus PRs 2105, 2374, 2428 and 3065, datatypes/testpage/opennew/TestOpenNewCardPartAssistEdit.al): the test
//! writes a positive Integer key then an uppercase Code link and immediately invokes the
//! empty part's key AssistEdit. Its row trigger and the extension's only copy fields to globals.
//! The three controls still display blank after insert. A later action uses the linked detail behind the blank display.

use super::*;
use al_builtins::filter::FilterExpr;
use al_builtins::page_op::{PageMethod, PageOp};

pub(super) struct LinkedAssistSeed {
    field: usize,
    key: Value,
    blank: Value,
    empty_fields: Option<Vec<Value>>,
}

impl Session {
    fn part_link_key(rec: &Rec, field: usize) -> Option<Value> {
        rec.borrow().filters.iter().find_map(|f| match &f.expr {
            FilterExpr::Range(Some(Value::Code(a)), Some(Value::Code(b)))
                if f.field == field && f.group == super::parts::LINK_GROUP && a == b && !a.is_empty() =>
            {
                Some(Value::Code(a.clone()))
            }
            _ => None,
        })
    }

    pub(super) fn seed_empty_card_part_assist_edit(
        &mut self,
        st: &St,
        control: usize,
        method: PageMethod,
    ) -> Result<Option<LinkedAssistSeed>, Signal> {
        if method != PageMethod::AssistEdit {
            return Ok(None);
        }
        let engine = self.engine();
        let Some((host, part)) = st.borrow().host.clone() else {
            return Ok(None);
        };
        let Some(host) = host.upgrade() else {
            return Ok(None);
        };
        if st.borrow().cursor != Cursor::None
            || st.borrow().draft
            || !self.has_source(st)
            || engine.object_facts[st.borrow().object as usize].page_type_lower() != "cardpart"
            || !effective_prop(&engine, st.borrow().object as usize, "InsertAllowed")?
                .is_some_and(|value| value.trim().eq_ignore_ascii_case("false"))
            || engine.object_facts[host.borrow().object as usize].page_type != Some(ir::PageType::Document)
        {
            return Ok(None);
        }
        let ir::Binding::Field(field) = page_of(&engine, st).controls[control].binding else {
            return Ok(None);
        };
        let Some(link) = &page_of(&engine, &host).controls[part].part_link else {
            return Ok(None);
        };
        let [ir::LinkEntry::Field(target, host_field)] = link.entries.as_slice() else {
            return Ok(None);
        };
        if link.provider.is_some() || link.view.is_some() || *target != field {
            return Ok(None);
        }
        let rec = self.page_rec(st);
        if rec.borrow().temporary || self.table(&rec)?.keys[0].as_slice() != [field] {
            return Ok(None);
        }
        let (key, blank) = {
            let r = rec.borrow();
            let Value::Code(blank) = &r.fields[field] else {
                return Ok(None);
            };
            if !blank.is_empty() {
                return Ok(None);
            }
            let Some(key) = Self::part_link_key(&rec, field) else {
                return Ok(None);
            };
            (key, Value::Code(blank.clone()))
        };
        let part_matches_open_new = !host.borrow().test_open_edit();
        if part_matches_open_new {
            if !self.saved_open_new_assist(&host, st, *host_field, control) {
                return Ok(None);
            }
            let header = self.page_rec(&host);
            if !Self::same_key(
                &header.borrow().fields[*host_field..=*host_field],
                std::slice::from_ref(&key),
            ) {
                return Ok(None);
            }
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::OpenNewDocumentLinkedAssistEdit);
        } else if !self.unextended_unsubscribed(st)
            || self.declares(st, "onaftergetrecord")
            || self.declares(st, "onaftergetcurrrecord")
        {
            return Ok(None);
        }
        let empty_fields = part_matches_open_new.then(|| rec.borrow().fields.to_vec());
        rec.borrow_mut().fields[field] = key.clone();
        Ok(Some(LinkedAssistSeed {
            field,
            key,
            blank,
            empty_fields,
        }))
    }

    pub(super) fn finish_empty_card_part_assist_edit(
        &mut self,
        st: &St,
        linked_key: Option<LinkedAssistSeed>,
        completed: bool,
    ) -> Result<(), Signal> {
        if !completed {
            st.borrow_mut().refresh.cancel();
        }
        let Some(LinkedAssistSeed {
            field,
            key,
            blank,
            empty_fields,
        }) = linked_key
        else {
            return Ok(());
        };
        let rec = self.page_rec(st);
        if st.borrow().cursor != Cursor::None
            || !Self::same_key(&rec.borrow().fields[field..=field], std::slice::from_ref(&key))
        {
            return Ok(());
        }
        // The pin returns the stored image. On the saved OpenNew path the stored SystemId also identifies the
        // returned row when its buffer differs. A trigger that left only the seeded key has no such identity.
        if completed
            && self.view_row_count(st)? == 1
            && let Some(stored) = self.stored_row(&rec)?
            && (if empty_fields.is_some() {
                self.linked_assist_returned_row(&rec, &stored)?
            } else {
                Self::same_but_unwritten_blobs(&rec.borrow().fields, &stored)
            })
        {
            if let Some(empty) = empty_fields {
                // Keep the display empty. Only the identity, not the inserted image, survives
                // for a later action on this part (corpus PR 2374, TestOpenNewCardPartAssistEdit.al).
                rec.borrow_mut().fields = empty.into();
                st.borrow_mut().inserted_assist_key = Some((field, key));
            } else {
                st.borrow_mut().cursor = Cursor::Row;
            }
            self.set_xrec_fields(st, stored);
        } else {
            rec.borrow_mut().fields[field] = blank;
        }
        Ok(())
    }
}

impl Session {
    fn linked_assist_returned_row(&self, rec: &Rec, stored: &[Value]) -> Result<bool, Signal> {
        let table = self.table(rec)?;
        let Some(id) = table.fields.iter().position(|f| f.id == 2_000_000_000) else {
            return Ok(false);
        };
        let row = rec.borrow();
        // Only Before Assist is overwritten after Rec := Detail. Check every other field, including
        // the non-null SystemId, before adopting the sole returned row.
        let Some(before) = table.fields.iter().position(|f| f.id == 2) else {
            return Ok(false);
        };
        Ok(matches!(&row.fields[id], Value::Guid(buffer) if *buffer != [0;16])
            && matches!(&row.fields[before], Value::Code(value) if value.as_str() == "LOCAL")
            && Self::same_but_unwritten_blobs(&row.fields[..before], &stored[..before])
            && Self::same_but_unwritten_blobs(&row.fields[before + 1..], &stored[before + 1..]))
    }
}

// TestOpenNewCardPartAssistEdit.al:9-138 (corpus PR 2105). Check the complete trigger
// bodies, the part's added field, and both tables. Slots are the linked object names.
const ASSIST_DOCUMENT: &[&str] = &[
    "PageType = Document",
    "SourceTable = \"«H»\"",
    "ApplicationArea = All",
    "group General in - {}",
    "field Id in General = Id {}",
    "field Detail Code in General = Detail Code {}",
    "part Detail in - page «P» link Code = field(Detail Code) {subpagelink=Code = field(\"Detail Code\"); updatepropagation=Both}",
];
const ASSIST_HEADER: &[&str] = &[
    "DataClassification = SystemMetadata",
    "field 1 \"Id\": Integer",
    "field 2 \"Detail Code\": Code[20]",
    "key \"Id\" {Clustered=true}",
];
const ASSIST_PART: &[&str] = &[
    "PageType = CardPart",
    "SourceTable = \"«D»\"",
    "ApplicationArea = All",
    "InsertAllowed = false",
    "DeleteAllowed = false",
    "group General in - {}",
    "field Code in General = Code {editable=false}",
    "  trigger onassistedit: var Detail: Record \"«D»\"; FilterGroup: Integer; DetailCode: Text; begin if (Rec.\"Code\" = '') then begin exit; end; FilterGroup := Rec.FilterGroup(); Rec.FilterGroup(4); DetailCode := Rec.GetFilter(field#0); Rec.FilterGroup(FilterGroup); Detail.\"Code\" := CopyStr(DetailCode, 1, 20); Detail.\"Before Assist\" := Rec.\"Code\"; Detail.\"Marker\" := 1; Detail.Insert(true); Rec := Detail; Rec.\"Before Assist\" := 'LOCAL'; end",
    "field Marker in General = Marker {}",
    "  trigger onassistedit: begin Rec.\"Marker\" := (Rec.\"Marker\" + 1); Rec.Modify(); CurrPage.Update(false); end",
    "field AssistInput in General = Before Assist {applicationarea=All}",
    "trigger onaftergetcurrrecord: begin DisplayMarker := Rec.\"Marker\"; end",
    "extension trigger onaftergetcurrrecord: begin LastCode := Rec.\"Code\"; end",
];
const ASSIST_DETAIL: &[&str] = &[
    "DataClassification = SystemMetadata",
    "field 1 \"Code\": Code[20]",
    "field 2 \"Before Assist\": Code[20]",
    "field 3 \"Marker\": Integer",
    "key \"Code\" {Clustered=true}",
];

/// Only the initial key AssistEdit depends on the order of the host writes.
#[derive(Clone, Copy, Debug)]
pub(crate) enum AssistWrites {
    First(usize),
    Pair(usize, usize),
    KeyAssist(usize, usize),
    Other,
}

#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub(crate) enum AssistPosition {
    #[default]
    Initial,
    EmptyFirst,
    Marker(i32),
    Positioned(i32),
    Away(i32),
    /// A key action showed its replacement row: the page holds the trigger's `LOCAL`,
    /// which the store does not have yet (corpus PR 3104).
    Shown,
    /// A move stored the shown values (corpus PR 3104).
    Saved,
}

/// The row a key action shows after it reinserted the deleted one.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
enum Replacement {
    Returned,
    Stored,
}

/// How a part answers a move, see `AssistPosition::part_move`.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
enum AssistMove {
    /// The page's own move runs.
    Walk,
    /// The values shown are stored first, then the page's own move runs.
    SaveThenWalk,
    /// The deleted row stays shown and the move answers true.
    KeepRow,
    /// The blank part comes to show its row and the move answers false.
    LandOnRow,
}

impl AssistPosition {
    /// After an empty First or a replacement that stays blank (corpus PRs 2428, 3065 and
    /// 3104). Neither erases the preceding Marker. `None` forgets the link: nothing measures these
    /// after a shown or saved row (a failed Marker on a shown row is refused before this, issue 12604).
    fn blank_after(self, otherwise: Self) -> Option<Self> {
        match self {
            Self::Marker(id) | Self::Positioned(id) => Some(Self::Marker(id)),
            Self::Away(_) => Some(self),
            Self::Initial | Self::EmptyFirst => Some(otherwise),
            Self::Shown | Self::Saved => None,
        }
    }

    fn after_marker(self) -> bool {
        !matches!(self, Self::Initial | Self::EmptyFirst)
    }

    /// The one table of moves on the part: how the part answers, and the position after it.
    /// `row`: the move finds the linked row; `blank`: the part shows no row. `None` forgets
    /// the link, which is main's answer for the next key action. Only measured pairs are
    /// here: corpus PRs 2428, 3065 and 3104.
    fn part_move(self, method: PageMethod, row: bool, blank: bool) -> Option<(AssistMove, Self)> {
        use AssistMove::{KeepRow, LandOnRow, SaveThenWalk, Walk};
        use PageMethod::{First, GoToKey, Last, Next};
        match (self, method, row) {
            (Self::Marker(id) | Self::Positioned(id), First | GoToKey, true) => Some((Walk, Self::Positioned(id))),
            (Self::Initial, First | GoToKey, true) => Some((Walk, self)),
            (Self::Initial, Next | Last, true) if blank => Some((LandOnRow, self)),
            (Self::Shown, First | GoToKey, true) => Some((SaveThenWalk, Self::Saved)),
            (Self::Shown, First, false) => Some((KeepRow, self)),
            (Self::Initial | Self::EmptyFirst | Self::Marker(_) | Self::Positioned(_), First, false) => {
                Some((Walk, self.blank_after(Self::EmptyFirst)?))
            }
            _ => None,
        }
    }

    /// What the key action that reinserts a deleted row shows, and the position after it:
    /// the row the trigger returned, the stored row, or nothing.
    fn after_replacement(self, on_row: bool) -> Option<(Replacement, Self)> {
        match self {
            Self::Shown => Some((Replacement::Returned, Self::Shown)),
            Self::Initial | Self::Positioned(_) if on_row => Some((Replacement::Returned, Self::Shown)),
            Self::Saved => Some((Replacement::Stored, Self::Initial)),
            _ => None,
        }
    }

    /// The same for a move of the host that goes to header `to`.
    fn after_host_move(self, method: PageMethod, found: bool, to: Option<i32>) -> Option<Self> {
        use PageMethod::{First, GoToKey, Next, Previous};
        match (self, method, found) {
            (Self::Initial, First | Next | Previous | GoToKey, true) | (Self::Initial, Next, false) => Some(self),
            (Self::Marker(id) | Self::Positioned(id), GoToKey, true) if to.is_some_and(|to| to != id) => {
                Some(Self::Away(id))
            }
            (Self::Away(id), GoToKey, true) if to == Some(id) => Some(Self::Positioned(id)),
            _ => None,
        }
    }
}

impl Session {
    /// Every move of a page holding the special link, or of a host of such a part.
    pub(super) fn assist_after_move(&self, st: &St, method: PageMethod, found: bool) {
        if !matches!(
            method,
            PageMethod::First
                | PageMethod::Last
                | PageMethod::Next
                | PageMethod::Previous
                | PageMethod::GoToRecord
                | PageMethod::GoToKey
                | PageMethod::FindFirstField
                | PageMethod::FindNextField
                | PageMethod::FindPreviousField
                | PageMethod::New
        ) {
            return;
        }
        let apply = |page: &mut PageState, next: Option<AssistPosition>| match next {
            Some(next) => page.assist_position = next,
            None => page.inserted_assist_key = None,
        };
        let mut part = st.borrow_mut();
        if part.inserted_assist_key.is_some() {
            let blank = part.cursor == Cursor::None;
            let next = part.assist_position.part_move(method, found, blank);
            apply(&mut part, next.map(|(_, position)| position));
        }
        drop(part);
        for (_, child) in &st.borrow().parts {
            let mut child = child.borrow_mut();
            if child.inserted_assist_key.is_none() {
                continue;
            }
            let to = match self.page_rec(st).borrow().fields.first() {
                Some(Value::Integer(id)) => Some(*id),
                _ => None,
            };
            let next = child.assist_position.after_host_move(method, found, to);
            apply(&mut child, next);
        }
    }

    /// The answer of a move on a part that holds the special link, when the page's own move
    /// does not give it (`AssistPosition::part_move`).
    pub(super) fn assist_part_move(
        &mut self,
        st: &St,
        method: PageMethod,
        args: &[Value],
    ) -> Result<Option<Value>, Signal> {
        use PageMethod::{First, GoToKey, Last, Next};
        if !matches!(method, First | Last | Next | GoToKey) {
            return Ok(None);
        }
        let (position, blank) = (st.borrow().assist_position, st.borrow().cursor == Cursor::None);
        let step = match self.linked_assist_key(st) {
            Some((_, key)) => {
                let goes_to_row = method != GoToKey
                    || matches!((args, &key), ([Value::Code(to) | Value::Text(to)], Value::Code(key)) if to.as_str() == key.as_str());
                let row = goes_to_row && self.view_row_count(st)? == 1;
                position.part_move(method, row, blank).map(|(step, _)| step)
            }
            None => None,
        };
        match step {
            None if position == AssistPosition::Shown => {
                // Not measured, or a test filter is set: the page's own move runs without the save, so
                // `assist_after_move` must not read it as a served one.
                st.borrow_mut().inserted_assist_key = None;
                Ok(None)
            }
            None | Some(AssistMove::Walk) => Ok(None),
            Some(AssistMove::SaveThenWalk) => {
                st.borrow_mut().dirty = true;
                Ok(None)
            }
            Some(AssistMove::KeepRow) => Ok(Some(Value::Boolean(true))),
            Some(AssistMove::LandOnRow) => {
                self.test_page_op(PageOp::TestPartFirst, st, &mut [])?;
                Ok(Some(Value::Boolean(false)))
            }
        }
    }

    /// The linked field and key of a part that still holds the special link.
    fn linked_assist_key(&self, st: &St) -> Option<(usize, Value)> {
        let state = st.borrow();
        let (field, key) = state.inserted_assist_key.clone()?;
        if !state.open || state.draft || state.dirty || !state.test_filters.is_empty() {
            return None;
        }
        let part_key = Self::part_link_key(&self.page_rec(st), field)?;
        Self::same_key(&[part_key], std::slice::from_ref(&key)).then_some((field, key))
    }

    /// The first key AssistEdit consumes the host writes.
    pub(super) fn end_assist_writes(
        &self,
        st: &St,
        call: Option<pinned_shape::TestCall>,
        target: Option<&ControlTarget>,
    ) {
        use pinned_shape::TestCall;
        let Some(call) = call else { return };
        let (root, part) = Self::tree_root(st);
        let mut state = root.borrow_mut();
        match (state.assist_writes, part, call) {
            (Some(AssistWrites::First(_)), None, TestCall::Write(_)) | (None | Some(AssistWrites::Other), _, _) => {}
            (Some(AssistWrites::Pair(first, second)), Some(_), TestCall::Other(PageMethod::AssistEdit))
                if let Some(ControlTarget::Control(idx)) = target
                    && self.control_field(st, *idx).is_some_and(|field| field.id == 1) =>
            {
                // The exact part below has only one control on field 1, its Code key.
                // Even a failed dispatch consumes this opportunity on the next page call.
                state.assist_writes = Some(AssistWrites::KeyAssist(first, second));
            }
            _ => state.assist_writes = Some(AssistWrites::Other),
        }
    }

    /// Corpus PR 2374, TestOpenNewCardPartAssistEdit.al:701-988. Host and part reads
    /// preserve the link. A duplicate reveals the stored row and keeps the same key.
    fn inserted_assist_key(&self, st: &St, control: usize, method: PageMethod) -> Option<(usize, Value, bool)> {
        if method != PageMethod::AssistEdit {
            return None;
        }
        let (field, key) = self.linked_assist_key(st)?;
        let rec = self.page_rec(st);
        let row = rec.borrow();
        match st.borrow().cursor {
            Cursor::None if matches!(&row.fields[field], Value::Code(code) if code.is_empty()) => {}
            Cursor::Row if Self::same_key(&row.fields[field..=field], std::slice::from_ref(&key)) => {}
            _ => return None,
        }
        match self.control_field(st, control)?.id {
            1 => Some((field, key, true)),
            3 => Some((field, key, false)),
            _ => None,
        }
    }

    pub(super) fn run_field_navigation_trigger(
        &mut self,
        st: &St,
        control: usize,
        method: PageMethod,
        owner: Option<usize>,
        routine: usize,
    ) -> Result<Value, Signal> {
        let Some((field, key, repeat_key)) = self.inserted_assist_key(st, control, method) else {
            return self.owner_routine(st, owner, routine).map(|_| Value::Null);
        };
        let rec = self.page_rec(st);
        // A marker action does not consume the link. Look up the current row on
        // every call so neither a Modify nor a Delete can leave a stale copy here.
        let Some(row) = self.view_rows(&rec, 1)?.pop() else {
            // Corpus PR 2428: a missing row clears the stale buffer, even when
            // an empty First already moved the cursor off it. Only a key retry
            // after positioning, a duplicate or a shown row displays the replacement.
            let on_row = st.borrow().cursor == Cursor::Row;
            let shows = repeat_key
                .then(|| st.borrow().assist_position.after_replacement(on_row))
                .flatten();
            let empty = self.initial_fields(self.table(&rec)?.object as usize);
            st.borrow_mut().cursor = Cursor::None;
            rec.borrow_mut().fields = empty.clone();
            let seed = LinkedAssistSeed {
                field,
                key: key.clone(),
                blank: empty[field].clone(),
                empty_fields: Some(empty.to_vec()),
            };
            rec.borrow_mut().fields[field] = key;
            let result = self.owner_routine(st, owner, routine);
            if let Some((replacement, position)) = shows
                && result.is_ok()
                && self.view_row_count(st)? == 1
                && let Some(stored) = self.stored_row(&rec)?
                && self.linked_assist_returned_row(&rec, &stored)?
            {
                st.borrow_mut().cursor = Cursor::Row;
                st.borrow_mut().assist_position = position;
                if replacement == Replacement::Stored {
                    rec.borrow_mut().fields = stored.clone().into();
                }
                self.set_xrec_fields(st, stored);
            } else {
                // On a shown row BC keeps the shown values after the failed Marker (corpus PR 3104) and then
                // answers the key action differently with Delete and DeleteAll, which the page cannot tell
                // apart. The blank part main's answer would leave is a value BC never shows.
                if !repeat_key
                    && st.borrow().assist_position == AssistPosition::Shown
                    && matches!(&result, Err(e) if !matches!(e, Signal::Unsupported(_)))
                {
                    return Err(Signal::Unsupported(
                        "a Marker action that fails on a deleted row the TestPage part still shows (issue 12604)"
                            .into(),
                    ));
                }
                if result.is_err() {
                    rec.borrow_mut().fields = empty;
                } else {
                    self.finish_empty_card_part_assist_edit(st, Some(seed), true)?;
                }
                let mut state = st.borrow_mut();
                match state.assist_position.blank_after(AssistPosition::Initial) {
                    Some(position) => state.assist_position = position,
                    None => state.inserted_assist_key = None,
                }
            }
            return result.map(|_| Value::Null);
        };
        rec.borrow_mut().fields = row.into();
        st.borrow_mut().cursor = Cursor::Row;
        let prior = st.borrow().assist_position;
        st.borrow_mut().assist_position = AssistPosition::Initial;
        if !repeat_key {
            self.owner_routine(st, owner, routine)?;
            let (host, _) = Self::tree_root(st);
            if let Some(Value::Integer(id)) = self.page_rec(&host).borrow().fields.first() {
                st.borrow_mut().assist_position = AssistPosition::Marker(*id);
            } else {
                st.borrow_mut().inserted_assist_key = None;
            }
            return Ok(Value::Null);
        }

        // The duplicate itself is measured in PR 2374, a further replacement after Marker is not.
        if prior.after_marker() {
            st.borrow_mut().inserted_assist_key = None;
        }
        // Only a key action on the stored row raises a duplicate inside the try call.
        let previous = std::mem::replace(&mut self.tx.immediate_errors, crate::state::ImmediateErrors::All);
        let result = self.owner_routine(st, owner, routine);
        self.tx.immediate_errors = previous;
        result.map(|_| Value::Null)
    }

    /// Check the argument before SetValue converts it to Code. PR 2374 covers the full Code[20]
    /// width, including a leading or lone hyphen. Filter expressions have a separate spelling.
    pub(super) fn assist_argument(st: &St, method: PageMethod, args: &[Value]) -> bool {
        if method != PageMethod::SetValue {
            return false;
        }
        match (st.borrow().assist_writes, args) {
            (None, [Value::Integer(id)]) => *id > 0,
            (Some(AssistWrites::First(_)), [Value::Code(code) | Value::Text(code)]) => {
                !code.is_empty() && code.len() <= 20 && code.bytes().all(|c| c.is_ascii_uppercase() || c == b'-')
            }
            _ => false,
        }
    }

    pub(super) fn note_assist_write(&self, st: &St, control: usize, success: bool) {
        let engine = self.engine();
        if st.borrow().mode != PageMode::New
            || !st.borrow().opened_by_test
            || engine.object_facts[st.borrow().object as usize].page_type != Some(ir::PageType::Document)
        {
            return;
        }
        let field = page_of(&engine, st)
            .controls
            .get(control)
            .and_then(|c| match c.binding {
                ir::Binding::Field(field) if success => Some(field),
                _ => None,
            });
        let mut state = st.borrow_mut();
        state.assist_writes = Some(match (state.assist_writes, field) {
            (None, Some(first)) => AssistWrites::First(first),
            (Some(AssistWrites::First(first)), Some(second)) => AssistWrites::Pair(first, second),
            _ => AssistWrites::Other,
        });
    }

    /// Corpus PR 2105, datatypes/testpage/opennew/TestOpenNewCardPartAssistEdit.al:146,166. The test
    /// writes the host key then its non-key link. Only the part key has the measured insert body.
    fn saved_open_new_assist(&self, host: &St, st: &St, host_field: usize, control: usize) -> bool {
        use pinned_body::{Names, object_code_reads_as, page_is, page_lines_with_field, page_table, table_is};
        let state = host.borrow();
        let Some(AssistWrites::KeyAssist(first, second)) = state.assist_writes else {
            return false;
        };
        if !state.open
            || !state.opened_by_test
            || state.mode != PageMode::New
            || !state.draft_from_open
            || state.modal
            || state.host.is_some()
            || state.cursor != Cursor::Row
            || state.draft
            || first == second
            || second != host_field
            || !state.errors.is_empty()
            || !state.trigger_errors.is_empty()
        {
            return false;
        }
        let engine = self.engine();
        let program = &engine.program;
        let object = state.object as usize;
        let detail = st.borrow().object as usize;
        let (Some(header), Some(row)) = (page_table(program, object), page_table(program, detail)) else {
            return false;
        };
        if !program.objects[header]
            .table
            .as_ref()
            .is_some_and(|t| t.keys[0].as_slice() == [first])
        {
            return false;
        }
        let page = page_of(&engine, st);
        let [ext] = page.extensions.as_slice() else {
            return false;
        };
        let app = program.objects[object].app;
        if self.of_microsoft_app(app)
            || [header, row, detail, *ext]
                .iter()
                .any(|i| program.objects[*i].app != app)
            || engine.events.any_subscriber_of(detail)
            || engine.events.any_subscriber_of(*ext)
            || program.objects[*ext].routines.len() != 1
            || !program.objects[*ext].properties.is_empty()
            || page
                .controls
                .iter()
                .any(|c| !c.ext_modifies.is_empty() || !c.ext_replaced.is_empty() || !c.caption_modifies.is_empty())
            || page
                .controls
                .get(control)
                .is_none_or(|c| c.owner.is_some() || c.trigger("onassistedit").is_none())
        {
            return false;
        }
        let Some(field) = page.controls.iter().position(|c| c.owner.is_some()) else {
            return false;
        };
        let (mut calls, mut names) = (Vec::new(), Names::default());
        let Some(body) = page_lines_with_field(program, detail, &mut calls, Some(field)) else {
            return false;
        };
        names.lines_are(&body, ASSIST_PART)
            && object_code_reads_as(program, detail, &["var DisplayMarker: Integer"], &mut calls, &mut names)
            && table_is(&engine, row, ASSIST_DETAIL, &mut calls, &mut names)
            && page_is(&engine, object, ASSIST_DOCUMENT, &mut calls, &mut names)
            && object_code_reads_as(program, object, &[], &mut calls, &mut names)
            && table_is(&engine, header, ASSIST_HEADER, &mut calls, &mut names)
            && calls.is_empty()
    }
}
