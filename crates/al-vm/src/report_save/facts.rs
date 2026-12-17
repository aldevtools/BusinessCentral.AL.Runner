//! The fact vector of a rendering save (ADR-040 amendment 2026-11-13, part 1, point 1). Each fact is a closed enum; one owner
//! file computes each group: the call (`mod.rs`, `save_facts`), the report (`fact_report`), the layout selection (`fact_selection`) and
//! the run (`fact_run`). No other code computes a fact. `describe` gives the words a refusal uses.

use super::Format;

/// Where the save writes.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) enum Target {
    Stream,
    File,
}

/// How AL code called the save (`call_fact`).
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) enum Call {
    /// `Report.SaveAs(Id, '', Format, Target)`: the report by number, empty request parameters, no RecordRef.
    StaticPlain,
    /// The same with a RecordRef as the fifth argument.
    StaticRecordRef,
    /// `Rep.SaveAs('', Format, Stream, RecordRef)` on a report variable: no request parameters, a RecordRef.
    VariableRecordRef,
    /// Request parameters, a report variable with no RecordRef, or a test request page.
    Other,
}

/// How the caller takes the answer.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) enum AnswerForm {
    /// `if Report.SaveAs(..)`, `Ok := ..`: false comes back with the last error.
    Used,
    /// A statement: an error is raised.
    Statement,
    /// `TestRequestPage.SaveAsPdf` and `SaveAsExcel`, which have no answer.
    None,
}

/// `ir::Report::default_layout_kind`.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) enum Kind {
    Rdlc,
    Word,
    Excel,
    /// `custom`, or a kind that cannot be told.
    Other,
}

/// `ir::Report::layout` is `ReportLayout::Rdlc`.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) enum Layout {
    Rdlc,
    NotRdlc,
}

/// How the default layout is named.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) enum Decl {
    /// `DefaultRenderingLayout` names it.
    Rendering,
    /// `DefaultLayout` with `WordLayout`/`RDLCLayout`, or only one layout.
    Legacy,
}

/// Which layouts the report declares, as the cells tell them apart.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) enum Declares {
    /// Exactly a `WordLayout` and an `RDLCLayout` property, no `ExcelLayout` property and no rendering section
    /// (corpus:report:"RXD Decl Word", report 80040).
    WordAndRdlcProperties,
    Other,
}

/// `ir::Report::layout_file_missing`.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) enum LayoutFile {
    Present,
    Missing,
}

#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) enum DataItems {
    One,
    /// A top-level item and one item inside it.
    ParentAndChild,
    /// A tree (any number of top-level items, chains or branches, any depth) where every top-level item
    /// calls `CurrReport.Break()` in OnPreDataItem and no item runs AL code; only after a run that wrote no dataset row
    /// (`Facts::with_rows`, `fact_report::tops_empty_at_once`; corpus pull request 1717, reports/layouts-word-render/
    /// WrSaveAsNestedNoRows.al, report 91741 :55-87; corpus pull request 1991, WrSaveAsBranchNoRows.al, reports 91981, 91985, 91987, 91990 and 91994).
    TreeTopsBreak,
    /// The same where every top-level item's view matches no row or its table of the app holds none (reports 91821 :353-380 and
    /// 91822 :382-408, 91823 :410-442; corpus pull request 2013, WrSaveAsMixedTops.al:403-:693, :1868-:2092).
    TreeTopsEmpty,
    /// The same where the top-level items yield no row in more than one way, one of them calling `CurrReport.Break()` and one reading
    /// Integer through a view that matches no row (any count and order, with or without items below; corpus pull request 2013,
    /// reports/layouts-word-render/WrSaveAsMixedTops.al, reports 92515, 92516, 92532-92535, 92543, 92546, 92547).
    TreeTopsBreakAndView,
    /// Exactly two items, both top-level (corpus pull request 1508, reports/saveas-empty-items/SaeFixtures.al, report 75460).
    TwoTopLevel,
    /// Exactly three items, all top-level (the same file, report 75461).
    ThreeTopLevel,
    /// One top-level item with two or more items below it, in any depth and branching (`fact_report::one_top_tree`; corpus pull
    /// request 1952, reports/html-email-body/RxTreeFixtures.al, reports 80048-80057: fans of 2 and 7, a chain of 3, a middle
    /// item with 2 and with 7 items below it) and the trees with item triggers, variable columns and other links of review
    /// round 1 (corpus pull request 2328).
    OneTopTree,
    Other,
}

#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) enum Extensions {
    None,
    /// Exactly one, which only adds columns (no trigger, data item, label or `modify`).
    OneAddingColumns,
    /// Exactly one, which only adds one layout of Type Word in its `rendering` section (no column, trigger, data item, label
    /// or `modify`), to a report with no layout of its own (`ReportLayout::None`: no DefaultRenderingLayout, no DefaultLayout,
    /// no layout property, no layout section) whose data items have a column.
    OneAddingWordLayout,
    /// Exactly one, which adds columns and an OnPreReport of its own (no OnPostReport, data item, label or `modify`).
    OneAddingColumnsAndOnPreReport,
    Other,
}

/// The report triggers OnInitReport, OnPreReport, OnPostReport and OnPreRendering the report declares.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) enum Triggers {
    None,
    /// At least one, not OnPostReport.
    WithoutOnPost,
    OnPost,
}

/// Which layout selection BC follows, from the answers of Base Application's ReportManagement to the layout events
/// (`fact_selection`).
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) enum Selection {
    /// No Report Layout Selection row of the company, no Tenant Report Layout Selection row, no design-time selection.
    None,
    /// Only rows that select a built-in layout of the default layout's kind.
    SameKind,
    /// A row selects the built-in RDLC or Word layout of the other kind, which the report declares.
    OtherKind,
    /// A row selects anything else.
    Unknown,
    /// "Design-time Report Selection" holds a selection outside the shape `TempWord` resolves.
    DesignTimeHeld,
    /// SelectReportLayoutCode named one user-defined Word layout of the report (ADR-040 amendment 2026-11-12, A7); BC then
    /// raises no SelectedBuiltinLayoutType, so no row of the company is read.
    TempWord,
}

/// The stored Report Layout Selection row the probe measured (`fact_selection::stored`).
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) enum Stored {
    None,
    /// The one row of the report is the company's, Type "RDLC (built-in)", an empty code; the report declares an RDLC layout.
    RdlcBuiltin,
    /// The same row, and the report declares no RDLC layout (corpus pull request 2328, RXRvwRaiseTests.al:194-246: the layout the
    /// row names is not there).
    RdlcBuiltinUndeclared,
    /// The one row of the report is the company's, Type "Custom Layout", a code that names no layout.
    CustomUnknownCode,
}

/// Whether a data item of the report reads the table of the RecordRef the call hands the save (`reports::report_table_reader`, the
/// one resolver `report_set_view` shares): corpus pull request 2328, reports/datatypes/report/saveas/RXRvwRaiseTests.al.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) enum Record {
    /// The call hands no RecordRef.
    NotGiven,
    /// A data item of the report, or one a report extension adds, reads the RecordRef's table.
    ReadByItem,
    /// No data item of the report and none a report extension adds reads the RecordRef's table.
    NoItem,
    /// The same, and a Report Layout Selection row of the report belongs to another company or has an empty Company Name
    /// (`fact_selection::other_company_row`): BC reads only the company's row, and answers this as `NoItem` (corpus pull request
    /// 2328, RXRvwRaiseTests.Codeunit.al:924-1269).
    NoItemOtherCompanyRow,
}

/// The RecordRef a call hands the save: its `Record` fact and its table (the text of `ReportNoDataItem` names it).
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) struct SaveRecord {
    pub fact: Record,
    pub table: u32,
}

impl SaveRecord {
    /// The call hands no RecordRef.
    pub(crate) const NONE: SaveRecord = SaveRecord {
        fact: Record::NotGiven,
        table: 0,
    };
}

#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) enum Rows {
    Zero,
    Some,
}

/// The facts of one save. The run facts (`rows`, `dataset_rgba`, `named`) are `None` before the run.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) struct Facts {
    pub format: Format,
    pub target: Target,
    pub call: Call,
    pub answer: AnswerForm,
    pub kind: Kind,
    pub layout: Layout,
    pub decl: Decl,
    pub declares: Declares,
    pub file: LayoutFile,
    pub processing_only: bool,
    pub data_items: DataItems,
    pub extensions: Extensions,
    pub triggers: Triggers,
    /// The report declares a layout of its own: `ir::Report::layout` is not `ReportLayout::None` (a DefaultRenderingLayout, a
    /// DefaultLayout, a layout property or a layout section; `fact_report`).
    pub own_layout: bool,
    /// The report declares exactly one layout, in its `rendering` section, and no layout property, and no report extension
    /// adds a layout (`fact_report`).
    pub sole_layout: bool,
    /// The report declares OnInitReport, or its request page declares a trigger, has a trigger a reportextension adds, or is
    /// extended (`fact_report`).
    pub init_triggers: bool,
    /// A layout of Type Custom renders (the dataset goes to the merger; `policy`).
    pub custom: bool,
    /// Microsoft's DemoTool builds the company (`policy`).
    pub company_build: bool,
    /// The report is on the ADR-040 allow-list (`Session::output_is_ignored`).
    pub listed: bool,
    pub selection: Selection,
    pub stored: Stored,
    /// Whether a data item reads the RecordRef's table (`Record`).
    pub record: Record,
    /// A row of Report Layout Selection (any company) or Tenant Report Layout Selection names the report; read again after
    /// the run.
    pub named: Option<bool>,
    pub rows: Option<Rows>,
    /// The dataset Xml holds the text `rgba(`.
    pub dataset_rgba: Option<bool>,
}

/// The name of each fact, in the order a refusal lists them.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) enum Fact {
    Format,
    Target,
    Call,
    Answer,
    Kind,
    Layout,
    Decl,
    Declares,
    File,
    ProcessingOnly,
    DataItems,
    Extensions,
    Triggers,
    OwnLayout,
    SoleLayout,
    InitTriggers,
    Custom,
    CompanyBuild,
    Listed,
    Selection,
    Stored,
    Record,
    Named,
    Rows,
    DatasetRgba,
}

impl Fact {
    pub(crate) const ALL: [Fact; 25] = [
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
        Fact::OwnLayout,
        Fact::SoleLayout,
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

    /// Whether the fact is known only after the run.
    pub(crate) fn after_run(self) -> bool {
        matches!(self, Fact::Named | Fact::Rows | Fact::DatasetRgba)
    }

    pub(crate) fn name(self) -> &'static str {
        match self {
            Fact::Format => "format",
            Fact::Target => "target",
            Fact::Call => "call",
            Fact::Answer => "answer",
            Fact::Kind => "default layout",
            Fact::Layout => "layout kind",
            Fact::Decl => "declared by",
            Fact::Declares => "declared layouts",
            Fact::File => "layout file",
            Fact::ProcessingOnly => "processing only",
            Fact::DataItems => "data items",
            Fact::Extensions => "report extensions",
            Fact::Triggers => "report triggers",
            Fact::Custom => "custom layout",
            Fact::CompanyBuild => "company build",
            Fact::OwnLayout => "a layout of its own",
            Fact::SoleLayout => "one layout only",
            Fact::InitTriggers => "OnInitReport, request page triggers or an extended request page",
            Fact::Listed => "allow-listed",
            Fact::Selection => "layout selection",
            Fact::Stored => "stored selection row",
            Fact::Record => "a data item reads the RecordRef's table",
            Fact::Named => "a selection row names the report",
            Fact::Rows => "dataset rows",
            Fact::DatasetRgba => "dataset holds rgba(",
        }
    }
}

fn yes_no(b: bool) -> &'static str {
    if b { "yes" } else { "no" }
}

/// The value of a fact as words; `None` for a run fact not known yet.
pub(crate) trait Describe {
    fn describe(&self) -> &'static str;
}

macro_rules! describe {
    ($t:ty { $($v:path => $s:literal),* $(,)? }) => {
        impl Describe for $t {
            fn describe(&self) -> &'static str {
                match self { $($v => $s),* }
            }
        }
    };
}

describe!(Format { Format::Pdf => "Pdf", Format::Word => "Word", Format::Excel => "Excel", Format::Html => "Html" });
describe!(Target { Target::Stream => "a stream", Target::File => "a file" });
describe!(Call {
    Call::StaticPlain => "Report.SaveAs by number, no request parameters",
    Call::StaticRecordRef => "Report.SaveAs by number, no request parameters, a RecordRef",
    Call::VariableRecordRef => "Report.SaveAs on a report variable, no request parameters, a RecordRef",
    Call::Other => "another call",
});
describe!(AnswerForm { AnswerForm::Used => "used", AnswerForm::Statement => "a statement", AnswerForm::None => "none (request page)" });
describe!(Kind { Kind::Rdlc => "RDLC", Kind::Word => "Word", Kind::Excel => "Excel", Kind::Other => "another kind" });
describe!(Layout { Layout::Rdlc => "RDLC", Layout::NotRdlc => "not RDLC" });
describe!(Decl { Decl::Rendering => "DefaultRenderingLayout", Decl::Legacy => "DefaultLayout or a single layout" });
describe!(Declares {
    Declares::WordAndRdlcProperties => "WordLayout and RDLCLayout properties",
    Declares::Other => "another declaration",
});
describe!(LayoutFile { LayoutFile::Present => "present", LayoutFile::Missing => "missing" });
describe!(DataItems {
    DataItems::One => "one",
    DataItems::ParentAndChild => "one inside one",
    DataItems::TreeTopsBreak => "a tree whose top-level items all break as measured",
    DataItems::TreeTopsEmpty => "a tree whose top-level items are all empty as measured",
    DataItems::TreeTopsBreakAndView => "a tree whose top-level items are all empty, by a Break and by an empty view",
    DataItems::TwoTopLevel => "two top-level",
    DataItems::ThreeTopLevel => "three top-level",
    DataItems::OneTopTree => "one top-level item with a tree below it",
    DataItems::Other => "another tree",
});
describe!(Extensions {
    Extensions::None => "none",
    Extensions::OneAddingColumns => "one adding columns",
    Extensions::OneAddingWordLayout => "one adding a Word layout to a report with no layout of its own",
    Extensions::OneAddingColumnsAndOnPreReport => "one adding columns and an OnPreReport",
    Extensions::Other => "another set",
});
describe!(Triggers { Triggers::None => "none", Triggers::WithoutOnPost => "without OnPostReport", Triggers::OnPost => "with OnPostReport" });
describe!(Selection {
    Selection::None => "no Report Layout Selection or Tenant Report Layout Selection row",
    Selection::SameKind => "a Report Layout Selection or Tenant Report Layout Selection row of a built-in layout of the default kind",
    Selection::OtherKind => "a Report Layout Selection or Tenant Report Layout Selection row of the built-in layout of the other kind",
    Selection::Unknown => "another Report Layout Selection or Tenant Report Layout Selection row",
    Selection::DesignTimeHeld => "a design-time selection",
    Selection::TempWord => "a temporary selection of a user-defined Word layout",
});
describe!(Stored {
    Stored::None => "none",
    Stored::RdlcBuiltin => "the company's RDLC (built-in) row",
    Stored::RdlcBuiltinUndeclared => "the company's RDLC (built-in) row, and the report declares no RDLC layout",
    Stored::CustomUnknownCode => "the company's Custom Layout row with an unknown code",
});
describe!(Record {
    Record::NotGiven => "no RecordRef",
    Record::ReadByItem => "a RecordRef of a table a data item reads",
    Record::NoItem => "a RecordRef of a table no data item reads",
    Record::NoItemOtherCompanyRow => "a RecordRef of a table no data item reads, and a layout row of another company",
});
describe!(Rows { Rows::Zero => "none", Rows::Some => "some" });
impl Describe for bool {
    fn describe(&self) -> &'static str {
        yes_no(*self)
    }
}
impl<T: Describe> Describe for Option<T> {
    fn describe(&self) -> &'static str {
        self.as_ref().map_or("not known before the run", Describe::describe)
    }
}

impl Facts {
    /// The facts with the run's `rows`. A run that wrote no dataset row of a report whose nested tree has an empty-parent
    /// value (`empty_tree`, `fact_report::ReportFacts::empty_tree`) takes that value; a run that wrote rows keeps
    /// `data_items` (main's value), so the rows read with it, such as the rgba column of the Html renders, keep their answer.
    pub(crate) fn with_rows(self, rows: Rows, empty_tree: Option<DataItems>) -> Facts {
        let data_items = match (rows, empty_tree) {
            (Rows::Zero, Some(tree)) => tree,
            _ => self.data_items,
        };
        Facts {
            rows: Some(rows),
            data_items,
            ..self
        }
    }

    /// The value of `fact` as words.
    pub(crate) fn describe(&self, fact: Fact) -> &'static str {
        match fact {
            Fact::Format => self.format.describe(),
            Fact::Target => self.target.describe(),
            Fact::Call => self.call.describe(),
            Fact::Answer => self.answer.describe(),
            Fact::Kind => self.kind.describe(),
            Fact::Layout => self.layout.describe(),
            Fact::Decl => self.decl.describe(),
            Fact::Declares => self.declares.describe(),
            Fact::File => self.file.describe(),
            Fact::ProcessingOnly => self.processing_only.describe(),
            Fact::DataItems => self.data_items.describe(),
            Fact::Extensions => self.extensions.describe(),
            Fact::Triggers => self.triggers.describe(),
            Fact::OwnLayout => self.own_layout.describe(),
            Fact::SoleLayout => self.sole_layout.describe(),
            Fact::InitTriggers => self.init_triggers.describe(),
            Fact::Custom => self.custom.describe(),
            Fact::CompanyBuild => self.company_build.describe(),
            Fact::Listed => self.listed.describe(),
            Fact::Selection => self.selection.describe(),
            Fact::Stored => self.stored.describe(),
            Fact::Record => self.record.describe(),
            Fact::Named => self.named.describe(),
            Fact::Rows => self.rows.describe(),
            Fact::DatasetRgba => self.dataset_rgba.describe(),
        }
    }
}
