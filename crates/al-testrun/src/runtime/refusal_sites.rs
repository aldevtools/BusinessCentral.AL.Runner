//! Where each not-run test of a codeunit was refused, for the `--output-json` row (al-runner issue 9971): the routines the
//! refusal left from (`Session::refusal_site`, kept with tracing off too) or the routine a refusal decided before the run
//! belongs to. The text is `explain.rs`'s (`detail`, `describe_refused`), the one owner of the `--explain` stack; tests
//! refused at the same place share one `Arc` (a suite of thousands of refused tests at a few places stays small).
//! Entry points: [`RefusalSites::note`], [`RefusalSites::of`], [`RefusalSites::move_onto`].

use crate::explain::{self, TestDetail};
use al_vm::FaultFrame;
use std::collections::HashMap;
use std::sync::Arc;

type Place = (Vec<FaultFrame>, Option<(usize, usize)>);

/// The refusal sites of one codeunit's run. A name has one entry: a test refused again (a retry or rerun of the same name)
/// replaces its earlier site, so the event row and the final result name the same place.
#[derive(Default)]
pub(crate) struct RefusalSites {
    by_place: HashMap<Place, Arc<TestDetail>>,
    by_test: HashMap<String, Arc<TestDetail>>,
}

impl RefusalSites {
    /// Test `name` was refused: `site` is the stack the refusal left from (outermost first, empty when none was
    /// recorded), `refused_in` the routine a refusal decided before the run belongs to. Nothing is kept when neither names a place.
    pub(crate) fn note(
        &mut self,
        lowered: &al_sema::lower::Lowered,
        name: &str,
        site: &[FaultFrame],
        refused_in: Option<(usize, usize)>,
    ) {
        self.note_with(name, site, refused_in, || {
            let mut d = explain::detail(&lowered.program, site, None);
            d.refused_in = refused_in.map(|(o, r)| explain::describe_refused(lowered, o, r));
            d
        });
    }

    /// [`Self::note`] with the text of a new place built by `describe`.
    fn note_with(
        &mut self,
        name: &str,
        site: &[FaultFrame],
        refused_in: Option<(usize, usize)>,
        describe: impl FnOnce() -> TestDetail,
    ) {
        if site.is_empty() && refused_in.is_none() {
            return;
        }
        let detail = self
            .by_place
            .entry((site.to_vec(), refused_in))
            .or_insert_with(|| Arc::new(describe()));
        self.by_test.insert(name.to_string(), Arc::clone(detail));
    }

    /// Takes the sites of the tests `names` from `second`, a second run of the codeunit: the first run's go.
    pub(super) fn take_tests(&mut self, mut second: RefusalSites, names: &std::collections::BTreeSet<String>) {
        for name in names {
            self.by_test.remove(name);
            self.by_test.extend(second.by_test.remove_entry(name));
        }
    }

    /// The site of the refusal of test `name`.
    pub(crate) fn of(&self, name: &str) -> Option<Arc<TestDetail>> {
        self.by_test.get(name).cloned()
    }

    /// Moves the site of test `name` onto its result.
    pub(crate) fn move_onto(&mut self, name: &str, result: &mut super::TestResult) {
        if let Some(d) = self.by_test.remove(name) {
            result.refusal = Some(d);
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn frame(routine: usize) -> FaultFrame {
        FaultFrame {
            object: 0,
            routine,
            pos: 0,
        }
    }

    fn detail_of(who: &str) -> TestDetail {
        TestDetail {
            refused_in: Some(explain::StackLine {
                who: who.into(),
                at: String::new(),
            }),
            ..Default::default()
        }
    }

    /// Tests refused at one place share one `Arc`; another place gets its own.
    #[test]
    fn tests_refused_at_one_place_share_one_detail() {
        let mut s = RefusalSites::default();
        s.note_with("A", &[frame(1)], None, || detail_of("one"));
        s.note_with("B", &[frame(1)], None, || panic!("the place is described once"));
        s.note_with("C", &[frame(2)], None, || detail_of("two"));
        let (a, b, c) = (s.of("A").unwrap(), s.of("B").unwrap(), s.of("C").unwrap());
        assert!(Arc::ptr_eq(&a, &b));
        assert!(!Arc::ptr_eq(&a, &c));
    }

    /// No place recorded: nothing is kept.
    #[test]
    fn a_refusal_with_no_place_keeps_nothing() {
        let mut s = RefusalSites::default();
        s.note_with("A", &[], None, || panic!("no place to describe"));
        assert!(s.of("A").is_none() && s.by_place.is_empty());
    }

    /// A name refused twice has one site, the later one, for `of` (the event row) and `move_onto` (the final result).
    #[test]
    fn a_name_noted_twice_has_the_later_site_everywhere() {
        let mut s = RefusalSites::default();
        s.note_with("A", &[frame(1)], None, || detail_of("first"));
        s.note_with("A", &[frame(2)], None, || detail_of("second"));
        let who = |d: &TestDetail| d.refused_in.as_ref().unwrap().who.clone();
        assert_eq!(who(&s.of("A").unwrap()), "second");
        let mut r = super::super::TestResult::bare(0, 0, 0, String::new(), "A".into(), super::super::Outcome::Pass);
        s.move_onto("A", &mut r);
        assert_eq!(who(r.refusal.as_ref().unwrap()), "second");
        assert!(s.of("A").is_none());
    }
}
