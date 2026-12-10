//! Which multiline text literals `@'...'` mark a whole program (assumption `verbatim-literal-positions`).

use super::*;

fn marks(src: &str) -> bool {
    load(vec![app("a", &[], &[("v.al", src)])]).has_verbatim_literal_in_metadata()
}

/// A property value or an attribute argument marks the program.
#[test]
fn a_property_value_or_attribute_argument_marks() {
    assert!(marks(
        "table 50100 T { Caption = @'Tab'; fields { field(1; F; Integer) { } } }"
    ));
    assert!(marks(
        "codeunit 50100 C { [EventSubscriber(ObjectType::Codeunit, 50100, @'OnX', '', false, false)] local procedure S() begin end; }"
    ));
}

/// A Label or TextConst declaration's literal and its own properties (Comment) do not: the lowering marks their reads.
#[test]
fn a_label_declaration_does_not_mark() {
    assert!(!marks(
        "codeunit 50100 C { var L: Label @'abc', Comment = @'c', Locked = true; }"
    ));
    assert!(!marks(
        "codeunit 50100 C { var L: Label 'x', Comment = @'c'; T: TextConst ENU = @'y'; }"
    ));
    assert!(!marks("codeunit 50100 C { procedure P() begin Message(@'abc'); end; }"));
}
