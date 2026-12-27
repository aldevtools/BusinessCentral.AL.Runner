use super::*;

fn node(role: &str, scope: i32) -> Node {
    Node {
        role: role.into(),
        app: [0; 16],
        scope,
    }
}

#[test]
fn a_tenant_path_edge_is_left_out() {
    let root = node("LTPS ROOT", TENANT);
    let child = node("LTPS CHILD", TENANT);
    assert!(!path_edge(&child, std::slice::from_ref(&root)).unwrap_or(true));
    assert!(path_edge(&root, std::slice::from_ref(&root)).unwrap_or(false));
    assert!(path_edge(&child, &[root.clone(), child.clone()]).unwrap_or(false));
}

#[test]
fn a_metadata_path_edge_refuses_a_synthetic_cycle() {
    let base = node("LTPS BASE", SYSTEM);
    let added = node("LTPS ADD", SYSTEM);
    assert!(!path_edge(&added, std::slice::from_ref(&base)).unwrap_or(true));
    assert!(matches!(
        path_edge(&base, &[base.clone(), added.clone()]),
        Err(Signal::Unsupported(_))
    ));
    let tenant = node("LTPS TEN", TENANT);
    assert!(matches!(
        path_edge(&tenant, &[tenant.clone(), base.clone()]),
        Err(Signal::Unsupported(_))
    ));
}

#[test]
fn a_shared_unmeasured_character_before_a_difference_refuses() {
    // "LTPS B@" and "LTPS B@A" share '@', which has no measured rank; the shorter role's order was not measured
    // (review of PR 10443, HIGH 7).
    let short = node("LTPS B@", TENANT);
    let long = node("LTPS B@A", TENANT);
    assert!(matches!(order(&short, &long), Err(Signal::Unsupported(_))));
    // A proper prefix over measured characters orders as the probe measured (T_OrderPunctuation: "LTPS TB" first).
    let prefix = node("LTPS TB", TENANT);
    let longer = node("LTPS TB 2", TENANT);
    assert_eq!(order(&prefix, &longer).unwrap(), Ordering::Less);
    // The measured punctuation ranks at the differing position (space < underscore).
    let space = node("LTPS TB 2", TENANT);
    let underscore = node("LTPS TB_3", TENANT);
    assert_eq!(order(&space, &underscore).unwrap(), Ordering::Less);
}

#[test]
fn punctuation_rank_only_in_the_measured_tenant_position() {
    // Measured: Tenant scope, after a shared prefix, with a character after the punctuation (space < underscore).
    let space = node("LTPS TB 2", TENANT);
    let underscore = node("LTPS TB_3", TENANT);
    assert_eq!(order(&space, &underscore).unwrap(), Ordering::Less);
    // Measured proper prefix.
    let prefix = node("LTPS TB", TENANT);
    let longer = node("LTPS TB 2", TENANT);
    assert_eq!(order(&prefix, &longer).unwrap(), Ordering::Less);
    let why = |a: &Node, b: &Node| match order(a, b) {
        Err(Signal::Unsupported(w)) => w.to_string(),
        other => panic!("{other:?}"),
    };
    // Beginning: the punctuation is the first differing character.
    let message = why(&node("_FIRST", TENANT), &node("-FIRST", TENANT));
    assert!(
        message.contains("punctuation '_' and '-' at position 0 in Tenant scope"),
        "{message}"
    );
    // System scope: punctuation at a middle position is unmeasured (HIGH 2 probes only the proper-prefix arms).
    let message = why(&node("LTPS TB 2", SYSTEM), &node("LTPS TB_3", SYSTEM));
    assert!(
        message.contains("punctuation ' ' and '_' at position 7 in System scope"),
        "{message}"
    );
    // End: no character follows the differing punctuation.
    let message = why(&node("LTPS END_", TENANT), &node("LTPS END-", TENANT));
    assert!(
        message.contains("punctuation '_' and '-' at position 8 in Tenant scope"),
        "{message}"
    );
}

#[test]
fn proper_prefix_and_equal_names_serve_only_the_measured_arms() {
    let null = [0u8; 16];
    let own = [7u8; 16];
    let node = |role: &str, app: [u8; 16], scope: i32| Node {
        role: role.into(),
        app,
        scope,
    };
    // System proper prefix measured by probe-branch cell O_SYS_PFX (letters: LTPS TA, TB, TBZ, TBZQ) and O_SYS_PFX_*
    // (space, `_`, `-`, `.`, `(`, digit, and the unmeasured `+`, `!`, `@`: HIGH 2).
    let short = node("NB39 TB", null, SYSTEM);
    let long = node("NB39 TBZ", null, SYSTEM);
    assert_eq!(order(&short, &long).unwrap(), Ordering::Less);
    for (short, long) in [
        ("LTPS QA", "LTPS QA 1"),
        ("LTPS QB", "LTPS QB_1"),
        ("LTPS QC", "LTPS QC-1"),
        ("LTPS QD", "LTPS QD.1"),
        ("LTPS QE", "LTPS QE(1)"),
        ("LTPS QF", "LTPS QF1"),
        ("LTPS QG", "LTPS QG+1"),
        ("LTPS QH", "LTPS QH!1"),
        ("LTPS QJ", "LTPS QJ@1"),
    ] {
        let (a, b) = (node(short, null, SYSTEM), node(long, null, SYSTEM));
        assert_eq!(order(&a, &b).unwrap(), Ordering::Less, "{short} < {long}");
        assert_eq!(order(&b, &a).unwrap(), Ordering::Greater, "{long} > {short}");
    }
    // Tenant proper prefix measured by corpus-pr2029:"LT PS Tenant Relations"/T_OrderPunctuation ("LTPS TB" first) and
    // probe-branch cell O_TEN_PFX (letters).
    let short = node("LTPS TB", null, TENANT);
    let long = node("LTPS TB 2", null, TENANT);
    assert_eq!(order(&short, &long).unwrap(), Ordering::Less);
    // Equal names in Tenant scope: the null App ID first for both storable pairs (T_Order; probe-branch cells O_TEN_EQ1
    // null Tenant beside own System, and O_TEN_EQ_TEN_TEN both Tenant). A null App ID row with Related Scope System is
    // refused by the Tenant relation table (O_TEN_EQ_SYS_TEN), and the order refuses that pair.
    let null_side = node("LTPS T4B", null, TENANT);
    let own_side = node("LTPS T4B", own, SYSTEM);
    assert_eq!(order(&null_side, &own_side).unwrap(), Ordering::Less);
    assert_eq!(order(&own_side, &null_side).unwrap(), Ordering::Greater);
    let null_tenant = node("LTPS EQ", null, TENANT);
    let own_tenant = node("LTPS EQ", own, TENANT);
    assert_eq!(order(&null_tenant, &own_tenant).unwrap(), Ordering::Less);
    assert_eq!(order(&own_tenant, &null_tenant).unwrap(), Ordering::Greater);
    let null_system = node("LTPS EQ", null, SYSTEM);
    assert!(matches!(order(&null_system, &own_tenant), Err(Signal::Unsupported(_))));
    // Equal names in System scope, two non-null App IDs, and one App ID in two scopes refuse.
    let sys_a = node("NB39 EQ", null, SYSTEM);
    let sys_b = node("NB39 EQ", own, SYSTEM);
    assert!(matches!(order(&sys_a, &sys_b), Err(Signal::Unsupported(_))));
    let other = node("LTPS T4B", [9u8; 16], SYSTEM);
    assert!(matches!(order(&own_side, &other), Err(Signal::Unsupported(_))));
    let scoped = node("LTPS T4B", own, TENANT);
    assert!(matches!(order(&own_side, &scoped), Err(Signal::Unsupported(_))));
    assert_eq!(order(&sys_a, &sys_a).unwrap(), Ordering::Equal);
}

#[test]
fn only_an_unrestricted_session_is_served() {
    use crate::permissions::{Content, EffectivePermissions};
    use std::sync::Arc;
    let args = [
        Value::Text("X".into()),
        Value::Guid([0; 16]),
        Value::Integer(SYSTEM),
        Value::Integer(0),
    ];
    let mut s = Session::new(crate::Engine::new(al_ir::Program::default(), vec![]));
    assert!(get_permission_set_relations(&mut s, None, &args).is_ok());
    let refusal = |s: &mut Session| match get_permission_set_relations(s, None, &args) {
        Err(Signal::Unsupported(w)) => w.to_string(),
        other => panic!("{other:?}"),
    };
    s.permission_roles = vec!["ALL OBJECTS".into(), "SUPER".into()];
    let message = refusal(&mut s);
    assert!(message.contains("active mock assigned ALL OBJECTS, SUPER"), "{message}");
    s.permission_roles.clear();
    s.runner_permission_sets = true;
    let message = refusal(&mut s);
    assert!(message.contains("test runner's permission sets"), "{message}");
    s.runner_permission_sets = false;
    let levels = |m: u8, t: u8| {
        Arc::new(EffectivePermissions {
            content: Content {
                explicit: vec![(0, METADATA_REL, [m, 0, 0, 0, 0]), (0, TENANT_REL, [t, 0, 0, 0, 0])],
                ..Default::default()
            },
            complete: true,
            why_incomplete: vec![],
        })
    };
    for (m, t, want) in [
        (
            1,
            1,
            "the assigned sets give direct Read on Metadata Permission Set Rel. and direct Read on Tenant",
        ),
        (
            2,
            2,
            "the assigned sets give indirect Read on Metadata Permission Set Rel. and indirect Read on Tenant",
        ),
        (
            1,
            0,
            "the assigned sets give direct Read on Metadata Permission Set Rel. and missing Read on Tenant",
        ),
        (
            0,
            0,
            "the assigned sets give missing Read on Metadata Permission Set Rel. and missing Read on Tenant",
        ),
    ] {
        s.permissions = Some(levels(m, t));
        let message = refusal(&mut s);
        assert!(message.contains("restricted permission session"), "{message}");
        assert!(message.contains(want), "{message}");
    }
}

#[test]
fn each_read_of_the_array_or_an_item_is_an_assumed_pass() {
    // The array can outlive the test that asked for it, so the read marks the test that reads.
    use al_builtins::assumptions::take_hits;
    let mut s = Session::new(crate::Engine::new(al_ir::Program::default(), vec![]));
    let rel = Rel {
        role: "LTPS A".into(),
        app: [0; 16],
        related_app: [0; 16],
        related_role: "LTPS B".into(),
        related_scope: TENANT,
        kind: 0,
        unserved: None,
    };
    let entry = item(&rel, TENANT, 0, [0; 16]);
    let (Value::DotNet(array), Value::DotNet(entry)) =
        (object(PERMISSION_SET_RELATION_ARRAY, vec![entry.clone()]), entry)
    else {
        panic!("not DotNet objects");
    };
    let mut marked = |f: super::super::registry::MemberFn, this: &Rc<DotNetObject>, args: &[Value]| {
        take_hits();
        assert!(f(&mut s, Some(this), args).is_ok());
        take_hits().contains(&Assumption::PermissionSetRelations)
    };
    assert!(marked(length, &array, &[]), "Length");
    assert!(marked(get_value, &array, &[Value::Integer(0)]), "GetValue");
    for f in [
        role_id,
        app_id,
        scope,
        related_role_id,
        related_app_id,
        related_scope,
        relation_type,
        indent,
    ] {
        assert!(marked(f, &entry, &[]), "item property");
    }
}

#[test]
fn the_role_argument_refuses_the_unmeasured_shapes() {
    assert!(role_argument("ltps root").is_ok());
    assert!(role_argument("").is_ok());
    let upper = "ltps ärger".to_uppercase();
    let long = "X".repeat(31);
    let longer = "X".repeat(40);
    for role in [
        "ltps ärger",
        upper.as_str(),
        " LTPS ROOT",
        "LTPS ROOT ",
        long.as_str(),
        longer.as_str(),
    ] {
        assert!(
            matches!(role_argument(role), Err(Signal::Unsupported(_))),
            "{role:?} was served"
        );
    }
}
