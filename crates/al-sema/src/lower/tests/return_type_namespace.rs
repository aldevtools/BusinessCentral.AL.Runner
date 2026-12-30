//! The record a procedure of another app returns, read by a caller whose namespace has a table of the same name
//! (al-runner issue 9892; assumption `return-type-declaring-namespace`).
use super::*;

const LIB: &str = "namespace A.B;\n\
    table 50912 Doc { fields { field(1; Code; Code[10]) { } } procedure Describe(): Text begin exit(Code); end; }\n\
    codeunit 50913 Maker { procedure Make() R: Record Doc begin end; }";

fn lower_with_lib(src: &str) -> Lowered {
    let app = |id: &str, deps: Vec<String>, src: &str| AppSource {
        id: id.into(),
        name: id.into(),
        dependencies: deps,
        files: vec![(format!("{id}.al"), src.to_string())],
    };
    let ws = Workspace::load(
        vec![app("lib", vec![], LIB), app("main", vec!["lib".into()], src)],
        &Default::default(),
    );
    let members = crate::members::build(&ws);
    let checked = crate::check::check(&ws, &members, &al_builtins::catalog::Catalog::load());
    lower_with_positions(&ws, &members, &checked, false)
}

fn user(head: &str, read: &str) -> String {
    format!(
        "{head} codeunit 50915 User {{ procedure P(): Text var M: Codeunit A.B.Maker; begin exit(M.Make(){read}); end; }}"
    )
}

fn al_codes(l: &Lowered) -> Vec<&str> {
    l.al_diagnostics.iter().map(|d| d.code).collect()
}

fn assumes(l: &Lowered) -> bool {
    format!("{:?}", l.program.objects).contains("Assume(ReturnTypeDeclaringNamespace)")
}

#[test]
fn a_member_of_the_returned_record_is_read_on_the_declaring_namespaces_table_and_flagged() {
    let twin = "namespace C.D; table 50914 Doc { fields { field(1; Other; Integer) { } } }";
    for read in [".Code", ".Describe()"] {
        let l = lower_with_lib(&user(twin, read));
        assert!(al_codes(&l).is_empty(), "{read}: {}", al_codes(&l).join(","));
        assert!(assumes(&l), "{read}");
    }
}

#[test]
fn a_caller_that_finds_the_same_table_or_none_keeps_mains_result() {
    for head in ["namespace C.D; using A.B;", "namespace C.D;"] {
        let l = lower_with_lib(&user(head, ".Code"));
        assert!(al_codes(&l).is_empty(), "{head}: {}", al_codes(&l).join(","));
        assert!(!assumes(&l), "{head}");
    }
}
