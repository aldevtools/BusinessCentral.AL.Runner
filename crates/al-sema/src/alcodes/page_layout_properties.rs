//! AL0124 for a property a member of a page's layout does not take (al-runner issue 10397): `Caption` in an `area`,
//! `ShowAsTree` on a field, `SubPageView` on a group. The AL compilers of BC 27, 28 and 29 give AL0124 at the property,
//! with its name as written, for every name of [`MEMBERS`] that the member's own list lacks, in every member of the
//! eleven kinds and in any letter case (corpus pull request 2009, must-not-compile 4700 to 4714); a name of the
//! member's own list is not judged. The page type and the area do not change the answer: 4715 puts a name the member
//! lacks on an area, a group, a repeater and a field of a page of each of the 19 page types and of one without
//! `PageType`, and 4765 on each of the other seven kinds there; 4760 puts one on each member kind the areas FactBoxes,
//! RoleCenter, Prompt and PromptOptions take, and 4761 on each kind they do not take, where alc gives the AL0124 alone
//! and none of AL0216, AL0217, AL0429, AL0812 and AL0817. The matrix cases set each name to a literal or an enum word.
//! 4772 (an area, a group, a usercontrol) and 4775 (the other eight kinds) set such names to expressions instead: a
//! page variable, a `Rec` field comparison, a name or a `Rec` field that does not exist, a negation, a procedure call
//! (the group four of them, the area five, every other kind all six, the repeater, cue group, fixed and grid, which
//! take the group's list, included); 4775 also sets names whose literal has a syntax of its own (SubPageView,
//! TableRelation, DrillDownPageId, DecimalPlaces, ...) on a group to a variable, a field, an unknown name, a comparison
//! or a call. alc gives the AL0124 alone there too: it does not read the value of a name the member does not take. Not
//! judged: [`NOT_JUDGED`], names no list has, the layout of a page extension or page customization, actions and request
//! pages (assumption `page-member-rules`), and nothing in an app in which member order finds an error (corpus pull
//! request 1992, 4389 and 4908; alcodes.rs `check_workspace_parts`). `InitValue` on a page field, a name no list has,
//! is AL0124 of `object_properties` in alcodes.rs (corpus 0315).
//! Two cells are pinned already: ApplicationArea on a group (corpus/tests/must-not-compile/cases/
//! 1091-group-applicationarea.al:23) and AccessByPermission on a group (2785-accessbypermission-group.al:17).

use super::{offset_of, property_not_in_context, push};
use crate::features::for_each_property;
use crate::workspace::{Diagnostic, ObjKind, Workspace};
use al_builtins::assumptions::Assumption;

/// The properties of a group, repeater, cue group, fixed and grid: the same list for each.
// behavior-coverage: validation-only begin
#[rustfmt::skip]
const GROUP: &[&str] = &[
    "AboutText", "AboutTextML", "AboutTitle", "AboutTitleML", "Caption", "CaptionML", "CuegroupLayout", "Description",
    "Editable", "Enabled", "FileUploadAction", "FileUploadRowAction", "FreezeColumn", "GridLayout", "IndentationColumn",
    "IndentationControls", "InstructionalText", "InstructionalTextML", "ObsoleteReason", "ObsoleteState", "ObsoleteTag",
    "ShowAsTree", "ShowCaption", "TreeInitialState", "Visible",
];

/// Per layout member keyword, the properties it takes: those of `docs/language-catalog.json` for its owner (`PageArea`,
/// `PageGroup`, ...). The probe measured only the other direction: every name of another list that a member's list
/// lacks gives AL0124 there; a name of the member's own list is not judged.
#[rustfmt::skip]
const MEMBERS: &[(&str, &str, &[&str])] = &[
    ("area", "PageArea", &["Description", "ObsoleteReason", "ObsoleteState", "ObsoleteTag"]),
    ("group", "PageGroup", GROUP),
    ("repeater", "PageRepeater", GROUP),
    ("cuegroup", "PageCueGroup", GROUP),
    ("fixed", "PageFixed", GROUP),
    ("grid", "PageGrid", GROUP),
    ("field", "PageField", &[
        "AboutText", "AboutTextML", "AboutTitle", "AboutTitleML", "AccessByPermission", "ApplicationArea", "AssistEdit",
        "AutoFormatExpression", "AutoFormatType", "BlankNumbers", "BlankZero", "Caption", "CaptionClass", "CaptionML",
        "CharAllowed", "ClosingDates", "ColumnSpan", "DateFormula", "DecimalPlaces", "Description", "DrillDown",
        "DrillDownPageId", "Editable", "Enabled", "ExtendedDatatype", "FileUploadAction", "HideValue", "Image", "Importance",
        "InstructionalText", "InstructionalTextML", "Lookup", "LookupPageId", "MaskType", "MaxValue", "MinValue", "MultiLine",
        "NavigationPageId", "NotBlank", "Numeric", "ODataEDMType", "ObsoleteReason", "ObsoleteState", "ObsoleteTag",
        "OptionCaption", "OptionCaptionML", "QuickEntry", "RowSpan", "ShowCaption", "ShowMandatory", "SignDisplacement",
        "Style", "StyleExpr", "TableRelation", "Title", "ToolTip", "ToolTipML", "ValuesAllowed", "Visible", "Width",
    ]),
    ("part", "PagePart", &[
        "AboutText", "AboutTextML", "AboutTitle", "AboutTitleML", "AccessByPermission", "ApplicationArea", "Caption",
        "CaptionML", "Description", "Editable", "Enabled", "EntityName", "EntitySetName", "FileUploadAction", "Multiplicity",
        "ObsoleteReason", "ObsoleteState", "ObsoleteTag", "Provider", "ShowFilter", "SubPageLink", "SubPageView", "ToolTip",
        "ToolTipML", "UpdatePropagation", "Visible",
    ]),
    ("systempart", "PageSystemPart", &[
        "AccessByPermission", "ApplicationArea", "Caption", "CaptionML", "Description", "Editable", "Enabled", "EntityName",
        "EntitySetName", "ObsoleteReason", "ObsoleteState", "ObsoleteTag", "Provider", "ShowFilter", "SubPageLink",
        "SubPageView", "ToolTip", "ToolTipML", "UpdatePropagation", "Visible",
    ]),
    ("label", "PageLabel", &[
        "ApplicationArea", "Caption", "CaptionClass", "CaptionML", "ColumnSpan", "Description", "Editable", "Enabled",
        "HideValue", "Importance", "MultiLine", "ObsoleteReason", "ObsoleteState", "ObsoleteTag", "RowSpan", "ShowCaption",
        "Style", "StyleExpr", "ToolTip", "ToolTipML", "Visible", "Width",
    ]),
    ("usercontrol", "PageUserControl", &["ApplicationArea", "ObsoleteReason", "ObsoleteState", "ObsoleteTag", "Visible"]),
];

/// Names of [`MEMBERS`] that are not judged: in some members alc fails to parse their value before it judges the name.
const NOT_JUDGED: &[&str] = &["FileUploadAction", "SubPageLink"];
// behavior-coverage: validation-only end

/// AL0124 for each property in the layout of page `oi` whose name one list of [`MEMBERS`] has and its member's list
/// lacks, in source order.
pub(super) fn check(ws: &Workspace, oi: usize, out: &mut Vec<Diagnostic>) {
    if ws.objects[oi].kind != ObjKind::Page {
        return;
    }
    let _rests_on = Assumption::PageMemberRules;
    let has = |list: &[&str], name: &str| list.iter().any(|n| n.eq_ignore_ascii_case(name));
    let file = ws.objects[oi].file;
    for_each_property(ws, oi, |ctx, p| {
        let Some(member) = ctx.strip_prefix("page/layout/") else {
            return;
        };
        let Some((.., takes)) = MEMBERS.iter().find(|(m, ..)| *m == member) else {
            return;
        };
        let name = p.name();
        let judged = !has(NOT_JUDGED, &name) && MEMBERS.iter().any(|(.., list)| has(list, &name));
        if judged && !has(takes, &name) {
            let message = property_not_in_context(&name);
            push(out, ws, file, offset_of(p.syntax()), "AL0124", message);
        }
    });
}

#[cfg(test)]
mod tests {
    use super::MEMBERS;

    /// Each list is the language catalog's for its owner, for every supported major.
    #[test]
    fn member_lists_match_the_language_catalog() {
        let catalog: serde_json::Value =
            serde_json::from_str(include_str!("../../../../docs/language-catalog.json")).unwrap();
        for (keyword, owner, list) in MEMBERS {
            let mut names: Vec<&str> = catalog["items"]
                .as_array()
                .unwrap()
                .iter()
                .filter(|i| i["area"] == "properties" && i["owner"] == *owner)
                .inspect(|i| assert_eq!(i["bc"], serde_json::json!([27, 28, 29]), "{owner} {}", i["name"]))
                .map(|i| i["name"].as_str().unwrap())
                .collect();
            names.sort_unstable();
            let mut ours = list.to_vec();
            ours.sort_unstable();
            assert_eq!(ours, names, "{keyword}");
        }
    }
}
