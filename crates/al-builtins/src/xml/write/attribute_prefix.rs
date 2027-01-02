//! The prefix an attribute in a namespace is written with. It is decided while the element is written, never when the
//! attribute is set: a declared one, else one the writer makes up. `WriteTo` makes `p` and the number of namespace entries
//! of the written tree so far, `InnerXml` `d{depth}p{count}` (assumed `xml-made-up-prefix`, corpus PR 3069). Entry:
//! `Writer::attribute_prefix`.

use super::*;
use crate::assumptions::{Assumption, assume};

/// The part of the written tree around the current element.
#[derive(Clone, Default)]
pub(super) struct Path {
    /// The text of a node as `WriteTo` gives it, not `InnerXml`.
    pub(super) whole: bool,
    /// The element written on its own, when an element holds it; in `InnerXml` the element whose content is written.
    pub(super) root: Option<Handle>,
    /// The entries of the elements around the current one: each element's own name and every other prefix it declares (X06,
    /// X08, X14, X16, X24, X25).
    entries: usize,
    /// The current element or one around it used a prefix of an element above it; what that adds to the number is not measured.
    implied: bool,
}

/// The start tag being written.
pub(super) struct Tag {
    /// Where the element's own bindings start in the writer's scope.
    mark: usize,
    /// The prefixes this element binds, its own name's first.
    bound: Vec<String>,
    /// The declarations the writer adds after the attributes, the last one first (X16, X17).
    pub(super) generated: Vec<(String, String)>,
    /// The prefixes the tree's declarations give this element's attributes, where the written text so far does not say
    /// which: (namespace, prefix).
    ancestors: Vec<(String, String)>,
    /// The prefixes made up on this element, which `InnerXml` numbers by.
    made_up: usize,
}

impl Writer {
    /// The tag of `element` named with the prefix `eff`; `attributes` are its (prefix, namespace) pairs.
    pub(super) fn tag<'a>(
        &self,
        element: Option<Handle>,
        mark: usize,
        eff: &str,
        attributes: impl Iterator<Item = (&'a str, &'a str)>,
    ) -> Tag {
        let mut tag = Tag {
            mark,
            bound: vec![eff.to_string()],
            generated: Vec::new(),
            ancestors: Vec::new(),
            made_up: 0,
        };
        let looked_up = |(ap, uri): &(&str, &str)| {
            !uri.is_empty()
                && *uri != XMLNS_URI
                && !(*ap == "xml" && *uri == XML_URI)
                && !(!ap.is_empty() && mapped(&self.scope, ap).as_deref() == Some(*uri))
        };
        if !self.path.whole {
            // `InnerXml` takes the declaration of the tree, inside and above the written content: the nearest element's
            // first one whose prefix is not bound again closer (assumed `xml-made-up-prefix`, corpus PR 3069).
            let Some(element) = element else { return tag };
            for (ap, uri) in attributes.filter(looked_up) {
                let usable = |q: &str| (ap.is_empty() || ap == q) && mapped(&self.scope, q).is_none_or(|u| u == uri);
                let declared = declarations_of(&element, uri)
                    .into_iter()
                    .find(|(q, rebound)| !rebound && usable(q));
                if let Some((q, _)) = declared {
                    tag.ancestors.push((uri.to_string(), q));
                }
            }
            return tag;
        }
        let Some(root) = self.path.root.as_ref().filter(|_| self.level == 0) else {
            return tag;
        };
        // A `WriteTo` of an element written without its ancestors still uses the prefix an ancestor declares, and declares
        // it again (X10, X13). It is all or nothing: with an attribute that no ancestor names, what the two add to the
        // number is not measured.
        for (ap, uri) in attributes.filter(looked_up) {
            if scope_prefix(&self.scope, uri).is_some() {
                continue;
            }
            match declared_for_attribute(root, uri) {
                Declared::One(q) if mapped(&self.scope, &q).is_none() && (ap.is_empty() || ap == q) => {
                    tag.ancestors.push((uri.to_string(), q));
                }
                _ => {
                    tag.ancestors.clear();
                    break;
                }
            }
        }
        tag
    }

    /// A namespace declaration among the attributes of `tag`.
    pub(super) fn declared_on(tag: &mut Tag, prefix: &str) {
        if !tag.bound.iter().any(|p| p == prefix) {
            tag.bound.push(prefix.to_string());
        }
    }

    /// The prefix of an attribute with the prefix `ap` in the namespace `uri` on the element named with `eff`.
    pub(super) fn attribute_prefix(&mut self, tag: &mut Tag, eff: &str, ap: &str, uri: &str) -> Result<String, Signal> {
        // The `xml` prefix is bound without a declaration and written as it is (corpus:"LT XmT Doc ReadWrite"/ReadFrom_Whitespace_TextNode
        // `xmlspace`: `<a xml:space="preserve">` is written back unchanged).
        if ap == "xml" && uri == XML_URI {
            return Ok(ap.to_string());
        }
        // A declared prefix is used again, without a new declaration (X04, X10, X13, X15, X24); a default namespace never is
        // (X02, X12).
        let looked_up = tag.ancestors.iter().find(|(u, _)| u == uri).map(|(_, q)| q.clone());
        let declared = if !ap.is_empty() && mapped(&self.scope, ap).as_deref() == Some(uri) {
            Some(ap.to_string())
        } else {
            let written = looked_up
                .clone()
                .filter(|q| mapped(&self.scope, q).as_deref() == Some(uri));
            let nearest = scope_prefix(&self.scope, uri);
            // `InnerXml` takes the tree's choice, which can differ from the nearest one written (X38).
            if !self.path.whole && written.is_some() && written != nearest {
                assume(Assumption::XmlMadeUpPrefix);
            }
            written.or(nearest)
        };
        if let Some(p) = declared {
            self.path.implied |= !tag.bound.contains(&p);
            return Ok(p);
        }
        if let Some(q) = looked_up {
            return Ok(self.bind(tag, q, uri));
        }
        // The outermost element without a prefix is pinned (corpus:"LT XmT Attributes"/Collection_Set
        // `<e a="2" p1:a="3" xmlns:p1="urn:x" />`; corpus:"LT TF Xml Ns Prefixes"/Attribute_PrefixNumbering).
        let pinned = self.level == 0 && eff.is_empty();
        let ancestor_names_it = || {
            let root = self.path.root.as_ref();
            root.is_some_and(|r| !matches!(declared_for_attribute(r, uri), Declared::No))
        };
        if !self.path.whole {
            // `InnerXml` numbers by itself: `d`, the depth of the element in the text, `p`, the prefixes made up on that
            // element (assumed `xml-made-up-prefix`, corpus PR 3069, X26-X36). It does not skip a prefix that is already
            // declared, also when the element itself declares it for another namespace.
            if !ap.is_empty() {
                return unsupported("serialising a namespaced attribute without a declared prefix");
            }
            tag.made_up += 1;
            let made = format!("d{}p{}", self.level + 1, tag.made_up);
            return Ok(self.bind(tag, made, uri));
        }
        if !ap.is_empty() || !pinned && (self.path.implied || ancestor_names_it()) {
            return unsupported("serialising a namespaced attribute without a declared prefix");
        }
        let mut made = format!("p{}", self.path.entries + tag.bound.len());
        let mut assumed = !pinned;
        // A number an element above declares gets a `0` (X13 `p3other`). One the element declares itself is not measured.
        if mapped(&self.scope, &made).is_some() {
            let own = self.scope[tag.mark..].iter().any(|(p, _)| *p == made);
            made.push('0');
            assumed = true;
            if own || mapped(&self.scope, &made).is_some() {
                return unsupported("a made-up prefix that is already taken (not pinned)");
            }
        }
        if assumed {
            assume(Assumption::XmlMadeUpPrefix);
        }
        Ok(self.declare(tag, made, uri))
    }

    /// Binds `prefix` to `uri` on `tag` and declares it, under the assumption.
    fn bind(&mut self, tag: &mut Tag, prefix: String, uri: &str) -> String {
        assume(Assumption::XmlMadeUpPrefix);
        self.declare(tag, prefix, uri)
    }

    /// Binds `prefix` to `uri` on `tag` and declares it.
    fn declare(&mut self, tag: &mut Tag, prefix: String, uri: &str) -> String {
        tag.bound.push(prefix.clone());
        self.scope.push((prefix.clone(), uri.to_string()));
        tag.generated.push((prefix.clone(), uri.to_string()));
        prefix
    }

    /// Adds what `tag` bound to the entries for the children, and returns the path to restore after them.
    pub(super) fn enter(&mut self, tag: &Tag) -> Path {
        let around = self.path.clone();
        self.path.entries += tag.bound.len();
        around
    }
}
