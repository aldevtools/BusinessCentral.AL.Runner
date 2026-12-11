//! The handler functions a test declares, bound for the length of the test, and the routines a test or a test codeunit
//! starts AL code from (the roots of their static reach), its handler functions included.
//!
//! The handler functions a test declares, bound for the length of the test, and the roots of a test's
//! and a test codeunit's static reach with the handler functions their tests name (every reach walk
//! of a test or test codeunit takes them). Entry points: `test_roots`, `unit_roots`,
//! `resolve_handlers`, `bind_handlers`.
use super::*;

/// The names a `[HandlerFunctions('A,B')]` attribute lists, or `None` when its argument is no text.
fn handler_names(attr: &al_ir::Attribute) -> Option<Vec<String>> {
    match attr.args.as_slice() {
        [al_ir::Const::Text(list)] => Some(list.split(',').map(|n| n.trim().to_string()).collect()),
        _ => None,
    }
}

/// The routine of `obj` a `[HandlerFunctions]` name refers to.
fn named_routine(obj: &al_ir::Object, name: &str) -> Option<usize> {
    obj.routines.iter().position(|r| r.name.eq_ignore_ascii_case(name))
}

/// The attribute that makes `routine` a handler function (`MessageHandler`, `ConfirmHandler`, ...), if it has one.
fn handler_attr(routine: &al_ir::Routine) -> Option<&str> {
    routine
        .attributes
        .iter()
        .map(|a| a.name.as_str())
        .find(|n| n.to_ascii_lowercase().ends_with("handler") && !n.eq_ignore_ascii_case("HandlerFunctions"))
}

/// Routine `routine` of test codeunit `oi` and the handler functions it names in `[HandlerFunctions]`, which the test
/// runner calls while the test runs: the roots of one test's static reach. A name that is no routine, or names a routine
/// without a handler attribute, adds nothing: `resolve_handlers` refuses that test.
pub(crate) fn test_roots(lowered: &Lowered, oi: usize, routine: usize) -> Vec<(usize, usize)> {
    let o = &lowered.program.objects[oi];
    let mut roots = vec![(oi, routine)];
    let named = o.routines[routine]
        .attributes
        .iter()
        .filter(|a| a.name.eq_ignore_ascii_case("HandlerFunctions"))
        .filter_map(handler_names)
        .flatten();
    for name in named {
        if let Some(hr) = named_routine(o, &name).filter(|&hr| handler_attr(&o.routines[hr]).is_some()) {
            if !roots.contains(&(oi, hr)) {
                roots.push((oi, hr));
            }
        }
    }
    roots
}

/// The routines test codeunit `oi` starts AL code from: its `[Test]` methods, its `OnRun` trigger with `onrun`, and the
/// handler functions its tests name ([`test_roots`]). With `test_roots`, the one root list of a test codeunit's static
/// reach (`chain.rs`, `strict_taint.rs`, `not_run_link.rs`; the per-test walks of
/// `run.rs` take [`test_roots`]).
pub(crate) fn unit_roots(lowered: &Lowered, oi: usize, onrun: bool) -> Vec<(usize, usize)> {
    let o = &lowered.program.objects[oi];
    let is_test = |r: &al_ir::Routine| r.attributes.iter().any(|a| a.name.eq_ignore_ascii_case("Test"));
    let tests: Vec<usize> = (0..o.routines.len()).filter(|&r| is_test(&o.routines[r])).collect();
    let mut roots: Vec<(usize, usize)> = (0..o.routines.len())
        .filter(|&r| {
            let routine = &o.routines[r];
            is_test(routine) || (onrun && routine.is_trigger && routine.name.eq_ignore_ascii_case("OnRun"))
        })
        .map(|r| (oi, r))
        .collect();
    for root in tests.into_iter().flat_map(|t| test_roots(lowered, oi, t)) {
        if !roots.contains(&root) {
            roots.push(root);
        }
    }
    roots
}

/// The handler functions a test binds, in `[HandlerFunctions]` order.
#[derive(Default)]
pub(crate) struct Resolved {
    /// (kind, routine index) of each handler.
    pub(crate) handlers: Vec<(UiKind, usize)>,
    /// The list is one of the measured handler lists ([`measured_list`]).
    pub(crate) listed: bool,
}

/// Whether the `[HandlerFunctions]` list of `test` is one the probe of corpus PR 2124 measures (assumption
/// `shadowed-ui-handler`, tests/al-language-isolation-probe/src/RpP9HandlerLists.al, `RpP9TwoHandlers.al:57-157`), run in
/// `isolation` under `model`. Each fact is an equality with a cell: the test's only `[HandlerFunctions]` attribute, one
/// text written `A,B` or `A,B,C` as the procedures are declared (the lists L2, L3, C2, MC and MCM of the probe, in every
/// list and declaration order); every name a `[MessageHandler]` or `[ConfirmHandler]` whose first parameter is a Text[1024]
/// (the cells' handlers); the kinds two Messages, three Messages, two Confirms, one of each, or two Messages and one
/// Confirm; no name part of another (with such names BC does not report the handler it did not run,
/// pages/background-tasks/BjNoClientRecords.al:14); under TestIsolation = Codeunit with the default TransactionModel
/// (every cell), and for a list of Messages also under Function isolation (the C and H rows), for a pair of Messages under
/// every TransactionModel (row H). Anything else keeps main's refusal.
fn measured_list(test: &al_ir::Routine, obj: &al_ir::Object, isolation: TestIsolation, model: al_vm::TxModel) -> bool {
    use al_vm::TxModel::AutoCommit;
    let mut lists = test
        .attributes
        .iter()
        .filter(|x| x.name.eq_ignore_ascii_case("HandlerFunctions"));
    let (Some(list), None) = (lists.next(), lists.next()) else {
        return false;
    };
    let Some(names) = handler_names(list) else {
        return false;
    };
    let routines: Vec<Option<usize>> = names.iter().map(|n| named_routine(obj, n)).collect();
    let (2 | 3, Some(routines)) = (names.len(), routines.into_iter().collect::<Option<Vec<usize>>>()) else {
        return false;
    };
    let declared: Vec<&str> = routines.iter().map(|&r| obj.routines[r].name.as_str()).collect();
    let distinct = routines.iter().enumerate().all(|(i, r)| !routines[..i].contains(r));
    let text_1024 = |r: usize| {
        matches!(
            obj.routines[r].locals.first().map(|l| &l.ty),
            Some(al_builtins::value::RtType::Text(Some(1024)))
        )
    };
    let kinds: Vec<Option<UiKind>> = routines
        .iter()
        .map(|&r| handler_attr(&obj.routines[r]).and_then(UiKind::from_attribute))
        .collect();
    let count = |k: UiKind| kinds.iter().filter(|x| **x == Some(k)).count();
    let (messages, confirms) = (count(UiKind::Message), count(UiKind::Confirm));
    let lower: Vec<String> = declared.iter().map(|n| n.to_ascii_lowercase()).collect();
    let apart = lower
        .iter()
        .enumerate()
        .all(|(i, a)| lower.iter().enumerate().all(|(j, b)| i == j || !a.contains(b.as_str())));
    let measured_kinds = matches!((messages, confirms), (2, 0) | (3, 0) | (0, 2) | (1, 1) | (2, 1));
    let messages_only = confirms == 0;
    let environment = (isolation == TestIsolation::Codeunit && model == AutoCommit)
        || (messages_only
            && matches!(isolation, TestIsolation::Codeunit | TestIsolation::Function)
            && (model == AutoCommit || messages == 2));
    list.args.as_slice() == [al_ir::Const::Text(declared.join(","))]
        && distinct
        && routines.iter().all(|&r| text_1024(r))
        && measured_kinds
        && apart
        && environment
}

/// The handler functions test routine `test` of `object` declares with
/// `[HandlerFunctions('A,B')]`, or why the test cannot run with them. Handlers
/// whose kind is not implemented are refused here, by name and kind (hard rule 4).
pub(crate) fn resolve_handlers(
    lowered: &Lowered,
    object: usize,
    test: usize,
    (isolation, model): (TestIsolation, al_vm::TxModel),
) -> Result<Resolved, String> {
    let obj = &lowered.program.objects[object];
    let mut out: Vec<(UiKind, usize)> = Vec::new();
    let listed = measured_list(&obj.routines[test], obj, isolation, model);
    // Why handler routine `r` cannot run: code reachable from it is refused.
    let handler_blocked = |r: usize| {
        blocked_reason(lowered, object, r).map(|reason| format!("handler {}: {reason}", obj.routines[r].name))
    };
    for attr in obj.routines[test]
        .attributes
        .iter()
        .filter(|a| a.name.eq_ignore_ascii_case("HandlerFunctions"))
    {
        let Some(names) = handler_names(attr) else {
            return Err(format!("{} is not a list of handler names", attr.text));
        };
        for name in names {
            let Some(hr) = named_routine(obj, &name) else {
                return Err(format!("handler function {name} not found in {}", obj.name));
            };
            if out.iter().any(|(_, r)| *r == hr) {
                continue;
            }
            let routine = &obj.routines[hr];
            let Some(kind_attr) = handler_attr(routine) else {
                return Err(format!(
                    "{} is named in [HandlerFunctions] but is no handler function",
                    routine.name
                ));
            };
            let Some(kind) = UiKind::from_attribute(kind_attr) else {
                return Err(format!(
                    "handler {} is a [{kind_attr}]: this handler kind, which is not implemented yet",
                    routine.name
                ));
            };
            let page_of = |r: &al_ir::Routine| match r.locals.first().map(|l| &l.ty) {
                Some(
                    al_builtins::value::RtType::TestPage(p)
                    | al_builtins::value::RtType::Page(p)
                    | al_builtins::value::RtType::Codeunit(p),
                ) => Some(*p),
                _ => None,
            };
            let is_page = matches!(
                kind,
                UiKind::Page | UiKind::ModalPage | UiKind::RequestPage | UiKind::Report
            );
            if let Some((_, other)) = out
                .iter()
                .find(|(k, r)| *k == kind && (!is_page || page_of(&obj.routines[*r]) == page_of(routine)))
            {
                // Several handlers of one kind: only in a measured list, where the first listed takes every dialog of its kind.
                if listed {
                    out.push((kind, hr));
                    continue;
                }
                // A page handler whose page type was not lowered (its parameter is refused, so `page_of` is `None`) is
                // refused for that reason, as with one handler (al-runner issue 8100), not as a binding to choose.
                if is_page {
                    for r in [*other, hr] {
                        if page_of(&obj.routines[r]).is_none()
                            && let Some(why) = handler_blocked(r)
                        {
                            return Err(why);
                        }
                    }
                }
                return Err(format!(
                    "{} and {} are both {kind:?} handlers; which one BC would bind is not pinned",
                    obj.routines[*other].name, routine.name
                ));
            }
            out.push((kind, hr));
        }
    }
    // Code reachable from a handler must be runnable too (decided before running).
    for (_, hr) in &out {
        if let Some(why) = handler_blocked(*hr) {
            return Err(why);
        }
    }
    Ok(Resolved {
        handlers: out,
        listed,
    })
}

/// Binds the resolved handlers to the test codeunit's instance for one test method.
pub(crate) fn bind_handlers(
    session: &mut Session,
    instance: &std::rc::Rc<std::cell::RefCell<al_builtins::value::Instance>>,
    resolved: &Resolved,
) -> Result<(), String> {
    let object = instance.borrow().object as usize;
    // TestHttpRequestPolicy is a property of the test codeunit; absent, outbound requests are allowed.
    let policy = session.object_property(object, "TestHttpRequestPolicy");
    session.set_http_policy(policy.as_deref());
    let mut bound = Vec::new();
    for (kind, routine) in &resolved.handlers {
        bound.push(session.ui_handler(*kind, object, *routine, instance.clone())?);
    }
    session.begin_ui_scope(bound, resolved.listed)
}
