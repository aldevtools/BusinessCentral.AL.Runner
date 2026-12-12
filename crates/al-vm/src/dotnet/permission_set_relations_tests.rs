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
    assert!(!path_edge(&child, &[root.clone()]).unwrap_or(true));
    assert!(path_edge(&root, &[root.clone()]).unwrap_or(false));
    assert!(path_edge(&child, &[root.clone(), child.clone()]).unwrap_or(false));
}

#[test]
fn a_metadata_path_edge_refuses_a_synthetic_cycle() {
    let base = node("LTPS BASE", SYSTEM);
    let added = node("LTPS ADD", SYSTEM);
    assert!(!path_edge(&added, &[base.clone()]).unwrap_or(true));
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
