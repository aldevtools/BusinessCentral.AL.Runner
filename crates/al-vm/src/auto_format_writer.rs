//! A subscriber that can change how BC shows a value of a pinned AutoFormatType (al-runner issue 8011). BC resolves an AutoFormat
//! through the AutoFormatTranslate event of `UI Helper Triggers`; the System Application's subscriber raises OnResolveAutoFormat and
//! OnAfterResolveAutoFormat of `Auto Format` from there. The runtime raises none of them and formats the pinned types natively. A
//! subscriber outside Microsoft's apps (Microsoft's app: a dependency app whose publisher is "Microsoft"; the app under test never
//! is one) that writes the event's result could change the text, so where one is active the format is refused, by what the test
//! can see:
//!
//! 1. no writer: the format runs (the corpus subscribers corpus:"LT P114 Glob Subs"/AutoFormatTranslate and
//!    corpus:"LT P118 Sys Subs"/AutoFormatTranslate log and never write Translation);
//! 2. a writer the test codeunit names (`Session::test_declares`): refused, except the cells corpus:"LT W Pt Observe"/TestPage_List, corpus:"LT W Pt Observe"/TestPage_CardCue measure (the
//!    caller proves them, `measured`): there BC raised no event and the value stayed as without the subscriber;
//! 3. a writer it does not name that holds no SingleInstance codeunit: refused (the reporter's shape), a bound Manual one
//!    also in the measured cells (no cell measured it);
//! 4. a writer it does not name that holds a SingleInstance codeunit: a Manual one that is bound is refused as in 2
//!    (al-runner issue 12564); else the format runs as before this check (the corpus fixture
//!    corpus:"LT W Pt Subs"/AutoFormatTranslate writes only in a log mode its own tests set). A known hole until the event is
//!    raised (docs/probes-needed.md, "AutoFormatType of a decimal control").
//!
//! Type 0 and no type have no check: Format of a plain field raises nothing (corpus:"LT P114 Global Events"/P114_ApplicationLanguageReads).
//!
//! a subscriber outside Microsoft's apps (a dependency app published by Microsoft) that can write the
//! result of AutoFormatTranslate (UI Helper Triggers) or of OnResolveAutoFormat /
//! OnAfterResolveAutoFormat (Auto Format), events the runtime does not raise (al-runner issue 8011):
//! the four tiers above. Entry points:
//! `Session::auto_format_writer_refusal`, called by `pages/auto_format_writer_cell.rs` (page
//! controls, with the two measured cells), `column_formatter.rs` `decimal_column_formatter` (report
//! columns) and the `System.AutoFormatWriterGuard#1` builtin that lowering
//! (`Lowerer::auto_format_writer_guard`) puts before `Format` and StrSubstNo of such a field.

use crate::Session;
use crate::capture::root_local;
use crate::events::Unraised;
use al_ir::{Expr, Place, Stmt};

/// The events whose result decides the format: the (lower-case codeunit, lower-case event) key of `Registry::unraised`, and the
/// event's name for the refusal text. Built once, so a check makes no key.
static EVENTS: std::sync::LazyLock<[((String, String), &str); 3]> = std::sync::LazyLock::new(|| {
    let key = |c: &str, e: &str| (c.to_string(), e.to_string());
    [
        (
            key(
                &crate::events::unraised_key(al_ir::UI_HELPER_CODEUNIT),
                "autoformattranslate",
            ),
            "AutoFormatTranslate of UI Helper Triggers",
        ),
        (
            key("auto format", "onresolveautoformat"),
            "OnResolveAutoFormat of Auto Format",
        ),
        (
            key("auto format", "onafterresolveautoformat"),
            "OnAfterResolveAutoFormat of Auto Format",
        ),
    ]
});

impl Session {
    /// Why a format of AutoFormatType `kind` is refused for a subscriber that can write its result, or `None` (see the module).
    /// `measured`: the caller proved one of the two measured cells of tier 2.
    pub(crate) fn auto_format_writer_refusal(&self, kind: &str, measured: bool) -> Option<String> {
        // Tiers 2 to 4 of the module header.
        self.auto_format_writer(kind, |u| {
            if self.test_declares(u) {
                !measured
            } else {
                u.witnesses.len() == 1 || (!measured && self.unraised_seen(u))
            }
        })
    }

    /// Whether a parent-field report column over a field of AutoFormatType `kind` takes no format from that field: for a
    /// writer the test codeunit names or one with no SingleInstance log. A writer that counts only because it is bound
    /// keeps the field, so the column is refused.
    pub(crate) fn drops_parent_field_format(&self, kind: &str) -> bool {
        self.auto_format_writer(kind, |u| self.test_declares(u) || u.witnesses.len() == 1)
            .is_some()
    }

    /// The refusal text for the first active writer of AutoFormatType `kind` for which `counts` holds.
    fn auto_format_writer(&self, kind: &str, counts: impl Fn(&Unraised) -> bool) -> Option<String> {
        if !al_builtins::pagefmt::resolved_auto_format_type(kind) {
            return None;
        }
        for (key, name) in EVENTS.iter() {
            let Some(subs) = self.engine.events.unraised.get(key) else {
                continue;
            };
            for u in subs.iter().filter(|u| self.active_foreign_writer(u)) {
                if counts(u) {
                    return Some(format!(
                        "AutoFormatType {} while {} subscribes to {name} and can set its result (BC resolves the format through that event, which the runtime does not raise)",
                        kind.trim(),
                        u.subscriber
                    ));
                }
            }
        }
        None
    }

    /// Whether app `app` is one of Microsoft's apps: a dependency app whose publisher is "Microsoft". The app under test is
    /// never one, whatever publisher it names (review of PR 8015: a test app published as "Microsoft" runs its subscriber in
    /// BC). A known hole: a partner dependency package that names "Microsoft" as its publisher counts as Microsoft's
    /// (docs/probes-needed.md, "AutoFormatType of a decimal control").
    pub(crate) fn of_microsoft_app(&self, app: u32) -> bool {
        self.engine
            .program
            .apps
            .get(app as usize)
            .is_some_and(|a| a.dependency && a.publisher == "Microsoft")
    }

    /// Whether app `app` has the app id of Microsoft's Base Application ([`al_ir::BASE_APPLICATION_APP_ID`]): a gate that
    /// reads a Base Application object by its id compares this too, so an object of the same id in another app is not it.
    pub(crate) fn of_base_application(&self, app: u32) -> bool {
        self.engine
            .program
            .apps
            .get(app as usize)
            .is_some_and(|a| a.id.eq_ignore_ascii_case(al_ir::BASE_APPLICATION_APP_ID))
    }

    /// Subscriber `u` is outside Microsoft's apps ([`Session::of_microsoft_app`]), is static or bound now, and may write a
    /// `var` parameter (every `var` parameter of the three events is a result: Translation, Result, Resolved).
    fn active_foreign_writer(&self, u: &Unraised) -> bool {
        let program = &self.engine.program;
        // The head only: a subscriber of Microsoft's apps is not made to be read (ADR-054).
        let microsoft = program
            .objects
            .heads()
            .get(u.object)
            .is_some_and(|h| self.of_microsoft_app(h.app));
        if microsoft || !self.unraised_active(u, self.bound_at()) {
            return false;
        }
        !self.reads_only(u.object, u.routine)
    }

    /// Whether routine `routine` of `object` is known to write no `var` parameter: it can run (lowering blocked nothing in it),
    /// no statement of it was lowered to a refusal, a failure or a stub (the statement lowering could not read may be the
    /// write), and it neither assigns a `var` parameter nor hands one on by `var`.
    fn reads_only(&self, object: usize, routine: usize) -> bool {
        self.read_whole(object, routine).is_some_and(|r| {
            !(0..r.params)
                .filter(|&i| r.by_var.get(i).copied().unwrap_or(false))
                .any(|slot| writes_parameter(r, slot))
        })
    }

    /// Routine `routine` of `object` where lowering kept every statement of it.
    fn read_whole(&self, object: usize, routine: usize) -> Option<&al_ir::Routine> {
        let blocked = self
            .engine
            .blocked
            .get(object)
            .and_then(|o| o.get(routine))
            .is_some_and(|b| b.is_some());
        let r = self.engine.program.objects.get(object)?.routines.get(routine)?;
        (!blocked && !lowered_away(r.body.stmts())).then_some(r)
    }
}

/// Whether `body` holds an expression lowering put where it could not lower the source: a refusal, a failure, a `--tdd` stub.
fn lowered_away(body: &[Stmt]) -> bool {
    let mut found = false;
    al_ir::types::for_each_expr_post(body, &mut |e| {
        found |= matches!(
            e,
            Expr::Refused(_) | Expr::Fail { .. } | Expr::TddStub { .. } | Expr::FitOrRefuse { .. }
        );
    });
    found
}

/// Whether routine `r` assigns its parameter `slot` (also an element of it, or as a loop variable) or hands it on by `var`.
fn writes_parameter(r: &al_ir::Routine, slot: usize) -> bool {
    let is_slot = |p: &Place| root_local(p) == Some(slot);
    let body = r.body.stmts();
    !crate::effects::stmts_keep_local(body, &is_slot) || crate::effects::passes_by_var(body, &is_slot)
}
