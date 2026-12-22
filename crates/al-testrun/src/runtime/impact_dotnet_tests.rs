//! Which .NET calls the impact trace counts (`--affected`, ADR-050 decision 6): the harness's own rule, which the corpus
//! cannot reach. The company-open calls of the Microsoft apps are no test's (al-vm `Session::note_dotnet`).
use super::*;

const SRC: &str = "dotnet { assembly(\"mscorlib\") { type(\"System.UriBuilder\"; \"UriBuilder\") { } } }
    codeunit 50110 Step { procedure CallDotNet() var B: DotNet UriBuilder; begin B := B.UriBuilder(); end; }";

/// Whether the trace says .NET was reached after `Step.CallDotNet`, its app a dependency or not, run while the session
/// opens the company or not. The call itself has no .NET host here: it is noted before it is made.
fn noted(dependency: bool, opening_company: bool) -> bool {
    let (l, mut engine) = super::tests::engine_for(SRC);
    std::sync::Arc::get_mut(&mut engine)
        .expect("a fresh engine")
        .program
        .apps[0]
        .dependency = dependency;
    let o = (l.program.objects.iter()).position(|o| o.name == "Step").expect("Step");
    let mut session = Session::new(engine);
    session.enable_impact_trace();
    session.opening_company = opening_company;
    let inst = session.instance(o);
    let _ = session.call(o, 0, inst, Vec::new());
    session.take_impact_trace().dotnet
}

#[test]
fn dotnet_of_a_dependency_app_while_opening_the_company_is_no_tests_state() {
    assert!(!noted(true, true), "Microsoft's company-open code made every codeunit a .NET one");
}

#[test]
fn dotnet_of_the_apps_under_test_or_after_the_company_open_counts() {
    assert!(noted(false, true));
    assert!(noted(true, false));
}
