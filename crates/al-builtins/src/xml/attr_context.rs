//! SelectNodes and SelectSingleNode with an attribute as the context node.
//!
//! BC evaluates no XPath from an attribute. A call whose result is used answers false and leaves its output (the list
//! or the node variable) as it was, and leaves the last error as it was; the statement form raises
//! `The requested operation is not supported.` with code NotSupportedOperation, also for a path that is no XPath
//! (where an element raises the XPath error). So the receiver is checked before the path is read, and the rule reads
//! no path.
//!
//! The clean pass is [`PINS`]: the cells of corpus:"LT P97 Attr Query" (method, manager form, attached or detached,
//! path, namespace manager state) for an XmlAttribute receiver, the result used and a never-assigned output. Every other
//! shape (an XmlNode holding an attribute, another cell or manager state, the statement form, an output that holds
//! nodes) runs through the assumption
//! `xml-xpath-attribute-context` (al-runner issue 10153, corpus PR 1883). An unassigned XmlAttribute raises
//! NotInitialized naming XmlNode in SelectNodes(Path, List) and SelectSingleNode(Path, Node); the three cells of
//! Select_Uninitialised are pinned, a cleared or missed-Get variable (`Clear` marks the cell, so it reads as flagged), the statement form and the other
//! paths are not.

use super::*;

#[derive(Clone, Copy, PartialEq, Debug)]
pub(super) enum Method {
    Nodes,
    Single,
}

/// The namespace manager a call passes, as far as a pinned cell tells managers apart: none (the overload without one),
/// a never-assigned variable, or one bound to exactly the prefix `m` for `urn:n` (the only two managers
/// corpus:"LT P97 Attr Query"/Select_WithNamespaceManager passes: `Empty` and `Mgr`). The state of every other manager
/// does not change the answer (assumed): it only keeps the call off the clean pass.
#[derive(Clone, Copy, PartialEq, Debug)]
pub(super) enum Manager {
    None,
    Unassigned,
    PinnedBinding,
    Other,
}

impl Manager {
    /// The state of the manager in argument `i` of a call that passes one.
    pub(super) fn of_arg(a: &[Value], i: usize) -> Manager {
        match a.get(i) {
            Some(Value::Library(_, h)) => match &*h.borrow() {
                LibraryValue::Empty => Manager::Unassigned,
                LibraryValue::XmlNamespaces(v) if v.is_untouched() => Manager::Unassigned,
                LibraryValue::XmlNamespaces(v)
                    if v.base_scope_pairs()
                        .is_some_and(|p| p == [("m".to_string(), "urn:n".to_string())]) =>
                {
                    Manager::PinnedBinding
                }
                _ => Manager::Other,
            },
            _ => Manager::Other,
        }
    }
}

/// What a SelectNodes or SelectSingleNode call asks: the method, its namespace manager, the path.
pub(super) struct Call<'a> {
    pub method: Method,
    pub manager: Manager,
    pub path: &'a str,
}

/// One group of pinned cells: every path of `paths` answers false (and an empty list) for that method, manager form
/// and attached or detached attribute, with a fresh output.
struct Pin {
    method: Method,
    manager: Manager,
    attached: bool,
    paths: &'static [&'static str],
}

const PINS: [Pin; 8] = [
    // SelectNodes_Attached and Select_InvalidPaths (the `n_*` cells).
    Pin {
        method: Method::Nodes,
        manager: Manager::None,
        attached: true,
        paths: &[
            ".",
            "..",
            "../@*",
            "@*",
            "/r",
            "../c",
            "//d",
            "parent::r",
            "ancestor::*",
            "text()",
            "preceding-sibling::*",
            "../zzz",
            "../c[@k='b']",
            "../c[1] | ../c[2]",
            "",
            "[[",
            "///",
            "count(../c)",
            "string(.)",
            "../zz:c",
            "nofunction()",
        ],
    },
    // SelectSingleNode_Attached and Select_InvalidPaths (the `s_*` cells), Select_WithNamespaceManager `single_noprefix_mgr`.
    Pin {
        method: Method::Single,
        manager: Manager::None,
        attached: true,
        paths: &[
            ".",
            "..",
            "../@*",
            "/r",
            "../c",
            "//d",
            "../zzz",
            "/",
            "ancestor::r",
            "../c[@k='b']/d",
            "",
            "[[",
            "count(../c)",
            "../zz:c",
            " ",
            "../m:c",
        ],
    },
    // Select_Detached `n_*`.
    Pin {
        method: Method::Nodes,
        manager: Manager::None,
        attached: false,
        paths: &[".", "..", "/", "ancestor::*", "@*"],
    },
    // Select_Detached `s_*`.
    Pin {
        method: Method::Single,
        manager: Manager::None,
        attached: false,
        paths: &[".", "..", "/", "zzz"],
    },
    // Select_WithNamespaceManager `nodes_prefixed`, `nodes_document_prefix`, `nodes_prefixed_attr` (the bound manager).
    Pin {
        method: Method::Nodes,
        manager: Manager::PinnedBinding,
        attached: true,
        paths: &["../m:c", "../n:c", "../@m:q"],
    },
    // Select_WithNamespaceManager `single_prefixed`, `single_unprefixed`, `single_unknown` (the bound manager).
    Pin {
        method: Method::Single,
        manager: Manager::PinnedBinding,
        attached: true,
        paths: &["../m:c", "../c", "../zz:c"],
    },
    // Select_WithNamespaceManager `nodes_uninit_mgr` and `single_uninit_mgr` (the never-assigned manager).
    Pin {
        method: Method::Nodes,
        manager: Manager::Unassigned,
        attached: true,
        paths: &["../m:c"],
    },
    Pin {
        method: Method::Single,
        manager: Manager::Unassigned,
        attached: true,
        paths: &["../m:c"],
    },
];

/// The output argument is a variable nobody assigned: a list or an XmlNode that holds `LibraryValue::Empty`, and for a
/// node not cleared and not emptied by a miss. Every pinned cell passes a fresh local; a list a query left empty or
/// `Clear` emptied is another state.
fn fresh_output(out: &Value) -> bool {
    match out {
        Value::Library(_, h) => matches!(&*h.borrow(), LibraryValue::Empty) && emptied::unmarked(h),
        _ => false,
    }
}

/// Where the attribute of a pinned cell sits: `Some(true)` on the root element of a document, `Some(false)` made by
/// `XmlAttribute.Create` and never on an element. Every cell of the pin file uses an attribute with no prefix and no
/// namespace; every other kind and place is `None`.
fn pinned_place(h: &Handle) -> Option<bool> {
    if !attribute_without_namespace(h) {
        return None;
    }
    match parent_of(h) {
        None => never_attached(h).then_some(false),
        Some(element) => parent_of(&element)
            .is_some_and(|d| with(&d, |d| matches!(d, XData::Document { .. })))
            .then_some(true),
    }
}

fn pinned(call: &Call, h: &Handle) -> bool {
    let Some(attached) = pinned_place(h) else {
        return false;
    };
    PINS.iter().any(|p| {
        p.method == call.method && p.manager == call.manager && p.attached == attached && p.paths.contains(&call.path)
    })
}

/// The answer of a SelectNodes or SelectSingleNode call whose context node `h` is an attribute, leaving `out` (the
/// list or node argument) untouched: `Ok(false)` when the result is used, the NotSupportedOperation error for the
/// statement form; `None` when `h` is no attribute. `receiver` is the declared type of the receiver.
pub(super) fn select_from_attribute(
    c: &mut dyn Ctx,
    receiver: &str,
    h: &Handle,
    call: Call,
    out: &Value,
) -> Option<NResult> {
    if !with(h, |d| matches!(d, XData::Attribute { .. })) {
        return None;
    }
    // Only these two types can hold an attribute; the probe measures both.
    if !matches!(receiver, "XmlAttribute" | "XmlNode") {
        return Some(unsupported(format!(
            "SelectNodes or SelectSingleNode on an attribute held by a {receiver} (not measured)"
        )));
    }
    let used = c.ret_used();
    if !(used && receiver == "XmlAttribute" && fresh_output(out) && pinned(&call, h)) {
        crate::assumptions::assume(crate::assumptions::Assumption::XmlXpathAttributeContext);
    }
    Some(if used {
        Ok(Value::Boolean(false))
    } else {
        Err(error(
            "The requested operation is not supported.",
            "NotSupportedOperation",
        ))
    })
}

/// An unassigned XmlAttribute receiver of SelectNodes(Path, List) or SelectSingleNode(Path, Node) raises NotInitialized
/// naming XmlNode. Pinned for a never-assigned variable, the result used, SelectNodes with `.` and ``, SelectSingleNode
/// with `.` (corpus:"LT P97 Attr Query"/Select_Uninitialised `nodes`, `single`, `nodes_empty`); every other state and
/// path is the assumption's.
pub(super) fn recv_select(
    c: &mut dyn Ctx,
    r: Option<&mut Value>,
    method: Method,
    path: &str,
) -> Result<Handle, Signal> {
    if unassigned(&r, "XmlAttribute") {
        let never_assigned = matches!(r.as_deref(), Some(Value::Library(_, h)) if emptied::unmarked(h));
        let cell = match method {
            Method::Nodes => matches!(path, "." | ""),
            Method::Single => path == ".",
        };
        if !(c.ret_used() && never_assigned && cell) {
            crate::assumptions::assume(crate::assumptions::Assumption::XmlXpathAttributeContext);
        }
        return Err(uninitialized("XmlNode"));
    }
    recv_text_kind_or_uninit(r)
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::native::tests::TestCtx;

    #[test]
    fn an_attribute_held_by_another_type_refuses() {
        let at = new_node(XData::Attribute {
            prefix: String::new(),
            local: "x".into(),
            ns: String::new(),
            value: "2".into(),
        });
        let call = Call {
            method: Method::Nodes,
            manager: Manager::None,
            path: "..",
        };
        let answer = select_from_attribute(&mut TestCtx::default(), "Variant", &at, call, &list_of(Vec::new()));
        assert!(matches!(answer, Some(Err(Signal::Unsupported(_)))));
    }

    #[test]
    fn a_pinned_cell_is_matched_by_every_fact() {
        let call = |method, manager, path| Call { method, manager, path };
        let doc = new_node(XData::Document {
            decl: None,
            children: Vec::new(),
        });
        let root = element();
        set_parent(&root, Some(&doc));
        let attached = attribute("");
        set_parent(&attached, Some(&root));
        let detached = attribute("");
        assert!(pinned(&call(Method::Nodes, Manager::None, "text()"), &attached));
        assert!(!pinned(&call(Method::Single, Manager::None, "text()"), &attached));
        assert!(!pinned(&call(Method::Nodes, Manager::PinnedBinding, "."), &attached));
        assert!(pinned(&call(Method::Nodes, Manager::Unassigned, "../m:c"), &attached));
        assert!(!pinned(&call(Method::Nodes, Manager::Unassigned, "../n:c"), &attached));
        assert!(!pinned(&call(Method::Nodes, Manager::Other, "../m:c"), &attached));
        assert!(!pinned(&call(Method::Nodes, Manager::None, "../c"), &detached));
    }

    #[test]
    fn only_a_plain_attribute_in_a_measured_place_is_pinned() {
        let doc = new_node(XData::Document {
            decl: None,
            children: Vec::new(),
        });
        let root = element();
        set_parent(&root, Some(&doc));
        let nested = element();
        set_parent(&nested, Some(&root));
        let lone = element();
        let on = |parent: &Handle, ns: &str| {
            let a = attribute(ns);
            set_parent(&a, Some(parent));
            a
        };
        assert_eq!(pinned_place(&on(&root, "")), Some(true));
        assert_eq!(pinned_place(&attribute("")), Some(false));
        // A namespaced or prefixed attribute, an element of no document, a nested element, a removed attribute.
        assert_eq!(pinned_place(&on(&root, "urn:n")), None);
        assert_eq!(pinned_place(&attribute("urn:n")), None);
        assert_eq!(pinned_place(&on(&lone, "")), None);
        assert_eq!(pinned_place(&on(&nested, "")), None);
        let removed = on(&root, "");
        set_parent(&removed, None);
        assert_eq!(pinned_place(&removed), None);
    }

    fn element() -> Handle {
        new_node(XData::Element {
            prefix: String::new(),
            local: "r".into(),
            ns: String::new(),
            attrs: Vec::new(),
            children: Vec::new(),
            end_tag: EndTag::No,
        })
    }

    fn attribute(ns: &str) -> Handle {
        new_node(XData::Attribute {
            prefix: String::new(),
            local: "x".into(),
            ns: ns.into(),
            value: "2".into(),
        })
    }

    fn manager_after(steps: &[&str]) -> Value {
        let mut mgr = Value::Library("XmlNamespaceManager".into(), Default::default());
        let mut ctx = TestCtx::default();
        ctx.result_ignored = true;
        for step in steps {
            match *step {
                "push" => manager::manager_push_scope(&mut ctx, Some(&mut mgr), &mut []).unwrap(),
                "pop" => manager::manager_pop_scope(&mut ctx, Some(&mut mgr), &mut []).unwrap(),
                "add_m" => manager::manager_add_namespace(
                    &mut ctx,
                    Some(&mut mgr),
                    &mut [Value::Text("m".into()), Value::Text("urn:n".into())],
                )
                .unwrap(),
                "add_p" => manager::manager_add_namespace(
                    &mut ctx,
                    Some(&mut mgr),
                    &mut [Value::Text("p".into()), Value::Text("urn:p".into())],
                )
                .unwrap(),
                "remove_m" => manager::manager_remove_namespace(
                    &mut ctx,
                    Some(&mut mgr),
                    &mut [Value::Text("m".into()), Value::Text("urn:n".into())],
                )
                .unwrap(),
                other => panic!("{other}"),
            };
        }
        mgr
    }

    #[test]
    fn only_the_base_scope_binding_is_the_pinned_manager() {
        let state = |steps: &[&str]| Manager::of_arg(&[manager_after(steps)], 0);
        assert_eq!(state(&["add_m"]), Manager::PinnedBinding);
        for other in [
            &["add_m", "add_p"][..],
            &["push", "pop"],
            &["push", "add_m"],
            &["add_m", "push"],
            &["add_m", "push", "add_p"],
            &["add_m", "remove_m"],
        ] {
            assert_eq!(state(other), Manager::Other, "{other:?}");
        }
    }

    /// Select_WithNamespaceManager passes `Empty` through a `var` parameter before the call reads it.
    #[test]
    fn a_never_assigned_manager_stays_unassigned_when_it_is_handed_over() {
        let handed = || {
            let mgr = Value::Library("XmlNamespaceManager".into(), Default::default());
            name_table::note_handed(&mgr);
            mgr
        };
        assert_eq!(Manager::of_arg(&[handed()], 0), Manager::Unassigned);
        let mut used = handed();
        let mut ctx = TestCtx::default();
        ctx.result_ignored = true;
        manager::manager_push_scope(&mut ctx, Some(&mut used), &mut []).unwrap();
        manager::manager_pop_scope(&mut ctx, Some(&mut used), &mut []).unwrap();
        assert_eq!(Manager::of_arg(&[used], 0), Manager::Other);
    }

    #[test]
    fn only_an_unassigned_output_is_fresh() {
        let unassigned = Value::Library("XmlNodeList".into(), Default::default());
        assert!(fresh_output(&unassigned));
        // A list a query left empty, or `Clear` emptied, is not the fresh local the pin measures.
        assert!(!fresh_output(&list_of(Vec::new())));
        assert!(!fresh_output(&list_of(vec![new_node(XData::Text("v".into()))])));
    }

    #[test]
    fn a_node_that_is_no_attribute_keeps_the_xpath() {
        let text = new_node(XData::Text("v".into()));
        let call = Call {
            method: Method::Nodes,
            manager: Manager::None,
            path: "..",
        };
        assert!(select_from_attribute(&mut TestCtx::default(), "XmlNode", &text, call, &list_of(Vec::new())).is_none());
    }
}
