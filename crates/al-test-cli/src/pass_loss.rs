//! The pass-loss table of a corpus bump (ADR-081 decisions 1 and 4): the passes of the old pin that a version does
//! not pass any more, in three rows. A true pass ran through no assumption; it must never become failed or not run at
//! a bump. A flagged pass may be refused only when the new pin shows one of its assumptions wrong: the assumption has
//! a BLOCK verdict in the awaiting run of the same bump (`awaiting::contradicted`, given with `--pass-loss-awaiting`;
//! the run before the code fix, which removes the verdict). Every other lost flagged pass is a "pass the pin does not
//! show wrong" and blocks as a true pass does; without `--pass-loss-awaiting` every lost flagged pass blocks.
//!
//! The lost passes are the regressions of `--baseline-diff` (`not_passing::Check::regressions`: base oracle cases the
//! base lists do not name, so they passed, that do not pass now). Which of them were flagged comes from the pass-rate
//! report of the old pin (`--json`, its `flagged_passes` and each suite's), given as `--pass-loss-before FILE`.
//! A line a pull request adds to a list for a case the base oracle had hides a lost pass from the regressions;
//! `blocking` finds the blocking ones among them for `--list-changes`. Pure functions; `main.rs` reads the files and
//! fails on a blocking loss. Entry points: `Before::parse`, `Before::contradicted_by_pin`, `table`, `blocking`.

use crate::not_passing;
use crate::oracle::CaseId;
use std::collections::{BTreeMap, BTreeSet};

/// The flagged passes of one version's report of the old pin, by suite (`None`: the main app) and case, and the
/// assumptions the new pin contradicts.
#[derive(Debug, Default)]
pub struct Before {
    flagged: BTreeMap<(Option<String>, u32, String), Vec<String>>,
    contradicted: BTreeSet<String>,
}

/// What a lost pass was at the old pin.
enum Loss<'a> {
    True,
    /// A flagged pass none of whose assumptions the new pin contradicts: it blocks.
    Unshown(&'a [String]),
    /// A flagged pass one of whose assumptions the new pin contradicts: the bump may refuse it.
    Contradicted(&'a [String]),
}

impl Before {
    /// A `--json` pass-rate report read (`report::Report`): `flagged_passes` and `suites[].flagged_passes`.
    pub fn parse(json: &str) -> Result<Before, String> {
        let v: serde_json::Value = serde_json::from_str(json).map_err(|e| format!("pass-rate report: {e}"))?;
        let mut b = Before::default();
        b.take(None, &v["flagged_passes"])?;
        for s in v["suites"].as_array().into_iter().flatten() {
            let name = s["name"].as_str().ok_or("pass-rate report: a suite without a name")?;
            b.take(Some(name.to_string()), &s["flagged_passes"])?;
        }
        Ok(b)
    }

    fn take(&mut self, suite: Option<String>, passes: &serde_json::Value) -> Result<(), String> {
        for p in passes.as_array().into_iter().flatten() {
            let bad = || format!("pass-rate report: a flagged pass is not {{codeunit, test, assumptions}}: {p}");
            let cu = p["codeunit"]
                .as_u64()
                .and_then(|n| u32::try_from(n).ok())
                .ok_or_else(bad)?;
            let test = p["test"].as_str().ok_or_else(bad)?.to_lowercase();
            let ids = p["assumptions"].as_array().ok_or_else(bad)?;
            let ids = ids
                .iter()
                .map(|i| i.as_str().map(str::to_string).ok_or_else(bad))
                .collect::<Result<_, _>>()?;
            self.flagged.insert((suite.clone(), cu, test), ids);
        }
        Ok(())
    }

    /// The ids of the assumptions the new pin contradicts in this bump: the BLOCK verdicts of its awaiting run.
    pub fn contradicted_by_pin(mut self, ids: BTreeSet<String>) -> Before {
        self.contradicted = ids;
        self
    }

    /// What case `id` of `suite` was when it passed at the old pin. A flagged pass counts as contradicted only when
    /// one of its assumptions is in the set by equality.
    fn loss(&self, suite: Option<&str>, id: &CaseId) -> Loss<'_> {
        let key = (suite.map(str::to_string), id.codeunit, id.name.to_lowercase());
        match self.flagged.get(&key) {
            None => Loss::True,
            Some(ids) if ids.iter().any(|a| self.contradicted.contains(a)) => Loss::Contradicted(ids),
            Some(ids) => Loss::Unshown(ids),
        }
    }
}

/// The passes of the old pin that `c` (the check against the base list `list`) shows lost: its regressions and the
/// oracle cases the run recorded no outcome for that the base list does not name (they passed at the old pin).
pub fn lost_passes(c: &not_passing::Check, list: &BTreeSet<CaseId>) -> Vec<(CaseId, String)> {
    let mut lost = c.regressions.clone();
    lost.extend(
        c.no_outcome
            .iter()
            .filter(|id| !list.contains(id))
            .map(|id| (id.clone(), "no outcome: the run recorded none".to_string())),
    );
    lost
}

/// The table of version `label` (app `suite`) over its `--baseline-diff` regressions, and the number of blocking
/// losses (true passes and passes the pin does not show wrong; must be 0). One line `Pass loss, BC <label>: ...`, then
/// a Markdown table when a pass was lost.
pub fn table(
    label: &str,
    suite: Option<&str>,
    regressions: &[(CaseId, String)],
    before: &Before,
    area_of: &dyn Fn(u32) -> Option<String>,
) -> (usize, String) {
    // (row order: 0 true, 1 unshown, 2 contradicted; the row)
    let mut rows: Vec<(u8, String)> = regressions
        .iter()
        .map(|(id, now)| {
            let (rank, was) = match before.loss(suite, id) {
                Loss::True => (0, "true pass".to_string()),
                Loss::Unshown(ids) => (1, format!("pass the pin does not show wrong ({})", ids.join(", "))),
                Loss::Contradicted(ids) => (2, format!("flagged pass, the pin contradicts ({})", ids.join(", "))),
            };
            let area = area_of(id.codeunit).unwrap_or_else(|| "(no area)".into());
            (
                rank,
                format!("| {} {} | {area} | {was} | {now} |\n", id.codeunit, id.name),
            )
        })
        .collect();
    // Blocking losses first; the sort is stable, so each row keeps its regression order.
    rows.sort_by_key(|(rank, _)| *rank);
    let count = |r: u8| rows.iter().filter(|(rank, _)| *rank == r).count();
    let (truly, unshown) = (count(0), count(1));
    let mut s = format!(
        "Pass loss, BC {label}: {} blocking ({truly} true pass(es), {unshown} pass(es) the pin does not show wrong; \
         must be 0), {} flagged pass(es) of an assumption the pin contradicts\n",
        truly + unshown,
        count(2)
    );
    if !rows.is_empty() {
        s.push_str("| case | area | before | after |\n| --- | --- | --- | --- |\n");
        rows.iter().for_each(|(_, r)| s.push_str(r));
    }
    (truly + unshown, s)
}

/// The cases of `added` (lines a pull request adds to the list of app `suite` for cases the base oracle had, so they
/// passed at the old pin) that block the bump as they would in the table: true passes and passes the pin does not show
/// wrong (ADR-081 decision 1b, `--list-changes REV --pass-loss-before FILE`).
pub fn blocking<'a>(suite: Option<&str>, added: &'a [CaseId], before: &Before) -> Vec<&'a CaseId> {
    added
        .iter()
        .filter(|id| matches!(before.loss(suite, id), Loss::True | Loss::Unshown(_)))
        .collect()
}

#[cfg(test)]
mod tests {
    use super::*;

    fn id(cu: u32, name: &str) -> CaseId {
        CaseId {
            codeunit: cu,
            name: name.into(),
        }
    }

    /// The bump tooling finds the table by tools/pass-loss-line.ere (tools/pass_loss_gate.py): the first line of the real
    /// table must match it and carry the version's major and the blocking count, so a wording change fails here.
    #[test]
    fn the_first_line_of_the_table_matches_the_tooling_pattern() {
        let pattern =
            std::fs::read_to_string(concat!(env!("CARGO_MANIFEST_DIR"), "/../../tools/pass-loss-line.ere")).unwrap();
        let before = Before::parse("{}").unwrap();
        let hit = |l: &str| {
            let mut c = std::process::Command::new("grep");
            c.args(["-E", "-q", "-e", pattern.trim()])
                .stdin(std::process::Stdio::piped());
            let mut ch = c.spawn().unwrap();
            std::io::Write::write_all(&mut ch.stdin.take().unwrap(), l.as_bytes()).unwrap();
            ch.wait().unwrap().success()
        };
        // The label of a suite's table is the version and the suite name (`Target::label`).
        for (label, suite) in [("28.3", None), ("28.3 onprem", Some("onprem"))] {
            let (n, t) = table(label, suite, &[(id(1, "t"), "not run".into())], &before, &|_| None);
            assert_eq!(n, 1);
            let first = t.lines().next().unwrap();
            assert!(hit(first), "{first}");
            assert!(first.contains(&format!("BC {label}: 1 blocking")), "{first}");
        }
        assert!(!hit("Pass loss: 1 blocking"), "the pattern is not too loose");
    }

    const REPORT: &str = r#"{"flagged_passes": [{"codeunit": 1, "test": "T", "assumptions": ["a", "b"]}],
        "suites": [{"name": "OnPrem", "flagged_passes": [{"codeunit": 2, "test": "U", "assumptions": ["c"]}]}]}"#;

    /// The assumptions the new pin contradicts in a bump (the BLOCK ids of its awaiting run): `b` only.
    fn contradicted() -> BTreeSet<String> {
        BTreeSet::from(["b".to_string()])
    }

    #[test]
    fn lost_passes_are_split_into_true_unshown_and_contradicted() {
        let b = Before::parse(REPORT).unwrap().contradicted_by_pin(contradicted());
        let regs = [
            (id(1, "t"), "not run: r".to_string()),
            (id(3, "V"), "fail: e".to_string()),
        ];
        let (lost, s) = table("29.1", None, &regs, &b, &|cu| Some(format!("area{cu}")));
        assert_eq!(lost, 1);
        assert_eq!(
            s,
            "Pass loss, BC 29.1: 1 blocking (1 true pass(es), 0 pass(es) the pin does not show wrong; must be 0), \
             1 flagged pass(es) of an assumption the pin contradicts\n\
             | case | area | before | after |\n| --- | --- | --- | --- |\n\
             | 3 V | area3 | true pass | fail: e |\n\
             | 1 t | area1 | flagged pass, the pin contradicts (a, b) | not run: r |\n"
        );
    }

    /// ADR-081 decision 1: a lost flagged pass is allowed only when the new pin contradicts one of its assumptions.
    /// Without that set (no awaiting run given), or through an assumption outside it, it blocks.
    #[test]
    fn a_flagged_pass_the_pin_does_not_show_wrong_blocks() {
        let regs = [(id(1, "t"), "not run: r".to_string())];
        let unshown = |b: &Before| table("29.1", None, &regs, b, &|_| None);
        let (lost, s) = unshown(&Before::parse(REPORT).unwrap());
        assert_eq!(lost, 1, "{s}");
        assert!(
            s.contains("| 1 t | (no area) | pass the pin does not show wrong (a, b) | not run: r |"),
            "{s}"
        );
        let other = BTreeSet::from(["c".to_string()]);
        assert_eq!(unshown(&Before::parse(REPORT).unwrap().contradicted_by_pin(other)).0, 1);
        assert_eq!(
            unshown(&Before::parse(REPORT).unwrap().contradicted_by_pin(contradicted())).0,
            0
        );
    }

    /// A flagged pass of one app is no flagged pass of another: the suite is part of the key.
    #[test]
    fn the_suite_is_part_of_the_key() {
        let b = Before::parse(REPORT)
            .unwrap()
            .contradicted_by_pin(BTreeSet::from(["c".to_string()]));
        let regs = [(id(2, "U"), "fail: e".to_string())];
        assert_eq!(table("29.1", None, &regs, &b, &|_| None).0, 1);
        assert_eq!(table("29.1 OnPrem", Some("OnPrem"), &regs, &b, &|_| None).0, 0);
    }

    /// A case that passed at the old pin (not on the base list) and has no outcome now is lost like a regression: the
    /// diff run exits 1 for it, which the bump bot accepts, so the table must count it.
    #[test]
    fn a_passed_case_without_an_outcome_is_a_lost_pass() {
        let c = not_passing::Check {
            regressions: vec![(id(1, "a"), "fail: e".into())],
            no_outcome: vec![id(2, "b"), id(3, "listed")],
            ..Default::default()
        };
        let list = BTreeSet::from([id(3, "listed")]);
        let lost = lost_passes(&c, &list);
        assert_eq!(
            lost,
            [
                (id(1, "a"), "fail: e".to_string()),
                (id(2, "b"), "no outcome: the run recorded none".to_string())
            ]
        );
        let (n, s) = table("29.1", None, &lost, &Before::default(), &|_| None);
        assert_eq!(n, 2, "{s}");
        assert!(
            s.contains("| 2 b | (no area) | true pass | no outcome: the run recorded none |"),
            "{s}"
        );
    }

    #[test]
    fn no_regression_is_one_line() {
        let (lost, s) = table("27.5", None, &[], &Before::default(), &|_| None);
        assert_eq!(
            (lost, s.as_str()),
            (
                0,
                "Pass loss, BC 27.5: 0 blocking (0 true pass(es), 0 pass(es) the pin does not show wrong; must be 0), \
                 0 flagged pass(es) of an assumption the pin contradicts\n"
            )
        );
        assert!(Before::parse("{\"flagged_passes\": [{\"codeunit\": 1}]}").is_err());
    }

    /// A line a pull request adds for a case the base oracle had hides a lost pass from the regressions; a true pass and
    /// a pass the pin does not show wrong among them block as they do in the table (ADR-081 decision 1b).
    #[test]
    fn accepted_lines_of_blocking_passes_are_found() {
        let b = Before::parse(REPORT).unwrap().contradicted_by_pin(contradicted());
        let added = [id(1, "T"), id(3, "V"), id(2, "U")];
        assert_eq!(blocking(None, &added, &b), [&id(3, "V"), &id(2, "U")]);
        assert_eq!(
            blocking(Some("OnPrem"), &added, &b),
            [&id(1, "T"), &id(3, "V"), &id(2, "U")]
        );
    }
}
