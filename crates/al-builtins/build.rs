//! Collects the entries of the assumption registry, one file per entry in `src/assumptions/<id>.rs`, into one
//! `registry! { ... }` invocation that `src/assumptions.rs` includes. One file per entry keeps two pull requests
//! that each add an assumption from touching the same lines (`tools/assumption_merge_check.sh`).
//!
//! The same for this crate's refusal keys (ADR-071): `src/refusals/<key>.rs` into one `refusal_keys! { ... }`
//! invocation that `src/refusal.rs` includes.

fn main() {
    collect("src/assumptions", "registry", "assumption_registry.rs");
    collect("src/refusals", "refusal_keys", "refusal_registry.rs");
}

include!("build_collect.rs");
