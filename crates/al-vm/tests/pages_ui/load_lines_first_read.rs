//! The Which of the first OnFindRecord of the load lines of a ListPlus host (al-runner issue 11673,
//! `pages/open/load_lines_which.rs`): a small form of the hosts of corpus PR 2661 (CardParts) and corpus PR 2039
//! (ListParts), pages/extensions/ModifyVariableControlLoadPartReads.al, until the corpus pin has the cells. Each run logs
//! the Which of each part and fails unless it is the one its name's shape gets.

use al_builtins::assumptions::{self, Assumption};
use al_testkit::{AppSource, Built};

fn built() -> Built {
    let app = |id: &str, dependencies: Vec<String>, source: &str| AppSource {
        id: id.into(),
        name: id.into(),
        dependencies,
        files: vec![(format!("{id}.al"), source.into())],
    };
    Built::new(al_testkit::compile_apps(vec![
        app("base", vec![], include_str!("load_lines_first_read_base.al")),
        app("ext", vec!["base".into()], include_str!("load_lines_first_read_ext.al")),
    ]))
}

/// Whether the run of `routine` passed through the assumption; panics when the Which it logged is not its shape's.
fn assumed(routine: &str) -> bool {
    assumptions::clear_hits();
    built()
        .run_in("NB Tests", routine)
        .unwrap_or_else(|e| panic!("{routine}: {e:?}"));
    assumptions::take_hits().contains(&Assumption::ListplusLoadLinesFirstReadForward)
}

#[test]
fn the_probed_hosts_ask_forward() {
    for routine in ["Cards_OpenEdit", "Lists_OpenEdit"] {
        assert!(assumed(routine), "{routine}");
    }
}

#[test]
fn another_shape_keeps_mains_answer() {
    for routine in ["CardsAndLists", "HostCodeCallsLines"] {
        assert!(!assumed(routine), "{routine}");
    }
}
