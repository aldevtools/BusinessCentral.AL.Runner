//! The rows of the rgba replace of `Email Message.Create` on the Html of a report whose data items are a tree (corpus pull request
//! 1952, reports/html-email-body/RxTreeFixtures.al, reports 80046-80057 and RxTenantLayoutBodyTests.al:455-1370): six trees, each
//! declared with `DefaultLayout = Word` and `WordLayout` and with `DefaultRenderingLayout`, each saved to a stream as Html with no
//! layout selection, in two forms: `Report.SaveAs(Id, '', Html, OutStream)` with the answer used (`RX Html Body`.Render) and the
//! Report Selections form, an empty temporary selection and then the five-argument statement with a RecordRef (`..._SelectionsForm_EmailBody`).
//! A tree is one data item inside one (`DataItems::ParentAndChild`) or one top-level item with a tree of two or more items below it
//! (`DataItems::OneTopTree`). Measured the same on BC 27.5, 28.5 and 29.0 (RxTenantLayoutBodyTests.al:455-466): every tree and
//! declaration renders its static texts once and `GetBody` replaces `rgba(1,2,3,1)` and `rgba(7, 8, 9, 1.0)`.
//! Review round 1 (corpus pull request 2328, standalone app tests/neighbors/report-saveas-record-rgba-10585-review-r1, BC 27.5, 28.5 and
//! 29.0, the same on all three): a `OneTopTree` may also have item triggers, columns on variables, any link fields, a link that matches no
//! row, a second Word or RDLC layout in the rendering section, and a RecordRef of a table any item reads, filtered or not; the body is
//! replaced in each. The other form of each pair (the answer used with a RecordRef, the statement without one; BC replaces the body
//! too), a temporary tenant layout selection, a stored Word row of the company and a Tenant Report Layout Selection row stay refused
//! on a tree: they have no `Evidence` here yet.
//! Review round 5 (corpus pull request 2616, BC 28.5 standalone app): item triggers of all three kinds, on one or more items, that
//! write, delete, commit, skip or break render the same body and keep their writes. A trigger that raises or calls `Quit`, and a
//! run that leaves no row, keep the refusals of their own.

use super::Format;
use super::cell::K::Is;
use super::cell::*;
use super::cells::{GRID_WRITES, cell, pin};
use super::facts::*;
use al_builtins::assumptions::Assumption;

const TREES: &str = "reports/html-email-body/RxTenantLayoutBodyTests.al";

/// `Tree<Name><Declaration>_EmailBody` and `..._SelectionsForm_EmailBody`, the procedure lines, for the declaration
/// `DefaultLayout = Word` (Legacy) and `DefaultRenderingLayout` (Render): [PC, Fan2, Chain3, Fan7, Mid2, Mid7].
const LEGACY_PLAIN: &[Pin] = &[
    pin(TREES, 518),
    pin(TREES, 660),
    pin(TREES, 802),
    pin(TREES, 944),
    pin(TREES, 1086),
    pin(TREES, 1228),
];
const LEGACY_SELECTIONS: &[Pin] = &[
    pin(TREES, 554),
    pin(TREES, 696),
    pin(TREES, 838),
    pin(TREES, 980),
    pin(TREES, 1122),
    pin(TREES, 1264),
];
const RENDER_PLAIN: &[Pin] = &[
    pin(TREES, 589),
    pin(TREES, 731),
    pin(TREES, 873),
    pin(TREES, 1015),
    pin(TREES, 1157),
    pin(TREES, 1299),
];
const RENDER_SELECTIONS: &[Pin] = &[
    pin(TREES, 625),
    pin(TREES, 767),
    pin(TREES, 909),
    pin(TREES, 1051),
    pin(TREES, 1193),
    pin(TREES, 1335),
];

/// The rows: each declaration, in its two forms. A row of the pair one inside one with `DefaultRenderingLayout` is in `cells::rgba_rows`.
pub(super) fn tree_rgba_rows(t: &mut Vec<Cell>) {
    for (decl, plain, selections) in [
        (Decl::Legacy, LEGACY_PLAIN, LEGACY_SELECTIONS),
        (Decl::Rendering, RENDER_PLAIN, RENDER_SELECTIONS),
    ] {
        for data_items in [DataItems::ParentAndChild, DataItems::OneTopTree] {
            if (data_items, decl) == (DataItems::ParentAndChild, Decl::Rendering) {
                continue;
            }
            for (answer, call, pins) in [
                (AnswerForm::Used, Call::StaticPlain, plain),
                (AnswerForm::Statement, Call::StaticRecordRef, selections),
            ] {
                t.push(Cell {
                    rgba: true,
                    ..cell(
                        key(answer, call, decl, data_items),
                        Answer::Placeholder(Renders::Default),
                        Events::NotRaised(&[]),
                        Evidence::Pinned(pins),
                    )
                });
            }
        }
    }
}

/// The rows of a tree whose items, columns, report and request page state the properties and triggers corpus pull requests 2653
/// and 2616 measure (`fact_report::stated_tree`; "RX Rvw Shape Tests", 30 reports declared with `DefaultLayout = Word`, and the five
/// reports of OnInitReport and OnPreReport that insert a row, `PrintOnlyIfDetail`, `CalcFields` and `OnOpenPage`, each in both forms:
/// BC replaces the body of every one). `data_items` and the trigger facts tell only which row main answered with: a tree on
/// `OneTopTree` or `ParentAndChild` with no trigger and no request page code keeps its row of `tree_rgba_rows`, without the
/// assumption.
///
/// `GRID_WRITES` pins the save itself (a Word layout report to Html with no selection). The rgba column of these rows has no pin:
/// it rests on the open probes through `rgba_awaits` alone.
pub(super) fn stated_rgba_rows(t: &mut Vec<Cell>) {
    for data_items in [DataItems::Other, DataItems::OneTopTree, DataItems::ParentAndChild] {
        for (triggers, on_init) in [
            (Triggers::None, false),
            (Triggers::None, true),
            (Triggers::WithoutOnPost, false),
            (Triggers::WithoutOnPost, true),
        ] {
            if data_items != DataItems::Other && (triggers, on_init) == (Triggers::None, false) {
                continue;
            }
            for (answer, call) in [
                (AnswerForm::Used, Call::StaticPlain),
                (AnswerForm::Statement, Call::StaticRecordRef),
            ] {
                t.push(Cell {
                    rgba: true,
                    rgba_awaits: Some(Assumption::EmailBodyRgbaStatedProperties),
                    ..cell(
                        Key {
                            triggers: Is(triggers),
                            init_triggers: Is(on_init),
                            stated_tree: Is(true),
                            ..key(answer, call, Decl::Legacy, data_items)
                        },
                        Answer::Placeholder(Renders::Default),
                        Events::NotRaised(&[]),
                        Evidence::Pinned(GRID_WRITES),
                    )
                });
            }
        }
    }
}

/// The facts of the measured trees: a Word layout the report declares (no `RDLCLayout` property beside `WordLayout`: `Declares::Other`), saved as Html to a stream with no selection row, two rows in the dataset,
/// no `rgba(` in it, no report trigger, no report extension and no request page trigger.
fn key(answer: AnswerForm, call: Call, decl: Decl, data_items: DataItems) -> Key {
    Key {
        format: Is(Format::Html),
        target: Is(Target::Stream),
        call: Is(call),
        answer: Is(answer),
        kind: Is(Kind::Word),
        layout: Is(Layout::NotRdlc),
        decl: Is(decl),
        declares: Is(Declares::Other),
        file: Is(LayoutFile::Present),
        processing_only: Is(false),
        data_items: Is(data_items),
        extensions: Is(Extensions::None),
        triggers: Is(Triggers::None),
        init_triggers: Is(false),
        custom: Is(false),
        selection: Is(Selection::None),
        named: Is(false),
        rows: Is(Rows::Some),
        dataset_rgba: Is(false),
        ..Key::ANY
    }
}
