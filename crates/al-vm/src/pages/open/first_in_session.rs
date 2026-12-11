//! Whether the first open of a page object in the runner's session is its first in Business Central's test session too.
//!
//! The runner runs one test codeunit per session; BC's test session can hold other test codeunits before it (review of
//! al-runner PR 10724). A first open in the runner is the first in BC's session when no object but the running test
//! codeunit can open the page: no other object names it as a `TestPage` or `Page` variable (a global, a parameter, a local,
//! a return value), and every page that shows it as a part is itself opened only so. A test opens a page through such a
//! variable: through its own, or through a page handler's `TestPage` parameter when code runs the page. The cells that
//! read a first open (`pages/open/unlinked_part.rs`, `Opens::First`) measure pages only their own test codeunit opens
//! (NoRowHostNeighborsMore.al:481-1104 of corpus PR 2151: each host and part pair of its first-open cells is named in
//! codeunit 68641 only). Entry point: `Session::only_test_codeunit_opens`.

use super::*;
use al_builtins::value::RtType;

impl Session {
    /// Whether the running test codeunit (`Session::test_object`) is the only object that can open the page objects
    /// `pages`, directly or through the pages that show them as a part (see the file header).
    pub(in crate::pages) fn only_test_codeunit_opens(&self, pages: &[usize]) -> bool {
        let Some(test) = self.test_object else {
            return false;
        };
        let engine = self.engine();
        let objects = &engine.program.objects;
        let mut seen: Vec<usize> = pages.to_vec();
        let mut next = 0;
        while let Some(&page) = seen.get(next) {
            next += 1;
            for (i, o) in objects.iter().enumerate() {
                if i == test || i == page || !opens(o, page) {
                    continue;
                }
                if o.kind != al_ir::ObjKind::Page {
                    return false;
                }
                if !seen.contains(&i) {
                    seen.push(i);
                }
            }
        }
        true
    }
}

/// Whether object `o` names page `page` as a variable type or shows it as a part.
fn opens(o: &al_ir::Object, page: usize) -> bool {
    let shows = o
        .page
        .as_ref()
        .is_some_and(|p| p.controls.iter().any(|c| c.part_page == Some(page)));
    shows
        || o.globals.iter().any(|g| names(&g.ty, page))
        || (o.routines.iter())
            .any(|r| r.locals.iter().any(|l| names(&l.ty, page)) || r.ret.as_ref().is_some_and(|t| names(t, page)))
}

/// Whether type `t` is, or holds, a `TestPage` or `Page` of `page`.
fn names(t: &RtType, page: usize) -> bool {
    match t {
        RtType::TestPage(o) | RtType::Page(o) => *o as usize == page,
        RtType::List(e) | RtType::Array(_, e) => names(e, page),
        RtType::Dictionary(k, e) => names(k, page) || names(e, page),
        _ => false,
    }
}
