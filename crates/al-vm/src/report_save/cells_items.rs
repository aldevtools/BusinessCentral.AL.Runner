//! The rows of the save table for a report whose run wrote no dataset row because of its data items: two or three top-level
//! data items (corpus pull request 1508, merged, not yet pinned, the answer used; corpus pull request 1513, open, the statement;
//! assumption `report-save-top-level-items-no-row`), and trees below the top level whose top-level items all yield no row (corpus
//! pull requests 1717 and 1991, merged, not yet pinned, and 2013, open; assumption `report-save-nested-items-top-empty`). The probes' reports (reports/saveas-empty-items/SaeFixtures.al,
//! reports/layouts-word-render/WrSaveAsNestedNoRows.al, WrSaveAsBranchNoRows.al, WrSaveAsMixedTops.al) declare their default layout with `DefaultRenderingLayout`, no report
//! trigger and no report extension, and are saved by `Report.SaveAs(Id, '', Format, OutStream)` with no layout selection row.
//! All measured the same on BC 27.5, 28.5 and 29.0 (the nested ones in the CI runs of corpus pull requests 1717 and 1991; WrSaveAsMixedTops.al on a local BC, its CI run pending).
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

/// Corpus pull request 1717 (merged, not yet pinned): the nested reports as Pdf, two levels (91741 the parent breaks, 91821 its view matches no
/// row, 91822 its table is empty) and three levels (91743 the parent breaks, 91823 its view matches no row).
const NEST: &str = "reports/layouts-word-render/WrSaveAsNestedNoRows.al";
/// Corpus pull request 1991 (merged, not yet pinned): trees that branch (parent > (A, B), parent > (A > A1, B), parent > A > (A1, A2), two
/// top-level items with children, parent > (A, B, C)), every item on Integer; every top-level item breaks.
const BR: &str = "reports/layouts-word-render/WrSaveAsBranchNoRows.al";
/// Corpus pull request 2013 (open): two top-level items, each with one Integer child, in each pair of ways (break B, view empty V, empty
/// table T: BV, VB, BT, TB, VT, TV, VV, TT), as Pdf, the answer used and the statement.
const MIX: &str = "reports/layouts-word-render/WrSaveAsMixedTops.al";
/// Every top-level item breaks, as Pdf (each pair: the answer used, the statement): `SaveAsPdf_NestedNoRows`,
/// `SaveAsPdf_ThreeLevelsNoRows` and their `_Statement` forms; `SaveAsPdf_ParentBreaks`, `_NestParent`, `_DeepParent`, `_TopsBreak`
/// and `_ThreeParent` of the branching trees.
const BREAK_PDF: [&[Pin]; 2] = [
    &[
        pin(NEST, 209),
        pin(NEST, 296),
        pin(BR, 865),
        pin(BR, 1117),
        pin(BR, 1195),
        pin(BR, 1312),
        pin(BR, 1468),
        pin(MIX, 1996),
        pin(MIX, 2092),
    ],
    &[
        pin(NEST, 227),
        pin(NEST, 314),
        pin(BR, 882),
        pin(BR, 1134),
        pin(BR, 1212),
        pin(BR, 1329),
        pin(BR, 1485),
        pin(MIX, 2013),
        pin(MIX, 2109),
    ],
];
/// The same as Word: `SaveAsWord_NestedNoRows`, `SaveAsWord_ThreeLevelsNoRows`, `SaveAsWord_ParentBreaks`, and the statements.
const BREAK_WORD: [&[Pin]; 2] = [
    &[pin(NEST, 698), pin(NEST, 822), pin(BR, 897)],
    &[pin(NEST, 715), pin(NEST, 839), pin(BR, 914)],
];
/// The same as Html: `SaveAsHtml_NestedNoRows`, `SaveAsHtml_ThreeLevelsNoRows`, `SaveAsHtml_ParentBreaks`, and the statements.
const BREAK_HTML: [&[Pin]; 2] = [
    &[pin(NEST, 729), pin(NEST, 853), pin(BR, 929)],
    &[pin(NEST, 746), pin(NEST, 870), pin(BR, 946)],
];
/// Every top-level item's view matches no row, or its table is empty, as Pdf: `SaveAsPdf_NestedViewEmpty`,
/// `SaveAsPdf_NestedTableEmpty`, `SaveAsPdf_ThreeLevelsViewEmpty`, and their `_Statement` forms.
const EMPTY_PDF: [&[Pin]; 2] = [
    &[
        pin(NEST, 465),
        pin(NEST, 573),
        pin(NEST, 519),
        pin(MIX, 403),
        pin(MIX, 442),
        pin(MIX, 481),
        pin(MIX, 520),
        pin(MIX, 559),
        pin(MIX, 598),
        pin(MIX, 637),
        pin(MIX, 676),
        pin(MIX, 1868),
        pin(MIX, 1900),
        pin(MIX, 1932),
        pin(MIX, 1964),
        pin(MIX, 2028),
        pin(MIX, 2060),
    ],
    &[
        pin(NEST, 487),
        pin(NEST, 593),
        pin(NEST, 541),
        pin(MIX, 420),
        pin(MIX, 459),
        pin(MIX, 498),
        pin(MIX, 537),
        pin(MIX, 576),
        pin(MIX, 615),
        pin(MIX, 654),
        pin(MIX, 693),
        pin(MIX, 1885),
        pin(MIX, 1917),
        pin(MIX, 1949),
        pin(MIX, 1981),
        pin(MIX, 2045),
        pin(MIX, 2077),
    ],
];
/// Corpus pull request 2013, as Word and as Html: the eight pairs (reports 92515-92522, :2259-:2514 two procedures each, Word then Html), BVT
/// and VTB (:2548, :2565, :2599, :2616) and, as the statement, BV and BVT (:2701, :2716, :2731, :2746).
const EMPTY_WORD: [&[Pin]; 2] = [
    &[
        pin(MIX, 2259),
        pin(MIX, 2293),
        pin(MIX, 2327),
        pin(MIX, 2361),
        pin(MIX, 2395),
        pin(MIX, 2429),
        pin(MIX, 2463),
        pin(MIX, 2497),
        pin(MIX, 2548),
        pin(MIX, 2599),
    ],
    &[pin(MIX, 2701), pin(MIX, 2731)],
];
const EMPTY_HTML: [&[Pin]; 2] = [
    &[
        pin(MIX, 2276),
        pin(MIX, 2310),
        pin(MIX, 2344),
        pin(MIX, 2378),
        pin(MIX, 2412),
        pin(MIX, 2446),
        pin(MIX, 2480),
        pin(MIX, 2514),
        pin(MIX, 2565),
        pin(MIX, 2616),
    ],
    &[pin(MIX, 2716), pin(MIX, 2746)],
];
/// An RDLC layout whose top-level items yield no row in the ways Break and view empty (BV :2870, BVT :2934; Pdf then Word, and the statements
/// :2887, :2951, :2919, :2983): completed, returned Yes, no error, an empty stream.
const MIXED_RDLC_PDF: [&[Pin]; 2] = [&[pin(MIX, 2870), pin(MIX, 2934)], &[pin(MIX, 2887), pin(MIX, 2951)]];
const MIXED_RDLC_WORD: [&[Pin]; 2] = [&[pin(MIX, 2902), pin(MIX, 2966)], &[pin(MIX, 2919), pin(MIX, 2983)]];
/// An RDLC copy of 91741 (report 91748, :623-655) and of 91981 (report 91996, parent > (A, B)), every top-level item breaks, as Pdf
/// and as Word: `SaveAsPdf_NestedNoRowsRdlc`, `SaveAsPdf_ParentBreaksRdlc`, `SaveAsWord_NestedNoRowsRdlc`,
/// `SaveAsWord_ParentBreaksRdlc` and their `_Statement` forms (al-runner issues 9798, 10378).
const BREAK_RDLC_PDF: [&[Pin]; 2] = [&[pin(NEST, 946), pin(BR, 1545)], &[pin(NEST, 963), pin(BR, 1562)]];
const BREAK_RDLC_WORD: [&[Pin]; 2] = [&[pin(NEST, 977), pin(BR, 1577)], &[pin(NEST, 994), pin(BR, 1594)]];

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

/// A tree whose top-level items all yield no row, a Word layout: the answer used is false with
/// `ReportResultEmpty`, nothing written; as a statement the error is raised. BC raises it exactly when no top-level item yields a
/// row; a break below a top-level item never changes it, whatever the tree (WrSaveAsBranchNoRows.al:865-1507), and neither do the
/// count and the mix of the ways (corpus pull request 2013, WrSaveAsMixedTops.al:403-:2514), so none is a shape. Measured as Pdf, Word and Html. The probes' reports declare one layout, in their rendering section, and no request page. Their RDLC copies,
/// where the top-level items break, or break and are empty by a view (`TreeTopsBreakAndView`), answer true and write nothing as Pdf and as Word, in both forms. Every other format, layout
/// kind and form misses: Xml keeps its dataset (WrSaveAsBranchNoRows.al:961, :978; WrSaveAsNestedNoRows.al:760, :777).
pub(super) fn tree_tops_rows(t: &mut Vec<Cell>) {
    let marks = |p| Evidence::Awaiting(Assumption::ReportSaveNestedItemsTopEmpty, p);
    for (data_items, format, pins) in [
        (DataItems::TreeTopsBreak, Format::Pdf, BREAK_PDF),
        (DataItems::TreeTopsBreak, Format::Word, BREAK_WORD),
        (DataItems::TreeTopsBreak, Format::Html, BREAK_HTML),
        (DataItems::TreeTopsEmpty, Format::Pdf, EMPTY_PDF),
        (DataItems::TreeTopsEmpty, Format::Word, EMPTY_WORD),
        (DataItems::TreeTopsEmpty, Format::Html, EMPTY_HTML),
        (DataItems::TreeTopsBreakAndView, Format::Pdf, EMPTY_PDF),
        (DataItems::TreeTopsBreakAndView, Format::Word, EMPTY_WORD),
        (DataItems::TreeTopsBreakAndView, Format::Html, EMPTY_HTML),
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
    for (data_items, format, pins) in [
        (DataItems::TreeTopsBreak, Format::Pdf, BREAK_RDLC_PDF),
        (DataItems::TreeTopsBreak, Format::Word, BREAK_RDLC_WORD),
        (DataItems::TreeTopsBreakAndView, Format::Pdf, MIXED_RDLC_PDF),
        (DataItems::TreeTopsBreakAndView, Format::Word, MIXED_RDLC_WORD),
    ] {
        for (form, pins) in [(AnswerForm::Used, pins[0]), (AnswerForm::Statement, pins[1])] {
            let key = Key {
                own_layout: Is(true),
                sole_layout: Is(true),
                init_triggers: Is(false),
                ..base(form, format, Kind::Rdlc, data_items)
            };
            t.push(cell(key, Answer::TrueNothing, Events::NotRaised(&[]), marks(pins)));
        }
    }
}
