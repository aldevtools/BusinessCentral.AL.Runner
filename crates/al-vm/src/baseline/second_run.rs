//! The number sequences that both runs of a test codeunit's OnRun leave for the later codeunits (al-testrun `onrun.rs`
//! `serve`): a number a run took is not given back, so the later codeunits count both runs and the tests
//! (corpus:"LT DO Reader"/R1_ReadsWhatIsLeft, 'b_seqcur' 2: each OnRun takes one number).

use super::{Assumption, Baseline, new_origin};

impl Baseline {
    /// Takes the number sequences of `second`, what the second run left, in place of its own. Every other store stays. A
    /// sequence that only the second run made, which began from `start`, is rolled back with its codeunit
    /// (corpus-pr2941:"LT IRR Held Reader"/SequenceOfTheSecondRunIsGone): it does not differ, the first run left none
    /// either. A sequence that differs between the runs is marked with `test-codeunit-onrun-second-run` for the later
    /// codeunits. Returns the sequences that differ.
    pub fn take_sequences(
        &mut self,
        second: &Baseline,
        start: &Baseline,
    ) -> std::collections::BTreeSet<(String, String)> {
        let differ: std::collections::BTreeSet<_> = (self.sequences.keys())
            .chain(second.sequences.keys())
            .filter(|k| self.sequences.get(*k) != second.sequences.get(*k))
            .filter(|k| start.sequences.contains_key(*k) || self.sequences.contains_key(*k))
            .cloned()
            .collect();
        if differ.is_empty() {
            return differ;
        }
        self.sequences = (second.sequences.iter())
            .filter(|(k, _)| start.sequences.contains_key(*k) || self.sequences.contains_key(*k))
            .map(|(k, s)| (k.clone(), s.clone()))
            .collect();
        self.sequences_from_tests = second.sequences_from_tests.clone();
        self.later_codeunit_sequences = second.later_codeunit_sequences.clone();
        let marks = (differ.iter().cloned()).map(|k| (k, Assumption::TestCodeunitOnrunSecondRun));
        self.later_codeunit_sequences.extend(marks);
        let numbers = al_data::memory::KeptState::NumberSequences;
        al_data::memory::add_state_marks(numbers, &mut self.marked_tables, &second.marked_tables);
        self.origin = new_origin();
        differ
    }
}
