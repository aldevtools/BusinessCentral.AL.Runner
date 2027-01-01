//! A family with a list of bases runs clean: the corpus pins it (corpus pull request 1786; al-runner issue 9865).
use super::*;

const IFACES: &str = "interface IFirst { procedure First(); } interface ISecond { procedure Second(); } \
    interface IBoth extends IFirst, ISecond { } interface IOne extends IFirst { }";

fn user(body: &str) -> String {
    format!(
        "codeunit 50101 Impl implements IBoth {{ procedure First() begin end; procedure Second() begin end; }} \
         codeunit 50102 User {{ procedure Run() var B: Interface IBoth; F: Interface IFirst; O: Interface IOne; begin {body} end; }}"
    )
}

fn assumes(l: &Lowered) -> bool {
    format!("{:?}", l.program.objects).contains("Assume(")
}

#[test]
fn a_call_a_conversion_and_a_test_through_a_multi_base_interface_are_not_flagged() {
    for body in ["B.Second();", "F := B;", "F := B; if F is IBoth then;"] {
        let (_, l) = lower_files(&[("i.al", IFACES), ("u.al", &user(body))], false);
        assert!(l.al_diagnostics.is_empty(), "{body}: {:?}", l.al_diagnostics);
        assert!(!assumes(&l), "{body}");
    }
}

#[test]
fn a_single_base_interface_keeps_mains_unflagged_result() {
    // Its own interfaces, apart from the multi-base ones: a base shared with one (IFirst here) is the family's.
    let single = "interface ISole { procedure First(); } interface IOne extends ISole { } \
        codeunit 50101 Impl implements IOne { procedure First() begin end; } \
        codeunit 50102 User { procedure Run() var O: Interface IOne; S: Interface ISole; begin S := O; O.First(); end; }";
    let (_, l) = lower_files(&[("i.al", single)], false);
    assert!(l.al_diagnostics.is_empty(), "{:?}", l.al_diagnostics);
    assert!(!assumes(&l));
}

/// An enum that implements a derived interface, assigned to a base interface variable, compiles but BC cannot publish
/// the app (header of corpus pull request 1786): the procedure is refused, with one base and with a list of bases.
#[test]
fn an_enum_of_a_derived_interface_assigned_to_a_base_is_refused() {
    for derived in [
        "interface IDer extends IFirst { }",
        "interface IDer extends IFirst, ISecond { }",
    ] {
        let src = format!(
            "{IFACES} {derived} codeunit 50101 Impl implements IDer {{ procedure First() begin end; procedure Second() begin end; }} \
             enum 50100 Kind implements IDer {{ Extensible = true; value(0; A) {{ Implementation = IDer = Impl; }} }} \
             codeunit 50102 User {{ procedure Run() var K: Enum Kind; F: Interface IFirst; begin F := K; end; }}"
        );
        let (_, l) = lower_files(&[("i.al", &src)], false);
        let reasons: Vec<String> = l
            .unsupported
            .iter()
            .flatten()
            .flatten()
            .map(|r| format!("{r:?}"))
            .collect();
        assert!(
            reasons.iter().any(|r| r.contains("cannot publish")),
            "{derived}: {reasons:?}"
        );
    }
}

fn reasons(l: &Lowered) -> Vec<String> {
    l.unsupported
        .iter()
        .flatten()
        .flatten()
        .map(|r| format!("{r:?}"))
        .collect()
}

const DEFAULTS: &str = "interface PDA { procedure Req(): Integer; procedure Opt(): Integer begin exit(5); end; } \
    interface PDB { procedure Other(): Integer; } interface PDBoth extends PDA, PDB { } \
    codeunit 50000 Omits implements PDBoth { procedure Req(): Integer begin exit(1); end; procedure Other(): Integer begin exit(2); end; } ";

/// Whether a call in the program runs a default body for a codeunit that omits the member (a `DEFAULT_BODY` target).
fn serves_a_default(l: &Lowered) -> bool {
    format!("{:?}", l.program.objects).contains(&format!(", {})", al_ir::walk::DEFAULT_BODY))
}

fn lower_one(src: &str) -> Lowered {
    let (_, l) = lower_files(&[("i.al", src)], false);
    assert!(l.al_diagnostics.is_empty(), "{:?}", l.al_diagnostics);
    l
}

/// Probe header of IxMultiExtendsDefaults.al (corpus pull request 1786): a default member the codeunit omits,
/// called through a variable of the DERIVED interface, raises an uncatchable CLR exception on BC 29 when a base has a default
/// member; through a base variable it works. The omitting codeunit is left off the targets, so only a call on its instance
/// refuses when it runs; the call is not refused as a whole.
#[test]
fn an_omitted_default_member_called_through_the_derived_interface_leaves_the_codeunit_off() {
    let l = lower_one(&format!(
        "{DEFAULTS} codeunit 50001 U {{ procedure Run() var D: Interface PDBoth; begin D.Opt(); end; }}"
    ));
    assert!(reasons(&l).is_empty(), "{:?}", reasons(&l));
    assert!(!serves_a_default(&l));
}

#[test]
fn an_omitted_default_member_called_through_the_base_interface_is_served() {
    let l = lower_one(&format!(
        "{DEFAULTS} codeunit 50001 U {{ procedure Run() var D: Interface PDA; begin D.Opt(); end; }}"
    ));
    assert!(reasons(&l).is_empty(), "{:?}", reasons(&l));
    assert!(serves_a_default(&l));
}

/// Review round 2, HIGH 1: the header says the crash holds for a default member of the derived interface itself and of an
/// interface that extends the derived one, whenever a base has a default member.
#[test]
fn an_omitted_own_or_chain_default_member_is_left_off_when_a_base_has_a_default_member() {
    let own = DEFAULTS.replace(
        "interface PDBoth extends PDA, PDB { }",
        "interface PDBoth extends PDA, PDB { procedure Own(): Integer begin exit(7); end; }",
    );
    let l = lower_one(&format!(
        "{own} codeunit 50001 U {{ procedure Run() var D: Interface PDBoth; begin D.Own(); end; }}"
    ));
    assert!(reasons(&l).is_empty(), "{:?}", reasons(&l));
    assert!(!serves_a_default(&l), "own default through the derived interface");
    let chain = format!(
        "{DEFAULTS} interface PDChain extends PDBoth {{ procedure ChainDef(): Integer begin exit(8); end; }} \
         codeunit 50002 ChainOmits implements PDChain {{ procedure Req(): Integer begin exit(1); end; procedure Other(): Integer begin exit(2); end; }} \
         codeunit 50001 U {{ procedure Run() var C: Interface PDChain; begin C.ChainDef(); end; }}"
    );
    let l = lower_one(&chain);
    assert!(reasons(&l).is_empty(), "{:?}", reasons(&l));
    assert!(!serves_a_default(&l), "chain default through the chain interface");
}

const OWN: &str = "interface RA { procedure ReqA(): Integer; } interface RB { procedure ReqB(): Integer; } \
    interface ROwn extends RA, RB { procedure Own(): Integer begin exit(this.ReqA() + this.ReqB()); end; } \
    codeunit 50000 OwnOmits implements ROwn { procedure ReqA(): Integer begin exit(1); end; procedure ReqB(): Integer begin exit(2); end; } ";

/// IxMultiExtendsDefaults.al cells `OwnDefault_BasesHaveOnlyRequiredMembers_*`: with default members only in the derived
/// interface the omitted default works, and its body calls the members of the bases through `this` (`OwnCall`).
#[test]
fn an_own_default_whose_bases_have_only_required_members_is_served_and_calls_the_bases_through_this() {
    let l = lower_one(&format!(
        "{OWN} codeunit 50001 U {{ procedure Run() var D: Interface ROwn; begin D.Own(); end; }}"
    ));
    assert!(reasons(&l).is_empty(), "{:?}", reasons(&l));
    assert!(serves_a_default(&l));
}

/// A `this` call of a member of a base in a default body of an interface that extends ONE base is not measured: it keeps
/// main's refusal.
#[test]
fn a_this_call_of_a_base_member_with_one_base_keeps_mains_refusal() {
    let src = "interface SA { procedure ReqA(): Integer; } interface SOwn extends SA { procedure Own(): Integer begin exit(this.ReqA()); end; } \
        codeunit 50000 Omits implements SOwn { procedure ReqA(): Integer begin exit(1); end; } \
        codeunit 50001 U { procedure Run() var D: Interface SOwn; begin D.Own(); end; }";
    let l = lower_one(src);
    assert!(
        reasons(&l).iter().any(|r| r.contains("without a receiver")),
        "{:?}",
        reasons(&l)
    );
}

/// Review round 2, HIGH 3: the shapes the header of IxMultiExtends.al lists as "not measured, so a runner must refuse".
#[test]
fn the_unmeasured_collection_and_variant_shapes_of_a_list_family_are_refused() {
    for body in [
        "L.Add(B); L.Get(1).First();",
        "M.Add(1, B); M.Get(1).Second();",
        "V := B;",
        "LB.Add(B); foreach B in LB do B.First();",
        "LB.Add(B); LB.Set(1, B);",
        "LV.Add(B);",
    ] {
        let l = lower_one(&format!(
            "{IFACES} codeunit 50101 Impl implements IBoth {{ procedure First() begin end; procedure Second() begin end; }} \
             codeunit 50102 User {{ procedure Run() var B: Interface IBoth; L: List of [Interface IFirst]; LB: List of [Interface IBoth]; \
             M: Dictionary of [Integer, Interface IBoth]; V: Variant; LV: List of [Variant]; begin {body} end; }}"
        ));
        assert!(!reasons(&l).is_empty(), "{body}: served");
    }
}

/// IxMultiExtends.al `Derived_AsParameterReturnValueAndListItem` and IxMultiExtendsShapes.al of the same name: `Add`,
/// `Get(Index, var Item)` and `Count` of a List of the derived interface or of a base, filled from the derived interface.
#[test]
fn the_measured_list_methods_of_a_list_family_are_served() {
    let l = lower_one(&format!(
        "{IFACES} codeunit 50101 Impl implements IBoth {{ procedure First() begin end; procedure Second() begin end; }} \
         codeunit 50102 User {{ procedure Run() var B: Interface IBoth; I: Interface IFirst; L: List of [Interface IFirst]; LB: List of [Interface IBoth]; \
         begin L.Add(B); L.Get(1, I); I.First(); LB.Add(B); LB.Get(1, B); B.Second(); if LB.Count() = 1 then; end; }}"
    ));
    assert!(reasons(&l).is_empty(), "{:?}", reasons(&l));
    assert!(!assumes(&l));
}

/// A codeunit added to a List of the family runs clean too: the pin measures it.
#[test]
fn a_codeunit_added_to_a_list_of_a_list_family_is_not_flagged() {
    let l = lower_one(&format!(
        "{IFACES} codeunit 50101 Impl implements IBoth {{ procedure First() begin end; procedure Second() begin end; }} \
         codeunit 50102 User {{ procedure Run() var I: Codeunit Impl; LB: List of [Interface IBoth]; begin LB.Add(I); end; }}"
    ));
    assert!(reasons(&l).is_empty(), "{:?}", reasons(&l));
    assert!(!assumes(&l));
}

/// IxMultiExtendsDefaults.al header: a List holding the derived interface of a family with default members is not measured.
#[test]
fn a_list_of_a_family_with_default_members_is_refused() {
    let l = lower_one(&format!(
        "{DEFAULTS} codeunit 50001 U {{ procedure Run() var D: Interface PDBoth; L: List of [Interface PDBoth]; Om: Codeunit Omits; begin D := Om; L.Add(D); end; }}"
    ));
    assert!(!reasons(&l).is_empty());
}

/// Lowers `apps` (id, the ids it depends on, source, kind), the first one the app of the code the tests read.
pub(super) fn lower_apps(apps: &[(&str, &[&str], &str, crate::workspace::AppKind)]) -> Lowered {
    use crate::workspace::AppSource;
    let ws = Workspace::load_apps(
        apps.iter()
            .map(|&(id, deps, src, _)| AppSource {
                id: id.into(),
                name: id.into(),
                dependencies: deps.iter().map(|d| d.to_string()).collect(),
                files: vec![(format!("{id}.al"), src.to_string())],
            })
            .collect(),
        apps.iter().map(|a| a.3).collect(),
        &Default::default(),
    );
    let members = crate::members::build(&ws);
    let checked = crate::check::check(&ws, &members, &al_builtins::catalog::Catalog::load());
    lower_with_positions(&ws, &members, &checked, false)
}

/// "Another app" is another app id, whatever its kind (review round 6): each test below runs with the other app as a
/// dependency app and as a second workspace app (a main app and a test app both passed as APP).
pub(super) const OTHER_APP_KINDS: [crate::workspace::AppKind; 2] = [
    crate::workspace::AppKind::Dependency,
    crate::workspace::AppKind::Workspace,
];

fn dep_apps(dep: &str, main: &str, kind: crate::workspace::AppKind) -> Lowered {
    use crate::workspace::AppKind;
    lower_apps(&[("main", &["dep"], main, AppKind::Workspace), ("dep", &[], dep, kind)])
}

/// A list family that spans another app is served in the clauses the cells of IxMultiExtendsCrossApp.al and
/// `BaseFromAnotherApp` of IxMultiExtends.al measure: roots of the other app in a local list, a list of the other app
/// implemented here or extended alone by a local interface, a local list with a default member of its own. Served and
/// marked, as the open probe has them: a one-base interface of the other app under a local list, and a root of the other app
/// that only a local interface with one base extends. Refused: a default member in a local root and a List of the family.
#[test]
fn a_list_family_that_spans_another_app_is_served_in_the_measured_clauses_only() {
    for kind in OTHER_APP_KINDS {
        let dep = "interface DL1 { procedure L1(): Integer; } interface DL2 { procedure L2(): Integer; } \
                   interface DLBoth extends DL1, DL2 { } \
                   interface DA { procedure A(): Integer; } interface DB extends DA { } interface DTop { procedure Top(): Integer; }";
        let refused = |main: &str| {
            let l = dep_apps(dep, main, kind);
            assert!(
                reasons(&l).iter().any(|r| r.contains("not measured")),
                "{main}: {:?}",
                reasons(&l)
            );
        };
        let served = |main: &str| {
            let l = dep_apps(dep, main, kind);
            assert!(reasons(&l).is_empty(), "{main}: {:?}", reasons(&l));
            assert!(!assumes(&l), "{main}");
        };
        let probed = |main: &str| {
            let l = dep_apps(dep, main, kind);
            assert!(reasons(&l).is_empty(), "{main}: {:?}", reasons(&l));
            assert!(assumes(&l), "{main}");
        };
        // The cell's shape (IxMultiExtends.al:510-545, IxMultiExtendsCrossApp.al `TwoRootsOfOtherApp`), called through the list
        // and through the root of the other app: the other app's interface is a root, so it is served.
        let cell = "interface LocC { procedure C(): Integer; } interface X extends DTop, LocC { } \
             codeunit 50000 Impl implements X { procedure Top(): Integer begin exit(1); end; procedure C(): Integer begin exit(2); end; }";
        for body in [
            "var X: Interface X; I: Codeunit Impl; begin X := I; X.C(); end;",
            "var X: Interface X; T: Interface DTop; I: Codeunit Impl; begin X := I; T := X; T.Top(); end;",
        ] {
            served(&format!("{cell} codeunit 50001 U {{ procedure Run() {body} }}"));
        }
        // A default member on the list (`OwnDefault_RootOfOtherApp`): served. On the local base: refused.
        served(
            "interface LocC { procedure C(): Integer; } interface X extends DTop, LocC { procedure Own(): Integer begin exit(3); end; } \
             codeunit 50000 Impl implements X { procedure Top(): Integer begin exit(1); end; procedure C(): Integer begin exit(2); end; } \
             codeunit 50001 U { procedure Run() var X: Interface X; I: Codeunit Impl; begin X := I; X.Top(); end; }",
        );
        refused(
            "interface XDef { procedure BaseDef(): Integer begin exit(3); end; } interface XBoth extends DTop, XDef { } \
             codeunit 50000 XImpl implements XBoth { procedure Top(): Integer begin exit(1); end; } \
             codeunit 50001 U { procedure Run() var B: Interface XDef; I: Codeunit XImpl; begin B := I; B.BaseDef(); end; }",
        );
        let impl_both = "codeunit 50000 Impl implements DLBoth { procedure L1(): Integer begin exit(1); end; procedure L2(): Integer begin exit(2); end; }";
        for body in [
            "var F: Interface DL1; I: Codeunit Impl; begin F := I; F.L1(); end;",
            "var B: Interface DLBoth; I: Codeunit Impl; begin B := I; B.L2(); end;",
        ] {
            served(&format!("{impl_both} codeunit 50001 U {{ procedure Run() {body} }}"));
        }
        refused(&format!(
            "{impl_both} codeunit 50001 U {{ procedure Run() var L: List of [Interface DLBoth]; I: Codeunit Impl; begin L.Add(I); end; }}"
        ));
        let over = "interface OverDL extends DLBoth { } \
            codeunit 50000 Impl implements OverDL { procedure L1(): Integer begin exit(1); end; procedure L2(): Integer begin exit(2); end; }";
        for body in [
            "var O: Interface OverDL; I: Codeunit Impl; begin O := I; O.L1(); end;",
            "var O: Interface OverDL; S: Interface DL2; I: Codeunit Impl; begin O := I; S := O; S.L2(); end;",
        ] {
            served(&format!("{over} codeunit 50001 U {{ procedure Run() {body} }}"));
        }
        probed(
            "interface LocC { procedure C(): Integer; } interface X extends DB, LocC { } \
             codeunit 50000 Impl implements X { procedure A(): Integer begin exit(1); end; procedure C(): Integer begin exit(2); end; } \
             codeunit 50001 U { procedure Run() var X: Interface X; I: Codeunit Impl; begin X := I; X.C(); end; }",
        );
        probed(
            "interface LocC { procedure C(): Integer; } interface Y extends DTop { } interface X extends Y, LocC { } \
             codeunit 50000 Impl implements X { procedure Top(): Integer begin exit(1); end; procedure C(): Integer begin exit(2); end; } \
             codeunit 50001 U { procedure Run() var X: Interface X; I: Codeunit Impl; begin X := I; X.C(); end; }",
        );
    }
}

/// How a family is answered: as the pinned corpus has it, marked as the open probe of `interface-list-of-other-app` has it,
/// or refused.
#[derive(Clone, Copy, Debug, PartialEq)]
enum Answer {
    Clean,
    Marked,
    Refused,
}

/// One dependency app, one test app. Each row that is not `Clean` differs from a cell of IxMultiExtendsCrossApp.al in one fact.
#[test]
fn the_clauses_next_to_the_cross_app_cells_are_marked_or_refused() {
    use Answer::{Clean, Marked, Refused};
    let dep = "interface A { procedure MA(); } interface B { procedure MB(); } interface C { procedure MC(); } ";
    let list = "interface FL extends A, B { procedure MFL(); } ";
    let (ma, mb, mc) = (
        "procedure MA() begin end; ",
        "procedure MB() begin end; ",
        "procedure MC() begin end; ",
    );
    let (mfl, ml) = ("procedure MFL() begin end; ", "procedure ML() begin end; ");
    let extra_roots = |before: &str, after: &str| (1..10).map(|n| format!("{before}{n}{after}")).collect::<String>();
    let root = "interface L { procedure ML(); } ";
    // (what, the dependency's list, the test app without the user, the interface called, the answer)
    let rows: Vec<(&str, String, String, &str, Answer)> = vec![
        (
            "a list of the other app",
            list.into(),
            format!("codeunit 1 I implements FL {{ {ma}{mb}{mfl} }}"),
            "FL",
            Clean,
        ),
        (
            "a list of three roots of the other app",
            "interface FL extends A, B, C { } ".into(),
            format!("codeunit 1 I implements FL {{ {ma}{mb}{mc} }}"),
            "FL",
            Marked,
        ),
        (
            "a list of twelve roots of the other app",
            format!(
                "{} interface FL extends A, B, C, {} {{ }} ",
                extra_roots("interface R", " { } "),
                extra_roots("R", ", ").trim_end_matches(", ")
            ),
            format!("codeunit 1 I implements FL {{ {ma}{mb}{mc} }}"),
            "FL",
            Marked,
        ),
        (
            "a list of three roots of the other app, an enum of this app",
            "interface FL extends A, B, C { } ".into(),
            format!(
                "codeunit 1 I implements FL {{ {ma}{mb}{mc} }} enum 2 E implements FL {{ value(0; P) {{ Implementation = FL = I; }} }}"
            ),
            "FL",
            Refused,
        ),
        (
            "a list of three roots of the other app, one with a default member",
            "interface D { procedure Def() begin end; } interface FL extends A, B, D { } ".into(),
            format!("codeunit 1 I implements FL {{ {ma}{mb} }}"),
            "A",
            Refused,
        ),
        (
            "a root of the other app under a local one-base interface in a local list, an enum of this app",
            String::new(),
            format!(
                "{root} interface Y extends A {{ }} interface X extends Y, L {{ }} codeunit 1 I implements X {{ {ma}{ml} }} enum 2 E implements X {{ value(0; P) {{ Implementation = X = I; }} }}"
            ),
            "X",
            Refused,
        ),
        (
            "a list of the other app over a list of it",
            format!("{list} interface FM extends FL, C {{ }} "),
            format!("codeunit 1 I implements FM {{ {ma}{mb}{mc}{mfl} }}"),
            "FM",
            Marked,
        ),
        (
            "a list of the other app beside a local root",
            list.into(),
            format!("{root} interface X extends FL, L {{ }} codeunit 1 I implements X {{ {ma}{mb}{mfl}{ml} }}"),
            "X",
            Marked,
        ),
        (
            "an enum of this app that implements the list of the other app",
            list.into(),
            format!(
                "codeunit 1 I implements FL {{ {ma}{mb}{mfl} }} enum 2 E implements FL {{ value(0; P) {{ Implementation = FL = I; }} }}"
            ),
            "FL",
            Refused,
        ),
        (
            "a default member in the list of the other app",
            "interface FL extends A, B { procedure Def() begin end; } ".into(),
            format!("codeunit 1 I implements FL {{ {ma}{mb} }}"),
            "A",
            Refused,
        ),
        (
            "a default member in a local interface over the list of the other app",
            list.into(),
            format!(
                "interface Y extends FL {{ procedure Def() begin end; }} codeunit 1 I implements Y {{ {ma}{mb}{mfl} }}"
            ),
            "Y",
            Refused,
        ),
        (
            "a default member in a root of the other app",
            "interface D { procedure MA(); procedure Def() begin end; } ".into(),
            format!("{root} interface X extends D, L {{ }} codeunit 1 I implements X {{ {ma}{ml} }}"),
            "X",
            Clean,
        ),
        (
            "a root with a default member also under a local interface with one base",
            "interface D { procedure MA(); procedure Def() begin end; } ".into(),
            format!(
                "{root} interface X extends D, L {{ }} interface Z extends D {{ }} codeunit 1 I implements X, Z {{ {ma}{ml} }}"
            ),
            "Z",
            Refused,
        ),
        (
            "default members beside an enum",
            "interface D { procedure MA(); procedure Def() begin end; } ".into(),
            format!(
                "{root} interface X extends D, L {{ }} codeunit 1 I implements X {{ {ma}{ml} }} enum 2 E implements X {{ value(0; P) {{ Implementation = X = I; }} }}"
            ),
            "X",
            Refused,
        ),
        (
            "default members in the list and in a base of the other app",
            "interface D { procedure MA(); procedure Def() begin end; } ".into(),
            format!(
                "{root} interface X extends D, L {{ procedure Own() begin end; }} codeunit 1 I implements X {{ {ma}{ml} }}"
            ),
            "X",
            Refused,
        ),
    ];
    for kind in OTHER_APP_KINDS {
        for (what, dep_list, main, through, answer) in &rows {
            let main = format!(
                "{main} codeunit 3 U {{ procedure Run() var V: Interface {through}; I: Codeunit I; begin V := I; V.MA(); end; }}"
            );
            let l = dep_apps(&format!("{dep}{dep_list}"), &main, kind);
            let refused = reasons(&l).iter().any(|r| r.contains("spans another app"));
            let got = match refused {
                true => Refused,
                false if assumes(&l) => Marked,
                false => Clean,
            };
            assert_eq!(got, *answer, "{what}: {:?}", reasons(&l));
            // The other reason is of a dependency's member that nothing calls.
            assert!(
                reasons(&l).iter().all(|r| refused || r.contains("no code reached it")),
                "{what}: {:?}",
                reasons(&l)
            );
        }
    }
}

/// A member with a page declared again over a root of the other app compiles (must-not-compile 3935 is the case of one app).
/// Marked where the other app has a list, refused beside a default member, and main's clean answer where it has roots only.
#[test]
fn a_page_member_declared_again_over_another_app_is_marked_only_where_main_refused_it() {
    let dep = "page 60000 Card { } interface A { procedure MA(P: Page Card); } interface B { } interface FL extends A, B { } \
        interface C { procedure MA(P: Page Card); } interface D { procedure MA(P: Page Card); procedure Def() begin end; }";
    for (bases, answer) in [
        ("FL", Answer::Marked),
        ("C, L", Answer::Clean),
        ("D, L", Answer::Refused),
    ] {
        let main = format!(
            "interface L {{ }} interface X extends {bases} {{ procedure MA(P: Page Card); }} \
             codeunit 1 I implements X {{ procedure MA(P: Page Card) begin end; }} \
             codeunit 3 U {{ procedure Run() var V: Interface X; I: Codeunit I; P: Page Card; begin V := I; V.MA(P); end; }}"
        );
        let l = dep_apps(dep, &main, crate::workspace::AppKind::Dependency);
        let got = match reasons(&l).iter().any(|r| r.contains("spans another app")) {
            true => Answer::Refused,
            false if assumes(&l) => Answer::Marked,
            false => Answer::Clean,
        };
        assert_eq!(got, answer, "{bases}: {:?}", reasons(&l));
    }
}

/// `ListOfOtherApp_EnumOfOtherApp` measures an enum of the other app that lists one interface and that nothing extends. An
/// enumextension (here of this app, with a codeunit of this app) and a second listed interface are refused.
#[test]
fn an_enum_of_the_other_app_is_served_only_as_the_cell_has_it() {
    let lists = "interface A { procedure MA(); } interface B { procedure MB(); } interface FL extends A, B { } \
        codeunit 60000 J implements FL { procedure MA() begin end; procedure MB() begin end; } ";
    let one = "enum 60001 E implements FL { Extensible = true; value(0; P) { Implementation = FL = J; } }";
    let two = "enum 60001 E implements FL, A { value(0; P) { Implementation = FL = J, A = J; } }";
    let extension = "codeunit 1 I implements FL { procedure MA() begin end; procedure MB() begin end; } \
        enumextension 2 X extends E { value(1; Q) { Implementation = FL = I; } } ";
    for kind in OTHER_APP_KINDS {
        for (enum_, extra, served) in [(one, "", true), (one, extension, false), (two, "", false)] {
            let main = format!(
                "{extra} codeunit 3 U {{ procedure Run() var V: Interface FL; E: Enum E; begin V := E; V.MA(); end; }}"
            );
            let l = dep_apps(&format!("{lists}{enum_}"), &main, kind);
            let refused = reasons(&l).iter().any(|r| r.contains("spans another app"));
            assert_eq!(refused, !served, "{enum_} {extra}: {:?}", reasons(&l));
        }
    }
}

/// A third app: the list of one app over a root of another (IxMultiExtendsCrossApp.al has two apps).
#[test]
fn a_list_of_another_app_over_roots_of_a_third_is_refused() {
    use crate::workspace::AppKind::{Dependency, Workspace};
    let main = "codeunit 1 I implements FL { procedure MA() begin end; procedure MB() begin end; } \
        codeunit 3 U { procedure Run() var V: Interface FL; I: Codeunit I; begin V := I; V.MA(); end; }";
    let l = lower_apps(&[
        ("main", &["mid", "low"], main, Workspace),
        (
            "mid",
            &["low"],
            "interface B { procedure MB(); } interface FL extends A, B { }",
            Dependency,
        ),
        ("low", &[], "interface A { procedure MA(); }", Dependency),
    ]);
    assert!(
        reasons(&l).iter().any(|r| r.contains("spans another app")),
        "{:?}",
        reasons(&l)
    );
}

/// `OwnDefault_RootOfOtherApp` has a default body that calls nothing: a `this` call of a member of the base of the other
/// app is not measured, one of the local base is (IxMultiExtendsDefaults.al `OwnCall`).
#[test]
fn a_this_call_in_an_own_default_reaches_only_a_base_of_the_same_app() {
    for (member, served) in [("ML", true), ("MA", false)] {
        let main = format!(
            "interface L {{ procedure ML(); }} interface X extends A, L {{ procedure Own() begin this.{member}(); end; }} \
             codeunit 1 I implements X {{ procedure MA() begin end; procedure ML() begin end; }} \
             codeunit 3 U {{ procedure Run() var V: Interface X; I: Codeunit I; begin V := I; V.Own(); end; }}"
        );
        let l = dep_apps(
            "interface A { procedure MA(); }",
            &main,
            crate::workspace::AppKind::Dependency,
        );
        assert_eq!(reasons(&l).is_empty(), served, "{member}: {:?}", reasons(&l));
    }
}

/// Review round 6: a list family whose list interface a codeunit of another app implements is refused, also when the family
/// itself is all of the app of the code.
#[test]
fn a_list_interface_implemented_by_another_app_is_refused() {
    use crate::workspace::AppKind;
    let main = "interface LA { procedure A(): Integer; } interface LB { procedure B(): Integer; } interface LBoth extends LA, LB { } \
        codeunit 50001 U { procedure Run(X: Interface LBoth) begin X.A(); end; }";
    let other = "codeunit 50100 OImpl implements LBoth { procedure A(): Integer begin exit(1); end; procedure B(): Integer begin exit(2); end; }";
    for kind in OTHER_APP_KINDS {
        let l = lower_apps(&[
            ("main", &[], main, AppKind::Workspace),
            ("other", &["main"], other, kind),
        ]);
        assert!(
            reasons(&l).iter().any(|r| r.contains("another app")),
            "{kind:?}: {:?}",
            reasons(&l)
        );
    }
}

/// Review round 3, HIGH 1: a List of one base whose sibling base has a default member is a List of a family with default
/// members (IxMultiExtendsDefaults.al header), filled from a codeunit or from a base variable.
#[test]
fn a_list_of_a_base_whose_sibling_base_has_a_default_member_is_refused() {
    for body in ["L.Add(I); L.Get(1, F); F.First();", "F := I; L.Add(F);"] {
        let l = lower_one(&format!(
            "interface SFirst {{ procedure First(): Integer; }} interface SSecond {{ procedure SDef(): Integer begin exit(2); end; }} \
             interface SBoth extends SFirst, SSecond {{ }} \
             codeunit 50000 SImpl implements SBoth {{ procedure First(): Integer begin exit(1); end; }} \
             codeunit 50001 U {{ procedure Run() var L: List of [Interface SFirst]; F: Interface SFirst; I: Codeunit SImpl; begin {body} end; }}"
        ));
        assert!(
            reasons(&l).iter().any(|r| r.contains("builtin List")),
            "{body}: {:?}",
            reasons(&l)
        );
    }
}

#[test]
fn an_overridden_default_member_called_through_the_derived_interface_is_served() {
    let src = DEFAULTS.replace(
        "procedure Other()",
        "procedure Opt(): Integer begin exit(9); end; procedure Other()",
    ) + "codeunit 50001 U { procedure Run() var D: Interface PDBoth; begin D.Opt(); end; }";
    let (_, l) = lower_files(&[("i.al", &src)], false);
    assert!(reasons(&l).is_empty(), "{:?}", reasons(&l));
}

#[test]
fn one_base_keeps_mains_answer_for_an_omitted_default_member_through_the_derived_interface() {
    let src = "interface PSA { procedure Req(): Integer; procedure Opt(): Integer begin exit(5); end; } interface PSD extends PSA { } \
        codeunit 50000 Omits implements PSD { procedure Req(): Integer begin exit(1); end; } \
        codeunit 50001 U { procedure Run() var D: Interface PSD; begin D.Opt(); end; }";
    let (_, l) = lower_files(&[("i.al", src)], false);
    assert!(reasons(&l).is_empty(), "{:?}", reasons(&l));
}
