//! Which builtin sites run on the in-place path (`in_place_local`); every other site keeps `run_builtin`.

use super::in_place_local;
use al_builtins::builtin_id::ids;
use al_builtins::library_kind::LibraryKind;
use al_builtins::value::RtType;
use al_ir as ir;

const IN: RtType = RtType::Library(LibraryKind::InStream);
const OUT: RtType = RtType::Library(LibraryKind::OutStream);

fn local(i: usize) -> ir::Arg {
    ir::Arg::Ref(ir::Place::Local(i))
}

fn site(
    id: al_builtins::builtin_id::BuiltinId,
    reg: Option<u16>,
    recv: Option<&ir::Arg>,
    n: usize,
    ty: &RtType,
) -> Option<u16> {
    in_place_local(id, reg, recv, n, |_| Some(ty))
}

/// The operands that skip the record and TextConstant steps of `builtin_prologue` are none those steps look for.
#[test]
fn an_operand_the_prologue_looks_at_is_no_scalar() {
    use super::super::run::is_scalar;
    use al_builtins::value::{TextConstFrom, Value};
    for t in [RtType::Integer, RtType::Boolean, RtType::Decimal, RtType::Char] {
        assert!(is_scalar(&Value::default_for(&t)));
    }
    assert!(is_scalar(&Value::Text("a".into())));
    assert!(!is_scalar(&Value::TextConst("a".into(), TextConstFrom::Label)));
    for kind in [LibraryKind::RecordRef, LibraryKind::FieldRef, LibraryKind::KeyRef] {
        assert!(!is_scalar(&Value::default_for(&RtType::Library(kind))));
    }
}

#[test]
fn an_append_on_a_text_builder_local_takes_the_in_place_path() {
    const TB: RtType = RtType::Library(LibraryKind::TextBuilder);
    let at = |id, n| site(id, Some(4), Some(&local(4)), n, &TB);
    assert_eq!(at(ids::TEXTBUILDER_APPEND_1, 1), Some(4));
    assert_eq!(at(ids::TEXTBUILDER_APPENDLINE_1, 0), Some(4));
    assert_eq!(at(ids::TEXTBUILDER_APPENDLINE_1, 1), Some(4));
    // The FieldRef form has steps of its own.
    assert_eq!(at(ids::TEXTBUILDER_APPENDFIELDVALUE_1, 1), None);
}

#[test]
fn a_read_or_write_on_a_stream_local_takes_the_in_place_path() {
    assert_eq!(site(ids::INSTREAM_READ_1, Some(3), Some(&local(3)), 1, &IN), Some(3));
    assert_eq!(site(ids::INSTREAM_READ_9, Some(3), Some(&local(3)), 2, &IN), Some(3));
    assert_eq!(site(ids::OUTSTREAM_WRITE_1, Some(2), Some(&local(2)), 1, &OUT), Some(2));
}

#[test]
fn every_other_site_keeps_run_builtin() {
    // Another stream method.
    assert_eq!(site(ids::INSTREAM_READTEXT_1, Some(3), Some(&local(3)), 1, &IN), None);
    assert_eq!(site(ids::INSTREAM_EOS_1, Some(3), Some(&local(3)), 0, &IN), None);
    // A global, a field or no receiver.
    assert_eq!(
        site(
            ids::INSTREAM_READ_1,
            Some(9),
            Some(&ir::Arg::Ref(ir::Place::Global(0))),
            1,
            &IN
        ),
        None
    );
    assert_eq!(site(ids::INSTREAM_READ_1, None, None, 1, &IN), None);
    // The receiver read into a temporary first (`arg_reg`).
    assert_eq!(site(ids::INSTREAM_READ_1, Some(7), Some(&local(3)), 1, &IN), None);
    // A local of another declared type (a Variant that holds a stream).
    assert_eq!(
        site(ids::INSTREAM_READ_1, Some(3), Some(&local(3)), 1, &RtType::Variant),
        None
    );
    // More than two arguments.
    assert_eq!(site(ids::OUTSTREAM_WRITE_1, Some(2), Some(&local(2)), 3, &OUT), None);
}
