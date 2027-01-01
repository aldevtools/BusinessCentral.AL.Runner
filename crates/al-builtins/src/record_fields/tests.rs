//! Tests of `Fields` (issue 8570, "Design and seam"): copy on first write, clones, the fixed length and the iterators.
//! Memory sharing is invisible to AL, so the corpus cannot pin it (CLAUDE.md rule 1).

use super::{Fields, ValueMark};
use crate::value::Value;
use std::rc::Rc;

fn ints(v: &[i32]) -> Vec<Value> {
    v.iter().map(|i| Value::Integer(*i)).collect()
}

fn shared(v: &[i32]) -> (Rc<Vec<Value>>, Fields) {
    let rc = Rc::new(ints(v));
    (Rc::clone(&rc), Fields::shared(rc))
}

fn read(f: &Fields) -> Vec<i32> {
    f.iter()
        .map(|v| match v {
            Value::Integer(i) => *i,
            other => panic!("{other:?}"),
        })
        .collect()
}

fn int_of(rc: &[Value]) -> Vec<i32> {
    rc.iter()
        .map(|v| match v {
            Value::Integer(i) => *i,
            other => panic!("{other:?}"),
        })
        .collect()
}

#[test]
fn a_shared_buffer_reads_as_its_values_and_is_shared() {
    let (_rc, f) = shared(&[1, 2, 3]);
    assert!(f.is_shared());
    assert_eq!(read(&f), [1, 2, 3]);
    assert_eq!(f.len(), 3);
}

#[test]
fn a_clone_of_a_shared_buffer_stays_shared() {
    let (_rc, f) = shared(&[1, 2]);
    let c = f.clone();
    assert!(c.is_shared());
    assert!(f.is_shared());
}

#[test]
fn a_write_through_deref_mut_copies_and_leaves_other_holders_alone() {
    let (rc, mut f) = shared(&[1, 2, 3]);
    let other = f.clone();
    f[1] = Value::Integer(20);
    assert_eq!(read(&f), [1, 20, 3]);
    assert!(!f.is_shared());
    assert_eq!(read(&other), [1, 2, 3]);
    assert!(other.is_shared());
    assert_eq!(int_of(&rc), [1, 2, 3]);
}

#[test]
fn writing_a_clone_makes_only_the_clone_owned() {
    let (_rc, f) = shared(&[1, 2]);
    let mut c = f.clone();
    c[0] = Value::Integer(9);
    assert!(!c.is_shared());
    assert!(f.is_shared());
    assert_eq!(read(&f), [1, 2]);
    assert_eq!(read(&c), [9, 2]);
}

#[test]
fn iter_mut_copies_first() {
    let (rc, mut f) = shared(&[1, 2]);
    for v in f.iter_mut() {
        *v = Value::Integer(0);
    }
    assert!(!f.is_shared());
    assert_eq!(read(&f), [0, 0]);
    assert_eq!(int_of(&rc), [1, 2]);
}

#[test]
fn iterating_a_mutable_reference_copies_first() {
    let (rc, mut f) = shared(&[1, 2]);
    for v in &mut f {
        *v = Value::Integer(5);
    }
    assert!(!f.is_shared());
    assert_eq!(read(&f), [5, 5]);
    assert_eq!(int_of(&rc), [1, 2]);
}

#[test]
fn get_mut_copies_first() {
    let (rc, mut f) = shared(&[1, 2]);
    *f.get_mut(1).unwrap() = Value::Integer(7);
    assert!(!f.is_shared());
    assert_eq!(read(&f), [1, 7]);
    assert_eq!(int_of(&rc), [1, 2]);
}

#[test]
fn mem_replace_of_an_element_copies_first() {
    let (rc, mut f) = shared(&[1, 2]);
    let old = std::mem::replace(&mut f[0], Value::Integer(4));
    assert!(matches!(old, Value::Integer(1)));
    assert!(!f.is_shared());
    assert_eq!(read(&f), [4, 2]);
    assert_eq!(int_of(&rc), [1, 2]);
}

#[test]
fn swapping_elements_copies_first() {
    let (rc, mut f) = shared(&[1, 2]);
    f.swap(0, 1);
    assert!(!f.is_shared());
    assert_eq!(read(&f), [2, 1]);
    assert_eq!(int_of(&rc), [1, 2]);
}

#[test]
fn a_read_never_copies() {
    let (_rc, f) = shared(&[1, 2, 3]);
    let _ = f.iter().count();
    let _ = &f[0];
    let _ = f.get(2);
    assert!(f.is_shared());
}

#[test]
fn the_length_is_fixed_by_a_write() {
    let (_rc, mut f) = shared(&[1, 2, 3]);
    f[2] = Value::Null;
    assert_eq!(f.len(), 3);
    let mut o: Fields = ints(&[1, 2]).into();
    o[0] = Value::Null;
    assert_eq!(o.len(), 2);
}

#[test]
fn into_vec_of_a_shared_buffer_equals_its_elements() {
    let (rc, f) = shared(&[1, 2, 3]);
    assert_eq!(int_of(&f.into_vec()), [1, 2, 3]);
    assert_eq!(int_of(&rc), [1, 2, 3]);
}

#[test]
fn into_iter_of_a_shared_buffer_yields_its_elements() {
    let (_rc, f) = shared(&[4, 5]);
    let got: Vec<Value> = f.into_iter().collect();
    assert_eq!(int_of(&got), [4, 5]);
}

#[test]
fn default_is_empty_and_owned() {
    let f = Fields::default();
    assert!(f.is_empty());
    assert!(!f.is_shared());
}

#[test]
fn from_vec_is_owned() {
    let f: Fields = ints(&[1]).into();
    assert!(!f.is_shared());
    assert_eq!(read(&f), [1]);
}

#[test]
fn a_clone_of_plain_values_shares_them_until_either_side_writes() {
    for write_the_clone in [false, true] {
        let mut a: Fields = ints(&[1, 2]).into();
        let mut b = a.clone();
        assert!(a.is_shared() && b.is_shared());
        let (written, other) = if write_the_clone { (&mut b, &a) } else { (&mut a, &b) };
        written[0] = Value::Integer(10);
        assert_eq!((read(written), read(other)), (vec![10, 2], vec![1, 2]));
        assert!(!written.is_shared() && !other.is_shared());
    }
}

/// A value with state of its own keeps its holders: the clone holds the same object as a copy of the vector would.
#[test]
fn a_clone_of_a_buffer_with_a_shared_object_is_a_deep_copy() {
    let object = Rc::new(std::cell::RefCell::new(Vec::new()));
    let a: Fields = vec![Value::Integer(1), Value::Array(Rc::clone(&object))].into();
    let b = a.clone();
    assert!(!a.is_shared() && !b.is_shared());
    assert_eq!(Rc::strong_count(&object), 3);
}

#[test]
fn debug_prints_the_values_alone() {
    let f: Fields = ints(&[1, 2]).into();
    let v = ints(&[1, 2]);
    assert_eq!(format!("{f:?}"), format!("{v:?}"));
    let (_rc, s) = shared(&[1, 2]);
    assert_eq!(format!("{s:?}"), format!("{v:?}"));
}

/// The mark of a value (issue 10396): a clone copies it, a write through `&mut` leaves it, a buffer made from values has
/// none, and `Debug`, `into_vec` and the iterators give the values alone.
#[test]
fn the_value_mark_goes_with_the_buffer_and_never_with_the_values() {
    use crate::assumptions::Assumption;
    let mark = ValueMark::on([1], Assumption::RelationFieldNoWithoutField);
    let mut f: Fields = ints(&[1, 0]).into();
    assert_eq!(f.value_mark(), None);
    f.set_value_mark(mark);
    let c = f.clone();
    assert_eq!(c.value_mark(), mark);
    f[0] = Value::Integer(5);
    assert_eq!(f.value_mark(), mark);
    assert_eq!(format!("{f:?}"), format!("{:?}", ints(&[5, 0])));
    assert_eq!(read(&Fields::from(c.clone().into_vec())), [1, 0]);
    assert_eq!(Fields::from(c.into_vec()).value_mark(), None);
    assert_eq!(Fields::default().value_mark(), None);
    let (_rc, mut s) = shared(&[1, 0]);
    assert_eq!(s.value_mark(), None);
    s.set_value_mark(mark);
    s[1] = Value::Integer(2);
    assert_eq!(s.value_mark(), mark);
    assert!(!s.is_shared());
}
