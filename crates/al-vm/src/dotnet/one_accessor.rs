//! A .NET property the runtime type overrides with one accessor only, read or written through the other accessor, which
//! it keeps from the declaration it overrides (al-runner issue 10182; assumption `dotnet-one-accessor-override`, corpus pull
//! request 1893, tests/al-language-onprem-dotnet/dotnet/dotnet/XmlSetterOnlyOverride.al and OneAccessorOverride.al, the
//! same values on BC 27.5, 28.5 and 29.0). Before the call, `permitted` lets the helper take that accessor only for a
//! measured cell (`MEASURED`): the runtime type, the member as .NET spells it and the declared type of the receiver
//! variable, each by equality; every other cell stays not found, as on main, and its accessor never runs. After the call,
//! `gate` marks the assumption when the helper took the permitted accessor (`walked`). Entry points: `permitted`, `gate`.

use al_builtins::assumptions::{Assumption, assume};
use al_host::dotnet::Accessor;

use super::unsupported;
use crate::Signal;

/// The measured cells: (runtime type, member, accessor, the declared types of the receiver variable). Each cell is measured
/// in property form and in call form (`X.M` and `X.M()` for a read, `X.M := V` and `X.M(V)` for a write).
const MEASURED: [(&str, &str, Accessor, &[&str]); 6] = [
    // XmlSetterOnlyOverride.al:42 (XmlAttribute variable), :57 (XmlNode variable): the attribute's value, unescaped.
    (
        "System.Xml.XmlAttribute",
        "InnerText",
        Accessor::Get,
        &["System.Xml.XmlAttribute", "System.Xml.XmlNode"],
    ),
    // :72, :87: the value, escaped.
    (
        "System.Xml.XmlAttribute",
        "InnerXml",
        Accessor::Get,
        &["System.Xml.XmlAttribute", "System.Xml.XmlNode"],
    ),
    // :102 (XmlDocument variable), :115 (XmlNode variable): the text of the whole document.
    (
        "System.Xml.XmlDocument",
        "InnerText",
        Accessor::Get,
        &["System.Xml.XmlDocument", "System.Xml.XmlNode"],
    ),
    // :130, on an XmlDataDocument variable only.
    (
        "System.Xml.XmlDataDocument",
        "InnerText",
        Accessor::Get,
        &["System.Xml.XmlDataDocument"],
    ),
    // OneAccessorOverride.al:171 (own variable), :187 (PipeStream variable): PipeStream's getter, `Byte`.
    (
        "System.IO.Pipes.AnonymousPipeServerStream",
        "ReadMode",
        Accessor::Get,
        &[
            "System.IO.Pipes.AnonymousPipeServerStream",
            "System.IO.Pipes.PipeStream",
        ],
    ),
    // :203, :225 (SortedList variable): SortedList's setter on the wrapper, no error; :241 below Count raises
    // ArgumentOutOfRangeException (its AL error: `invoke_exception`, Shape::BaseSetter). The FileWebRequest Headers cells
    // (:57-143) are not served: the policy refuses the type before any member (touches the network).
    (
        "System.Collections.SortedList+SyncSortedList",
        "Capacity",
        Accessor::Set,
        &["System.Collections.SortedList"],
    ),
];

/// The accessor the helper may take from a base declaration for this call (`DotNetSession::permit_walk`): the cell's, when
/// the call is a measured cell. `declared` is the declared type of the receiver variable, `None` when the receiver is the
/// result of another DotNet call (no cell measures that).
pub(super) fn permitted(clr_type: &str, declared: Option<&str>, member: &str) -> Option<Accessor> {
    let declared = declared?;
    MEASURED
        .iter()
        .find(|&&(ty, m, _, decls)| ty == clr_type && m == member && decls.contains(&declared))
        .map(|&(_, _, a, _)| a)
}

/// Marks the assumption when the helper took the permitted accessor; a reply with no walked accessor passes untouched. A
/// walked accessor that was not permitted (a helper that ignores the permission) is refused.
pub(super) fn gate(walked: Option<Accessor>, permitted: Option<Accessor>, shown: &str) -> Result<(), Signal> {
    match walked {
        None => Ok(()),
        Some(a) if Some(a) == permitted => {
            assume(Assumption::DotNetOneAccessorOverride);
            Ok(())
        }
        Some(_) => unsupported(format!(
            "DotNet {shown}: a property accessor from a base declaration that was not permitted"
        )),
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_walked_accessor_that_was_not_permitted_refuses() {
        assert!(matches!(
            gate(Some(Accessor::Set), None, "T.M"),
            Err(Signal::Unsupported(_))
        ));
        assert!(matches!(
            gate(Some(Accessor::Set), Some(Accessor::Get), "T.M"),
            Err(Signal::Unsupported(_))
        ));
        assert!(gate(None, None, "T.M").is_ok());
    }

    #[test]
    fn only_measured_cells_are_permitted() {
        let cell = permitted(
            "System.Collections.SortedList+SyncSortedList",
            Some("System.Collections.SortedList"),
            "Capacity",
        );
        assert_eq!(cell, Some(Accessor::Set));
        assert_eq!(
            permitted(
                "System.Xml.XmlDataDocument",
                Some("System.Xml.XmlDocument"),
                "InnerText"
            ),
            None
        );
        assert_eq!(permitted("System.Xml.XmlAttribute", None, "InnerText"), None);
        assert_eq!(
            permitted("System.Xml.XmlAttribute", Some("System.Xml.XmlAttribute"), "innertext"),
            None
        );
    }
}
