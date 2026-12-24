//! A page control over a bare name that is both a field of the source table and a page variable: BC binds the field.
//!
//! The control shows the row's value and the field's caption, and a typed value goes to the field, as a bare name in the page's
//! code means the field (`check::calls::lookup_name`; al-runner issue 7397). Entry point: `Lowerer::bare_name_binds_field`.
//! It answers only for the shapes a test measured; the caller refuses every other one.
use super::Lowerer;
use crate::members::FieldClass;
use crate::pages::{Layout, RawControl};
use crate::types::Ty;
use crate::workspace::ObjKind;
use al_builtins::assumptions::Assumption;
use al_ir::ControlKind;
use al_syntax::ast;

/// Where in `area(Content)` the control stands. Only controls and groups of the page's own layout count.
#[derive(Clone, Copy, PartialEq)]
enum Container {
    Area,
    Group,
    NestedGroup,
    Repeater,
}

/// Who declares the variable, seen from the control.
#[derive(Clone, Copy, PartialEq)]
enum Declares {
    /// The page, in a `var` section, for its own control.
    Page,
    /// The page, in a `protected var` section, for its own control.
    PageProtected,
    /// The page extension that adds the control.
    Extension,
    /// The page, in a `protected var` section, for a control a page extension adds.
    BaseProtected,
}

impl Lowerer<'_> {
    /// Whether a procedure or trigger named `name` is declared on page `oi`, on table `t` or on any extension of either. What a
    /// bare name binds beside one is not measured, wherever it is declared.
    fn routine_beside_field(&self, oi: usize, t: usize, name: &str) -> bool {
        let extensions = self.page_extensions.get(&oi).into_iter().flatten();
        [oi, t].iter().chain(extensions).any(|o| self.has_routine(*o, name))
            // The members of a table hold the procedures of its extensions too.
            || !self.members[t].procedures_named(name).is_empty()
    }

    /// Whether a page extension of page `oi` other than `owner`, the object that declares the control, has a variable named `name`:
    /// not measured.
    fn other_extension_declares(&self, oi: usize, owner: usize, name: &str) -> bool {
        let extensions = self.page_extensions.get(&oi).into_iter().flatten();
        extensions
            .filter(|e| **e != owner)
            .any(|e| crate::pages::global_names(&self.ws.object_ast(*e)).contains(&name.to_lowercase()))
    }

    /// Whether control `raw` of page `oi` is bound to field `p` of the source table `t` although a variable has the field's
    /// name: `Some(None)` where the pinned corpus measured it, `Some(Some(_))` where the open probe did
    /// (`page-control-bare-name-binds-field`), `None` where nothing did. `owner` is the object that declares the control.
    pub(super) fn bare_name_binds_field(
        &self,
        (oi, page): (usize, &ast::Object),
        (owner, owner_ast): (usize, &ast::Object),
        (layout, raw): (&Layout, &RawControl),
        (t, p): (usize, usize),
    ) -> Option<Option<Assumption>> {
        let field = &self.members[t].fields[p];
        let app = |o: usize| self.ws.objects[o].app;
        if self.ws.objects[oi].kind != ObjKind::Page
            || app(owner) != app(oi)
            || !self.table_types(t).is_empty()
            || self.routine_beside_field(oi, t, &field.name)
            || self.other_extension_declares(oi, owner, &field.name)
        {
            return None;
        }
        let (declares, var) = declaration(page, raw.owner.map(|_| owner_ast), &field.name)?;
        let container = container(layout, raw)?;
        let property = |name: &str| {
            page.properties()
                .find(|x| x.name().eq_ignore_ascii_case(name))
                .map(|x| x.value_text().trim().to_ascii_lowercase())
        };
        let temporary = property("SourceTableTemporary").as_deref() == Some("true");
        let page_type = property("PageType");
        let place = (page_type.as_deref(), container, temporary);
        let card_group = place == (Some("card"), Container::Group, false);
        let flow_field = field.class == FieldClass::FlowField;
        if !flow_field && field.class != FieldClass::Normal {
            return None;
        }
        let types = (&field.ty, &var);
        let decimals = types == (&Ty::Decimal, &Ty::Decimal);
        let own_field = field.declared_in == Some(t);
        let own_app = app(t) == app(oi);
        // PageControl_BareName_WizardWithCaptionClass_ShowsAndWritesField names the control as the field, the other tests do not:
        // the control's own name is no condition.
        let measured = match declares {
            // PageControl_BareName_<page type>_<container>Control_<source>_{ShowsField,WritesField}: one matrix of places by types.
            Declares::Page if own_app && own_field && measured_place(place) && measured_types(types, flow_field) => {
                true
            }
            // PageControl_BareName_<page type>_<container>Control_TableOfAnotherApp_ShowsAndWritesField.
            Declares::Page if !own_app && own_field => {
                let place = matches!(
                    place,
                    (Some("navigatepage"), Container::Area, true) | (Some("card"), Container::Group, true)
                );
                place && !flow_field && (decimals || matches!(types, (Ty::Text(_), Ty::Text(Some(_)))))
            }
            // The rest: PageControl_BareName_OtherDeclarations_ShowAndWriteField, on one Card page over a stored table of its app.
            _ if !card_group || flow_field || !own_app => false,
            Declares::Page if own_field => match types {
                (Ty::Text(_), Ty::Label) => true,
                (Ty::Integer, Ty::Array(dims, of)) => dims.len() == 1 && **of == Ty::Integer,
                _ => false,
            },
            Declares::Page => decimals && field.declared_in.is_some_and(|e| app(e) == app(oi)),
            Declares::PageProtected | Declares::BaseProtected => own_field && decimals,
            Declares::Extension => own_field && matches!(types, (Ty::Code(_), Ty::Code(Some(_)))),
        };
        let pinned = declares == Declares::Page
            && own_app
            && own_field
            && place == (Some("card"), Container::Area, false)
            && !flow_field
            && pinned_types(types);
        match (pinned, measured) {
            (true, _) => Some(None),
            (false, true) => Some(Some(Assumption::PageControlBareNameBindsField)),
            (false, false) => None,
        }
    }
}

/// The one variable named `name` the control can mean, and its type. `None` when the page and the page extension
/// (`extension`, when it declares the control) both declare one, or the page declares it in a plain `var` section an extension
/// cannot name.
fn declaration(page: &ast::Object, extension: Option<&ast::Object>, name: &str) -> Option<(Declares, Ty)> {
    let named = |v: &ast::VarDecl| v.names().iter().any(|n| n.eq_ignore_ascii_case(name));
    let ty = |o: &ast::Object| {
        o.var_decls()
            .find(named)
            .and_then(|v| v.type_ref())
            .map(|r| Ty::from_type_ref(&r))
    };
    let protected = page.protected_var_decls().any(|v| named(&v));
    match (extension.map(ty), ty(page)) {
        (None, Some(var)) if protected => Some((Declares::PageProtected, var)),
        (None, Some(var)) => Some((Declares::Page, var)),
        (Some(Some(var)), None) => Some((Declares::Extension, var)),
        (Some(None), Some(var)) if protected => Some((Declares::BaseProtected, var)),
        _ => None,
    }
}

/// The container of `raw`, when it is one the tests have: `group` sections and one `repeater` directly in the area.
fn container(layout: &Layout, raw: &RawControl) -> Option<Container> {
    if raw.factbox {
        return None;
    }
    let mut parents = std::iter::successors(raw.parent, |p| layout.controls[*p].parent).map(|p| &layout.controls[p]);
    let Some(first) = parents.next() else {
        return Some(Container::Area);
    };
    let group = |c: &RawControl| {
        c.owner.is_none() && c.kind == ControlKind::Group && c.section.name().eq_ignore_ascii_case("group")
    };
    match parents.next() {
        None if group(first) => Some(Container::Group),
        None if first.owner.is_none() && first.kind == ControlKind::Repeater => Some(Container::Repeater),
        Some(second) if group(first) && group(second) && parents.all(group) => Some(Container::NestedGroup),
        _ => None,
    }
}

/// The places (page type, container, temporary source table) of the matrix, each measured with every pair of `measured_types`.
fn measured_place(place: (Option<&str>, Container, bool)) -> bool {
    use Container::*;
    matches!(
        place,
        (Some("card" | "navigatepage"), Area | Group, _)
            | (Some("card"), NestedGroup, false)
            | (Some("document") | None, Group, false)
            | (Some("list"), Repeater, _)
    )
}

/// The pairs of a field type and a variable type of the matrix.
fn measured_types(types: (&Ty, &Ty), flow_field: bool) -> bool {
    if flow_field {
        return types == (&Ty::Decimal, &Ty::Decimal);
    }
    let same = matches!(
        types.0,
        Ty::Integer
            | Ty::BigInteger
            | Ty::Boolean
            | Ty::Date
            | Ty::Time
            | Ty::DateTime
            | Ty::Guid
            | Ty::Option(_)
            | Ty::Enum(_)
    ) && types.0 == types.1;
    pinned_types(types) || same || matches!(types, (Ty::Decimal, Ty::Text(Some(_))))
}

/// The pairs of corpus:"PCV VarField Tests"/PCV_BareVarField_Read and corpus:"PCV VarField Tests"/PCV_BareVarField_Write.
fn pinned_types(types: (&Ty, &Ty)) -> bool {
    matches!(
        types,
        (Ty::Decimal, Ty::Decimal)
            | (Ty::Text(_), Ty::Text(Some(_)))
            | (Ty::Code(_), Ty::Code(Some(_)))
            | (Ty::Integer, Ty::Text(Some(_)))
    )
}
