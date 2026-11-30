//! Login caches of a partner dependency app with globals of type List of [Enum] (al-runner issue 9699): a SingleInstance
//! codeunit whose globals are Booleans, List of [Enum] of the app's own enums and a locked Label, changed by the app's own
//! "System Initialization".OnAfterLogin subscriber outside any `Global Triggers` raise. NP Retail's "NPR License App Area
//! Filter" has this shape: its login subscriber decides once whether the session is filtered and leaves the module list
//! untouched, and every test that opens a page reads it.
//!
//! Measured, not yet pinned (assumption `partner-login-enum-list-cache`): the probe on corpus branch
//! `probe-login-cache-unchanged-list-9699` (corpus PR 1721, head c539e5d8a), UlLoginUnchangedListTests.al with the
//! codeunits of UlXaLoginUnchangedList.al (XApp A). Its global sets are [`MEASURED_SETS`]: "LT UL XA Filter" (98921,
//! line 34; the login sets one Boolean and leaves both lists untouched), "LT UL XA Filled" (98922, :117; the login fills
//! both lists), "LT UL XA One" (98925, :217; NP Retail's set, the login sets one Boolean and leaves the list empty) and
//! "LT UL XA Three" (98926, :259; the login fills the third list). The enums are 98920 (`Extensible = false`) and 98924
//! (no Extensible property); no enumextension extends them. The test session reads what the login left in the first
//! test (:21, :249), after a test's change in the second test (:50, :270) and in a second codeunit (:83, :296), from test
//! code, the OnInsert trigger of an Insert(true) (:160) and an OnCompanyOpenCompleted subscriber after the login (:184);
//! the same on a local BC 27.5, 28.5 and 29.0. No cell reads it from a handler function or the test runner's steps
//! (`partner_login.rs` `TEST_READS_ONLY`). Cell "LT UL XA Ask One" (98927), a setup-ask fill before a second login
//! subscriber's change, is not served here: `partner_login::kept` asks that no login subscriber changed the codeunit before.
//!
//! [`watched`] names the codeunits the raise watch of `partner_login::raise` stamps, so that [`measured`], the gate
//! `partner_login::kept` asks, can read where each global changed. Entry points: [`watched`], [`measured`].

use crate::partner_login::By;
use al_builtins::value::RtType;
use al_sema::lower::Lowered;
use std::collections::{BTreeMap, BTreeSet};

/// The measured global sets, as (Booleans, lists of an enum declared `Extensible = false`, lists of an enum with no
/// Extensible property, Labels declared `Locked = true`): "LT UL XA Filter" (98921, UlXaLoginUnchangedList.al:34),
/// "LT UL XA Filled" (98922, :117), "LT UL XA One" (98925, :217; NP Retail's "NPR License App Area Filter" has this
/// set) and "LT UL XA Three" (98926, :259).
const MEASURED_SETS: [(usize, usize, usize, usize); 4] = [(5, 1, 1, 1), (5, 1, 1, 0), (5, 1, 0, 1), (5, 2, 1, 0)];

/// Whether codeunit `memo` is a SingleInstance codeunit of a partner dependency app whose globals are Booleans, Labels
/// declared `Locked = true` and List of [Enum] of enums of the codeunit's own app that no enumextension of the run
/// extends, each enum declared `Extensible = false` or with no Extensible property, in one of [`MEASURED_SETS`].
fn shape(lowered: &Lowered, memo: usize) -> bool {
    let objs = &lowered.program.objects;
    let obj = &objs[memo];
    // `RtType::Enum` holds the enum's object index. The probe's enums have no enumextension in the run.
    let extension_of =
        |e: &al_ir::Object, x: &al_ir::Object| x.is_kind(al_ir::ObjKind::EnumExtension) && x.extends_id == e.id;
    let unextended = |e: &al_ir::Object| objs.iter().filter(|x| extension_of(e, x)).count() == 0;
    // The enum's Extensible property: `Some(text)` when declared.
    let extensible = |e: &al_ir::Object| {
        (e.properties.iter().find(|(n, _)| n.eq_ignore_ascii_case("Extensible")))
            .map(|(_, v)| v.trim().to_ascii_lowercase())
    };
    // A global List of [Enum] of an own unextended enum, with the enum's Extensible property.
    let own_list = |ty: &RtType| match ty {
        RtType::List(e) => match **e {
            RtType::Enum(e) => (objs.get(e as usize))
                .filter(|e| e.is_kind(al_ir::ObjKind::Enum) && e.app == obj.app && unextended(e))
                .map(extensible),
            _ => None,
        },
        _ => None,
    };
    let globals = &obj.globals;
    let count = |f: &dyn Fn(&al_ir::Slot) -> bool| globals.iter().filter(|g| f(g)).count();
    let booleans = count(&|g| g.ty == RtType::Boolean && !g.label);
    let closed = count(&|g| own_list(&g.ty) == Some(Some("false".into())));
    let undeclared = count(&|g| own_list(&g.ty) == Some(None));
    let locked = count(&|g| g.locked_label);
    let set = (booleans, closed, undeclared, locked);
    crate::login::single_instance(lowered, memo)
        && lowered.dependency[memo]
        && crate::install_orders::is_partner(lowered, obj.app)
        && globals.len() == booleans + closed + undeclared + locked
        && MEASURED_SETS.contains(&set)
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
