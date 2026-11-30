//! The pass-loss table of a corpus bump (ADR-081 decisions 1 and 4): the passes of the old pin that a version does
//! not pass any more, true passes and flagged passes apart. A true pass ran through no assumption; it must never
//! become failed or not run at a bump, so its row count must be 0. A flagged pass may be refused when the new pin
//! shows one of its assumptions wrong (a BLOCK verdict of `awaiting.rs`); the bump pull request lists it.
//!
//! The lost passes are the regressions of `--baseline-diff` (`not_passing::Check::regressions`: base oracle cases the
//! base lists do not name, so they passed, that do not pass now). Which of them were flagged comes from the pass-rate
//! report of the old pin (`--json`, its `flagged_passes` and each suite's), given as `--pass-loss-before FILE`.
//! A line a pull request adds to a list for a case the base oracle had hides a lost pass from the regressions;
//! `true_passes` finds the true ones among them for `--list-changes`. Pure functions; `main.rs` reads the file and
//! fails on a true loss. Entry points: `Before::parse`, `table`, `true_passes`.

use crate::oracle::CaseId;
use std::collections::BTreeMap;

/// The flagged passes of one version's report of the old pin, by suite (`None`: the main app) and case.
#[derive(Debug, Default)]
pub struct Before {
    flagged: BTreeMap<(Option<String>, u32, String), Vec<String>>,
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

    /// The assumptions case `id` of `suite` ran through when it passed at the old pin; `None` for a true pass.
    fn flagged(&self, suite: Option<&str>, id: &CaseId) -> Option<&[String]> {
        self.flagged
            .get(&(suite.map(str::to_string), id.codeunit, id.name.to_lowercase()))
            .map(Vec::as_slice)
    }
}

/// The table of version `label` (app `suite`) over its `--baseline-diff` regressions, and the number of true passes it
/// lost (must be 0). One line `Pass loss, BC <label>: ...`, then a Markdown table when a pass was lost.
pub fn table(
    label: &str,
    suite: Option<&str>,
    regressions: &[(CaseId, String)],
    before: &Before,
    area_of: &dyn Fn(u32) -> Option<String>,
) -> (usize, String) {
    let rows: Vec<(bool, String)> = regressions
        .iter()
        .map(|(id, now)| {
            let (truly, was) = match before.flagged(suite, id) {
                None => (true, "true pass".to_string()),
                Some(ids) => (false, format!("flagged pass ({})", ids.join(", "))),
            };
            let area = area_of(id.codeunit).unwrap_or_else(|| "(no area)".into());
            (
                truly,
                format!("| {} {} | {area} | {was} | {now} |\n", id.codeunit, id.name),
            )
        })
        .collect();
    let lost = rows.iter().filter(|(t, _)| *t).count();
    let mut s = format!(
        "Pass loss, BC {label}: {lost} true pass(es) lost (must be 0), {} flagged pass(es) lost\n",
        rows.len() - lost
    );
    if !rows.is_empty() {
        s.push_str("| case | area | before | after |\n| --- | --- | --- | --- |\n");
        // True losses first: they block the bump.
        for (_, r) in rows.iter().filter(|(t, _)| *t).chain(rows.iter().filter(|(t, _)| !*t)) {
            s.push_str(r);
        }
    }
    (lost, s)
}

/// The cases of `added` (lines a pull request adds to the list of app `suite` for cases the base oracle had, so they
/// passed at the old pin) that were true passes there: each blocks the bump as a true regression does (ADR-081 decision
/// 1b, `--list-changes REV --pass-loss-before FILE`).
pub fn true_passes<'a>(suite: Option<&str>, added: &'a [CaseId], before: &Before) -> Vec<&'a CaseId> {
    added.iter().filter(|id| before.flagged(suite, id).is_none()).collect()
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

    const REPORT: &str = r#"{"flagged_passes": [{"codeunit": 1, "test": "T", "assumptions": ["a", "b"]}],
        "suites": [{"name": "OnPrem", "flagged_passes": [{"codeunit": 2, "test": "U", "assumptions": ["c"]}]}]}"#;

    #[test]
    fn lost_passes_are_split_into_true_and_flagged() {
        let b = Before::parse(REPORT).unwrap();
        let regs = [
            (id(1, "t"), "not run: r".to_string()),
            (id(3, "V"), "fail: e".to_string()),
        ];
        let (lost, s) = table("29.1", None, &regs, &b, &|cu| Some(format!("area{cu}")));
        assert_eq!(lost, 1);
        assert_eq!(
            s,
            "Pass loss, BC 29.1: 1 true pass(es) lost (must be 0), 1 flagged pass(es) lost\n\
             | case | area | before | after |\n| --- | --- | --- | --- |\n\
             | 3 V | area3 | true pass | fail: e |\n\
             | 1 t | area1 | flagged pass (a, b) | not run: r |\n"
        );
    }

    /// A flagged pass of one app is no flagged pass of another: the suite is part of the key.
    #[test]
    fn the_suite_is_part_of_the_key() {
        let b = Before::parse(REPORT).unwrap();
        let regs = [(id(2, "U"), "fail: e".to_string())];
        assert_eq!(table("29.1", None, &regs, &b, &|_| None).0, 1);
        assert_eq!(table("29.1 OnPrem", Some("OnPrem"), &regs, &b, &|_| None).0, 0);
    }

    #[test]
    fn no_regression_is_one_line() {
        let (lost, s) = table("27.5", None, &[], &Before::default(), &|_| None);
        assert_eq!(
            (lost, s.as_str()),
            (
                0,
                "Pass loss, BC 27.5: 0 true pass(es) lost (must be 0), 0 flagged pass(es) lost\n"
            )
        );
        assert!(Before::parse("{\"flagged_passes\": [{\"codeunit\": 1}]}").is_err());
    }

    /// A line a pull request adds for a case the base oracle had hides a lost pass from the regressions; a true pass
    /// among them blocks as one does (ADR-081 decision 1b).
    #[test]
    fn accepted_lines_of_true_passes_are_found() {
        let b = Before::parse(REPORT).unwrap();
        let added = [id(1, "T"), id(3, "V"), id(2, "U")];
        assert_eq!(true_passes(None, &added, &b), [&id(3, "V"), &id(2, "U")]);
        assert_eq!(true_passes(Some("OnPrem"), &added, &b), [&id(1, "T"), &id(3, "V")]);
    }
}
