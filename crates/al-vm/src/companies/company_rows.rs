//! What a Delete or a Rename of a Company row does to the company it names. The one place where a name from a record buffer
//! becomes the name of a company: the key of the row ignores trailing blanks, so `'My Company '` deletes and renames the
//! row "My Company", and its data, its marks and the refusals are those of that company. What is called from here compares
//! names exactly.
//!
//! Entry points: `Session::before_company_row_delete`, `after_company_row_delete`, `refuse_selected_company_rename`,
//! `after_company_row_rename`.

use crate::Session;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::collation::without_trailing_blanks;
use al_builtins::native::{Signal, text_of, unsupported};
use al_builtins::value::Value;
use al_data::TableDef;

/// The name a Company row holds in a record buffer.
fn spelled(row: &[Value]) -> String {
    row.first().and_then(text_of).unwrap_or_default().to_string()
}

impl Session {
    /// The company whose row the name `spelled` of a record buffer finds. The row of the test session's own company under a
    /// name with trailing blanks is not measured: there the name stays as it is, which is no company, so the row goes and
    /// the session keeps its data.
    fn company_of_row<'a>(&self, spelled: &'a str) -> &'a str {
        let name = without_trailing_blanks(spelled);
        if !self.works_elsewhere() && name == &*self.cx.company {
            return spelled;
        }
        name
    }

    /// Before a Company row goes: the session company's row stays (not pinned). A company deleted
    /// with or without triggers takes its data with it and a new company of the name starts empty
    /// (record/TestChangeCompanyFiltersCopyDeleteContracts.al:170-212 with triggers, :425-461
    /// DeleteWithoutTriggers_OfACompanyWithRows_RemovesTheCompany_AndANewOneStartsEmpty without).
    /// A session in another company does not delete the row of the test's company either: the test goes on in it.
    pub(crate) fn before_company_row_delete(&self, row: &[Value]) -> Result<(), Signal> {
        let spelled = spelled(row);
        let name = self.company_of_row(&spelled);
        let of_the_test = self.works_elsewhere() && self.companies.first().is_some_and(|c| c == name);
        if of_the_test || (!self.cx.company.is_empty() && name == &*self.cx.company) {
            return unsupported("Delete of the session company's row in the Company table (not pinned)");
        }
        Ok(())
    }

    /// The company whose data a Delete or Rename that went through takes along. A name with trailing blanks is assumption
    /// `company-row-name-trailing-blank`.
    fn company_acted_on<'a>(&self, spelled: &'a str) -> &'a str {
        let name = self.company_of_row(spelled);
        if name != spelled {
            assume(Assumption::CompanyRowNameTrailingBlank);
        }
        name
    }

    /// After a Company row went: the company's rows are gone.
    pub(crate) fn after_company_row_delete(&mut self, row: &[Value]) {
        let spelled = spelled(row);
        let name = self.company_acted_on(&spelled);
        // The mark only keeps a refusal, so it also covers the row `company_of_row` leaves as spelled.
        self.note_company_gone(without_trailing_blanks(&spelled));
        self.store.drop_company(name);
        self.forget_full_copy(name);
    }

    /// A Rename of the Company row of a company `--companies` selected is refused (ADR-046), and so is one of the
    /// session company's row in install code. The test session's rename through a name with trailing blanks is not.
    pub(crate) fn refuse_selected_company_rename(&self, old: &[Value], new: &[Value]) -> Result<(), Signal> {
        let (from, to) = (spelled(old), spelled(new));
        let from = match self.works_elsewhere() {
            true => self.company_of_row(&from),
            false => &from,
        };
        if from == to {
            return Ok(());
        }
        if self.companies.iter().any(|company| company == from) {
            return unsupported(format!(
                "renaming selected company {from} under --companies is not supported (ADR-046)"
            ));
        }
        // No corpus test pins a rename of the current company; in install code it would leave the copies of the
        // install baseline reading different rows (issue 9244).
        if self.install_scope && from == self.host.identity.company_name() {
            return unsupported(format!(
                "renaming the session company {from} in install code is not supported (ADR-046)"
            ));
        }
        Ok(())
    }

    /// After a Company row got another key: the company takes its data with it
    /// (record/TestChangeCompanyFiltersCopyDeleteContracts.al:170-212).
    pub(crate) fn after_company_row_rename(&mut self, old: &[Value], new: &[Value]) {
        let (from, to) = (spelled(old), spelled(new));
        self.note_company_gone(without_trailing_blanks(&from));
        let from = self.company_acted_on(&from);
        self.store.rename_company(from, &to);
        if self.forget_full_copy(from) {
            self.full_copies.insert(to);
        }
    }

    /// Takes the company `name` from the full copies of the session company, however its copy was spelled. Whether it was one.
    fn forget_full_copy(&mut self, name: &str) -> bool {
        let before = self.full_copies.len();
        self.full_copies.retain(|copy| without_trailing_blanks(copy) != name);
        self.full_copies.len() < before
    }

    /// Whether a Delete or Rename of a row of `t` is one of a company.
    pub(crate) fn is_company_row(&self, t: &TableDef, temporary: bool) -> bool {
        !temporary && self.is_company_table(t)
    }
}
