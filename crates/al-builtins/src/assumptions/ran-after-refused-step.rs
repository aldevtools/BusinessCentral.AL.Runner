RanAfterRefusedStep => {
    id: "ran-after-refused-step",
    assumed: "A test ran after a step whose state it shares was refused (ADR-083): install code of an app under test that did not run to its end and wrote a table the test touches, the company setup of the run (`--company-data`) or a dependency's platform subscriber, the test codeunit's OnRun, an earlier test of the same codeunit refused before it started or while it ran (or a runner step around it), or, in a --strict-order session, an earlier codeunit that stopped. BC ran that step to its end; the state it would have left is not known here. The test's own result is what the runtime computed from the state it had.",
    tests: "Every test that ran after such a step: every later test of the codeunit (any TestIsolation), every test of the codeunit after a refused OnRun, every test that touches a table of install code that did not run to its end, and every codeunit after a stopped one in a --strict-order session.",
    probe: "None: this marks a gap in what the runtime ran, not a behavior of BC. It goes away for a test when the step before it runs to its end.",
}
