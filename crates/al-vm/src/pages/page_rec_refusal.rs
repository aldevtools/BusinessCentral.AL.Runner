//! The `Rec` of a page without a source table: `Session::rec_of` answers `None` and `Session::page_rec` refuses, naming the page, where it used to panic and end the
//! rest of the test codeunit (hard rule 4, al-runner issue 6924). A panic is not reachable from the corpus, so this is a Rust
//! test of the refusal plumbing.

use super::*;

const SRC: &str = r#"
page 50100 "No Source" { PageType = Card; layout { area(Content) { field(F; Tx) { } } } var Tx: Text; }
"#;

#[test]
fn a_page_without_a_source_table_has_no_rec_and_is_refused_naming_the_page() {
    let l = al_testkit::compile(SRC);
    let s = crate::Session::new(Engine::new(l.program.clone(), al_testkit::blocked(&l)));
    let object = (s.engine.program.objects.iter())
        .position(|o| o.id == Some(50100))
        .expect("the page");
    let st: St = Rc::new(RefCell::new(PageState::closed(object as u32)));
    assert!(s.rec_of(&st).is_none() && s.source_table(&st).is_none());
    let Err(Signal::Unsupported(why)) = s.page_rec(&st) else {
        panic!("a page without a source table has no Rec");
    };
    // No Rust file or line in the text: it is the same on every build.
    assert_eq!(why, "the Rec of page 50100 \"No Source\", which has no source table");
}
