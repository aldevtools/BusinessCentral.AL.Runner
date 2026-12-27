//! The rows of a save while "Design-time Report Selection" holds the name of a declared layout, or a name BC finds no
//! layout for (`held_layout`; corpus pull request 2975, reports/layouts-saveas/ReportSelectedLayoutTests.Codeunit.al).
//! Measured: `Report.SaveAs` by number with a RecordRef to a stream, as a statement and with the answer used, of a report
//! with an RDLC default layout.
//!
//! Html has no row. BC measured it as a statement only, and that statement is refused for every selection by the row for
//! a layout that cannot give the format (`cells::refuse_statement`), which no other row may overlap.

use super::Format;
use super::cell::K::Is;
use super::cell::*;
use super::cells::{cell, pin};
use super::facts::*;
use al_builtins::assumptions::Assumption;

const FILE: &str = "reports/layouts-saveas/ReportSelectedLayoutTests.Codeunit.al";
/// `TwoWorking_SelectSecond`.
const SELECTED: &[Pin] = &[pin(FILE, 46)];
/// `SelectWorking_OtherAppId`, `SelectWorking_OtherLetterCase`, `SelectUnknownName`, `ReturnValue_SelectUnknownName`.
const NO_LAYOUT: &[Pin] = &[pin(FILE, 169), pin(FILE, 186), pin(FILE, 200), pin(FILE, 397)];

/// Under a selection BC raises no SelectedBuiltinLayoutType (`TwoWorking_SelectSecond` `first events`).
const SELECTED_EVENTS: &[&str] = &["selectedbuiltinlayouttype"];
/// A save that finds no layout raises SelectReportLayoutCode only (`SelectUnknownName` `first events`).
const NO_LAYOUT_EVENTS: &[&str] = &["selectedbuiltinlayouttype", "ondocumentready", "onafterdocumentready"];

pub(super) fn held_layout_rows(t: &mut Vec<Cell>) {
    let marks = |p| Evidence::Awaiting(Assumption::ReportSelectedDeclaredLayout, p);
    for answer in [AnswerForm::Used, AnswerForm::Statement] {
        for format in [Format::Pdf, Format::Word, Format::Excel] {
            let key = |selection| Key {
                format: Is(format),
                target: Is(Target::Stream),
                call: Is(Call::StaticRecordRef),
                answer: Is(answer),
                kind: Is(Kind::Rdlc),
                extensions: Is(Extensions::None),
                processing_only: Is(false),
                file: Is(LayoutFile::Present),
                custom: Is(false),
                company_build: Is(false),
                selection: Is(selection),
                ..Key::ANY
            };
            t.push(cell(
                Key {
                    rows: Is(Rows::Some),
                    ..key(Selection::TempDeclared)
                },
                Answer::Placeholder(Renders::Default),
                Events::NotRaised(SELECTED_EVENTS),
                marks(SELECTED),
            ));
            t.push(cell(
                key(Selection::TempNoLayout),
                Answer::False(ErrorId::NoLayout),
                Events::NotRaised(NO_LAYOUT_EVENTS),
                marks(NO_LAYOUT),
            ));
        }
    }
}
