//! Where a commit inside a test method body ran, and whether the cells measure a commit there keeping the pending number
//! sequence changes on BC 27.5 and 28.5 (`SequenceTx::commit`, runner issue 9473). On BC 29.0 the cells of corpus PR 1572
//! measure the earlier tests' commits; on BC 27.5 and 28.5 only the cells below do, so a keeping commit anywhere else gives
//! up to main's rule.
//!
//! The site is the kind of the commit, the guarded `Codeunit.Run` calls begun since the body began, and the frames from
//! the body down, one letter each ([`Session::commit_site`]): `P` a procedure of a codeunit with no attribute (the body
//! too), `R` the OnRun trigger of a codeunit, `X` any other frame (a trigger, an event subscriber, a handler, a routine of
//! another object kind), which no row holds. Each row is the whole frame string of one or more cells, by equality.
//! Entry point: [`CommitSite::fit`].

use crate::{CommitBy, Session};

/// Where a commit in a test method body ran.
#[derive(Debug, Clone, PartialEq, Eq)]
pub(crate) struct CommitSite {
    pub(crate) by: CommitBy,
    /// The guarded `Codeunit.Run` calls begun since the body began and running at the commit, the run whose own commit
    /// this is among them.
    pub(crate) guarded: usize,
    pub(crate) frames: String,
}

/// The frames of an AL Commit() outside any guarded run that the cells measure keeping (corpus PR 1713, SqCalledCommit.al;
/// RC10, RC16, RC17, RC20 of corpus PR 1827), on BC 27.5, 28.5 and 29.0: P, in the body (C1 SqCommitFail.al:31, SqMixedAccess.al
/// MA, SqEarlierCommit.al EA-EG); PP, in a local procedure or a method of another codeunit (CA :40, CB :115, CG :485, CM
/// :963; the Initialize of RC10 Rc10.Codeunit.al:55, RC16, RC17 Rc17.Codeunit.al:55, RC20); PPP, two local procedures
/// down (CN :1044); PPPP, three procedure calls down (CC :186); PPRP, in a local procedure of the OnRun of a codeunit run
/// by id below a library method (CL :892); PPPR, in the OnRun of a codeunit run below a local procedure and a library
/// method (CR :1346); PPPRPPP, two local procedures below the OnRun of a poster run by id or through a codeunit variable
/// below a local procedure and a library method (CD :260, CE :334, CF :408, CH :563, CI :644, CJ :722, CK :804).
const UNGUARDED_COMMIT_FRAMES: [&str; 7] = ["P", "PP", "PPP", "PPPP", "PPRP", "PPPR", "PPPRPPP"];

/// The frames of an AL Commit() inside one guarded Codeunit.Run, each with the frames of the run's own commit, which must
/// end the next transaction: the poster of CD run guarded by a library method (SqCalledCommit.al CP :1198, PPPRPPP then
/// PPP), and run guarded inside a receipt poster run unguarded (CO :1124, PPPRPRPPP then PPPRP).
const GUARDED_COMMIT_FRAMES: [(&str, &str); 2] = [("PPPRPPP", "PPP"), ("PPPRPRPPP", "PPPRP")];

/// The frames of the own commit of one guarded Codeunit.Run with no Commit() of its own after the change: run by a library
/// method below a local procedure (SqCalledCommit.al CQ :1260, PPP).
const GUARDED_RUN_END_FRAMES: [&str; 1] = ["PPP"];

/// What the cells say of a keeping commit at a site on BC 27.5 and 28.5 ([`CommitSite::fit`]).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) enum Fit {
    /// A cell measures it.
    Measured,
    /// A cell measures it when the next transaction end is the own commit of the guarded run it ran in, with these frames.
    WhenRunEndsAt(&'static str),
    /// No cell measures it.
    Unmeasured,
}

impl CommitSite {
    /// What the cells say of a commit here keeping, with `runs` (`Codeunit.Run` calls begun, and the ones of them that
    /// ended) since the first pending change: at most one Codeunit.Run begun (CL, open at the Commit()) or ended (CR, CQ)
    /// between, by equality.
    pub(crate) fn fit(&self, runs: (u64, u64)) -> Fit {
        if !matches!(runs, (0, 0) | (0, 1) | (1, 0)) {
            return Fit::Unmeasured;
        }
        let frames = self.frames.as_str();
        match (self.by, self.guarded) {
            (CommitBy::Statement, 0) if UNGUARDED_COMMIT_FRAMES.contains(&frames) => Fit::Measured,
            (CommitBy::Statement, 1) => GUARDED_COMMIT_FRAMES
                .iter()
                .find(|(inside, _)| *inside == frames)
                .map_or(Fit::Unmeasured, |(_, end)| Fit::WhenRunEndsAt(end)),
            (CommitBy::GuardedRun, 1) if GUARDED_RUN_END_FRAMES.contains(&frames) => Fit::Measured,
            _ => Fit::Unmeasured,
        }
    }

    /// This is the own commit of one guarded run, with `frames`.
    pub(crate) fn ends_guarded_run_at(&self, frames: &str) -> bool {
        (self.by, self.guarded, self.frames.as_str()) == (CommitBy::GuardedRun, 1, frames)
    }
}

impl Session {
    /// Where the running commit is, against the body that began at `base` (the call stack's length and the guarded runs
    /// then); `by`: what commits.
    pub(crate) fn commit_site(&self, by: CommitBy, base: (usize, usize)) -> CommitSite {
        let program = &self.engine.program;
        let frames = (self.frames.iter().zip(&self.call_stack).skip(base.0).enumerate())
            .map(|(i, (&object, frame))| {
                let object = &program.objects[object];
                let routine = &object.routines[frame.routine];
                let codeunit = object.kind == al_ir::ObjKind::Codeunit;
                match (codeunit, routine.is_trigger) {
                    (true, true) if routine.name.eq_ignore_ascii_case("OnRun") => 'R',
                    (true, false) if i == 0 || routine.attributes.is_empty() => 'P',
                    _ => 'X',
                }
            })
            .collect();
        // A guarded run's own commit comes after the run left the guarded runs.
        let running = self.tx.guarded_runs.len() + usize::from(by == CommitBy::GuardedRun);
        CommitSite {
            by,
            guarded: running.saturating_sub(base.1),
            frames,
        }
    }
}

#[cfg(test)]
pub(super) mod tests {
    use super::*;

    pub(crate) fn site(by: CommitBy, guarded: usize, frames: &str) -> CommitSite {
        CommitSite {
            by,
            guarded,
            frames: frames.into(),
        }
    }

    #[test]
    fn only_the_measured_frames_fit() {
        let statement = |frames| site(CommitBy::Statement, 0, frames).fit((0, 0));
        for measured in UNGUARDED_COMMIT_FRAMES {
            assert_eq!(statement(measured), Fit::Measured, "{measured}");
        }
        // Commit() in the OnRun of a codeunit the body runs (UG), a deeper chain (D4), a trigger (TT), a subscriber (SB).
        for unmeasured in ["PR", "PPPPP", "PX", "PPX"] {
            assert_eq!(statement(unmeasured), Fit::Unmeasured, "{unmeasured}");
        }
        let guarded = site(CommitBy::Statement, 1, "PPPRPPP");
        assert_eq!(guarded.fit((0, 0)), Fit::WhenRunEndsAt("PPP"));
        assert_eq!(
            site(CommitBy::Statement, 2, "PPPRPPP").fit((0, 0)),
            Fit::Unmeasured,
            "nested guarded runs"
        );
        assert_eq!(site(CommitBy::GuardedRun, 1, "PPP").fit((0, 1)), Fit::Measured, "CQ");
        assert_eq!(site(CommitBy::GuardedRun, 1, "P").fit((0, 0)), Fit::Unmeasured, "GR");
        assert_eq!(site(CommitBy::IsolatedEvent, 0, "P").fit((0, 0)), Fit::Unmeasured);
        assert_eq!(site(CommitBy::Other, 0, "P").fit((0, 0)), Fit::Unmeasured);
    }

    #[test]
    fn at_most_one_run_begun_or_ended_between() {
        let at = |runs| site(CommitBy::Statement, 0, "PP").fit(runs);
        assert_eq!(at((1, 0)), Fit::Measured, "CL");
        assert_eq!(at((0, 1)), Fit::Measured, "CR");
        // TR two runs, NO a codeunit without OnRun, RB, VR, RR a run that begins and ends.
        assert_eq!(at((2, 2)), Fit::Unmeasured);
        assert_eq!(at((1, 1)), Fit::Unmeasured);
    }

    #[test]
    fn the_own_commit_of_one_guarded_run() {
        assert!(site(CommitBy::GuardedRun, 1, "PPP").ends_guarded_run_at("PPP"));
        assert!(!site(CommitBy::Statement, 1, "PPP").ends_guarded_run_at("PPP"));
        assert!(!site(CommitBy::GuardedRun, 1, "PP").ends_guarded_run_at("PPP"));
    }
}
