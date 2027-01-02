// The scans of production code stop at the first `#[cfg(test)]` of a file; a test module in a file of its own starts with one.
#[cfg(test)]
use super::*;
use al_sema::workspace::AppSource;

/// `RecordRef.Get` of a RecordId of no table as a statement, from a test codeunit with `TestPermissions = Disabled`: each
/// test fails with the text of the missing-object error, so the outcome shows the caller it names (al-vm
/// `missing_object.rs` `missing_table_of_record_ref_get`). The test codeunit's routing decides the caller of the test
/// method; a neighbor app runs under al-runner's own runner only, so the hub leg is reached here.
const SRC: &str = "
codeunit 60411 \"RGC Helper\"
{
    procedure DoGet(var RR: RecordRef; R: RecordId)
    begin
        RR.Get(R);
    end;
}

codeunit 60410 \"RGC Tests\"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure A_InTest()
    var
        R: RecordId;
        RR: RecordRef;
    begin
        Evaluate(R, '98765');
        asserterror RR.Get(R);
        Error(GetLastErrorText());
    end;

    [Test]
    procedure B_OtherCodeunit()
    var
        Helper: Codeunit \"RGC Helper\";
        R: RecordId;
        RR: RecordRef;
    begin
        Evaluate(R, '98765');
        asserterror Helper.DoGet(RR, R);
        Error(GetLastErrorText());
    end;
}
";

/// The texts the tests of [`SRC`] fail with on BC `bc`, on the TestRunnerHub leg (`hub_leg`) or under runner 130450.
fn texts(bc: &str, hub_leg: bool) -> Vec<String> {
    fail_texts(SRC, 60410, bc, hub_leg)
}

/// The texts the tests of codeunit `id` in `src` fail with on BC `bc`, on the TestRunnerHub leg (`hub_leg`) or under runner 130450.
pub(super) fn fail_texts(src: &str, id: u32, bc: &str, hub_leg: bool) -> Vec<String> {
    fails_and_hits(src, id, bc, hub_leg)
        .into_iter()
        .map(|(text, _)| text)
        .collect()
}

/// [`fail_texts`], each with the ids of the assumptions its test hit.
pub(super) fn fails_and_hits(src: &str, id: u32, bc: &str, hub_leg: bool) -> Vec<(String, Vec<&'static str>)> {
    let (ws, l) = al_sema::lower::compile(
        vec![AppSource {
            id: "a".into(),
            name: "a".into(),
            dependencies: vec![],
            files: vec![("f.al".into(), src.into())],
        }],
        &Default::default(),
    );
    assert!(ws.diagnostics.is_empty(), "{:?}", ws.diagnostics);
    let target = al_version::Target::for_bc(al_version::BcVersion::parse(bc).unwrap());
    let mut engine = Engine::with_target(l.program.clone(), Vec::new().into_iter().collect(), Some(target));
    std::sync::Arc::get_mut(&mut engine)
        .expect("a fresh engine")
        .emit_version = al_vm::emit_version::EmitVersion::known(29022);
    let object = l.program.objects.iter().position(|o| o.id == Some(id)).unwrap();
    let mut scratch = Scratch {
        hub_leg,
        ..Scratch::new(crate::host::RunClock::begin())
    };
    let mut hits = Vec::new();
    let out = run::run_codeunit_core(
        &engine,
        &l,
        object,
        None,
        TestIsolation::Codeunit,
        None,
        &mut Vec::new(),
        &mut Vec::new(),
        &mut hits,
        &mut scratch,
        None,
        false,
    );
    out.into_iter()
        .map(|(name, o)| match o {
            Outcome::Fail(m) => {
                let of_test = hits.iter().filter(|(n, _)| *n == name).flat_map(|(_, h)| h.iter());
                (m, of_test.map(|a| a.info().id).collect())
            }
            other => panic!("{other:?}"),
        })
        .collect()
}

pub(super) fn caller(text: &str) -> &str {
    let start = text.find("from the object ").expect(text) + "from the object ".len();
    &text[start..start + text[start..].find(". An object").expect(text)]
}

// Runner 130450 calls the test method: the statement in it names "Test Runner - Mgt", on BC 27 and from BC 28 alike
// (corpus PR 1906, RecordRefGetCallerName.al:121, :2098-2452); a procedure of another codeunit names the test codeunit
// (:468-614, :1269-1421).
#[test]
fn under_runner_130450_the_test_method_names_test_runner_mgt() {
    for bc in ["27.5", "28.5", "29.0"] {
        let t = texts(bc, false);
        assert_eq!(caller(&t[0]), "Test Runner - Mgt", "BC {bc}");
        assert_eq!(caller(&t[1]), "RGC Tests", "BC {bc}");
    }
}

// The TestRunnerHub adds no frame from BC 28: the statement in the test method names the test codeunit (:118); BC 27 runs
// the hub leg under runner 130450 (:121).
#[test]
fn on_the_hub_leg_the_test_method_names_the_test_codeunit_from_bc_28() {
    assert_eq!(caller(&texts("28.5", true)[0]), "RGC Tests");
    assert_eq!(caller(&texts("29.0", true)[0]), "RGC Tests");
    assert_eq!(caller(&texts("27.5", true)[0]), "Test Runner - Mgt");
    assert_eq!(caller(&texts("28.5", true)[1]), "RGC Tests");
}
