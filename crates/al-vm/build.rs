//! Collects this crate's refusal keys (ADR-071), one file per key in `src/refusals/<key>.rs`, into one
//! `refusal_keys! { ... }` invocation that `src/refusal.rs` includes (the collection of `al-builtins/build_collect.rs`).

include!("../al-builtins/build_collect.rs");

fn main() {
    collect("src/refusals", "refusal_keys", "refusal_registry.rs");
}
