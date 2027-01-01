//! A Text or Code assigned to a Media or MediaSet field through `FieldRef.Value :=`, `FieldRef.Value(..)` or `FieldRef.Validate`
//! (`Session::variant_into_field_cells`). The one owner of the rule; assumption `media-text-guid-and-tenant-media`, corpus PR 2085
//! FieldRefValueMediaReadBack.al `Forms` (every `Expect` line of `Media_Forms_*` and `MediaSet_Forms_*`) and
//! FieldRefValueMediaZeroGuid.al `ZeroKinds`/`OwnKinds` (the Text and the Guid of one id leave the same field, row and Tenant Media
//! rows behind: `text braces zero` = `guid zero`, `text own` = `guid own`).
//!
//! The text is read as `Evaluate` reads a Guid. The result is that Guid, and the assignment goes on as one of a Guid does on main
//! (the null Guid clears the field, the field's own ID or the ID of another held media keeps its value). An empty text, blanks
//! only, a text that is no GUID, one brace, parentheses inside braces and 32 digits in braces raise InvalidGuidFormat.
//! A GUID no media (no set) of the session holds is refused: BC reads the field as holding no value (`hv=No`), and what main's
//! `Media.HasValue` answers for such an ID is not that (corpus PR 2085 `text braces random`, `guid random`; probe issue
//! recorded in the pull request).

use crate::Session;
use al_builtins::fieldref_variant_cells::WrittenArg;
use al_builtins::library_kind::LibraryKind;
use al_builtins::native::{Signal, unsupported};
use al_builtins::value::{RtType, Value};

impl Session {
    /// `None` when `ty` is no Media or MediaSet field, `v` is no Text or Code, or the value is written in none of the three
    /// measured ways. A Variant raises, whatever it holds: from major 28 the Evaluate error with the input as held, before
    /// it `Invalid Conversion. Source: NavVariant, Destination: Nav<Type>.` (corpus PR 2531, FieldRefMediaWrittenForms.al
    /// `AssertEvaluate`). A value written as a Text, Code or Label, or a `FieldRef.Value()`
    /// call of a Text, is the Guid the field is assigned, an InvalidGuidFormat error, or the refusal of an ID the session
    /// holds no media for. A `FieldRef.Value()` of a Code is not measured.
    pub(crate) fn fieldref_media_text(
        &self,
        ty: &RtType,
        v: &Value,
        written: Option<WrittenArg>,
    ) -> Option<Result<Value, Signal>> {
        let (RtType::Library(kind @ (LibraryKind::Media | LibraryKind::MediaSet)), Value::Text(s) | Value::Code(s)) =
            (ty, v)
        else {
            return None;
        };
        match written {
            Some(WrittenArg::FieldRefText) => {}
            Some(WrittenArg::FieldRefFieldValue) if matches!(v, Value::Text(_)) => {}
            Some(WrittenArg::FieldRefVariant) => {
                al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::MediaTextGuidAndTenantMedia);
                let name = if matches!(kind, LibraryKind::Media) {
                    "Media"
                } else {
                    "MediaSet"
                };
                let target = self.engine.target.as_ref();
                let evaluates = al_version::fieldref_media_variant_evaluate_error(target);
                return Some(if al_builtins::assumptions::inherited_in(target, evaluates) {
                    al_builtins::native::raise(
                        format!("The value \"{}\" can't be evaluated into type {name}.", s.as_str()),
                        "Evaluate:Argument",
                    )
                } else {
                    al_builtins::native::raise(
                        format!("Invalid Conversion. Source: NavVariant, Destination: Nav{name}."),
                        "Argument",
                    )
                });
            }
            _ => return None,
        }
        let Some(Value::Guid(id)) = al_builtins::evaluate::read_text(&RtType::Guid, s.as_str()) else {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::MediaTextGuidAndTenantMedia);
            return Some(al_builtins::native::invalid_guid_format());
        };
        self.media.note_read(id);
        let held = id == [0; 16]
            || match kind {
                LibraryKind::Media => self.media.objects.borrow().contains_key(&id),
                _ => self.media.sets.borrow().contains_key(&id),
            };
        if !held {
            return Some(unsupported(
                "FieldRef.Value or Validate of a Text GUID that no media of the session holds into a Media or MediaSet field (not measured)",
            ));
        }
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::MediaTextGuidAndTenantMedia);
        Some(Ok(Value::Guid(id)))
    }
}
