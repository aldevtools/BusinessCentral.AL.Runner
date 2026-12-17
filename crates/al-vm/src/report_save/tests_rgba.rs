//! The rgba column of the rows of the e-mail body: which saves of a report take the rgba replace of `Email Message.Create`.

use super::Format;
use super::cell::{Answer, Cell, Renders};
use super::cells::CELLS;
use super::facts::*;
use super::lookup;

/// The facts of a Html save of a report declared with `DefaultLayout = Word` and `WordLayout` and `RDLCLayout` under a temporary
/// selection of a user-defined Word layout (corpus:report:"RXD Decl Word"), after a run that wrote two rows.
fn decl(answer: AnswerForm, call: Call) -> Facts {
    Facts {
        format: Format::Html,
        target: Target::Stream,
        call,
        answer,
        kind: Kind::Word,
        layout: Layout::NotRdlc,
        decl: Decl::Legacy,
        declares: Declares::WordAndRdlcProperties,
        file: LayoutFile::Present,
        processing_only: false,
        data_items: DataItems::One,
        extensions: Extensions::None,
        triggers: Triggers::None,
        sole_layout: false,
        own_layout: true,
        init_triggers: false,
        custom: false,
        company_build: false,
        listed: false,
        selection: Selection::TempWord,
        stored: Stored::None,
        record: if call == Call::StaticRecordRef {
            Record::ReadByItem
        } else {
            Record::NotGiven
        },
        named: Some(false),
        rows: Some(Rows::Some),
        dataset_rgba: Some(false),
    }
}

/// The facts of a Html save of a tree of the cells of corpus pull request 1952 after a run that wrote two rows, in a form.
fn tree(decl: Decl, data_items: DataItems, answer: AnswerForm, call: Call) -> Facts {
    Facts {
        decl,
        declares: Declares::Other,
        data_items,
        selection: Selection::None,
        ..self::decl(answer, call)
    }
}

fn row(f: &Facts) -> Result<&Cell, lookup::Miss> {
    lookup::after_run(&CELLS, f)
}

fn takes_rgba(f: &Facts) -> bool {
    row(f).is_ok_and(|c| c.rgba && matches!(c.answer, Answer::Placeholder(Renders::Selected | Renders::Default)))
}

/// The four forms of the cells of corpus pull request 1934 and 1959 (RxdDeclEmailBodyTests.al:110-896): the answer used and
/// the statement, with and without the RecordRef. The answer used by another call kept main's answer; the statement of it did not run.
#[test]
fn report_save_the_decl_report_takes_the_rgba_replace_in_the_four_measured_forms() {
    for (answer, call) in [
        (AnswerForm::Used, Call::StaticPlain),
        (AnswerForm::Statement, Call::StaticPlain),
        (AnswerForm::Statement, Call::StaticRecordRef),
        (AnswerForm::Used, Call::StaticRecordRef),
    ] {
        assert!(takes_rgba(&decl(answer, call)), "{answer:?} {call:?}");
    }
    assert!(takes_rgba(&decl(AnswerForm::Used, Call::Other)), "main's answer");
    assert!(
        !takes_rgba(&decl(AnswerForm::Statement, Call::Other)),
        "never measured, never served"
    );
}

#[test]
fn report_save_a_tree_takes_the_rgba_replace_in_the_two_measured_forms() {
    for data_items in [DataItems::ParentAndChild, DataItems::OneTopTree] {
        for decl in [Decl::Legacy, Decl::Rendering] {
            for (answer, call, measured) in [
                (AnswerForm::Used, Call::StaticPlain, true),
                (AnswerForm::Statement, Call::StaticRecordRef, true),
                (AnswerForm::Used, Call::StaticRecordRef, false),
                (AnswerForm::Statement, Call::StaticPlain, false),
            ] {
                let f = tree(decl, data_items, answer, call);
                // One inside one with `DefaultRenderingLayout` is a row of `cells::rgba_rows`, which reads neither form.
                let kept = (data_items, decl) == (DataItems::ParentAndChild, Decl::Rendering);
                assert_eq!(takes_rgba(&f), measured || kept, "{f:?}");
            }
        }
    }
    // Another tree is not measured.
    let other = tree(
        Decl::Legacy,
        DataItems::Other,
        AnswerForm::Statement,
        Call::StaticRecordRef,
    );
    assert!(!takes_rgba(&other));
    // A tree under a temporary selection is two measured facts together.
    let temp = Facts {
        selection: Selection::TempWord,
        ..tree(
            Decl::Legacy,
            DataItems::OneTopTree,
            AnswerForm::Statement,
            Call::StaticRecordRef,
        )
    };
    assert!(!takes_rgba(&temp));
}
