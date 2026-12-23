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

/// The registration a record was opened under; empty before its first use. A `clone` keeps it: the record itself, saved to be put back.
/// What makes a new record of AL code calls [`CrmOpened::into_new_record`].
#[derive(Default, Clone)]
pub struct CrmOpened(Option<(Rc<CrmRegistration>, CrmDefault)>);

impl CrmOpened {
    /// Opened under the default registration; empty without one.
    pub fn under(default: &CrmDefault) -> Self {
        CrmOpened(default.borrow().clone().map(|r| (r, default.clone())))
    }

    /// The copy of a record state becomes a new record: no move hands the source's registration on, it belongs to the default of this moment
    /// (corpus PR 2598, CrmRecordRowsAfterMove.al, the ToFresh, ToBoundB, PassByValue and Exit tests). Without a default nothing changes:
    /// the move raises (al-vm `new_crm_record_check`).
    pub fn into_new_record(&mut self) {
        if let Some((own, default)) = &mut self.0
            && let Some(now) = default.borrow().clone()
        {
            *own = now;
        }
    }

    pub fn registration(&self) -> Option<&Rc<CrmRegistration>> {
        self.0.as_ref().map(|(r, _)| r)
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
