//! The error of a member of a DotNet variable that holds no object (code `DotNetVariableNotCreated`), where it is pinned.
//!
//! The pinned error of a member of a `DotNet` variable that holds no object
//! (`DotNetVariableNotCreated`). Entry points: `Session::not_created`.

use super::registry::MemberKind;
use super::system_environment;
use crate::{Frame, Session};
use al_builtins::dotnet_sigs::{LICENSE_UNITS_INFO, USER_INFO};
use al_builtins::native::Signal;
use al_builtins::value::Value;

/// The UserInfo members corpus PR 1612 measures on a null UserInfo, with the name the error gives.
const USER_INFO_MEMBERS: &[(&str, &str)] = &[
    (
        "ObjectId",
        "Microsoft.Dynamics.Nav.LicensingService.Model.UserInfo.ObjectId",
    ),
    (
        "AssignedPlans",
        "Microsoft.Dynamics.Nav.LicensingService.Model.UserInfo.AssignedPlans",
    ),
    ("Roles", "Microsoft.Dynamics.Nav.LicensingService.Model.UserInfo.Roles"),
    (
        "Groups",
        "Microsoft.Dynamics.Nav.LicensingService.Model.UserInfo.Groups",
    ),
];

impl Session {
    /// `Some` with the error when the instance member `member` of the declared type `ty`, on a variable that holds no object,
    /// raises a pinned error; `None` to go on (a static member of the type, or not pinned).
    ///
    /// - `X.GetType()` on an unassigned `System.Object` variable (tests/al-language-onprem-dotnet/dotnet/dotnet-interop/
    ///   corpus:"LT DotNetType OfDotNet"/GetDotNetType_DotNetVariable_FullNameNameFormatEqualsGetType#'Unassigned_error' `Unassigned_error`, after GetDotNetType(X) answered System.Object: dotnet/dotnet/BbGetDotNetType.al:364).
    /// - `CreateEntry(Path)`, the property `Entries` and `Dispose()` of System.IO.Compression.ZipArchive
    ///   (corpus:"LT Y44 Zip Create Mode"/Zip_CreateEntry_NoObject, corpus PR 962).
    /// - The property `Uri` of System.Security.Cryptography.Xml.Reference (corpus:"LT CSR Clear Xml Reference"/Clear_Reference_NeverAdded_NeverAssigned_Twice).
    /// - `ObjectId()`, `AssignedPlans()`, `Roles()` and `Groups()` of UserInfo (corpus PR 1612, merged, not in the pin; assumption
    ///   graph-no-directory-members).
    ///
    /// The text names the routine and its codeunit; outside a codeunit the object kind's spelling is not pinned.
    pub(super) fn not_created(
        &self,
        kind: MemberKind,
        member: &str,
        no_args: bool,
        ty: &str,
        f: &Frame,
    ) -> Option<Result<Value, Signal>> {
        let is = |m: &str| member.eq_ignore_ascii_case(m);
        let called = match (kind, ty) {
            (MemberKind::Call, "System.Object") if is("GetType") && no_args => "System.Object.GetType",
            (MemberKind::Call, "System.IO.Compression.ZipArchive") if is("CreateEntry") && !no_args => {
                "System.IO.Compression.ZipArchive.CreateEntry"
            }
            (MemberKind::Call, "System.IO.Compression.ZipArchive") if is("Dispose") && no_args => {
                "System.IO.Compression.ZipArchive.Dispose"
            }
            (MemberKind::Get, "System.IO.Compression.ZipArchive") if is("Entries") => {
                "System.IO.Compression.ZipArchive.Entries"
            }
            // The property Uri of a cleared Reference (corpus:"LT CSR Clear Xml Reference"/Clear_Reference_NeverAdded_NeverAssigned_Twice, step 7, AL Runner
            // issue 7394).
            (MemberKind::Get, "System.Security.Cryptography.Xml.Reference") if is("Uri") => {
                "System.Security.Cryptography.Xml.Reference.Uri"
            }
            // BC 29.0 reads NewLine of a variable never constructed; BC 27.5 and 28.5 raise
            // (Y58ServerHelpers.al SystemEnvironment_NewLine_WithoutConstructor, `#if BC29PLUS`).
            (MemberKind::Call | MemberKind::Get, system_environment::TYPE)
                if is("NewLine") && self.engine.target.as_ref().map_or(29, |t| t.bc.major) < 29 =>
            {
                system_environment::NEW_LINE
            }
            // ObjectId, AssignedPlans, Roles and Groups of a null UserInfo, called with parentheses and no arguments, also as
            // a foreach collection (corpus PR 1612, merged, not in the pin: Y93GraphNoDirectory.al UserInfo_FromGetCurrentUser_Members and
            // UserInfo_Unassigned_Members; assumption graph-no-directory-members).
            (MemberKind::Call, USER_INFO)
                if no_args && let Some((_, called)) = USER_INFO_MEMBERS.iter().find(|m| is(m.0)) =>
            {
                called
            }
            // `Sku.PrepaidUnits().Enabled()` while PrepaidUnits is null, also `Suspended()`, `Warning()` and setting
            // `Enabled`: the chain names the member alone, a variable names the full type (assumption
            // mock-graph-query-sku-members: corpus PR 3041, MockGraph_SkuInfo_New_HasEmptyValuesAndNoPrepaidUnits, and
            // corpus PR 3056, MockGraph_NullPrepaidUnits_ErrorTexts). The caller passes this type for the chain only.
            (MemberKind::Call, LICENSE_UNITS_INFO) if no_args && is("Enabled") => "Enabled",
            (MemberKind::Call, LICENSE_UNITS_INFO) if no_args && is("Suspended") => "Suspended",
            (MemberKind::Call, LICENSE_UNITS_INFO) if no_args && is("Warning") => "Warning",
            (MemberKind::Set, LICENSE_UNITS_INFO) if is("Enabled") => "Enabled",
            _ => return None,
        };
        let o = &self.engine.program.objects[f.object];
        if o.kind != al_ir::ObjKind::Codeunit || o.uncompiled {
            return Some(Err(Signal::unsupported(format!(
                "{called} on a DotNet variable that holds no object, outside a codeunit (the object kind's spelling in the error is not pinned)"
            ))));
        }
        if ty == USER_INFO {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::GraphNoDirectoryMembers);
        }
        let message = format!(
            "A DotNet variable has not been instantiated. Attempting to call {called} in CodeUnit {}: {}",
            o.name, o.routines[f.routine].name
        );
        Some(al_builtins::native::raise(message, "DotNetVariableNotCreated"))
    }
}
