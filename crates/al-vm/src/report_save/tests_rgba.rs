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
        stated_tree: false,
        custom: false,
        company_build: false,
        listed: false,
        selection: Selection::TempWord,
        stored: Stored::None,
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

/// The trees that state measured properties only (`fact_report::stated_tree`, corpus pull request 2653) take the replace in the two
/// measured forms, and the replace marks their assumption. A tree main already served keeps its row, without the assumption.
#[test]
fn report_save_a_stated_tree_takes_the_rgba_replace_and_awaits_its_probe() {
    use al_builtins::assumptions::Assumption;
    let stated = |data_items, triggers, on_init: bool, answer, call| Facts {
        triggers,
        init_triggers: on_init,
        stated_tree: true,
        ..tree(Decl::Legacy, data_items, answer, call)
    };
    let awaits = |f: &Facts| {
        assert!(takes_rgba(f), "{f:?}");
        row(f).ok().and_then(|c| c.rgba_awaits)
    };
    let forms = [
        (AnswerForm::Used, Call::StaticPlain),
        (AnswerForm::Statement, Call::StaticRecordRef),
    ];
    // No trigger, a request page's OnOpenPage, OnPreReport, OnInitReport.
    let triggers = [
        (Triggers::None, false),
        (Triggers::None, true),
        (Triggers::WithoutOnPost, false),
        (Triggers::WithoutOnPost, true),
    ];
    for (answer, call) in forms {
        for data_items in [DataItems::Other, DataItems::OneTopTree, DataItems::ParentAndChild] {
            for (t, on_init) in triggers {
                let f = stated(data_items, t, on_init, answer, call);
                // main's own row of the two trees
                if data_items != DataItems::Other && (t, on_init) == (Triggers::None, false) {
                    assert_eq!(awaits(&f), None, "{f:?}");
                    continue;
                }
                assert_eq!(awaits(&f), Some(Assumption::EmailBodyRgbaStatedProperties), "{f:?}");
                let unstated = Facts {
                    stated_tree: false,
                    ..f
                };
                assert!(!takes_rgba(&unstated), "{unstated:?}");
                let rendering = Facts {
                    decl: Decl::Rendering,
                    ..f
                };
                // One inside one with `DefaultRenderingLayout` is a row of `cells::rgba_rows`, which reads neither of these.
                assert!(
                    !takes_rgba(&rendering) || data_items == DataItems::ParentAndChild,
                    "{rendering:?}"
                );
            }
        }
    }
    for (answer, call) in [
        (AnswerForm::Used, Call::StaticRecordRef),
        (AnswerForm::Statement, Call::StaticPlain),
    ] {
        let f = stated(DataItems::Other, Triggers::None, false, answer, call);
        assert!(!takes_rgba(&f), "{f:?}");
    }
}
