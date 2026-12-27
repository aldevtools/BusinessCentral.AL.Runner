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

/// Whether test codeunit `oi` names handler functions and every one it names is a `[MessageHandler]` (a name that is no
/// routine counts as none: `resolve_handlers` refuses that test).
pub(crate) fn only_message_handlers(lowered: &Lowered, oi: usize) -> bool {
    let o = &lowered.program.objects[oi];
    let mut named = o
        .routines
        .iter()
        .flat_map(|r| r.attributes.iter())
        .filter(|a| a.name.eq_ignore_ascii_case("HandlerFunctions"))
        .map(|a| handler_names(a).map(|names| names.iter().map(|n| named_routine(o, n)).collect::<Vec<_>>()))
        .peekable();
    named.peek().is_some()
        && named.all(|names| {
            names.is_some_and(|rs| {
                rs.iter().all(|r| {
                    r.is_some_and(|r| {
                        handler_attr(&o.routines[r]).is_some_and(|k| k.eq_ignore_ascii_case("MessageHandler"))
                    })
                })
            })
        })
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

/// The routines test codeunit `oi` starts AL code from: its `[Test]` methods, its data-driven tests (the walk of
/// `written.rs` goes on from them into their data sources), its `OnRun` trigger with `onrun`, and the
/// handler functions its tests name ([`test_roots`]). With `test_roots`, the one root list of a test codeunit's static
/// reach (`chain.rs`, `strict_taint.rs`, `not_run_link.rs`; the per-test walks of
/// `run.rs` take [`test_roots`]).
pub(crate) fn unit_roots(lowered: &Lowered, oi: usize, onrun: bool) -> Vec<(usize, usize)> {
    unit_roots_of(lowered, oi, onrun, |_| true)
}

/// [`unit_roots`] of the test routines `keep` answers true for.
pub(crate) fn unit_roots_of(
    lowered: &Lowered,
    oi: usize,
    onrun: bool,
    keep: impl Fn(usize) -> bool,
) -> Vec<(usize, usize)> {
    let o = &lowered.program.objects[oi];
    let is_test = |r: &al_ir::Routine| {
        r.attributes.iter().any(|a| a.name.eq_ignore_ascii_case("Test")) || super::data_driven::is_data_driven(r)
    };
    let tests: Vec<usize> = (0..o.routines.len())
        .filter(|&r| is_test(&o.routines[r]) && keep(r))
        .collect();
    let mut roots: Vec<(usize, usize)> = (0..o.routines.len())
        .filter(|&r| {
            let routine = &o.routines[r];
            (is_test(routine) && keep(r)) || (onrun && routine.is_trigger && routine.name.eq_ignore_ascii_case("OnRun"))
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
    /// The kind of which the test binds two handlers ([`shadowed_pair`]).
    pub(crate) shadowed: Option<UiKind>,
}

/// Whether `first` and `second`, both handlers of `kind` of `obj`, are the pair the probe of al-runner issue 9712 measures,
/// so that the first takes every call and the second is reported as not executed (al-vm `ui/shadowed.rs`; assumption
/// `shadowed-ui-handler`, corpus PR 1710, tests/al-language-isolation-probe/src/RpP9TwoHandlers.al:57-104, :113-118): a Message or a
/// Confirm pair, listed as `'A,B'` (no space, the names as the procedures are declared) in the test's only
/// `[HandlerFunctions]` attribute, which lists nothing else, each handler's first parameter a Text[1024] as in the cells
/// (:160, :167, :181, :187). Neither name is part of the other: with such names BC does not
/// report the handler it did not run (pages/background-tasks/BjNoClientRecords.al:14). Anything else keeps main's refusal.
fn shadowed_pair(test: &al_ir::Routine, obj: &al_ir::Object, kind: UiKind, first: usize, second: usize) -> bool {
    let (a, b) = (&obj.routines[first].name, &obj.routines[second].name);
    let mut lists = test
        .attributes
        .iter()
        .filter(|x| x.name.eq_ignore_ascii_case("HandlerFunctions"));
    let only = match (lists.next(), lists.next()) {
        (Some(list), None) => list.args.as_slice() == [al_ir::Const::Text(format!("{a},{b}"))],
        _ => false,
    };
    let text_1024 = |r: usize| {
        matches!(
            obj.routines[r].locals.first().map(|l| &l.ty),
            Some(al_builtins::value::RtType::Text(Some(1024)))
        )
    };
    let (la, lb) = (a.to_ascii_lowercase(), b.to_ascii_lowercase());
    matches!(kind, UiKind::Message | UiKind::Confirm)
        && only
        && text_1024(first)
        && text_1024(second)
        && !la.contains(&lb)
        && !lb.contains(&la)
}

/// The handler functions test routine `test` of `object` declares with
/// `[HandlerFunctions('A,B')]`, or why the test cannot run with them. Handlers
/// whose kind is not implemented are refused here, by name and kind (hard rule 4).
pub(crate) fn resolve_handlers(lowered: &Lowered, object: usize, test: usize) -> Result<Resolved, String> {
    let obj = &lowered.program.objects[object];
    let mut out: Vec<(UiKind, usize)> = Vec::new();
    let mut shadowed = None;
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
                if shadowed_pair(&obj.routines[test], obj, kind, *other, hr) {
                    shadowed = Some(kind);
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
        shadowed,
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
    session.begin_ui_scope(bound, resolved.shadowed)
}

/// The end of a test that bound a shadowed pair ([`shadowed_pair`]): measured only for a test that ends without an error, under
/// TestIsolation = Codeunit and the default TransactionModel (RpP9TwoHandlers.al:57-104, :113-118, run under Microsoft's runner). Any
/// other end is refused, as main refuses the whole test.
pub(crate) fn refuse_unmeasured_shadowed_end<T>(
    result: Result<T, Signal>,
    unexecuted: &al_vm::Unexecuted,
    isolation: TestIsolation,
    model: al_vm::TxModel,
) -> Result<T, Signal> {
    let measured = result.is_ok() && isolation == TestIsolation::Codeunit && model == al_vm::TxModel::AutoCommit;
    if !unexecuted.shadowed() || matches!(result, Err(Signal::Unsupported(_))) {
        return result;
    }
    if measured {
        al_builtins::assumptions::assume(Assumption::ShadowedUiHandler);
        return result;
    }
    Err(Signal::unsupported(
        "a test that binds two handlers of one kind and ends with an error, under another TestIsolation or under another TransactionModel: what BC reports then is not measured",
    ))
}
