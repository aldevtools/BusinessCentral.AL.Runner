//! Platform tables whose writes raise "The <table> table is read-only." (code DB:Ok).

use al_builtins::record_op::RecordOp;

/// The number of the table Api Web Service.
pub(crate) const API_WEB_SERVICE: u32 = 2_000_000_193;

/// Whether `method` on a (non-temporary) row of platform table `id` raises "The <table> table is read-only.", code DB:Ok.
/// - Windows Language, Language Selection and License Permission: Insert with and without triggers, Modify and Delete of a row
///   that exists, and DeleteAll (metadata/platform-tables/AgPlatformReadOnly.al:14-55; metadata/platform-tables/
///   PtCloudTables.al:38-81). A Modify or Delete of a row that does not exist is not pinned (corpus:"LT PT Cloud Tables"/LanguageSelection_InsertModifyDelete is the
///   error of the helper's FindFirst): the caller refuses it.
/// - Feature Key: Insert with and without triggers, of an unknown ID and of a listed one in any casing, and Delete of a listed
///   row; nothing changes (corpus:"LT Y48 Feature Key Writes"). A Modify of Enabled is allowed
///   (records.rs `feature_key_read_only_change`); DeleteAll is not pinned.
/// - Metadata Permission Set Rel.: Insert, Modify and Delete of a row that exists, and DeleteAll, each through Codeunit.Run;
///   nothing changes (corpus:"LT Y59 Perm Set Rel"/Y59_Rel_Writes, corpus master 9cf26907).
/// - Api Web Service: these four, ModifyAll and Rename (assumption `api-web-service-rows`, which the caller marks).
pub(crate) fn raises(id: u32, method: RecordOp) -> bool {
    let four = matches!(
        method,
        RecordOp::Insert | RecordOp::Modify | RecordOp::Delete | RecordOp::DeleteAll
    );
    match id {
        2_000_000_045 | 2_000_000_050 | 2_000_000_043 | 2_000_000_252 => four,
        2_000_000_211 => matches!(method, RecordOp::Insert | RecordOp::Delete),
        API_WEB_SERVICE => four || matches!(method, RecordOp::ModifyAll | RecordOp::Rename),
        _ => false,
    }
}
