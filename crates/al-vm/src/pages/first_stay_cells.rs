//! The pages, tables and stored rows of the cells of probe testpage/parts/FirstStayParts.al (corpus pull request 2005,
//! merged, not pinned yet; al-runner issue 10448) that `host_moves_quiet_parts.rs` and `open_new_parts.rs` serve (and the
//! First `first_last_stays.rs` serves between their moves), line for
//! line as `pinned_body.rs` renders them (al-runner PR 10684 review: a rule that checks names or a subset also runs on pages
//! the cells do not show). The hosts are "TP FSP List Host", "TP FSP Card Host", "TP FSP Doc Host", "TP FSP ListPlus Host"
//! and "TP FSP Wks Host" (FirstStayPartsPages.al:127-439) over ALT Parent. Their parts are "TP FSP Info Part" with its one
//! subscriber "TP FSP Info Sub", "TP FSP Linked Part" over ALT Child and "TP FSP Free Part" (:14-125, :726). The log
//! codeunit is "TP FSP Log" (:698), and the rows are those `Seed(3)` stores (FirstStayParts.al:107). Any other page, table
//! or row keeps main's answer.
//!
//! Name slots: `«T»` the host's table, `«C»` the linked part's, `«U»` the free part's, `«I»`, `«K»` and `«F»` the part
//! pages, and `«L»` the log codeunit. Entry points: `Session::cells_host`, `Session::cells_part` and `Session::cells_rows`,
//! with `cells_call_served` (the served calls a later call of a cell requires) and `Session::gate_read` (a gate's read).

use super::pinned_body::{
    Callees, Names, callees_with_calls_are, object_code_reads_as, page_is, page_reads_as, page_table, stored_table_is,
    subscribers_are,
};
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::value::RtType;

/// A host of the cells (`Session::cells_host`).
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(super) enum CellsHost {
    List,
    Card,
    Document,
    ListPlus,
    Worksheet,
}

/// A part of the cells' hosts (`Session::cells_part`), by its control.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(super) enum CellsPart {
    /// "TP FSP Info Part": a CardPart over no table.
    Info,
    /// "TP FSP Linked Part": a ListPart over ALT Child linked by the host's Entry No.
    Linked,
    /// "TP FSP Free Part": a ListPart over ALT Universal without a link.
    Free,
}

const HEAD: [&str; 3] = ["SourceTable = \"«T»\"", "ApplicationArea = All", "UsageCategory = None"];

const ROWS: [&str; 3] = [
    "repeater Rows in - {}",
    "field ParentNo in Rows = Entry No. {applicationarea=All}",
    "field ParentCode in Rows = Code {applicationarea=All}",
];

const GENERAL: [&str; 3] = [
    "group General in - {}",
    "field ParentNo in General = Entry No. {applicationarea=All}",
    "field ParentCode in General = Code {applicationarea=All}",
];

/// The three parts as FactBoxes, on the List and Worksheet hosts.
const FACTBOXES: [&str; 3] = [
    "factbox part Info in - page «I» {applicationarea=All}",
    "factbox part Linked in - page «K» link Parent Entry No. = field(Entry No.) {applicationarea=All; subpagelink=\"Parent \
     Entry No.\" = field(\"Entry No.\")}",
    "factbox part Free in - page «F» {applicationarea=All}",
];

/// The two sourced parts in Content and the FactBox, on the Card, Document and ListPlus hosts.
const CONTENT_PARTS: [&str; 3] = [
    "part Linked in - page «K» link Parent Entry No. = field(Entry No.) {applicationarea=All; subpagelink=\"Parent Entry \
     No.\" = field(\"Entry No.\")}",
    "part Free in - page «F» {applicationarea=All}",
    "factbox part Info in - page «I» {applicationarea=All}",
];

/// The Update action of the List and Card hosts.
const UPDATE: [&str; 3] = [
    "action Upd in - {applicationarea=All; caption='Update'}",
    "  trigger onaction: begin CurrPage.Update(false); end",
    "area Processing: Upd",
];

const HOST_TRIGGERS: [&str; 2] = [
    "trigger onaftergetrecord: begin Log.Add(('H.AGR' + Format(Rec.\"Entry No.\"))); end",
    "trigger onaftergetcurrrecord: begin Log.Add(('H.AGCR' + Format(Rec.\"Entry No.\"))); end",
];

/// The code of every page of the cells but the Info part.
const LOG_VAR: &[&str] = &["var Log: Codeunit \"«L»\""];

/// "TP FSP Info Part" (FirstStayPartsPages.al:14).
const INFO_PART: [&str; 7] = [
    "PageType = CardPart",
    "Editable = false",
    "ApplicationArea = All",
    "UsageCategory = None",
    "field InfoText in - = var InfoText: Text {applicationarea=All; caption='Info Text'}",
    "trigger onaftergetrecord: begin Log.Add('S.AGR'); end",
    "trigger onaftergetcurrrecord: begin Log.Add('S.AGCR'); end",
];

const INFO_CODE: &[&str] = &["var Log: Codeunit \"«L»\"", "var InfoText: Text"];

/// The body of "TP FSP Info Sub" (FirstStayPartsPages.al:726), on the Info part's OnAfterGetCurrRecordEvent.
const INFO_SUB: &str = "var Log: Codeunit \"«L»\"; begin Log.Add('S.Sub'); end";

/// "TP FSP Linked Part" (FirstStayPartsPages.al:49).
const LINKED_PART: [&str; 10] = [
    "PageType = ListPart",
    "SourceTable = \"«C»\"",
    "Editable = false",
    "ApplicationArea = All",
    "UsageCategory = None",
    "repeater Rows in - {}",
    "field ChildNo in Rows = Entry No. {applicationarea=All}",
    "field ChildCode in Rows = Code {applicationarea=All}",
    "trigger onaftergetrecord: begin Log.Add(('L.AGR' + Format(Rec.\"Entry No.\"))); end",
    "trigger onaftergetcurrrecord: begin Log.Add(('L.AGCR' + Format(Rec.\"Entry No.\"))); end",
];

/// "TP FSP Free Part" (FirstStayPartsPages.al:90).
const FREE_PART: [&str; 9] = [
    "PageType = ListPart",
    "SourceTable = \"«U»\"",
    "Editable = false",
    "ApplicationArea = All",
    "UsageCategory = None",
    "repeater Rows in - {}",
    "field FreeNo in Rows = Entry No. {applicationarea=All}",
    "trigger onaftergetrecord: begin Log.Add(('U.AGR' + Format(Rec.\"Entry No.\"))); end",
    "trigger onaftergetcurrrecord: begin Log.Add(('U.AGCR' + Format(Rec.\"Entry No.\"))); end",
];

/// "TP FSP Log" (FirstStayPartsPages.al:698) and the one procedure of it the pages call.
const LOG_CODE: &[&str] = &[
    "SingleInstance = true",
    "var Entries: Text",
    "procedure Reset(): begin Entries := ''; end",
    "procedure Add(Entry: Text): begin Entries := (Entries + (Entry + ';')); end",
    "procedure Take(): Text: var Result: Text; begin Result := Entries; Entries := ''; exit(Result); end",
];
const LOG_ADD: &str = "\"«L»\".Add: begin Entries := (Entries + (Entry + ';')); end";

/// ALT Parent (ALTParentChild.al:1), its FlowFields left out: the pages show none and call no CalcFields.
const PARENT: &[&str] = &[
    "DataClassification = SystemMetadata",
    "field 1 \"Entry No.\": Integer",
    "field 2 \"Code\": Code[20]",
    "key \"Entry No.\" {Clustered=true}",
];

/// ALT Child (ALTParentChild.al:44).
const CHILD: &[&str] = &[
    "DataClassification = SystemMetadata",
    "field 1 \"Entry No.\": Integer",
    "field 2 \"Parent Entry No.\": Integer",
    "field 3 \"Code\": Code[20]",
    "field 4 \"Amount\": Decimal",
    "key \"Entry No.\" {Clustered=true}",
];

/// The rows `Seed(3)` stores (FirstStayParts.al:107): parents 1 to 3, each with children 10 * parent + 1 and + 2, and the
/// free rows 1 and 2.
const PARENTS: i32 = 3;
const FREE_ROWS: [i32; 2] = [1, 2];

/// The host's lines and its parts in control order.
fn host_lines(host: CellsHost) -> (Vec<&'static str>, [CellsPart; 3]) {
    use CellsPart::{Free, Info, Linked};
    let (page_type, rows, parts, action, order) = match host {
        CellsHost::List => ("PageType = List", &ROWS, &FACTBOXES, true, [Info, Linked, Free]),
        CellsHost::Worksheet => ("PageType = Worksheet", &ROWS, &FACTBOXES, false, [Info, Linked, Free]),
        CellsHost::Card => ("PageType = Card", &GENERAL, &CONTENT_PARTS, true, [Linked, Free, Info]),
        CellsHost::Document => (
            "PageType = Document",
            &GENERAL,
            &CONTENT_PARTS,
            false,
            [Linked, Free, Info],
        ),
        CellsHost::ListPlus => (
            "PageType = ListPlus",
            &GENERAL,
            &CONTENT_PARTS,
            false,
            [Linked, Free, Info],
        ),
    };
    let mut lines = vec![page_type];
    lines.extend(HEAD);
    lines.extend(rows);
    lines.extend(parts);
    if action {
        lines.extend(UPDATE);
    }
    lines.extend(HOST_TRIGGERS);
    (lines, order)
}

/// The page lines, code lines and subscriber of a part.
fn part_lines(part: CellsPart) -> (&'static [&'static str], &'static [&'static str], Option<&'static str>) {
    match part {
        CellsPart::Info => (&INFO_PART, INFO_CODE, Some(INFO_SUB)),
        CellsPart::Linked => (&LINKED_PART, LOG_VAR, None),
        CellsPart::Free => (&FREE_PART, LOG_VAR, None),
    }
}

/// The host page `object` and its parts read as the cells' host `host`: the pages, their code, their subscribers, the
/// tables of the host and the linked part, and the log codeunit they call.
fn reads_as(engine: &crate::Engine, object: usize, host: CellsHost) -> bool {
    let program = &engine.program;
    let (lines, order) = host_lines(host);
    let mut names = Names::default();
    let mut callees = Callees::new();
    if !(page_is(engine, object, &lines, &mut callees, &mut names)
        && object_code_reads_as(program, object, LOG_VAR, &mut callees, &mut names))
    {
        return false;
    }
    let Some(page) = program.objects[object].page.as_ref() else {
        return false;
    };
    let parts: Vec<usize> = page.controls.iter().filter_map(|c| c.part_page).collect();
    if parts.len() != order.len() {
        return false;
    }
    for (&p, &part) in parts.iter().zip(&order) {
        let (page_lines, code, subscriber) = part_lines(part);
        if !(page_reads_as(program, p, page_lines, &mut callees, &mut names)
            && object_code_reads_as(program, p, code, &mut callees, &mut names)
            && subscribers_are(engine, p, subscriber, &mut callees, &mut names))
        {
            return false;
        }
    }
    let linked = order.iter().position(|p| *p == CellsPart::Linked).map(|i| parts[i]);
    let tables_ok = match (page_table(program, object), linked.and_then(|p| page_table(program, p))) {
        (Some(parent), Some(child)) => {
            stored_table_is(engine, parent, PARENT, &mut callees, &mut names)
                && stored_table_is(engine, child, CHILD, &mut callees, &mut names)
                && [parent, child].iter().all(|&t| stored_fields_plain(program, t))
        }
        _ => false,
    };
    let pages: Vec<usize> = std::iter::once(object).chain(parts.iter().copied()).collect();
    callees.retain(|(o, _)| !pages.contains(o));
    let log_ok = match callees.first() {
        Some(&(log, _)) => {
            callees.iter().all(|(o, _)| *o == log)
                && object_code_reads_as(program, log, LOG_CODE, &mut Callees::new(), &mut names)
        }
        None => false,
    };
    tables_ok && log_ok && callees_with_calls_are(engine, &callees, &[LOG_ADD], &mut names)
}

/// No stored field of table `table` has a property but DataClassification, as on the cells' tables: `table_lines` does not
/// write field properties such as NotBlank or OptionMembers.
fn stored_fields_plain(program: &ir::Program, table: usize) -> bool {
    program.objects[table].table.as_ref().is_some_and(|t| {
        t.fields
            .iter()
            .filter(|f| f.stored && f.id < 2_000_000_000)
            .all(|f| super::pinned_shape::props_in(&f.properties, &["DataClassification"]))
    })
}

/// The position of field `id` in table `table`.
fn field_at(program: &ir::Program, table: usize, id: i64) -> Option<usize> {
    let t = program.objects[table].table.as_ref()?;
    t.fields.iter().position(|f| f.id as i64 == id)
}

/// The key is the one Integer `n`.
pub(super) fn key_is(key: &[Value], n: i32) -> bool {
    matches!(key, [Value::Integer(k)] if *k == n)
}

impl Session {
    /// The host page of `st` and its parts are one of the cells' hosts, line for line (see the module), or `None`.
    pub(super) fn cells_host(&self, st: &St) -> Option<CellsHost> {
        let object = st.borrow().object as usize;
        let engine = self.engine();
        [
            CellsHost::List,
            CellsHost::Card,
            CellsHost::Document,
            CellsHost::ListPlus,
            CellsHost::Worksheet,
        ]
        .into_iter()
        .find(|&h| reads_as(&engine, object, h))
    }

    /// Which of the cells' parts `child` is on host `host`, by its control; for a host `cells_host` accepts.
    pub(super) fn cells_part(&self, host: &St, child: &St) -> Option<CellsPart> {
        let control = child.borrow().host.as_ref().map(|(_, i)| *i)?;
        let engine = self.engine();
        match page_of(&engine, host).controls.get(control)?.name.as_str() {
            "Info" => Some(CellsPart::Info),
            "Linked" => Some(CellsPart::Linked),
            "Free" => Some(CellsPart::Free),
            _ => None,
        }
    }

    /// The stored rows of the tables of the cells' host `st` (`cells_host`) and its parts are the rows `Seed(3)` stores: the
    /// parents 1 to 3, the children 10 * parent + 1 and + 2 linked to their parent, and the free rows 1 and 2. With
    /// `new_row`, the parents also hold the blank key 0, the row the host stands on (its OpenNew row, stored).
    pub(super) fn cells_rows(&mut self, st: &St, new_row: bool) -> Result<bool, Signal> {
        let Some(tables) = self.cells_tables(st) else {
            return Ok(false);
        };
        let int = |row: &Vec<Value>, at: usize| match row.get(at) {
            Some(Value::Integer(n)) => Some(*n),
            _ => None,
        };
        let parents: Vec<i32> = (new_row.then_some(0)).into_iter().chain(1..=PARENTS).collect();
        let children: Vec<(i32, i32)> = (1..=PARENTS).flat_map(|p| [(10 * p + 1, p), (10 * p + 2, p)]).collect();
        let CellsTables {
            parent,
            child,
            free,
            parent_key,
            child_key,
            child_link,
            free_key,
        } = tables;
        let have_parents = self.stored_rows(parent)?;
        let have_children = self.stored_rows(child)?;
        let have_free = self.stored_rows(free)?;
        let free_key_integer = {
            let engine = self.engine();
            engine.program.objects[free].table.as_ref().is_some_and(|t| {
                t.keys.first().is_some_and(|k| k[..] == [free_key])
                    && matches!(t.fields[free_key].ty, RtType::Integer)
                    && t.fields[free_key].name == "Entry No."
            })
        };
        let new_row_ok = !new_row || key_is(&self.row_key(&self.page_rec(st))?, 0);
        Ok(free_key_integer
            && new_row_ok
            && have_parents
                .iter()
                .map(|r| int(r, parent_key))
                .eq(parents.into_iter().map(Some))
            && have_children
                .iter()
                .map(|r| int(r, child_key).zip(int(r, child_link)))
                .eq(children.into_iter().map(Some))
            && have_free
                .iter()
                .map(|r| int(r, free_key))
                .eq(FREE_ROWS.into_iter().map(Some)))
    }

    /// The tables of the cells' host `st` and its sourced parts, with the positions of the fields the cells' rows set.
    fn cells_tables(&self, st: &St) -> Option<CellsTables> {
        let engine = self.engine();
        let program = &engine.program;
        let part_table = |name: &str| {
            let c = page_of(&engine, st).controls.iter().find(|c| c.name == name)?;
            page_table(program, c.part_page?)
        };
        let at = |t: usize, id: i64| field_at(program, t, id);
        let (parent, child, free) = (
            page_table(program, st.borrow().object as usize)?,
            part_table("Linked")?,
            part_table("Free")?,
        );
        Some(CellsTables {
            parent,
            child,
            free,
            parent_key: at(parent, 1)?,
            child_key: at(child, 1)?,
            child_link: at(child, 2)?,
            free_key: at(free, 1)?,
        })
    }

    /// Every stored row of `table`, read in its primary key, up to more than the cells store.
    fn stored_rows(&mut self, table: usize) -> Result<Vec<Vec<Value>>, Signal> {
        let rec = Rc::new(RefCell::new(self.fresh_record(table as u32, false)));
        self.gate_read(|s| s.view_rows(&rec, 16))
    }

    /// Runs `f`, a read one of the cells' gates makes (a count or a Get), and gives `ret_used` back as the call being served
    /// had it, so the gate does not change whether that call's result is used (as `new_host_on_part_access` does).
    pub(super) fn gate_read<T>(&mut self, f: impl FnOnce(&mut Self) -> Result<T, Signal>) -> Result<T, Signal> {
        let used = self.ret_used;
        let r = f(self);
        self.ret_used = used;
        r
    }
}

/// The tables of the cells' host and its sourced parts (`Session::cells_tables`): the host's (ALT Parent), the linked
/// part's (ALT Child) and the free part's, and the positions of their Entry No. fields and of the child's link field.
struct CellsTables {
    parent: usize,
    child: usize,
    free: usize,
    parent_key: usize,
    child_key: usize,
    child_link: usize,
    free_key: usize,
}

/// A call of the test on `st` was served as its cell measures it (`PageState::cells_calls_served`).
pub(super) fn cells_call_served(st: &St) {
    assume(Assumption::HostMoveUnlinkedPartsKeep);
    let mut s = st.borrow_mut();
    s.cells_calls_served = s.cells_calls_served.saturating_add(1);
}
