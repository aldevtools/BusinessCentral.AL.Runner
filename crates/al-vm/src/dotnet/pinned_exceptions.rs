//! The .NET exceptions whose error text AL sees is pinned: `A call to <type>[.<member>] failed with this message: <.NET
//! message>` with code `DotNetInvoke:<exception name without "Exception">` (ADR-014 section 7). Moved out of `dotnet_apply`.
//!
//! The .NET exceptions whose error text AL sees is pinned (`A call to ... failed with this
//! message:`). Entry points: `signal`.

use al_builtins::native::Signal;
use al_builtins::value::Value;
use al_host::dotnet::DotNetException;

use super::registry::MemberKind;
use super::xml_errors::xml_load_member;

/// `Err` with the error AL sees when the exception `e` of `clr_type.member` is pinned; `Ok` when it is not (the caller refuses).
pub(super) fn signal(
    kind: MemberKind,
    is_static: bool,
    clr_type: &str,
    member: &str,
    values: &[Value],
    e: &DotNetException,
) -> Result<(), Signal> {
    // Pinned for the MailAddress constructor only, exactly these two exception types:
    // corpus:"LT AF MailAddress"/AF_MailAddress_Invalid_NoAt (Format),
    // corpus:"LT AF MailAddress"/AF_MailAddress_Invalid_Empty, corpus:"LT AF MailAddress"/AF_MailAddress_Invalid_TwoAt (Argument, Format). Any other exception stays a refusal (not pinned).
    if kind == MemberKind::Construct && clr_type.eq_ignore_ascii_case("System.Net.Mail.MailAddress") {
        let code = match e.clr_type.as_str() {
            "System.FormatException" => Some("DotNetInvoke:Format"),
            "System.ArgumentException" => Some("DotNetInvoke:Argument"),
            _ => None,
        };
        if let Some(code) = code {
            return al_builtins::native::raise(
                format!("A call to {clr_type} failed with this message: {}", e.message),
                code,
            );
        }
    }
    // `new System.Uri(text)` of a text that is no URI (UriFormatException, as System Application Uri.IsValidUri meets
    // it), and XmlDocument.LoadXml of a text with no root element (XmlException): the error AL sees is `A call to
    // <type>[.<member>] failed with this message: <.NET message>`, code `DotNetInvoke:UriFormat` / `DotNetInvoke:Xml`,
    // caught by a TryFunction and by Codeunit.Run (onprem-dotnet corpus:"LT WD TryFunction DotNet Error",
    // corpus branch al-runtime-rs-staging-1030c, al-runner issue 6305). XmlDocument.Load and LoadXml raise any XmlException
    // in the same form (corpus:"LT AE XmlDocument Load Errors"/LoadXml_NotXml, corpus:"LT AE XmlDocument Load Errors"/Load_EmptyStream). Other
    // exceptions of these members stay refused.
    let pinned = match (kind, e.clr_type.as_str()) {
        (MemberKind::Construct, "System.UriFormatException") if clr_type.eq_ignore_ascii_case("System.Uri") => {
            Some((clr_type.to_string(), "DotNetInvoke:UriFormat"))
        }
        (MemberKind::Call, "System.Xml.XmlException") if clr_type.eq_ignore_ascii_case("System.Xml.XmlDocument") => {
            xml_load_member(member).map(|m| (format!("{clr_type}.{m}"), "DotNetInvoke:Xml"))
        }
        // XML Buffer.LoadFromText of text that is not well formed, or of an empty text: the XmlException of
        // `XmlTextReaderImpl.Read` reaches AL as `A call to System.Xml.XmlTextReaderImpl.Read failed with this message: ...`
        // (corpus:"XB Load Tests"/XmlBuffer_LoadFromText_Invalid_Raises; BC 27.5, 28.5, 29.0).
        (MemberKind::Call, "System.Xml.XmlException")
            if clr_type.eq_ignore_ascii_case("System.Xml.XmlTextReaderImpl") && member.eq_ignore_ascii_case("Read") =>
        {
            Some((format!("{clr_type}.Read"), "DotNetInvoke:Xml"))
        }
        // `new Regex(pattern)` and `new Regex(pattern, options, timeout)` of a pattern that does not parse, from any caller (the
        // three-argument one is what System Application's Regex codeunit calls): the constructor names the type only, code
        // `DotNetInvoke:RegexParse`; a TryFunction answers false and asserterror catches it. The two-argument
        // `Regex(String, RegexOptions)` is not measured (corpus pull request 2057, ErTRuntimeErrors.al Regex_*,
        // RegexCtorParseError.al Ctor_*, assumption dotnet-regex-parse-exception).
        (MemberKind::Construct, "System.Text.RegularExpressions.RegexParseException")
            if clr_type.eq_ignore_ascii_case("System.Text.RegularExpressions.Regex")
                && matches!(values.len(), 1 | 3) =>
        {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::DotNetRegexParseException);
            Some((clr_type.to_string(), "DotNetInvoke:RegexParse"))
        }
        // The Position of a MemoryStream JsonObject.ReadFrom closed (corpus:"LT Y51 DotNet Builtin Args":
        // DotNetMemoryStream_JsonObjectReadFrom `pos_after_json`).
        (MemberKind::Get, "System.ObjectDisposedException")
            if clr_type.eq_ignore_ascii_case("System.IO.MemoryStream") && member.eq_ignore_ascii_case("Position") =>
        {
            Some((format!("{clr_type}.Position"), "DotNetInvoke:ObjectDisposed"))
        }
        _ => None,
    };
    if let Some((called, code)) = pinned {
        return al_builtins::native::raise(
            format!("A call to {called} failed with this message: {}", e.message),
            code,
        );
    }
    // System.Enum.Parse(type, name) of a name that is not a member (also one in another case): writer TV, corpus
    // branch al-runtime-rs-staging-tv 8ae7ac0b, corpus:"LT BB GetDotNetType"
    // TV_EnumParse_GetDotNetTypeOfUnassignedX509ContentType (assumption dotnet-type-unassigned-enum).
    if kind == MemberKind::Call
        && is_static
        && clr_type.eq_ignore_ascii_case("System.Enum")
        && member.eq_ignore_ascii_case("Parse")
        && values.len() == 2
        && e.clr_type == "System.ArgumentException"
        && e.message.starts_with("Requested value '")
    {
        // Pinned by corpus:"LT BB GetDotNetType" TV_GetDotNetType_UnassignedEnumVariables, TV_EnumParse_GetDotNetTypeOfUnassignedX509ContentType (was assumption `dotnet-type-unassigned-enum`).
        return al_builtins::native::raise(
            format!("A call to System.Enum.Parse failed with this message: {}", e.message),
            "DotNetInvoke:Argument",
        );
    }
    // Encoding.GetEncoding: the sidecar registers the code-page provider, as BC's server answers code pages
    // (corpus tests/al-language-onprem-dotnet/dotnet/dotnet/RaEncodingCodePages.al:115, :131, :152, :244).
    // Pinned failures: a code page out of range (ArgumentOutOfRange, :168 and :244, 99999) and an unknown
    // name (Argument, :168). A code page in range that .NET has no data for (NotSupported) is not pinned.
    if clr_type.eq_ignore_ascii_case("System.Text.Encoding") && member.eq_ignore_ascii_case("GetEncoding") {
        let code = match (e.clr_type.as_str(), values.first()) {
            ("System.ArgumentOutOfRangeException", Some(Value::Integer(_))) => Some("DotNetInvoke:ArgumentOutOfRange"),
            ("System.ArgumentException", Some(Value::Text(_) | Value::Code(_))) => Some("DotNetInvoke:Argument"),
            _ => None,
        };
        if let Some(code) = code {
            return al_builtins::native::raise(
                format!(
                    "A call to {clr_type}.GetEncoding failed with this message: {}",
                    e.message
                ),
                code,
            );
        }
    }
    rsa_key_xml(kind, clr_type, member, values, e)?;
    zip_archive(kind, clr_type, member, e)
}

/// .NET's two messages for a missing element (corpus PR 2774, the `*_ModulusMissing` and `*_ExponentMissing` cells).
const RSA_KEY_ELEMENT_MISSING: [&str; 2] = [
    "Input string does not contain a valid encoding of the 'RSA' 'Modulus' parameter.",
    "Input string does not contain a valid encoding of the 'RSA' 'Exponent' parameter.",
];

/// `FromXmlString` of an RSA key that does not parse (corpus PR 2774, codeunit "NET RSA Key Xml Tests", assumption
/// `dotnet-rsa-key-xml-error`): XML that cannot be read, a key without `Modulus` or `Exponent`, a part that is not Base64.
/// The text holds `FromXmlString` whatever letter case AL writes (corpus PR 2802, codeunit "LT Rsa FromXml Member Case").
/// An error of the crypto library itself (another exception type, or a `CryptographicException` of another kind) stays refused.
fn rsa_key_xml(
    kind: MemberKind,
    clr_type: &str,
    member: &str,
    values: &[Value],
    e: &DotNetException,
) -> Result<(), Signal> {
    let rsa = [
        "System.Security.Cryptography.RSAWrapper",
        "System.Security.Cryptography.RSACryptoServiceProvider",
    ];
    if kind != MemberKind::Call
        || !rsa.iter().any(|c| clr_type.eq_ignore_ascii_case(c))
        || !member.eq_ignore_ascii_case("FromXmlString")
        || values.len() != 1
    {
        return Ok(());
    }
    let code = match e.clr_type.as_str() {
        "System.FormatException" => "DotNetInvoke:Format",
        // The XML reader's own error is the inner exception.
        "System.Security.Cryptography.CryptographicException"
            if e.inner.first().is_some_and(|(t, _)| t == "System.Xml.XmlException")
                || RSA_KEY_ELEMENT_MISSING.contains(&e.message.as_str()) =>
        {
            "DotNetInvoke:Cryptographic"
        }
        _ => return Ok(()),
    };
    al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::DotNetRsaKeyXmlError);
    al_builtins::native::raise(
        format!(
            "A call to {clr_type}.FromXmlString failed with this message: {}",
            e.message
        ),
        code,
    )
}

/// System.IO.Compression.ZipArchive in Create mode (corpus:"LT Y44 Zip Create Mode", corpus PR
/// 962): a CreateEntry while an entry stream is still open (IOException, Zip_OpenKeptInVariable_SecondCreate corpus:"LT Y44 Zip Create Mode"/Zip_OpenKeptInVariable_SecondCreate), Entries
/// in Create mode, also after Dispose (NotSupportedException, Zip_EntriesInCreateMode corpus:"LT Y44 Zip Create Mode"/Zip_EntriesInCreateMode), and a CreateEntry after
/// Dispose (ObjectDisposedException, Zip_CreateEntry_AfterDispose corpus:"LT Y44 Zip Create Mode"/Zip_CreateEntry_AfterDispose). Other exceptions of these members stay refused.
fn zip_archive(kind: MemberKind, clr_type: &str, member: &str, e: &DotNetException) -> Result<(), Signal> {
    if !clr_type.eq_ignore_ascii_case("System.IO.Compression.ZipArchive") {
        return Ok(());
    }
    let is = |m: &str| member.eq_ignore_ascii_case(m);
    let (name, code) = match (kind, e.clr_type.as_str()) {
        (MemberKind::Call, "System.IO.IOException") if is("CreateEntry") => ("CreateEntry", "DotNetInvoke:IO"),
        (MemberKind::Call, "System.ObjectDisposedException") if is("CreateEntry") => {
            ("CreateEntry", "DotNetInvoke:ObjectDisposed")
        }
        // `ZipArchive.Entries.Count` reads the property, `foreach ... in ZipArchive.Entries()` calls it.
        (MemberKind::Get | MemberKind::Call, "System.NotSupportedException") if is("Entries") => {
            ("Entries", "DotNetInvoke:NotSupported")
        }
        _ => return Ok(()),
    };
    al_builtins::native::raise(
        format!(
            "A call to System.IO.Compression.ZipArchive.{name} failed with this message: {}",
            e.message
        ),
        code,
    )
}
