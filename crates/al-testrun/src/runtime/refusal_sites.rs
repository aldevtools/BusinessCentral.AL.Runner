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

/// The refusal sites of one codeunit's run.
#[derive(Default)]
pub(crate) struct RefusalSites {
    by_place: HashMap<Place, Arc<TestDetail>>,
    by_test: Vec<(String, Arc<TestDetail>)>,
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
        if site.is_empty() && refused_in.is_none() {
            return;
        }
        let place = (site.to_vec(), refused_in);
        let detail = self.by_place.entry(place).or_insert_with(|| {
            let mut d = explain::detail(&lowered.program, site, None);
            d.refused_in = refused_in.map(|(o, r)| explain::describe_refused(lowered, o, r));
            Arc::new(d)
        });
        self.by_test.push((name.to_string(), Arc::clone(detail)));
    }

    /// The site of the last refusal of test `name`.
    pub(crate) fn of(&self, name: &str) -> Option<Arc<TestDetail>> {
        self.by_test
            .iter()
            .rev()
            .find(|(n, _)| n == name)
            .map(|(_, d)| Arc::clone(d))
    }

    /// Moves the site of test `name` onto its result.
    pub(crate) fn move_onto(&mut self, name: &str, result: &mut super::TestResult) {
        if let Some(i) = self.by_test.iter().position(|(n, _)| n == name) {
            result.refusal = Some(self.by_test.swap_remove(i).1);
        }
    }
}
