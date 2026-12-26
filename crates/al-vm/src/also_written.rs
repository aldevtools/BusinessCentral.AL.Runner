//! The tables the runtime writes itself along with a row operation or a builtin call of AL, beyond the row or the table the
//! statement names: for a static reach (al-testrun `ReachIndex::changed_tables`). Each arm names the code that writes. A new
//! write of a second table gets its arm here. Entry points: `also_written_by_row`, `also_written_by_call`, `AlsoWritten`.

use al_builtins::library_kind::LibraryKind;
use al_builtins::record_op::RecordOp;
use al_builtins::value::RtType;
use al_ir as ir;

/// What the runtime writes itself.
#[derive(Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord)]
pub enum AlsoWritten {
    /// The tables with rows that relate to a row of this table object, which is renamed ([`crate::tables_a_rename_rewrites`]).
    RelatedTo(u32),
    /// The platform table of this number, where the program holds it.
    Platform(u32),
    /// Every table that holds its rows per company.
    CompanyData,
}

use AlsoWritten::{CompanyData, Platform, RelatedTo};

/// What the runtime writes when AL inserts, modifies, deletes or renames a stored row of table object `table`, whose head
/// is `head`. `op` is `Insert`, `Modify`, `Delete` or `Rename`; the set forms do what the row form does.
pub fn also_written_by_row(head: &ir::ObjectHead, table: u32, op: RecordOp) -> Vec<AlsoWritten> {
    let mut out = Vec::new();
    if op == RecordOp::Rename {
        // `Session::propagate_rename` and `Session::move_record_links`.
        out.extend([RelatedTo(table), Platform(crate::RECORD_LINK)]);
    }
    match (head.id, op) {
        // usertable.rs `user_after_insert`, `user_before_modify`.
        (Some(crate::usertable::USER), RecordOp::Insert | RecordOp::Modify) => {
            out.push(Platform(crate::usertable::USER_PROPERTY));
        }
        // usertable.rs `user_after_delete`.
        (Some(crate::usertable::USER), RecordOp::Delete) => out.extend([
            Platform(crate::usertable::USER_PROPERTY),
            Platform(crate::usertable::ACCESS_CONTROL),
        ]),
        // companies.rs `after_company_row_delete`, records/op_inner.rs `rename_company`.
        (Some(crate::companies::COMPANY_TABLE), RecordOp::Delete | RecordOp::Rename) => out.push(CompanyData),
        // platform/profiles.rs `profile_after_rename`.
        (Some(crate::platform::profiles::ALL_PROFILE), RecordOp::Rename) => {
            out.push(Platform(crate::platform::profiles::TENANT_PROFILE_PAGE_METADATA));
        }
        // platform/profile_settings.rs `tenant_profile_setting_check`; it writes nothing on a Rename.
        (
            Some(crate::platform::profile_settings::TENANT_PROFILE_SETTING),
            RecordOp::Insert | RecordOp::Modify | RecordOp::Delete,
        ) => out.push(Platform(crate::platform::profiles::ALL_PROFILE)),
        // tenant_set_delete.rs `tenant_set_cascade_apply`.
        (Some(crate::platform::TENANT_PERMISSION_SET), RecordOp::Delete) => out.extend([
            Platform(crate::platform::TENANT_PERMISSION),
            Platform(crate::platform::TENANT_PERMISSION_SET_REL),
        ]),
        _ => {}
    }
    // records/delete_all_media.rs `media_after_delete`.
    if op == RecordOp::Delete && head.table.as_ref().is_some_and(holds_media) {
        out.extend([
            Platform(crate::permissions::TENANT_MEDIA),
            Platform(crate::permissions::TENANT_MEDIA_SET),
        ]);
    }
    out
}

/// Whether a row of `t` can hold a Media or a MediaSet.
fn holds_media(t: &ir::Table) -> bool {
    let media = |f: &ir::Field| matches!(f.ty, RtType::Library(LibraryKind::Media | LibraryKind::MediaSet));
    t.fields.iter().any(media)
}

/// What the runtime writes when AL calls builtin `kind.method`. The calls whose written table is not known at all are the
/// reach's own (al-testrun `builtin_class.rs`).
pub fn also_written_by_call(kind: &str, method: &str) -> &'static [AlsoWritten] {
    match (kind, method) {
        // user_password.rs.
        ("Database", "SetUserPassword" | "ChangeUserPassword") => &[Platform(crate::usertable::USER_PROPERTY)],
        // companies.rs: the Company row, and a copy of every row of the source company.
        ("Database", "CopyCompany") => &[Platform(crate::companies::COMPANY_TABLE), CompanyData],
        // http_prompt.rs: an "Always" answer to the prompt.
        ("HttpClient", "Get" | "Post" | "Put" | "Patch" | "Delete" | "Send") => {
            &[Platform(crate::http_prompt::NAV_APP_SETTING)]
        }
        // pages/open/saved_row.rs: only a static Report.RunModal(Id) writes the row (`static_run_modal_read`).
        ("Report", "RunModal") => &[Platform(crate::pages::OBJECT_OPTIONS)],
        _ => &[],
    }
}
