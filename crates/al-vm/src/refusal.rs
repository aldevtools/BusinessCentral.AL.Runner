//! This crate's refusal keys (ADR-071): `keys` and `ALL`, made by `al_builtins::refusal_keys!` from the files of
//! `src/refusals/` (`build.rs`). Entry points: `keys`, `ALL`.

use al_builtins::refusal_keys;

include!(concat!(env!("OUT_DIR"), "/refusal_registry.rs"));
