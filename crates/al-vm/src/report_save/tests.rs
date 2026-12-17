//! Checks of the table: rows that overlap nest, a row that answers before the run wins over every row it overlaps, the
//! lookup finds one row per vector, and the refusal names the facts.

use super::Format;
use super::cell::{Answer, Cell, Evidence, Renders};
use super::cells::CELLS;
use super::facts::*;
use super::lookup::{self, Before, overlap, reads, refines, refines_before_run};

/// Whether the row answers before the run: it answers without a run and reads no run fact.
fn is_before(c: &Cell) -> bool {
    c.answer.before_run() && !Fact::ALL.iter().any(|f| f.after_run() && reads(&c.key, *f))
}

#[test]
fn report_save_rows_that_overlap_nest() {
    for (i, a) in CELLS.iter().enumerate() {
        for b in &CELLS[i + 1..] {
            if overlap(&a.key, &b.key) {
                // A row that answers before the run answers first, whatever run fact the other reads (`before_run`).
                let nests = |x: &Cell, y: &Cell| {
                    refines(&x.key, &y.key) || (is_before(x) && refines_before_run(&x.key, &y.key))
                };
                assert!(
                    nests(a, b) || nests(b, a),
                    "rows overlap without nesting:\n{a:?}\n{b:?}"
                );
                assert!(a.key != b.key, "two rows with one key:\n{a:?}\n{b:?}");
            }
        }
    }
}

#[test]
fn report_save_a_row_answered_before_the_run_wins_over_every_row_it_overlaps() {
    let before = is_before;
    for a in CELLS.iter().filter(|c| before(c)) {
        // Between two rows that answer before the run the more specific one answers (`lookup::before_run`; the nesting check above).
        for b in CELLS
            .iter()
            .filter(|b| b.key != a.key && !before(b) && overlap(&a.key, &b.key))
        {
            assert!(
                refines_before_run(&a.key, &b.key),
                "a row that answers before the run is overlapped by a more specific row:\n{a:?}\n{b:?}"
            );
        }
    }
    // A row that answers after the run reads... every row that answers false, refuses or takes a policy without a run reads
    // no run fact, except the refusal of OnPostReport after a run with no row.
    for c in CELLS.iter().filter(|c| c.answer.before_run() && !before(c)) {
        assert!(matches!(c.answer, Answer::Refuse(_)), "{c:?}");
    }
}

#[test]
fn report_save_every_row_cites_its_evidence() {
    for c in CELLS.iter() {
        match c.evidence {
            Evidence::Pinned(p) | Evidence::Awaiting(_, p) | Evidence::Kept(p) => assert!(!p.is_empty(), "{c:?}"),
            Evidence::Policy(why) => assert!(!why.is_empty(), "{c:?}"),
        }
        assert!(
            !c.rgba
                || c.answer == Answer::Placeholder(Renders::Default)
                || c.answer == Answer::Placeholder(Renders::Selected)
        );
    }
}

fn base() -> Facts {
    Facts {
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
        record: Record::NotGiven,
        named: None,
        rows: None,
        dataset_rgba: None,
    }
}

#[test]
fn report_save_the_measured_html_of_a_word_layout_runs_and_takes_the_rgba_replace() {
    let f = base();
    assert!(matches!(lookup::before_run(&CELLS, &f), Before::Run(_)));
    let after = Facts {
        rows: Some(Rows::Some),
        named: Some(false),
        dataset_rgba: Some(false),
        ..f
    };
    let row = lookup::after_run(&CELLS, &after).expect("a row");
    assert_eq!(row.answer, Answer::Placeholder(Renders::Default));
    assert!(row.rgba);
    // Three data items: the save writes, the rgba replace is not measured on it.
    let three = Facts {
        data_items: DataItems::Other,
        ..after
    };
    assert!(!lookup::after_run(&CELLS, &three).expect("a row").rgba);
}

#[test]
fn report_save_a_miss_names_the_fact_no_row_has_and_the_nearest_rows() {
    // An Html save of a Word layout under a design-time selection: the selection value is never measured for Html.
    let f = Facts {
        selection: Selection::DesignTimeHeld,
        ..base()
    };
    let Before::Miss(miss) = lookup::before_run(&CELLS, &f) else {
        panic!("a miss")
    };
    let why = miss.reason("Report.SaveAs as Html of report \"X\"");
    assert!(
        why.contains("Never measured: layout selection = a design-time selection (measured: "),
        "{why}"
    );
    // A Word layout report with no dataset row and four data items: the rows with no dataset row all read the data items.
    let f = Facts {
        format: Format::Pdf,
        data_items: DataItems::Other,
        rows: Some(Rows::Zero),
        named: Some(false),
        dataset_rgba: Some(false),
        ..base()
    };
    let miss = lookup::after_run(&CELLS, &f).expect_err("a miss");
    let why = miss.reason("Report.SaveAs as Pdf of report \"X\"");
    assert!(
        why.contains(
            "Never measured: data items = another tree (measured: a tree whose top-level items all break as measured; \
             a tree whose top-level items are all empty as measured; a tree whose top-level items are all empty, by a Break and by an empty view; one; one top-level item with a tree below it; three top-level; two top-level)"
        ),
        "{why}"
    );
    // A `DefaultLayout = Word` report with OnPreReport saved as Pdf with no dataset row: each value is measured, not
    // together, so the nearest rows are named with the facts that differ and their corpus lines.
    let f = Facts {
        data_items: DataItems::One,
        decl: Decl::Legacy,
        triggers: Triggers::WithoutOnPost,
        ..f
    };
    let miss = lookup::after_run(&CELLS, &f).expect_err("a miss");
    let why = miss.reason("Report.SaveAs as Pdf of report \"X\"");
    assert!(why.contains("Nearest measured rows differ in: "), "{why}");
    assert!(
        why.contains(
            "report triggers without OnPostReport (row: none) [reports/html-email-body/RxLayoutSelectionTests.al:979]"
        ),
        "{why}"
    );
}

#[test]
fn report_save_a_save_the_table_knows_nothing_of_is_the_allow_lists() {
    // A layout of a kind no row has (custom) as Pdf: no row is about it.
    let f = Facts {
        kind: Kind::Other,
        format: Format::Pdf,
        listed: true,
        ..base()
    };
    assert!(matches!(lookup::before_run(&CELLS, &f), Before::Miss(_)));
    assert!(!lookup::knows(&CELLS, &f));
    // A Word layout as Pdf under an unknown selection: the table has rows about the save, so the allow-list does not apply.
    let f = Facts {
        kind: Kind::Word,
        selection: Selection::Unknown,
        ..f
    };
    assert!(matches!(lookup::before_run(&CELLS, &f), Before::Miss(_)));
    assert!(lookup::knows(&CELLS, &f));
}

#[test]
fn report_save_the_request_page_form_answers_only_after_a_run() {
    use super::cell::K;
    for c in CELLS.iter() {
        if matches!(c.key.answer, K::Is(AnswerForm::None) | K::Unread) {
            assert!(matches!(c.answer, Answer::Placeholder(_)), "{c:?}");
        }
    }
}

#[test]
fn report_save_the_kept_rows_that_answer_without_a_flag_are_these_seven() {
    // Round 1 keeps main's unflagged answers as `Evidence::Kept` rows (ADR-040 amendment 2026-11-13, "State after round
    // 1"). A new row of this kind fails here; it moves to an assumption entry that cites the step-1 probe instead.
    use super::cell::K::{self, Is, Unread};
    type Row = (K<Kind>, K<Layout>, K<Format>, K<Selection>, Answer);
    let mut got: Vec<Row> = CELLS
        .iter()
        .filter(|c| matches!(c.evidence, Evidence::Kept(_)))
        .filter(|c| !matches!(c.answer, Answer::Refuse(_) | Answer::Placeholder(_)))
        .map(|c| (c.key.kind, c.key.layout, c.key.format, c.key.selection, c.answer))
        .collect();
    let unsupported = Answer::False(super::cell::ErrorId::UnsupportedFormat);
    let mut want = vec![
        (
            Is(Kind::Word),
            Unread,
            Is(Format::Excel),
            Is(Selection::SameKind),
            unsupported,
        ),
        (
            Is(Kind::Excel),
            Unread,
            Is(Format::Pdf),
            Is(Selection::SameKind),
            unsupported,
        ),
        (
            Is(Kind::Excel),
            Unread,
            Is(Format::Pdf),
            Is(Selection::OtherKind),
            unsupported,
        ),
        (
            Is(Kind::Excel),
            Unread,
            Is(Format::Word),
            Is(Selection::SameKind),
            unsupported,
        ),
        (
            Is(Kind::Excel),
            Unread,
            Is(Format::Word),
            Is(Selection::OtherKind),
            unsupported,
        ),
        (
            Is(Kind::Excel),
            Is(Layout::NotRdlc),
            Is(Format::Html),
            Is(Selection::SameKind),
            unsupported,
        ),
        (
            Unread,
            Is(Layout::Rdlc),
            Is(Format::Html),
            Is(Selection::SameKind),
            unsupported,
        ),
    ];
    let order = |v: &mut Vec<Row>| v.sort_by_key(|r| format!("{r:?}"));
    order(&mut got);
    order(&mut want);
    assert_eq!(got, want);
}

#[test]
fn report_save_every_fact_of_the_vector_is_in_fact_all() {
    // The destructuring lists every field of `Facts`: a new field does not compile until it is paired with its `Fact` here,
    // and a `Fact` missing from `ALL` is never compared by the lookup.
    let Facts {
        format: _,
        target: _,
        call: _,
        answer: _,
        kind: _,
        layout: _,
        decl: _,
        declares: _,
        file: _,
        processing_only: _,
        data_items: _,
        extensions: _,
        triggers: _,
        sole_layout: _,
        own_layout: _,
        init_triggers: _,
        custom: _,
        company_build: _,
        listed: _,
        selection: _,
        stored: _,
        record: _,
        named: _,
        rows: _,
        dataset_rgba: _,
    } = base();
    let fields = [
        Fact::Format,
        Fact::Target,
        Fact::Call,
        Fact::Answer,
        Fact::Kind,
        Fact::Layout,
        Fact::Decl,
        Fact::Declares,
        Fact::File,
        Fact::ProcessingOnly,
        Fact::DataItems,
        Fact::Extensions,
        Fact::Triggers,
        Fact::SoleLayout,
        Fact::OwnLayout,
        Fact::InitTriggers,
        Fact::Custom,
        Fact::CompanyBuild,
        Fact::Listed,
        Fact::Selection,
        Fact::Stored,
        Fact::Record,
        Fact::Named,
        Fact::Rows,
        Fact::DatasetRgba,
    ];
    assert_eq!(fields.len(), Fact::ALL.len());
    for f in fields {
        assert!(Fact::ALL.contains(&f), "{f:?} is not in Fact::ALL");
    }
    for (i, f) in Fact::ALL.iter().enumerate() {
        assert_eq!(*f as usize, i, "Fact::ALL lists {f:?} out of the enum's order");
    }
}

/// The stored selection rows hold only the calls the pin makes (corpus:"RX Layout Selection Tests"/TrySave, corpus:"RX Layout Selection Tests"/TrySaveWithRecord): `Report.SaveAs` by number
/// with no request parameters, a RecordRef only for the RDLC (built-in) row (corpus:"RX Layout Selection Tests"/StoredRdlcCompany_WithRecord_HtmlPdfXml, corpus:"RX Layout Selection Tests"/StoredRdlcCompany_WithRecord_WordExcel), and for the Custom Layout row a
/// report that declares an RDLC layout (`fact_selection`, report 80020 at corpus:"RX Layout Selection Tests"/StoredCustomLayoutUnknownCode_HtmlPdf, corpus:"RX Layout Selection Tests"/StoredCustomLayoutUnknownCode_WordExcel). Another call misses.
#[test]
fn report_save_a_stored_row_holds_only_the_pinned_call() {
    let rdlc = Facts {
        format: Format::Pdf,
        selection: Selection::OtherKind,
        stored: Stored::RdlcBuiltin,
        ..base()
    };
    let custom = Facts {
        format: Format::Pdf,
        selection: Selection::Unknown,
        stored: Stored::CustomUnknownCode,
        ..base()
    };
    assert!(matches!(lookup::before_run(&CELLS, &rdlc), Before::Run(_)));
    let with_ref = Facts {
        call: Call::StaticRecordRef,
        ..rdlc
    };
    assert!(matches!(lookup::before_run(&CELLS, &with_ref), Before::Run(_)));
    assert!(matches!(lookup::before_run(&CELLS, &custom), Before::Answer(_)));
    // Another call under the RDLC row refuses once the run wrote rows, where the rows of the other kind answer.
    let other = Facts {
        call: Call::Other,
        rows: Some(Rows::Some),
        named: Some(true),
        dataset_rgba: Some(false),
        ..rdlc
    };
    assert!(matches!(
        lookup::after_run(&CELLS, &other).map(|c| c.answer),
        Ok(Answer::Refuse(_))
    ));
    for f in [
        Facts {
            call: Call::Other,
            ..custom
        },
        Facts {
            call: Call::StaticRecordRef,
            ..custom
        },
    ] {
        assert!(matches!(lookup::before_run(&CELLS, &f), Before::Miss(_)), "{f:?}");
    }
}

/// Two or three top-level data items and no dataset row (corpus pull request 1508, reports/saveas-empty-items/): a Word layout
/// answers false with `ReportResultEmpty` as Pdf, Word and Html, an RDLC layout of two items true as Pdf and Word; each marks
/// the assumption. The statement form is held only for Pdf of two items (al-runner issue 8668's repro).
#[test]
fn report_save_top_level_items_with_no_row_answer_as_the_probe_measured() {
    use al_builtins::assumptions::Assumption;
    let after = |format, kind, data_items, answer| Facts {
        format,
        kind,
        layout: if kind == Kind::Rdlc {
            Layout::Rdlc
        } else {
            Layout::NotRdlc
        },
        data_items,
        answer,
        rows: Some(Rows::Zero),
        named: Some(false),
        dataset_rgba: Some(false),
        ..base()
    };
    let answer = |f: &Facts| lookup::after_run(&CELLS, f).map(|c| (c.answer, c.evidence.marks()));
    let marks = Some(Assumption::ReportSaveTopLevelItemsNoRow);
    for items in [DataItems::TwoTopLevel, DataItems::ThreeTopLevel] {
        for format in [Format::Pdf, Format::Word, Format::Html] {
            for form in [AnswerForm::Used, AnswerForm::Statement] {
                let f = after(format, Kind::Word, items, form);
                assert!(matches!(lookup::before_run(&CELLS, &f), Before::Run(_)), "{f:?}");
                assert_eq!(answer(&f).ok(), Some((Answer::Empty, marks)), "{f:?}");
            }
        }
    }
    for format in [Format::Pdf, Format::Word] {
        let f = after(format, Kind::Rdlc, DataItems::TwoTopLevel, AnswerForm::Used);
        assert_eq!(answer(&f).ok(), Some((Answer::TrueNothing, marks)), "{f:?}");
    }
    // Neighbors: each misses (a refusal) or keeps main's row, never the new rows.
    for f in [
        after(Format::Excel, Kind::Word, DataItems::TwoTopLevel, AnswerForm::Statement),
        after(Format::Pdf, Kind::Excel, DataItems::TwoTopLevel, AnswerForm::Statement),
        after(Format::Pdf, Kind::Word, DataItems::Other, AnswerForm::Used),
        Facts {
            triggers: Triggers::WithoutOnPost,
            ..after(Format::Pdf, Kind::Word, DataItems::TwoTopLevel, AnswerForm::Used)
        },
        Facts {
            decl: Decl::Legacy,
            ..after(Format::Pdf, Kind::Word, DataItems::TwoTopLevel, AnswerForm::Used)
        },
        Facts {
            extensions: Extensions::OneAddingColumns,
            ..after(Format::Pdf, Kind::Word, DataItems::TwoTopLevel, AnswerForm::Used)
        },
        Facts {
            call: Call::StaticRecordRef,
            ..after(Format::Pdf, Kind::Word, DataItems::TwoTopLevel, AnswerForm::Used)
        },
        Facts {
            call: Call::Other,
            ..after(Format::Pdf, Kind::Word, DataItems::TwoTopLevel, AnswerForm::Used)
        },
        Facts {
            target: Target::File,
            ..after(Format::Pdf, Kind::Word, DataItems::TwoTopLevel, AnswerForm::Used)
        },
        Facts {
            named: Some(true),
            ..after(Format::Pdf, Kind::Word, DataItems::TwoTopLevel, AnswerForm::Used)
        },
        after(Format::Pdf, Kind::Rdlc, DataItems::ThreeTopLevel, AnswerForm::Used),
        after(Format::Pdf, Kind::Rdlc, DataItems::TwoTopLevel, AnswerForm::Statement),
    ] {
        assert!(answer(&f).map_or(true, |(_, m)| m != marks), "{f:?}");
    }
}

/// Nested items whose top-level item yields no row, no dataset row (corpus pull request 1717, reports/layouts-word-render/
/// WrSaveAsNestedNoRows.al:203-334, :459-615): a Word layout as Pdf answers false with `ReportResultEmpty` in both forms and
/// marks the assumption. One fact changed each keeps main's answer: a miss, or a row of another assumption.
#[test]
fn report_save_nested_items_whose_top_item_is_empty_answer_as_the_probe_measured() {
    use al_builtins::assumptions::Assumption;
    let after = |data_items, answer| Facts {
        format: Format::Pdf,
        data_items,
        answer,
        rows: Some(Rows::Zero),
        named: Some(false),
        dataset_rgba: Some(false),
        ..base()
    };
    let answer = |f: &Facts| lookup::after_run(&CELLS, f).map(|c| (c.answer, c.evidence.marks()));
    let marks = Some(Assumption::ReportSaveNestedItemsTopEmpty);
    // The empty-parent value applies only to a run that wrote no dataset row: a run with rows keeps main's value, so the
    // Html render of a nested tree keeps the rgba column of its row (al-runner PR 9737 review).
    let tree = Some(DataItems::TreeTopsEmpty);
    let pre = Facts {
        data_items: DataItems::ParentAndChild,
        named: Some(false),
        dataset_rgba: Some(false),
        ..base()
    };
    let with_rows = pre.with_rows(Rows::Some, tree);
    assert_eq!(with_rows.data_items, DataItems::ParentAndChild);
    assert!(lookup::after_run(&CELLS, &with_rows).expect("a row").rgba);
    assert_eq!(pre.with_rows(Rows::Zero, tree).data_items, DataItems::TreeTopsEmpty);
    assert_eq!(pre.with_rows(Rows::Zero, None).data_items, DataItems::ParentAndChild);
    let two = after(DataItems::TreeTopsEmpty, AnswerForm::Used);
    // Pdf for every way the parent yields no row; Word and Html only for the parent that breaks (corpus pull request 1717,
    // the cells of "RPT SaveNest No Rows Fmt Tests" and "RPT SaveNest Three Fmt Tests").
    let breaks = [DataItems::TreeTopsBreak];
    let empties = [DataItems::TreeTopsEmpty];
    // Every way the top-level items yield no row, as Pdf, Word and Html (corpus pull request 2013, WrSaveAsMixedTops.al:2259-2616).
    for items in breaks
        .into_iter()
        .chain(empties)
        .chain([DataItems::TreeTopsBreakAndView])
    {
        for format in [Format::Pdf, Format::Word, Format::Html] {
            for form in [AnswerForm::Used, AnswerForm::Statement] {
                let f = Facts {
                    format,
                    ..after(items, form)
                };
                assert!(matches!(lookup::before_run(&CELLS, &f), Before::Run(_)), "{f:?}");
                assert_eq!(answer(&f).ok(), Some((Answer::Empty, marks)), "{f:?}");
            }
        }
    }
    for items in breaks {
        // Excel answers before the run (main's answer); Xml never reaches the table.
        let f = Facts {
            format: Format::Excel,
            ..after(items, AnswerForm::Used)
        };
        assert!(answer(&f).map_or(true, |(_, m)| m != marks), "{f:?}");
    }
    // An RDLC copy of the two-level tree whose parent breaks answers true and writes nothing, as Pdf and as Word, in both forms
    // (al-runner issues 9798 and 10378; corpus pull requests 1717 "RPT SaveNest Rdlc Tests" and 1991 "RPT SaveBr Rdlc Tests"; the
    // tree is not a shape). Html of RDLC and the empty view or table with RDLC are not measured: none answers with these rows.
    let rdlc = |items, format, form| Facts {
        kind: Kind::Rdlc,
        layout: Layout::Rdlc,
        format,
        ..after(items, form)
    };
    for format in [Format::Pdf, Format::Word] {
        for form in [AnswerForm::Used, AnswerForm::Statement] {
            let f = rdlc(DataItems::TreeTopsBreak, format, form);
            assert!(matches!(lookup::before_run(&CELLS, &f), Before::Run(_)), "{f:?}");
            assert_eq!(answer(&f).ok(), Some((Answer::TrueNothing, marks)), "{f:?}");
        }
    }
    // A Break and a view empty top-level item with an RDLC layout (corpus pull request 2013, WrSaveAsMixedTops.al:2870-2983).
    for format in [Format::Pdf, Format::Word] {
        for form in [AnswerForm::Used, AnswerForm::Statement] {
            let f = rdlc(DataItems::TreeTopsBreakAndView, format, form);
            assert_eq!(answer(&f).ok(), Some((Answer::TrueNothing, marks)), "{f:?}");
        }
    }
    for f in [
        rdlc(DataItems::TreeTopsEmpty, Format::Pdf, AnswerForm::Used),
        rdlc(DataItems::TreeTopsBreakAndView, Format::Html, AnswerForm::Used),
        rdlc(DataItems::TreeTopsBreak, Format::Html, AnswerForm::Used),
        rdlc(DataItems::TreeTopsBreak, Format::Excel, AnswerForm::Used),
    ] {
        assert!(answer(&f).map_or(true, |(_, m)| m != marks), "{f:?}");
    }
    // With a row (not reachable for these reports, whose top item always breaks) the Pdf placeholder of main.
    let with_row = Facts {
        rows: Some(Rows::Some),
        ..two
    };
    assert_eq!(
        answer(&with_row).ok().map(|a| a.0),
        Some(Answer::Placeholder(Renders::Default))
    );
    for f in [
        after(DataItems::ParentAndChild, AnswerForm::Used),
        after(DataItems::ParentAndChild, AnswerForm::Statement),
        after(DataItems::Other, AnswerForm::Used),
        Facts {
            format: Format::Excel,
            ..two
        },
        Facts {
            kind: Kind::Rdlc,
            layout: Layout::Rdlc,
            ..two
        },
        Facts {
            triggers: Triggers::WithoutOnPost,
            ..two
        },
        Facts {
            decl: Decl::Legacy,
            ..two
        },
        Facts {
            extensions: Extensions::OneAddingColumns,
            ..two
        },
        Facts {
            call: Call::Other,
            ..two
        },
        Facts {
            call: Call::StaticRecordRef,
            ..two
        },
        Facts {
            target: Target::File,
            ..two
        },
        Facts {
            init_triggers: true,
            ..two
        },
        Facts {
            sole_layout: false,
            ..two
        },
        Facts {
            selection: Selection::SameKind,
            ..two
        },
        Facts {
            named: Some(true),
            ..two
        },
    ] {
        assert!(answer(&f).map_or(true, |(_, m)| m != marks), "{f:?}");
    }
}

/// An allow-listed report with an Excel layout saved as Pdf or Word in the statement form keeps main's refusal, whatever else
/// it declares: the table's measured statement row reads `listed` false (corpus pull request 1579), and a miss of a save the
/// table knows nothing about would be discarded (`save_before_run`).
#[test]
fn report_save_an_allow_listed_excel_statement_keeps_the_refusal() {
    for format in [Format::Pdf, Format::Word] {
        for (sole_layout, init_triggers) in [(true, false), (false, false), (true, true)] {
            let f = Facts {
                format,
                answer: AnswerForm::Statement,
                kind: Kind::Excel,
                listed: true,
                sole_layout,
                init_triggers,
                ..base()
            };
            let Before::Answer(row) = lookup::before_run(&CELLS, &f) else {
                panic!("a row for {f:?}")
            };
            assert!(matches!(row.answer, Answer::Refuse(_)), "{row:?}");
        }
    }
}

/// The measured Excel statement row needs one layout and no init triggers; each other value misses (a refusal).
#[test]
fn report_save_the_excel_statement_row_reads_one_layout_and_no_init_triggers() {
    let measured = Facts {
        format: Format::Pdf,
        answer: AnswerForm::Statement,
        kind: Kind::Excel,
        ..base()
    };
    let Before::Answer(row) = lookup::before_run(&CELLS, &measured) else {
        panic!("the measured row")
    };
    assert_eq!(row.answer, Answer::False(super::cell::ErrorId::UnsupportedFormat));
    for f in [
        Facts {
            sole_layout: false,
            ..measured
        },
        Facts {
            init_triggers: true,
            ..measured
        },
    ] {
        assert!(matches!(lookup::before_run(&CELLS, &f), Before::Miss(_)), "{f:?}");
    }
}

/// No layout of its own and one report extension that only adds a Word layout (corpus pull request 1579,
/// SaveAsTriggerErrors.al:764-842): Pdf and Word answer ReportNoLayout in both forms; Html and another extension miss.
#[test]
fn report_save_an_extensions_word_layout_is_not_the_default() {
    let measured = |format, answer| Facts {
        format,
        answer,
        kind: Kind::Other,
        decl: Decl::Legacy,
        extensions: Extensions::OneAddingWordLayout,
        own_layout: false,
        sole_layout: false,
        triggers: Triggers::OnPost,
        ..base()
    };
    for format in [Format::Pdf, Format::Word] {
        for answer in [AnswerForm::Used, AnswerForm::Statement] {
            let Before::Answer(row) = lookup::before_run(&CELLS, &measured(format, answer)) else {
                panic!("the measured row")
            };
            assert_eq!(row.answer, Answer::False(super::cell::ErrorId::NoLayout));
        }
    }
    for f in [
        measured(Format::Html, AnswerForm::Used),
        Facts {
            extensions: Extensions::Other,
            ..measured(Format::Pdf, AnswerForm::Used)
        },
        Facts {
            init_triggers: true,
            ..measured(Format::Pdf, AnswerForm::Used)
        },
        Facts {
            own_layout: true,
            ..measured(Format::Pdf, AnswerForm::Used)
        },
    ] {
        assert!(matches!(lookup::before_run(&CELLS, &f), Before::Miss(_)), "{f:?}");
    }
}

/// The processing-only rows read "no layout of its own" (corpus:report:"LT PnH SaveAsPO" and "SAE Processing Rpt" declare none): a
/// processing-only report with a layout property or a layout section misses (a refusal).
#[test]
fn report_save_a_processing_only_report_with_a_layout_of_its_own_misses() {
    for (format, answer) in [
        (Format::Word, AnswerForm::Used),
        (Format::Excel, AnswerForm::Used),
        (Format::Html, AnswerForm::Used),
        (Format::Word, AnswerForm::Statement),
    ] {
        let none = Facts {
            format,
            answer,
            kind: Kind::Other,
            decl: Decl::Legacy,
            processing_only: true,
            own_layout: false,
            sole_layout: false,
            ..base()
        };
        let Before::Answer(row) = lookup::before_run(&CELLS, &none) else {
            panic!("the measured row for {none:?}")
        };
        assert_eq!(row.answer, Answer::Dataset);
        let with_layout = Facts {
            own_layout: true,
            ..none
        };
        assert!(
            matches!(lookup::before_run(&CELLS, &with_layout), Before::Miss(_)),
            "{with_layout:?}"
        );
    }
}

/// The Html hash cells keep main's eligibility: the facts the trigger-error cells added (`own_layout`, `sole_layout`,
/// `init_triggers`, corpus pull request 1579) are not read there. A Word report with an empty OnInitReport, or with a
/// second layout, renders real Html as on main (review of the merge train, issue 8486).
#[test]
fn report_save_the_html_hash_cell_does_not_read_the_trigger_error_facts() {
    use super::html_cell::{HTML_HASH_CELL, is_hash_cell};
    assert!(is_hash_cell(&HTML_HASH_CELL));
    for (own_layout, sole_layout, init_triggers) in [(true, true, true), (true, false, false), (false, false, true)] {
        let f = Facts {
            own_layout,
            sole_layout,
            init_triggers,
            ..HTML_HASH_CELL
        };
        assert!(is_hash_cell(&f), "{f:?}");
    }
    let other = Facts {
        triggers: Triggers::WithoutOnPost,
        ..HTML_HASH_CELL
    };
    assert!(!is_hash_cell(&other));
}

/// The rows of a RecordRef (`cells_record`, corpus pull request 2328): a table no data item reads answers false before the run for the
/// answer used only; the statement keeps main's raise at the RecordRef (`Session::report_set_view`).
#[test]
fn report_save_a_recordref_of_a_table_no_item_reads_answers_false_for_the_answer_used_only() {
    let fan = Facts {
        call: Call::StaticRecordRef,
        decl: Decl::Legacy,
        data_items: DataItems::OneTopTree,
        record: Record::NoItem,
        ..base()
    };
    let answer = |f: &Facts| match lookup::before_run(&CELLS, f) {
        Before::Answer(c) => Some(c.answer),
        _ => None,
    };
    assert_eq!(
        answer(&fan),
        Some(super::cell::Answer::False(super::cell::ErrorId::NoDataItem))
    );
    let statement = Facts {
        answer: AnswerForm::Statement,
        ..fan
    };
    assert_eq!(answer(&statement), None);
    let read = Facts {
        record: Record::ReadByItem,
        ..fan
    };
    assert_eq!(answer(&read), None);
}
