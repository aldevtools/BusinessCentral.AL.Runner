//! The rows of the save table for a report declared as report 80040 "RXD Decl Word" is
//! (corpus:report:"RXD Decl Word"): `WordLayout` and `RDLCLayout` properties with `DefaultLayout = Word`, no
//! rendering section, one data item without a trigger, no report trigger, no report extension, saved to a stream, no
//! subscriber to a layout event. Every cell saved with two dataset rows (`Rows(2)`, corpus:"RXD Decl Helper"/Rows), so every row reads
//! the run's rows, the false answers too: they answer after the run, and a save with no dataset row refuses then. The false
//! answers refuse before the run when a data item declares a trigger or a column whose source is not a stored field of its
//! table (`refuse_unmeasured_data_items_before_false`). The probe binds no subscriber, so every row refuses a subscriber the test can see to any layout event (SubstituteReport,
//! OnDocumentReady, SelectedBuiltinLayoutType, ...). Measured the same on the three BC majors the corpus runs.

use super::Format;
use super::cell::K::Is;
use super::cell::*;
use super::cells::{SAVE_FORMS, cell, pin};
use super::facts::*;

const RXD: &str = "reports/html-email-body/RxdDeclLayoutTests.al";
const RXD_BODY: &str = "reports/html-email-body/RxdDeclEmailBodyTests.al";

/// A Report Layout Selection row of the company that selects "RDLC (built-in)", alone or with a row of an empty Company Name,
/// with or without `SetTempLayoutSelected('')`: the RDLC layout renders Pdf, Word and Excel; Html answers false with
/// `ReportUnsupportedFormat`, and its statement raises it.
const STORED_RDLC: &[Pin] = &[
    pin(RXD, 130),
    pin(RXD, 177),
    pin(RXD, 219),
    pin(RXD, 266),
    pin(RXD, 706),
    pin(RXD, 1231),
    pin(RXD, 1441),
];
/// A temporary selection of a user-defined Word layout (`SetTempLayoutSelectedName` of a GUID-named Tenant Report Layout row,
/// the null App ID), with no row of the company or over one that selects "RDLC (built-in)" or "Word (built-in)" (BC reads no
/// row of the company then): the selected layout renders Html, Word and Pdf; Excel answers false with
/// `ReportUnsupportedFormat`, and its statement raises it.
const TEMP: &[Pin] = &[
    pin(RXD, 313),
    pin(RXD, 340),
    pin(RXD, 367),
    pin(RXD, 391),
    pin(RXD, 811),
    pin(RXD, 1021),
    pin(RXD, 1336),
    pin(RXD, 1651),
];
/// The rgba replace of `Email Message.Create` on the Html of the selected layout (GetBody holds `rgb(1, 2, 3)` for the
/// layout's `rgba(1,2,3,1)`), with no row of the company and over one: the five stored states of `Setup(State, 1)` (no row, the
/// company's RDLC row, the empty-company RDLC row, both, the company's Word row), each saved in the four forms of
/// `RGBA_FORMS`. The procedure lines of the cells, by form.
const RGBA_USED: &[Pin] = &[
    pin(RXD_BODY, 110),
    pin(RXD_BODY, 240),
    pin(RXD_BODY, 292),
    pin(RXD_BODY, 370),
    pin(RXD_BODY, 448),
];
/// `Report.SaveAs(..)` as a statement (`Helper.TrySaveStatement`, `EmailBodyStatement_*_TempGuid`).
const RGBA_STATEMENT: &[Pin] = &[
    pin(RXD_BODY, 500),
    pin(RXD_BODY, 550),
    pin(RXD_BODY, 600),
    pin(RXD_BODY, 650),
    pin(RXD_BODY, 700),
];
/// The Report Selections form: the five-argument statement with the source record (`Helper.TrySaveStatementWithRecord`,
/// `EmailBodyStatementRecord_*_TempGuid`).
const RGBA_STATEMENT_RECORD: &[Pin] = &[
    pin(RXD_BODY, 525),
    pin(RXD_BODY, 575),
    pin(RXD_BODY, 625),
    pin(RXD_BODY, 675),
    pin(RXD_BODY, 725),
];
/// The five-argument form with the answer used (`Helper.TrySaveWithRecord`, `EmailBodyRecord_*_TempGuid`).
const RGBA_USED_RECORD: &[Pin] = &[
    pin(RXD_BODY, 784),
    pin(RXD_BODY, 812),
    pin(RXD_BODY, 840),
    pin(RXD_BODY, 868),
    pin(RXD_BODY, 896),
];
/// The forms the cells save the report in: the answer form and the call, each measured over the five stored states. The
/// other calls (a report variable, request parameters) and the statement of them are not measured.
const RGBA_FORMS: [(AnswerForm, Call, &[Pin]); 4] = [
    (AnswerForm::Used, Call::StaticPlain, RGBA_USED),
    (AnswerForm::Statement, Call::StaticPlain, RGBA_STATEMENT),
    (AnswerForm::Statement, Call::StaticRecordRef, RGBA_STATEMENT_RECORD),
    (AnswerForm::Used, Call::StaticRecordRef, RGBA_USED_RECORD),
];

/// The facts every row here requires, as the probe measured them.
pub(super) fn base(answer: AnswerForm, format: Format, selection: Selection, stored: Stored) -> Key {
    Key {
        format: Is(format),
        target: Is(Target::Stream),
        answer: Is(answer),
        kind: Is(Kind::Word),
        layout: Is(Layout::NotRdlc),
        decl: Is(Decl::Legacy),
        declares: Is(Declares::WordAndRdlcProperties),
        file: Is(LayoutFile::Present),
        processing_only: Is(false),
        data_items: Is(DataItems::One),
        extensions: Is(Extensions::None),
        triggers: Is(Triggers::None),
        sole_layout: K::Unread,
        own_layout: K::Unread,
        init_triggers: K::Unread,
        custom: Is(false),
        selection: Is(selection),
        stored: Is(stored),
        ..Key::ANY
    }
}

pub(super) fn decl_rows(t: &mut Vec<Cell>) {
    for answer in SAVE_FORMS {
        stored_rdlc_rows(t, answer);
        temp_rows(t, answer);
    }
    let rgba = |answer, call: K<Call>, evidence| {
        let key = Key {
            call,
            rows: Is(Rows::Some),
            named: Is(false),
            dataset_rgba: Is(false),
            ..base(answer, Format::Html, Selection::TempWord, Stored::None)
        };
        Cell {
            rgba: true,
            ..cell(
                key,
                Answer::Placeholder(Renders::Selected),
                Events::NotRaised(&[]),
                evidence,
            )
        }
    };
    for (answer, call, pins) in RGBA_FORMS {
        t.push(rgba(answer, Is(call), Evidence::Pinned(pins)));
    }
    // The answer used by another call (a report variable, request parameters) kept main's answer: not measured.
    t.push(rgba(AnswerForm::Used, K::Unread, Evidence::Kept(RGBA_USED)));
}

fn stored_rdlc_rows(t: &mut Vec<Cell>, answer: AnswerForm) {
    for format in [Format::Pdf, Format::Word, Format::Excel] {
        let key = Key {
            rows: Is(Rows::Some),
            ..base(answer, format, Selection::OtherKind, Stored::RdlcBuiltin)
        };
        t.push(cell(
            key,
            Answer::Placeholder(Renders::StoredRdlc),
            Events::NotRaised(&[]),
            Evidence::Pinned(STORED_RDLC),
        ));
    }
    let key = Key {
        rows: Is(Rows::Some),
        ..base(answer, Format::Html, Selection::OtherKind, Stored::RdlcBuiltin)
    };
    t.push(cell(
        key,
        Answer::FalseAfterRun(ErrorId::UnsupportedFormat),
        Events::NotRaised(&[]),
        Evidence::Pinned(STORED_RDLC),
    ));
}

fn temp_rows(t: &mut Vec<Cell>, answer: AnswerForm) {
    for format in [Format::Pdf, Format::Word, Format::Html] {
        let key = Key {
            rows: Is(Rows::Some),
            ..base(answer, format, Selection::TempWord, Stored::None)
        };
        t.push(cell(
            key,
            Answer::Placeholder(Renders::Selected),
            Events::NotRaised(&[]),
            Evidence::Pinned(TEMP),
        ));
    }
    let key = Key {
        rows: Is(Rows::Some),
        ..base(answer, Format::Excel, Selection::TempWord, Stored::None)
    };
    t.push(cell(
        key,
        Answer::FalseAfterRun(ErrorId::UnsupportedFormat),
        Events::NotRaised(&[]),
        Evidence::Pinned(TEMP),
    ));
}
