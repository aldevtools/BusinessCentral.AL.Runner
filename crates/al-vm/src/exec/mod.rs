//! The executable form of a routine: register bytecode (ADR-034, `docs/reviews/2026-10-bytecode-design.md`).
//!
//! A routine's registers are its locals followed by temporaries. Instructions call the shared helpers of the VM. Every statement and expression of the IR has instructions: the
//! compiler returns `None` only when a routine needs more registers than an instruction can name. A value capture runs
//! the captured form (`compile(.., true)`), which adds the statement and loop instructions of ADR-030.
//!
//! , `exec/compile.rs`, `exec/run.rs`, `exec/types.rs`: The executable form (ADR-034), the only
//! executor. `compile` turns a routine of the IR into a `Chunk` of register instructions
//! (`compile(.., true)` is the captured form that value capture runs, ADR-030; `compile_debug` is the
//! debug form, one `Op::DbgHit` after each `Op::Pos`, ADR-048); `run_range` is the loop; `types.rs`
//! is the interface the typed instructions get their static types from. Entry points:
//! `ExecProgram::chunk`, `captured_chunk`, `debug_chunk`, `compile`, `Session::run_chunk`.

mod compile;
mod open_branch;
mod run;
mod types;

use al_ir as ir;
use std::sync::OnceLock;
use std::sync::atomic::{AtomicU64, Ordering};

pub(crate) use compile::compile;

/// An instruction. Registers are `u16`, side-table indexes `u32`. `NONE` marks "no target".
#[derive(Debug, Clone, Copy)]
pub(crate) enum Op {
    /// `d := a` (a clone).
    Move {
        d: u16,
        a: u16,
    },
    /// `d := constant k`.
    Const {
        d: u16,
        k: u32,
    },
    /// `d := constant k`, a Decimal literal beside another Decimal literal in a binary expression, as main builds it: a
    /// literal at the limit keeps its digits (`interp::literal_beside_literal`), so the two give BC's folded value as main
    /// does.
    ConstBesideLiteral {
        d: u16,
        k: u32,
    },
    /// `d := Global i`.
    LoadGlobal {
        d: u16,
        i: u32,
    },
    /// `d := Global i`, the receiver of a builtin that may write it and read nothing it held
    /// (`single_unmeasured::receiver_unread`): when the value is one it reads nothing of (`unread_value`), a write, so the
    /// mark of a single instance is not checked; otherwise a read.
    LoadGlobalUnread {
        d: u16,
        i: u32,
    },
    /// Global `i` is about to be written in place by the next builtin or call (`Clear`, `Get`, a `Find`, `List.Add`, a
    /// `var` argument): the SingleInstance notes count it as a write, not as a read of what it held (ADR-066 amendment 3,
    /// R1). See [`SingleWriteKind`].
    SingleWrite {
        i: u32,
        kind: SingleWriteKind,
    },
    /// `d := read(place p)` (any place: fields, array elements, base globals), read as `how` says.
    ReadPlace {
        d: u16,
        p: u32,
        how: PlaceRead,
    },
    /// Local `i := a`; a Record or a Library value goes through `write` (copy semantics).
    StoreLocal {
        i: u16,
        a: u16,
        p: u32,
    },
    /// `write(place p, a)`.
    StorePlace {
        p: u32,
        a: u16,
        /// The source is a direct FieldRef.Value read and the destination is a record field.
        fr: bool,
        /// The value is a compound assignment (`+=`, `-=`, `*=`, `/=`) into a Decimal record field, which al-sema marks
        /// (`ir::Expr::CompoundFieldValue`): its operator (`Store::AssignCompound`). `None` for an explicit `field := field op x`.
        own: Option<ir::BinOp>,
    },
    /// `place p := a`, `a` the value of a variable of the `var` section stored into an element of an array of memberless
    /// Options (`ir::Expr::VarSectionValue`, `Session::store_var_section`).
    StoreVarSectionValue {
        p: u32,
        a: u16,
    },
    /// `place := a` where `a` may be a Variant and the place is no local: site `s` of `variant_copies` (`variant_copy.rs`). A
    /// local takes `Op::StoreLocal`, whose record goes to the site of its place.
    StoreVariantCopy {
        s: u32,
        a: u16,
    },
    Bin {
        op: ir::BinOp,
        d: u16,
        a: u16,
        b: u16,
    },
    /// `Bin` for an operator with an Integer fast path: two Integers are done here, anything else goes the general way.
    BinI {
        op: ir::BinOp,
        d: u16,
        a: u16,
        b: u16,
    },
    /// `d := Integer v`.
    ConstI {
        d: u16,
        v: i32,
    },
    // ---- typed instructions: the compiler proved both operands Integer (or Boolean) from `types::ExprTypes` ----
    // Each does the work on the unboxed value with no run-time dispatch on the operator. An operand of another kind
    // (an unsound type) takes the generic path and is counted (`typed fallbacks` in `AL_EXEC_REPORT`), so a wrong type
    // never changes a result.
    /// `d := a + b` etc. on Integers; the errors are those of `ops::int_arith`.
    AddInt {
        d: u16,
        a: u16,
        b: u16,
    },
    SubInt {
        d: u16,
        a: u16,
        b: u16,
    },
    MulInt {
        d: u16,
        a: u16,
        b: u16,
    },
    DivInt {
        d: u16,
        a: u16,
        b: u16,
    },
    ModInt {
        d: u16,
        a: u16,
        b: u16,
    },
    /// `d := a + k` (`a - k` is `a + (-k)` for any `k` but `i32::MIN`, which stays `SubInt`).
    AddIntK {
        d: u16,
        a: u16,
        k: i32,
    },
    /// `d := a = b` etc. on Integers, a Boolean.
    EqInt {
        d: u16,
        a: u16,
        b: u16,
    },
    NeInt {
        d: u16,
        a: u16,
        b: u16,
    },
    LtInt {
        d: u16,
        a: u16,
        b: u16,
    },
    LeInt {
        d: u16,
        a: u16,
        b: u16,
    },
    GtInt {
        d: u16,
        a: u16,
        b: u16,
    },
    GeInt {
        d: u16,
        a: u16,
        b: u16,
    },
    /// Jumps to `t` unless `a = b` etc. on Integers (a compare and `JumpIfNot` in one, no Boolean register).
    JumpUnlessEqInt {
        a: u16,
        b: u16,
        t: u32,
    },
    JumpUnlessNeInt {
        a: u16,
        b: u16,
        t: u32,
    },
    JumpUnlessLtInt {
        a: u16,
        b: u16,
        t: u32,
    },
    JumpUnlessLeInt {
        a: u16,
        b: u16,
        t: u32,
    },
    JumpUnlessGtInt {
        a: u16,
        b: u16,
        t: u32,
    },
    JumpUnlessGeInt {
        a: u16,
        b: u16,
        t: u32,
    },
    /// `JumpIfNot` on a register proven Boolean.
    JumpIfNotBool {
        a: u16,
        t: u32,
    },
    NotBool {
        d: u16,
        a: u16,
    },
    AndBool {
        d: u16,
        a: u16,
        b: u16,
    },
    OrBool {
        d: u16,
        a: u16,
        b: u16,
    },
    XorBool {
        d: u16,
        a: u16,
        b: u16,
    },
    Un {
        op: ir::UnOp,
        d: u16,
        a: u16,
    },
    Convert {
        d: u16,
        a: u16,
        t: u32,
    },
    /// `Convert` of a `FieldRef.Value()` result into a Text or Code variable or by-value parameter: a number is its Format
    /// text and an Enum or an Option its caption (`fieldref_value_text`), anything else converts as `Convert` does.
    ConvertFieldValue {
        d: u16,
        a: u16,
        t: u32,
        /// The slot of a Date, Time or DateTime variable that takes the value (`fieldref_value_temporal`); None otherwise.
        slot: Option<al_builtins::fieldref_value_temporal::TemporalSlot>,
        /// Where the value goes (`FieldValueSite`).
        site: FieldValueSite,
    },
    Jump {
        t: u32,
    },
    JumpIfNot {
        a: u16,
        t: u32,
    },
    /// The stop flag is checked at each round of a loop (`while`, `repeat`, `for`, `foreach`); `run_chunk` checks it at
    /// each call of a routine.
    CheckStop,
    /// `d := the position of the call stack's top` (a loop remembers its line).
    SavePos {
        d: u16,
    },
    RestorePos {
        a: u16,
    },
    Pos {
        p: u32,
    },
    /// The start of a `for` loop: the start value goes into the loop variable before the end bound is evaluated.
    ForStart {
        s: u32,
    },
    ForInit {
        s: u32,
    },
    ForTest {
        s: u32,
        t: u32,
    },
    ForSet {
        s: u32,
    },
    ForNext {
        s: u32,
    },
    Call {
        s: u32,
        d: u16,
    },
    Builtin {
        s: u32,
        d: u16,
    },
    /// `d := a[b]` for a text `a` (the UTF-16 code unit at position `b`).
    CharAt {
        d: u16,
        a: u16,
        b: u16,
    },
    /// Register `r` holds the value of a record field read that is about to be stored in a Variant that is not local: a
    /// Blob moves as `Session::field_read_into_variant` says.
    BlobFieldRead {
        r: u16,
        read: crate::blob_transfer::FieldRead,
    },
    /// `S += x`: `old` holds the value `S` had before `x` was evaluated, `a` holds `x`.
    AppendText {
        s: u32,
        old: u16,
        a: u16,
    },
    /// Jumps to `t` when `ops::compare(a, b)` is Equal / Less / Greater (the tests of a `case` label and of `in [...]`).
    JumpEq {
        a: u16,
        b: u16,
        t: u32,
    },
    JumpLt {
        a: u16,
        b: u16,
        t: u32,
    },
    JumpGt {
        a: u16,
        b: u16,
        t: u32,
    },
    DotNet {
        s: u32,
        d: u16,
    },
    /// `d := ThisInstance` (the running object).
    ThisInstance {
        d: u16,
    },
    /// `d := BaseInstance` (the base object of an extension).
    BaseInstance {
        d: u16,
    },
    /// An operation on one value whose other parameters are in the side table `aux`.
    Aux {
        s: u32,
        d: u16,
        a: u16,
    },
    /// The arguments of a TryFunction call whose result is used are evaluated inside the try: the code up to `end`
    /// (the `Call`) evaluates them; an error there is trapped as the call's error would be, `d` gets false and the
    /// code goes on after the call (errors/CtErrorLeads.al:76-93, :550-570 Item27_TryFunction_ArgumentRaises).
    TryArgs {
        end: u32,
        d: u16,
        /// The call is itself inside the arguments of another such call (`compile/late_interface_args.rs`).
        nested: bool,
    },
    /// `asserterror`: the body is the code up to `end`; a caught error rolls back, anything else leaves as it would.
    /// `lone`: what the body is when it is one statement ([`LoneBody`]).
    Assert {
        end: u32,
        from: u16,
        lone: LoneBody,
    },
    /// `foreach`: evaluates the collection in `a` once into the items held in the site's register.
    ForeachInit {
        s: u32,
    },
    /// The next item into the loop variable, or a jump to `t` when the items are used up.
    ForeachNext {
        s: u32,
        t: u32,
    },
    /// Resolves the target of the interface call whose site comes next, in the receiver's register, before the arguments run.
    IfaceResolve {
        r: u16,
        s: u32,
    },
    IfaceCall {
        s: u32,
        d: u16,
    },
    /// Lets go of a temporary whose value nobody reads.
    Clear {
        a: u16,
    },
    /// The statement marker `p` ran: the debugger may stop before the statement (ADR-048). Only in the debug form.
    DbgHit {
        p: u32,
    },
    // ---- value capture and iteration tracking (ADR-030): only in the captured form of a routine ----
    /// A statement marker ran: the statement is one of the open loops' pass.
    CapHit {
        p: u32,
    },
    /// The statement after the marker `p` begins.
    CapBegin {
        p: u32,
    },
    /// The statement ended without an error: the locals it wrote or changed are recorded (site `s`).
    CapEnd {
        s: u32,
    },
    /// A `break` or `continue` leaves a statement: it is no longer open, and nothing is recorded.
    CapPop,
    /// A loop statement starts; `d` gets its id (an Integer) or Null when nothing is tracked.
    CapLoopEnter {
        d: u16,
    },
    /// A pass of the loop in `a` starts.
    CapLoopPass {
        a: u16,
    },
    /// The loop in `a` ends.
    CapLoopExit {
        a: u16,
    },
    /// A builtin the VM runs on operands it holds itself (subscriptions, `CurrFieldNo`, `ClearAll`, `ApplicationArea`).
    Special {
        s: u32,
        d: u16,
    },
    /// `d := ` an error the code was lowered to raise (`Refused`, `Fail`, a builtin nothing implements).
    Fault {
        k: u32,
    },
    /// Forgets the null string a .NET call left (before the operand of a `DotNetCoerce` or `DotNetOperand` is evaluated).
    DotNetClear,
    /// `d := the .NET value a coerced to type t`.
    DotNetCoerce {
        d: u16,
        a: u16,
        t: u32,
    },
    /// `d := the operand a settled for its use h`.
    DotNetOperand {
        d: u16,
        a: u16,
        h: ir::OperandUse,
    },
    /// An assumption of an unprobed behavior ran (`Stmt::Assume`).
    Assume {
        a: al_builtins::assumptions::Assumption,
    },
    /// `Exit()`.
    Ret,
    /// `Exit(a)`.
    RetVal {
        a: u16,
    },
    /// A `break` or `continue` outside every loop of this routine: the signal goes to the caller.
    RaiseBreak,
    RaiseContinue,
}

impl Op {
    /// `Op::ConvertFieldValue` of a value that goes into no Date, Time or DateTime variable.
    fn convert_field_value(d: u16, a: u16, t: u32, site: FieldValueSite) -> Op {
        Op::ConvertFieldValue {
            d,
            a,
            t,
            slot: None,
            site,
        }
    }
}

/// What an `asserterror` body is when it is one statement and nothing else (`Op::Assert`).
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) enum LoneBody {
    /// More than one statement, or one of another kind.
    No,
    /// One `FieldRef.Value` write (`fieldref_value_into::lone_write`).
    FieldRefWrite,
    /// One `Insert(true)` on a Record variable in its statement form (`records::insert_buffer::lone_insert`).
    Insert,
    /// One `StartSession(SessionId, CodeunitId)` in its statement form (`started_open::lone_start`).
    StartSession,
}

impl LoneBody {
    pub(crate) fn of(body: &[ir::Stmt]) -> Self {
        if crate::fieldref_value_into::lone_write(body) {
            LoneBody::FieldRefWrite
        } else if crate::records::lone_insert(body) {
            LoneBody::Insert
        } else if crate::started_open::lone_start(body) {
            LoneBody::StartSession
        } else {
            LoneBody::No
        }
    }
}

/// Where the value of an `Op::ConvertFieldValue` goes.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) enum FieldValueSite {
    /// A place no probe measured for a Date, Time or DateTime into a number: such a value refuses there
    /// (`fieldref_value_temporal::temporal_into_number`).
    Other,
    /// A place FvcTemporalIntoNumberPlaces.al measured: an assignment, `exit`, a by-value argument of a local procedure
    /// of the same object without attributes on the current instance, and `List.Add` (`Compiler::mark_measured`).
    Measured,
    /// `exit(FR.Value())` into a Text or Code return (`fieldref_value_text::fieldref_value_at_exit`).
    TextExit,
}

/// How `Op::ReadPlace` reads its place.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) enum PlaceRead {
    /// An expression reads the place as a value (`Expr::Load`).
    Value,
    /// The place is taken by reference (`Session::read_place`).
    Reference,
    /// A Media or MediaSet field taken by reference as the receiver of this builtin (`Session::read_media_receiver`).
    MediaReceiver(al_builtins::builtin_id::BuiltinId),
}

pub(crate) struct CallSite {
    pub object: usize,
    pub routine: usize,
    pub instance: Option<u16>,
    pub arg_regs: Vec<u16>,
    /// The IR arguments with the value expressions blanked: only the by-reference places matter after the call.
    pub args: Vec<ir::Arg>,
    pub try_call: bool,
    /// The arguments that are a record field read whose static type is none of the scalar ones
    /// (`blob_transfer::FieldRead`), by argument index: a Blob among them moves into a by-value Variant parameter as
    /// `Session::call_field_reads` says. Empty for almost every call.
    pub field_reads: Box<[(u16, crate::blob_transfer::FieldRead)]>,
    /// The by-value arguments that are a plain local Record variable of the calling routine (not a parameter), by
    /// argument index (`records::Session::by_value_arg_origins`). Empty for almost every call.
    pub local_values: Box<[u16]>,
    /// The instance is `CurrPage.<part>.Page` of the calling page (`records::Session::flow_filtered_page_call`).
    pub own_part: bool,
    /// The by-value arguments that are a `var` Record parameter of the calling routine or a procedure's Record result
    /// (`variant_copy::record_params`). Empty for almost every call.
    pub record_params: Box<[(u16, crate::variant_copy::RecordArg)]>,
}

/// How `Op::SingleWrite` writes its global.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) enum SingleWriteKind {
    /// A write replaces the value without using it (`Get`, `Init`, a `Find`, `Clear`, `G := x` where `x` is made without
    /// `G`): after a guard, the refill.
    Replace,
    /// As `Modify`, only when the global holds a temporary record (`Insert`, `Delete`).
    ModifyTemp,
    /// A write that may keep or use what the global held: a `var` argument, `List.Add`, `Dictionary.Set` (the other
    /// entries stay, so it is never the refill of a guard).
    Modify,
}

pub(crate) struct BuiltinSite {
    pub id: al_builtins::builtin_id::BuiltinId,
    /// A builtin the VM runs itself (`Session::vm_class_call`) instead of a registered native.
    pub vm_class: bool,
    pub native: Option<al_builtins::native::NativeFn>,
    pub class: al_builtins::builtin_id::Class,
    pub receiver: Option<u16>,
    /// The receiver (without one, the `var` argument) is read from a place (a variable, an element, a
    /// field), not the return value of a call.
    pub receiver_place: bool,
    pub receiver_arg: Option<ir::Arg>,
    /// The global the builtin writes in place (see `Op::SingleWrite`): its refill is noted after the call.
    pub single_write: Option<u32>,
    pub arg_regs: Vec<u16>,
    pub args: Vec<ir::Arg>,
    pub ret_used: bool,
    /// A registered native whose receiver and arguments are all values (nothing is written back) and that has no
    /// special handling in `run_builtin`: it runs on the short path (`Session::run_plain_builtin`).
    pub plain: bool,
    /// `InStream.Read`, `OutStream.Write`, `TextBuilder.Append` or `AppendLine` on a local variable, with at most two
    /// arguments: that local. While it holds such a handle the native runs on the local in place
    /// (`Session::run_in_place_builtin`).
    pub in_place_local: Option<u16>,
    /// When the call runs `Session::temp_blob_share_guard` first (`temp_blob_share::site_check`).
    pub temp_blob: crate::temp_blob_share::SiteCheck,
    /// A static `Page.Run` whose record is written as a Variant (`unopened_refs::page_run_names_variant`). Never `plain`.
    pub page_run_variant: bool,
}

pub(crate) enum AuxSite {
    InterfaceTest {
        objects: Vec<u32>,
        cast: bool,
    },
    EnumImpl {
        by_ordinal: Vec<(i32, usize)>,
        unknown: Option<usize>,
        cast_index: Option<u32>,
    },
    Control {
        control: usize,
        runtime: bool,
    },
    FieldOf {
        pos: usize,
    },
    /// `Call()[i]`: the array is the operand; the registers hold its indexes, in order. `dims` are the array's dimensions.
    IndexOf {
        dims: Vec<u32>,
        indexes: Vec<u16>,
    },
    QueryColumn {
        column: usize,
    },
    /// The value a `:=` stores into `var` parameter `i` (`Session::var_param_store`): checked before the store for a
    /// Decimal one (`store`: which write, `var_decimal_field::store_kind`), and noting the write.
    VarParam {
        i: u16,
        store: Option<al_builtins::ops::VarStore>,
    },
    /// The value of `place`, which a call binds to a `var` Variant parameter: noted when the place is a RecordRef
    /// (`VariantRefs::note_bound_to_var`).
    IntoVarVariant {
        place: ir::Place,
    },
    /// `--tdd` (ADR-051 decision 4): the initial value of `ty` (`Null` for a statement), noting that the stub ran.
    TddStub {
        stub: String,
        ty: Option<al_builtins::value::RtType>,
    },
    /// The value, unless it is a text longer than `max` (`ir::Expr::TddFit` under `--tdd`, ADR-051 decision 10, and
    /// `ir::Expr::FitOrRefuse`). It notes nothing as reached.
    Fit {
        max: u32,
        why: String,
    },
    /// The interface value in `a`, whose read for a parameter waits for the later arguments (`compile/late_interface_args.rs`):
    /// at its place, or read after them with the register of the first value in `early` (`interfaces::note_late_read`).
    InterfaceWaits {
        early: Option<u16>,
    },
    /// A comparison under `or` (`compile/discarded_operand.rs`): the operand in `a` and the one in `right`, each a record
    /// whose field `*_pos` is read or, without a position, the value (`Session::held_back_compare`).
    HeldBackCompare {
        op: ir::BinOp,
        left_pos: Option<usize>,
        right: u16,
        right_pos: Option<usize>,
    },
    /// `or` of the comparison of a `HeldBackCompare` in `a` and the operand in `other` (`records::discarded_xrec_read::joined`).
    HeldBackOr {
        other: u16,
    },
}

/// What a `Fault` raises.
pub(crate) enum FaultKind {
    Unsupported(String),
    Error {
        message: String,
        code: String,
    },
    /// A call of a control add-in procedure: the error the add-in that was never created raises (`ir::Expr::ControlAddInCall`).
    ControlAddIn(crate::control_add_in::Call),
}

pub(crate) struct SpecialSite {
    pub id: al_builtins::builtin_id::BuiltinId,
    /// The record a `CurrFieldNo` belongs to.
    pub place: Option<ir::Place>,
    pub arg: Option<u16>,
    pub ret_used: bool,
}

pub(crate) struct ForeachSite {
    pub var: ir::Place,
    pub coll: u16,
    /// Registers that hold the items (a `Value::Array`) and the next position (an `Integer`).
    pub items: u16,
    pub at: u16,
    /// Registers that hold the List being run over and its version at the start: a change to the list ends the loop with an error
    /// (corpus:"LT ClT Ref Semantics"/Foreach_ListAddWhileIterating).
    pub watch: u16,
    pub ver: u16,
    /// The collection when it is a variable (the text of the error of a .NET variable that holds nothing).
    pub collection: Option<ir::Expr>,
    pub cap_loop: Option<u16>,
}

pub(crate) struct IfaceSite {
    pub targets: Vec<(usize, usize)>,
    pub recv: u16,
    pub arg_regs: Vec<u16>,
    pub args: Vec<ir::Arg>,
    /// As [`CallSite::record_params`].
    pub record_params: Box<[(u16, crate::variant_copy::RecordArg)]>,
}

pub(crate) struct AppendSite {
    pub place: ir::Place,
    pub max: Option<u32>,
}

pub(crate) struct DotNetSite {
    pub ty: Option<usize>,
    /// The declared DotNet type (index into `dotnet_types`) of the variable a call's result is stored into, when the call is
    /// the whole right side of the assignment: the type argument of a generic-only method (`dotnet_apply`).
    pub result_ty: Option<usize>,
    pub op: ir::DotNetOp,
    pub recv: Option<u16>,
    pub arg_regs: Vec<u16>,
    pub args: Vec<ir::Arg>,
    /// The call is the collection of a `foreach`: the position of the first statement of its body, where an error the call
    /// raises is reported (`Compiler::foreach`).
    pub header_pos: Option<u32>,
}

pub(crate) struct ForSite {
    pub var: ir::Place,
    pub down: bool,
    pub from: u16,
    pub to: u16,
    /// Registers that hold the counter and the last value, as `Value::BigInteger`.
    pub i: u16,
    pub end: u16,
    /// The counter is a local of type Integer: the round-trip through `write` and `read` is a plain store and load.
    pub int_local: Option<u16>,
    /// The register that holds the capture's id of this loop (the captured form of a routine).
    pub cap_loop: Option<u16>,
}

/// A statement a capture watches: its marker, the locals it writes and the field it assigns by its shape.
pub(crate) struct CapSite {
    pub pos: u32,
    pub writes: Vec<usize>,
    /// The record local and the position of the field (`capture::assigned_field`).
    pub field: Option<(usize, usize)>,
}

/// The compiled form of one routine.
pub(crate) struct Chunk {
    pub code: Vec<Op>,
    pub cap_sites: Vec<CapSite>,
    pub consts: Vec<ir::Const>,
    pub places: Vec<ir::Place>,
    pub types: Vec<al_builtins::value::RtType>,
    pub calls: Vec<CallSite>,
    pub builtins: Vec<BuiltinSite>,
    pub fors: Vec<ForSite>,
    pub appends: Vec<AppendSite>,
    /// The `if` and `case` statements an unknown comparison may leave open, in code order.
    pub open_branches: Vec<open_branch::OpenBranch>,
    pub dotnets: Vec<DotNetSite>,
    pub aux: Vec<AuxSite>,
    pub foreachs: Vec<ForeachSite>,
    pub specials: Vec<SpecialSite>,
    pub faults: Vec<FaultKind>,
    pub ifaces: Vec<IfaceSite>,
    pub variant_copies: Vec<crate::variant_copy::VariantCopySite>,
    /// Registers `0..nlocals` are the routine's locals.
    pub nlocals: u16,
    /// Temporaries after the locals.
    pub temps: u16,
    /// The slots of the report variables the routine declares (not its parameters), for `Frame::declared_reports`. Empty
    /// for almost every routine.
    pub report_locals: Vec<usize>,
}

/// One lazily built chunk per routine, per object. The table is sized from the object heads, so building it makes no
/// object of the program (ADR-054).
type ChunkTable = Vec<Vec<OnceLock<Option<Box<Chunk>>>>>;

fn chunk_table(program: &ir::Program) -> ChunkTable {
    program
        .objects
        .heads()
        .iter()
        .map(|h| (0..h.routine_count).map(|_| OnceLock::new()).collect())
        .collect()
}

/// The chunks of a program, compiled the first time a routine is called (every routine runs as bytecode).
pub(crate) struct ExecProgram {
    chunks: ChunkTable,
    /// The captured form of a routine (value capture and iteration tracking), built on first use by a capture.
    captured: ChunkTable,
    /// The form a frame with a carried binding runs (`compile::compile_kept`), built on first use by such a frame. The table
    /// itself is built on first use too, as for `debug`.
    kept: OnceLock<ChunkTable>,
    /// The debug form of a routine (ADR-048), built on first use by a session with a debugger. The table itself is
    /// built on first use too, so a run without a debugger does not allocate it.
    debug: OnceLock<ChunkTable>,
}

impl ExecProgram {
    pub(crate) fn new(program: &ir::Program) -> ExecProgram {
        ExecProgram {
            chunks: chunk_table(program),
            captured: chunk_table(program),
            kept: OnceLock::new(),
            debug: OnceLock::new(),
        }
    }

    /// The captured form of routine `routine` of object `object` .
    pub(crate) fn captured_chunk(&self, program: &ir::Program, object: usize, routine: usize) -> Option<&Chunk> {
        self.captured[object][routine]
            .get_or_init(|| compile(program, object, routine, true).map(Box::new))
            .as_deref()
    }

    /// The chunk a frame of routine `routine` of object `object` runs: the form that keeps carried lists
    /// (`compile::compile_kept`) when `kept` holds a true (a parameter is bound to a value that carries another list or none),
    /// else the plain one.
    pub(crate) fn frame_chunk(
        &self,
        program: &ir::Program,
        object: usize,
        routine: usize,
        kept: &[bool],
    ) -> Option<&Chunk> {
        if !kept.contains(&true) {
            return self.chunk(program, object, routine);
        }
        let table = self.kept.get_or_init(|| chunk_table(program));
        table[object][routine]
            .get_or_init(|| compile::compile_kept(program, object, routine).map(Box::new))
            .as_deref()
    }

    /// The debug form of routine `routine` of object `object` (ADR-048).
    pub(crate) fn debug_chunk(&self, program: &ir::Program, object: usize, routine: usize) -> Option<&Chunk> {
        let table = self.debug.get_or_init(|| chunk_table(program));
        table[object][routine]
            .get_or_init(|| compile::compile_debug(program, object, routine).map(Box::new))
            .as_deref()
    }

    /// The chunk of routine `routine` of object `object`, if it compiles.
    pub(crate) fn chunk(&self, program: &ir::Program, object: usize, routine: usize) -> Option<&Chunk> {
        self.chunks[object][routine]
            .get_or_init(|| {
                let c = compile(program, object, routine, false)?;
                STATS.routines.fetch_add(1, Ordering::Relaxed);
                Some(Box::new(c))
            })
            .as_deref()
    }
}

/// Whether the counters count (`AL_EXEC_REPORT=1`), read once.
pub(crate) fn counting() -> bool {
    static ON: OnceLock<bool> = OnceLock::new();
    *ON.get_or_init(|| std::env::var_os("AL_EXEC_REPORT").is_some())
}

/// Process-wide counters for the fallback report (`AL_EXEC_REPORT=1`).
pub(crate) struct Stats {
    pub routines: AtomicU64,
    pub bytecode_calls: AtomicU64,
    /// Typed instructions that met an operand of another kind (a local that holds a value of another kind than its declared one, for example an Integer variable that a List Get filled with a BigInteger; the generic path gives the result).
    pub typed_fallbacks: AtomicU64,
}

pub(crate) static STATS: Stats = Stats {
    routines: AtomicU64::new(0),
    bytecode_calls: AtomicU64::new(0),
    typed_fallbacks: AtomicU64::new(0),
};

/// One line for the report: routines compiled, calls by form, typed instructions that fell back.
pub fn report() -> String {
    let g = |a: &AtomicU64| a.load(Ordering::Relaxed);
    format!(
        "exec: {} routines compiled; calls: {} bytecode; typed fallbacks: {}",
        g(&STATS.routines),
        g(&STATS.bytecode_calls),
        g(&STATS.typed_fallbacks),
    )
}

/// The instructions the bytecode compiler emits for a routine, one `Debug` text each (tests of instruction selection).
pub fn disassemble(program: &ir::Program, object: usize, routine: usize) -> Option<Vec<String>> {
    let c = compile(program, object, routine, false)?;
    Some(c.code.iter().map(|op| format!("{op:?}")).collect())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn an_instruction_is_small() {
        assert!(std::mem::size_of::<Op>() <= 16, "{}", std::mem::size_of::<Op>());
    }
}
