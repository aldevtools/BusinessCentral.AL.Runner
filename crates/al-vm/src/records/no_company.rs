//! Record operations of a session with no company chosen (`OnInstallAppPerDatabase` runs with `CompanyName()` empty):
//! which of them a per-company table answers, which raise BC's "You must choose a company" error, and which refuse.

use super::*;
use al_builtins::assumptions::{Assumption, assume};

/// `User Login`: `Count` with no company is measured for it, and that no company of the corpus database holds a row of it.
const USER_LOGIN: u32 = 9008;

impl Session {
    /// The gate of `method` on `rec`, whose company is `record_company` (`Self::cx_for`), in a session with no company.
    /// A read or write that neither of the two arms answers refuses; `GetBySystemId` does not pass the gate.
    pub(super) fn no_company_gate(
        &self,
        t: &TableDef,
        method: RecordOp,
        rec: &Rec,
        record_company: &str,
        args: &[Value],
    ) -> Result<(), Signal> {
        let touches_rows = method.writes() || (Self::is_read_call(method) && method != RecordOp::GetBySystemId);
        if !self.cx.company.is_empty() || !t.per_company || rec.borrow().temporary || !touches_rows {
            return Ok(());
        }
        match record_company.is_empty() {
            true => Err(self.read_with_no_company(t, method, args)),
            false => self.read_of_a_named_company(t, method, args),
        }
    }

    /// A record that names no company: a read fails with
    /// `You must choose a company before you can access the "<table caption>" table.`
    /// Pinned for `IsEmpty` and `FindFirst` of a table without a Caption (corpus:"LT BF Install Tests"/InstallLog_RowsOfThisApp_InIdOrder,
    /// reads at corpus:"LT BF Install Writer"/TryIsEmpty, corpus:"LT BF Install Writer"/TryFindFirst; ADR-046 amendment 1, A5).
    /// `Count` of User Login rests on assumption `install-user-login-count-no-company`, the other reads and a table with a
    /// Caption on `install-named-company-reads`. The code BC gave, DB:Ok, is a Linux suspect, so it is not pinned.
    fn read_with_no_company(&self, t: &TableDef, method: RecordOp, args: &[Value]) -> Signal {
        let caption = self.caption(t);
        let properties = &self.engine.program.objects[t.object as usize].properties;
        let has_caption = caption != t.name || properties.iter().any(|(k, _)| k.eq_ignore_ascii_case("Caption"));
        if method == RecordOp::Next || !is_measured_read(method, args) {
            return Signal::unsupported(format!(
                "{method} on the per-company table {} with no company chosen (BC: \"You must choose a company before you can access the ...\")",
                t.name
            ));
        }
        if has_caption || !matches!(method, RecordOp::IsEmpty | RecordOp::FindFirst) {
            assume(
                match method == RecordOp::Count && self.table_id(t) == Some(USER_LOGIN) {
                    true => Assumption::InstallUserLoginCountNoCompany,
                    false => Assumption::InstallNamedCompanyReads,
                },
            );
        }
        Signal::Error(Box::new(AlError {
            message: format!("You must choose a company before you can access the \"{caption}\" table."),
            code: al_builtins::native::UNPINNED_ERROR.into(),
            call_stack: String::new(),
            ..Default::default()
        }))
    }

    /// A record on a named company (`ChangeCompany`, `RecordRef.Open`) reads that company's rows. Pinned for `IsEmpty`,
    /// `Count`, `FindFirst` and `Find('=')` of User Login, which holds no row
    /// (corpus:"LT UL9 Install Read Tests"/InstallPerDatabase_UserLoginRows); the reads of a company that holds rows rest on
    /// assumption `install-named-company-reads`.
    ///
    /// Any other table of a Microsoft app refuses: BC's companies hold rows from before the install there (36 of
    /// Accounting Period, corpus:"LT Company Information Values"/QG_AccountingPeriod_CorpusRows; 118 or 119 of No. Series,
    /// corpus:"LT BF Install Tests"/InstallLog_RowsOfThisApp_InIdOrder) that the runtime does not have (ADR-047 rejected).
    /// The rows of every other app's table come from install code that ran here.
    fn read_of_a_named_company(&self, t: &TableDef, method: RecordOp, args: &[Value]) -> Result<(), Signal> {
        if !is_measured_read(method, args) {
            return unsupported(format!(
                "{method} on a named company's rows of the per-company table {}, in a session with no company chosen: what BC does is not measured",
                t.name
            ));
        }
        let user_login = self.table_id(t) == Some(USER_LOGIN);
        if !user_login && self.of_microsoft_app(self.engine.program.objects[t.object as usize].app) {
            return unsupported(format!(
                "{method} on the Microsoft table {} of a named company, in a session with no company chosen: BC's company can hold rows there that the runtime does not have (ADR-047 rejected)",
                t.name
            ));
        }
        let pinned = matches!(method, RecordOp::IsEmpty | RecordOp::Count | RecordOp::FindFirst)
            || (method == RecordOp::Find && find_token(args) == Some("="));
        if !(user_login && pinned) {
            assume(Assumption::InstallNamedCompanyReads);
        }
        Ok(())
    }
}

/// The reads the probe of `install-named-company-reads` ran: `Find` only as `Find('=')` and `Find('-')`, `FindSet` and
/// `Next` only without an argument.
fn is_measured_read(method: RecordOp, args: &[Value]) -> bool {
    match method {
        RecordOp::IsEmpty | RecordOp::Count | RecordOp::FindFirst | RecordOp::FindLast | RecordOp::Get => true,
        RecordOp::Find => matches!(find_token(args), Some("=" | "-")),
        RecordOp::FindSet | RecordOp::Next => args.is_empty(),
        _ => false,
    }
}

/// The search text of a `Find`; `Find()` is `Find('=')`.
fn find_token(args: &[Value]) -> Option<&str> {
    match args.first() {
        None => Some("="),
        Some(Value::Text(which)) => Some(which.as_str()),
        Some(_) => None,
    }
}
