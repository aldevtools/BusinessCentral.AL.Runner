//! Which control of a reportextension writes a variable of the base report on the report's request page: the one owner of
//! that rule (`ext_mirror`). It answers with marks on the controls; every reader takes its answer from them and none decides
//! again: al-vm `pages/controls.rs` (a marked control drops its value), `pages/request.rs` (the parameters text and the seed
//! by name) and `pages/open/values.rs` `var_slots` (what a SaveValues close stores).
//!
//! The rule, by shape (a control of the base is the base's own control; "extension" means one of the report's own app):
//!
//! | shape | answer | evidence |
//! |---|---|---|
//! | a control of the base shows the variable too | a control of a run-changing extension drops (`ir::EXT_MIRROR_DROP`), any other writes | W3RpExtRequestPage.al:359-364, :381-383, :402-404 |
//! | no base control, one run-changing extension, one control, Integer or Text, no SaveValues | it writes | W3RpExtRequestPage.al:850, :250, :783 |
//! | the only extension with a control on the variable does not change the run | it writes (main's answer) | main |
//! | two or more extensions with a control on the variable | the lowest object id writes, every higher id is dead (`ir::EXT_MIRROR_DEAD`) | corpus PR 1927 ReportExtRequestPageSharedVariable.al:825-:897, :1230-:1471; corpus PR 1937 ReportExtRequestPageMixedMirror.al A :465-:613, B :669-:817, C :873-:1021 |
//! | parameters text names the variable | sets it, both controls show it | 1927 :913; 1937 :581, :785, :989 |
//! | parameters text names a control on a variable with a dead control | sets nothing | 1927 :930; 1937 :597, :613, :801, :817, :1005, :1021 |
//! | a control has the variable's name, the text names it | the variable name wins: main's answer (not measured, al-vm `request.rs`) | main |
//! | SaveValues close of the writer of the only extension on the variable, one that changes the run | the variable is stored with the base's (`ir::EXT_MIRROR_SAVED_PROPERTY`) | 1927 ReportExtSaveValuesSharedVariable.al:219 (SaveAsXml) |
//! | SaveValues close of any other writer (two extensions: shapes A, B and C) | nothing stored: main's answer (not measured) | main |
//! | a type other than those, controls of more than one app | main's answer | main |
//!
//! Every shape not pinned by the W3RpExtRequestPage.al rows runs under `ext-request-control-unshown-base-variable`. The OK close
//! of a SaveValues request page is not a writer question: al-vm `refuse_ext_save_values_close` keeps main's refusal when a
//! run-changing extension has a control on the page.
//!
//! Entry point: `Lowerer::ext_mirror`.

use super::*;
use al_builtins::assumptions::Assumption;

impl Lowerer<'_> {
    /// The marks of control `sec` of `owner` with `binding` (see the module table), and the assumption its shape runs under.
    /// `layout` holds every control of the request page, `globals` the base report's variables, `request_section` its request
    /// page.
    pub(super) fn ext_mirror(
        &self,
        binding: &ir::Binding,
        owner: Option<usize>,
        (layout, sec): (&crate::pages::Layout, &ast::Section),
        (globals, request_section): (&[ir::Slot], Option<&ast::Section>),
    ) -> (Vec<(String, ir::PropVal)>, Option<Assumption>) {
        let (mark, assumed, shared) = self.mirror_mark(binding, owner, (layout, sec), (globals, request_section));
        let prop = |name: &str, v: &str| vec![(name.to_string(), ir::PropVal::Lit(v.into()))];
        let props = match mark {
            Some(mark) => prop(ir::EXT_MIRROR_PROPERTY, mark),
            // The writer of the only extension with a control on the variable, one that changes the run: a SaveValues close
            // stores the variable with the base's (ReportExtSaveValuesSharedVariable.al:219). Any other writer keeps main's
            // answer: nothing stored.
            None if !shared && matches!(binding, ir::Binding::BaseVar(_)) && self.in_run_changing_report_ext(owner) => {
                prop(ir::EXT_MIRROR_SAVED_PROPERTY, "true")
            }
            None => Vec::new(),
        };
        (props, assumed)
    }

    /// The `ir::EXT_MIRROR_PROPERTY` value of the control (none: it writes its variable), the assumption of its shape, and
    /// whether a control of another extension is on the variable too.
    fn mirror_mark(
        &self,
        binding: &ir::Binding,
        owner: Option<usize>,
        (layout, sec): (&crate::pages::Layout, &ast::Section),
        (globals, request_section): (&[ir::Slot], Option<&ast::Section>),
    ) -> (Option<&'static str>, Option<Assumption>, bool) {
        let assumed = Some(Assumption::ExtRequestControlUnshownBaseVariable);
        let (ir::Binding::BaseVar(slot), Some(e)) = (binding, owner) else {
            return (None, None, false);
        };
        let main = (
            self.in_run_changing_report_ext(owner).then_some(ir::EXT_MIRROR_DROP),
            None,
            false,
        );
        let source = |s: &ast::Section| s.args_raw().get(1).and_then(|a| crate::pages::plain_name(a));
        let var = source(sec);
        let on_var = |b: &&crate::pages::RawControl| {
            b.kind == ir::ControlKind::Field
                && source(&b.section)
                    .zip(var.as_deref())
                    .is_some_and(|(n, v)| v.eq_ignore_ascii_case(&n))
        };
        let others: Vec<&crate::pages::RawControl> = layout.controls.iter().filter(on_var).collect();
        let app = |x: usize| self.ws.objects[x].app;
        let ty = globals.get(*slot).map(|g| &g.ty);
        let pinned_type = matches!(ty, Some(RtType::Integer | RtType::Text(_)));
        let measured_type = matches!(
            ty,
            Some(
                RtType::Decimal
                    | RtType::Date
                    | RtType::Boolean
                    | RtType::Option(_)
                    | RtType::Enum(_)
                    | RtType::Code(_)
            )
        );
        // A base control has no owner: the first row of the table, main's answer.
        let one_app = others.iter().all(|b| b.owner.is_some_and(|x| app(x) == app(e)));
        if !one_app || !(pinned_type || measured_type) {
            return main;
        }
        let id = |x: usize| self.ws.objects[x].id;
        let lower = others
            .iter()
            .any(|b| b.owner.is_some_and(|x| id(x).zip(id(e)).is_some_and(|(a, b)| a < b)));
        if lower {
            return (Some(ir::EXT_MIRROR_DEAD), assumed, true);
        }
        let shared = others.iter().any(|b| b.owner != Some(e));
        if !shared && main.0.is_none() {
            return main;
        }
        if pinned_type && others.len() == 1 && !super::ext_request_page::save_values(request_section) {
            return (None, None, shared);
        }
        (None, assumed, shared)
    }

    /// Whether `owner` is a reportextension that changes the run.
    pub(super) fn in_run_changing_report_ext(&self, owner: Option<usize>) -> bool {
        owner.is_some_and(|e| {
            self.ws.objects[e].kind == ObjKind::ReportExtension && crate::reports::changes_a_run(&self.ws.object_ast(e))
        })
    }
}
