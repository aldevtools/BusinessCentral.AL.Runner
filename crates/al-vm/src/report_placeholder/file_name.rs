//! `GetFilename` of a run that renders: the caption, the file name and the record its subscribers get
//! (corpus-pr3144:"Test Report Events", assumption `report-run-without-output`), and which start of a run gives that
//! record. A value no cell measures is never handed to a subscriber that could read it (`Session::raise_file_name`).

use super::run_events::FILE_NAME;
use crate::events::Unraised;
use crate::report_save::Since;
use crate::reports::{Run, Schema};
use crate::{Session, Signal, Value};
use al_builtins::native::unsupported;
use al_builtins::value::{LibraryValue, RecordState};
use al_ir::{BinOp, Const, Expr, Place, Stmt};
use std::cell::RefCell;
use std::rc::Rc;

/// The record the start of a run handed over, which `GetFilename` gets as `ReportRecordRef`.
#[derive(Clone, Default)]
pub(crate) enum StartRecord {
    /// No record argument, or a run on a report variable, also with a SetTableView: a RecordRef that is not open.
    #[default]
    None,
    /// The record of the static `Run` or `RunModal`, or the RecordRef of the static `Execute`, as it is at the start.
    Given(Rc<RefCell<RecordState>>),
    /// A start no cell measures: a temporary record of `RunModal` or `Execute`, an `Execute` of a report variable with a
    /// RecordRef.
    Unmeasured,
}

impl StartRecord {
    /// The record argument of a start: `measured` when a cell has that kind of start, `temporary` when one has it with a
    /// temporary record.
    pub(crate) fn of(argument: Option<&Value>, measured: bool, temporary: bool) -> Self {
        let record = match argument {
            None => return StartRecord::None,
            Some(Value::Record(record)) => Some(record.clone()),
            Some(Value::Library(_, library)) => match &*library.borrow() {
                LibraryValue::RecordRef(record) => Some(record.clone()),
                _ => None,
            },
            Some(_) => None,
        };
        match record {
            Some(record) if measured && (temporary || !record.borrow().temporary) => StartRecord::Given(record),
            _ => StartRecord::Unmeasured,
        }
    }
}

/// The longest caption the event takes; a longer one is BC's error of its parameter.
const MEASURED_CAPTION: usize = 250;

/// Whether the cells have the file name BC makes of a caption like this: whole, with `.pdf` behind it, and `_` for a slash
/// between two other characters. Any other character a file name cannot hold, and a dot or a space at the end, give another
/// name or an error.
fn plain_file_name(caption: &str) -> bool {
    !caption.contains(|c: char| c.is_control() || r#"\:*?"<>|"#.contains(c))
        && !caption.ends_with(['.', ' ', '/'])
        && !caption.starts_with('/')
        && !caption.contains("//")
}

impl Session {
    /// The caption of the report in `GetFilename`: its Caption, else its name. `None`: no cell has it (a caption in another
    /// language than the source's, or a CaptionML).
    fn file_caption(&self, schema: &Schema) -> Option<String> {
        let object = &self.engine.program.objects[schema.object];
        if let Some(caption) = crate::translations::literal_caption_only(object) {
            let source_language = al_builtins::format::FormatCtx::language(self) == 1033;
            return source_language.then(|| crate::pages::unquote(caption).to_string());
        }
        let declared = self.object_property(schema.object, "CaptionML").is_some();
        (!declared).then(|| schema.name().to_string())
    }

    /// `GetFilename(ReportID, Caption, ObjectPayload, FileExtension, ReportRecordRef, var Filename, var Success)`. The file
    /// name is the caption with `.pdf`, `_` in place of a slash, and empty for an empty caption. A subscriber that could read
    /// a value no cell measures keeps the older answer: refused when the test can see it, else left out. Every other one
    /// is called. What a subscriber answers changes nothing: the run writes no output.
    pub(super) fn raise_file_name(&mut self, run: &Run, schema: &Schema, since: Since) -> Result<(), Signal> {
        let caption = self.file_caption(schema);
        let plain = caption.as_deref().is_some_and(plain_file_name);
        let mut open: Vec<&str> = Vec::new();
        if !plain {
            open.extend(["caption", "filename"]);
        }
        if matches!(run.facts.record, StartRecord::Unmeasured) {
            open.push("reportrecordref");
        }
        let id = self.object_id_of(schema.object as u32)? as i32;
        let caption = caption.unwrap_or_default();
        let listeners = self.file_name_listeners(since);
        // BC's error for a longer caption was measured with a subscriber that takes it, and only with a plain caption.
        let error_open = caption.encode_utf16().count() > MEASURED_CAPTION
            && !(plain && listeners.iter().any(|u| self.takes(u, "caption")));
        if listeners.iter().any(|u| self.could_read(u, &open, id)) {
            // One of them is not called, and could have answered: what the others get of its answer is open too.
            open.extend(["filename", "success"]);
        }
        let (seen, unseen): (Vec<&Unraised>, Vec<&Unraised>) = (listeners.into_iter())
            .filter(|u| error_open || self.could_read(u, &open, id))
            .partition(|u| self.unraised_seen(u));
        if let Some(who) = seen.iter().map(|u| &u.subscriber).min() {
            return unsupported(format!(
                "a run of report \"{}\" with a subscriber to getfilename ({who}) and a value no cell reads (not pinned)",
                schema.name()
            ));
        }
        let left_out: Vec<(usize, usize)> = unseen.iter().map(|u| (u.object, u.routine)).collect();
        let file = match caption.is_empty() {
            true => String::new(),
            false => format!("{}.pdf", caption.replace('/', "_")),
        };
        let record = match &run.facts.record {
            StartRecord::Given(record) => {
                let copy = self.gettable_copy(&record.clone(), false)?;
                LibraryValue::RecordRef(Rc::new(RefCell::new(copy)))
            }
            StartRecord::None | StartRecord::Unmeasured => LibraryValue::Empty,
        };
        let mut args = vec![
            Value::Integer(id),
            Value::Text(caption.into()),
            crate::report_save::document_ready::object_payload(None),
            Value::Text(".pdf".into()),
            Value::Library("RecordRef".into(), Rc::new(RefCell::new(record))),
            Value::Text(file.into()),
            Value::Boolean(false),
        ];
        let names = [
            "ReportID",
            "Caption",
            "ObjectPayload",
            "FileExtension",
            "ReportRecordRef",
            "Filename",
            "Success",
        ];
        // Through the raise of the forward too, which ReportManagement's own subscriber makes. A run inside a subscriber has
        // its own list.
        let outer = std::mem::replace(&mut self.events.left_out, left_out);
        let raised = self.raise_reporting(FILE_NAME.platform, &names, &mut args);
        self.events.left_out = outer;
        raised
    }

    /// The subscribers to the event and to its forward, ReportManagement's own aside, that would run now.
    fn file_name_listeners(&self, since: Since) -> Vec<&Unraised> {
        let own = self.report_management_object();
        let platform = crate::events::unraised_key(al_ir::REPORTING_CODEUNIT);
        let forward = "reportmanagement".to_string();
        [(platform, FILE_NAME.platform), (forward, FILE_NAME.forward)]
            .into_iter()
            .filter_map(|(publisher, event)| self.engine.events.unraised.get(&(publisher, event.to_string())))
            .flatten()
            .filter(|u| Some(u.object) != own && self.unraised_active(u, since.at))
            .collect()
    }

    fn takes(&self, u: &Unraised, parameter: &str) -> bool {
        let routine = &self.engine.program.objects[u.object].routines[u.routine];
        (routine.locals[..routine.params].iter()).any(|slot| slot.name.eq_ignore_ascii_case(parameter))
    }

    /// Whether the subscriber has one of the parameters `open` (lower case) and does not leave before it could read it in a
    /// run of report `id`.
    fn could_read(&self, u: &Unraised, open: &[&str], id: i32) -> bool {
        let routine = &self.engine.program.objects[u.object].routines[u.routine];
        let slot = |wanted: &str| {
            (routine.locals[..routine.params].iter()).position(|slot| slot.name.eq_ignore_ascii_case(wanted))
        };
        let taken: Vec<usize> = open.iter().filter_map(|name| slot(name)).collect();
        !taken.is_empty() && !slot("reportid").is_some_and(|report| leaves_for(&routine.body, report, &taken, id))
    }
}

/// Whether a body leaves in a run of report `id` before it can read a local of `taken`: it starts with `if .. then exit;`
/// statements over other locals and constants, one of which is `if <report> <> <another id> then exit;`.
fn leaves_for(body: &[Stmt], report: usize, taken: &[usize], id: i32) -> bool {
    for statement in body {
        match statement {
            Stmt::Pos(_) | Stmt::Assume(_) => {}
            Stmt::If(condition, then, otherwise) if otherwise.is_empty() && only_exits(then) => {
                if tests_another_report(condition, report, id) {
                    return true;
                }
                if !reads_only_others(condition, taken) {
                    return false;
                }
            }
            _ => return false,
        }
    }
    false
}

fn only_exits(statements: &[Stmt]) -> bool {
    let mut rest = statements.iter().filter(|s| !matches!(s, Stmt::Pos(_)));
    matches!((rest.next(), rest.next()), (Some(Stmt::Exit(None)), None))
}

/// `<report> <> <constant>` with a constant other than `id`.
fn tests_another_report(condition: &Expr, report: usize, id: i32) -> bool {
    let Expr::Binary(BinOp::Ne, left, right) = condition else {
        return false;
    };
    matches!(
        (unconverted(left), unconverted(right)),
        (Expr::Load(Place::Local(slot)), Expr::Const(Const::Integer(other))) if *slot == report && *other != id
    )
}

fn unconverted(e: &Expr) -> &Expr {
    match e {
        Expr::Convert(_, inner) => unconverted(inner),
        e => e,
    }
}

fn reads_only_others(e: &Expr, taken: &[usize]) -> bool {
    match e {
        Expr::Const(_) => true,
        Expr::Load(Place::Local(slot)) => !taken.contains(slot),
        Expr::Unary(_, inner) | Expr::Convert(_, inner) => reads_only_others(inner, taken),
        Expr::Binary(_, left, right) => reads_only_others(left, taken) && reads_only_others(right, taken),
        _ => false,
    }
}
