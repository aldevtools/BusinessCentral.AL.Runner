//! Record operations of a session with no company chosen (`OnInstallAppPerDatabase` runs with `CompanyName()` empty):
//! which of them a per-company table answers, which raise BC's "You must choose a company" error, and which refuse.

use super::*;
use al_builtins::assumptions::{Assumption, assume};

/// `User Login`: the one table whose `Count` with no company is measured.
const USER_LOGIN: u32 = 9008;

impl Session {
    /// The gate of `method` on `rec`, whose company is `record_company` (`Self::cx_for`), in a session with no company.
    ///
    /// A record with no company: `IsEmpty` and `FindFirst` of a table without a Caption fail with
    /// `You must choose a company before you can access the "<table>" table.` (corpus:"LT BF Install Tests"/InstallLog_RowsOfThisApp_InIdOrder,
    /// reads at corpus:"LT BF Install Writer"/TryIsEmpty, corpus:"LT BF Install Writer"/TryFindFirst; ADR-046 amendment 1, A5).
    /// The code BC gave, DB:Ok, is a Linux suspect, so it is not pinned. `Count` of User Login fails the same way under
    /// assumption `install-user-login-count-no-company`.
    ///
    /// A record on a named company (`ChangeCompany`, `RecordRef.Open`) reads that company: `IsEmpty`, `Count`,
    /// `FindFirst` and `Find('=')` (corpus:"LT UL9 Install Read Tests"/InstallPerDatabase_UserLoginRows).
    ///
    /// Every other operation in the list below refuses.
    pub(super) fn no_company_gate(
        &self,
        t: &TableDef,
        method: RecordOp,
        rec: &Rec,
        record_company: &str,
        args: &[Value],
    ) -> Result<(), Signal> {
        if !self.cx.company.is_empty() || !t.per_company || rec.borrow().temporary {
            return Ok(());
        }
        let blank = record_company.is_empty();
        if !blank && Self::reads_the_named_company(method, args) {
            return Ok(());
        }
        let no_caption = || {
            !self.engine.program.objects[t.object as usize]
                .properties
                .iter()
                .any(|(k, _)| k.eq_ignore_ascii_case("Caption"))
        };
        if blank && matches!(method, RecordOp::IsEmpty | RecordOp::FindFirst) && no_caption() {
            return Err(choose_a_company(t));
        }
        if blank && method == RecordOp::Count && self.table_id(t) == Some(USER_LOGIN) {
            assume(Assumption::InstallUserLoginCountNoCompany);
            return Err(choose_a_company(t));
        }
        if matches!(
            method,
            RecordOp::Insert
                | RecordOp::Modify
                | RecordOp::Delete
                | RecordOp::DeleteAll
                | RecordOp::ModifyAll
                | RecordOp::Rename
                | RecordOp::Truncate
                | RecordOp::Get
                | RecordOp::Find
                | RecordOp::FindFirst
                | RecordOp::FindLast
                | RecordOp::FindSet
                | RecordOp::Next
                | RecordOp::Count
                | RecordOp::IsEmpty
                | RecordOp::CalcFields
                | RecordOp::CalcSums
        ) {
            return unsupported(format!(
                "{method} on the per-company table {} with no company chosen (BC: \"You must choose a company before you can access the ...\")",
                t.name
            ));
        }
        Ok(())
    }

    /// The reads of a record on a named company that are measured; `Find` only as `Find('=')`, also written `Find()`.
    fn reads_the_named_company(method: RecordOp, args: &[Value]) -> bool {
        match method {
            RecordOp::IsEmpty | RecordOp::Count | RecordOp::FindFirst => true,
            RecordOp::Find => match args.first() {
                None => true,
                Some(Value::Text(which)) => which.as_str() == "=",
                Some(_) => false,
            },
            _ => false,
        }
    }
}

fn choose_a_company(t: &TableDef) -> Signal {
    Signal::Error(Box::new(AlError {
        message: format!(
            "You must choose a company before you can access the \"{}\" table.",
            t.name
        ),
        code: al_builtins::native::UNPINNED_ERROR.into(),
        call_stack: String::new(),
        ..Default::default()
    }))
}
