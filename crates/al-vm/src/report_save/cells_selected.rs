//! The rows of a save while "Design-time Report Selection" holds the name of a declared layout, or a name BC finds no
//! layout for (`held_layout`; corpus pull request 2975, reports/layouts-saveas/ReportSelectedLayoutTests.Codeunit.al).
//! Measured: `Report.SaveAs` by number with a RecordRef to a stream, as a statement and with the answer used, of a report
//! with an RDLC default layout.

use super::Format;
use super::cell::K::Is;
use super::cell::*;
use super::cells::{cell, pin};
use super::facts::*;
use al_builtins::assumptions::Assumption;

const FILE: &str = "reports/layouts-saveas/ReportSelectedLayoutTests.Codeunit.al";
/// `TwoWorking_SelectSecond`.
const SELECTED: &[Pin] = &[pin(FILE, 46)];
/// `SelectWorking_OtherAppId`, `SelectUnknownName`, `ReturnValue_SelectUnknownName`.
const NO_LAYOUT: &[Pin] = &[pin(FILE, 169), pin(FILE, 200), pin(FILE, 397)];
/// Html (codeunit 79507), as a statement: `SelectWorking`, `SelectBroken`.
const HTML_SELECTED: &[Pin] = &[pin(FILE, 731), pin(FILE, 743)];
/// Html (codeunit 79507), as a statement: `SelectUnknownName` fails with ReportNoLayout, not with the format.
const HTML_NO_LAYOUT: &[Pin] = &[pin(FILE, 755)];

/// Under a selection BC raises no SelectedBuiltinLayoutType (`TwoWorking_SelectSecond` `first events`).
const SELECTED_EVENTS: &[&str] = &["selectedbuiltinlayouttype"];
/// A save that finds no layout raises SelectReportLayoutCode only (`SelectUnknownName` `first events`).
const NO_LAYOUT_EVENTS: &[&str] = &["selectedbuiltinlayouttype", "ondocumentready", "onafterdocumentready"];

pub(super) fn held_layout_rows(t: &mut Vec<Cell>) {
    let marks = |p| Evidence::Awaiting(Assumption::ReportSelectedDeclaredLayout, p);
    for answer in [AnswerForm::Used, AnswerForm::Statement] {
        for format in [Format::Pdf, Format::Word, Format::Excel, Format::Html] {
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
            // An RDLC layout gives no Html, selected or not. A name without a layout fails as for every format.
            if format == Format::Html {
                t.push(cell(
                    key(Selection::TempDeclared),
                    Answer::False(ErrorId::UnsupportedFormat),
                    Events::NotRaised(super::cells::UNSUPPORTED_EVENTS),
                    marks(HTML_SELECTED),
                ));
                t.push(cell(
                    key(Selection::TempNoLayout),
                    Answer::False(ErrorId::NoLayout),
                    Events::NotRaised(NO_LAYOUT_EVENTS),
                    marks(HTML_NO_LAYOUT),
                ));
                continue;
            }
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
