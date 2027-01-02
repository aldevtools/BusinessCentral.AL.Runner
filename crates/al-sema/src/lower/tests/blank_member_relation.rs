use super::lower_src;

/// The arms and the `blank_member` positions of field `Ref`, whose relation has the one condition `Kind = const(" ")`.
fn blank_const(members: &str) -> (usize, Vec<Option<usize>>) {
    let (_, l) = lower_src(&format!(
        "table 50100 Shelf {{ fields {{ field(1; K; Code[20]) {{ }} }} keys {{ key(PK; K) {{ }} }} }} \
         table 50101 Parcel {{ fields {{ field(1; Id; Integer) {{ }} field(2; Kind; Option) {{ OptionMembers = {members}; }} \
         field(3; Ref; Code[20]) {{ TableRelation = if (Kind = const(\" \")) Shelf; }} }} keys {{ key(PK; Id) {{ }} }} }}"
    ));
    let parcel = l.program.objects.iter().find(|o| o.name == "Parcel").expect("compiled");
    let fields = &parcel.table.as_ref().expect("a table").fields;
    let f = fields.iter().find(|f| f.name == "Ref").expect("the field");
    let positions = f.relation_meta.iter().flat_map(|m| m.blank_member.clone()).collect();
    (f.relation_arms.len(), positions)
}

/// Review of PR 10864, round 2, HIGH 1: the position of the blank member is given where the Option has one. An
/// Option without a blank member has none (BC refuses that relation, AL0383), and its arm stays refused.
#[test]
fn a_blank_const_carries_the_position_of_the_blank_member() {
    assert_eq!(blank_const("A,\" \",B"), (0, vec![Some(1)]));
    // The runtime applies this arm, so lowering keeps no other description of it.
    assert_eq!(blank_const("\" \",A,B"), (1, vec![]));
    assert_eq!(blank_const("A,B"), (0, vec![None]));
}
