//! The pass-loss table of a corpus bump (ADR-081 amendment 2, points 2 and 4): the passes of the old pin that a version
//! does not pass any more. Each one blocks the bump: a true pass (it ran through no assumption) and a flagged pass,
//! also when the new pin contradicts its assumption. A false pass is fixed in its own pull request.
//!
//! The lost passes are the regressions of `--baseline-diff` (`not_passing::Check::regressions`: base oracle cases the
//! base lists do not name, so they passed, that do not pass now). Which of them were flagged comes from the pass-rate
//! report of the old pin (`--json`, its `flagged_passes` and each suite's), given as `--pass-loss-before FILE`.
//! A line a pull request adds to a list for a case the base oracle had hides a lost pass from the regressions;
//! `--list-changes` reports each (`Before::was`). `Before::through` counts the passes that rest on one assumption
//! (`--passes-through`). Pure functions; `main.rs` reads the files and fails on a loss. Entry points: `Before::parse`,
//! `table`.

use crate::not_passing;
use crate::oracle::CaseId;
use std::collections::{BTreeMap, BTreeSet};

/// A case of a report: its suite (`None`: the main app), codeunit and lower-case test name.
pub type Key = (Option<String>, u32, String);

/// The flagged passes of one version's report of the old pin, with their assumptions.
#[derive(Debug, Default)]
pub struct Before {
    flagged: BTreeMap<Key, Vec<String>>,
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

    /// The flagged passes that ran through assumption `id`.
    pub fn through(&self, id: &str) -> Vec<&Key> {
        self.flagged
            .iter()
            .filter(|(_, ids)| ids.iter().any(|a| a == id))
            .map(|(k, _)| k)
            .collect()
    }

    /// The assumptions of case `id` of `suite` when it passed at the old pin; `None` for a true pass.
    fn flags(&self, suite: Option<&str>, id: &CaseId) -> Option<&[String]> {
        let key = (suite.map(str::to_string), id.codeunit, id.name.to_lowercase());
        self.flagged.get(&key).map(Vec::as_slice)
    }

    /// What case `id` of `suite` was when it passed at the old pin, in words.
    pub fn was(&self, suite: Option<&str>, id: &CaseId) -> String {
        match self.flags(suite, id) {
            None => "true pass".into(),
            Some(ids) => format!("flagged pass: {}", ids.join(", ")),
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

/// The table of version `label` (app `suite`) over its `--baseline-diff` regressions, and the number of losses (each
/// one blocks; must be 0). One line `Pass loss, BC <label>: ...`, then
/// a Markdown table when a pass was lost.
pub fn table(
    label: &str,
    suite: Option<&str>,
    regressions: &[(CaseId, String)],
    before: &Before,
    area_of: &dyn Fn(u32) -> Option<String>,
) -> (usize, String) {
    // (whether it was flagged, the row)
    let mut rows: Vec<(bool, String)> = regressions
        .iter()
        .map(|(id, now)| {
            let area = area_of(id.codeunit).unwrap_or_else(|| "(no area)".into());
            let was = before.was(suite, id);
            (
                before.flags(suite, id).is_some(),
                format!("| {} {} | {area} | {was} | {now} |\n", id.codeunit, id.name),
            )
        })
        .collect();
    // True passes first; the sort is stable, so each row keeps its regression order.
    rows.sort_by_key(|(flagged, _)| *flagged);
    let flagged = rows.iter().filter(|(f, _)| *f).count();
    let mut s = format!(
        "Pass loss, BC {label}: {} blocking ({} true pass(es), {flagged} flagged pass(es); must be 0)\n",
        rows.len(),
        rows.len() - flagged
    );
    if !rows.is_empty() {
        s.push_str("| case | area | before | after |\n| --- | --- | --- | --- |\n");
        rows.iter().for_each(|(_, r)| s.push_str(r));
    }
    (rows.len(), s)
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

    /// ADR-081 amendment 2, points 2 and 4: a lost flagged pass blocks as a true pass does, whatever the pin says about
    /// its assumptions (until this amendment one of a contradicted assumption did not).
    #[test]
    fn a_lost_true_pass_and_a_lost_flagged_pass_both_block() {
        let b = Before::parse(REPORT).unwrap();
        let regs = [
            (id(1, "t"), "not run: r".to_string()),
            (id(3, "V"), "fail: e".to_string()),
        ];
        let (lost, s) = table("29.1", None, &regs, &b, &|cu| Some(format!("area{cu}")));
        assert_eq!(lost, 2);
        assert_eq!(
            s,
            "Pass loss, BC 29.1: 2 blocking (1 true pass(es), 1 flagged pass(es); must be 0)\n\
             | case | area | before | after |\n| --- | --- | --- | --- |\n\
             | 3 V | area3 | true pass | fail: e |\n\
             | 1 t | area1 | flagged pass: a, b | not run: r |\n"
        );
    }

    /// A flagged pass of one app is no flagged pass of another: the suite is part of the key.
    #[test]
    fn the_suite_is_part_of_the_key() {
        let b = Before::parse(REPORT).unwrap();
        assert_eq!(b.was(None, &id(2, "U")), "true pass");
        assert_eq!(b.was(Some("OnPrem"), &id(2, "U")), "flagged pass: c");
    }

    #[test]
    fn the_passes_through_an_assumption_are_counted_over_every_app() {
        let b = Before::parse(REPORT).unwrap();
        let n = |id: &str| b.through(id).len();
        assert_eq!((n("a"), n("b"), n("c"), n("absent")), (1, 1, 1, 0));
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
                "Pass loss, BC 27.5: 0 blocking (0 true pass(es), 0 flagged pass(es); must be 0)\n"
            )
        );
        assert!(Before::parse("{\"flagged_passes\": [{\"codeunit\": 1}]}").is_err());
    }
}
