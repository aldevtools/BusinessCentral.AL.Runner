//! The fact vector, after the run, of every Html hash cell of the pinned corpus
//! (reports/html-email-body/RxHtmlHashTests.al:192 Hash_WordAlpha_TwoRows, :218 Hash_WordRgba_TwoRows, :395 Bound_OneRow,
//! :433 Bound_ThreeRows, :471 Bound_RowCountChangesHash), and of corpus pull request 1419 (merged, not pinned;
//! reports/html-email-body/RxHtmlWidenTests.al:394, :440, :482, :568, :614). `crate::report_render` renders real Html only
//! for a save whose whole vector equals [`HTML_HASH_CELL`]; every other save keeps Part A.

use super::Format;
use super::facts::{
    AnswerForm, Call, DataItems, Decl, Declares, Extensions, Facts, Kind, Layout, LayoutFile, Rows, Selection, Stored,
    Target, Triggers,
};

/// The facts of the cells, each by equality:
/// - the call `Ok := Report.SaveAs(ReportId, '', ReportFormat::Html, OutS)` into a Temp Blob stream (RxHtmlBodyFixtures.al:125):
///   format Html, target a stream, the answer used (by number, no request parameters, no RecordRef: `Call::StaticPlain`,
///   as `report_render::MEASURED_CALL`);
/// - the reports RX Word Alpha (RxHtmlBodyFixtures.al:53), RX Word Rgba (RxLayoutSelFixtures.al:73), RX Hash Bound
///   (RxHtmlHashTests.al:50), RX Wd Plain, RX Wd Styles, RX Wd Theme, RX Wd Header and RX Wd Caption
///   (RxHtmlWidenTests.al:53, :80, :107, :161, :188): a Word layout that `DefaultRenderingLayout` names in the rendering
///   section, no RDLC layout, one data item, no report extension, no report trigger, not processing only;
/// - the session: no layout of Type Custom, not the company build, not on the ADR-040 allow-list, no layout selection row
///   of the company or the tenant, and none naming the report before or after the run;
/// - the run: one row or more (`RX Html Body`.Rows, RxHtmlBodyFixtures.al:105-116, with 1, 2 or 3), and no `rgba(` in the
///   dataset (the values are `RXROW<n>`, the row number and the Bound expressions).
pub(super) const HTML_HASH_CELL: Facts = Facts {
    format: Format::Html,
    target: Target::Stream,
    call: Call::StaticPlain,
    answer: AnswerForm::Used,
    kind: Kind::Word,
    layout: Layout::NotRdlc,
    decl: Decl::Rendering,
    declares: Declares::Other,
    file: LayoutFile::Present,
    processing_only: false,
    data_items: DataItems::One,
    extensions: Extensions::None,
    triggers: Triggers::None,
    sole_layout: true,
    own_layout: true,
    init_triggers: false,
    custom: false,
    company_build: false,
    listed: false,
    selection: Selection::None,
    stored: Stored::None,
    named: Some(false),
    rows: Some(Rows::Some),
    dataset_rgba: Some(false),
};

/// Whether the save's fact vector after the run is the cells' (`HTML_HASH_CELL`). Not read: `own_layout`, `sole_layout` and
/// `init_triggers`, which the trigger-error cells added (corpus pull request 1579); main did not read them here, and they
/// keep main's eligibility.
pub(super) fn is_hash_cell(f: &Facts) -> bool {
    let unread = Facts {
        own_layout: HTML_HASH_CELL.own_layout,
        sole_layout: HTML_HASH_CELL.sole_layout,
        init_triggers: HTML_HASH_CELL.init_triggers,
        ..*f
    };
    unread == HTML_HASH_CELL
}
