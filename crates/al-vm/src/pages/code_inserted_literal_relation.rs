//! The sorted page of the page-with-code shape with a TableRelation and the literal pair beside it (`literal_page` in
//! `coded_extra_shape_as`, al-runner issue 10024): which pages of that shape are measured, by their difference from the four
//! base pages of ListNewLineExtraCodeCodedSortedViewLiteralRelation.al (corpus pull request 1901, merged at b1b2cfab, not
//! pinned yet): LT NT8 Lines (:1676, the landing control Name carries the TableRelation), LT NT9 Lines (:2427, the later
//! control Value carries it), and the same two with the page properties, LT NH7 Lines (:298) and LT NH8 Lines (:1059).
//! Entry point: `Session::sorted_literal_relation_served`.
//!
//! The changes (`Change`) are measured one at a time on each of the four pages, in its six cells:
//! - ListNewLineExtraCodeCodedSortedViewLiteralRelationShapes.al (corpus pull request 1923, merged at 8a836467, not pinned
//!   yet; "1923" below): LT RF0 (:8840) on LT NT8, LT RG0 (:11153) on LT NT9, LT RM0 (:12897) on LT NH7, LT RN0 (:13567) on
//!   LT NH8, the table fields LT RH0 to LT RL0 (:14275-:16548);
//! - ListNewLineExtraCodeCodedSortedViewLiteralRelationLandingShapes.al (corpus pull request 1967, open; "1967"), LT WF0
//!   (:14004) to LT WL0 and LT WF0 B (:19501) on LT NT8;
//! - ListNewLineExtraCodeCodedSortedViewLiteralRelationLaterShapes.al (corpus pull request 1964, open; "1964"), LT TF0
//!   (:7990) to LT TJ0 and LT TF0 B (:12691) on LT NT9;
//! - ListNewLineExtraCodeCodedSortedViewLiteralRelationWideShapes.al (corpus pull request 1965, open; "1965"), LT UF0
//!   (:15981) to LT UL0 and LT UF0 B (:22754) on LT NH7;
//! - ListNewLineExtraCodeCodedSortedViewLiteralRelationWideLaterShapes.al (corpus pull request 1966, open; "1966"), LT VF0
//!   (:8405) to LT VL0 and LT VF0 B (:13744) on LT NH8.
//!
//! 1964 to 1967 are green on a local Business Central 29.1 container, 3 runs of 3, and run under the assumption
//! `list-new-line-extra-code-coded-literal-properties`. BC shows and saves each cell as its base cell of 1901; where a change
//! binds a control to another field, the readings follow that field.
//!
//! Two or more changes on one page are not measured (1923 :39, 1964 :30, 1965 :38, 1966 :31, 1967 :35) and keep main's way
//! (`measured_together`), except the sets the cells measure on LT NT8: the facts of
//! ListNewLineExtraCodeCodedSortedViewLiteralRelationCombined.al (corpus pull request 1909, open, LT NK9 :577 to LT NO9
//! :2806) and ListNewLineExtraCodeCodedSortedViewLiteralRelationSets.al (corpus pull request 1915, open, LT QB0 :2655 to
//! LT QE0 :20203) in every set, and 1923's pairs beside a Caption on Note (LT RF0, :2286-:3298) and its Sort No. control
//! beside the Info Caption (:2141). The neighbor
//! NewLine_SortedLiteralRelationCaptionOnMarkAndStyleExprOnName_KeepsMainsWay (tests/neighbors/10024-sorted-literal) puts
//! two measured changes on one page.

use super::code_inserted_coded::{PartsFit, PropertyKinds, global_type, lit, text_global, unconverted};
use super::*;

/// A field id from which on a table field is a system field (SystemId, SystemCreatedAt, ...).
const SYSTEM_FIELD: u32 = 2_000_000_000;

/// The field controls a page of 1901 or of its changes shows, by control name.
const COLUMNS: [&str; 12] = [
    "Name",
    "Note",
    "Mark",
    "Remark",
    "Value",
    "Shown",
    "Status",
    "Checked",
    "Kind",
    "NoteAgain",
    "KindAgain",
    "Sort No.",
];

/// The field controls of the four base pages that a single Caption is measured on (1923 :1706, :7974, :8264; 1964 :6680,
/// :6825, :7115, :7260, :7405; 1965 :14189, :14785, :15083; 1967 :12842; 1901 LT NM9, LT NP9, LT NQ9, LT NR9 :5266-:7492).
const CAPTIONED: [&str; 9] = [
    "Name", "Note", "Mark", "Remark", "Value", "Shown", "Status", "Checked", "Kind",
];

/// The field controls whose ApplicationArea is measured missing alone: Shown (1923 :6060, 1967 :7066, 1964 :3774, 1965 :7621,
/// 1966 :4113), Kind (:6204, :7354, :3919, :7919, :4266), Remark (:6924, :8794, :4644, :9409, :5031), Value (:7355, :9082,
/// :4933, :10003, :5336) and Name (:7068, 1964 :4789, 1965 :9707, 1966 :5184). On Note only beside a Caption on Note (1923
/// :2722, `measured_together`). A literal ApplicationArea other than All is not measured (1964 :30).
const AREA_FREE: [&str; 6] = ["Shown", "Kind", "Remark", "Value", "Name", "Note"];

/// The orders of the field controls, as on the later pages; the landing pages have no Checked control. `Mark=Name` is the
/// Mark control bound to the Name field. Each order with the line of its page in 1923 (LT RF0), 1967, 1964, 1965 and 1966.
const LAYOUTS: [(&str, &[&str]); 19] = [
    (
        "",
        &[
            "Name", "Note", "Mark", "Remark", "Value", "Shown", "Status", "Checked", "Kind",
        ],
    ),
    // Remark first: :3442, :1830, :1283, :2205, :1333.
    (
        "PN",
        &[
            "Remark", "Name", "Note", "Mark", "Value", "Shown", "Status", "Checked", "Kind",
        ],
    ),
    // Note and Remark before Name: :3586, :2118, 1923 LT RG0's page, :2503, :1486.
    (
        "PR",
        &[
            "Note", "Remark", "Name", "Mark", "Value", "Shown", "Status", "Checked", "Kind",
        ],
    ),
    // Shown before Value, with an OnValidate of its own: :3730, :2406, :1428, :2801, :1639.
    (
        "SC",
        &[
            "Name", "Note", "Mark", "Remark", "Shown", "Value", "Status", "Checked", "Kind",
        ],
    ),
    // Remark after Value: :3882, :2710, :1581, :3115, :1800.
    (
        "PV",
        &[
            "Name", "Note", "Mark", "Value", "Remark", "Shown", "Status", "Checked", "Kind",
        ],
    ),
    // Remark last: :4026, :2998, :1726, :3413, :1953.
    (
        "PL",
        &[
            "Name", "Note", "Mark", "Value", "Shown", "Status", "Checked", "Kind", "Remark",
        ],
    ),
    // Note before Name: :4170, :3286, :1871, :3711, :2106.
    (
        "BL",
        &[
            "Note", "Name", "Mark", "Remark", "Value", "Shown", "Status", "Checked", "Kind",
        ],
    ),
    // Note after Status: :4314, :3574, :2016, :4009, :2259.
    (
        "OP",
        &[
            "Name", "Mark", "Remark", "Value", "Shown", "Status", "Note", "Checked", "Kind",
        ],
    ),
    // A second control of Note: :4610, :4166, :2314, :4621, :2573.
    (
        "XP",
        &[
            "Name",
            "Note",
            "Mark",
            "Remark",
            "Value",
            "Shown",
            "Status",
            "NoteAgain=Note",
            "Checked",
            "Kind",
        ],
    ),
    // Kind after Value: :5051, :5048, :2758, :5533, :3041.
    (
        "KF",
        &[
            "Name", "Note", "Mark", "Remark", "Value", "Kind", "Shown", "Status", "Checked",
        ],
    ),
    // A second control of Kind: :5771, :6488, :3483, :7023, :3806.
    (
        "KX",
        &[
            "Name",
            "Note",
            "Mark",
            "Remark",
            "Value",
            "Shown",
            "Status",
            "Checked",
            "Kind",
            "KindAgain=Kind",
        ],
    ),
    // A Sort No. control with a Caption: :1122, :374, :404, :399, :406 (without the Caption `Change::SortBare`).
    (
        "FP",
        &[
            "Name", "Note", "Mark", "Remark", "Value", "Shown", "Status", "Sort No.", "Checked", "Kind",
        ],
    ),
    // The Status control on the Integer field Sort No.: :5195, :5336, :2903, :5831, :3194.
    (
        "IB",
        &[
            "Name",
            "Note",
            "Mark",
            "Remark",
            "Value",
            "Shown",
            "Status=Sort No.",
            "Checked",
            "Kind",
        ],
    ),
    // The Mark control on Name: :5339, :5624, :3048, :6129, :3347.
    (
        "VB",
        &[
            "Name",
            "Note",
            "Mark=Name",
            "Remark",
            "Value",
            "Shown",
            "Status",
            "Checked",
            "Kind",
        ],
    ),
    // The Mark control on Note: :5483, :5912, :3193, :6427, :3500.
    (
        "DB",
        &[
            "Name",
            "Note",
            "Mark=Note",
            "Remark",
            "Value",
            "Shown",
            "Status",
            "Checked",
            "Kind",
        ],
    ),
    // The Note and Shown controls swapped: :6348, :7642, :4064, :8217, :4419.
    (
        "SW",
        &[
            "Name",
            "Note=Shown",
            "Mark",
            "Remark",
            "Value",
            "Shown=Note",
            "Status",
            "Checked",
            "Kind",
        ],
    ),
    // The literal control on Note: :6492, :7930, :4209, :8515, :4572.
    (
        "LN",
        &[
            "Name",
            "Note",
            "Mark",
            "Remark=Note",
            "Value",
            "Shown",
            "Status",
            "Checked",
            "Kind",
        ],
    ),
    // The literal control on Sort No.: :6636, :8218, :4354, :8813, :4725.
    (
        "RS",
        &[
            "Name",
            "Note",
            "Mark",
            "Remark=Sort No.",
            "Value",
            "Shown",
            "Status",
            "Checked",
            "Kind",
        ],
    ),
    // The Value control on Mark: :6780, :8506, :4499, :9111, :4878 (on the later pages the related field then has no
    // OnValidate of its own, and `later_relation_exact` keeps main's way).
    (
        "VM",
        &[
            "Name",
            "Note",
            "Mark",
            "Remark",
            "Value=Mark",
            "Shown",
            "Status",
            "Checked",
            "Kind",
        ],
    ),
];

/// One change from a base page of 1901, measured alone on each of the four (the lines of its pages in 1923 LT RF0, 1967,
/// 1964, 1965 and 1966, in `LAYOUTS` and the constants above, or on the variant), or a difference no cell measures that
/// main's gate takes (`Change::measured` false).
#[derive(Clone, Copy, PartialEq, Eq, PartialOrd, Ord, Debug)]
enum Change {
    /// A literal Caption on a control of `CAPTIONED`.
    Caption(&'static str),
    /// A literal ToolTip on Note (1923 :1562, 1967 :1254, 1964 :847, 1965 :1309, 1966 :873), Kind (:8408, :11102, :5659,
    /// :12093, :6256), Value where it has none (1923 :8119, 1967 :10524, 1965 :11495, 1923 LT RG0) or the landing Name
    /// where it has none (1901 LT NG9 :4522).
    ToolTip(&'static str),
    /// No ApplicationArea on a control of `AREA_FREE`.
    NoArea(&'static str),
    /// An OnValidate of its own on Shown (1923 :4458, 1967 :3862, 1964 :2161, 1965 :4307, 1966 :2412) or Kind (:4755,
    /// :4456, :2460, :4921, :2727).
    OnValidate(&'static str),
    /// Editable = false on Note (1923 :5916, 1967 :6778, 1964 :3629, 1965 :7323, 1966 :3960).
    NoteReadOnly,
    /// No Editable = false on Kind (1923 :4907 and :13415, 1967 :4760, 1964 :2613, 1965 :5235, 1966 :2888).
    KindEditable,
    /// The page variable Kind a Text[10] (1923 :5627, 1967 :6200, 1964 :3338, 1965 :6725, 1966 :3653).
    KindBounded,
    /// A StyleExpr on the Name control: `Rec.Status`, the Text field (1967 :13130, 1964 :7550, 1966 :7941), the Text page
    /// variable Kind (1923 :12301, 1967 :11968, 1964 :6095, 1966 :6869), a Boolean (1967 :13420, 1964 :7696, 1965 :15381,
    /// 1966 :8095) or a Code[20] page variable (1967 :13712, 1964 :7843, 1965 :15681, 1966 :8250); on LT NH7 one of the
    /// variables in place of `Rec.Status`. StyleExpr on another type does not compile (AL0298, 1967 :40-:41).
    StyleExpr,
    /// Editable on the Value control as a Boolean page variable (1923 :13264, 1967 :12548, 1964 :6387, 1965 :13587) or as
    /// `Rec.Mark <> 'Never'` (1967 :12258, 1964 :6241, 1965 :13287, and in place of the variable on LT NH8 1923 LT RN0).
    ValueEditable,
    /// No Lookup and no ToolTip on the later control of LT NH8, which keeps its Editable variable (1923 LT RN0 Lines VL, :13264).
    ValueBare,
    /// An order of `LAYOUTS`.
    Layout(&'static str),
    /// The FP order with a Sort No. control without a Caption: only beside a Caption on the Info part page (1923 :2141).
    SortBare,
    /// Name, Value or Remark a Code[30]: Remark (1923 LT RH0 :14275 and 1967 LT WH0 on LT NT8, 1964 LT TH0, 1965 LT UH0,
    /// 1966 LT VH0), Value (1923 LT RJ0 :15287 and 1967 LT WJ0, LT TJ0, LT UJ0, LT VJ0), Name (1967 LT WL0, 1923 LT RL0
    /// :16548 on LT NT9, LT UL0, LT VL0).
    CodeField(&'static str),
    /// An OnValidate of its own on the table field Remark (1923 LT RI0 :14784, 1964 LT TI0, 1965 LT UI0, 1966 LT VI0, 1967
    /// LT WI0) or, on the landing pages, Value (1923 LT RK0 :15941 on LT NT8, 1965 LT UK0).
    FieldValidate(&'static str),
    /// A third action, ClearMark (1923 :7540, 1967 :9366, 1964 :5077, 1965 :10297, 1966 :5488).
    ThirdAction,
    /// A literal Caption on the MarkLine action (1923 :8696 and :11849, 1967 :11678, 1964 :5949, 1965 :12689, 1966 :6562).
    ActionCaption,
    /// No ApplicationArea on the ClearNote action (1923 :7832, 1967 :9950, 1964 :5371, 1965 :10901, 1966 :5798).
    ActionNoArea,
    /// No OnAction on the ClearNote action (1923 :7694, 1967 :9674, 1964 :5232, 1965 :10615, 1966 :5651).
    ActionNoTrigger,
    /// The actions in a group without properties (1923 :1267, 1967 :664, 1964 :550, 1965 :699, 1966 :560). A group with a
    /// Caption is the neighbor NewLine_SortedLiteralRelationActionGroupWithACaption_KeepsMainsWay.
    ActionGroup,
    /// A promoted actionref of MarkLine (1923 :1414 and :11999, 1967 :958, 1964 :698, 1965 :1003, 1966 :716).
    ActionRef,
    /// A literal Caption on the page of the part at this position: Info (1901 LT NF9 :3780, 1923 :12152, 1964 :6535, 1965
    /// :12989, 1966 :6716), Picture (1923 :1997 and :12600, 1967 :1542, 1964 :1138, 1965 :1907, 1966 :1180) or Usage (1923
    /// :8552 and :12749, 1967 :11390, 1964 :5804, 1965 :12391, 1966 :6409).
    PartCaption(usize),
    /// No ApplicationArea on the part control at this position. No cell measures it yet; BC shows the base cell's readings
    /// on the Info part, 3 runs of 3 on BC 29.1 (the neighbor app tests/neighbors/10024-sorted-literal,
    /// NewLine_SortedLiteralRelationPartWithoutApplicationArea_ShowsAndSavesTheRow).
    PartNoArea(usize),
    /// A Text table field of another length than 1901's (Text[30], Status and Checked Text[10]). No cell measures it yet;
    /// BC shows the base cell's readings with Remark a Text[50], 3 runs of 3 on BC 29.1 (tests/neighbors/10024-sorted-literal,
    /// NewLine_SortedLiteralRelationRemarkAText50_ShowsAndSavesTheRow).
    TextLength(&'static str),
    /// A table field with a property its field in 1901 does not declare (`field_properties_as_base`), such as an InitValue.
    /// No cell measures it.
    FieldProperty(&'static str),
    /// The page of the part at this position with other controls than 1901's (`part_controls_as_base`), such as a fourth
    /// field or a field bound to another field of Rec. No cell measures it.
    PartControls(usize),
    /// On LT NH8 the Value control's Editable a page variable other than 1901's, which is set true once at the top of
    /// OnOpenPage (`variable_set_true_on_open`): set false, set only in OnAfterGetRecord, cleared or passed by `var`. Main
    /// takes any page variable there, and the runtime refuses a call on the Value control while it is false (review of
    /// al-runner PR 10341, 2026-12-05 07:48Z; the neighbors of LT XE0 to LT XN0 and LT XQ0 to LT XS0). 1966 measures every
    /// change beside 1901's variable only (such as the Caption on Note, LT VF0 Lines NC, 1966 :7023), so beside one of them
    /// it keeps main's refusal (LT XS0 with a Caption on Note,
    /// NewLine_SortedLiteralRelationWideLaterVariableSetOnAfterGetRecordBesideACaptionOnNote_KeepsMainsWay); beside an
    /// action shape main takes (`Change::main_takes`) main serves it, and so does the gate.
    OtherEditableVariable,
    /// Actions main takes that no cell measures and that leave LT NT8 no landing page (`main_takes_actions`): such as a
    /// fourth action (LT YG0) or MarkLine without its OnAction (LT YH0). BC shows and saves the row, 3 runs of 3 on BC
    /// 29.1 (tests/neighbors/10024-sorted-literal/src/ActionNeighbors.al).
    OtherActions,
    /// Two actions that fill LT NT8's two action slots, each with ApplicationArea and OnAction only, but not as 1901's
    /// MarkLine then ClearNote with All: under other names, in the other order or with another ApplicationArea. Main
    /// compares only the property keys and trigger names of each slot
    /// (crates/al-vm/src/pages/code_inserted_coded.rs:713 and `fills_measured_shape` :1223 at main d73417e6fe), so the
    /// landing page stays and the facts of 1909 beside them are served. BC shows and saves the row, 3 runs of 3 on BC
    /// 29.1 (the neighbors of LT YJ0 and LT YK0, tests/neighbors/10024-sorted-literal/src/ActionNeighbors.al).
    RenamedActions,
}

/// Whether main's gate keeps LT NT8's landing page beside a change it takes without comparing it with 1901's pages.
#[derive(Clone, Copy, PartialEq, Eq)]
enum Landing {
    Keeps,
    Drops,
}

impl Change {
    /// Whether a cell measures the change alone on its base page. The others are served only where main serves them
    /// (`served_as_main`).
    fn measured(self) -> bool {
        match self {
            Change::Caption(_)
            | Change::ToolTip(_)
            | Change::NoArea(_)
            | Change::OnValidate(_)
            | Change::NoteReadOnly
            | Change::KindEditable
            | Change::KindBounded
            | Change::StyleExpr
            | Change::ValueEditable
            | Change::ValueBare
            | Change::Layout(_)
            | Change::SortBare
            | Change::CodeField(_)
            | Change::FieldValidate(_)
            | Change::ThirdAction
            | Change::ActionCaption
            | Change::ActionNoArea
            | Change::ActionNoTrigger
            | Change::ActionGroup
            | Change::ActionRef
            | Change::PartCaption(_) => true,
            Change::PartNoArea(_)
            | Change::TextLength(_)
            | Change::FieldProperty(_)
            | Change::PartControls(_)
            | Change::OtherEditableVariable
            | Change::OtherActions
            | Change::RenamedActions => false,
        }
    }

    /// Whether main's gate of the sorted literal relation pages takes the change on every base page without comparing it
    /// with 1901's pages, and whether LT NT8 keeps its landing page then; `None` for a change main compares and refuses.
    /// Main takes a Text field of any length, any property of a table field, any control of a part page, any page
    /// variable as the Editable of LT NH8's Value control, and any actions with ApplicationArea and OnAction only. It
    /// serves a page with one of them where it serves the page without it, except that a part without ApplicationArea
    /// and an action that changes the action slots (the third action, ClearNote without ApplicationArea or OnAction, and
    /// `Change::OtherActions`) take the landing page from LT NT8, and with it every fact of 1909
    /// (NewLine_SortedLiteralRelationPartWithoutApplicationAreaBesideACaptionOnMark_KeepsMainsWay,
    /// NewLine_SortedLiteralRelationThirdActionBesideACaptionOnMark_KeepsMainsWay). Beside each other they are served
    /// (NewLine_SortedLiteralRelationWideLaterVariableSetOnAfterGetRecordBesideAThirdAction_ShowsAndSavesTheRow).
    fn main_takes(self) -> Option<Landing> {
        match self {
            Change::TextLength(_)
            | Change::FieldProperty(_)
            | Change::PartControls(_)
            | Change::OtherEditableVariable
            | Change::RenamedActions => Some(Landing::Keeps),
            Change::PartNoArea(_)
            | Change::ThirdAction
            | Change::ActionNoArea
            | Change::ActionNoTrigger
            | Change::OtherActions => Some(Landing::Drops),
            Change::Caption(_)
            | Change::ToolTip(_)
            | Change::NoArea(_)
            | Change::OnValidate(_)
            | Change::NoteReadOnly
            | Change::KindEditable
            | Change::KindBounded
            | Change::StyleExpr
            | Change::ValueEditable
            | Change::ValueBare
            | Change::Layout(_)
            | Change::SortBare
            | Change::CodeField(_)
            | Change::FieldValidate(_)
            | Change::ActionCaption
            | Change::ActionGroup
            | Change::ActionRef
            | Change::PartCaption(_) => None,
        }
    }
}

/// The facts of 1909 and 1915, measured in every set on LT NT8: a Caption on Note, Mark, Shown or Status, the ToolTip on
/// Name and the Caption on the Info part page.
const SETS_1909: [Change; 6] = [
    Change::Caption("Note"),
    Change::Caption("Mark"),
    Change::Caption("Shown"),
    Change::Caption("Status"),
    Change::ToolTip("Name"),
    Change::PartCaption(0),
];

/// The changes 1923 measures beside a Caption on Note on LT NT8: a third action (:2286), ClearNote without its OnAction
/// (:2440), Note read-only (:2578) or without ApplicationArea (:2722), Kind editable (:2866), the Status control on Sort No.
/// (:3010), the Mark control on Name (:3154) and Kind a Text[10] (:3298).
const BESIDE_NOTE_CAPTION: [Change; 8] = [
    Change::ThirdAction,
    Change::ActionNoTrigger,
    Change::NoteReadOnly,
    Change::NoArea("Note"),
    Change::KindEditable,
    Change::Layout("IB"),
    Change::Layout("VB"),
    Change::KindBounded,
];

/// Which of the four base pages a page differs from.
#[derive(Clone, Copy)]
struct Base {
    /// The TableRelation on the landing control Name (LT NT8, LT NH7), or on the later control Value (LT NT9, LT NH8).
    landing: bool,
    /// The page properties (LT NH7, LT NH8).
    wide: bool,
}

impl Session {
    /// Whether host `st` (object `object`, page `page`, over `table`), a `literal_page` of `coded_extra_shape_as`, is one of
    /// the four base pages of 1901 or one of them with changes `measured_together` takes; `wide` when it carries the page
    /// properties. The relation of the related control, its table field and the triggers' code are the gate's
    /// (`coded_landing_related_field`, `later_relation_exact`); a page the cells do not measure keeps main's way.
    pub(super) fn sorted_literal_relation_served(
        &self,
        st: &St,
        engine: &crate::Engine,
        object: usize,
        page: &ir::Page,
        table: &al_data::TableDef,
        wide: bool,
    ) -> Result<bool, Signal> {
        let related: Vec<&ir::Control> = page
            .controls
            .iter()
            .filter(|c| c.prop("tablerelation").is_some())
            .collect();
        let landing = match related.as_slice() {
            [c] if name_is(&c.name, "Name") => true,
            [c] if name_is(&c.name, "Value") => false,
            _ => return Ok(false),
        };
        let base = Base { landing, wide };
        let mut changes = Vec::new();
        let shaped = table_changes(engine, table, landing, &mut changes)
            && field_changes(engine, object, page, table, base, &mut changes)
            && action_changes(page, &mut changes)
            && controls_in_main_order(page);
        if !(shaped && self.coded_extra_parts(st, PropertyKinds::Plain, PartsFit::PageCaption)?) {
            return Ok(false);
        }
        let parts = st.borrow().parts.clone();
        for (i, (idx, part)) in parts.iter().enumerate() {
            let part_object = part.borrow().object as usize;
            let properties = &engine.program.objects[part_object].properties;
            if properties.iter().any(|(k, _)| k.eq_ignore_ascii_case("Caption")) {
                changes.push(Change::PartCaption(i));
            }
            if page.controls[*idx].prop("applicationarea").is_none() {
                changes.push(Change::PartNoArea(i));
            }
            let part_table = self.table(&self.page_rec(part))?;
            if !part_controls_as_base(engine, part_object, &part_table, i) {
                changes.push(Change::PartControls(i));
            }
        }
        Ok(measured_together(changes, base))
    }
}

/// Whether the controls of `page` stand in an order main's gate takes on every base page: the repeater first
/// (`sorted_literal_slot_measured`, crates/al-vm/src/pages/code_inserted_coded.rs:1192 at main d73417e6fe), without
/// properties, then the field controls, then only parts and actions (:1192-1206; 1901's four pages,
/// ListNewLineExtraCodeCodedSortedViewLiteralRelation.al, LT NT8 Lines :1676-1775). Main's repeater rule is :251,
/// checked again by `slot_or_literal_prop` at :722 and :786; a page outside this order is not taken here (the gate's
/// `coded_page` is false), so main's refusal at CurrPage.Update stands. An action group stands with the actions here
/// though main refuses it (:1204-1206): `measured_action_changes` takes it only as the measured `Change::ActionGroup`.
/// A FactBoxes area before the Content area keeps main's way, alone or beside any change; BC shows and saves the row, 3
/// runs of 3 on BC 29.1 (tests/neighbors/10024-sorted-literal/src/AreaOrderNeighbors.al:166 and :426). An actions
/// section before the layout does not compile (AL0926).
fn controls_in_main_order(page: &ir::Page) -> bool {
    let rank = |c: &ir::Control| match c.kind {
        ir::ControlKind::Field => Some(1),
        ir::ControlKind::Part | ir::ControlKind::Action | ir::ControlKind::ActionGroup => Some(2),
        _ => None,
    };
    let [repeater, rest @ ..] = page.controls.as_slice() else {
        return false;
    };
    let ranks: Option<Vec<u8>> = rest.iter().map(rank).collect();
    repeater.kind == ir::ControlKind::Repeater
        && repeater.props.is_empty()
        && ranks.is_some_and(|r| r.windows(2).all(|w| w[0] <= w[1]))
}

/// The field controls of the three part pages of 1901, by position, each with the name of the field of Rec or the
/// unbounded Text variable of its page it shows, and the actions (LT NT8 Info :1558, Picture :1583, Usage :1615; the
/// same on the other three base pages, :180, :941, :2309).
const PART_CONTROLS: [&[(ir::ControlKind, &str)]; 3] = [
    &[
        (ir::ControlKind::Field, "Note"),
        (ir::ControlKind::Field, "Mark"),
        (ir::ControlKind::Field, "Info"),
    ],
    &[
        (ir::ControlKind::Field, "Value"),
        (ir::ControlKind::Action, "ClearValue"),
    ],
    &[(ir::ControlKind::Field, "Usage")],
];

/// Whether the page of part `i` (object `part_object`, over `table`) has the controls of `PART_CONTROLS`, in their order,
/// each field control bound to the field of Rec or the unbounded Text variable of its name. Their properties and
/// triggers are `coded_extra_parts`'.
fn part_controls_as_base(engine: &crate::Engine, part_object: usize, table: &al_data::TableDef, i: usize) -> bool {
    let object = &engine.program.objects[part_object];
    let Some(page) = object.page.as_ref() else {
        return false;
    };
    let Some(want) = PART_CONTROLS.get(i) else {
        return false;
    };
    page.controls.len() == want.len()
        && page.controls.iter().zip(*want).all(|(c, (kind, name))| {
            let bound = match (kind, &c.binding) {
                (ir::ControlKind::Field, ir::Binding::Field(f)) => {
                    table.fields.get(*f).is_some_and(|d| name_is(&d.name, name))
                }
                (ir::ControlKind::Field, ir::Binding::Var(g)) => {
                    text_global(&engine.program, part_object, *g)
                        && object.globals.get(*g).is_some_and(|g| name_is(&g.name, name))
                }
                (ir::ControlKind::Action, _) => true,
                _ => false,
            };
            c.kind == *kind && name_is(&c.name, name) && bound
        })
}

/// Whether `changes` are measured on one page of `base`: none, one alone, or a set of `SETS_1909`, a pair of
/// `BESIDE_NOTE_CAPTION` with the Caption on Note, or the Sort No. control without a Caption beside the Info Caption, all on
/// LT NT8. Note without ApplicationArea and the Sort No. control without a Caption are measured only in their pairs. A page
/// with a change no cell measures, or with a measured change main takes beside others, is also served where main serves it
/// (`served_as_main`).
fn measured_together(mut changes: Vec<Change>, base: Base) -> bool {
    changes.sort_unstable();
    let nt8 = base.landing && !base.wide;
    let in_1909 = |set: &[Change]| nt8 && set.iter().all(|c| SETS_1909.contains(c));
    let measured = changes.iter().all(|c| c.measured())
        && match changes.as_slice() {
            [] => true,
            [Change::NoArea("Note") | Change::SortBare] => false,
            [_] => true,
            [Change::Caption("Note"), other] | [other, Change::Caption("Note")]
                if BESIDE_NOTE_CAPTION.contains(other) =>
            {
                nt8
            }
            [Change::SortBare, Change::PartCaption(0)] => nt8,
            set => in_1909(set),
        };
    measured || served_as_main(&changes, in_1909)
}

/// Whether main serves a page with `changes`: when main takes every change (`Change::main_takes`), or the others are a set
/// of `SETS_1909` (`in_1909`) beside changes that all keep LT NT8's landing page.
fn served_as_main(changes: &[Change], in_1909: impl Fn(&[Change]) -> bool) -> bool {
    let keeps_landing = changes.iter().all(|c| c.main_takes() != Some(Landing::Drops));
    let rest: Vec<Change> = changes.iter().copied().filter(|c| c.main_takes().is_none()).collect();
    rest.is_empty() || (keeps_landing && in_1909(&rest))
}

/// Whether the name of a control or a field, quotes trimmed, is `want` in any case.
fn name_is(name: &str, want: &str) -> bool {
    name.trim().trim_matches('"').eq_ignore_ascii_case(want)
}

/// The column of `COLUMNS` named `name`.
fn column(name: &str) -> Option<&'static str> {
    COLUMNS.iter().copied().find(|c| name_is(name, c))
}

/// Whether `table` has the fields of the line table of 1901 (LT NT8 Line; the later pages' tables have Checked after Status,
/// LT NT9 Line), in their order, with their types and the OnValidate of its own on Name, and on Value on the later pages:
/// "Group Code" Code[10], "Entry No." Integer, Name, Note, Mark, Value, Shown, Status, Checked and Remark a Text (1901 has
/// Text[30], Status and Checked Text[10]: LT NT8 Line :1422-:1439, LT NH8 Line :819; another length adds
/// `Change::TextLength`), "Sort No." Integer; no TableRelation and no extension trigger on any field.
/// Another type is refused: Remark a Code[20] or a Decimal (NewLine_SortedLiteralRelationRemarkACode20_KeepsMainsWay,
/// NewLine_SortedLiteralRelationRemarkADecimal_KeepsMainsWay). Adds the measured changes of
/// Name, Value or Remark a Code[30] and of an OnValidate of its own on Remark, or on Value on the landing pages.
fn table_changes(engine: &crate::Engine, table: &al_data::TableDef, landing: bool, changes: &mut Vec<Change>) -> bool {
    let Some(declared) = engine.program.objects[table.object as usize].table.as_ref() else {
        return false;
    };
    let expected: Vec<&str> = [
        "Group Code",
        "Entry No.",
        "Name",
        "Note",
        "Mark",
        "Value",
        "Shown",
        "Status",
        "Checked",
    ]
    .into_iter()
    .filter(|n| !(landing && *n == "Checked"))
    .chain(["Sort No.", "Remark"])
    .collect();
    let fields: Vec<(usize, &al_data::FieldDef)> = table
        .fields
        .iter()
        .enumerate()
        .filter(|(_, d)| d.id < SYSTEM_FIELD)
        .collect();
    if fields.len() != expected.len() {
        return false;
    }
    fields.into_iter().zip(expected).all(|((f, d), name)| {
        let Some(field) = declared.fields.get(f) else {
            return false;
        };
        let typed = match (name, &d.ty) {
            ("Group Code", RtType::Code(Some(10))) => true,
            ("Entry No." | "Sort No.", RtType::Integer) => true,
            // A Text of another length is a change of its own (`Change::TextLength`).
            ("Name" | "Note" | "Mark" | "Value" | "Shown" | "Status" | "Checked" | "Remark", RtType::Text(len)) => {
                let measured_len = if matches!(name, "Status" | "Checked") { 10 } else { 30 };
                if *len != Some(measured_len) {
                    changes.push(Change::TextLength(name));
                }
                true
            }
            ("Name" | "Value" | "Remark", RtType::Code(Some(30))) => {
                changes.push(Change::CodeField(name));
                true
            }
            _ => false,
        };
        let validate = match (name, field.on_validate.is_some()) {
            ("Name", own) => own,
            ("Value", own) if !landing => own,
            ("Value" | "Remark", true) => {
                changes.push(Change::FieldValidate(name));
                true
            }
            (_, own) => !own,
        };
        if !field_properties_as_base(field, name) {
            changes.push(Change::FieldProperty(name));
        }
        name_is(&d.name, name)
            && typed
            && validate
            && !field.relation
            && field.ext_before_validate.is_empty()
            && field.ext_after_validate.is_empty()
    })
}

/// Whether table field `field`, named `name`, declares the properties of its field in 1901: AutoIncrement = true on
/// "Entry No.", none on the others (1901 :1423, LT NT8 Line).
fn field_properties_as_base(field: &ir::Field, name: &str) -> bool {
    match field.properties.as_slice() {
        [] => name != "Entry No.",
        [(k, v)] => {
            name == "Entry No." && k.eq_ignore_ascii_case("AutoIncrement") && v.trim().eq_ignore_ascii_case("true")
        }
        _ => false,
    }
}

/// Whether the field controls of `page` (object `object`, over `table`) stand in an order of `LAYOUTS` and carry the
/// properties and triggers of their `base` page, but for the changes they add to `changes`.
fn field_changes(
    engine: &crate::Engine,
    object: usize,
    page: &ir::Page,
    table: &al_data::TableDef,
    base: Base,
    changes: &mut Vec<Change>,
) -> bool {
    let globals = &engine.program.objects[object].globals;
    let mut order = Vec::new();
    let mut controls = Vec::new();
    for c in page.controls.iter().filter(|c| c.kind == ir::ControlKind::Field) {
        let bound = match c.binding {
            ir::Binding::Field(f) => table.fields.get(f).map(|d| d.name.as_str()),
            ir::Binding::Var(g) => globals.get(g).map(|g| g.name.as_str()),
            _ => None,
        };
        let (Some(col), Some(bound)) = (column(&c.name), bound) else {
            return false;
        };
        order.push(if name_is(bound, col) {
            col.to_string()
        } else {
            format!("{col}={bound}")
        });
        controls.push((col, c));
    }
    let Some(layout) = LAYOUTS.iter().find_map(|(code, cols)| {
        let cols = cols.iter().filter(|c| !(base.landing && **c == "Checked"));
        let same = cols.clone().count() == order.len() && cols.zip(&order).all(|(a, b)| a.eq_ignore_ascii_case(b));
        same.then_some(*code)
    }) else {
        return false;
    };
    // The Kind controls bind the page variable Kind: a Text, or a Text[10].
    for (col, c) in &controls {
        if let ir::Binding::Var(g) = c.binding {
            match (col, globals.get(g).map(|g| &g.ty)) {
                (&("Kind" | "KindAgain"), Some(RtType::Text(None))) => {}
                (&"Kind", Some(RtType::Text(Some(10)))) => changes.push(Change::KindBounded),
                (&"KindAgain", Some(RtType::Text(Some(10)))) => {}
                _ => return false,
            }
        } else if matches!(*col, "Kind" | "KindAgain") {
            return false;
        }
    }
    match layout {
        "" => {}
        "FP" => {
            let captioned = controls
                .iter()
                .any(|(col, c)| *col == "Sort No." && c.prop("caption").is_some());
            changes.push(if captioned {
                Change::Layout("FP")
            } else {
                Change::SortBare
            });
        }
        code => changes.push(Change::Layout(code)),
    }
    controls
        .iter()
        .all(|(col, c)| control_changes(engine, object, col, c, base, layout, changes))
}

/// Whether field control `c` of column `col` carries the properties and triggers of its `base` page in `layout`, but for
/// the changes it adds to `changes`: ApplicationArea = All on each, the TableRelation on the related control, Editable =
/// true and Style = None on Remark, Editable = false on Kind; on LT NH7 StyleExpr = Rec.Status and a ToolTip on Name, on
/// LT NH8 Editable a page variable, Lookup = false and a ToolTip on Value (1901 :298, :1059, :1676, :2427); an OnValidate
/// on Name and Value only, and on Shown in the SC order.
fn control_changes(
    engine: &crate::Engine,
    object: usize,
    col: &'static str,
    c: &ir::Control,
    base: Base,
    layout: &str,
    changes: &mut Vec<Change>,
) -> bool {
    let related = if base.landing { "Name" } else { "Value" };
    let styled = base.landing && base.wide && col == "Name";
    let later_wide = !base.landing && base.wide && col == "Value";
    let has = |k: &str| c.prop(k).is_some();
    let props = c.props.iter().all(|(k, v)| match k.as_str() {
        "applicationarea" => lit(v, "All"),
        "tablerelation" => col == related,
        "caption" if col == "Sort No." => matches!(v, ir::PropVal::Lit(_)),
        "caption" => {
            matches!(v, ir::PropVal::Lit(_)) && CAPTIONED.contains(&col) && push(changes, Change::Caption(col))
        }
        "tooltip" if styled || later_wide => matches!(v, ir::PropVal::Lit(_)),
        "tooltip" => {
            let measured = matches!(col, "Note" | "Kind") || col == "Value" || (col == "Name" && base.landing);
            matches!(v, ir::PropVal::Lit(_)) && measured && push(changes, Change::ToolTip(col))
        }
        "editable" => match col {
            "Remark" => lit(v, "true"),
            "Kind" | "KindAgain" => lit(v, "false"),
            "Note" => lit(v, "false") && push(changes, Change::NoteReadOnly),
            // On LT NH8 1901's variable, set true once in OnOpenPage, is the base; any other page variable is served
            // where main serves it (`Change::OtherEditableVariable`).
            "Value" if later_wide => {
                variable_set_true_on_open(engine, object, v)
                    || (Session::page_variable_of(engine, object, v).is_some()
                        && push(changes, Change::OtherEditableVariable))
                    || (mark_compared(engine, object, v) && push(changes, Change::ValueEditable))
            }
            "Value" => {
                (variable_set_true_on_open(engine, object, v) || mark_compared(engine, object, v))
                    && push(changes, Change::ValueEditable)
            }
            _ => false,
        },
        "style" => col == "Remark" && lit(v, "none"),
        "styleexpr" if col == "Name" => match style(engine, object, v) {
            Some(true) if styled => true,
            Some(_) => push(changes, Change::StyleExpr),
            None => false,
        },
        "lookup" => later_wide && lit(v, "false"),
        _ => false,
    });
    let area = has("applicationarea") || (AREA_FREE.contains(&col) && push(changes, Change::NoArea(col)));
    let kept = match col {
        "Remark" => has("editable") && has("style"),
        "Kind" => has("editable") || push(changes, Change::KindEditable),
        "KindAgain" => has("editable"),
        "Name" if styled => has("styleexpr") && has("tooltip"),
        "Value" if later_wide => {
            has("editable")
                && match (has("lookup"), has("tooltip")) {
                    (true, true) => true,
                    (false, false) => push(changes, Change::ValueBare),
                    _ => false,
                }
        }
        _ => true,
    };
    let names: Vec<&str> = c.triggers.iter().map(|(n, _)| n.as_str()).collect();
    let triggers = match (col, names.as_slice()) {
        ("Name" | "Value", ["onvalidate"]) => true,
        ("Name" | "Value", _) => false,
        ("Shown", ["onvalidate"]) if layout == "SC" => true,
        ("Shown", _) if layout == "SC" => false,
        ("Shown" | "Kind", ["onvalidate"]) => push(changes, Change::OnValidate(col)),
        (_, names) => names.is_empty(),
    };
    props && area && kept && triggers
}

/// Adds `change` to `changes`; true.
fn push(changes: &mut Vec<Change>, change: Change) -> bool {
    changes.push(change);
    true
}

/// Whether property value `v` of a control of object `object` is `exit` of a Boolean page variable (`page_variable_of`)
/// whose only write in the page's code is `:= true` at the top level of OnOpenPage with no `exit` before it, and that no
/// routine of the page clears with ClearAll or passes by `var`: the Value control's `Editable = ValueEditable` of LT NH8
/// (1901 :1095 and :1170) as a change of its own on the other three pages (corpus pull requests 1964, LT TF0 Lines VL :6387; 1965,
/// LT UF0 Lines VL :13587; 1967, LT WF0 Lines VL :12548; all open). On LT NT9
/// the variable set false (LT XY0), set true and then false again inside an if (LT XZ0), set true after an `exit`
/// (LT YA0), cleared by a ClearAll in another trigger (LT YB0) and passed by `var` to a procedure that sets it false
/// (LT YC0) keep main's refusal (EditableNeighbors.al). A page extension, which could clear or write the variable, never
/// reaches here: `coded_extra_shape_as` takes only a page without one.
fn variable_set_true_on_open(engine: &crate::Engine, object: usize, v: &ir::PropVal) -> bool {
    let Some(o) = engine.program.objects.get(object) else {
        return false;
    };
    let Some(g) = Session::page_variable_of(engine, object, v) else {
        return false;
    };
    let mut open = o
        .page
        .iter()
        .flat_map(|p| &p.triggers)
        .filter(|(n, _)| n == "onopenpage");
    let (Some(&(_, open)), None) = (open.next(), open.next()) else {
        return false;
    };
    let is_g = |p: &ir::Place| *p == ir::Place::Global(g);
    let set_true = |s: &ir::Stmt| {
        matches!(s, ir::Stmt::Assign(p, e)
            if is_g(p) && matches!(unconverted(e), ir::Expr::Const(ir::Const::Boolean(true))))
    };
    let Some(body) = o.routines.get(open).map(|r| r.body.stmts()) else {
        return false;
    };
    let Some(at) = body.iter().position(set_true) else {
        return false;
    };
    let (before, after) = (&body[..at], &body[at + 1..]);
    let open_ok = !super::has_exit(before) && crate::effects::stmts_keep_local(before, &is_g);
    let others_ok = o.routines.iter().enumerate().all(|(r, routine)| {
        let body = routine.body.stmts();
        let kept = if r == open {
            crate::effects::stmts_keep_local(after, &is_g)
        } else {
            crate::effects::stmts_keep_local(body, &is_g)
        };
        kept && !crate::effects::call_may_write_global(body, &is_g)
    });
    matches!(o.globals.get(g).map(|s| &s.ty), Some(RtType::Boolean)) && open_ok && others_ok
}

/// Whether property value `v` of a control of object `object` is `exit` of `Rec.Mark <> 'Never'`, the Value control's
/// compared Editable (1967 :12292, 1923 LT RN0 :13451). Another operator is the neighbor
/// NewLine_SortedLiteralRelationValueEditableEqualsComparison_KeepsMainsWay, another constant the neighbor
/// NewLine_SortedLiteralRelationValueEditableMarkNotAnotherConstant_KeepsMainsWay.
fn mark_compared(engine: &crate::Engine, object: usize, v: &ir::PropVal) -> bool {
    let Some(rec) = engine.program.objects.get(object).and_then(|o| o.rec_slot) else {
        return false;
    };
    let ir::PropVal::Routine(r) = v else {
        return false;
    };
    let Some(ir::Expr::Binary(ir::BinOp::Ne, a, b)) = Session::exit_expression(engine, object, *r) else {
        return false;
    };
    let field = match unconverted(a) {
        ir::Expr::Load(ir::Place::Field(base, f)) if **base == ir::Place::Global(rec) => Some(*f),
        ir::Expr::FieldOf(x, f) if **x == ir::Expr::Load(ir::Place::Global(rec)) => Some(*f),
        _ => None,
    };
    let mark = field.is_some_and(|f| {
        let o = &engine.program.objects[object];
        let table = match o.globals.get(rec).map(|g| &g.ty) {
            Some(RtType::Record(t, _)) => engine.tables.get(*t as usize).and_then(Option::as_ref),
            _ => None,
        };
        table
            .and_then(|t| t.fields.get(f))
            .is_some_and(|d| name_is(&d.name, "Mark") && matches!(d.ty, RtType::Text(_)))
    });
    mark && matches!(unconverted(b), ir::Expr::Const(ir::Const::Text(t)) if &**t == "Never")
}

/// For StyleExpr value `v` of the Name control of object `object`: `Some(true)` for `Rec.Status`, `Some(false)` for a
/// page variable of type Text, Code or Boolean (the only types StyleExpr compiles with, AL0298, 1967 :40-:41), `None` otherwise.
fn style(engine: &crate::Engine, object: usize, v: &ir::PropVal) -> Option<bool> {
    let ir::PropVal::Lit(text) = v else {
        return None;
    };
    let text = text.trim();
    if let Some(field) = text.strip_prefix("Rec.") {
        return name_is(field, "Status").then_some(true);
    }
    let o = engine.program.objects.get(object)?;
    matches!(
        global_type(&o.globals, text),
        Some(RtType::Text(_) | RtType::Code(_) | RtType::Boolean)
    )
    .then_some(false)
}

/// Whether the actions of `page` are those of the base pages, MarkLine and ClearNote with ApplicationArea = All and an
/// OnAction (1901 :1676), but for the measured changes they add to `changes`, or otherwise actions main takes, which add
/// `Change::RenamedActions` when they fill LT NT8's two action slots and `Change::OtherActions` when not.
fn action_changes(page: &ir::Page, changes: &mut Vec<Change>) -> bool {
    let mut measured = Vec::new();
    if measured_action_changes(page, &mut measured) {
        changes.extend(measured);
        return true;
    }
    if !main_takes_actions(page) {
        return false;
    }
    let actions: Vec<&ir::Control> = own_actions(page).map(|(_, c)| c).collect();
    let fills_slot = |c: &&ir::Control| {
        c.prop("applicationarea").is_some() && matches!(c.triggers.as_slice(), [(n, _)] if n == "onaction")
    };
    let slots = actions.len() == 2 && actions.iter().all(fills_slot);
    push(
        changes,
        if slots {
            Change::RenamedActions
        } else {
            Change::OtherActions
        },
    )
}

/// Whether the actions of `page` take a form main's gate takes on the sorted literal relation pages: no action group
/// and no actionref, and every action with no property but a literal ApplicationArea and no trigger but OnAction, of
/// any name and number. Main's action rule is crates/al-vm/src/pages/code_inserted_coded.rs:331 at main d73417e6fe,
/// checked again on these pages by `slot_or_literal_prop` (`sorted_bare_extras_measured` :722 and
/// `sorted_wide_literal_extras_measured` :786); main refuses an action group (:718, and `sorted_literal_slot_measured`
/// :1204-1206, after the Kind control) and an actionref (:718 and :782). A page outside this form is not taken here
/// (the gate's `coded_page` is false), so main's refusal at CurrPage.Update stands.
fn main_takes_actions(page: &ir::Page) -> bool {
    page.controls.iter().all(|c| match c.kind {
        ir::ControlKind::ActionGroup => false,
        ir::ControlKind::Action => {
            c.action_ref.is_none()
                && c.props
                    .iter()
                    .all(|(k, v)| k == "applicationarea" && matches!(v, ir::PropVal::Lit(_)))
                && c.triggers.iter().all(|(n, _)| n == "onaction")
        }
        _ => true,
    })
}

/// The actions of `page` that are no promoted actionref, with their positions among its controls.
fn own_actions(page: &ir::Page) -> impl Iterator<Item = (usize, &ir::Control)> {
    page.controls
        .iter()
        .enumerate()
        .filter(|(_, c)| c.kind == ir::ControlKind::Action && c.action_ref.is_none())
}

/// Whether the actions of `page` are those of the base pages but for the measured changes they add to `changes`.
fn measured_action_changes(page: &ir::Page, changes: &mut Vec<Change>) -> bool {
    let groups: Vec<(usize, &ir::Control)> = page
        .controls
        .iter()
        .enumerate()
        .filter(|(_, c)| c.kind == ir::ControlKind::ActionGroup)
        .collect();
    let actions: Vec<(usize, &ir::Control)> = own_actions(page).collect();
    let refs: Vec<&ir::Control> = page
        .controls
        .iter()
        .filter(|c| c.kind == ir::ControlKind::Action && c.action_ref.is_some())
        .collect();
    let names: Vec<&str> = actions.iter().map(|(_, c)| c.name.as_str()).collect();
    let third = match names.as_slice() {
        [a, b] => name_is(a, "MarkLine") && name_is(b, "ClearNote"),
        [a, b, x] => {
            name_is(a, "MarkLine")
                && name_is(b, "ClearNote")
                && name_is(x, "ClearMark")
                && push(changes, Change::ThirdAction)
        }
        _ => false,
    };
    let each = actions.iter().all(|(_, c)| {
        let clear_note = name_is(&c.name, "ClearNote");
        let props = c.props.iter().all(|(k, v)| match k.as_str() {
            "applicationarea" => lit(v, "All"),
            "caption" => {
                name_is(&c.name, "MarkLine") && matches!(v, ir::PropVal::Lit(_)) && push(changes, Change::ActionCaption)
            }
            _ => false,
        });
        let area = c.prop("applicationarea").is_some() || (clear_note && push(changes, Change::ActionNoArea));
        let trigger = match c.triggers.as_slice() {
            [(n, _)] => n == "onaction",
            [] => clear_note && push(changes, Change::ActionNoTrigger),
            _ => false,
        };
        props && area && trigger
    });
    let grouped = match groups.as_slice() {
        [] => true,
        [(g, group)] => {
            group.props.is_empty()
                && group.triggers.is_empty()
                && actions.iter().all(|(_, c)| c.parent == Some(*g))
                && push(changes, Change::ActionGroup)
        }
        _ => false,
    };
    let referred = match refs.as_slice() {
        [] => true,
        [r] => {
            let target = match r.action_ref {
                Some(ir::ActionRef::Target(t)) => page.controls.get(t),
                _ => None,
            };
            r.props.is_empty()
                && r.triggers.is_empty()
                && target.is_some_and(|t| name_is(&t.name, "MarkLine"))
                && push(changes, Change::ActionRef)
        }
        _ => false,
    };
    third && each && grouped && referred
}
