//! The table connection a record of a `TableType = CRM` table was opened under. The record keeps that connection's rows, whatever happens to
//! the connection or the default afterwards (corpus PR 2581, CrmRecordMoveOrder.al G1 to G12; al-vm `crm.rs` owns the rule).

use std::cell::RefCell;
use std::rc::Rc;

/// One registration of a CRM table connection. The same name registered again is another registration.
#[derive(Debug, PartialEq, Eq)]
pub struct CrmRegistration {
    pub id: u32,
}

/// The registration of the default CRM table connection, shared by the session and the records opened in it.
pub type CrmDefault = Rc<RefCell<Option<Rc<CrmRegistration>>>>;

/// The registration a record was opened under; empty before its first use.
///
/// `Clone` does not keep it: a copy of a record state is a new record, and no move hands the source's registration on. It belongs to the
/// default of that moment (corpus PR 2598, CrmRecordRowsAfterMove.al, the ToFresh, ToBoundB, PassByValue and Exit tests). Without a default a copy that is no move of AL
/// code (a row image) keeps the registration.
#[derive(Default)]
pub struct CrmOpened(Option<(Rc<CrmRegistration>, CrmDefault)>);

impl CrmOpened {
    /// Opened under the default registration; empty without one.
    pub fn under(default: &CrmDefault) -> Self {
        CrmOpened(default.borrow().clone().map(|r| (r, default.clone())))
    }

    pub fn registration(&self) -> Option<&Rc<CrmRegistration>> {
        self.0.as_ref().map(|(r, _)| r)
    }
}

impl Clone for CrmOpened {
    fn clone(&self) -> Self {
        CrmOpened(self.0.as_ref().map(|(own, default)| {
            let now = default.borrow().clone();
            (now.unwrap_or_else(|| own.clone()), default.clone())
        }))
    }
}

impl std::fmt::Debug for CrmOpened {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        match self.registration() {
            Some(r) => write!(f, "CrmOpened({})", r.id),
            None => f.write_str("CrmOpened"),
        }
    }
}
