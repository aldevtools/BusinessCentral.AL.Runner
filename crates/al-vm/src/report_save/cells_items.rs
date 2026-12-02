//! The rows of the save table for a report whose run wrote no dataset row because of its data items: two or three top-level
//! data items (corpus pull request 1508, merged, not yet pinned, the answer used; corpus pull request 1513, open, the statement;
//! assumption `report-save-top-level-items-no-row`), and nested items whose top-level item yields no row (corpus pull request
//! 1717, open; assumption `report-save-nested-items-top-empty`). The probes' reports (reports/saveas-empty-items/SaeFixtures.al,
//! reports/layouts-word-render/WrSaveAsNestedNoRows.al) declare their default layout with `DefaultRenderingLayout`, no report
//! trigger and no report extension, and are saved by `Report.SaveAs(Id, '', Format, OutStream)` with no layout selection row.
//! Both measured the same on BC majors 27, 28 and 29 (the nested one in corpus pull request 1717's CI).
//! The top-level probes' labels and request-page reports (SaeStatementTests.al:185-244, Pdf, two items) are not told apart.

use super::Format;
use super::cell::K::Is;
use super::cell::*;
use super::cells::{cell, pin};
use super::facts::*;
use al_builtins::assumptions::Assumption;

const TWO: &str = "reports/saveas-empty-items/SaeTwoItemsTests.al";
const THREE: &str = "reports/saveas-empty-items/SaeThreeItemsTests.al";
const BREAK: &str = "reports/saveas-empty-items/SaeBreakTests.al";
const STMT: &str = "reports/saveas-empty-items/SaeStatementTests.al";
const RDLC: &str = "reports/saveas-empty-items/SaeRdlcTwoTests.al";

/// A Word layout, two items with no row: `Word_EE` (both tables empty), `Word_BreakBoth` (both items stop in OnPreDataItem).
const WORD_TWO: &[Pin] = &[pin(TWO, 18), pin(BREAK, 18)];
/// A Word layout, three items with no row: `Word_EEE`.
const WORD_THREE: &[Pin] = &[pin(THREE, 18)];
/// The statement form, a Word layout, two items with no row: `Word_EE_Statement`, `Word_BreakBoth_Statement`.
const WORD_TWO_STMT: &[Pin] = &[pin(STMT, 19), pin(STMT, 109)];
/// The statement form, a Word layout, three items with no row: `Word_EEE_Statement`.
const WORD_THREE_STMT: &[Pin] = &[pin(STMT, 49)];
/// An RDLC layout, two items with no row: `Rdlc_EE`.
const RDLC_TWO: &[Pin] = &[pin(RDLC, 18)];

/// Corpus pull request 1717 (open): the nested reports as Pdf, two levels (91741 the parent breaks, 91821 its view matches no
/// row, 91822 its table is empty) and three levels (91743 the parent breaks, 91823 its view matches no row).
const NEST: &str = "reports/layouts-word-render/WrSaveAsNestedNoRows.al";
/// The parent breaks, as Pdf: `SaveAsPdf_NestedNoRows`, `SaveAsPdf_ThreeLevelsNoRows`, and their `_Statement` forms.
const BREAK_TWO: [&[Pin]; 2] = [&[pin(NEST, 209)], &[pin(NEST, 227)]];
const BREAK_THREE: [&[Pin]; 2] = [&[pin(NEST, 296)], &[pin(NEST, 314)]];
/// The parent breaks, as Word and as Html: `SaveAsWord_NestedNoRows`, `SaveAsHtml_NestedNoRows`, and the three levels.
const BREAK_TWO_WORD: [&[Pin]; 2] = [&[pin(NEST, 698)], &[pin(NEST, 715)]];
const BREAK_TWO_HTML: [&[Pin]; 2] = [&[pin(NEST, 729)], &[pin(NEST, 746)]];
const BREAK_THREE_WORD: [&[Pin]; 2] = [&[pin(NEST, 822)], &[pin(NEST, 839)]];
const BREAK_THREE_HTML: [&[Pin]; 2] = [&[pin(NEST, 853)], &[pin(NEST, 870)]];
/// The parent's view matches no row, or its table is empty, as Pdf: `SaveAsPdf_NestedViewEmpty`, `SaveAsPdf_NestedTableEmpty`,
/// `SaveAsPdf_ThreeLevelsViewEmpty`, and their `_Statement` forms.
const EMPTY_TWO: [&[Pin]; 2] = [&[pin(NEST, 465), pin(NEST, 573)], &[pin(NEST, 487), pin(NEST, 593)]];
const EMPTY_THREE: [&[Pin]; 2] = [&[pin(NEST, 519)], &[pin(NEST, 541)]];
/// An RDLC copy of 91741 (report 91748, :623-655), the parent breaks, as Pdf and as Word: `SaveAsPdf_NestedNoRowsRdlc`,
/// `SaveAsWord_NestedNoRowsRdlc`, and their `_Statement` forms (al-runner issue 9798).
const BREAK_TWO_RDLC_PDF: [&[Pin]; 2] = [&[pin(NEST, 946)], &[pin(NEST, 963)]];
const BREAK_TWO_RDLC_WORD: [&[Pin]; 2] = [&[pin(NEST, 977)], &[pin(NEST, 994)]];

/// The facts every row here requires, each as the probe measured it.
fn base(answer: AnswerForm, format: Format, kind: Kind, data_items: DataItems) -> Key {
    Key {
        format: Is(format),
        target: Is(Target::Stream),
        call: Is(Call::StaticPlain),
        answer: Is(answer),
        kind: Is(kind),
        layout: Is(if kind == Kind::Rdlc {
            Layout::Rdlc
        } else {
            Layout::NotRdlc
        }),
        decl: Is(Decl::Rendering),
        declares: Is(Declares::Other),
        file: Is(LayoutFile::Present),
        processing_only: Is(false),
        data_items: Is(data_items),
        extensions: Is(Extensions::None),
        triggers: Is(Triggers::None),
        sole_layout: K::Unread,
        own_layout: K::Unread,
        init_triggers: K::Unread,
        custom: Is(false),
        company_build: Is(false),
        listed: Is(false),
        selection: Is(Selection::None),
        stored: Is(Stored::None),
        named: Is(false),
        rows: Is(Rows::Zero),
        dataset_rgba: Is(false),
    }
}

/// A Word layout as Pdf, Word or Html, the answer used: false with `ReportResultEmpty`, nothing written (SaeTwoItemsTests.al:18,
/// SaeBreakTests.al:18, SaeThreeItemsTests.al:18). As a statement the same three formats of two and of three items: the
/// error is raised at the statement (SaeStatementTests.al:19, :49, :109), the shape of al-runner issue 8668's repro. An RDLC layout as Pdf or Word, the answer used: true, nothing written
/// (SaeRdlcTwoTests.al:18); its Html answers false before the run (`cells::unsupported_rows`).
pub(super) fn top_level_items_rows(t: &mut Vec<Cell>) {
    let marks = |p| Evidence::Awaiting(Assumption::ReportSaveTopLevelItemsNoRow, p);
    for (data_items, used, statement) in [
        (DataItems::TwoTopLevel, WORD_TWO, WORD_TWO_STMT),
        (DataItems::ThreeTopLevel, WORD_THREE, WORD_THREE_STMT),
    ] {
        for format in [Format::Pdf, Format::Word, Format::Html] {
            for (form, pins) in [(AnswerForm::Used, used), (AnswerForm::Statement, statement)] {
                let key = base(form, format, Kind::Word, data_items);
                t.push(cell(key, Answer::Empty, Events::NotRaised(&[]), marks(pins)));
            }
        }
    }
    for format in [Format::Pdf, Format::Word] {
        let key = base(AnswerForm::Used, format, Kind::Rdlc, DataItems::TwoTopLevel);
        t.push(cell(key, Answer::TrueNothing, Events::NotRaised(&[]), marks(RDLC_TWO)));
    }
}

/// Nested items whose top-level item yields no row, a Word layout: the answer used is false with `ReportResultEmpty`, nothing
/// written; as a statement the error is raised. Measured as Pdf for every way the parent yields no row, and as Word and Html
/// for the parent that breaks (the pins above). The probe's reports declare one layout, in their rendering section, and no
/// request page. Its RDLC copy, two levels where the parent breaks, answers true and writes nothing as Pdf and as Word, in
/// both forms (:946-1005). Every other format, layout kind, tree and form misses: Xml keeps its dataset (:760, :777).
pub(super) fn nested_items_rows(t: &mut Vec<Cell>) {
    let marks = |p| Evidence::Awaiting(Assumption::ReportSaveNestedItemsTopEmpty, p);
    for (data_items, format, pins) in [
        (DataItems::ParentAndChildTopBreaks, Format::Pdf, BREAK_TWO),
        (DataItems::ThreeLevelsTopBreaks, Format::Pdf, BREAK_THREE),
        (DataItems::ParentAndChildTopBreaks, Format::Word, BREAK_TWO_WORD),
        (DataItems::ParentAndChildTopBreaks, Format::Html, BREAK_TWO_HTML),
        (DataItems::ThreeLevelsTopBreaks, Format::Word, BREAK_THREE_WORD),
        (DataItems::ThreeLevelsTopBreaks, Format::Html, BREAK_THREE_HTML),
        (DataItems::ParentAndChildTopEmpty, Format::Pdf, EMPTY_TWO),
        (DataItems::ThreeLevelsTopEmpty, Format::Pdf, EMPTY_THREE),
    ] {
        for (form, pins) in [(AnswerForm::Used, pins[0]), (AnswerForm::Statement, pins[1])] {
            let key = Key {
                own_layout: Is(true),
                sole_layout: Is(true),
                init_triggers: Is(false),
                ..base(form, format, Kind::Word, data_items)
            };
            t.push(cell(key, Answer::Empty, Events::NotRaised(&[]), marks(pins)));
        }
    }
    for (format, pins) in [(Format::Pdf, BREAK_TWO_RDLC_PDF), (Format::Word, BREAK_TWO_RDLC_WORD)] {
        for (form, pins) in [(AnswerForm::Used, pins[0]), (AnswerForm::Statement, pins[1])] {
            let key = Key {
                own_layout: Is(true),
                sole_layout: Is(true),
                init_triggers: Is(false),
                ..base(form, format, Kind::Rdlc, DataItems::ParentAndChildTopBreaks)
            };
            t.push(cell(key, Answer::TrueNothing, Events::NotRaised(&[]), marks(pins)));
        }
    }
}
