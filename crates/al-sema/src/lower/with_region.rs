//! The `with` statement in the lowering, and what the checker found for a node: of the file, or of the code a `with`
//! statement stands for (`check/with_region.rs`), which has its own types, resolutions and offsets.
//!
//! Entry points: `with_stmt`, `raw_res`, `raw_ty`, `file_offset`, `file_span`.
use super::*;
use crate::check::with_region::{WithRegion, measured_subject, subject_of};

impl<'a> Lowerer<'a> {
    /// `with X do S`. A record subject is read as a place each time a name of `S` reads or writes it
    /// (corpus:"LT P114 With Statement", corpus:"LT WithN"); every other subject is lowered as the qualified code the
    /// checker wrote out.
    pub(super) fn with_stmt(&mut self, n: &SyntaxNode, kids: &[SyntaxNode]) -> L<Vec<ir::Stmt>> {
        self.has_with = true;
        let start = usize::from(n.text_range().start());
        let checked: &'a CheckResult = self.checked;
        let region = match checked.resolutions.get(&key(self.file, n)) {
            Some(Res::WithRegion(region)) => Some(&**region),
            _ => None,
        };
        // A statement inside this one with another kind of subject is written out in the region of this one only.
        let region_only = region.is_some()
            && kids[1..].iter().flat_map(|b| b.descendants()).any(|w| {
                w.kind() == SyntaxKind::WithStmt
                    && subject_of(&w).is_some_and(|s| !matches!(self.ty_ref(&s), Ty::Record { .. }))
            });
        let subject = subject_of(n).ok_or("a with statement without a subject")?;
        let no_place = match self.ty_ref(&subject) {
            Ty::Record { .. } if region_only => String::new(),
            Ty::Record { .. } => match self.place(&subject) {
                Ok(p) => {
                    self.with_places.insert(start, p);
                    let body = self.stmt_or_empty(kids.get(1));
                    self.with_places.remove(&start);
                    return Ok(body);
                }
                Err(e) => e,
            },
            other => {
                // The statement that keeps the region from being written may be one inside this one.
                let unmeasured = n
                    .descendants()
                    .filter(|w| w.kind() == SyntaxKind::WithStmt)
                    .filter_map(|w| subject_of(&w))
                    .map(|s| self.ty_ref(&s))
                    .find(|t| !measured_subject(t));
                format!("with on a value of type {} is not lowered", unmeasured.unwrap_or(other))
            }
        };
        let Some(region) = region else { return Err(no_place) };
        let body = region.body();
        let outer = self.region.replace(region);
        let mut body = self.stmt_or_empty(body.as_ref());
        self.region = outer;
        // What main refused runs as an assumption; the place path above stays unmarked. The mark is a statement of its
        // own here because `Lowerer::assume` marks nothing on a block that lowers to no statement.
        body.insert(
            0,
            ir::Stmt::Assume(al_builtins::assumptions::Assumption::WithAnySubject),
        );
        Ok(body)
    }

    /// The region `n` is a node of; `None` for a node of the file.
    fn region_of(&self, n: &SyntaxNode) -> Option<&'a WithRegion> {
        self.region.filter(|r| r.holds(n))
    }

    /// What the checker recorded for the name `n`.
    pub(super) fn raw_res(&self, n: &SyntaxNode) -> Option<&'a Res> {
        let checked: &'a CheckResult = self.checked;
        self.recorded(n, &checked.resolutions, |r| &r.resolutions)
    }

    /// What is recorded for `n`: in the map of the region for the code the checker wrote out, else in the map of the file.
    /// The region's tree holds a copy of the file around that code, so a walk from it to its routine meets both.
    fn recorded<T>(
        &self,
        n: &SyntaxNode,
        file: &'a crate::check::posmap::PosMap<T>,
        region: impl Fn(&'a WithRegion) -> &'a crate::check::posmap::PosMap<T>,
    ) -> Option<&'a T> {
        let (f, start, end) = key(self.file, n);
        let Some(r) = self.region_of(n) else {
            return file.get(&(f, start, end));
        };
        match r.file_range(start, end) {
            Some((start, end)) => file.get(&(f, start, end)),
            None => region(r).get(&(f, start, end)),
        }
    }

    /// The type the checker recorded for the expression `n`.
    pub(super) fn raw_ty(&self, n: &SyntaxNode) -> Option<&'a Ty> {
        let checked: &'a CheckResult = self.checked;
        self.recorded(n, &checked.types, |r| &r.types)
    }

    /// Where the code of `n` starts in the file.
    pub(super) fn file_offset(&self, n: &SyntaxNode) -> usize {
        let at = usize::from(n.text_range().start());
        self.region_of(n).map_or(at, |r| r.origin(at))
    }

    /// [`significant_span`] of the code of `n`, in the file.
    pub(super) fn file_span(&self, n: &SyntaxNode) -> Option<(usize, usize)> {
        let (start, end) = significant_span(n)?;
        Some(match self.region_of(n) {
            Some(r) => (r.origin(start), r.origin(end.saturating_sub(1)) + 1),
            None => (start, end),
        })
    }
}
