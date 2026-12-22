use super::lower_src;

/// The arms and the `blank_not_first` flags of field `Ref`, whose relation has the one condition `Kind = const(" ")`.
fn blank_const(members: &str) -> (usize, Vec<bool>) {
    let (_, l) = lower_src(&format!(
        "table 50100 Shelf {{ fields {{ field(1; K; Code[20]) {{ }} }} keys {{ key(PK; K) {{ }} }} }} \
         table 50101 Parcel {{ fields {{ field(1; Id; Integer) {{ }} field(2; Kind; Option) {{ OptionMembers = {members}; }} \
         field(3; Ref; Code[20]) {{ TableRelation = if (Kind = const(\" \")) Shelf; }} }} keys {{ key(PK; Id) {{ }} }} }}"
    ));
    let parcel = l.program.objects.iter().find(|o| o.name == "Parcel").expect("compiled");
    let fields = &parcel.table.as_ref().expect("a table").fields;
    let f = fields.iter().find(|f| f.name == "Ref").expect("the field");
    let flags = f.relation_meta.iter().flat_map(|m| m.blank_not_first.clone()).collect();
    (f.relation_arms.len(), flags)
}

/// Review of PR 10864, round 2, HIGH 1: the flag says that the Option has a blank member and that it is not the first one. An
/// Option without a blank member has none (BC refuses that relation, AL0383), and its arm stays refused.
#[test]
fn only_a_blank_member_after_the_first_is_blank_not_first() {
    assert_eq!(blank_const("A,\" \",B"), (0, vec![true]));
    // The runtime applies this arm, so lowering keeps no other description of it.
    assert_eq!(blank_const("\" \",A,B"), (1, vec![]));
    assert_eq!(blank_const("A,B"), (0, vec![false]));
}
