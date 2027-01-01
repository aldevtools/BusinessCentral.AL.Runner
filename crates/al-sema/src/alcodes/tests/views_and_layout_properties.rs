//! al-runner issues 10397, 10398 and 10399: AL0124 for a property a page layout member does not take, AL0577 for a view
//! layout without `SharedLayout = false` and AL0537 for views on a page that is not a List (the cases of corpus pull
//! request 2009 that assumption `page-member-rules` lists). The cases pin which shapes are refused; these tests pin
//! where the diagnostic is and the shapes the checks leave alone because no case measured them.

use super::*;
use crate::workspace::AppKind::{self, Dependency, Workspace as InWorkspace};

const TABLE: &str = "table 50000 T { fields { field(1; No; Code[20]) { } } keys { key(PK; No) { } } }";

/// The apps of the List pages of another app that 4770 (the System Application), 4773 (the Base Application) and 4774
/// (cross-app fixture A, not Microsoft's) measure. alc reads every other app as a dependency; the must-not-compile check
/// (al-test-cli `mnc.rs` `compile`) loads 4774's fixture A from source into the workspace, so a page of another app of the
/// same workspace is judged the same.
const OTHER_APPS: [(&str, AppKind); 4] = [
    (al_ir::SYSTEM_APPLICATION_APP_ID, Dependency),
    (al_ir::BASE_APPLICATION_APP_ID, Dependency),
    ("dep", Dependency),
    ("other", InWorkspace),
];

/// `(code, the source text at the diagnostic, up to the next blank or '=')` of `src` next to [`TABLE`], for `code`.
fn at(src: &str, code: &str) -> Vec<(String, String)> {
    let ws = load(&[TABLE, src]);
    check_workspace(&ws)
        .into_iter()
        .filter(|d| d.code == code)
        .map(|d| {
            let word: String = src[d.offset..]
                .chars()
                .take_while(|c| !c.is_whitespace() && *c != '=')
                .collect();
            (d.code.to_string(), word)
        })
        .collect()
}

fn page(page_type: &str, layout: &str, views: &str) -> String {
    format!(
        "page 50001 P {{ PageType = {page_type}; SourceTable = T; layout {{ area(Content) {{ {layout} repeater(R) {{ field(No; Rec.No) {{ }} }} }} }} {views} }}"
    )
}

#[test]
fn al0124_is_at_the_property_with_its_name_as_written() {
    let src = page("List", "caption = 'x';", "");
    assert_eq!(at(&src, "AL0124"), vec![("AL0124".to_string(), "caption".to_string())]);
    let ws = load(&[TABLE, &src]);
    let messages: Vec<String> = check_workspace(&ws)
        .into_iter()
        .filter(|d| d.code == "AL0124")
        .map(|d| d.message)
        .collect();
    assert_eq!(
        messages,
        vec![
            "The property 'caption' cannot be used in this context. Verify the property is available for the current object type."
                .to_string()
        ]
    );
}

#[test]
fn al0124_is_not_judged_for_unmeasured_names_and_places() {
    // FileUploadAction and SubPageLink: alc stops at their value in some members; a name no member list has.
    assert!(
        at(
            &page(
                "List",
                "SubPageLink = No = field(No); FileUploadAction = X; Frobnicate = 1;",
                ""
            ),
            "AL0124"
        )
        .is_empty()
    );
    // An actions area, a page extension's layout and a request page.
    let actions = "page 50001 P { actions { area(Processing) { Caption = 'x'; ShowAsTree = true; } } }";
    assert!(at(actions, "AL0124").is_empty());
    let ext =
        "pageextension 50002 E extends P { layout { addlast(Content) { field(X; Rec.No) { ShowAsTree = true; } } } }";
    assert!(at(&format!("{}\n{ext}", page("List", "", "")), "AL0124").is_empty());
    let report = "report 50003 R { requestpage { layout { area(Content) { Caption = 'x'; } } } }";
    assert!(at(report, "AL0124").is_empty());
}

#[test]
fn al0537_is_at_the_views_keyword_and_al0577_at_the_layout_keyword() {
    let views = "views { view(V1) { layout { modify(No) { Visible = false; } } } }";
    assert_eq!(
        at(&page("Card", "", views), "AL0537"),
        vec![("AL0537".to_string(), "views".to_string())]
    );
    assert_eq!(
        at(&page("Card", "", views), "AL0577"),
        vec![("AL0577".to_string(), "layout".to_string())]
    );
}

#[test]
fn extensions_and_customizations_of_a_card_page_get_al0537_and_their_view_layouts_al0577() {
    // Case 4768: AL0537 at the `views` and AL0577 at the added view's `layout` of an extension and a customization.
    let card = page("Card", "", "");
    let view = "view(E1) { layout { modify(No) { Visible = false; } } }";
    for object in [
        format!("pageextension 50002 E extends P {{ views {{ addlast {{ {view} }} }} }}"),
        format!("pagecustomization C customizes P {{ views {{ addfirst {{ {view} }} }} }}"),
    ] {
        let src = format!("{card}\n{object}");
        assert_eq!(
            at(&src, "AL0537"),
            vec![("AL0537".to_string(), "views".to_string())],
            "{object}"
        );
        assert_eq!(
            at(&src, "AL0577"),
            vec![("AL0577".to_string(), "layout".to_string())],
            "{object}"
        );
    }
}

#[test]
fn al0537_is_not_judged_for_an_empty_views_or_an_extension_that_only_modifies() {
    assert!(at(&page("Card", "", "views { }"), "AL0537").is_empty());
    let ext = "pageextension 50002 E extends P { views { modify(V1) { Caption = 'x'; } } }";
    assert!(at(&format!("{}\n{ext}", page("Card", "", "")), "AL0537").is_empty());
}

/// The AL0537 and AL0577 diagnostics, as "code message", sorted, of `objects` in a workspace app that depends on an app
/// with id `base_app` of kind `kind` holding a page P of type `page_type`.
fn views_on_a_page_of_another_app(base_app: &str, kind: AppKind, page_type: &str, objects: &[&str]) -> Vec<String> {
    view_codes(&another_app(base_app, kind, "", page_type, objects))
}

/// The workspace of [`views_on_a_page_of_another_app`]; `head` opens the file of page P.
fn another_app(base_app: &str, kind: AppKind, head: &str, page_type: &str, objects: &[&str]) -> Workspace {
    let app = |id: &str, deps: &[&str], files: Vec<String>| AppSource {
        id: id.into(),
        name: id.into(),
        dependencies: deps.iter().map(|d| d.to_string()).collect(),
        files: files
            .into_iter()
            .enumerate()
            .map(|(i, s)| (format!("{id}{i}.al"), s))
            .collect(),
    };
    let base = format!("{head}{TABLE}\n{}", page(page_type, "", ""));
    Workspace::load_apps(
        vec![
            app("w", &[base_app], objects.iter().map(|o| o.to_string()).collect()),
            app(base_app, &[], vec![base]),
            app(crate::workspace::PLATFORM_APP_ID, &[], vec![]),
        ],
        vec![InWorkspace, kind, Dependency],
        &Default::default(),
    )
}

fn view_codes(ws: &Workspace) -> Vec<String> {
    let mut found: Vec<String> = check_workspace(ws)
        .into_iter()
        .filter(|d| d.code == "AL0537" || d.code == "AL0577")
        .map(|d| format!("{} {}", d.code, d.message))
        .collect();
    found.sort();
    found
}

#[test]
fn al0577_is_judged_for_views_added_to_a_list_page_of_another_app() {
    // Cases 4770 (the System Application), 4773 (the Base Application) and 4774 (cross-app fixture A, not Microsoft's): an
    // extension and a customization of a List page of another app, the views with SharedLayout absent, false and true;
    // AL0577 at the first and the third, no AL0537. The app of the page does not change the answer, so a List page of any
    // other app is judged (`OTHER_APPS`).
    let views = |v: &str| {
        format!(
            "views {{ addfirst {{ view({v}1) {{ layout {{ }} }} view({v}2) {{ SharedLayout = false; layout {{ }} }} \
             view({v}3) {{ SharedLayout = true; layout {{ }} }} }} }}"
        )
    };
    let ext = format!("pageextension 50002 E extends P {{ {} }}", views("E"));
    let cust = format!("pagecustomization C customizes P {{ {} }}", views("C"));
    let al0577 = |v: &str| {
        format!(
            "AL0577 The view '{v}' cannot define layout changes because its property 'SharedLayout' is not set to false."
        )
    };
    for (base_app, kind) in OTHER_APPS {
        let found = views_on_a_page_of_another_app(base_app, kind, "List", &[&ext, &cust]);
        assert_eq!(found, ["C1", "C3", "E1", "E3"].map(al0577), "{base_app}");
    }
    // Case 4771: the other add blocks, anchored on the extension's own view; a quoted name is named without its quotes,
    // and the letter case of the property and its value does not matter.
    let ext = "pageextension 50002 E extends P { views { addfirst { view(A) { Filters = where(No = const('X')); } } \
               addlast { view(\"Q Name\") { layout { modify(No) { Visible = false; } } } \
               view(U) { sharedlayout = TRUE; layout { } } view(L) { sharedlayout = FALSE; layout { } } } \
               addafter(A) { view(B) { layout { } } } addbefore(A) { view(F) { SharedLayout = false; layout { } } } } }";
    let found = views_on_a_page_of_another_app(al_ir::SYSTEM_APPLICATION_APP_ID, Dependency, "List", &[ext]);
    assert_eq!(found, ["B", "Q Name", "U"].map(al0577));
}

// al-runner issue 12907: the must-not-compile check loads neither the System Application nor the Base Application, so
// the page of cases 4770, 4771 and 4773 is not in the workspace. It has no type, so no AL0537.
#[test]
fn al0577_is_judged_for_views_added_to_a_page_the_workspace_does_not_hold() {
    let views = |shared: &str| format!("views {{ addfirst {{ view(V) {{ {shared} layout {{ }} }} }} }}");
    for object in [
        "pageextension 50002 E extends \"Languages\"",
        "pagecustomization C customizes \"Customer List\"",
    ] {
        let src = format!("{object} {{ {} }}", views(""));
        assert_eq!(
            at(&src, "AL0577"),
            vec![("AL0577".to_string(), "layout".to_string())],
            "{object}"
        );
        assert!(at(&src, "AL0537").is_empty(), "{object}");
        let shared = format!("{object} {{ {} }}", views("SharedLayout = false;"));
        assert!(at(&shared, "AL0577").is_empty(), "{object}");
        let modified = format!("{object} {{ views {{ modify(V) {{ }} }} }}");
        assert!(at(&modified, "AL0577").is_empty(), "{object}");
    }
}

const AL0537: &str = "AL0537 Declaring views is only supported on pages of type List.";

// The compilers of the 27, 28 and 29 series: a page of another app that is not a List gets AL0537 too, once per object,
// an empty add block included; the views' AL0577 does not depend on the page type.
#[test]
fn a_page_of_another_app_that_is_not_a_list_gets_al0537_and_al0577() {
    let ext = "pageextension 50002 E extends P { views { addfirst { view(E1) { layout { } } \
               view(E2) { SharedLayout = false; layout { } } } } }";
    let cust = "pagecustomization C customizes P { views { addlast { } } }";
    let e1 =
        "AL0577 The view 'E1' cannot define layout changes because its property 'SharedLayout' is not set to false.";
    for (base_app, kind) in OTHER_APPS {
        for page_type in ["Card", "Document", "RoleCenter"] {
            let found = views_on_a_page_of_another_app(base_app, kind, page_type, &[ext, cust]);
            assert_eq!(found, [AL0537, AL0537, e1], "{base_app} {page_type}");
        }
    }
}

// A customization names its page as an extension does: a namespace-qualified name, and a dependency page that the
// compile left out because only the customization names it.
#[test]
fn the_page_of_a_customization_is_resolved_like_the_target_of_an_extension() {
    let cust = "pagecustomization C customizes N.P { views { addlast { view(C1) { layout { } } } } }";
    let c1 =
        "AL0577 The view 'C1' cannot define layout changes because its property 'SharedLayout' is not set to false.";
    let ws = |page_type| another_app("dep", Dependency, "namespace N;\n", page_type, &[cust]);
    assert_eq!(view_codes(&ws("Card")), [AL0537, c1]);
    assert_eq!(view_codes(&ws("List")), [c1]);
    let cut = ws("Card");
    cut.restrict_to(vec![false; cut.objects.len()]);
    assert_eq!(view_codes(&cut), [AL0537, c1]);
}

// A page customization reaches the protected variables of its page, not the others (corpus 0865; the protected one was
// measured with the compilers of the 27, 28 and 29 series).
#[test]
fn al0161_is_not_judged_for_a_protected_variable_of_a_customized_page() {
    let page = "page 50001 P { layout { area(Content) { field(f; Flag) { } } } var Flag: Boolean; protected var Prot: Boolean; }";
    let cust = |var: &str| {
        format!("{page}\npagecustomization C customizes P {{ layout {{ modify(f) {{ Editable = {var}; }} }} }}")
    };
    assert_eq!(at(&cust("Flag"), "AL0161").len(), 1);
    assert!(at(&cust("Prot"), "AL0161").is_empty());
}

#[test]
fn al0577_is_not_judged_for_an_unmeasured_shared_layout_or_a_property_after_the_layout() {
    let view = |body: &str| page("List", "", &format!("views {{ view(V1) {{ {body} }} }}"));
    assert!(at(&view("SharedLayout = Maybe; layout { }"), "AL0577").is_empty());
    assert!(at(&view("SharedLayout = true; SharedLayout = true; layout { }"), "AL0577").is_empty());
    assert!(at(&view("layout { } Caption = 'x';"), "AL0577").is_empty());
    assert!(at(&view("layout { } layout { }"), "AL0577").is_empty());
    assert!(at(&view("SharedLayout = FALSE; layout { }"), "AL0577").is_empty());
}

// Corpus pull request 1992: next to the AL0104 and AL0198 pair or AL0926 alc gives no AL0124 at a layout member, no AL0537
// and no AL0577, also before the error and on a page that holds none, and the three are judged only in an app in which
// member order finds no error. Each pair: the case's shape, then its control without the error, which gives the code.
#[test]
fn page_member_rules_are_not_judged_in_an_app_with_a_member_order_error() {
    let codes = |src: &str| -> Vec<&'static str> {
        let ws = load(&[TABLE, src]);
        let found = check_workspace(&ws).into_iter().map(|d| d.code);
        found.filter(|c| ["AL0124", "AL0537", "AL0577"].contains(c)).collect()
    };
    let p = "page 50001 P { SourceTable = T;";
    let field = "field(No; Rec.No) { }";
    let ext =
        "pageextension 50002 E extends P { layout { addlast(Content) { field(N2; Rec.No) { } } Caption = 'A'; } }";
    let card = format!("{p} PageType = Card; layout {{ area(Content) {{ {field} }} }} views {{ view(V) {{ }} }} }}");
    let mut wrong = Vec::new();
    for (erring, control, code) in [
        // 4371 of corpus pull request 1992: a property after the field of an area (the pair), on the property itself.
        (
            format!("{p} layout {{ area(Content) {{ {field} Caption = 'A'; }} }} }}"),
            format!("{p} layout {{ area(Content) {{ Caption = 'A'; {field} }} }} }}"),
            "AL0124",
        ),
        // 4389: the layout after the actions (AL0926), its area with a property after the field.
        (
            format!("{p} actions {{ }} layout {{ area(Content) {{ {field} Caption = 'A'; }} }} }}"),
            format!("{p} layout {{ area(Content) {{ Caption = 'A'; {field} }} }} actions {{ }} }}"),
            "AL0124",
        ),
        // 4438: the pair inside the layout of a view that changes it without SharedLayout = false.
        (
            format!("{p} PageType = List; views {{ view(V) {{ layout {{ modify(No) {{ }} Caption = 'A'; }} }} }} }}"),
            format!("{p} PageType = List; views {{ view(V) {{ layout {{ modify(No) {{ }} }} }} }} }}"),
            "AL0577",
        ),
        // 4440: views on a Card page, the pair in the layout of a page extension of it.
        (format!("{card}\n{ext}"), card.clone(), "AL0537"),
    ] {
        if !codes(&erring).is_empty() {
            wrong.push(format!("judged: {erring}"));
        }
        if codes(&control) != [code] {
            wrong.push(format!("not {code}: {control}"));
        }
    }
    assert!(wrong.is_empty(), "{wrong:#?}");
}
