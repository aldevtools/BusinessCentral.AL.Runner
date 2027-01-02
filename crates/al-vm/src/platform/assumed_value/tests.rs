//! The carriers of the mark that no AL case reaches on its own: a Rename's buffer, and the marks of a temporary Field
//! table's rows when the table is copied, moved to the next session or freed.

use super::*;

const WITHOUT_FIELD: Assumption = Assumption::RelationFieldNoWithoutField;

fn row(no: i32) -> Vec<Value> {
    vec![Value::Integer(50130), Value::Integer(no), Value::Integer(0)]
}

fn key(no: i32) -> Vec<Value> {
    vec![Value::Integer(50130), Value::Integer(no)]
}

#[test]
fn a_renamed_buffer_keeps_its_mark_with_the_new_values() {
    let mut fields = Fields::from(row(11));
    fields.set_value_mark(ValueMark::on([2], WITHOUT_FIELD));
    renamed(&mut fields, row(9999));
    assert!(matches!(fields[1], Value::Integer(9999)));
    assert_eq!(fields.value_mark(), ValueMark::on([2], WITHOUT_FIELD));
}

#[test]
fn an_al_write_drops_the_mark_only_at_its_position() {
    let mut fields = Fields::from(row(11));
    fields.set_value_mark(ValueMark::on([2], WITHOUT_FIELD));
    al_write(&mut fields, 1, Value::Integer(12));
    assert_eq!(fields.value_mark(), ValueMark::on([2], WITHOUT_FIELD));
    al_write(&mut fields, 2, Value::Integer(0));
    assert_eq!(fields.value_mark(), None);
}

#[test]
fn a_copied_table_keeps_the_marks_of_its_rows() {
    let mut marks = StoredMarks::default();
    marks.put(1, key(11), ValueMark::on([2], WITHOUT_FIELD));
    marks.copy_table(1, 2);
    assert_eq!(marks.get(2, &key(11)), ValueMark::on([2], WITHOUT_FIELD));
    assert_eq!(marks.get(1, &key(11)), ValueMark::on([2], WITHOUT_FIELD));
    // A table without marked rows gives none.
    marks.copy_table(3, 4);
    assert!(marks.rows(4).is_empty());
}

#[test]
fn the_next_session_takes_the_marks_of_the_tables_it_takes_over() {
    let mut before = StoredMarks::default();
    before.put(7, key(11), ValueMark::on([2], WITHOUT_FIELD));
    let mut next = StoredMarks::default();
    next.adopt(std::mem::take(&mut before));
    assert!(before.is_empty());
    assert_eq!(next.get(7, &key(11)), ValueMark::on([2], WITHOUT_FIELD));
}

#[test]
fn a_freed_table_takes_its_marks_along() {
    let mut marks = StoredMarks::default();
    let mut temps: HashMap<u64, al_data::memory::MemStore> = HashMap::new();
    temps.insert(1, Default::default());
    temps.insert(2, Default::default());
    marks.put(1, key(11), ValueMark::on([2], WITHOUT_FIELD));
    marks.put(2, key(11), ValueMark::on([2], WITHOUT_FIELD));
    marks.free(&mut temps, 1);
    assert!(!temps.contains_key(&1));
    assert!(marks.rows(1).is_empty());
    assert_eq!(marks.get(2, &key(11)), ValueMark::on([2], WITHOUT_FIELD));
}

/// The platform table is known by its object id: an app's own table of the same name has no assumed column, with or without
/// a field of the platform table's Object Subtype number.
#[test]
fn an_apps_own_table_named_like_a_platform_table_has_no_assumed_column() {
    let l = al_testkit::compile(
        r#"
table 50100 AllObjWithCaption
{
    fields { field(1; "Object Type"; Integer) { } field(30; "Object Subtype"; Text[30]) { } }
}
table 50101 Field { fields { field(1; TableNo; Integer) { } field(22; RelationFieldNo; Integer) { } } }
"#,
    );
    let own: Vec<_> = l
        .program
        .objects
        .heads()
        .iter()
        .filter(|o| matches!(o.id, Some(50100 | 50101)))
        .collect();
    assert_eq!(own.len(), 2);
    for o in own {
        assert!(o.table.is_some(), "{}", o.name);
        assert_eq!(assumed_column_of(o), None, "{}", o.name);
    }
}
