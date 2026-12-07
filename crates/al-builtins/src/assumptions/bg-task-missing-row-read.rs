BgTaskMissingRowRead => {
    id: "bg-task-missing-row-read",
    assumed: "A page background task's worker of a Card page that reads a row K of a database table with a row read of the query cache (Get with every primary-key field, or an ascending FindFirst whose filters set every primary-key field to one value), after a first read of K that found it missing (the test session's Get or FindFirst, or the worker's own), answers what the table holds of K after the commits since: a commit of an insert of K, of an insert or a modify of another row, of a ModifyAll or of a DeleteAll is seen; an insert of K that the test session has not committed stays invisible (with no first read the worker sees it, which main serves). Get and FindFirst agree. \
    The row entry of K, which answered 'missing', holds while no commit wrote K itself (a commit of an insert, a modify or a delete of K ends it), no worker's SelectLatestVersion covered the table, and no committed row of K existed then or now: a commit of another row of the table changes the table's stamp and not this entry. \
    A commit of a Truncate of the table, a first read that found K, a page of another type than Card, a temporary table, another company, and every read the query cache does not take as a row read are not served by this entry: they keep main's answer or refusal.",
    tests: "No Microsoft test: al-runner issue 10422 (the reporter's five cases: a first read of a missing row, an insert of another row, a commit, then the worker's read answers 'missing' on real BC; also with the insert of the row itself after the commit, and with the worker's own first read).",
    probe: "Corpus pull request 2017 at f00336500, tests/al-language/testpage/bgtask-query-cache/ (BgCacheFixtures.al fixtures; BgCacheTGM.al:55, :91, :103, :115, :127, :139 the test session's Get first; BgCacheTFM.al the test session's FindFirst first; BgCacheWM.al:115 the worker's first read; BgCacheNM.al:103 the control with no first read), 196 cells, identical on local Business Central, one build of each of the three supported majors.",
    awaiting: Awaiting {
        issues: &[10422],
        cases: &[r#"corpus-pr2017:"BgCache TG M""#, r#"corpus-pr2017:"BgCache TF M""#, r#"corpus-pr2017:"BgCache W M""#, r#"corpus-pr2017:"BgCache N M""#, r#"corpus-pr2017:"BgCache TG F""#, r#"corpus-pr2017:"BgCache TF F""#, r#"corpus-pr2017:"BgCache W F""#, r#"corpus-pr2017:"BgCache N F""#, r#"corpus-pr2017:"BgCache TG U""#, r#"corpus-pr2017:"BgCache W U""#],
        since: "2026-12-07",
    },
}
