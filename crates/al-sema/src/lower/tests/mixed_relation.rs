//! The gate of `mixed_relation.rs`: each measured mix gives Validate its arms, and one changed fact takes them away.
use super::lower_src;

const COND: &str = "if (Kind = const(X)) A";

/// The number of arms of field `Ref` in `relation_mixed`; the other readers of a relation get none.
fn mixed(field: &str, extensions: &[(u32, &str)]) -> usize {
    let mut src = format!(
        "enum 50100 Kinds {{ value(0; X) {{ }} value(1; Y) {{ }} }} \
         table 50101 A {{ fields {{ field(1; K; Code[20]) {{ }} field(2; Flag; Boolean) {{ }} }} keys {{ key(PK; K) {{ }} }} }} \
         table 50102 B {{ fields {{ field(1; K; Code[20]) {{ }} field(2; Flag; Boolean) {{ }} }} keys {{ key(PK; K) {{ }} }} }} \
         table 50103 Line {{ fields {{ field(1; Id; Integer) {{ }} field(2; Kind; Option) {{ OptionMembers = X,Y,Z; }} \
         field(3; EnumKind; Enum Kinds) {{ }} field(4; Num; Integer) {{ }} \
         field(5; FilterKind; Option) {{ FieldClass = FlowFilter; OptionMembers = X,Y,Z; }} {field} }} \
         keys {{ key(PK; Id) {{ }} }} }}"
    );
    for (id, relation) in extensions {
        src.push_str(&format!(
            " tableextension {id} Ext{id} extends Line {{ fields {{ modify(Ref) {{ TableRelation = {relation}; }} }} }}"
        ));
    }
    let (_, l) = lower_src(&src);
    let line = l.program.objects.iter().find(|o| o.name == "Line").expect("compiled");
    let fields = &line.table.as_ref().expect("a table").fields;
    let f = fields.iter().find(|f| f.name == "Ref").expect("the field");
    if !f.relation_mixed.is_empty() {
        assert!(f.relation_arms.is_empty() && f.relation_runtime.is_empty());
    }
    f.relation_mixed.len()
}

fn code(relation: &str) -> String {
    format!("field(10; Ref; Code[20]) {{ TableRelation = {relation}; }}")
}

#[test]
fn the_measured_mixes_have_arms() {
    assert_eq!(mixed(&code(COND), &[(50110, "B")]), 2);
    assert_eq!(mixed(&code(COND), &[(50110, "B"), (50111, "A")]), 3);
    let with_else = "if (Kind = const(X)) A else B";
    assert_eq!(mixed(&code(with_else), &[(50110, "if (Kind = const(Z)) A")]), 3);
    assert_eq!(mixed(&code("A"), &[(50110, with_else)]), 3);
}

#[test]
fn another_mix_or_order_has_none() {
    assert_eq!(mixed(&code("A"), &[(50110, COND)]), 0);
    assert_eq!(mixed(&code(COND), &[(50110, "if (Kind = const(Y)) B else A")]), 0);
    assert_eq!(mixed(&code(COND), &[(50110, COND), (50111, "B")]), 0);
    assert_eq!(mixed(&code(COND), &[(50110, "B"), (50111, COND)]), 0);
    // The order in the file is not the order of the object ids.
    assert_eq!(mixed(&code(COND), &[(50111, "B"), (50110, "A")]), 0);
    // Not mixed: `relation_arms` has them.
    assert_eq!(mixed(&code(COND), &[(50110, "if (Kind = const(Y)) B")]), 0);
}

#[test]
fn an_arm_of_another_form_has_none() {
    for relation in ["B where(Flag = const(true))", "B.K", "Missing"] {
        assert_eq!(mixed(&code(COND), &[(50110, relation)]), 0, "{relation}");
    }
    for condition in [
        "Kind = filter(X)",
        "EnumKind = const(X)",
        "Num = const(1)",
        "FilterKind = const(X)",
        "Kind = const(X), Num = const(1)",
    ] {
        let relation = format!("if ({condition}) A");
        assert_eq!(mixed(&code(&relation), &[(50110, "B")]), 0, "{relation}");
    }
}

#[test]
fn a_field_of_another_kind_has_none() {
    let relation = format!("TableRelation = {COND};");
    for field in [
        format!("field(10; Ref; Text[20]) {{ {relation} }}"),
        format!("field(10; Ref; Code[20]) {{ FieldClass = FlowFilter; {relation} }}"),
    ] {
        assert_eq!(mixed(&field, &[(50110, "B")]), 0, "{field}");
    }
    // No relation of its own: the first extension's stands first.
    assert_eq!(mixed("field(10; Ref; Code[20]) { }", &[(50110, COND), (50111, "B")]), 0);
}
