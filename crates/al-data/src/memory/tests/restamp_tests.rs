//! `MemStore::restamp`: the column takes the value, the change counter and the write count stay, and every read that
//! keeps a result per table stamp or a cached order on the column reads the new value.

use super::*;

/// 70 rows: A the key 0..70, D = 100 + A; key (D, A).
fn store() -> (MemStore, TableDef) {
    let t = seek_table(vec![vec![0], vec![3, 0]]);
    let mut s = MemStore::default();
    for a in 0..70 {
        let row = vec![
            Value::Integer(a),
            Value::Integer(0),
            Value::Code("X".into()),
            Value::Integer(100 + a),
        ];
        s.insert(&cx(), &t, row).unwrap();
    }
    (s, t)
}

/// The D column of the row with key `a`, as text.
fn d_of(s: &MemStore, t: &TableDef, a: i32) -> String {
    format!("{:?}", s.get(&cx(), t, &[Value::Integer(a)]).unwrap().unwrap()[3])
}

#[test]
fn a_restamp_writes_the_columns_and_moves_no_change_counter() {
    let (mut s, t) = store();
    let (counter, writes, stamp) = (s.change_counter(), s.writes(), s.table_stamp(&cx(), &t));
    assert!(s.restamp(&cx(), &t, &[Value::Integer(5)], &[3], &Value::Integer(1)));
    assert_eq!(d_of(&s, &t, 5), "Integer(1)");
    assert_eq!((s.change_counter(), s.writes()), (counter, writes), "no write of code");
    assert_ne!(s.table_stamp(&cx(), &t), stamp, "a query reads again");
    assert!(s.tables_changed_since(counter).is_empty(), "no table changed by code");
    assert!(s.tables_rolled_back_since(counter).is_empty());
    s.modify(
        &cx(),
        &t,
        vec![
            Value::Integer(6),
            Value::Integer(1),
            Value::Code("X".into()),
            Value::Integer(106),
        ],
    )
    .unwrap();
    assert!(s.tables_changed_since(counter).contains(&9), "a write after it counts");
    assert!(
        !s.restamp(&cx(), &t, &[Value::Integer(500)], &[3], &Value::Integer(1)),
        "no such row"
    );
}

#[test]
fn a_scan_after_a_restamp_reads_the_new_order_and_filter() {
    let (mut s, t) = store();
    let low = [range(3, None, Some(Value::Integer(104)))];
    // Cache the order of key (D, A) and the filtered scan's rows.
    assert_eq!(format!("{:?}", scan_all(&s, &t, 1, &[], true)[0][0]), "Integer(0)");
    assert_eq!(scan_all(&s, &t, 1, &low, true).len(), 5);
    s.restamp(&cx(), &t, &[Value::Integer(60)], &[3], &Value::Integer(1));
    assert_eq!(format!("{:?}", scan_all(&s, &t, 1, &[], true)[0][0]), "Integer(60)");
    assert_eq!(scan_all(&s, &t, 1, &low, true).len(), 6);
    assert_eq!(
        format!("{:?}", scan_all(&s, &t, 1, &[], true)),
        format!("{:?}", reference(&s, &t, 1, &[], true))
    );
}

#[test]
fn a_rollback_takes_a_restamp_back() {
    let (mut s, t) = store();
    s.commit();
    s.restamp(&cx(), &t, &[Value::Integer(5)], &[3], &Value::Integer(1));
    s.rollback();
    assert_eq!(d_of(&s, &t, 5), "Integer(105)");
}
