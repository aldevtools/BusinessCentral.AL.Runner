//! The company of the items of a MediaSet (al-runner issue 12924; assumption `media-released-after-delete-events`).
//! `MediaSet.ImportStream` stores the items in the company of the record it imports through, and `MediaSet.Count()` counts
//! the items of the company of the record it is called on: a record of one company that holds the id of a set imported
//! through a record of another company answers 0. A temporary record follows the same rule, by its `CurrentCompany`.
//!
//! Only a set all of whose items came in by `ImportStream` through records of one company has a known company
//! (`MediaStore::set_company`). Every other set keeps the count without the rule, and so do `Item`, `Remove` and a set
//! with items of two companies (measured, not served: al-runner issue 12924).

use super::*;
use crate::Frame;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::builtin_id::{BuiltinId, ids};
use al_ir as ir;

type SetId = [u8; 16];

impl Session {
    /// Builtin `id` ran on `receiver` and answered `answer`: an import notes the company of the record it went through.
    pub(crate) fn note_set_company(
        &mut self,
        id: BuiltinId,
        receiver: Option<&ir::Arg>,
        answer: &Value,
        f: &mut Frame,
    ) -> Result<(), Signal> {
        if id != ids::MEDIASET_IMPORTSTREAM_1 {
            return Ok(());
        }
        let Value::Guid(set) = *answer else {
            return Ok(());
        };
        let company = match receiver {
            Some(ir::Arg::Ref(ir::Place::Field(rec, _))) => match self.read(rec, f)? {
                Value::Record(r) if self.is_per_company(&r) => Some(self.current_company_of(&r)),
                _ => None,
            },
            _ => None,
        };
        let only_item = self.set_items(set).len() == 1;
        let mut known = self.media.set_company.borrow_mut();
        match company {
            Some(company) if only_item => {
                known.insert(set, company);
            }
            Some(company) if known.get(&set) == Some(&company) => {}
            _ => {
                known.remove(&set);
            }
        }
        Ok(())
    }

    /// Whether `MediaSet.Count()` on a field of the record `rec` that holds `set` finds none of its items, since
    /// they belong to another company.
    pub(super) fn set_of_other_company(&self, rec: &Rec, set: SetId) -> bool {
        if self.set_items(set).is_empty() || !self.is_per_company(rec) {
            return false;
        }
        let here = self.current_company_of(rec);
        let other = self
            .media
            .set_company
            .borrow()
            .get(&set)
            .is_some_and(|company| *company != here);
        if other {
            assume(Assumption::MediaReleasedAfterDeleteEvents);
        }
        other
    }

    /// The rule is measured on tables of an app with `DataPerCompany` only.
    fn is_per_company(&self, rec: &Rec) -> bool {
        let table = rec.borrow().table as usize;
        self.engine.tables[table]
            .as_ref()
            .is_some_and(|t| t.per_company && self.is_app_table(t))
    }
}
