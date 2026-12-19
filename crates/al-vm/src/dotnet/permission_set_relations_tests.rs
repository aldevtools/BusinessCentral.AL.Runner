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
    // System scope: punctuation at a middle position is unmeasured.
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
