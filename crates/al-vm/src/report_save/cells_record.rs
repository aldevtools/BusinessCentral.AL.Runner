//! The rows of the save table for a RecordRef the call hands the save (`Facts::record`), measured by corpus pull request 2328
//! (open, head 1652d6dd3), tests/al-language/datatypes/report/saveas/RXRvwRaiseTests.Codeunit.al, on BC 27.5, 28.5 and 29.0 (the same on all
//! three). Each saves a report of the pull request's fixtures as Html to a stream, by number with no request parameters and a
//! RecordRef, with no report trigger, no report extension and no request page trigger:
//! - `fan`: "RX Rvw Fan Legacy" and "RX Rvw Fan KidLink", `DefaultLayout = Word` with `WordLayout`, one top-level item with two or
//!   more items below it, no selection row;
//! - `decl`: "RX Rvw Decl", one data item that declares a `WordLayout` and an `RDLCLayout` property, under a temporary Word
//!   layout selection;
//! - `render_extra`: "RX Rvw Fan RenderExtraRdlc", `DefaultRenderingLayout` with a Word and an RDLC layout in the section.
//!
//! The rows answer: the RecordRef of a table no data item reads, the answer used, as Html with a filtered or an unfiltered
//! RecordRef, with an empty or no temporary selection, as Pdf, Word and Excel (fan tree), through a report variable (fan tree),
//! on the rendering report (`sole_layout`) and under a stored Word row (fan tree, and the decl report: with a tenant temporary selection it is the decl row itself); the statement raises the same error before
//! the table, as it did on main: corpus:"LT P136 Report Tests". Also: a head filtered to no row; a stored RDLC (built-in) row of
//! the company (alone or with a row of an empty Company Name: BC reads the company's only) on a report with no RDLC layout,
//! with the head filtered or not; the same row on a report with an RDLC rendering layout, as a statement. A RecordRef of a table no data item reads under a stored row of another company or of an empty
//! Company Name (Word or RDLC), with no or an empty temporary selection, answers as with no row (`Record::NoItemOtherCompanyRow`). Every other value of
//! a fact keeps main's answer: no row reads it.

use super::Format;
use super::cell::K::Is;
use super::cell::*;
use super::cells::{SAVE_FORMS, cell, pin};
use super::facts::*;
use al_builtins::assumptions::Assumption;

const RAISE: &str = "datatypes/report/saveas/RXRvwRaiseTests.Codeunit.al";
const NO_ITEM: &[Pin] = &[
    pin(RAISE, 80),
    pin(RAISE, 103),
    pin(RAISE, 284),
    pin(RAISE, 307),
    pin(RAISE, 899),
];
const NO_ITEM_NO_TEMP: &[Pin] = &[pin(RAISE, 362), pin(RAISE, 385), pin(RAISE, 440), pin(RAISE, 463)];
const NO_ITEM_FORMAT: &[Pin] = &[pin(RAISE, 587), pin(RAISE, 610), pin(RAISE, 633)];
const NO_ITEM_VARIABLE: &[Pin] = &[pin(RAISE, 656)];
const NO_ITEM_RENDERING: &[Pin] = &[pin(RAISE, 680)];
const NO_ITEM_STORED_WORD: &[Pin] = &[pin(RAISE, 703)];
const NO_ITEM_DECL_STORED_WORD: &[Pin] = &[pin(RAISE, 759), pin(RAISE, 782), pin(RAISE, 837), pin(RAISE, 860)];
/// The fan tree and the decl report with a stored Report Layout Selection row of another company or of an empty Company Name
/// (Word or RDLC), no or an empty temporary selection: the answer used (Fan Legacy :923-:1084, Decl :1107-:1268, the procedure on the next line).
const NO_ITEM_OTHER_COMPANY: &[Pin] = &[
    pin(RAISE, 923),
    pin(RAISE, 946),
    pin(RAISE, 969),
    pin(RAISE, 992),
    pin(RAISE, 1015),
    pin(RAISE, 1038),
    pin(RAISE, 1061),
    pin(RAISE, 1084),
    pin(RAISE, 1107),
    pin(RAISE, 1130),
    pin(RAISE, 1153),
    pin(RAISE, 1176),
    pin(RAISE, 1199),
    pin(RAISE, 1222),
    pin(RAISE, 1245),
    pin(RAISE, 1268),
];
const NO_ROW_STATEMENT: &[Pin] = &[pin(RAISE, 126), pin(RAISE, 142), pin(RAISE, 158)];
const NO_ROW_USED: &[Pin] = &[pin(RAISE, 174), pin(RAISE, 486), pin(RAISE, 509)];
const NO_RDLC_LAYOUT: &[Pin] = &[
    pin(RAISE, 197),
    pin(RAISE, 213),
    pin(RAISE, 229),
    pin(RAISE, 532),
    pin(RAISE, 548),
    pin(RAISE, 571),
];
const UNSUPPORTED: &[Pin] = &[pin(RAISE, 252), pin(RAISE, 268)];

/// The facts of a save of the fan reports, before the run.
fn fan(answer: AnswerForm, record: Record) -> Key {
    Key {
        format: Is(Format::Html),
        target: Is(Target::Stream),
        call: Is(Call::StaticRecordRef),
        answer: Is(answer),
        kind: Is(Kind::Word),
        layout: Is(Layout::NotRdlc),
        decl: Is(Decl::Legacy),
        declares: Is(Declares::Other),
        file: Is(LayoutFile::Present),
        processing_only: Is(false),
        data_items: Is(DataItems::OneTopTree),
        extensions: Is(Extensions::None),
        triggers: Is(Triggers::None),
        init_triggers: Is(false),
        custom: Is(false),
        selection: Is(Selection::None),
        stored: Is(Stored::None),
        record: Is(record),
        ..Key::ANY
    }
}

/// The facts of a save of the decl report, before the run.
fn decl(answer: AnswerForm, record: Record) -> Key {
    Key {
        call: Is(Call::StaticRecordRef),
        init_triggers: Is(false),
        record: Is(record),
        ..super::cells_decl::base(answer, Format::Html, Selection::TempWord, Stored::None)
    }
}

pub(super) fn record_rows(t: &mut Vec<Cell>) {
    let marks = |pins| Evidence::Awaiting(Assumption::ReportSaveAsRecordrefErrorCells, pins);
    let push = |t: &mut Vec<Cell>, key, answer, pins| t.push(cell(key, answer, Events::NotRaised(&[]), marks(pins)));
    // The RecordRef of a table no data item reads, the answer used: filtered or not (the error reads no view).
    let no_item = |t: &mut Vec<Cell>, key, pins| push(t, key, Answer::False(ErrorId::NoDataItem), pins);
    no_item(t, fan(AnswerForm::Used, Record::NoItem), NO_ITEM);
    no_item(t, decl(AnswerForm::Used, Record::NoItem), NO_ITEM);
    // The same with no `SetTempLayoutSelected` call: the decl report then has no selection at all.
    let no_temp = |record| Key {
        selection: Is(Selection::None),
        ..decl(AnswerForm::Used, record)
    };
    no_item(t, no_temp(Record::NoItem), NO_ITEM_NO_TEMP);
    // The same as Pdf, Word and Excel, on a report variable, on a report with a rendering layout, and under a stored Word
    // (built-in) row of the company.
    let fan_used = fan(AnswerForm::Used, Record::NoItem);
    for format in [Format::Pdf, Format::Word, Format::Excel] {
        let key = Key {
            format: Is(format),
            ..fan_used
        };
        no_item(t, key, NO_ITEM_FORMAT);
    }
    let variable = Key {
        call: Is(Call::VariableRecordRef),
        ..fan_used
    };
    no_item(t, variable, NO_ITEM_VARIABLE);
    let rendering = Key {
        decl: Is(Decl::Rendering),
        sole_layout: Is(true),
        ..fan_used
    };
    no_item(t, rendering, NO_ITEM_RENDERING);
    let stored_word = Key {
        selection: Is(Selection::SameKind),
        ..fan_used
    };
    no_item(t, stored_word, NO_ITEM_STORED_WORD);
    // The decl report under a stored Word (built-in) row of the company, with an empty, no or a tenant temporary selection.
    let decl_stored_word = Key {
        selection: Is(Selection::SameKind),
        ..decl(AnswerForm::Used, Record::NoItem)
    };
    no_item(t, decl_stored_word, NO_ITEM_DECL_STORED_WORD);
    // A stored row of another company or of an empty Company Name (Word or RDLC): BC reads the company's row only, so the answer is
    // the one of no row (`Record::NoItemOtherCompanyRow`), for the fan tree and the decl report with no or an empty temporary
    // selection. A tenant row of another company, a tenant temporary selection and Pdf, Word and Excel keep main's answer.
    for key in [
        fan(AnswerForm::Used, Record::NoItemOtherCompanyRow),
        no_temp(Record::NoItemOtherCompanyRow),
    ] {
        no_item(t, key, NO_ITEM_OTHER_COMPANY);
    }
    // A head filtered to no row: the run writes no dataset row.
    let no_row = |key| Key {
        rows: Is(Rows::Zero),
        named: Is(false),
        ..key
    };
    for answer in SAVE_FORMS {
        let pins = if answer == AnswerForm::Used {
            NO_ROW_USED
        } else {
            NO_ROW_STATEMENT
        };
        push(t, no_row(fan(answer, Record::ReadByItem)), Answer::Empty, pins);
    }
    push(
        t,
        no_row(decl(AnswerForm::Statement, Record::ReadByItem)),
        Answer::Empty,
        NO_ROW_STATEMENT,
    );
    // A stored RDLC (built-in) row of a report with no RDLC layout.
    for answer in SAVE_FORMS {
        let key = Key {
            selection: Is(Selection::Unknown),
            stored: Is(Stored::RdlcBuiltinUndeclared),
            ..fan(answer, Record::ReadByItem)
        };
        push(t, key, Answer::False(ErrorId::NoRdlcLayout), NO_RDLC_LAYOUT);
    }
    // The same row on a report whose rendering section holds an RDLC layout, as a statement: the existing row of
    // `cells::stored_rows` answers the answer used.
    let key = Key {
        decl: Is(Decl::Rendering),
        selection: Is(Selection::OtherKind),
        stored: Is(Stored::RdlcBuiltin),
        ..fan(AnswerForm::Statement, Record::ReadByItem)
    };
    push(t, key, Answer::False(ErrorId::UnsupportedFormat), UNSUPPORTED);
}
