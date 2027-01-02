//! An Option handed to a `var` parameter whose declared member list differs from the variable's (al-runner issues 7994 and
//! 8291): which members the parameter reads while the call runs, and which the caller's variable has after it. Pinned by
//! tests/al-language/types/enum-option/: corpus:"OVM Member Lists Tests", corpus:"OVM Memberless Eval Tests" (OVME),
//! corpus:"OVN Memberless Writes Tests" (OVMW), corpus:"OVN Memberless Callers Tests" (OVMC), OptionVarMemberlessUnheard.al (OVMU, an event
//! publisher no subscriber hears) and corpus:"OVN Direct Callers Tests". The callers the corpus does not pin are refused
//! where the call is lowered (al-sema `lower/var_option_arg.rs`).
//!
//! An Option handed to a `var` parameter whose declared member list differs from the value's (al-
//! runner issues 7994 and 8291, pinned by types/enum-option/OptionVar*.al): a memberless parameter
//! keeps the caller's members while the call runs and through stores into it, the caller's local or
//! global gets its own members back after a parameter with other members, an element of an array of
//! memberless Options that holds a caller's members keeps them or takes the number by the stored
//! value's kind. Entry points: `var_binding` (the binding in `lib.rs` and `dispatch.rs::publish`),
//! `written_back` (`interp.rs::write_back`), `param_store` (`Session::option_param_store`, called
//! from `interp.rs::write_as`), `cleared_array` (`interp.rs::write_native_back`: Clear of a whole
//! array declared with members gives back the members a memberless store dropped), `element_store`
//! (`Session::element_value`, from `interp.rs::write_as` for an Index place; the store kind `Store`
//! comes from the write site: an assignment, one from a `var`-section variable
//! (`exec/run.rs::store_var_section`), a procedure's or an event publisher's write-back, or a
//! builtin's). `Session::var_option_publisher_args` (`interp.rs::finish_call`) runs a publisher
//! called directly with another member list that a subscriber hears only for the event contract
//! (`heard_contract`) and places (`heard_place`) the probe measured, through `heard_publisher_caller`
//! (assumption var-option-heard-publisher, al-runner issue 8384; a parameter with members, a number a
//! subscriber leaves outside it `heard_finals`), and refuses every other place. A subscriber without members, under a
//! codeunit publisher with or without them, shows what the handed variable shows: one rule, `shown_members`, kept
//! through a procedure's `var` parameter in `Frame::option_shown` and handed to the raise as `Captions` when it is a
//! field's captions (assumptions var-option-heard-memberless-publisher and var-option-heard-memberless-subscriber).
//! Evaluate in the subscriber reads the captions and the member names behind them (`show_captions`). A publisher that
//! no subscriber hears (a `Manual` one counts only while bound) changes nothing:
//! for the places `unheard_publisher_caller` names it returns the arguments whose write-back
//! `interp.rs::write_backs` skips, and refuses every other place. A memberless `var`
//! parameter handed on to a `var` parameter with members: `carried.rs`. The static side is al-sema
//! `lower/var_option_arg.rs`.

use al_builtins::assumptions::{Assumption, assume};
use al_builtins::builtin_id::{BuiltinId, ids};
use al_builtins::native::Signal;
use al_builtins::option_members::memberless;
use al_builtins::value::{RtType, Value};
use std::sync::Arc;

mod carried;
pub(crate) use carried::{Carried, may_keep_carried};

/// Whether routine `r` has a `var` Option parameter declared without members (`memberless_list`) or with members.
pub(crate) fn has_var_option_param(r: &al_ir::Routine, memberless_list: bool) -> bool {
    r.locals
        .iter()
        .zip(&r.by_var)
        .take(r.params)
        .any(|(l, v)| *v && matches!(&l.ty, RtType::Option(m) if memberless(m) == memberless_list))
}

/// The value a `var` parameter of type `ty` takes when it is handed `v`; `None`: the usual conversion.
/// - Declared without members, it keeps the members of the value handed in: Format, StrSubstNo and Evaluate in the callee
///   read the caller's members (corpus:"OVM Member Lists Tests"/MemberlessVar_CalleeFormat_CallerLocal, corpus:"OVM Member Lists Tests"/MemberlessVar_TwoHops, corpus:"OVM Member Lists Tests"/Event_MemberlessPublisher, corpus:"OVM Member Lists Tests"/Event_MembersPublisher_MemberlessSubscriber; corpus:"OVM Memberless Eval Tests"/MemberlessVar_EvaluateStatement_Name, corpus:"OVM Memberless Eval Tests"/MemberlessVar_EvaluateStatement_NameLowerCase, corpus:"OVM Memberless Eval Tests"/MemberlessVar_EvaluateStatement_NameBlanks, corpus:"OVM Memberless Eval Tests"/MemberlessVar_EvaluateStatement_Ordinal1, corpus:"OVM Memberless Eval Tests"/MemberlessVar_EvaluateStatement_Ordinal7, corpus:"OVM Memberless Eval Tests"/MemberlessVar_EvaluateStatement_Unknown, corpus:"OVM Memberless Eval Tests"/MemberlessVar_EvaluateStatement_Empty, corpus:"OVM Memberless Eval Tests"/MemberlessVar_EvaluateResult_Names, corpus:"OVM Memberless Eval Tests"/MemberlessVar_EvaluateResult_Others, corpus:"OVM Memberless Eval Tests"/MemberlessVar_EvaluateThenCalleeFormat;
///   OVMC:117-573).
/// - An array declared of Options without members shares the caller's elements, which keep their members (corpus:"OVM Member Lists Tests"/MemberlessVarArray_Callee;
///   OVMW:472-513): the usual binding.
/// - A subscriber's parameter with members, handed a value with another list: refused (not measured). A procedure's
///   parameter with members reads its own (corpus:"OVM Member Lists Tests"/OtherMembersVar_CalleeFormatAndAssign), the usual conversion; a publisher's takes it as on
///   main (al-sema refuses the callers the probes do not measure).
pub(crate) fn var_binding(v: &Value, ty: &RtType, subscriber: bool) -> Option<Result<Value, Signal>> {
    let (Value::Option(_, has), RtType::Option(declared)) = (v, ty) else {
        if let (Value::Array(a), RtType::Array(_, el)) = (v, ty)
            && matches!(el.as_ref(), RtType::Option(d) if memberless(d))
            && matches!(a.borrow().first(), Some(Value::Option(_, m)) if !memberless(m))
        {}
        return None;
    };
    if memberless(declared) && !memberless(has) {
        return Some(Ok(v.clone()));
    }
    (subscriber && !memberless(declared) && has != declared).then(|| {
        Err(Signal::unsupported(
            "an event subscriber's `var` Option parameter with another member list than the value the publisher hands it (not pinned)",
        ))
    })
}

/// The value a `var` argument's local or global Option variable of type `declared` takes back after the call, which left it
/// `v`; `current` is the variable's value now. The variable has its own members again: a declared list, or, declared
/// without members, the members it holds (a memberless caller stays memberless, corpus:"OVM Member Lists Tests"/MemberlessCaller_MembersVar; a memberless
/// `var` parameter handed on keeps its caller's, corpus:"OVM Member Lists Tests"/MemberlessVar_TwoHops). After an empty body, `Value := 1` (corpus:"OVM Member Lists Tests"/MemberlessVar_Assign1_CallerFormat), a write to another list
/// (`Value::C` gives Third, corpus:"OVM Member Lists Tests"/OtherMembersVar_CalleeFormatAndAssign), a TryFunction and an error after the write (corpus:"OVM Member Lists Tests"/MemberlessVar_TryFunctionAssign, corpus:"OVM Member Lists Tests"/MemberlessVar_AssignThenError), a store of any Option and Clear
/// (OVMW:226, corpus:"OVM Member Lists Tests"/MemberlessByValue_CalleeAssign_CallerLocal). An array is not touched: its elements are the caller's (OVMW:472). `None`: `v` as it is.
pub(crate) fn written_back(v: &Value, declared: &RtType, current: impl FnOnce() -> Option<Value>) -> Option<Value> {
    let (Value::Option(o, has), RtType::Option(d)) = (v, declared) else {
        return None;
    };
    // The Print or Preview a request page closed with (assumption `request-page-preview-print`).
    if al_builtins::sysenum::holds_close_action(*o, has, d) {
        return None;
    }
    let own: Arc<[String]> = if memberless(d) {
        match current()? {
            Value::Option(_, m) => m,
            _ => return None,
        }
    } else {
        d.clone()
    };
    (own != *has).then(|| Value::Option(*o, own))
}

/// The value a `var` parameter slot declared `declared` takes when the routine stores `v` into it while it holds `current`
/// (`var_param`: the slot is a `var` parameter of the running routine). Declared without members and holding the caller's
/// members, it keeps them and takes the ordinal of `v`, whatever `v`'s members: an Integer, an Option with other members,
/// without members or with the same, Evaluate and Clear (OVMW:112, corpus:"OVM Memberless Eval Tests"/MemberlessVar_EvaluateStatement_Ordinal1, corpus:"OVM Memberless Eval Tests"/MemberlessVar_EvaluateStatement_Unknown, corpus:"OVM Memberless Eval Tests"/MemberlessVar_EvaluateResult_Names, corpus:"OVM Memberless Eval Tests"/MemberlessVar_EvaluateResult_Others, corpus:"OVM Memberless Eval Tests"/MemberlessVar_EvaluateFormatNumber9;
/// corpus:"OVM Memberless Eval Tests"/MemberlessVar_EvaluateThenCalleeFormat). Declared with members and holding a value that carries another list or none (only a
/// binding `carried::Session::carried_args` let through gives it one), it keeps that list: `:=` of an own member gives the
/// value's member or the number (assumption var-option-carried-members, corpus PR 1569 OptionVarMembersCallee.al
/// VarHop_Other_* `write inside` `|Third|2`, VarHop_Memberless_* `|2|2`; CalleeOps_VarHop_* Evaluate and `:= 1`), and Clear
/// the first member of that list (CalleeOps_VarHop_Other `Clear inside` `>First|0`). Any other value is stored as it is.
pub(crate) fn param_store(v: Value, declared: &RtType, var_param: bool, current: &Value) -> Value {
    match (&v, declared, current) {
        // An `Action` that held the Print or Preview of a request page takes its own list back with another value
        // (assumption `request-page-preview-print`).
        (Value::Option(o, has), RtType::Option(d), Value::Option(held, own))
            if al_builtins::sysenum::holds_close_action(*held, own, d) =>
        {
            Value::Option(*o, al_builtins::sysenum::members_after_assign(*o, has.clone(), d))
        }
        (Value::Option(o, _), RtType::Option(d), Value::Option(_, own)) if var_param && own != d => {
            Value::Option(*o, own.clone())
        }
        _ => v,
    }
}

/// Whether place `p`, handed to a `var` parameter of type `param` of an event publisher no subscriber hears, keeps its
/// value: with another member list than the parameter's, or an element of an array of memberless Options that holds its
/// caller's members. Such a call changes nothing: the caller's variable keeps its value and its members, and what follows
/// reads them (OVMU). Pinned, and kept (the call writes nothing back): a
/// local (OVMU:115), a memberless local (:327), a parameter passed by value (:202), a `var` parameter with or without
/// members (:347) and a named return value (:372) of the running routine, a global of its object (:176), a field of a
/// record of the running routine's `var` section or of a `var` record parameter, also one with captions (:216, :313), an
/// element of a local, global or CopyArray filled array or of a `var` or by-value array parameter (:244, :281): `Ok(true)`.
/// A whole array handed to a memberless array parameter shares the caller's elements, and its write-back changes
/// nothing either (:244, :281): `Ok(false)`, main's path. A field of any other record: `Ok(false)`, main's write-back,
/// which stores the value the field held. Every other place refuses: a global of a base object, of another extension or of a record's instance.
fn unheard_publisher_caller(p: &al_ir::Place, param: &RtType, running: &al_ir::Routine) -> Result<bool, Signal> {
    // The records whose fields the probe hands on: a record of the running routine's `var` section (:216) and a `var`
    // record parameter (:313).
    let measured_record = |base: &al_ir::Place| match base {
        al_ir::Place::Local(s) if *s < running.params => running.by_var.get(*s) == Some(&true),
        al_ir::Place::Local(s) if running.ret_local == Some(*s) => false,
        al_ir::Place::Local(_) => true,
        _ => false,
    };
    match (p, param) {
        (al_ir::Place::Local(_) | al_ir::Place::Global(_) | al_ir::Place::Index(..), RtType::Option(_)) => Ok(true),
        (al_ir::Place::Field(base, _), RtType::Option(_)) if measured_record(base) => Ok(true),
        (al_ir::Place::Field(..), RtType::Option(_)) | (_, RtType::Array(..)) => Ok(false),
        _ => Err(Signal::unsupported(
            "an Option variable handed directly to an event publisher's `var` Option parameter with another member list, which no subscriber hears, from a place the probe does not measure (not pinned)",
        )),
    }
}

/// The refusal of an error that ends a call of a page's event `Session::heard_publisher_caller` lets run: BC keeps what the
/// subscriber wrote before it (`caught_errors::subscriber_write_kept`), measured for a codeunit publisher only.
pub(crate) fn heard_publisher_error(heard: &[HeardArg]) -> Result<(), Signal> {
    if heard.iter().any(|a| a.page) {
        return Err(Signal::unsupported(
            "an error raised while a page's event runs that was handed directly an Option variable of another member list (assumption var-option-heard-page-publisher)",
        ));
    }
    Ok(())
}

/// What the variable a caller hands to a `var` Option parameter with members shows a subscriber without members
/// (`Session::option_shown_of`, `Frame::option_shown`).
#[derive(Clone, Debug)]
pub(crate) struct Shown {
    members: Arc<[String]>,
    pin: Pin,
}

/// Which subscribers a corpus case pins the hop from a variable for: without one, no assumption.
#[derive(Clone, Copy, Debug, PartialEq)]
enum Pin {
    Any,
    OneStatic,
    None,
}

/// The captions a publisher's argument shows its subscribers without members in place of its member names (argument
/// position, captions): set by `finish_call`, taken by `raise_to_subscribers`.
pub(crate) type Captions = Option<(usize, Arc<[String]>)>;

/// A caption list a subscriber shows in place of member names, with those names.
pub(crate) type CaptionsAndNames = (std::sync::Arc<[String]>, std::sync::Arc<[String]>);

/// The captions the caller's argument of a heard call shows (`Captions`).
pub(crate) fn captions_shown(heard: &[HeardArg]) -> Captions {
    heard.iter().find_map(|a| Some((a.i, a.captions.clone()?)))
}

/// Publisher argument `j`, holding `v`, as a subscriber's parameter of type `ty` gets it: one without members shows the
/// `captions` of the field the caller handed.
pub(crate) fn with_captions(captions: &Captions, j: usize, v: &Value, ty: &RtType) -> Value {
    match (captions, v, ty) {
        (Some((i, shown)), Value::Option(o, _), RtType::Option(m)) if *i == j && memberless(m) => {
            Value::Option(*o, shown.clone())
        }
        _ => v.clone(),
    }
}

impl crate::Session {
    /// Keeps the member names behind the `captions` the subscribers of the raise that starts show, for Evaluate
    /// (`Ctx::option_names_behind`): the names of the variable, which the publisher's argument in `args` holds.
    pub(crate) fn show_captions(&mut self, captions: &Captions, args: &[Value]) {
        if let Some((i, shown)) = captions
            && let Some(Value::Option(_, names)) = args.get(*i)
        {
            self.events.captions_shown.push((shown.clone(), names.clone()));
        }
    }
}

/// What a subscriber left in publisher argument `j`, which held `had`: without the captions `with_captions` gave it.
pub(crate) fn without_captions(captions: &Captions, j: usize, v: &Value, had: &Value) -> Value {
    match (captions, v, had) {
        (Some((i, _)), Value::Option(o, _), Value::Option(_, own)) if *i == j => Value::Option(*o, own.clone()),
        _ => v.clone(),
    }
}

/// An argument of a heard publisher call that `Session::heard_publisher_caller` lets run.
pub(crate) struct HeardArg {
    /// The argument's position.
    i: usize,
    /// The ordinal the caller handed in.
    handed: i32,
    /// The number of the publisher parameter's members.
    members: usize,
    /// The place takes back any number: a variable of the running routine's `var` section, measured with a subscriber
    /// that stores 7 or -1 (OptionVarMemberlessHeard.al:493).
    any_number: bool,
    /// The publisher is a page.
    page: bool,
    /// The captions the place shows, when they are not its member names.
    captions: Option<Arc<[String]>>,
    /// The corpus pins the call (`pinned_direct_place`, `sole_static_subscriber`): no assumption, unless a subscriber
    /// leaves a number outside the members (`heard_finals`), which no pinned case does.
    pinned: bool,
}

impl HeardArg {
    /// Argument `i`, holding `value`, of a hop to a publisher with members `declared`. The pins hand a number inside them
    /// (OVMD:611). From a variable measured for any subscribers (`any`: `Pin::Any`) such a number is clean under any event,
    /// and a number outside them runs under the assumption (corpus PR 2651 `MemberlessVariableAndHop_*`,
    /// `HopNumberOutside_BusinessEventPublisher`). Otherwise a number inside them is clean only under the event of the
    /// one-static-subscriber pins (`pinned_event`, asked for no other hop) and runs under the assumption under another one
    /// (PR 2651 `OVM Cell Hop Tests`); a number outside them is left to the contract gate (`None`).
    fn hop(
        i: usize,
        value: Option<&Value>,
        declared: &[String],
        any: bool,
        pinned_event: impl FnOnce() -> bool,
    ) -> Option<Self> {
        let Some(Value::Option(handed, _)) = value else {
            return None;
        };
        let inside = usize::try_from(*handed).is_ok_and(|o| o < declared.len());
        let pinned = inside && (any || pinned_event());
        if !inside && !any {
            return None;
        }
        if !pinned {
            assume(Assumption::VarOptionHeardMemberlessSubscriber);
        }
        Some(HeardArg {
            i,
            handed: *handed,
            members: declared.len(),
            any_number: true,
            page: false,
            captions: None,
            pinned,
        })
    }
}

/// Flags the pinned call whose subscribers left a number outside the publisher's members, which no pinned case does;
/// called with what they left, also when the call ends in an error they keep.
pub(crate) fn flag_past_pins(heard: &[HeardArg], finals: &[Value]) {
    for a in heard {
        if a.pinned
            && matches!(finals.get(a.i), Some(Value::Option(o, _)) if usize::try_from(*o).map_or(true, |o| o >= a.members))
        {
            assume(Assumption::VarOptionHeardMemberlessSubscriber);
        }
    }
}

/// The refusal of a heard publisher call whose subscribers left, in argument `HeardArg::i`, a number outside the publisher's
/// member list that the caller did not hand in, from a place no cell measures with such a number (OptionVarMemberlessHeard.al:493
/// measures it for a variable of the routine's `var` section only).
pub(crate) fn heard_finals(heard: &[HeardArg], finals: &[Value]) -> Result<(), Signal> {
    flag_past_pins(heard, finals);
    for a in heard {
        if let Some(Value::Option(o, _)) = finals.get(a.i)
            && !a.any_number
            && *o != a.handed
            && usize::try_from(*o).map_or(true, |o| o >= a.members)
        {
            return Err(Signal::unsupported(
                "an event subscriber left a number outside the publisher's member list in an Option handed directly to the publisher's `var` parameter, from a place the probe does not measure with such a number (assumptions var-option-heard-publisher and var-option-heard-memberless-subscriber)",
            ));
        }
    }
    Ok(())
}

/// Whether place `p` of routine `r` has a shape OVMD:160-507 hands: a variable that is no `var` parameter (also the
/// named return value, :452), an element of an array that is neither a `var` parameter nor the return value, or a field
/// of a record variable or parameter (a `var` one too, :467) that is not the return value.
fn pinned_place(p: &al_ir::Place, r: &al_ir::Routine) -> bool {
    use al_ir::Place::{Field, Global, Index, Local};
    let var_param = |s: usize| s < r.params && r.by_var.get(s) == Some(&true);
    let returned = |s: usize| Some(s) == r.ret_local;
    match p {
        Local(s) => !var_param(*s),
        Global(_) => true,
        Index(base, _) => match base.as_ref() {
            Local(s) => !var_param(*s) && !returned(*s),
            Global(_) => true,
            _ => false,
        },
        Field(base, _) => match base.as_ref() {
            Local(s) => !returned(*s),
            Global(_) => true,
            _ => false,
        },
        _ => false,
    }
}

/// The member list of an Option type, or of the elements of an array of Options.
fn option_members(t: &RtType) -> Option<Arc<[String]>> {
    match t {
        RtType::Option(m) => Some(m.clone()),
        RtType::Array(_, el) => option_members(el),
        _ => None,
    }
}

/// What stores a value into a place, told by the site of the store (`Session::write_as`).
#[derive(Clone, Copy, PartialEq)]
pub(crate) enum Store {
    /// `A[i] := x` and every other write of a value (`Session::write`).
    Assign,
    /// `Rec.Field op= x` into a Decimal field, the compound form al-sema marks (`ir::Expr::CompoundFieldValue`), with its
    /// operator (`Op::StorePlace` `own`). The explicit `Rec.Field := Rec.Field op x` is `Assign`. It writes as `Assign` does; only the Decimal field range check
    /// (`Session::write_record_field`) tells them apart.
    AssignCompound(al_ir::BinOp),
    /// `A[i] := x`, `x` a variable of the running routine's `var` section, into an element of an array of memberless Options
    /// (al-sema marks it: `ir::Expr::VarSectionValue`, `Session::store_var_section`).
    AssignVarSection,
    /// The value a procedure's or an event publisher's `var` parameter hands back to its argument (`Session::write_back`).
    /// `var_recordref`: the callee declares that parameter `var RecordRef` (`recordref_variant::hands_back_handle`).
    CallBack { var_recordref: bool },
    /// A builtin's write-back of its `var` argument, or of a receiver it changed.
    Builtin(BuiltinId),
    /// The write-back of a field receiver the builtin left as it was: no write (`load-fields-written`).
    HandedBack,
    /// A Variant takes the temporary record of another Variant (`Session::out_of_variant`).
    Move { pinned: bool },
    /// The caller's Variant takes the temporary record its `var` Variant parameter holds at the end of the call
    /// (`Session::handed_back`).
    MoveBack,
    /// `V := Rec` of a temporary record, `Rec` the running object's own (`variant_copy::OwnRecord`).
    AssignOwn(crate::variant_copy::OwnRecord),
}

impl Store {
    /// Whether the store is a plain `:=`, of whatever record variable.
    pub(crate) fn is_plain(self) -> bool {
        matches!(self, Store::Assign | Store::AssignOwn(_))
    }

    /// Whether the store is an assignment: every store but a builtin's write-back.
    pub(crate) fn assigns(self) -> bool {
        !matches!(self, Store::Builtin(_) | Store::HandedBack)
    }
}

/// The array an element store goes into, as far as the measured stores tell them apart.
#[derive(Clone, Copy, PartialEq)]
pub(crate) enum ArrayOf {
    /// A `var` parameter of the running routine.
    VarParameter,
    /// A parameter of the running routine passed by value.
    ByValueParameter,
    /// An array of the running routine's `var` section.
    Declared,
    /// A global, or an array of another place.
    Other,
}

/// Clear of a whole array leaves each element what Clear of one element of the declared type gives, where the value the native
/// left does not show that type:
/// - Variant: the element is empty, whatever it held. `Clear` of a Variant empties it (types/lt-variant/VaTIs*.al:Is_Empty_Variant);
///   the whole array is al-runner issue 11508 (assumption clear-variant-array).
/// - Option with members: an element that a memberless store or CopyArray left without members has its declared members again,
///   and the stores that follow read them (OVMU:984-1003, :1020-1024).
///
/// Every other value: `v` as it is. `declared` gives the declared type; it is asked only for a Clear of an array (every
/// builtin's write-back passes here).
pub(crate) fn cleared_array(v: Value, declared: impl FnOnce() -> RtType, id: BuiltinId) -> Value {
    if id == ids::SYSTEM_CLEAR_1
        && let Value::Array(a) = &v
        && let RtType::Array(_, el) = declared()
    {
        match el.as_ref() {
            RtType::Variant => {
                if a.borrow().iter().any(|e| !matches!(e, Value::Null)) {
                    assume(Assumption::ClearVariantArray);
                }
                a.borrow_mut().fill(Value::Null);
            }
            RtType::Option(d) if !memberless(d) && matches!(a.borrow().first(), Some(Value::Option(..))) => {
                for e in a.borrow_mut().iter_mut() {
                    if let Value::Option(o, m) = e
                        && memberless(m)
                    {
                        *e = Value::Option(*o, d.clone());
                    }
                }
            }
            _ => {}
        }
    }
    v
}

/// The value an element of an array of Options declared without members (`el`) takes when `how` stores `v` into it, in
/// `array`, while it holds `current` with members: a caller's members, of a `var` array parameter, of a by-value array
/// parameter, or CopyArray filled. `v` comes unconverted from `A[i] := x` (al-sema `memberless_option_array_assign`).
/// Pinned (corpus:"OVN Memberless Writes Tests" (OVMW), OptionVarMemberlessEvaluate.al (OVME)):
/// - an Integer assigned keeps the held members, with the ordinal: in a `var` array parameter (OVMW:790, :801), a by-value
///   array parameter (OVMW:833) and a local array CopyArray filled (OVMW:560, :813);
/// - in a `var` array parameter only: Evaluate keeps them (OVME:552), and so does Clear of the element (OVMW:799); an Option
///   assigned from a variable of the routine's `var` section (`Store::AssignVarSection`): one whose members share no name with
///   the held ones and are as many keeps them with the ordinal (OVMW:762; OVMU:1022); one without members takes no members,
///   the caller reads the number (OVMW:771; OVMU:1016-1019).
///
/// One with the held members keeps them with the ordinal (OVMU:1020-1021, in an array Clear gave back its members after a
/// memberless store, OVMU:988-1003).
///
/// An element declared with members that holds none refuses every store: a memberless store or CopyArray from memberless
/// Options left it so (OVMW:771, :539), and on BC it keeps no members when the caller assigns it, so the held list then
/// takes no members either (OVMW:483-491); the run does not model that state. Refusing the caller's store keeps the state
/// from reaching the arms above. Its reads stay (OVMW:488-489). Every other store refuses: another store kind, another value or the value of another place (an element of an array, a
/// `var` parameter, a global: it may hold another list than its own), or another array. `None`: the usual conversion.
pub(crate) fn element_store(
    v: &Value,
    el: &RtType,
    current: &Value,
    how: Store,
    array: ArrayOf,
) -> Option<Result<Value, Signal>> {
    let (RtType::Option(d), Value::Option(_, own)) = (el, current) else {
        return None;
    };
    match (memberless(d), memberless(own)) {
        (true, false) => {}
        (false, true) => {
            return Some(Err(Signal::unsupported(
                "a store into an element of an array of Options declared with members that holds none, which a memberless store or CopyArray left (not pinned)",
            )));
        }
        _ => return None,
    }
    let var_array = array == ArrayOf::VarParameter;
    let kept = |o: i32| Ok(Value::Option(o, own.clone()));
    let refused = || {
        Err(Signal::unsupported(
            "a store the probe does not measure into an element of an array of Options declared without members that holds its caller's members (not pinned)",
        ))
    };
    Some(match (how, v) {
        (Store::Assign, Value::Integer(o))
            if matches!(
                array,
                ArrayOf::VarParameter | ArrayOf::ByValueParameter | ArrayOf::Declared
            ) =>
        {
            kept(*o)
        }
        (Store::Builtin(id), Value::Option(o, _))
            if var_array && (id == ids::SYSTEM_EVALUATEMEMBERLESSVAROPTIONELEMENT_1 || id == ids::SYSTEM_CLEAR_1) =>
        {
            kept(*o)
        }
        (Store::AssignVarSection, Value::Option(o, m))
            if var_array && m.len() == own.len() && !m.iter().any(|n| own.contains(n)) =>
        {
            kept(*o)
        }
        (Store::AssignVarSection, Value::Option(o, m)) if var_array && m == own => kept(*o),
        (Store::AssignVarSection, Value::Option(o, m)) if var_array && memberless(m) => {
            Ok(Value::Option(*o, d.clone()))
        }
        _ => refused(),
    })
}

/// Where the routine that raises a heard publisher runs (`Session::heard_contract`): a codeunit's procedure
/// (OptionVarMemberlessHeard.al), or one of the page places of corpus PR 1779 (`Session::heard_page_place`).
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
enum HeardPlace {
    Codeunit,
    CardTrigger,
    CardViaLocalFromOpenPage,
    CardLocalFromAction,
    CardGlobalFromCodeunit,
    ListPlusOpen,
}

impl crate::Session {
    /// The value a store of an Option into local `i` of the routine running in `f` leaves there (`param_store`); any other value
    /// is stored as is.
    pub(crate) fn option_param_store(&self, i: usize, v: Value, f: &crate::Frame) -> Value {
        if !matches!(v, Value::Option(..)) {
            return v;
        }
        let r = &self.engine.program.objects[f.object].routines[f.routine];
        let var_param = r.by_var.get(i).copied().unwrap_or(false);
        param_store(v, &r.locals[i].ty, var_param, &f.locals[i])
    }

    /// The value `how` leaves in the element of the array at `base` (elements of type `el`) that holds `current` when it stores
    /// `v`: `element_store`'s, else the usual conversion.
    pub(crate) fn element_value(
        &self,
        v: Value,
        el: &RtType,
        current: &Value,
        how: Store,
        base: &al_ir::Place,
        f: &crate::Frame,
    ) -> Result<Value, Signal> {
        match element_store(&v, el, current, how, self.array_of(base, f)) {
            Some(kept) => kept,
            None => al_builtins::ops::convert(v, el),
        }
    }

    /// The array `base` of an element store is, for `element_store`; also the place a `Clear` names
    /// (`clear_shared_codeunit`) and the place a `var` RecordRef write-back goes to (`recordref_variant::hands_back_handle`).
    pub(crate) fn array_of(&self, base: &al_ir::Place, f: &crate::Frame) -> ArrayOf {
        let r = &self.engine.program.objects[f.object].routines[f.routine];
        match base {
            al_ir::Place::Local(s) if *s < r.params && r.by_var.get(*s) == Some(&true) => ArrayOf::VarParameter,
            al_ir::Place::Local(s) if *s < r.params => ArrayOf::ByValueParameter,
            al_ir::Place::Local(s) if Some(*s) != r.ret_local => ArrayOf::Declared,
            _ => ArrayOf::Other,
        }
    }

    /// The rule of a subscriber's `var` Option parameter without members (issues 11408, 11444): it shows what the variable
    /// handed to the publisher shows. The member list place `p` of frame `f`, whose value holds the members `held`, shows; `None`:
    /// a place no cell measures. A record field shows its captions, also those a table extension's `modify` sets, whatever
    /// record it belongs to (OVMD:345; corpus PR 2651 `CaptionFields_*`, `Places_*`); a `var` parameter shows what its caller's
    /// variable shows (`Frame::option_shown`; OVMD:569, PR 2651 `via1`, `via2`); every other variable shows its members: a
    /// by-value parameter lost the captions of the field handed to it (PR 2651 `byvalue`).
    fn shown_members(&self, p: &al_ir::Place, held: &Arc<[String]>, f: &crate::Frame) -> Option<Arc<[String]>> {
        use al_ir::Place::{Field, Global, Index, Local};
        let r = &self.engine.program.objects[f.object].routines[f.routine];
        match p {
            Local(s) if *s < r.params && r.by_var.get(*s) == Some(&true) => {
                f.option_shown.get(*s)?.as_ref().map(|s| s.members.clone())
            }
            Local(_) | Global(_) => Some(held.clone()),
            Index(base, _) if matches!(base.as_ref(), Local(_) | Global(_)) => Some(held.clone()),
            Field(base, pos) if matches!(base.as_ref(), Local(_) | Global(_)) => {
                self.field_captions(base, *pos, held, f)
            }
            _ => None,
        }
    }

    /// What Option field `pos` of the record at `base`, declared with `members`, shows for each member (`members_of_field`);
    /// `None`: another number of captions than members, or captions the run does not know.
    fn field_captions(
        &self,
        base: &al_ir::Place,
        pos: usize,
        members: &Arc<[String]>,
        f: &crate::Frame,
    ) -> Option<Arc<[String]>> {
        let RtType::Record(id, _) = self.place_type(base, f) else {
            return None;
        };
        let t = self.engine.tables.get(id as usize)?.as_ref()?;
        let (false, shown) = self.members_of_field(t, pos).ok()?? else {
            return None;
        };
        let shown: Vec<String> = shown.into_iter().map(|(_, _, caption)| caption).collect();
        (shown.len() == members.len()).then(|| {
            if shown[..] == members[..] {
                members.clone()
            } else {
                shown.into()
            }
        })
    }

    /// Per parameter of procedure `routine` of `object`, called from frame `f` with `args` (`values`): what the variable its
    /// caller hands to its `var` Option parameter declared with members shows a subscriber without members
    /// (`shown_members`); `None`: not measured. The variable has the parameter's members, or is a variable of the `var`
    /// section without members, which shows the parameter's (OVMD:611; corpus PR 2651 `MemberlessVariableAndHop_*`).
    pub(crate) fn option_shown_of(
        &mut self,
        object: usize,
        routine: usize,
        args: &[al_ir::Arg],
        values: &[Value],
        f: &mut crate::Frame,
    ) -> Vec<Option<Shown>> {
        use al_ir::Place::{Field, Global, Local};
        let engine = self.engine.clone();
        let program = &engine.program;
        let r = &program.objects[object].routines[routine];
        let caller = &program.objects[f.object].routines[f.routine];
        let declared = |s: usize| s >= caller.params && Some(s) != caller.ret_local;
        (0..r.params.min(args.len()))
            .map(|i| {
                let (Some(true), RtType::Option(d), Some(Value::Option(_, has)), al_ir::Arg::Ref(p)) =
                    (r.by_var.get(i).copied(), &r.locals[i].ty, values.get(i), &args[i])
                else {
                    return None;
                };
                let memberless_local = memberless(has) && matches!(p, Local(s) if declared(*s));
                if memberless(d) || (has != d && !memberless_local) {
                    return None;
                }
                let members = self.shown_members(p, d, f)?;
                // For any subscribers: corpus:"OVM Member Lists Tests"/Event_MembersPublisher_MemberlessSubscriber (a local),
                // OVMC:249 (a global), :196 (a parameter passed by value), :311 (a field without captions). For one static
                // subscriber (tests/al-language/types/enum-option/OptionVarMemberlessDirectCallers.al (OVMD)): a global
                // record's field (:548), a field whose captions are its members (:590), a memberless local (:611).
                let field = |base: &al_ir::Place| matches!(base, Local(s) if declared(*s));
                let any = has == d
                    && match p {
                        Local(s) => declared(*s) || (*s < caller.params && caller.by_var.get(*s) == Some(&false)),
                        Global(_) => true,
                        Field(base, pos) => field(base) && self.field_without_captions(base, *pos, f),
                        _ => false,
                    };
                let one = members == *d
                    && match p {
                        Local(s) => declared(*s),
                        Field(base, _) => {
                            (field(base) || matches!(base.as_ref(), Global(_))) && !self.temporary_record(base, f)
                        }
                        _ => false,
                    };
                let pin = match (any, one) {
                    (true, _) => Pin::Any,
                    (_, true) => Pin::OneStatic,
                    _ => Pin::None,
                };
                Some(Shown { members, pin })
            })
            .collect()
    }

    /// The refusal of a call of event publisher `routine` of `object` that hands `args` (from frame `f`) to its `var` Option
    /// parameters, or an array of them:
    /// - an argument whose declared member list differs from the parameter's, when a subscriber hears the event: runs for the
    ///   callers `heard_publisher_caller` names (the result's flag: an error the call ends in refuses). A call no
    ///   subscriber hears runs for the callers `unheard_publisher_caller` names; the result lists the arguments it keeps,
    ///   whose write-back the call skips (`Session::write_backs`).
    /// - a parameter with members that a subscriber declares without members: the subscriber reads the publisher's members
    ///   (`var_binding`), or the captions of the field the caller handed (`shown_members`). A variable handed on by a `var`
    ///   parameter whose caller a corpus case pins runs for every publisher (`Shown::pinned`); any other argument is
    ///   `heard_publisher_caller`'s.
    pub(crate) fn var_option_publisher_args(
        &mut self,
        object: usize,
        routine: usize,
        args: &[al_ir::Arg],
        values: &[Value],
        f: &mut crate::Frame,
    ) -> Result<(Vec<usize>, Vec<HeardArg>), Signal> {
        let mut kept = Vec::new();
        let mut heard = Vec::new();
        let engine = self.engine.clone();
        let r = &engine.program.objects[object].routines[routine];
        let running = &engine.program.objects[f.object].routines[f.routine];
        for (i, a) in args.iter().enumerate() {
            let Some(slot) = r.locals.get(i) else {
                continue;
            };
            if let (Some(true), al_ir::Arg::Ref(p)) = (r.by_var.get(i).copied(), a)
                && let Some(declared) = option_members(&slot.ty)
                && let Some(has) = option_members(&self.place_type(p, f))
            {
                let other = has != declared;
                // To a publisher no subscriber hears, an element of an array of memberless Options that holds its caller's
                // members too, whatever the parameter's list (OVMU:281).
                let element = memberless(&has)
                    && matches!(p, al_ir::Place::Index(..))
                    && matches!(values.get(i), Some(Value::Option(_, held)) if !memberless(held));
                if !self.publisher_heard(object, routine) {
                    if (other || element) && unheard_publisher_caller(p, &slot.ty, running)? {
                        kept.push(i);
                    }
                    continue;
                }
                let pin = match p {
                    al_ir::Place::Local(s) if running.locals.get(*s).map(|l| &l.ty) == Some(&slot.ty) => {
                        f.option_shown.get(*s).and_then(|s| Some(s.as_ref()?.pin))
                    }
                    _ => None,
                };
                let hop = pin == Some(Pin::Any)
                    || pin == Some(Pin::OneStatic) && self.sole_static_subscriber(object, routine);
                let to_memberless =
                    !other && !memberless(&declared) && self.memberless_subscriber_param(object, routine, &slot.name);
                // A hop is refused by no contract; `heard_finals` checks what comes back.
                let hopped = (to_memberless && hop)
                    .then(|| {
                        HeardArg::hop(i, values.get(i), &declared, pin == Some(Pin::Any), || {
                            self.one_static_pinned_event(object, routine, i, f)
                        })
                    })
                    .flatten();
                if hopped.is_some() {
                    heard.extend(hopped);
                } else if other || to_memberless {
                    heard.push(self.heard_publisher_caller(object, routine, i, p, values.get(i), f)?);
                }
            }
        }
        Ok((kept, heard))
    }

    /// Whether field `pos` of the record at `base` has neither OptionCaption nor OptionCaptionML.
    fn field_without_captions(&self, base: &al_ir::Place, pos: usize, f: &crate::Frame) -> bool {
        self.option_field_is(base, pos, f, Self::option_without_captions)
    }

    /// Whether `pos` of the record at `base` is an Option field of its table for which `check` holds.
    fn option_field_is(
        &self,
        base: &al_ir::Place,
        pos: usize,
        f: &crate::Frame,
        check: fn(&Self, &al_data::TableDef, usize) -> bool,
    ) -> bool {
        let RtType::Record(id, _) = self.place_type(base, f) else {
            return false;
        };
        let Some(Some(t)) = self.engine.tables.get(id as usize) else {
            return false;
        };
        matches!(t.fields.get(pos).map(|d| &d.ty), Some(RtType::Option(_))) && check(self, t, pos)
    }

    /// Whether place `p`, holding `value` and handed directly to `var` parameter `param` of event publisher `object` with
    /// another member list, is a caller the probe measures when a subscriber hears the event: BC binds the parameter as a
    /// procedure's with members, so the subscriber reads the publisher's members and the caller's variable takes back the
    /// ordinal with its own members (main's binding, `ops::convert` in `Session::publish`, and write-back, `written_back`;
    /// corpus probe tests/al-language/types/enum-option/OptionVarMemberlessHeard.al (OVH), on a local BC of the newest
    /// supported major; Base Application's codeunit 5407 hands its memberless NewStatusOption to
    /// OnAfterToProdOrderLineModify). Every cell has a codeunit publisher whose parameter has members and a caller in a
    /// codeunit, holding the members of its declared type: a variable of the running routine's `var` section, with members
    /// or without, of any list length, holding any number and taking back any number a subscriber leaves (OVH:155-173,
    /// :198-214, :444-546; with members, no number below 0 is handed in), and, with the publisher's list length or without
    /// members and an ordinal inside the publisher's list, a parameter passed by value (:262, :265), a named return value
    /// with members (:276), a field of a record of the `var` section, also one with captions (:298-310), of a global record
    /// or of a `var` record parameter, without captions (:313, :315), and an element of an array of the `var` section, with
    /// members or without, or of a global array with members (:338-350). The subscribers' shape does not matter within the
    /// contract `heard_contract` gates: SingleInstance codeunits, both skip flags and two subscribers in either run order
    /// give the same (:548). A number outside the publisher's list that a subscriber leaves in another place refuses after
    /// the call (`heard_finals`).
    /// Refused: a `var` parameter of the running routine handed on, measured to show the subscriber the members of the value
    /// its own caller handed (:268-274), and a global, which its subscribers alias (`Session::publish`), so they would read
    /// its own list where BC shows the publisher's (:232-244); every place, publisher and parameter the cells do not have.
    /// An error raised while a page's event runs refuses too (`heard_publisher_error`).
    /// All of the above is for subscribers with members. A publisher or subscribers without members: `shown_place`.
    fn heard_publisher_caller(
        &mut self,
        object: usize,
        routine: usize,
        i: usize,
        p: &al_ir::Place,
        value: Option<&Value>,
        f: &mut crate::Frame,
    ) -> Result<HeardArg, Signal> {
        let page = self.engine.program.objects[object].kind == al_ir::ObjKind::Page;
        let contract = self.heard_contract(object, routine, i, f);
        let memberless_subscribers = contract.is_some_and(|(_, memberless)| memberless);
        // A page's cells hand only variables of the routine's `var` section (OVHP; `heard_page_place`): the places
        // `heard_place` names `Some(false)` are measured for a codeunit only. The ListPlus cells hand a memberless one.
        let memberless_caller = option_members(&self.place_type(p, f)).is_some_and(|m| memberless(&m));
        let place = self
            .heard_place(object, routine, i, p, value, f)
            .filter(|&(any_number, _)| any_number || !page)
            .filter(|_| contract != Some((HeardPlace::ListPlusOpen, false)) || memberless_caller)
            // Another list than the publisher's: only a variable that shows its members is measured (OVH:298-310 has a field with
            // captions, read by a subscriber with members).
            .filter(|(_, shown)| !memberless_subscribers || shown.is_some());
        let (Some((any_number, shown)), true, Some(Value::Option(handed, held)), RtType::Option(d)) = (
            place,
            contract.is_some(),
            value,
            &self.engine.program.objects[object].routines[routine].locals[i].ty,
        ) else {
            let same = matches!(value, Some(Value::Option(_, held))
                if matches!(&self.engine.program.objects[object].routines[routine].locals[i].ty, RtType::Option(d) if held == d));
            return Err(Signal::unsupported(if memberless_subscribers && same {
                "an event subscriber's `var` Option parameter declared without members, handed the publisher's Option with members from a caller the probe does not measure (not pinned)"
            } else {
                "an Option variable handed directly to an event publisher's `var` Option parameter with another member list, which a subscriber hears, from a place the probe does not measure (assumption var-option-heard-publisher)"
            }));
        };
        let (of_memberless, d, handed) = (memberless(d), d.clone(), *handed);
        let members = match option_members(&self.place_type(p, f)) {
            Some(has) if of_memberless => has.len(),
            _ => d.len(),
        };
        let captions = shown.filter(|s| s != held);
        let pinned = memberless_subscribers
            && !of_memberless
            && !page
            && captions.is_none()
            && self.pinned_direct_place(p, handed, held, &d, f)
            && self.sole_static_subscriber(object, routine);
        if of_memberless {
            assume(Assumption::VarOptionHeardMemberlessPublisher);
        } else if !memberless_subscribers {
            assume(Assumption::VarOptionHeardPublisher);
        } else if !pinned {
            assume(Assumption::VarOptionHeardMemberlessSubscriber);
        }
        if page {
            assume(Assumption::VarOptionHeardPagePublisher);
        }
        Ok(HeardArg {
            i,
            handed,
            members,
            any_number,
            page,
            captions,
            pinned,
        })
    }

    /// Whether the event and the routine that raises it are those of every cell of OptionVarMemberlessHeard.al: an
    /// `IntegrationEvent(false, false)` of a codeunit that declares one `var` Option parameter, not isolated, raised from a
    /// procedure of a codeunit (no trigger, no attribute other than `Test`), or of a page that raises it itself from a place
    /// `heard_page_place` names, whose subscribers are codeunits' static ones, or on a page's measured places manual ones
    /// bound by BindSubscription, that take parameter `i` by `var` with the publisher's member list or do not take it.
    /// The subscribers that take the parameter all declare it with the publisher's list, or all without members (the
    /// result's flag; a codeunit publisher only, raised also from a procedure of a table). They are any number, static or
    /// `Manual` and bound, and run one after another on the same variable (corpus PR 2651 `TwoStaticSubscribers_*`, `ThreeStaticSubscribers_*`, `StaticAndManual_*`,
    /// `ManualOnly_*`); a `Manual`
    /// subscriber that is not bound hears nothing and is never counted (PR 2651 `*_NeverBound_*`, `*_UnboundAgain_*`).
    fn heard_contract(&self, object: usize, routine: usize, i: usize, f: &crate::Frame) -> Option<(HeardPlace, bool)> {
        let program = &self.engine.program;
        let events = &self.engine.events;
        let codeunit = |o: usize| program.objects[o].kind == al_ir::ObjKind::Codeunit;
        let r = &program.objects[object].routines[routine];
        let running = &program.objects[f.object].routines[f.routine];
        let publisher = events.publishers.get(&(object, routine))?;
        let slot = r.locals.get(i)?;
        let options = (0..r.params)
            .filter(|&j| r.by_var.get(j) == Some(&true) && option_members(&r.locals[j].ty).is_some())
            .count();
        let table = program.objects[f.object].kind == al_ir::ObjKind::Table;
        let codeunit_place = codeunit(object)
            && (codeunit(f.object) || table)
            && !running.is_trigger
            && running.attributes.iter().all(|a| a.name.eq_ignore_ascii_case("Test"));
        let place = if codeunit_place {
            HeardPlace::Codeunit
        } else {
            self.heard_page_place(object, f)?
        };
        // Manual subscribers bound by BindSubscription: measured for a codeunit (corpus PR 2651), on a Card's triggers (OVHP:421, the Manual Card cells
        // :859-944) and on the ListPlus page (:984-1051), there only ones that do not take the Option.
        let manual_measured = matches!(
            place,
            HeardPlace::Codeunit | HeardPlace::CardTrigger | HeardPlace::ListPlusOpen
        );
        // The type the first subscriber that takes the parameter declares.
        let mut taken: Option<&RtType> = None;
        // A `Manual` subscriber that is not bound hears nothing (`publisher_heard`).
        let subscribers_measured = events
            .subscribers_now(self.runs_a_test_method(), publisher.object, &publisher.event)
            .is_some_and(|subs| {
                let mut live = subs
                    .iter()
                    .filter(|s| s.can_run(|o| self.is_bound_object(o)))
                    .peekable();
                live.peek().is_some()
                    && live.all(|s| {
                        let sr = &program.objects[s.object].routines[s.routine];
                        let params = &sr.locals[..sr.params.min(sr.locals.len())];
                        let takes = params.iter().any(|l| l.name.eq_ignore_ascii_case(&slot.name));
                        (!s.manual || manual_measured)
                            && (place != HeardPlace::ListPlusOpen || (s.manual && !takes))
                            && s.element.is_empty()
                            && codeunit(s.object)
                            && params.iter().enumerate().all(|(k, l)| {
                                !l.name.eq_ignore_ascii_case(&slot.name)
                                    || (sr.by_var.get(k) == Some(&true) && *taken.get_or_insert(&l.ty) == &l.ty)
                            })
                    })
            });
        let without = |t: &RtType| matches!(t, RtType::Option(m) if memberless(m));
        let memberless_subscribers = taken.is_some_and(without);
        (publisher.kind == crate::events::EventKind::Integration
            && !publisher.include_sender
            && !publisher.global_var_access
            && !publisher.isolated
            && options == 1
            && subscribers_measured
            && (memberless_subscribers || taken.is_none_or(|t| *t == slot.ty))
            && if place == HeardPlace::Codeunit {
                !table || without(&slot.ty) || memberless_subscribers
            } else {
                !without(&slot.ty) && !memberless_subscribers
            })
        .then_some((place, memberless_subscribers))
    }

    /// The place, of those corpus PR 1779 (merged) and its follow-up PR 1798 (open, whose lines these are) measure, from
    /// which page `object` raises its own event (tests/al-language/types/enum-option/OptionVarMemberlessHeardPage.al, OVHP;
    /// al-runner issue 9838; Base Application's page 99000887 "Work Center Load", a ListPlus page, OnOpenPage hands its
    /// memberless PeriodTypeInt to OnBeforeOpenPage), every fact by equality with a cell; `None` for any other place. The
    /// page is open on a route a cell has (`PageState::opened_by_a_cell_route`): OpenView (OVHP:350-438), OpenEdit
    /// (:726), `Page.Run(Id, Rec)` behind TestPage.Trap (:1127) or under a PageHandler (:1183), and
    /// `Page.RunModal(Id, Rec)` under a ModalPageHandler (:1157), the same answers on every route; or the procedure is
    /// called on a page variable that never ran (:409).
    /// - A Card: its OnOpenPage (:350) or OnAfterGetRecord trigger (:366, after TestPage.Next :1320), an
    ///   action's OnAction (:380) ([`HeardPlace::CardTrigger`]); a global procedure without attributes (RaiseAll)
    ///   that a local procedure without parameters calls, which the page's own OnOpenPage calls (:395,
    ///   [`HeardPlace::CardViaLocalFromOpenPage`]), or that a codeunit calls on a page variable (:409,
    ///   [`HeardPlace::CardGlobalFromCodeunit`]); a local procedure without parameters or attributes that an action's
    ///   OnAction calls on OpenView (:1113, al-runner issue 9838's repro, [`HeardPlace::CardLocalFromAction`]).
    /// - A ListPlus page: its OnOpenPage ([`HeardPlace::ListPlusOpen`], :984-1051, :1099, :1271-1306).
    ///
    /// Such a call runs under `var-option-heard-page-publisher` (`heard_publisher_caller`).
    fn heard_page_place(&self, object: usize, f: &crate::Frame) -> Option<HeardPlace> {
        let program = &self.engine.program;
        let o = &program.objects[object];
        if o.kind != al_ir::ObjKind::Page || f.object != object || self.frames.last() != Some(&object) {
            return None;
        }
        let page = o.page.as_ref()?;
        // The page's state: opened on a route a cell has, by OpenView, rows read only by the open and Next, and a page
        // variable that never ran and had no call made on it.
        let (cell_route, open_view, rows_by_open_or_next, fresh_variable) =
            match f.instance.borrow().globals.get(page.curr_page_slot) {
                Some(Value::TestPage(st)) => {
                    let st = crate::pages::st_of(st).borrow();
                    (
                        st.opened_by_a_cell_route(),
                        st.test_open_view(),
                        st.rows_read_by_open_or_next(true),
                        !st.open && !st.ran && st.code_calls.is_empty(),
                    )
                }
                _ => (false, false, false, false),
            };
        let running = &o.routines[f.routine];
        let trigger =
            |r: &al_ir::Routine, name: &str| r.is_trigger && r.container.is_none() && r.name.eq_ignore_ascii_case(name);
        let action = running.is_trigger
            && running.name.eq_ignore_ascii_case("OnAction")
            && running
                .container
                .as_ref()
                .is_some_and(|(section, _)| section == "action");
        // The routine `back` frames below the raising one, unless it is an event publisher's frame.
        let below = |back: usize| {
            let i = self.frames.len().checked_sub(back + 1)?;
            let (o, c) = (self.frames[i], self.call_stack.get(i)?);
            (!c.event).then(|| (o, &program.objects[o].routines[c.routine]))
        };
        let global_procedure = !running.is_trigger && !running.local && running.attributes.is_empty();
        let local_from_action = !running.is_trigger
            && running.local
            && running.params == 0
            && running.attributes.is_empty()
            && below(1).is_some_and(|(o, r)| {
                o == object
                    && r.is_trigger
                    && r.name.eq_ignore_ascii_case("OnAction")
                    && r.container.as_ref().is_some_and(|(section, _)| section == "action")
            });
        let local_from_open_page = below(1)
            .is_some_and(|(o, r)| o == object && !r.is_trigger && r.local && r.params == 0 && r.attributes.is_empty())
            && below(2).is_some_and(|(o, r)| o == object && trigger(r, "OnOpenPage"));
        let place = match self.engine.object_facts[object].page_type_lower() {
            "card" if trigger(running, "OnOpenPage") || trigger(running, "OnAfterGetRecord") || action => {
                Some(HeardPlace::CardTrigger)
            }
            "card" if global_procedure && local_from_open_page => Some(HeardPlace::CardViaLocalFromOpenPage),
            "card" if local_from_action => Some(HeardPlace::CardLocalFromAction),
            "card" if global_procedure => below(1)
                .is_some_and(|(o, _)| program.objects[o].kind == al_ir::ObjKind::Codeunit)
                .then_some(HeardPlace::CardGlobalFromCodeunit),
            "listplus" if trigger(running, "OnOpenPage") => Some(HeardPlace::ListPlusOpen),
            _ => None,
        }?;
        // OnAfterGetRecord: the cells read rows by the open and TestPage.Next (OVHP:1320), not by another row move
        // or by `CurrPage.Update` from the page's own code (the frame below the trigger is not this page's).
        let get_record = trigger(running, "OnAfterGetRecord");
        let read_by_test = !get_record || (rows_by_open_or_next && below(1).is_none_or(|(o, _)| o != object));
        let route = match place {
            // The global procedure's cell calls it on a page variable that never ran.
            HeardPlace::CardGlobalFromCodeunit => fresh_variable,
            // The action's local procedure has an OpenView cell only.
            HeardPlace::CardLocalFromAction => cell_route && open_view,
            _ => cell_route,
        };
        (route && read_by_test).then_some(place)
    }

    /// Whether place `p`, holding `value`, is a caller `heard_publisher_caller` names for parameter `i` of publisher
    /// `routine` of `object`: `None` when it is not, else whether it takes back any number, and the members it shows a
    /// subscriber without members (`None`: not measured).
    fn heard_place(
        &mut self,
        object: usize,
        routine: usize,
        i: usize,
        p: &al_ir::Place,
        value: Option<&Value>,
        f: &mut crate::Frame,
    ) -> Option<(bool, Option<Arc<[String]>>)> {
        use al_ir::Place::{Field, Global, Index, Local};
        let engine = self.engine.clone();
        let r = &engine.program.objects[f.object].routines[f.routine];
        let declared = |s: usize| s >= r.params && Some(s) != r.ret_local;
        let by_var = |s: usize| s < r.params && r.by_var.get(s) == Some(&true);
        let param = &engine.program.objects[object].routines[routine].locals[i].ty;
        let (RtType::Option(d), Some(Value::Option(o, held)), Some(has)) =
            (param, value, option_members(&self.place_type(p, f)))
        else {
            return None;
        };
        if *held != has {
            return None;
        }
        if memberless(d) || has == *d {
            return self.shown_place(p, *o, &has, f).map(|shown| (true, Some(shown)));
        }
        // Under a publisher with members a subscriber without members reads the publisher's (corpus PR 2651 `otherlist`).
        let shown = self.shown_members(p, &has, f).filter(|s| *s == has);
        // OVH:493: a variable of the `var` section holding a number outside the publisher's list, -1 only without members.
        if let Local(s) = p
            && declared(*s)
        {
            return (*o >= 0 || memberless(&has)).then_some((true, shown));
        }
        let past = usize::try_from(*o).map_or(true, |o| o >= d.len());
        if past || !(memberless(&has) || has.len() == d.len()) {
            return None;
        }
        let measured = match p {
            Local(s) if r.ret_local == Some(*s) => !memberless(&has),
            Local(s) => !by_var(*s),
            Field(base, pos) => {
                let measured = match base.as_ref() {
                    Local(s) if declared(*s) => true,
                    Local(s) if by_var(*s) => self.field_without_captions(base, *pos, f),
                    Global(_) => self.field_without_captions(base, *pos, f),
                    _ => false,
                };
                measured && matches!(self.read(base, f), Ok(Value::Record(rec)) if !rec.borrow().temporary)
            }
            Index(base, _) => match base.as_ref() {
                Local(s) => declared(*s),
                Global(_) => !memberless(&has),
                _ => false,
            },
            _ => false,
        };
        measured.then_some((false, shown))
    }

    /// [`Session::heard_place`] for a parameter without members, or with the caller's members and subscribers without:
    /// what place `p`, declared with `members` and holding ordinal `o`, shows them (`shown_members`). It takes back any
    /// number a subscriber leaves (corpus PR 2651 `Places_*`, `TableProcedureRaisesItsGlobal`,
    /// `MemberlessVariableAndHop_*`: 7 and -1 from every place). A number
    /// outside the members is measured as handed only by a `var` parameter (`MemberlessVariableAndHop_*`, `memberless-local=7`).
    fn shown_place(
        &self,
        p: &al_ir::Place,
        o: i32,
        members: &Arc<[String]>,
        f: &crate::Frame,
    ) -> Option<Arc<[String]>> {
        let r = &self.engine.program.objects[f.object].routines[f.routine];
        let by_var = matches!(p, al_ir::Place::Local(s) if *s < r.params && r.by_var.get(*s) == Some(&true));
        let member = usize::try_from(o).is_ok_and(|o| o < members.len());
        if memberless(members) || !(member || by_var) {
            return None;
        }
        self.shown_members(p, members, f)
    }

    /// Whether event publisher `routine` of `object` has a subscriber that can run (a static one, or a `Manual` one while
    /// an instance of its codeunit is bound), or one the run cannot raise (`Registry::is_heard`). A `Manual` subscriber
    /// never bound, or unbound again, hears nothing (corpus:"Test Event Manual Binding"/ManualSubscriber_NotBound_DoesNotFire,
    /// corpus:"Test Event Manual Binding"/ManualSubscriber_Unbind_StopsFiring), so the call is one of a publisher no
    /// subscriber hears (corpus:"OVU Unheard Callers Tests"/ByValueParameter_UnheardPublishers).
    fn publisher_heard(&self, object: usize, routine: usize) -> bool {
        let events = &self.engine.events;
        events
            .publishers
            .get(&(object, routine))
            .is_some_and(|p| events.is_heard(p.object, &p.event, |o| self.is_bound_object(o)))
    }

    fn temporary_record(&mut self, base: &al_ir::Place, f: &mut crate::Frame) -> bool {
        !matches!(self.read(base, f), Ok(Value::Record(rec)) if !rec.borrow().temporary)
    }

    /// Whether place `p`, holding `held` and number `o` and handed directly to a publisher with members `d`, is one the
    /// corpus pins for a subscriber without members (OptionVarMemberlessDirectCallers.al:160-507): it holds the
    /// publisher's members and a number inside them, is of a shape `pinned_place` names and is no field of a temporary
    /// record.
    fn pinned_direct_place(
        &mut self,
        p: &al_ir::Place,
        o: i32,
        held: &Arc<[String]>,
        d: &Arc<[String]>,
        f: &mut crate::Frame,
    ) -> bool {
        let engine = self.engine.clone();
        let r = &engine.program.objects[f.object].routines[f.routine];
        held == d
            && option_members(&self.place_type(p, f)).as_ref() == Some(d)
            && usize::try_from(o).is_ok_and(|o| o < d.len())
            && pinned_place(p, r)
            && !matches!(p, al_ir::Place::Field(base, _) if self.temporary_record(base, f))
    }

    /// Whether argument `i` of event publisher `routine` of `object`, raised from frame `f`, has the event and the raising
    /// object of the one-static-subscriber hop pins (OVMD:548, :590, :611): `heard_contract`'s codeunit contract, raised
    /// from a codeunit.
    fn one_static_pinned_event(&self, object: usize, routine: usize, i: usize, f: &crate::Frame) -> bool {
        self.engine.program.objects[f.object].kind == al_ir::ObjKind::Codeunit
            && self.heard_contract(object, routine, i, f) == Some((HeardPlace::Codeunit, true))
    }

    /// Whether event publisher `routine` of `object` is heard by one subscriber, a static one.
    fn sole_static_subscriber(&self, object: usize, routine: usize) -> bool {
        let events = &self.engine.events;
        let Some(p) = events.publishers.get(&(object, routine)) else {
            return false;
        };
        events
            .subscribers_now(self.runs_a_test_method(), p.object, &p.event)
            .is_some_and(|subs| {
                let mut live = subs.iter().filter(|s| s.can_run(|o| self.is_bound_object(o)));
                matches!((live.next(), live.next()), (Some(s), None) if !s.manual)
            })
    }

    /// Whether a subscriber of event publisher `routine` of `object` declares its parameter `name` an Option without members.
    fn memberless_subscriber_param(&self, object: usize, routine: usize, name: &str) -> bool {
        let events = &self.engine.events;
        let Some(p) = events.publishers.get(&(object, routine)) else {
            return false;
        };
        let program = &self.engine.program;
        events
            .subscribers_now(self.runs_a_test_method(), p.object, &p.event)
            .is_some_and(|subs| {
                subs.iter().filter(|s| s.can_run(|o| self.is_bound_object(o))).any(|s| {
                    let r = &program.objects[s.object].routines[s.routine];
                    r.locals[..r.params.min(r.locals.len())].iter().any(|l| {
                        l.name.eq_ignore_ascii_case(name) && matches!(&l.ty, RtType::Option(m) if memberless(m))
                    })
                })
            })
    }
}
