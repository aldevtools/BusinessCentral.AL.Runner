//! Running test codeunits and reading the result: the part of the corpus harness that a user
//! command line shares with it (ADR-016 section 2). Loads apps, resolves dependency apps,
//! compiles, runs each test codeunit on a session of its own, and keeps one outcome per test.
//! The oracle, the pass-rate report and the ratchet stay in `al-test-cli`.
//!
//! Running test codeunits and reading the result, shared by `al-test-cli` and `alrunner-cli` (ADR-016
//! section 2). `Outcome` and `CaseId` live here. Entry points: `Outcome`, `CaseId`.

pub mod affected;
pub mod baseline;
pub mod baseline_cache;
mod baseline_roots;
pub mod cache_gc;
pub mod capture;
pub mod company_data;
mod company_open_marks;
pub mod compile_cache;
pub mod coverage;
mod cpuclock;
pub mod crash;
pub mod deps;
pub mod disabled;
pub mod discover;
pub mod dotnet;
pub mod dotnet_env;
pub mod dotnet_runtime;
mod effect_check;
pub mod emit_version;
pub mod events;
pub mod explain;
pub mod flagged;
pub mod host;
pub mod impact_static;
pub mod impact_trace;
pub mod install;
pub mod install_orders;
mod install_ranks;
mod install_reach;
mod install_reliance;
pub mod isolation;
pub mod junit;
pub mod license;
mod login;
mod login_ask_cache;
mod login_enum_list_cache;
mod login_memo;
mod login_replay;
mod login_start;
mod login_value_types;
mod login_wrapper_cache;
pub mod observe;
mod open_order_apps;
mod partner_login;
pub mod profiling;
pub mod reach;
pub mod refusals;
pub mod report_render;
pub mod report_render_pieces;
pub mod runtime;
pub mod seed;
pub mod stability;
mod started_open;
mod stopped_state;
pub mod switches;
pub mod target;
pub mod test_suites;
pub mod workspace_cache;
mod write_reach;

/// Stack of the thread a front end runs the whole run on (`al-runner`, `al-test-cli`), and of every thread of the
/// compile's own rayon pool (`runtime::compile_halt`): the checker and the lowerer recurse once per level of the code's
/// nesting, operands of a chain of binary operators included, and an AL call nests native frames of the bytecode loop.
/// The depth is bounded by the source (the longest chain in Base Application 28 has 1,374 operands, a few MB of
/// stack in a release build).
pub const RUNNER_STACK: usize = 512 << 20;

/// What one test did.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum Outcome {
    Pass,
    /// The runtime ran the case and it failed (assertion or runtime error).
    Fail(String),
    /// The runtime could not run the case: compile-time unsupported, or no runtime yet.
    NotRun(String),
    /// The test was skipped as BC skips it: the test runner's OnBeforeTestRun answered false, so neither its body nor
    /// OnAfterTestRun ran (corpus:"LT RP Reader"/P1_FalseFromOnBeforeTestRun; `docs/adr/059-test-framework-results.md`
    /// decision 1, note of 2026-12-01). Not a pass, a failure or a refusal.
    Skipped(String),
}

impl Outcome {
    /// Whether a stored result of this kind is a failure the next `--affected` run reports again: a failure or a refusal.
    /// A pass is not, and neither is a skip by the test runner (not a failure, `Outcome::Skipped`).
    pub fn is_failing(&self) -> bool {
        matches!(self, Outcome::Fail(_) | Outcome::NotRun(_))
    }
}

/// A test: its codeunit id and procedure name.
#[derive(Debug, Clone, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct CaseId {
    pub codeunit: u32,
    pub name: String,
}
pub use al_builtins::assumptions;
pub use al_builtins::native::UNTRACKED_CALL_STACK;
