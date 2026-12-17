//! The rows of the save table for a RecordRef the call hands the save (`Facts::record`), measured by corpus pull request 2328
//! (open), tests/al-language/datatypes/report/saveas/RXRvwRaiseTests.Codeunit.al, on BC 27.5, 28.5 and 29.0 (the same on all
//! three). Each saves a report of the pull request's fixtures as Html to a stream, by number with no request parameters and a
//! RecordRef, with no report trigger, no report extension and no request page trigger:
//! - `fan`: "RX Rvw Fan Legacy" and "RX Rvw Fan KidLink", `DefaultLayout = Word` with `WordLayout`, one top-level item with two or
//!   more items below it, no selection row;
//! - `decl`: "RX Rvw Decl", one data item that declares a `WordLayout` and an `RDLCLayout` property, under a temporary Word
//!   layout selection;
//! - `render_extra`: "RX Rvw Fan RenderExtraRdlc", `DefaultRenderingLayout` with a Word and an RDLC layout in the section.
//!
//! The rows answer: the RecordRef of a table no data item reads, the answer used (the statement raises the same error before the
//! table, as it did on main: corpus:"LT P136 Report Tests"); a head filtered to no row; a stored RDLC (built-in) row of the
//! company (alone or with a row of an empty Company Name: BC reads the company's only) on a report with no RDLC layout; the same
//! row on a report with an RDLC rendering layout, as a statement. Every other value of a fact keeps main's answer: no row reads it.

use super::Format;
use super::cell::K::Is;
use super::cell::*;
use super::cells::{SAVE_FORMS, cell, pin};
use super::facts::*;
use al_builtins::assumptions::Assumption;

const RAISE: &str = "datatypes/report/saveas/RXRvwRaiseTests.Codeunit.al";
const NO_ITEM: &[Pin] = &[pin(RAISE, 77), pin(RAISE, 100)];
const NO_ROW_STATEMENT: &[Pin] = &[pin(RAISE, 123), pin(RAISE, 139), pin(RAISE, 155)];
const NO_ROW_USED: &[Pin] = &[pin(RAISE, 171)];
const NO_RDLC_LAYOUT: &[Pin] = &[pin(RAISE, 194), pin(RAISE, 210), pin(RAISE, 226)];
const UNSUPPORTED: &[Pin] = &[pin(RAISE, 249), pin(RAISE, 265)];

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
    // The RecordRef of a table no data item reads, the answer used.
    for key in [
        fan(AnswerForm::Used, Record::NoItem),
        decl(AnswerForm::Used, Record::NoItem),
    ] {
        push(t, key, Answer::False(ErrorId::NoDataItem), NO_ITEM);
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
