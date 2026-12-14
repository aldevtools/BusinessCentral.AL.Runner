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
