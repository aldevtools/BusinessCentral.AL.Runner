//! Record operations of a session with no company chosen (`OnInstallAppPerDatabase` runs with `CompanyName()` empty):
//! which of them a per-company table answers, which raise BC's "You must choose a company" error, and which refuse.

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_ir as ir;

/// What BC does with a FlowField of a record that names no company.
#[derive(Clone, Copy, PartialEq)]
enum Calculated {
    /// It reads no per-company table.
    Answers,
    /// The choose-company error with the caption of this table.
    Raises(usize),
    /// The whole install fails: no AL code catches it. A condition on FlowField `field` of `table`, which is not per company.
    EndsInstall {
        table: usize,
        field: usize,
    },
    NotMeasured,
}

impl Calculated {
    /// Two FlowFields of one calculation: one that answers changes nothing, and no cell says which of two failures comes first.
    fn and(self, other: Calculated) -> Calculated {
        match (self, other) {
            (Calculated::Answers, only) | (only, Calculated::Answers) => only,
            (one, two) if one == two => one,
            (one @ Calculated::EndsInstall { .. }, Calculated::EndsInstall { .. }) => one,
            _ => Calculated::NotMeasured,
        }
    }
}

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
        if !self.stored_rows_without_a_company(t, rec) || !touches_rows {
            return Ok(());
        }
        match record_company.is_empty() {
            true => self.read_with_no_company(t, method, args),
            false => self.read_of_a_named_company(t, method, rec, args),
        }
    }

    /// Whether `rec` is a stored record of a per-company table in a session with no company.
    fn stored_rows_without_a_company(&self, t: &TableDef, rec: &Rec) -> bool {
        self.cx.company.is_empty() && t.per_company && !rec.borrow().temporary
    }

    /// `FieldRef.CalcField` does not pass the gate. On a record that names no company it fails as `CalcFields` does
    /// (assumption `install-named-company-reads`); every other shape keeps its answer.
    pub(crate) fn field_ref_calc_with_no_company(&self, rec: &Rec, t: &TableDef, field: usize) -> Result<(), Signal> {
        if !self.stored_rows_without_a_company(t, rec) || !self.cx_for(rec, t)?.company.is_empty() {
            return Ok(());
        }
        match self.calculated_with_no_company(t.object as usize, field, &[]) {
            Calculated::Raises(table) => Err(self.assumed_choose_a_company(table)),
            Calculated::EndsInstall {
                table,
                field: of_source,
            } => self.refused_install_ends("FieldRef.CalcField", t, field, (table, of_source)),
            Calculated::Answers | Calculated::NotMeasured => Ok(()),
        }
    }

    /// What BC does with the FlowField `field` of a row of `table` that no company was named for (the cells without a company of
    /// assumption `install-named-company-reads`): a FlowField of the same row that a condition compares with is calculated
    /// first and decides when it raises the error; then a per-company source table raises it; a condition on a FlowField of a
    /// source table that is not per company ends the install when that FlowField fails. A value taken from a FlowField, and a
    /// compared FlowField that would end the install, are not measured. `path` holds the FlowFields that ask.
    fn calculated_with_no_company(&self, table: usize, field: usize, path: &[(usize, usize)]) -> Calculated {
        let Some(calc) = &self.schema(table).fields[field].calc else {
            return Calculated::Answers;
        };
        if path.contains(&(table, field)) {
            return Calculated::NotMeasured;
        }
        let path = [path, &[(table, field)]].concat();
        let is_flowfield = |table: usize, field: usize| self.schema(table).fields[field].calc.is_some();
        if calc.field.is_some_and(|f| is_flowfield(calc.table, f)) {
            return Calculated::NotMeasured;
        }
        let compared = calc.conds.iter().fold(Calculated::Answers, |so_far, c| match c.value {
            ir::CalcValue::Field(f) => so_far.and(self.calculated_with_no_company(table, f, &path)),
            ir::CalcValue::UpperLimit(f) | ir::CalcValue::FieldFilter(f) if is_flowfield(table, f) => {
                Calculated::NotMeasured
            }
            // No cell without a company has `field(upperlimit(filter()))`.
            ir::CalcValue::UpperLimitOfFilter(_) => Calculated::NotMeasured,
            _ => so_far,
        });
        match compared {
            Calculated::Answers => {}
            // No cell measures a compared FlowField that ends the install.
            Calculated::EndsInstall { .. } => return Calculated::NotMeasured,
            other => return other,
        }
        if self.engine.tables[calc.table].as_ref().expect("table").per_company {
            return Calculated::Raises(calc.table);
        }
        calc.conds.iter().fold(Calculated::Answers, |so_far, c| {
            so_far.and(match self.calculated_with_no_company(calc.table, c.field, &path) {
                Calculated::Raises(_) => Calculated::EndsInstall {
                    table: calc.table,
                    field: c.field,
                },
                other => other,
            })
        })
    }

    /// The refusal where [`Calculated::EndsInstall`] holds: it names the FlowField asked for and the condition that fails.
    fn refused_install_ends(
        &self,
        read: impl std::fmt::Display,
        t: &TableDef,
        field: usize,
        (table, of_source): (usize, usize),
    ) -> Result<(), Signal> {
        let asked = &self.schema(t.object as usize).fields[field].name;
        let source = &self.engine.program.objects[table].name;
        let condition = &self.schema(table).fields[of_source].name;
        unsupported(format!(
            "{read} of {}.{asked} with no company chosen: it needs {source}.{condition}, a FlowField in a condition on the DataPerCompany = false table {source} that reads a per-company table (BC: the whole install fails, and no AL code catches that; measured on a local BC)",
            t.name
        ))
    }

    fn assumed_choose_a_company(&self, table: usize) -> Signal {
        assume(Assumption::InstallNamedCompanyReads);
        must_choose_a_company(&self.table_caption(table))
    }

    /// A record that names no company: a read fails with
    /// `You must choose a company before you can access the "<table caption>" table.`
    /// Pinned for `IsEmpty` and `FindFirst` of a table without a Caption (corpus:"LT BF Install Tests"/InstallLog_RowsOfThisApp_InIdOrder,
    /// reads at corpus:"LT BF Install Writer"/TryIsEmpty, corpus:"LT BF Install Writer"/TryFindFirst; ADR-046 amendment 1, A5).
    /// `Count` of User Login rests on assumption `install-user-login-count-no-company`, the other reads and a table with a
    /// Caption on `install-named-company-reads`. The code BC gave, DB:Ok, is a Linux suspect: only
    /// `GetLastErrorCode` answers it, under assumption `no-company-read-error-code`.
    ///
    /// `CalcFields` does not read the record's own row: [`Self::calculated_with_no_company`] says what BC does. Refused: what
    /// ends the whole install, also inside a TryFunction (a Blob too), and what no cell measures (FlowFields that name two
    /// tables, a field that is no FlowField).
    fn read_with_no_company(&self, t: &TableDef, method: RecordOp, args: &[Value]) -> Result<(), Signal> {
        let refused = || {
            unsupported(format!(
                "{method} on the per-company table {} with no company chosen (BC: \"You must choose a company before you can access the ...\")",
                t.name
            ))
        };
        if method == RecordOp::CalcFields {
            let fields = field_positions(args);
            if !fields
                .iter()
                .all(|&f| self.schema(t.object as usize).fields[f].calc.is_some())
            {
                return refused();
            }
            let calculated = fields.iter().fold(Calculated::Answers, |so_far, &f| {
                so_far.and(self.calculated_with_no_company(t.object as usize, f, &[]))
            });
            return match calculated {
                Calculated::Answers => {
                    assume(Assumption::InstallNamedCompanyReads);
                    Ok(())
                }
                Calculated::Raises(table) => Err(self.assumed_choose_a_company(table)),
                Calculated::EndsInstall {
                    table,
                    field: of_source,
                } => {
                    let asked = fields.iter().copied().find(|&f| {
                        matches!(
                            self.calculated_with_no_company(t.object as usize, f, &[]),
                            Calculated::EndsInstall { .. }
                        )
                    });
                    let asked = asked.expect("a field ends the install");
                    self.refused_install_ends(method, t, asked, (table, of_source))
                }
                Calculated::NotMeasured => refused(),
            };
        }
        if method == RecordOp::Next || !is_measured_read(method, args) {
            return refused();
        }
        let caption = self.caption(t);
        let properties = &self.engine.program.objects[t.object as usize].properties;
        let has_caption = caption != t.name || properties.iter().any(|(k, _)| k.eq_ignore_ascii_case("Caption"));
        if has_caption || !matches!(method, RecordOp::IsEmpty | RecordOp::FindFirst) {
            assume(
                match method == RecordOp::Count && self.table_id(t) == Some(USER_LOGIN) {
                    true => Assumption::InstallUserLoginCountNoCompany,
                    false => Assumption::InstallNamedCompanyReads,
                },
            );
        }
        let mut error = must_choose_a_company(&caption);
        if let Signal::Error(e) = &mut error {
            e.code_read_hit = Some(Assumption::NoCompanyReadErrorCode);
        }
        Err(error)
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
    ///
    /// A FlowField that the read calculates, also to sort by it, reads its source table in the record's company, so the same holds
    /// for the source table (assumption `install-named-company-reads`). `CalcFields` also loads a Blob of the record's row there.
    fn read_of_a_named_company(&self, t: &TableDef, method: RecordOp, rec: &Rec, args: &[Value]) -> Result<(), Signal> {
        let table = t.object as usize;
        let measured = match method {
            RecordOp::CalcFields => (field_positions(args).iter())
                .all(|&f| self.schema(table).fields[f].calc.is_some() || self.is_blob_field(table, f)),
            RecordOp::Find if find_token(args) == Some("+") => true,
            _ => is_measured_read(method, args),
        };
        if !measured {
            return unsupported(format!(
                "{method} on a named company's rows of the per-company table {}, in a session with no company chosen: what BC does is not measured",
                t.name
            ));
        }
        self.refuse_rows_from_before_the_install(t, method)?;
        for source in self.per_company_flowfield_sources(t, fields_calculated_by(method, rec, args)) {
            let source = self.engine.tables[source].clone().expect("table");
            self.refuse_rows_from_before_the_install(&source, "a FlowField")?;
        }
        let pinned = matches!(method, RecordOp::IsEmpty | RecordOp::Count | RecordOp::FindFirst)
            || (method == RecordOp::Find && find_token(args) == Some("="));
        if !(self.table_id(t) == Some(USER_LOGIN) && pinned) {
            assume(Assumption::InstallNamedCompanyReads);
        }
        Ok(())
    }

    /// Refuses `read` on the table `t` of a named company when it is a Microsoft table other than User Login
    /// (`Self::read_of_a_named_company` says why).
    fn refuse_rows_from_before_the_install(&self, t: &TableDef, read: impl std::fmt::Display) -> Result<(), Signal> {
        let microsoft = self.of_microsoft_app(self.engine.program.objects[t.object as usize].app);
        if microsoft && self.table_id(t) != Some(USER_LOGIN) {
            return unsupported(format!(
                "{read} on the Microsoft table {} of a named company, in a session with no company chosen: BC's company can hold rows there that the runtime does not have",
                t.name
            ));
        }
        Ok(())
    }

    /// The per-company tables that the FlowFields among `fields` of `t` read, each once: their source tables, and those of a
    /// FlowField that a formula names itself (a condition, a value it is compared with, the field it looks up).
    fn per_company_flowfield_sources(&self, t: &TableDef, fields: Vec<usize>) -> Vec<usize> {
        let mut todo: Vec<(usize, usize)> = fields.into_iter().map(|f| (t.object as usize, f)).collect();
        let mut sources = Vec::new();
        let mut at = 0;
        while let Some(&(table, field)) = todo.get(at) {
            at += 1;
            let Some(calc) = &self.schema(table).fields[field].calc else {
                continue;
            };
            if self.engine.tables[calc.table].as_ref().expect("table").per_company && !sources.contains(&calc.table) {
                sources.push(calc.table);
            }
            let compared = calc.conds.iter().filter_map(|c| match c.value {
                ir::CalcValue::Field(f)
                | ir::CalcValue::UpperLimit(f)
                | ir::CalcValue::UpperLimitOfFilter(f)
                | ir::CalcValue::FieldFilter(f) => Some((table, f)),
                ir::CalcValue::Const(_) | ir::CalcValue::Filter(_) | ir::CalcValue::QuotedFilter(_) => None,
            });
            let of_source = calc
                .conds
                .iter()
                .map(|c| c.field)
                .chain(calc.field)
                .map(|f| (calc.table, f));
            for next in compared.chain(of_source) {
                if !todo.contains(&next) {
                    todo.push(next);
                }
            }
        }
        sources
    }

    fn schema(&self, table: usize) -> &ir::Table {
        self.engine.program.objects[table].table.as_ref().expect("table")
    }
}

/// BC's error of a read that names no company, with the caption of the table it reads.
fn must_choose_a_company(caption: &str) -> Signal {
    Signal::Error(Box::new(AlError {
        message: format!("You must choose a company before you can access the \"{caption}\" table."),
        code: al_builtins::native::UNPINNED_ERROR.into(),
        call_stack: String::new(),
        ..Default::default()
    }))
}

/// The fields a `CalcFields` names.
fn field_positions(args: &[Value]) -> Vec<usize> {
    args.iter()
        .filter_map(|a| match a {
            Value::Integer(position) => Some(*position as usize),
            _ => None,
        })
        .collect()
}

/// The fields of `rec` that `method` calculates when they are FlowFields: the ones `CalcFields` names; else the filtered ones
/// (`Get` applies no filter) and, for a read that loads a row, the ones of `SetAutoCalcFields`; a read that takes the rows in
/// order also calculates the fields of the record's own sort order (`super::flowfield_key`).
fn fields_calculated_by(method: RecordOp, rec: &Rec, args: &[Value]) -> Vec<usize> {
    let r = rec.borrow();
    let filtered = r.filters.iter().map(|f| f.field);
    let sorted_by = r.adhoc.iter().flat_map(|(_, fields)| fields.iter().copied());
    match method {
        RecordOp::CalcFields => field_positions(args),
        RecordOp::Get => r.auto_calc.clone(),
        RecordOp::Count | RecordOp::IsEmpty => filtered.collect(),
        _ => filtered.chain(r.auto_calc.iter().copied()).chain(sorted_by).collect(),
    }
}

/// The reads the probe of `install-named-company-reads` ran with and without a company, `CalcFields` apart (`CountApprox` arrives
/// as `Count`): `Find` only as `Find('=')` and `Find('-')`, `FindSet` and `Next` only without an argument.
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
