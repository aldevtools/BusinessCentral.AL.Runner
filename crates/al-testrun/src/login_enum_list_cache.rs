//! Login caches of a partner dependency app with globals of type List of [Enum] (al-runner issue 9699): a SingleInstance
//! codeunit whose globals are Booleans, List of [Enum] of the app's own enums and a locked Label, changed by the app's own
//! "System Initialization".OnAfterLogin subscriber outside any `Global Triggers` raise. NP Retail's "NPR License App Area
//! Filter" has this shape: its login subscriber decides once whether the session is filtered and leaves the module list
//! untouched, and every test that opens a page reads it.
//!
//! Measured, not yet pinned (assumption `partner-login-enum-list-cache`): the probe on corpus branch
//! `probe-login-cache-unchanged-list-9699` (local commit cd31ca222, not yet pushed), UlLoginUnchangedListTests.al with
//! the codeunits of UlXaLoginUnchangedList.al (XApp A): "LT UL XA Filter" (98921, line 34; the login sets one Boolean
//! and leaves both lists untouched) and "LT UL XA Filled" (98922, line 117; the login fills both lists), each with five
//! Booleans, a list of a non-extensible and one of an extensible enum of XApp A, and a locked Label (in 98921). The
//! test session reads what the login left in the first test (:21), after a test's change in the second test (:50) and
//! in a second codeunit (:83); the same on a local BC of each supported major. No enumextension extends the probe's enums.
//!
//! [`watched`] names the codeunits the raise watch of `partner_login::raise` stamps, so that [`measured`], the gate
//! `partner_login::kept` asks, can read where each global changed. Entry points: [`watched`], [`measured`].

use crate::partner_login::By;
use al_builtins::value::RtType;
use al_sema::lower::Lowered;
use std::collections::{BTreeMap, BTreeSet};

/// Whether codeunit `memo` is a SingleInstance codeunit of a partner dependency app whose every global is a Boolean, a
/// `Label '...', Locked = true`, or a List of [Enum] of an enum of the codeunit's own app that no enumextension of the
/// run extends, with at least one such List: the globals of the probe's codeunits 98921 and 98922.
fn shape(lowered: &Lowered, memo: usize) -> bool {
    let objs = &lowered.program.objects;
    let obj = &objs[memo];
    // `RtType::Enum` holds the enum's object index. The probe's enums have no enumextension in the run.
    let extension_of =
        |e: &al_ir::Object, x: &al_ir::Object| x.is_kind(al_ir::ObjKind::EnumExtension) && x.extends_id == e.id;
    let unextended = |e: &al_ir::Object| objs.iter().filter(|x| extension_of(e, x)).count() == 0;
    let own_enum = |e: u32| {
        (objs.get(e as usize)).is_some_and(|e| e.is_kind(al_ir::ObjKind::Enum) && e.app == obj.app && unextended(e))
    };
    let own_list = |ty: &RtType| matches!(ty, RtType::List(e) if matches!(**e, RtType::Enum(e) if own_enum(e)));
    let global = |g: &al_ir::Slot| (g.ty == RtType::Boolean && !g.label) || g.locked_label || own_list(&g.ty);
    crate::login::single_instance(lowered, memo)
        && lowered.dependency[memo]
        && crate::install_orders::is_partner(lowered, obj.app)
        && obj.globals.iter().all(global)
        && obj.globals.iter().any(|g| own_list(&g.ty))
}

/// The codeunits of [`shape`], each with all its globals, for the raise watch of a partner login subscriber.
pub(crate) fn watched(lowered: &Lowered) -> BTreeMap<usize, BTreeSet<usize>> {
    (0..lowered.program.objects.len())
        .filter(|&o| shape(lowered, o))
        .map(|o| (o, (0..lowered.program.objects[o].globals.len()).collect()))
        .collect()
}

/// Whether partner login subscriber change `by` of codeunit `memo` is the probe's: `memo` is of [`shape`], of the
/// subscriber's own app, and the watch saw each changed global change outside any `Global Triggers` raise only. The caller
/// requires that no subscriber changed it before.
pub(crate) fn measured(lowered: &Lowered, memo: usize, by: &By) -> bool {
    shape(lowered, memo) && lowered.program.objects[memo].app == by.app && by.outside_raises_only()
}
