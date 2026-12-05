//! The XmlDocument members whose XmlException AL sees as `A call to System.Xml.XmlDocument.<member> failed with this message:
//! <message>`, code `DotNetInvoke:Xml` (onprem-dotnet corpus:"LT AE XmlDocument Load Errors"/LoadXml_NotXml LoadXml_NotXml, corpus:"LT AE XmlDocument Load Errors"/Load_EmptyStream
//! Load_EmptyStream; corpus:"LT WD TryFunction DotNet Error").

/// The member's name as BC writes it in the error, for `Load` and `LoadXml`; `None` for any other member.
pub(super) fn xml_load_member(member: &str) -> Option<&'static str> {
    ["Load", "LoadXml"].into_iter().find(|m| m.eq_ignore_ascii_case(member))
}
