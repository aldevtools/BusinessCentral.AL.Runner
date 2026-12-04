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
//! | two or more extensions with a control on the variable | the lowest object id writes, every higher id is dead (`ir::EXT_MIRROR_DEAD`) | corpus PR 1927 ReportExtRequestPageSharedVariable.al:825-:897, :1230-:1471; corpus PR 1937 ReportExtRequestPageMixedMirror.al A :469-:617, B :673-:821, C :877-:1025; declared first and placed first in either order, 1937 ReportExtRequestPageMixedMirrorMore.al E :1084-:1127, F :1169-:1212 |
//! | parameters text names the variable | sets it, both controls show it | 1927 :913; 1937 :585, :789, :993 |
//! | parameters text names a control on a variable with a dead control | sets nothing | 1927 :930; 1937 :601, :617, :805, :821, :1009, :1025 |
//! | a control has the variable's name, the text names it | the variable is set, both controls show it, listed once; the lowest id writes whichever control has the name | 1937 ReportExtRequestPageMixedMirrorMore.al :1254-:1711 |
//! | SaveValues close of the writer of the only extension on the variable, one that changes the run | the variable is stored with the base's (`ir::EXT_MIRROR_SAVED_AS_XML`) | 1927 ReportExtSaveValuesSharedVariable.al:219 (SaveAsXml) |
//! | SaveValues close, a Text variable, one control per extension, the lowest id declared first in the file and its control first, at most one extension changing the run, by OnPreReport only (`saved_pair`) | SaveAsXml and OK store the variable; every control of the pair gets `ir::EXT_MIRROR_SAVED_OK`, so the OK close is served | 1937 ReportExtRequestPageMixedMirrorMore.al :1755, :1820, :1885 (OK); al-language-onprem/reports/layouts-saveas/ReportExtSaveValuesMixedMirror.al :397, :455, :513 (SaveAsXml) |
//! | SaveValues close of any other writer (shape D, the E and F orders, other types, two run-changing extensions) | nothing stored, the OK close refused when a run-changing extension has a control: main's answer (not measured) | main |
//! | a type other than those, controls of more than one app | main's answer | main |
//!
//! Every shape not pinned by the W3RpExtRequestPage.al rows runs under `ext-request-control-unshown-base-variable`. al-vm
//! `refuse_ext_save_values_close` keeps main's refusal of the OK close when a run-changing extension has a control on the page
//! that is not marked `ir::EXT_MIRROR_SAVED_OK`.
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
        let (mark, assumed, saved) = self.mirror_mark(binding, owner, (layout, sec), (globals, request_section));
        let prop = |name: &str, v: &str| (name.to_string(), ir::PropVal::Lit(v.into()));
        let props = [
            mark.map(|m| prop(ir::EXT_MIRROR_PROPERTY, m)),
            saved.map(|v| prop(ir::EXT_MIRROR_SAVED_PROPERTY, v)),
        ];
        (props.into_iter().flatten().collect(), assumed)
    }

    /// The `ir::EXT_MIRROR_PROPERTY` value of the control (none: it writes its variable), the assumption of its shape, and its
    /// `ir::EXT_MIRROR_SAVED_PROPERTY` value (none: a SaveValues close does not store the variable, main's answer).
    fn mirror_mark(
        &self,
        binding: &ir::Binding,
        owner: Option<usize>,
        (layout, sec): (&crate::pages::Layout, &ast::Section),
        (globals, request_section): (&[ir::Slot], Option<&ast::Section>),
    ) -> (Option<&'static str>, Option<Assumption>, Option<&'static str>) {
        let assumed = Some(Assumption::ExtRequestControlUnshownBaseVariable);
        let (ir::Binding::BaseVar(slot), Some(e)) = (binding, owner) else {
            return (None, None, None);
        };
        let main = (
            self.in_run_changing_report_ext(owner).then_some(ir::EXT_MIRROR_DROP),
            None,
            None,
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
        let shared = others.iter().any(|b| b.owner != Some(e));
        let pair_saved = (shared && self.saved_pair(ty, &others)).then_some(ir::EXT_MIRROR_SAVED_OK);
        if lower {
            return (Some(ir::EXT_MIRROR_DEAD), assumed, pair_saved);
        }
        if !shared && main.0.is_none() {
            return main;
        }
        // The writer of the only extension with a control on the variable, one that changes the run (main.0 is DROP): a
        // SaveValues close stores the variable with the base's (ReportExtSaveValuesSharedVariable.al:219, SaveAsXml).
        let saved = if shared {
            pair_saved
        } else {
            Some(ir::EXT_MIRROR_SAVED_AS_XML)
        };
        if pinned_type && others.len() == 1 && !super::ext_request_page::save_values(request_section) {
            return (None, None, saved);
        }
        (None, assumed, saved)
    }

    /// Whether `others`, the controls on one variable of type `ty` of two or more extensions, are in the shape whose SaveValues
    /// closes corpus PR 1937 measures (ReportExtRequestPageMixedMirrorMore.al SA :1755, SB :1820, SC :1885, OK close;
    /// al-language-onprem/reports/layouts-saveas/ReportExtSaveValuesMixedMirror.al XA :397, XB :455, XC :513, SaveAsXml close): a
    /// Text variable, one control per extension, the lowest id declared first in the file of the others and its control the first
    /// on the page, and at most one extension changing the run, by an OnPreReport trigger only.
    fn saved_pair(&self, ty: Option<&RtType>, others: &[&crate::pages::RawControl]) -> bool {
        let owners: Vec<usize> = others.iter().filter_map(|b| b.owner).collect();
        let distinct = owners.iter().enumerate().all(|(i, o)| !owners[..i].contains(o));
        let Some(&writer) = owners.iter().min_by_key(|&&o| self.ws.objects[o].id) else {
            return false;
        };
        let w = &self.ws.objects[writer];
        let declared_first = owners.iter().all(|&o| {
            let x = &self.ws.objects[o];
            o == writer || (x.file == w.file && w.ordinal < x.ordinal)
        });
        let changing: Vec<usize> = owners
            .iter()
            .copied()
            .filter(|&o| self.in_run_changing_report_ext(Some(o)))
            .collect();
        let by_on_pre_report = changing.iter().all(|&o| {
            let ast = self.ws.object_ast(o);
            let mut triggers = ast.triggers();
            ast.routines().all(|r| crate::pages::is_synthetic(&r.name()))
                && ast.sections().all(|s| s.name().eq_ignore_ascii_case("requestpage"))
                && triggers
                    .next()
                    .is_some_and(|t| t.name().eq_ignore_ascii_case("OnPreReport"))
                && triggers.next().is_none()
        });
        matches!(ty, Some(RtType::Text(_)))
            && owners.len() == others.len()
            && owners.len() >= 2
            && distinct
            && owners[0] == writer
            && declared_first
            && changing.len() <= 1
            && by_on_pre_report
    }

    /// Whether `owner` is a reportextension that changes the run.
    pub(super) fn in_run_changing_report_ext(&self, owner: Option<usize>) -> bool {
        owner.is_some_and(|e| {
            self.ws.objects[e].kind == ObjKind::ReportExtension && crate::reports::changes_a_run(&self.ws.object_ast(e))
        })
    }
}
