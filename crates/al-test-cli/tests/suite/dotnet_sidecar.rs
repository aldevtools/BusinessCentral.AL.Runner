//! The .NET sidecar and its host (ADR-014), against the real `tools/dotnet-sidecar`. These need a
//! .NET 8 runtime and SDK. Without them a test skips with a visible message; with
//! `ALRT_REQUIRE_DOTNET=1` (CI) a missing .NET fails instead, so a skip never reads as a pass.

use al_host::dotnet::*;
use al_test_cli::dotnet::{PROTOCOL, SidecarConfig, SidecarHost};
use al_testrun::dotnet_runtime::ServiceRuntime;
use std::path::{Path, PathBuf};
use std::sync::Arc;
use std::time::Duration;

fn root() -> PathBuf {
    without_verbatim_prefix(
        Path::new(env!("CARGO_MANIFEST_DIR"))
            .join("../..")
            .canonicalize()
            .unwrap(),
    )
}

/// On Windows `canonicalize` gives a verbatim path (`\\?\C:\...`), which MSBuild cannot use: it turns the `?` into `%3f`
/// in `$(MSBuildProjectExtensionsPath)`, the restore output is not found, the sidecar build fails and every test here
/// skipped (al-runner issue 7017). The plain form names the same folder.
fn without_verbatim_prefix(p: PathBuf) -> PathBuf {
    let text = p.to_string_lossy();
    let plain = match text.strip_prefix(r"\\?\UNC\") {
        Some(unc) => Some(PathBuf::from(format!(r"\\{unc}"))),
        None => text.strip_prefix(r"\\?\").map(PathBuf::from),
    };
    plain.unwrap_or(p)
}

#[test]
fn the_verbatim_prefix_of_a_windows_path_is_dropped_for_msbuild() {
    let plain = |s: &str| without_verbatim_prefix(PathBuf::from(s));
    assert_eq!(plain(r"\\?\C:\src\al-runner"), PathBuf::from(r"C:\src\al-runner"));
    assert_eq!(plain(r"\\?\UNC\server\share\x"), PathBuf::from(r"\\server\share\x"));
    assert_eq!(plain(r"C:\src"), PathBuf::from(r"C:\src"));
    assert_eq!(plain("/home/u/al-runner"), PathBuf::from("/home/u/al-runner"));
}

fn config() -> SidecarConfig {
    SidecarConfig {
        source_root: Some(root()),
        cache_dir: Some(Path::new(env!("CARGO_TARGET_TMPDIR")).join("dotnet-sidecar-cache")),
        ..Default::default()
    }
}

/// A host on the real sidecar, or `None` (skip) when this machine has no usable .NET.
fn host_with(cfg: SidecarConfig) -> Option<Arc<SidecarHost>> {
    let h = Arc::new(SidecarHost::new(cfg));
    match h.availability() {
        Ok(()) => Some(h),
        Err(why) => {
            assert!(
                std::env::var("ALRT_REQUIRE_DOTNET").is_err(),
                "ALRT_REQUIRE_DOTNET is set but .NET is unavailable: {why}"
            );
            eprintln!("SKIPPED (no usable .NET): DotNet {why}");
            None
        }
    }
}

fn host() -> Option<Arc<SidecarHost>> {
    host_with(config())
}

fn ty(name: &str) -> DotNetType {
    DotNetType {
        assembly: "netstandard".into(),
        culture: Some("neutral".into()),
        public_key_token: Some("cc7b13ffcd2ddd51".into()),
        name: name.into(),
        ..Default::default()
    }
}

fn st(name: &str) -> DotNetTarget {
    DotNetTarget::Static(ty(name))
}

fn arg(v: DotNetValue) -> DotNetArg {
    DotNetArg {
        value: v,
        by_ref: false,
    }
}

fn s(v: &str) -> DotNetArg {
    arg(DotNetValue::Str(v.into()))
}

fn handle_of(r: &DotNetReply) -> u64 {
    match &r.value {
        DotNetValue::Handle { handle, .. } => *handle,
        other => panic!("expected a handle, got {other:?}"),
    }
}

fn text_of(r: &DotNetReply) -> &str {
    match &r.value {
        DotNetValue::Str(s) => s,
        other => panic!("expected text, got {other:?}"),
    }
}

fn exception(r: Result<DotNetReply, DotNetFailure>) -> DotNetException {
    match r {
        Err(DotNetFailure::Exception(e)) => e,
        other => panic!("expected a .NET exception, got {other:?}"),
    }
}

fn refused(r: Result<DotNetReply, DotNetFailure>) -> String {
    match r {
        Err(DotNetFailure::Refused(s)) => s,
        other => panic!("expected a refusal, got {other:?}"),
    }
}

// ---- the spike's checks ------------------------------------------------------------------

#[test]
fn convert_base64_round_trip_through_real_framework_types() {
    let Some(h) = host() else { return };
    let mut sess = h.open_session(&DotNetSessionConfig::default());
    let utf8 = sess.get_property(st("System.Text.Encoding"), "UTF8").unwrap();
    let enc = handle_of(&utf8);
    let bytes = sess
        .invoke(DotNetTarget::Instance(enc), "GetBytes", vec![s("hello")])
        .unwrap();
    assert!(
        matches!(&bytes.value, DotNetValue::Handle { ty, .. } if ty == "System.Byte[]"),
        "arrays are handles"
    );
    let b = handle_of(&bytes);
    let r = sess
        .invoke(
            st("System.Convert"),
            "ToBase64String",
            vec![arg(DotNetValue::Handle {
                handle: b,
                ty: "System.Byte[]".into(),
            })],
        )
        .unwrap();
    assert_eq!(text_of(&r), "aGVsbG8=");
    // The overload with an enum argument: 12 bytes with line breaks every 76 characters is the same text.
    let r = sess
        .invoke(
            st("System.Convert"),
            "ToBase64String",
            vec![
                arg(DotNetValue::Handle {
                    handle: b,
                    ty: "System.Byte[]".into(),
                }),
                arg(DotNetValue::Enum {
                    ty: "System.Base64FormattingOptions".into(),
                    name: "InsertLineBreaks".into(),
                    ordinal: 1,
                }),
            ],
        )
        .unwrap();
    assert_eq!(text_of(&r), "aGVsbG8=");
    // And an integer for the enum.
    let r = sess
        .invoke(
            st("System.Convert"),
            "ToBase64String",
            vec![
                arg(DotNetValue::Handle {
                    handle: b,
                    ty: "System.Byte[]".into(),
                }),
                arg(DotNetValue::Int32(0)),
            ],
        )
        .unwrap();
    assert_eq!(text_of(&r), "aGVsbG8=");
    let back = sess
        .invoke(st("System.Convert"), "FromBase64String", vec![s("aGVsbG8=")])
        .unwrap();
    let r = sess
        .get_property(DotNetTarget::Instance(handle_of(&back)), "Length")
        .unwrap();
    assert_eq!(r.value, DotNetValue::Int32(5));
    sess.close();
}

#[test]
fn a_memory_stream_takes_writes_reports_its_length_and_releasing_its_handle_frees_it() {
    let Some(h) = host() else { return };
    let mut sess = h.open_session(&DotNetSessionConfig::default());
    let ms = handle_of(&sess.construct(&ty("System.IO.MemoryStream"), vec![]).unwrap());
    let w = sess
        .invoke(
            DotNetTarget::Instance(ms),
            "WriteByte",
            vec![arg(DotNetValue::Byte(65))],
        )
        .unwrap();
    assert_eq!(w.value, DotNetValue::Null, "a void method returns null");
    let len = sess.get_property(DotNetTarget::Instance(ms), "Length").unwrap();
    assert_eq!(len.value, DotNetValue::Int64(1));
    sess.set_property(DotNetTarget::Instance(ms), "Position", DotNetValue::Int32(0))
        .unwrap();
    let b = sess.invoke(DotNetTarget::Instance(ms), "ReadByte", vec![]).unwrap();
    assert_eq!(b.value, DotNetValue::Int32(65));
    sess.release(&[ms]);
    let why = refused(sess.get_property(DotNetTarget::Instance(ms), "Length"));
    assert!(why.contains("unknown object handle"), "{why}");
    sess.close();
}

#[test]
fn exceptions_carry_the_clr_type_and_message_and_the_sidecar_survives_them() {
    let Some(h) = host() else { return };
    let mut sess = h.open_session(&DotNetSessionConfig::default());
    let e = exception(sess.invoke(st("System.Convert"), "FromBase64String", vec![s("not base64!")]));
    assert_eq!(e.clr_type, "System.FormatException");
    assert!(e.message.contains("Base-64"), "{}", e.message);
    // An exception with an inner exception: the type initialiser of a faulty type is not at hand,
    // so use a constructor that wraps: new Uri with a bad string has no inner. Parse int overflow:
    let e = exception(sess.invoke(st("System.Convert"), "ToInt32", vec![s("99999999999")]));
    assert_eq!(e.clr_type, "System.OverflowException");
    let ok = sess.invoke(st("System.Convert"), "ToInt32", vec![s("12")]).unwrap();
    assert_eq!(ok.value, DotNetValue::Int32(12), "alive after exceptions");
    sess.close();
}

// An exception reply says what threw (al-runner issue 7924): a method called as one, a property read by a get, a constructor;
// nothing for an indexer or a property reached through a call. `folded` when the member was written in another letter case.
#[test]
fn an_exception_reply_names_the_binding_that_threw_and_a_folded_name() {
    let Some(h) = host() else { return };
    let mut sess = h.open_session(&DotNetSessionConfig::default());
    let e = exception(sess.invoke(st("System.Convert"), "ToInt32", vec![s("abc")]));
    assert_eq!((e.bound.as_str(), e.folded), ("method", false));
    let e = exception(sess.invoke(st("System.Convert"), "toint32", vec![s("abc")]));
    assert_eq!((e.bound.as_str(), e.folded), ("method", true));
    let e = exception(sess.construct(&ty("System.Text.StringBuilder"), vec![arg(DotNetValue::Int32(-1))]));
    assert_eq!((e.bound.as_str(), e.folded), ("constructor", false));
    assert_eq!(e.clr_type, "System.ArgumentOutOfRangeException");
    let rel = sess
        .construct(
            &ty("System.Uri"),
            vec![
                s("a/b"),
                arg(DotNetValue::Enum {
                    ty: "System.UriKind".into(),
                    name: "Relative".into(),
                    ordinal: 2,
                }),
            ],
        )
        .unwrap();
    let DotNetValue::Handle { handle, .. } = rel.value else {
        panic!("expected an object, got {:?}", rel.value)
    };
    let e = exception(sess.get_property(DotNetTarget::Instance(handle), "AbsolutePath"));
    assert_eq!(
        (e.bound.as_str(), e.clr_type.as_str()),
        ("property", "System.InvalidOperationException")
    );
    // The same property reached through a call is no binding the host lets through.
    let e = exception(sess.invoke(DotNetTarget::Instance(handle), "AbsolutePath", vec![]));
    assert_eq!(e.bound, "");
    sess.close();
}

// A method with a ref or out parameter names no binding: what it wrote before it threw does not reach the host, which then
// keeps the refusal (Math.DivRem(1, 0, out r) throws DivideByZeroException).
#[test]
fn an_exception_of_a_member_with_a_by_reference_parameter_names_no_binding() {
    let Some(h) = host() else { return };
    let mut sess = h.open_session(&DotNetSessionConfig::default());
    let by_ref = DotNetArg {
        by_ref: true,
        ..arg(DotNetValue::Int32(0))
    };
    let e = exception(sess.invoke(
        st("System.Math"),
        "DivRem",
        vec![arg(DotNetValue::Int32(1)), arg(DotNetValue::Int32(0)), by_ref],
    ));
    assert_eq!(
        (e.clr_type.as_str(), e.bound.as_str()),
        ("System.DivideByZeroException", "")
    );
    sess.close();
}

// A call that writes into the OutStream bridge of an earlier call and then throws names no binding: the bytes it wrote reach
// the host only with a later reply, so the host keeps the refusal. A CryptoStream with a FromBase64Transform over text that
// turns invalid after 64 characters writes 48 bytes into the bridge, then throws FormatException.
#[test]
fn an_exception_of_a_call_that_wrote_into_an_earlier_bridge_names_no_binding() {
    let Some(h) = host() else { return };
    let mut sess = h.open_session(&DotNetSessionConfig::default());
    let handle = |r: &DotNetReply| arg(r.value.clone());
    let w = sess
        .construct(&ty("System.IO.StreamWriter"), vec![arg(DotNetValue::OutStream)])
        .unwrap();
    let base = sess
        .get_property(DotNetTarget::Instance(handle_of(&w)), "BaseStream")
        .unwrap();
    let ascii = sess.get_property(st("System.Text.Encoding"), "ASCII").unwrap();
    let text = format!("{}!!!!!!!!QUJD", "QUJD".repeat(16));
    let bytes = sess
        .invoke(DotNetTarget::Instance(handle_of(&ascii)), "GetBytes", vec![s(&text)])
        .unwrap();
    // A fresh CryptoStream over the bytes, copied into `to` with a buffer of 12 bytes: it throws after 48 bytes.
    let failing_copy = |sess: &mut Box<dyn DotNetSession>, to: DotNetArg| {
        let src = sess
            .construct(&ty("System.IO.MemoryStream"), vec![handle(&bytes)])
            .unwrap();
        let transform = sess
            .construct(&ty("System.Security.Cryptography.FromBase64Transform"), vec![])
            .unwrap();
        let read = arg(DotNetValue::Enum {
            ty: "System.Security.Cryptography.CryptoStreamMode".into(),
            name: "Read".into(),
            ordinal: 0,
        });
        let crypto = sess
            .construct(
                &ty("System.Security.Cryptography.CryptoStream"),
                vec![handle(&src), handle(&transform), read],
            )
            .unwrap();
        exception(sess.invoke(
            DotNetTarget::Instance(handle_of(&crypto)),
            "CopyTo",
            vec![to, arg(DotNetValue::Int32(12))],
        ))
    };
    // Control: the same failed call into a stream that is no bridge names its binding.
    let dst = sess.construct(&ty("System.IO.MemoryStream"), vec![]).unwrap();
    let e = failing_copy(&mut sess, handle(&dst));
    assert_eq!(
        (e.clr_type.as_str(), e.bound.as_str()),
        ("System.FormatException", "method")
    );
    let e = failing_copy(&mut sess, handle(&base));
    assert_eq!((e.clr_type.as_str(), e.bound.as_str()), ("System.FormatException", ""));
    sess.close();
}

#[test]
fn a_missing_type_or_member_is_a_refusal_not_an_exception() {
    let Some(h) = host() else { return };
    let mut sess = h.open_session(&DotNetSessionConfig::default());
    let why = refused(sess.invoke(st("System.NoSuchType"), "X", vec![]));
    assert!(why.contains("type 'System.NoSuchType' not found"), "{why}");
    let why = refused(sess.invoke(st("System.Convert"), "NoSuchMember", vec![]));
    assert!(
        why.contains("member 'NoSuchMember' not found on 'System.Convert'"),
        "{why}"
    );
    let why = refused(sess.invoke(st("System.Convert"), "ToInt32", vec![]));
    assert!(why.contains("no overload taking 0 argument"), "{why}");
    let mut bad = ty("System.Convert");
    bad.assembly = "No.Such.Assembly".into();
    let why = refused(sess.invoke(DotNetTarget::Static(bad), "ToInt32", vec![s("1")]));
    assert!(why.contains("assembly 'No.Such.Assembly' could not be loaded"), "{why}");
    let why = refused(sess.invoke(st("System.Text.Encoding"), "GetBytes", vec![s("x")]));
    assert!(why.contains("instance member"), "{why}");
    sess.close();
}

// A property, an indexer or a field of an instance on a variable that holds no object (a static target here) is refused as
// "the variable holds no object", as an instance method is; a name no member carries stays "not found on" (refusal text only).
#[test]
fn an_instance_property_or_indexer_on_a_variable_holding_no_object_says_so() {
    let Some(h) = host() else { return };
    let mut sess = h.open_session(&DotNetSessionConfig::default());
    let why = refused(sess.get_property(st("System.Uri"), "AbsoluteUri"));
    assert!(
        why.contains("'System.Uri.AbsoluteUri' is an instance member and the variable holds no object"),
        "{why}"
    );
    let why = refused(sess.set_property(st("System.UriBuilder"), "Query", DotNetValue::Str("a=b".into())));
    assert!(
        why.contains("'System.UriBuilder.Query' is an instance member and the variable holds no object"),
        "{why}"
    );
    let why = refused(sess.invoke(
        st("System.Collections.ArrayList"),
        "Item",
        vec![arg(DotNetValue::Int32(0))],
    ));
    assert!(
        why.contains("'System.Collections.ArrayList.Item' is an instance member and the variable holds no object"),
        "{why}"
    );
    let why = refused(sess.get_property(st("System.Uri"), "NoSuchProperty"));
    assert!(why.contains("not found on 'System.Uri'"), "{why}");
    sess.close();
}

// An instance method on a variable that holds no object, whose name also has static overloads that do not take the arguments
// (Regex.IsMatch with one argument, Replace with two), is refused as "the variable holds no object", not as a missing
// overload (al-runner issue 8036). A static overload that takes the arguments still runs, and on a constructed Regex the
// instance overloads run.
#[test]
fn an_instance_overload_on_a_variable_holding_no_object_says_so_when_no_static_overload_fits() {
    let Some(h) = host() else { return };
    let mut sess = h.open_session(&DotNetSessionConfig::default());
    let regex = || ty("System.Text.RegularExpressions.Regex");
    let why = refused(sess.invoke(DotNetTarget::Static(regex()), "IsMatch", vec![s("a")]));
    assert!(
        why.contains(
            "'System.Text.RegularExpressions.Regex.IsMatch' is an instance member and the variable holds no object"
        ),
        "{why}"
    );
    let why = refused(sess.invoke(DotNetTarget::Static(regex()), "Replace", vec![s("a"), s("b")]));
    assert!(
        why.contains(
            "'System.Text.RegularExpressions.Regex.Replace' is an instance member and the variable holds no object"
        ),
        "{why}"
    );
    let r = sess
        .invoke(DotNetTarget::Static(regex()), "IsMatch", vec![s("aa"), s("a+")])
        .unwrap();
    assert!(matches!(r.value, DotNetValue::Bool(true)), "{r:?}");
    let rx = handle_of(&sess.construct(&regex(), vec![s("a+")]).unwrap());
    let r = sess
        .invoke(DotNetTarget::Instance(rx), "IsMatch", vec![s("a")])
        .unwrap();
    assert!(matches!(r.value, DotNetValue::Bool(true)), "{r:?}");
    let r = sess
        .invoke(DotNetTarget::Instance(rx), "Replace", vec![s("xaay"), s("b")])
        .unwrap();
    assert_eq!(text_of(&r), "xby");
    // A static overload that takes the argument count but not the argument types keeps the overload refusal: static
    // IsMatch(String, String) takes two arguments, so the call may have meant it.
    let why = refused(sess.invoke(
        DotNetTarget::Static(regex()),
        "IsMatch",
        vec![arg(DotNetValue::Int32(1)), arg(DotNetValue::Int32(2))],
    ));
    assert!(why.contains("no overload taking 2 argument"), "{why}");
    assert!(!why.contains("holds no object"), "{why}");
    // A name no instance member carries keeps the overload refusal.
    let why = refused(sess.invoke(st("System.Convert"), "ToInt32", vec![]));
    assert!(why.contains("no overload taking 0 argument"), "{why}");
    sess.close();
}

// A method that is generic only, with its one type parameter as its return type (OpenXml's `T GetWorksheetByName<T>(string)`),
// is refused by a plain call with a text that says so, and runs when the call names the type argument.
#[test]
fn a_generic_only_method_is_refused_plainly_and_runs_closed_over_a_type_argument() {
    let Some(h) = host() else { return };
    let mut sess = h.open_session(&DotNetSessionConfig::default());
    let sb = handle_of(
        &sess
            .construct(&ty("System.Text.StringBuilder"), vec![s("abc")])
            .unwrap(),
    );
    let mut unsafe_ty = ty("System.Runtime.CompilerServices.Unsafe");
    unsafe_ty.assembly = "System.Runtime".into();
    unsafe_ty.public_key_token = Some("b03f5f7f11d50a3a".into());
    let obj = arg(DotNetValue::Handle {
        handle: sb,
        ty: "System.Text.StringBuilder".into(),
    });
    let why = refused(sess.invoke(DotNetTarget::Static(unsafe_ty.clone()), "As", vec![obj.clone()]));
    assert!(why.contains("generic only"), "{why}");
    let r = sess
        .invoke_generic(
            DotNetTarget::Static(unsafe_ty),
            "As",
            &ty("System.Text.StringBuilder"),
            vec![obj],
        )
        .unwrap();
    let h2 = handle_of(&r);
    assert_eq!(
        text_of(&sess.invoke(DotNetTarget::Instance(h2), "ToString", vec![]).unwrap()),
        "abc"
    );
    sess.close();
}

/// The folder of the newest .NET SDK, which ships a Newtonsoft.Json.dll, or `None` (skip) without one.
fn sdk_with_newtonsoft() -> Option<PathBuf> {
    let out = std::process::Command::new("dotnet").arg("--list-sdks").output().ok()?;
    let line = String::from_utf8_lossy(&out.stdout).lines().last()?.to_string();
    let (version, rest) = line.split_once(" [")?;
    let dir = Path::new(rest.trim_end_matches(']')).join(version.trim());
    let found = dir.join("Newtonsoft.Json.dll").is_file().then_some(dir);
    if found.is_none() {
        assert!(
            std::env::var("ALRT_REQUIRE_DOTNET").is_err(),
            "ALRT_REQUIRE_DOTNET is set but no .NET SDK with Newtonsoft.Json.dll was found"
        );
        eprintln!("SKIPPED (no .NET SDK with Newtonsoft.Json.dll)");
    }
    found
}

// al-runner issue 6927: Base Application's "JSON Management".GetPropertyValueFromJObjectByName reads
// `value := JProperty.Value();`. JProperty has the property `JToken Value`; its base JToken has only the
// generic `T Value<T>(object key)` of that name, which takes one argument. A call with no argument is the
// property read written as a call (pinned: corpus tests/al-language-onprem-dotnet/dotnet/dotnet-builtin-args/
// corpus:"LT Y51 DotNet Builtin Args"/Mem, `Enc.UTF8()`), never the generic method.
#[test]
fn a_property_called_without_arguments_is_read_even_when_a_generic_method_shares_its_name() {
    let Some(sdk) = sdk_with_newtonsoft() else { return };
    let mut cfg = config();
    cfg.assembly_dirs = vec![sdk];
    let Some(h) = host_with(cfg) else { return };
    let mut sess = h.open_session(&DotNetSessionConfig::default());
    let mut jobject = ty("Newtonsoft.Json.Linq.JObject");
    jobject.assembly = "Newtonsoft.Json".into();
    jobject.public_key_token = None;
    let obj = handle_of(
        &sess
            .invoke(
                DotNetTarget::Static(jobject),
                "Parse",
                vec![s(r#"{"accessCode":"ABC123"}"#)],
            )
            .unwrap(),
    );
    let prop = handle_of(
        &sess
            .invoke(DotNetTarget::Instance(obj), "Property", vec![s("accessCode")])
            .unwrap(),
    );
    let value = handle_of(&sess.invoke(DotNetTarget::Instance(prop), "Value", vec![]).unwrap());
    assert_eq!(
        text_of(&sess.invoke(DotNetTarget::Instance(value), "ToString", vec![]).unwrap()),
        "ABC123"
    );
    sess.close();
}

// ---- ADR-014 conformance: sessions, restricted environment, deadlines ------------------

#[test]
fn static_state_does_not_leak_between_sessions() {
    let Some(h) = host() else { return };
    let mut a = h.open_session(&DotNetSessionConfig::default());
    a.invoke(st("System.AppContext"), "SetData", vec![s("k"), s("v")])
        .unwrap();
    assert_eq!(
        a.invoke(st("System.AppContext"), "GetData", vec![s("k")])
            .unwrap()
            .value,
        DotNetValue::Str("v".into())
    );
    let mut b = h.open_session(&DotNetSessionConfig::default());
    assert_eq!(
        b.invoke(st("System.AppContext"), "GetData", vec![s("k")])
            .unwrap()
            .value,
        DotNetValue::Null,
        "a new session is a new process"
    );
    a.close();
    b.close();
}

// ---- ADR-014 amendment 2026-11-02: a clean process is handed to the next session ------------

fn reuse_host() -> Option<Arc<SidecarHost>> {
    let mut cfg = config();
    cfg.reuse = Some(al_test_cli::dotnet::Reuse::On);
    host_with(cfg)
}

fn env_var(sess: &mut dyn DotNetSession, name: &str) -> DotNetValue {
    sess.invoke(st("System.Environment"), "GetEnvironmentVariable", vec![s(name)])
        .unwrap()
        .value
}

#[test]
fn a_process_whose_session_only_changed_repairable_state_is_reused_and_put_back() {
    let Some(h) = reuse_host() else { return };
    let mut a = h.open_session(&DotNetSessionConfig::default());
    a.invoke(st("System.Environment"), "SetEnvironmentVariable", vec![s("K"), s("v")])
        .unwrap();
    assert_eq!(env_var(&mut *a, "K"), DotNetValue::Str("v".into()));
    a.close();
    let mut b = h.open_session(&DotNetSessionConfig::default());
    assert_eq!(
        env_var(&mut *b, "K"),
        DotNetValue::NullString,
        "the variable was put back"
    );
    b.close();
    let st = h.stats();
    assert_eq!(
        (st.started, st.reused, st.reset_clean, st.reset_dirty),
        (1, 1, 2, 0),
        "{st:?}"
    );
}

#[test]
fn a_process_whose_session_touched_process_wide_state_is_recycled() {
    let Some(h) = reuse_host() else { return };
    let mut a = h.open_session(&DotNetSessionConfig::default());
    a.invoke(st("System.AppContext"), "SetData", vec![s("k"), s("v")])
        .unwrap();
    a.close();
    let mut b = h.open_session(&DotNetSessionConfig::default());
    assert_eq!(
        b.invoke(st("System.AppContext"), "GetData", vec![s("k")])
            .unwrap()
            .value,
        DotNetValue::Null,
        "AppContext is not allow-listed: the process was recycled"
    );
    b.close();
    let st = h.stats();
    assert_eq!((st.started, st.reused, st.reset_dirty), (2, 0, 2), "{st:?}");
}

#[test]
fn a_handle_of_an_earlier_session_is_an_error_not_a_hit() {
    let Some(h) = reuse_host() else { return };
    let mut a = h.open_session(&DotNetSessionConfig::default());
    let sb = a
        .construct(&ty("System.Text.StringBuilder"), vec![])
        .expect("a StringBuilder");
    let stale = handle_of(&sb);
    a.close();
    let mut b = h.open_session(&DotNetSessionConfig::default());
    // Make a handle of its own first, so that the stale number could be taken for it if handles were counted again.
    let own = b.construct(&ty("System.Text.StringBuilder"), vec![]).unwrap();
    assert_ne!(handle_of(&own), stale);
    assert!(b.invoke(DotNetTarget::Instance(stale), "ToString", vec![]).is_err());
    b.close();
    assert_eq!(h.stats().reused, 1, "{:?}", h.stats());
}

#[test]
fn a_session_killed_by_its_deadline_never_reaches_the_next_one() {
    let mut cfg = config();
    cfg.timeout = Duration::from_millis(1500);
    cfg.reuse = Some(al_test_cli::dotnet::Reuse::On);
    let Some(h) = host_with(cfg) else { return };
    let mut a = h.open_session(&DotNetSessionConfig::default());
    let why = refused(a.invoke(
        st("System.Threading.Thread"),
        "Sleep",
        vec![arg(DotNetValue::Int32(30_000))],
    ));
    assert!(why.contains("timed out"), "{why}");
    a.close();
    let mut b = h.open_session(&DotNetSessionConfig::default());
    assert!(b.invoke(st("System.Convert"), "ToInt32", vec![s("1")]).is_ok());
    b.close();
    let stats = h.stats();
    assert_eq!((stats.started, stats.reused), (2, 0), "{stats:?}");
}

#[test]
fn reuse_is_on_by_default_and_fresh_turns_it_off() {
    let Some(h) = host() else { return };
    for _ in 0..2 {
        let mut sess = h.open_session(&DotNetSessionConfig::default());
        sess.invoke(st("System.Convert"), "ToInt32", vec![s("1")]).unwrap();
        sess.close();
    }
    let st = h.stats();
    assert_eq!((st.started, st.reused, st.reset_clean), (1, 1, 2), "{st:?}");
    use al_test_cli::dotnet::Reuse;
    let env = |k: &'static str, v: &'static str| move |q: &str| (q == k).then(|| v.to_string());
    assert_eq!(Reuse::from_env(&|_| None), Reuse::On);
    assert_eq!(Reuse::from_env(&env("ALRUNNER_DOTNET_FRESH", "1")), Reuse::Off);
    assert_eq!(Reuse::from_env(&env("ALRUNNER_DOTNET_REUSE", "count")), Reuse::Count);
    assert_eq!(Reuse::from_env(&env("ALRUNNER_DOTNET_REUSE", "0")), Reuse::Off);
}

#[test]
fn the_sidecar_runs_with_en_us_culture_utc_a_cleared_environment_and_an_empty_working_directory() {
    // The folder is removed when the session closes only for a process that is not kept for the next session.
    let mut cfg = config();
    cfg.reuse = Some(al_test_cli::dotnet::Reuse::Off);
    let Some(h) = host_with(cfg) else { return };
    let mut sess = h.open_session(&DotNetSessionConfig::default());
    let culture = sess
        .get_property(st("System.Globalization.CultureInfo"), "CurrentCulture")
        .unwrap();
    let name = sess
        .get_property(DotNetTarget::Instance(handle_of(&culture)), "Name")
        .unwrap();
    assert_eq!(name.value, DotNetValue::Str("en-US".into()));
    let tz = sess.get_property(st("System.TimeZoneInfo"), "Local").unwrap();
    let id = sess.get_property(DotNetTarget::Instance(handle_of(&tz)), "Id").unwrap();
    assert_eq!(id.value, DotNetValue::Str("UTC".into()));
    let user = sess
        .invoke(st("System.Environment"), "GetEnvironmentVariable", vec![s("USER")])
        .unwrap();
    assert_eq!(
        user.value,
        DotNetValue::NullString,
        "the parent's environment is not inherited"
    );
    let path = sess
        .invoke(st("System.Environment"), "GetEnvironmentVariable", vec![s("PATH")])
        .unwrap();
    assert_eq!(path.value, DotNetValue::NullString);
    let cwd = sess.get_property(st("System.Environment"), "CurrentDirectory").unwrap();
    let DotNetValue::Str(cwd) = cwd.value else { panic!() };
    assert!(cwd.contains("al-runtime-dotnet-") && cwd.ends_with("cwd"), "{cwd}");
    assert_eq!(std::fs::read_dir(&cwd).unwrap().count(), 0, "an empty temporary folder");
    // Issue 6954: TMP and TEMP (what Windows' Path.GetTempPath reads) name the process's own temporary folder.
    let own_tmp = Path::new(&cwd).parent().unwrap().join("tmp");
    for name in ["TMP", "TEMP", "TMPDIR"] {
        let v = sess
            .invoke(st("System.Environment"), "GetEnvironmentVariable", vec![s(name)])
            .unwrap();
        assert_eq!(v.value, DotNetValue::Str(own_tmp.display().to_string()), "{name}");
    }
    sess.close();
    assert!(!Path::new(&cwd).exists(), "removed when the session closes");
}

#[test]
fn a_call_past_its_deadline_kills_the_process_and_every_later_call_is_refused() {
    let mut cfg = config();
    cfg.timeout = Duration::from_millis(1500);
    let Some(h) = host_with(cfg) else { return };
    let mut sess = h.open_session(&DotNetSessionConfig::default());
    sess.invoke(st("System.Convert"), "ToInt32", vec![s("1")]).unwrap();
    let why = refused(sess.invoke(
        st("System.Threading.Thread"),
        "Sleep",
        vec![arg(DotNetValue::Int32(30_000))],
    ));
    assert!(why.contains("timed out") && why.contains("killed"), "{why}");
    let again = refused(sess.invoke(st("System.Convert"), "ToInt32", vec![s("1")]));
    assert_eq!(again, why, "the session stays dead");
    // The next session starts a new process.
    let mut next = h.open_session(&DotNetSessionConfig::default());
    assert!(next.invoke(st("System.Convert"), "ToInt32", vec![s("1")]).is_ok());
    next.close();
    sess.close();
}

#[cfg(unix)]
#[test]
fn no_process_starts_until_the_first_call() {
    // A stand-in `dotnet` that leaves a marker whenever it is run as the sidecar.
    let dir = tempfile::tempdir().unwrap();
    let dll = dir.path().join("AlDotNetSidecar.dll");
    std::fs::write(&dll, b"").unwrap();
    let marker = dir.path().join("started");
    let script = format!(
        "if [ \"$1\" = \"--list-runtimes\" ]; then echo 'Microsoft.NETCore.App 8.0.1 [/x]'; exit 0; fi\ntouch '{}'\nexit 1",
        marker.display()
    );
    let dotnet = fake_dotnet(dir.path(), &script);
    let h = SidecarHost::new(SidecarConfig {
        dotnet: Some(dotnet),
        sidecar: Some(dll),
        ..Default::default()
    });
    h.availability().unwrap();
    let mut sess = h.open_session(&DotNetSessionConfig::default());
    sess.set_region_culture(Some("en-US")).unwrap();
    sess.close();
    assert!(
        !marker.exists(),
        "an unused session starts nothing, a culture alone neither"
    );
    let mut sess = h.open_session(&DotNetSessionConfig::default());
    let _ = sess.invoke(st("System.Convert"), "ToInt32", vec![s("1")]);
    assert!(marker.exists(), "the first call starts the process");
    sess.close();
}

#[test]
fn assemblies_come_from_the_assembly_dir_by_simple_name() {
    // The sidecar itself is an assembly outside the framework: serve it by simple name from its folder.
    let Some(h0) = host() else { return };
    let dll = h0.sidecar_path().expect("available, so found");
    let mut cfg = config();
    cfg.assembly_dirs = vec![dll.parent().unwrap().to_path_buf()];
    let Some(h) = host_with(cfg) else { return };
    let mut sess = h.open_session(&DotNetSessionConfig::default());
    let mut t = ty("AlDotNetSidecar.Program");
    t.assembly = "AlDotNetSidecar".into();
    t.culture = None;
    t.public_key_token = None;
    let r = sess.get_property(DotNetTarget::Static(t), "ProtocolVersion");
    assert_eq!(
        r.unwrap().value,
        DotNetValue::Int32(PROTOCOL as i32),
        "host and sidecar speak one protocol version"
    );
    sess.close();
}

/// An assembly that cannot be loaded (Newtonsoft.Json, Microsoft.Dynamics.Nav.OpenXml on a machine without BC) is
/// refused with the folders that were searched and the flag that adds one (al-runner issues 6924, 6927).
#[test]
fn an_assembly_that_cannot_be_loaded_names_the_folders_searched_and_the_flag() {
    let mut bad = ty("Newtonsoft.Json.Linq.JObject");
    bad.assembly = "No.Such.Newtonsoft".into();
    bad.culture = None;
    bad.public_key_token = None;
    let Some(h) = host() else { return };
    let mut sess = h.open_session(&DotNetSessionConfig::default());
    let why = refused(sess.invoke(DotNetTarget::Static(bad.clone()), "Parse", vec![s("{}")]));
    assert!(
        why.contains("assembly 'No.Such.Newtonsoft' could not be loaded"),
        "{why}"
    );
    assert!(why.contains("no folder was searched"), "{why}");
    assert!(why.contains("--dotnet-assembly-dir"), "{why}");
    sess.close();
    let dir = tempfile::tempdir().unwrap();
    let mut cfg = config();
    cfg.assembly_dirs = vec![dir.path().to_path_buf()];
    let Some(h) = host_with(cfg) else { return };
    let mut sess = h.open_session(&DotNetSessionConfig::default());
    let why = refused(sess.invoke(DotNetTarget::Static(bad), "Parse", vec![s("{}")]));
    let searched = std::path::absolute(dir.path()).unwrap();
    assert!(why.contains(&*searched.to_string_lossy()), "{why}");
    assert!(why.contains("--dotnet-assembly-dir"), "{why}");
    assert!(why.contains("No.Such.Newtonsoft.dll"), "{why}");
    sess.close();
}

// ---- ADR-024: values typed at run time ---------------------------------------------------

#[test]
fn a_null_string_result_says_it_is_a_string_and_a_null_object_does_not() {
    let Some(h) = host() else { return };
    let mut sess = h.open_session(&DotNetSessionConfig::default());
    // An unset environment variable: a method returning string.
    let r = sess
        .invoke(
            st("System.Environment"),
            "GetEnvironmentVariable",
            vec![s("ARRS_NO_SUCH_VARIABLE_61400")],
        )
        .unwrap();
    assert_eq!(r.value, DotNetValue::NullString);
    // A null object: `Type.GetType` of an unknown name returns a null Type.
    let r = sess
        .invoke(st("System.Type"), "GetType", vec![s("No.Such.Type")])
        .unwrap();
    assert_eq!(r.value, DotNetValue::Null);
    sess.close();
}

#[test]
fn a_date_time_offset_is_built_from_ticks_and_a_zero_offset() {
    let Some(h) = host() else { return };
    let mut sess = h.open_session(&DotNetSessionConfig::default());
    // 2024-01-15T12:00:00Z in ticks since 0001-01-01.
    let ticks: i64 = 638_408_208_000_000_000;
    let r = sess
        .construct(
            &ty("System.DateTimeOffset"),
            vec![arg(DotNetValue::Int64(ticks)), arg(DotNetValue::TimeSpan(0))],
        )
        .unwrap();
    let at = handle_of(&r);
    let local = sess.get_property(DotNetTarget::Instance(at), "LocalDateTime").unwrap();
    assert_eq!(local.value, DotNetValue::DateTime(ticks));
    let offset = sess.get_property(DotNetTarget::Instance(at), "Offset").unwrap();
    assert_eq!(offset.value, DotNetValue::TimeSpan(0));
    sess.close();
}

// ---- streams -------------------------------------------------------------------------------

#[test]
fn an_outstream_argument_becomes_a_bridge_and_what_dotnet_writes_comes_back_after_the_flush() {
    let Some(h) = host() else { return };
    let mut sess = h.open_session(&DotNetSessionConfig::default());
    let w = sess
        .construct(&ty("System.IO.StreamWriter"), vec![arg(DotNetValue::OutStream)])
        .unwrap();
    assert_eq!(w.streams.bridges.len(), 1);
    let (idx, bridge) = w.streams.bridges[0];
    assert_eq!(idx, 0);
    let writer = handle_of(&w);
    let r = sess
        .invoke(DotNetTarget::Instance(writer), "Write", vec![s("hello")])
        .unwrap();
    assert!(r.streams.written.is_empty(), "buffered until the flush");
    let r = sess.invoke(DotNetTarget::Instance(writer), "Flush", vec![]).unwrap();
    assert_eq!(r.streams.written, vec![(bridge, b"hello".to_vec())]);
    let r = sess
        .invoke(DotNetTarget::Instance(writer), "Write", vec![s("!")])
        .unwrap();
    let r2 = sess.invoke(DotNetTarget::Instance(writer), "Flush", vec![]).unwrap();
    assert!(r.streams.written.is_empty());
    assert_eq!(r2.streams.written, vec![(bridge, b"!".to_vec())], "only the new bytes");
    sess.close();
}

// al-runner issue 7016: after every call the sidecar looks for bytes .NET wrote into the session's OutStream bridges, and a
// bridge lives as long as the session. That look copied each bridge's whole stream, so a session with many bridges over
// large Blobs (a storage mock that saves one ZIP through a new OutStream per file) made every later call slower: one
// codeunit took 17 minutes. A bridge nothing writes into must cost a later call (almost) nothing.
#[test]
fn idle_outstream_bridges_do_not_slow_down_later_calls() {
    let Some(h) = host() else { return };
    let mut sess = h.open_session(&DotNetSessionConfig::default());
    let utf8 = handle_of(&sess.get_property(st("System.Text.Encoding"), "UTF8").unwrap());
    let calls = |sess: &mut Box<dyn DotNetSession>| {
        let t = std::time::Instant::now();
        for _ in 0..100 {
            let r = sess.get_property(DotNetTarget::Instance(utf8), "WebName").unwrap();
            assert_eq!(text_of(&r), "utf-8");
            assert!(r.streams.written.is_empty());
        }
        t.elapsed()
    };
    let before = calls(&mut sess);
    let blob = vec![b'z'; 2 << 20];
    let mut writers = Vec::new();
    for _ in 0..50 {
        let w = sess
            .construct(
                &ty("System.IO.StreamWriter"),
                vec![arg(DotNetValue::OutStreamWith(blob.clone()))],
            )
            .unwrap();
        writers.push((handle_of(&w), w.streams.bridges[0].1));
    }
    let after = calls(&mut sess);
    eprintln!("100 calls: {before:?} before, {after:?} after 50 idle bridges of 2 MB");
    assert!(
        after < before * 3 + Duration::from_millis(250),
        "100 calls took {before:?} before and {after:?} after 50 idle bridges of 2 MB"
    );
    // The idle bridges still carry what .NET writes into them, and only that.
    let (writer, bridge) = writers[31];
    sess.invoke(DotNetTarget::Instance(writer), "Write", vec![s("tail")])
        .unwrap();
    let r = sess.invoke(DotNetTarget::Instance(writer), "Flush", vec![]).unwrap();
    assert_eq!(r.streams.written, vec![(bridge, b"tail".to_vec())]);
    sess.close();
}

// al-runner issue 7016: a stream .NET closes (ZipArchive.Dispose writes its central directory, then closes the stream it
// was given) hands back what it wrote with the call that closed it, once.
#[test]
fn bytes_written_while_closing_a_bridge_come_back_with_that_call_and_never_again() {
    let Some(h) = host() else { return };
    let mut sess = h.open_session(&DotNetSessionConfig::default());
    let w = sess
        .construct(&ty("System.IO.StreamWriter"), vec![arg(DotNetValue::OutStream)])
        .unwrap();
    let (_, bridge) = w.streams.bridges[0];
    let writer = handle_of(&w);
    let r = sess
        .invoke(DotNetTarget::Instance(writer), "Write", vec![s("closing")])
        .unwrap();
    assert!(r.streams.written.is_empty(), "buffered until the close");
    let r = sess.invoke(DotNetTarget::Instance(writer), "Dispose", vec![]).unwrap();
    assert_eq!(r.streams.written, vec![(bridge, b"closing".to_vec())]);
    for _ in 0..3 {
        let r = sess.get_property(st("System.Text.Encoding"), "UTF8").unwrap();
        assert!(r.streams.written.is_empty(), "{:?}", r.streams.written);
    }
    sess.close();
}

// al-runner issue 6317: an OutStream over bytes its Blob holds hands .NET a stream that starts with them, at their end.
#[test]
fn a_seeded_outstream_bridge_holds_the_bytes_appends_after_them_and_refuses_a_write_over_them() {
    let Some(h) = host() else { return };
    let mut sess = h.open_session(&DotNetSessionConfig::default());
    let w = sess
        .construct(
            &ty("System.IO.StreamWriter"),
            vec![arg(DotNetValue::OutStreamWith(b"abc".to_vec()))],
        )
        .unwrap();
    let (_, bridge) = w.streams.bridges[0];
    let writer = handle_of(&w);
    let base = handle_of(&sess.get_property(DotNetTarget::Instance(writer), "BaseStream").unwrap());
    let len = sess.get_property(DotNetTarget::Instance(base), "Length").unwrap();
    assert_eq!(len.value, DotNetValue::Int64(3), "the bridge holds the bytes");
    let pos = sess.get_property(DotNetTarget::Instance(base), "Position").unwrap();
    assert_eq!(pos.value, DotNetValue::Int64(3), "and stands at their end");
    sess.invoke(DotNetTarget::Instance(writer), "Write", vec![s("d")])
        .unwrap();
    let r = sess.invoke(DotNetTarget::Instance(writer), "Flush", vec![]).unwrap();
    assert_eq!(
        r.streams.written,
        vec![(bridge, b"d".to_vec())],
        "only what follows the seed comes back"
    );
    sess.set_property(DotNetTarget::Instance(base), "Position", DotNetValue::Int64(0))
        .unwrap();
    let why = refused(sess.invoke(
        DotNetTarget::Instance(base),
        "WriteByte",
        vec![arg(DotNetValue::Byte(1))],
    ));
    assert!(why.contains("over the bytes an AL OutStream held"), "{why}");
    sess.close();
}

// al-runner issue 8360: the one writer allowed over a seed, a ZipArchive made by `ZipArchive(Stream, Update, Boolean, Encoding)`
// over a seeded bridge, disposed, hands back its whole content with the seed's length (corpus
// the file header of corpus:"GZZ Zip Blob Update"). The three-argument constructor hands it back too, tagged
// "update": the VM serves that one only over a fresh CreateOutStream (al-vm `dotnet/zip_blob_writes.rs`).
#[test]
fn a_disposed_update_zip_over_a_seeded_bridge_hands_back_its_whole_content_tagged_by_constructor() {
    let Some(h) = host() else { return };
    let mut sess = h.open_session(&DotNetSessionConfig::default());
    let mut empty_zip = b"PK\x05\x06".to_vec();
    empty_zip.resize(22, 0);
    let update = sess
        .get_property(st("System.IO.Compression.ZipArchiveMode"), "Update")
        .unwrap()
        .value;
    let utf8 = sess.get_property(st("System.Text.Encoding"), "UTF8").unwrap().value;
    let open = |sess: &mut Box<dyn al_host::dotnet::DotNetSession>, args: Vec<DotNetValue>| {
        let r = sess
            .construct(
                &ty("System.IO.Compression.ZipArchive"),
                args.into_iter().map(arg).collect(),
            )
            .unwrap();
        let (_, bridge) = r.streams.bridges[0];
        let zip = handle_of(&r);
        sess.invoke(DotNetTarget::Instance(zip), "CreateEntry", vec![s("a.txt")])
            .unwrap();
        (zip, bridge)
    };
    let four = vec![
        DotNetValue::OutStreamWith(empty_zip.clone()),
        update.clone(),
        DotNetValue::Bool(false),
        utf8,
    ];
    let (zip, bridge) = open(&mut sess, four);
    let r = sess.invoke(DotNetTarget::Instance(zip), "Dispose", vec![]).unwrap();
    assert!(r.streams.written.is_empty(), "{:?}", r.streams.written);
    assert_eq!(r.streams.replaced.len(), 1);
    let (id, before, bytes, kind) = &r.streams.replaced[0];
    assert_eq!(
        (*id, *before, *kind),
        (bridge, 22, Some(al_host::dotnet::Rewrite::ZipUpdate4))
    );
    assert!(bytes.starts_with(b"PK\x03\x04") && bytes.len() > 22, "{bytes:?}");
    // The two- and three-argument archives rewrite only a bridge seeded from a fresh CreateOutStream; over another seed they
    // keep the refusal of a write over the bytes the OutStream held.
    let three = vec![
        DotNetValue::OutStreamWith(empty_zip.clone()),
        update.clone(),
        DotNetValue::Bool(false),
    ];
    let (zip, _) = open(&mut sess, three);
    let why = refused(sess.invoke(DotNetTarget::Instance(zip), "Dispose", vec![]));
    assert!(
        why.contains("a .NET write over the bytes an AL OutStream held before the call"),
        "{why}"
    );
    let three = vec![DotNetValue::OutStreamFresh(empty_zip), update, DotNetValue::Bool(false)];
    let (zip, bridge) = open(&mut sess, three);
    let r = sess.invoke(DotNetTarget::Instance(zip), "Dispose", vec![]).unwrap();
    assert_eq!(r.streams.replaced.len(), 1);
    let (id, kind) = (r.streams.replaced[0].0, r.streams.replaced[0].3);
    assert_eq!((id, kind), (bridge, Some(al_host::dotnet::Rewrite::ZipUpdate)));
    sess.close();
}

// al-runner issue 7947: bytes a bridge handed back after one call are in the Blob; a later .NET write over them, or a length
// below them, does not reach the Blob, so the reply names the bridge for the VM to mark its Blob. A write after them comes back.
#[test]
fn a_write_over_bytes_a_bridge_already_handed_back_names_the_bridge() {
    let Some(h) = host() else { return };
    let mut sess = h.open_session(&DotNetSessionConfig::default());
    let w = sess
        .construct(&ty("System.IO.StreamWriter"), vec![arg(DotNetValue::OutStream)])
        .unwrap();
    let (_, bridge) = w.streams.bridges[0];
    let writer = handle_of(&w);
    let base = handle_of(&sess.get_property(DotNetTarget::Instance(writer), "BaseStream").unwrap());
    sess.invoke(DotNetTarget::Instance(writer), "Write", vec![s("abc")])
        .unwrap();
    let r = sess.invoke(DotNetTarget::Instance(writer), "Flush", vec![]).unwrap();
    assert_eq!(r.streams.written, vec![(bridge, b"abc".to_vec())]);
    let r = sess
        .invoke(
            DotNetTarget::Instance(base),
            "WriteByte",
            vec![arg(DotNetValue::Byte(b'd'))],
        )
        .unwrap();
    assert_eq!(
        r.streams.written,
        vec![(bridge, b"d".to_vec())],
        "a write after them comes back"
    );
    assert!(r.streams.overwritten.is_empty());
    sess.set_property(DotNetTarget::Instance(base), "Position", DotNetValue::Int64(0))
        .unwrap();
    let r = sess
        .invoke(
            DotNetTarget::Instance(base),
            "WriteByte",
            vec![arg(DotNetValue::Byte(1))],
        )
        .unwrap();
    assert_eq!(r.streams.overwritten, vec![bridge]);
    assert!(r.streams.written.is_empty());
    let r = sess
        .invoke(
            DotNetTarget::Instance(base),
            "SetLength",
            vec![arg(DotNetValue::Int64(1))],
        )
        .unwrap();
    // Not the measured SetLength(10) of a stream holding just the handed-back bytes (`Bridge.OverwriteMeasured`): marked.
    assert_eq!(r.streams.overwritten, vec![bridge]);
    let r = sess.invoke(DotNetTarget::Instance(base), "Flush", vec![]).unwrap();
    assert!(r.streams.overwritten.is_empty(), "named once");
    sess.close();
}

#[test]
fn an_instream_argument_is_read_from_the_unread_bytes_and_the_consumed_count_comes_back() {
    let Some(h) = host() else { return };
    let mut sess = h.open_session(&DotNetSessionConfig::default());
    let doc = handle_of(&sess.construct(&ty("System.Xml.XmlDocument"), vec![]).unwrap());
    let xml = b"<a><b>text</b></a>".to_vec();
    let r = sess
        .invoke(
            DotNetTarget::Instance(doc),
            "Load",
            vec![arg(DotNetValue::InStream(xml.clone()))],
        )
        .unwrap();
    assert_eq!(r.streams.consumed, vec![(0, xml.len())]);
    let root = sess
        .get_property(DotNetTarget::Instance(doc), "DocumentElement")
        .unwrap();
    let name = sess
        .get_property(DotNetTarget::Instance(handle_of(&root)), "Name")
        .unwrap();
    assert_eq!(name.value, DotNetValue::Str("a".into()));
    sess.close();
}

#[test]
fn by_reference_parameters_come_back_by_position() {
    let Some(h) = host() else { return };
    let mut sess = h.open_session(&DotNetSessionConfig::default());
    // Int32.TryParse(string, out int): the AL variable is passed by reference.
    let r = sess
        .invoke(
            st("System.Int32"),
            "TryParse",
            vec![
                s("42"),
                DotNetArg {
                    value: DotNetValue::Int32(0),
                    by_ref: true,
                },
            ],
        )
        .unwrap();
    assert_eq!(r.value, DotNetValue::Bool(true));
    assert_eq!(r.by_ref, vec![(1, DotNetValue::Int32(42))]);
    sess.close();
}

#[test]
fn values_round_trip_by_value_and_enums_keep_their_clr_type() {
    let Some(h) = host() else { return };
    let mut sess = h.open_session(&DotNetSessionConfig::default());
    let day = 638_396_640_000_000_000_i64;
    let r = sess
        .invoke(st("System.DateTime"), "Parse", vec![s("2024-01-01T12:00:00")])
        .unwrap();
    assert_eq!(r.value, DotNetValue::DateTime(day + 432_000_000_000));
    let r = sess.invoke(
        st("System.TimeSpan"),
        "FromMilliseconds",
        vec![arg(DotNetValue::Decimal("1500".into()))],
    );
    // Decimal has no TimeSpan.FromMilliseconds overload (it takes double): a numeric conversion applies.
    assert_eq!(r.unwrap().value, DotNetValue::TimeSpan(15_000_000));
    let r = sess
        .invoke(
            st("System.Guid"),
            "Parse",
            vec![s("01234567-89ab-cdef-0123-456789abcdef")],
        )
        .unwrap();
    assert_eq!(
        r.value,
        DotNetValue::Guid([
            0x01, 0x23, 0x45, 0x67, 0x89, 0xAB, 0xCD, 0xEF, 0x01, 0x23, 0x45, 0x67, 0x89, 0xAB, 0xCD, 0xEF
        ])
    );
    let r = sess.invoke(st("System.Decimal"), "Parse", vec![s("2.50")]).unwrap();
    assert_eq!(r.value, DotNetValue::Decimal("2.50".into()));
    let r = sess
        .get_property(st("System.Base64FormattingOptions"), "InsertLineBreaks")
        .unwrap();
    assert_eq!(
        r.value,
        DotNetValue::Enum {
            ty: "System.Base64FormattingOptions".into(),
            name: "InsertLineBreaks".into(),
            ordinal: 1
        }
    );
    sess.close();
}

#[test]
fn generic_type_names_keep_the_clr_spelling() {
    let Some(h) = host() else { return };
    let mut sess = h.open_session(&DotNetSessionConfig::default());
    let list = sess
        .construct(
            &ty("System.Collections.Generic.List`1[[System.String, mscorlib]]"),
            vec![],
        )
        .unwrap();
    let l = handle_of(&list);
    sess.invoke(DotNetTarget::Instance(l), "Add", vec![s("x")]).unwrap();
    let n = sess.get_property(DotNetTarget::Instance(l), "Count").unwrap();
    assert_eq!(n.value, DotNetValue::Int32(1));
    sess.close();
}

// ---- unavailability (ADR-014 section 11) --------------------------------------------------

#[cfg(unix)]
fn fake_dotnet(dir: &Path, script: &str) -> PathBuf {
    use std::os::unix::fs::PermissionsExt;
    let p = dir.join("dotnet");
    std::fs::write(&p, format!("#!/bin/sh\n{script}\n")).unwrap();
    std::fs::set_permissions(&p, std::fs::Permissions::from_mode(0o755)).unwrap();
    // Another test thread may have forked while the script was open for writing, which makes an
    // exec fail with ETXTBSY (26) for a moment. Run it once, retrying, so the test sees a stable file.
    for _ in 0..100 {
        match std::process::Command::new(&p).arg("--list-runtimes").output() {
            Err(e) if e.raw_os_error() == Some(26) => std::thread::sleep(Duration::from_millis(20)),
            _ => break,
        }
    }
    p
}

#[test]
fn a_missing_dotnet_is_unavailable_with_the_lookup_places_named() {
    let h = SidecarHost::new(SidecarConfig {
        dotnet: Some(PathBuf::from("/nonexistent/dotnet")),
        ..Default::default()
    });
    let e = h.availability().unwrap_err();
    assert!(e.0.starts_with("needs the .NET 8 runtime; 'dotnet' not found"), "{e}");
}

#[cfg(unix)]
#[test]
fn a_runtime_of_the_wrong_major_is_unavailable_and_names_what_was_found() {
    let dir = tempfile::tempdir().unwrap();
    let dotnet = fake_dotnet(dir.path(), "echo 'Microsoft.NETCore.App 9.0.15 [/x]'");
    let h = SidecarHost::new(SidecarConfig {
        dotnet: Some(dotnet.clone()),
        ..Default::default()
    });
    let e = h.availability().unwrap_err();
    assert!(
        e.0.contains("found 9.0.15") && e.0.contains("install Microsoft.NETCore.App 8.x"),
        "{e}"
    );
    // --dotnet-allow-roll-forward gets past this check (and then needs a sidecar build).
    let h = SidecarHost::new(SidecarConfig {
        dotnet: Some(dotnet),
        allow_roll_forward: true,
        sidecar: Some(dir.path().join("missing.dll")),
        ..Default::default()
    });
    let e = h.availability().unwrap_err();
    assert!(e.0.contains("sidecar not built"), "{e}");
}

/// al-runner issues 6924 and 5590: BC 29's service-tier assemblies target .NET 10, so a run of BC 29 needs .NET 10
/// (crate al_testrun::dotnet_runtime), even when .NET 8 is installed too.
#[cfg(unix)]
#[test]
fn bc_29_needs_the_net_10_runtime_and_names_it_when_missing() {
    let dir = tempfile::tempdir().unwrap();
    let dotnet = fake_dotnet(dir.path(), "echo 'Microsoft.NETCore.App 8.0.33 [/x]'");
    let h = SidecarHost::new(SidecarConfig {
        dotnet: Some(dotnet),
        bc_major: Some(29),
        ..Default::default()
    });
    let e = h.availability().unwrap_err();
    assert!(
        e.0.starts_with("needs the .NET 10 runtime (BC 29's service tier runs on .NET 10); found 8.0.33"),
        "{e}"
    );
}

/// The process is started on the newest installed patch of the major the BC version needs, with `--fx-version`:
/// `DOTNET_ROLL_FORWARD=Major` kept it on .NET 8 whenever .NET 8 was installed (al-runner issue 6924).
#[cfg(unix)]
#[test]
fn the_sidecar_is_started_on_the_runtime_the_bc_version_needs() {
    for (bc, version) in [(29, "10.0.13"), (28, "8.0.33")] {
        let (got, dll) = started_with(|cfg| SidecarConfig {
            bc_major: Some(bc),
            ..cfg
        });
        assert_eq!(got, format!("exec --fx-version {version} {}", dll.display()), "BC {bc}");
    }
}

/// A run with a service tier runs the sidecar on the major its `Microsoft.Dynamics.Nav.Server.runtimeconfig.json` names,
/// not the BC major's table: BC 27.5.54899.58349 names 10.0.0, BC 27.5.46862.56249 names 8.0.0 (al_deps::service_runtime).
#[cfg(unix)]
#[test]
fn a_service_tier_names_the_runtime_the_sidecar_is_started_on() {
    for (netcore, version) in [("10.0.0", "10.0.13"), ("8.0.0", "8.0.33")] {
        let svc = tempfile::tempdir().unwrap();
        std::fs::write(
            svc.path().join("Microsoft.Dynamics.Nav.Server.runtimeconfig.json"),
            format!(
                r#"{{"runtimeOptions":{{"tfm":"net10.0","frameworks":[{{"name":"Microsoft.NETCore.App","version":"{netcore}"}}]}}}}"#
            ),
        )
        .unwrap();
        let (got, dll) = started_with(|cfg| SidecarConfig {
            bc_major: Some(27),
            service_runtime: Some(ServiceRuntime::of_dir(svc.path().to_path_buf())),
            ..cfg
        });
        assert_eq!(
            got,
            format!("exec --fx-version {version} {}", dll.display()),
            "{netcore}"
        );
    }
}

/// A service tier whose runtime cannot be read refuses every DotNet call with the reason; no runtime is guessed.
#[test]
fn a_service_folder_without_its_runtime_config_refuses_every_dotnet_call() {
    let svc = tempfile::tempdir().unwrap();
    let h = SidecarHost::new(SidecarConfig {
        bc_major: Some(27),
        service_runtime: Some(ServiceRuntime::of_dir(svc.path().to_path_buf())),
        ..Default::default()
    });
    let e = h.availability().unwrap_err();
    assert!(
        e.0.contains("is not known: it has no Microsoft.Dynamics.Nav.Server.runtimeconfig.json"),
        "{e}"
    );
    let mut sess = h.open_session(&DotNetSessionConfig::default());
    let why = refused(sess.invoke(st("System.Convert"), "ToInt32", vec![s("1")]));
    assert!(why.contains("runtimeconfig.json"), "{why}");
    sess.close();
}

/// A fetched service tier whose runtime configuration is neither cached nor fetchable (downloading off) runs on the
/// .NET version measured for that build, else on the nearest known build's (al-runner issue 12727); the BC major's table
/// (8 for BC 27) is not used in its place.
#[cfg(unix)]
#[test]
fn a_fetched_tier_without_its_runtime_config_takes_the_nearest_known_build() {
    for (build, version) in [("27.5.54899.58349", "10.0.13"), ("27.5.1.1", "8.0.33")] {
        let cache = tempfile::tempdir().unwrap();
        let tier = Arc::new(al_deps::service_tier::ServiceTier::new(
            al_deps::artifact::HttpCdn::new("http://127.0.0.1:9"),
            cache.path(),
            al_deps::build::BuildId::parse(build).unwrap(),
            false,
        ));
        let (got, dll) = started_with(|cfg| SidecarConfig {
            bc_major: Some(27),
            service_runtime: Some(ServiceRuntime::of_tier(tier, None)),
            ..cfg
        });
        assert_eq!(got, format!("exec --fx-version {version} {}", dll.display()), "{build}");
    }
}

/// Review round 1 of PR 12748: a DotNet call of a run whose own runtime configuration cannot be had flags the test
/// when another build's folder is probed, also for a measured build; without that folder it does not.
#[cfg(unix)]
#[test]
fn a_dotnet_call_beside_another_builds_folder_flags_the_test() {
    use al_builtins::assumptions::{Assumption, clear_hits, marked};
    let other = tempfile::tempdir().unwrap();
    std::fs::write(
        other.path().join("Microsoft.Dynamics.Nav.Server.runtimeconfig.json"),
        r#"{"runtimeOptions":{"frameworks":[{"name":"Microsoft.NETCore.App","version":"10.0.0"}]}}"#,
    )
    .unwrap();
    for other_build_dir in [None, Some(other.path().to_path_buf())] {
        let (dir, cache) = (tempfile::tempdir().unwrap(), tempfile::tempdir().unwrap());
        let dll = dir.path().join("AlDotNetSidecar.dll");
        std::fs::write(&dll, b"").unwrap();
        let frame = |reply: String| format!("printf '\\{:03o}\\000\\000\\000'\nprintf '%s' '{reply}'", reply.len());
        let mut script = vec![
            "if [ \"$1\" = \"--list-runtimes\" ]; then printf 'Microsoft.NETCore.App 10.0.13 [/x]\\n'; exit 0; fi"
                .to_string(),
            frame(format!(
                r#"{{"id":1,"ok":true,"value":{{"protocol":{PROTOCOL},"compatible":true,"major":10}}}}"#
            )),
        ];
        // With a folder to probe, the start asks for the probe before the first call.
        let call = if other_build_dir.is_some() {
            script.push(frame(r#"{"id":2,"ok":true,"value":null}"#.to_string()));
            3
        } else {
            2
        };
        script.push(frame(format!(
            r#"{{"id":{call},"ok":false,"kind":"refused","reason":"m"}}"#
        )));
        script.push("sleep 2".to_string());
        let script = script.join("\n");
        let tier = Arc::new(al_deps::service_tier::ServiceTier::new(
            al_deps::artifact::HttpCdn::new("http://127.0.0.1:9"),
            cache.path(),
            al_deps::build::BuildId::parse("29.0.54011.58356").unwrap(),
            false,
        ));
        let flagged = other_build_dir.is_some();
        let h = SidecarHost::new(SidecarConfig {
            dotnet: Some(fake_dotnet(dir.path(), &script)),
            sidecar: Some(dll),
            service_runtime: Some(ServiceRuntime::of_tier(tier, None)),
            other_build_dir,
            ..Default::default()
        });
        let mut sess = h.open_session(&DotNetSessionConfig::default());
        clear_hits();
        // The call reaches the sidecar: the fake's own reply comes back.
        assert_eq!(refused(sess.invoke(st("System.Convert"), "ToInt32", vec![s("1")])), "m");
        assert_eq!(marked(Assumption::DotnetVersionInheritsNearestMeasured), flagged);
        sess.close();
    }
}

/// The arguments a fake `dotnet` with .NET 8.0.33, 10.0.8 and 10.0.13 installed is started with under the configuration
/// `configure` makes, and the sidecar path.
#[cfg(unix)]
fn started_with(configure: impl FnOnce(SidecarConfig) -> SidecarConfig) -> (String, PathBuf) {
    let dir = tempfile::tempdir().unwrap();
    let dll = dir.path().join("AlDotNetSidecar.dll");
    std::fs::write(&dll, b"").unwrap();
    let args = dir.path().join("args.txt");
    // A hello of protocol 99 ends the start right after the arguments were written down.
    let reply = r#"{"id":1,"ok":true,"value":{"protocol":99,"compatible":false,"major":8}}"#;
    let len = reply.len();
    let script = [
        "if [ \"$1\" = \"--list-runtimes\" ]; then printf 'Microsoft.NETCore.App 8.0.33 [/x]\\nMicrosoft.NETCore.App 10.0.8 [/x]\\nMicrosoft.NETCore.App 10.0.13 [/x]\\n'; exit 0; fi".to_string(),
        format!("echo \"$@\" > '{}'", args.display()),
        format!("printf '\\{len:03o}\\000\\000\\000'"),
        format!("printf '%s' '{reply}'"),
        "sleep 5".to_string(),
    ]
    .join("\n");
    let dotnet = fake_dotnet(dir.path(), &script);
    let h = SidecarHost::new(configure(SidecarConfig {
        dotnet: Some(dotnet),
        sidecar: Some(dll.clone()),
        ..Default::default()
    }));
    h.availability().expect("the runtime is installed");
    let mut sess = h.open_session(&DotNetSessionConfig::default());
    let why = refused(sess.invoke(st("System.Convert"), "ToInt32", vec![s("1")]));
    assert!(why.contains("protocol mismatch"), "{why}");
    sess.close();
    let got = std::fs::read_to_string(&args).unwrap().trim().to_string();
    (got, dll)
}

/// A type the assembly defines but the runtime cannot load names the load error, so a missing or too new dependency
/// shows (al-runner issue 6924: the inner FileNotFoundException of System.Runtime 10.0 was dropped).
#[test]
fn a_type_that_does_not_load_names_the_type_load_error() {
    let Some(h) = host() else { return };
    let mut sess = h.open_session(&DotNetSessionConfig::default());
    let why = refused(sess.invoke(
        DotNetTarget::Static(DotNetType {
            assembly: "System.Runtime".into(),
            name: "System.NoSuchTypeAnywhere".into(),
            ..Default::default()
        }),
        "Foo",
        vec![],
    ));
    assert!(
        why.contains("type 'System.NoSuchTypeAnywhere' not found in assembly 'System.Runtime': TypeLoadException: Could not load type 'System.NoSuchTypeAnywhere'"),
        "{why}"
    );
    sess.close();
}

#[cfg(unix)]
#[test]
fn an_unbuilt_sidecar_is_unavailable_with_the_publish_command() {
    let dir = tempfile::tempdir().unwrap();
    let dotnet = fake_dotnet(dir.path(), "echo 'Microsoft.NETCore.App 8.0.1 [/x]'");
    let h = SidecarHost::new(SidecarConfig {
        dotnet: Some(dotnet),
        sidecar: Some(dir.path().join("AlDotNetSidecar.dll")),
        ..Default::default()
    });
    let e = h.availability().unwrap_err();
    assert!(e.0.contains("sidecar not built"), "{e}");
}

#[cfg(unix)]
#[test]
fn a_protocol_mismatch_is_a_refusal_naming_both_versions() {
    refuses_a_helper_speaking(99, false);
}

// A helper of protocol 6 sends rewrite replies without the writer tag (al-vm `dotnet/zip_blob_writes.rs`): the handshake
// refuses it rather than reading its rewrites as untagged, even when it calls itself compatible.
#[cfg(unix)]
#[test]
fn a_helper_of_protocol_6_is_refused() {
    refuses_a_helper_speaking(6, true);
}

#[cfg(unix)]
fn refuses_a_helper_speaking(version: u64, compatible: bool) {
    let dir = tempfile::tempdir().unwrap();
    let dll = dir.path().join("AlDotNetSidecar.dll");
    std::fs::write(&dll, b"").unwrap();
    // `dotnet --list-runtimes` answers; run as `dotnet <dll>` it writes one hello frame of `version`.
    let reply = format!(r#"{{"id":1,"ok":true,"value":{{"protocol":{version},"compatible":{compatible},"major":8}}}}"#);
    let len = reply.len();
    let script = [
        "if [ \"$1\" = \"--list-runtimes\" ]; then echo 'Microsoft.NETCore.App 8.0.1 [/x]'; exit 0; fi".to_string(),
        format!("printf '\\{len:03o}\\000\\000\\000'"),
        format!("printf '%s' '{reply}'"),
        "sleep 5".to_string(),
    ]
    .join("\n");
    let dotnet = fake_dotnet(dir.path(), &script);
    let h = SidecarHost::new(SidecarConfig {
        dotnet: Some(dotnet),
        sidecar: Some(dll),
        ..Default::default()
    });
    h.availability().expect("looks fine until it starts");
    let mut sess = h.open_session(&DotNetSessionConfig::default());
    let why = refused(sess.invoke(st("System.Convert"), "ToInt32", vec![s("1")]));
    assert!(
        why.contains("protocol mismatch")
            && why.contains(&format!("speaks version {version}"))
            && why.contains(&format!("host version {PROTOCOL}")),
        "{why}"
    );
    sess.close();
}

#[cfg(unix)]
#[test]
fn a_sidecar_that_dies_is_reported_with_its_exit_status_and_last_stderr_line() {
    let dir = tempfile::tempdir().unwrap();
    let dll = dir.path().join("AlDotNetSidecar.dll");
    std::fs::write(&dll, b"").unwrap();
    let script = "if [ \"$1\" = \"--list-runtimes\" ]; then echo 'Microsoft.NETCore.App 8.0.1 [/x]'; exit 0; fi\n\
                  echo 'boom: out of memory' >&2\nexit 3";
    let dotnet = fake_dotnet(dir.path(), script);
    let h = SidecarHost::new(SidecarConfig {
        dotnet: Some(dotnet),
        sidecar: Some(dll),
        ..Default::default()
    });
    let mut sess = h.open_session(&DotNetSessionConfig::default());
    let why = refused(sess.invoke(st("System.Convert"), "ToInt32", vec![s("1")]));
    assert!(
        why.contains("exit") && why.contains("3") && why.contains("boom: out of memory"),
        "{why}"
    );
    sess.close();
}

#[test]
fn the_marshalling_table_against_the_real_sidecar_decodes_each_row_to_its_clr_type() {
    // The same rows as the fake-host table in al-vm/tests/dotnet.rs, now read back by .NET itself:
    // Convert.GetTypeCode names the CLR type the sidecar decoded a wire value to.
    let Some(h) = host() else { return };
    let mut sess = h.open_session(&DotNetSessionConfig::default());
    let rows: Vec<(DotNetValue, &str)> = vec![
        (DotNetValue::Str("x".into()), "String"),
        (DotNetValue::Int32(-5), "Int32"),
        (DotNetValue::Int64(5_000_000_000), "Int64"),
        (DotNetValue::Byte(200), "Byte"),
        (DotNetValue::Char(65), "Char"),
        (DotNetValue::Bool(true), "Boolean"),
        (DotNetValue::Decimal("1.5".into()), "Decimal"),
        (DotNetValue::DateTime(638_396_640_000_000_000), "DateTime"),
        (DotNetValue::Null, "Empty"),
    ];
    for (wire, want) in rows {
        let r = sess
            .invoke(st("System.Convert"), "GetTypeCode", vec![arg(wire.clone())])
            .unwrap_or_else(|e| panic!("{wire:?}: {e:?}"));
        let DotNetValue::Enum { name, .. } = r.value else {
            panic!("{wire:?}")
        };
        assert_eq!(name, want, "{wire:?}");
    }
    // Guid and TimeSpan have no TypeCode: their text shows the decoded value.
    let g = [
        0x01, 0x23, 0x45, 0x67, 0x89, 0xAB, 0xCD, 0xEF, 0x01, 0x23, 0x45, 0x67, 0x89, 0xAB, 0xCD, 0xEF,
    ];
    let r = sess.invoke(
        st("System.Convert"),
        "ToString",
        vec![arg(DotNetValue::Guid(g)), arg(DotNetValue::Null)],
    );
    let _ = r; // overload with an IFormatProvider; the one-argument form is below
    let r = sess
        .invoke(
            st("System.String"),
            "Concat",
            vec![arg(DotNetValue::Guid(g)), arg(DotNetValue::Str("!".into()))],
        )
        .unwrap();
    assert_eq!(text_of(&r), "01234567-89ab-cdef-0123-456789abcdef!");
    let r = sess
        .invoke(
            st("System.String"),
            "Concat",
            vec![
                arg(DotNetValue::TimeSpan(15_000_000)),
                arg(DotNetValue::Str("!".into())),
            ],
        )
        .unwrap();
    assert_eq!(text_of(&r), "00:00:01.5000000!");
    // An AL Integer given to a .NET enum parameter becomes the enum.
    let bytes = handle_of(
        &sess
            .invoke(st("System.Convert"), "FromBase64String", vec![s("aGk=")])
            .unwrap(),
    );
    let r = sess
        .invoke(
            st("System.Convert"),
            "ToBase64String",
            vec![
                arg(DotNetValue::Handle {
                    handle: bytes,
                    ty: "System.Byte[]".into(),
                }),
                arg(DotNetValue::Int32(0)),
            ],
        )
        .unwrap();
    assert_eq!(text_of(&r), "aGk=");
    sess.close();
}

// ---- start-up is measured apart from the calls (perf budget, sidecar-start) -------------

#[test]
fn the_host_reports_how_many_sidecars_started_and_how_long_starting_took() {
    let Some(h) = host() else { return };
    let none = h.stats();
    assert_eq!(none.started, 0, "nothing started yet: {none:?}");
    // Finding `dotnet` (it runs `dotnet --list-runtimes`) is timed apart from the processes.
    assert!(none.find_total > Duration::ZERO, "{none:?}");
    let mut a = h.open_session(&DotNetSessionConfig::default());
    a.invoke(st("System.Convert"), "ToInt32", vec![s("1")]).unwrap();
    a.invoke(st("System.Convert"), "ToInt32", vec![s("2")]).unwrap();
    let one = h.stats();
    assert_eq!(one.started, 1, "two calls in one session are one process: {one:?}");
    assert!(
        one.start_total > Duration::ZERO && one.start_max == one.start_total,
        "{one:?}"
    );
    assert_eq!(one.calls, 2, "{one:?}");
    let mut b = h.open_session(&DotNetSessionConfig::default());
    b.invoke(st("System.Convert"), "ToInt32", vec![s("3")]).unwrap();
    let two = h.stats();
    assert_eq!(two.started, 2, "{two:?}");
    assert!(
        two.start_total >= two.start_max && two.start_max > Duration::ZERO,
        "{two:?}"
    );
    a.close();
    b.close();
}

// ---- standby sidecars: started in the background, used once (ADR-014 section 6) --------

/// Waits until `n` sidecar processes have finished starting.
fn wait_for_started(h: &SidecarHost, n: usize) {
    let until = std::time::Instant::now() + Duration::from_secs(60);
    while h.stats().started < n {
        assert!(
            std::time::Instant::now() < until,
            "no {n} standby started: {:?}",
            h.stats()
        );
        std::thread::sleep(Duration::from_millis(5));
    }
}

fn entries_of(dir: &Path) -> usize {
    std::fs::read_dir(dir).unwrap().count()
}

#[test]
fn a_session_takes_a_standby_that_started_in_the_background_and_waits_for_nothing() {
    let Some(h) = host() else { return };
    h.prewarm(1);
    wait_for_started(&h, 1);
    let ready = h.stats();
    let mut a = h.open_session(&DotNetSessionConfig::default());
    a.invoke(st("System.Convert"), "ToInt32", vec![s("1")]).unwrap();
    let used = h.stats();
    assert_eq!(used.from_standby, 1, "{used:?}");
    // Starting took real time; the session did not wait for it.
    assert!(ready.start_total > Duration::ZERO, "{ready:?}");
    // (Finding `dotnet`, and building the sidecar on a cold cache, was waited for before.)
    let waited = used.waited_total - ready.waited_total;
    assert!(
        waited < ready.start_total / 2,
        "waited {waited:?}, start {:?}",
        ready.start_total
    );
    a.close();
    h.shutdown();
}

#[test]
fn a_session_that_calls_while_the_standby_is_starting_waits_for_it_instead_of_starting_another() {
    let Some(h) = host() else { return };
    h.prewarm(1);
    let mut a = h.open_session(&DotNetSessionConfig::default());
    a.invoke(st("System.Convert"), "ToInt32", vec![s("1")]).unwrap();
    assert_eq!(h.stats().from_standby, 1, "{:?}", h.stats());
    a.close();
    h.shutdown();
}

#[test]
fn a_standby_is_used_by_one_session_only_so_static_state_still_does_not_leak() {
    let Some(h) = host() else { return };
    h.prewarm(2);
    wait_for_started(&h, 2);
    let mut a = h.open_session(&DotNetSessionConfig::default());
    a.invoke(st("System.AppContext"), "SetData", vec![s("k"), s("v")])
        .unwrap();
    let mut b = h.open_session(&DotNetSessionConfig::default());
    assert_eq!(
        b.invoke(st("System.AppContext"), "GetData", vec![s("k")])
            .unwrap()
            .value,
        DotNetValue::Null,
        "a second session gets its own process, standby or not"
    );
    a.close();
    b.close();
    h.shutdown();
}

#[test]
fn a_taken_standby_is_replaced_and_shutdown_removes_the_ones_nobody_used() {
    let work = tempfile::tempdir().unwrap();
    let Some(h) = host_with(SidecarConfig {
        work_root: Some(work.path().to_path_buf()),
        ..config()
    }) else {
        return;
    };
    h.prewarm(1);
    wait_for_started(&h, 1);
    let mut a = h.open_session(&DotNetSessionConfig::default());
    a.invoke(st("System.Convert"), "ToInt32", vec![s("1")]).unwrap();
    wait_for_started(&h, 2); // the taken one was replaced
    a.close();
    h.shutdown();
    assert_eq!(h.stats().started, 2, "nothing starts after shutdown: {:?}", h.stats());
    assert_eq!(entries_of(work.path()), 0, "every working folder is gone");
    // After shutdown a session still works; it starts its own process.
    let mut b = h.open_session(&DotNetSessionConfig::default());
    b.invoke(st("System.Convert"), "ToInt32", vec![s("1")]).unwrap();
    assert_eq!(h.stats().from_standby, 1);
    b.close();
}

#[test]
fn a_pool_kept_for_first_use_starts_nothing_until_a_session_calls_then_keeps_standbys_ready() {
    let Some(h) = host() else { return };
    h.prewarm_on_first_use(1);
    // A run that never calls .NET starts no process at all.
    std::thread::sleep(Duration::from_millis(200));
    assert_eq!(h.stats().started, 0, "{:?}", h.stats());
    // The first session pays for its own start; a standby starts beside it for the next one.
    let mut a = h.open_session(&DotNetSessionConfig::default());
    a.invoke(st("System.Convert"), "ToInt32", vec![s("1")]).unwrap();
    assert_eq!(h.stats().from_standby, 0, "{:?}", h.stats());
    wait_for_started(&h, 2);
    let mut b = h.open_session(&DotNetSessionConfig::default());
    b.invoke(st("System.Convert"), "ToInt32", vec![s("1")]).unwrap();
    assert_eq!(h.stats().from_standby, 1, "{:?}", h.stats());
    a.close();
    b.close();
    h.shutdown();
}

#[cfg(unix)]
#[test]
fn a_standby_that_cannot_start_leaves_the_session_to_report_the_reason() {
    let dir = tempfile::tempdir().unwrap();
    let dll = dir.path().join("AlDotNetSidecar.dll");
    std::fs::write(&dll, b"").unwrap();
    let script = "if [ \"$1\" = \"--list-runtimes\" ]; then echo 'Microsoft.NETCore.App 8.0.1 [/x]'; exit 0; fi\necho boom >&2\nexit 3";
    let h = SidecarHost::new(SidecarConfig {
        dotnet: Some(fake_dotnet(dir.path(), script)),
        sidecar: Some(dll),
        ..Default::default()
    });
    h.prewarm(2);
    let mut a = h.open_session(&DotNetSessionConfig::default());
    let why = refused(a.invoke(st("System.Convert"), "ToInt32", vec![s("1")]));
    assert!(why.contains("sidecar process ended") || why.contains("boom"), "{why}");
    assert_eq!(h.stats().from_standby, 0);
    a.close();
    h.shutdown();
}

// ---- ADR-024: CopyStream with a .NET stream ----------------------------------------------

#[test]
fn stream_write_appends_to_a_stream_and_stream_read_returns_the_whole_memory_stream() {
    let Some(h) = host() else { return };
    let mut sess = h.open_session(&DotNetSessionConfig::default());
    let m = sess.construct(&ty("System.IO.MemoryStream"), vec![]).unwrap();
    let m = handle_of(&m);
    sess.stream_write(m, b"hello world").unwrap();
    let len = sess.get_property(DotNetTarget::Instance(m), "Position").unwrap();
    assert_eq!(len.value, DotNetValue::Int64(11), "the position is at the end");
    sess.invoke(
        DotNetTarget::Instance(m),
        "Seek",
        vec![arg(DotNetValue::Int64(6)), arg(DotNetValue::Int32(0))],
    )
    .unwrap();
    // Whatever the position, the whole stream; the position is 0 afterwards.
    assert_eq!(sess.stream_read(m, None).unwrap(), b"hello world");
    let pos = sess.get_property(DotNetTarget::Instance(m), "Position").unwrap();
    assert_eq!(pos.value, DotNetValue::Int64(0));
    // With a count: from the current position, which then follows the count.
    assert_eq!(sess.stream_read(m, Some(5)).unwrap(), b"hello");
    let pos = sess.get_property(DotNetTarget::Instance(m), "Position").unwrap();
    assert_eq!(pos.value, DotNetValue::Int64(5));
    sess.close();
}

/// The default `array_write` over an array .NET holds (`GZipStream.Read`, al-vm `dotnet/gzip_read.rs`).
#[test]
fn array_write_changes_the_array_a_memory_stream_reads() {
    let Some(h) = host() else { return };
    let mut sess = h.open_session(&DotNetSessionConfig::default());
    let four = vec![arg(DotNetValue::Str("AQIDBA==".into()))];
    let convert = DotNetTarget::Static(ty("System.Convert"));
    let array = sess.invoke(convert, "FromBase64String", four).unwrap();
    let stream = sess
        .construct(&ty("System.IO.MemoryStream"), vec![arg(array.value.clone())])
        .unwrap();
    sess.array_write(handle_of(&array), 1, &[8, 9]).unwrap();
    assert_eq!(sess.stream_read(handle_of(&stream), None).unwrap(), [1, 8, 9, 4]);
    sess.close();
}

#[test]
fn stream_ops_refuse_a_handle_that_is_not_a_stream_and_a_read_of_a_stream_that_is_not_a_memory_stream() {
    let Some(h) = host() else { return };
    let mut sess = h.open_session(&DotNetSessionConfig::default());
    let b = sess.construct(&ty("System.Text.StringBuilder"), vec![]).unwrap();
    let why = refused_text(sess.stream_write(handle_of(&b), b"x"));
    assert!(
        why.contains("System.Text.StringBuilder") && why.contains("Stream"),
        "{why}"
    );
    let why = refused_text(sess.stream_read(handle_of(&b), None).map(|_| ()));
    assert!(why.contains("System.Text.StringBuilder"), "{why}");
    sess.close();
}

fn refused_text(r: Result<(), DotNetFailure>) -> String {
    match r {
        Err(DotNetFailure::Refused(s)) => s,
        other => panic!("expected a refusal, got {other:?}"),
    }
}

// ---- ADR-024 follow-up: a static member read through an object of a derived type ----------

#[test]
fn a_static_member_is_found_through_an_instance_of_a_derived_type() {
    // NPR `Encoding.UTF8.GetBytes(...)` on a variable that already holds an Encoding: the object's type is
    // `UTF8EncodingSealed`, and `UTF8` is a static member of its base class `Encoding`.
    let Some(h) = host() else { return };
    let mut sess = h.open_session(&DotNetSessionConfig::default());
    let enc = sess.get_property(st("System.Text.Encoding"), "UTF8").unwrap();
    let enc = handle_of(&enc);
    let again = sess.get_property(DotNetTarget::Instance(enc), "UTF8").unwrap();
    assert!(matches!(again.value, DotNetValue::Handle { .. }), "{again:?}");
    sess.close();
}

#[test]
fn a_property_called_with_parentheses_reads_the_property() {
    // NPR CloudflareMediaImpl: `DotNetEncoding.UTF8();` AL lets a property be written as a call.
    let Some(h) = host() else { return };
    let mut sess = h.open_session(&DotNetSessionConfig::default());
    let r = sess.invoke(st("System.Text.Encoding"), "UTF8", vec![]).unwrap();
    assert!(matches!(r.value, DotNetValue::Handle { .. }), "{r:?}");
    // With an argument it is still not a property.
    let why = refused(sess.invoke(st("System.Text.Encoding"), "UTF8", vec![s("x")]));
    assert!(why.contains("not found"), "{why}");
    sess.close();
}

#[test]
fn a_member_can_be_called_on_a_boxed_primitive() {
    let Some(h) = host() else { return };
    let mut sess = h.open_session(&DotNetSessionConfig::default());
    // 2022-01-01 in ticks since 0001-01-01.
    let ticks = 738_156i64 * 864_000_000_000;
    let r = sess
        .get_property(DotNetTarget::Value(DotNetValue::DateTime(ticks)), "Year")
        .unwrap();
    assert_eq!(r.value, DotNetValue::Int32(2022));
    let r = sess
        .invoke(DotNetTarget::Value(DotNetValue::Byte(7)), "ToString", vec![])
        .unwrap();
    assert_eq!(r.value, DotNetValue::Str("7".into()));
    sess.close();
}

#[test]
fn a_settable_property_called_with_one_argument_is_assigned() {
    // System Application "XML DOM Management".XMLEscape: `XMLNode.InnerText(Text); exit(XMLNode.InnerXml);` AL lets a
    // property be written as a call, with the value as the one argument. A read-only property stays refused.
    let Some(h) = host() else { return };
    let mut sess = h.open_session(&DotNetSessionConfig::default());
    let doc = handle_of(&sess.construct(&ty("System.Xml.XmlDocument"), vec![]).unwrap());
    let el = handle_of(
        &sess
            .invoke(DotNetTarget::Instance(doc), "CreateElement", vec![s("E")])
            .unwrap(),
    );
    sess.invoke(DotNetTarget::Instance(el), "InnerText", vec![s("a<b & c")])
        .unwrap();
    let xml = sess.get_property(DotNetTarget::Instance(el), "InnerXml").unwrap();
    assert_eq!(xml.value, DotNetValue::Str("a&lt;b &amp; c".into()));
    let why = refused(sess.invoke(DotNetTarget::Instance(el), "LocalName", vec![s("x")]));
    assert!(why.contains("not found"), "{why}");
    sess.close();
}

/// AL spells a .NET indexer by the name the framework gives it (`IndexerName`), for the attribute
/// collection `ItemOf`; the Microsoft test apps call `Attributes.ItemOf('name')` and `ItemOf(0)`.
#[test]
fn an_indexer_is_called_by_its_indexer_name_with_its_arguments() {
    let Some(h) = host() else { return };
    let mut sess = h.open_session(&DotNetSessionConfig::default());
    let doc = handle_of(&sess.construct(&ty("System.Xml.XmlDocument"), vec![]).unwrap());
    sess.invoke(DotNetTarget::Instance(doc), "LoadXml", vec![s("<r a=\"1\" b=\"2\"/>")])
        .unwrap();
    let root = handle_of(
        &sess
            .get_property(DotNetTarget::Instance(doc), "DocumentElement")
            .unwrap(),
    );
    let attrs = handle_of(&sess.get_property(DotNetTarget::Instance(root), "Attributes").unwrap());
    let by_name = handle_of(
        &sess
            .invoke(DotNetTarget::Instance(attrs), "ItemOf", vec![s("b")])
            .unwrap(),
    );
    let v = sess.get_property(DotNetTarget::Instance(by_name), "Value").unwrap();
    assert_eq!(text_of(&v), "2");
    let by_pos = handle_of(
        &sess
            .invoke(
                DotNetTarget::Instance(attrs),
                "ItemOf",
                vec![arg(DotNetValue::Int32(0))],
            )
            .unwrap(),
    );
    let v = sess.get_property(DotNetTarget::Instance(by_pos), "Value").unwrap();
    assert_eq!(text_of(&v), "1");
    sess.close();
}

/// AL assigns through a .NET indexer by calling it with the index arguments and the value last: System Application
/// "Business Chart Impl." writes `DataRow.Item(ColumnName, Value)` and reads `DataRow.Item(ColumnName)` back (corpus
/// corpus:"LT AU Edge Tests"/BusinessChartBuffer_Initialize_InTest BusinessChartBuffer_Initialize_InTest, real BC 27-29:
/// SetValueByIndex(0, 0, 7) then GetValue answers 7).
#[test]
fn an_indexer_called_with_one_argument_more_than_its_index_is_assigned() {
    let Some(h) = host() else { return };
    let mut sess = h.open_session(&DotNetSessionConfig::default());
    let table = handle_of(
        &sess
            .construct(&ty("System.Data.DataTable"), vec![s("DataTable")])
            .unwrap(),
    );
    let cols = handle_of(&sess.get_property(DotNetTarget::Instance(table), "Columns").unwrap());
    sess.invoke(DotNetTarget::Instance(cols), "Add", vec![s("Month")])
        .unwrap();
    let row = handle_of(&sess.invoke(DotNetTarget::Instance(table), "NewRow", vec![]).unwrap());
    sess.invoke(DotNetTarget::Instance(row), "Item", vec![s("Month"), s("Jan")])
        .unwrap();
    let v = sess
        .invoke(DotNetTarget::Instance(row), "Item", vec![s("Month")])
        .unwrap();
    assert_eq!(text_of(&v), "Jan");
    // An Integer value also fits the two-argument getter `Item(String, DataRowVersion)`; the setter is the closer fit.
    sess.invoke(
        DotNetTarget::Instance(row),
        "Item",
        vec![s("Month"), arg(DotNetValue::Int32(7))],
    )
    .unwrap();
    let v = sess
        .invoke(DotNetTarget::Instance(row), "Item", vec![s("Month")])
        .unwrap();
    assert_eq!(text_of(&v), "7");
    sess.close();
}

/// `foreach` over an XmlAttributeCollection with no attributes (Base App "XML DOM Management".AddNamespaces, al-runner
/// issue 6316): GetEnumerator returns System.Xml.EmptyEnumerator, which implements IEnumerator.MoveNext and Current only
/// explicitly. The loop calls them by name, so they answer through the IEnumerator interface: MoveNext is false.
#[test]
fn move_next_and_current_answer_through_ienumerator_on_an_explicit_implementation() {
    let Some(h) = host() else { return };
    let mut sess = h.open_session(&DotNetSessionConfig::default());
    let doc = handle_of(&sess.construct(&ty("System.Xml.XmlDocument"), vec![]).unwrap());
    sess.invoke(DotNetTarget::Instance(doc), "LoadXml", vec![s("<r/>")])
        .unwrap();
    let root = handle_of(
        &sess
            .get_property(DotNetTarget::Instance(doc), "DocumentElement")
            .unwrap(),
    );
    let attrs = handle_of(&sess.get_property(DotNetTarget::Instance(root), "Attributes").unwrap());
    let en = handle_of(
        &sess
            .invoke(DotNetTarget::Instance(attrs), "GetEnumerator", vec![])
            .unwrap(),
    );
    let more = sess.invoke(DotNetTarget::Instance(en), "MoveNext", vec![]).unwrap();
    assert_eq!(more.value, DotNetValue::Bool(false));
    sess.close();
}

// A generic type AL declares without type arguments (System Application's ABS/AFS Operation Payload declares
// `GenericSortedDictionary2` and calls `SortedDictionary.SortedDictionary()`): BC closes it over System.Object, as the closed
// type name in its messages shows (corpus:"LT Y17 DotNet Dictionary"/DnDict_DuplicateAdd, corpus:"LT Y17 DotNet Dictionary"/DnDict_Item_Missing).
#[test]
fn an_open_generic_type_is_constructed_closed_over_object() {
    let Some(h) = host() else { return };
    let mut sess = h.open_session(&DotNetSessionConfig::default());
    let d = sess
        .construct(&ty("System.Collections.Generic.SortedDictionary`2"), vec![])
        .unwrap();
    assert!(
        matches!(&d.value, DotNetValue::Handle { ty, .. } if ty.starts_with("System.Collections.Generic.SortedDictionary`2[[System.Object")),
        "{:?}",
        d.value
    );
    let d = handle_of(&d);
    sess.invoke(DotNetTarget::Instance(d), "Add", vec![s("b"), s("2")])
        .unwrap();
    sess.invoke(DotNetTarget::Instance(d), "Add", vec![s("a"), s("1")])
        .unwrap();
    let n = sess.get_property(DotNetTarget::Instance(d), "Count").unwrap();
    assert_eq!(n.value, DotNetValue::Int32(2));
}

/// The helper built from `tools/dotnet-sidecar` is ReadyToRun (the csproj's `AlReadyToRun`): every DotNet session starts
/// a sidecar process, which would otherwise JIT-compile the dispatch code each time (about 1 % of a full BC 29 run's
/// instructions). A ReadyToRun image carries the `RTR` signature of its ReadyToRun header; a JIT-only build does not.
/// The ReadyToRun packs come from NuGet: a machine without access to them gets the plain build, and this test fails there.
#[test]
fn the_sidecar_built_from_source_is_ready_to_run() {
    let Some(h) = host() else { return };
    let dll = h.sidecar_path().expect("the host resolved its sidecar");
    let bytes = std::fs::read(&dll).unwrap();
    assert!(
        bytes.windows(4).any(|w| w == b"RTR\0"),
        "{} is not a ReadyToRun image",
        dll.display()
    );
}

// ---- DotNet members written in another letter case (al-runner issue 6897) ------------------------------------------
// AL does not tell identifiers apart by case: Base Application codeunit 1203 writes `XmlElement.OuterXML` for the .NET
// `OuterXml` (ImportXMLFiletoDataExch.Codeunit.al:106; Microsoft test Tests-Data Exchange codeunit 132547
// ReadElementFromXMLFileUTF8NodeNameUsingXmlReader runs it). Pinned by corpus:"LT R6897 DotNet Member Case".

fn fixture() -> DotNetType {
    DotNetType {
        assembly: "AlDotNetSidecar".into(),
        name: "AlDotNetSidecar.CaseFixture".into(),
        ..Default::default()
    }
}

#[test]
fn a_member_written_in_another_case_binds_for_get_set_invoke_and_static_members() {
    let Some(h) = host() else { return };
    let mut sess = h.open_session(&DotNetSessionConfig::default());
    let doc = handle_of(&sess.construct(&ty("System.Xml.XmlDocument"), vec![]).unwrap());
    let d = || DotNetTarget::Instance(doc);
    // A member written exactly.
    sess.invoke(d(), "LoadXml", vec![s("<a><b>x</b></a>")]).unwrap();
    // Method, in lower and upper case.
    sess.invoke(d(), "loadxml", vec![s("<a><b>x</b></a>")]).unwrap();
    sess.invoke(d(), "LOADXML", vec![s("<a><b>x</b></a>")]).unwrap();
    // Property get (the Base Application spelling).
    let el = handle_of(&sess.get_property(d(), "DocumentElement").unwrap());
    let outer = sess.get_property(DotNetTarget::Instance(el), "OuterXML").unwrap();
    assert_eq!(text_of(&outer), "<a><b>x</b></a>");
    // Property set.
    sess.set_property(DotNetTarget::Instance(el), "innertext", DotNetValue::Str("y".into()))
        .unwrap();
    let inner = sess.get_property(DotNetTarget::Instance(el), "InnerText").unwrap();
    assert_eq!(text_of(&inner), "y");
    // Static field and static method.
    let e = sess.get_property(st("System.String"), "empty").unwrap();
    assert_eq!(text_of(&e), "");
    let n = sess.invoke(st("System.Convert"), "TOINT32", vec![s("7")]).unwrap();
    assert_eq!(n.value, DotNetValue::Int32(7));
    // A name no member carries in any case is still a refusal.
    let why = refused(sess.get_property(d(), "NoSuchThing"));
    assert!(why.contains("not found"), "{why}");
    sess.close();
}

#[test]
fn two_members_that_differ_only_in_case_keep_an_exact_call_and_refuse_another_case() {
    let Some(h) = host() else { return };
    let mut sess = h.open_session(&DotNetSessionConfig::default());
    let obj = handle_of(&sess.construct(&fixture(), vec![]).unwrap());
    let o = || DotNetTarget::Instance(obj);
    // An exact spelling is kept, as before.
    assert_eq!(text_of(&sess.get_property(o(), "value").unwrap()), "lower");
    assert_eq!(text_of(&sess.get_property(o(), "Value").unwrap()), "upper");
    // Another spelling matches both: refused, naming both.
    let why = refused(sess.get_property(o(), "VALUE"));
    assert!(
        why.contains("'Value'") && why.contains("'value'") && why.contains("not pinned"),
        "{why}"
    );
    let why = refused(sess.set_property(o(), "VALUE", DotNetValue::Str("z".into())));
    assert!(why.contains("not pinned"), "{why}");
    let why = refused(sess.invoke(o(), "VALUE", vec![]));
    assert!(why.contains("not pinned"), "{why}");
    // One member of its own: other case binds.
    assert_eq!(text_of(&sess.get_property(o(), "SINGLE").unwrap()), "single");
    sess.close();
}

// ---- AL Text bound to a System.Guid parameter (al-runner issue 5590; assumption dotnet-text-argument-as-guid) ----

fn guid_fixture() -> DotNetType {
    DotNetType {
        assembly: "AlDotNetSidecar".into(),
        name: "AlDotNetSidecar.GuidFixture".into(),
        ..Default::default()
    }
}

const GUID_TEXT: &str = "1d5be4b5-fa4a-452d-9cdd-5db35e0599d6";

#[test]
fn a_text_that_parses_as_a_guid_binds_to_a_constructor_or_method_taking_only_a_guid() {
    let Some(h) = host() else { return };
    let mut sess = h.open_session(&DotNetSessionConfig::default());
    // System Application Image Impl. EncodeToImage: `Encoder.Encoder(QualityEncodeGuidTxt)`.
    let made = sess.construct(&guid_fixture(), vec![s(GUID_TEXT)]).unwrap();
    assert!(
        made.streams.text_converted_to_guid,
        "the conversion is reported so the runner marks the assumption"
    );
    let got = sess
        .invoke(DotNetTarget::Instance(handle_of(&made)), "Got", vec![])
        .unwrap();
    assert_eq!(text_of(&got), format!("guid {GUID_TEXT}"));
    let r = sess
        .invoke(
            DotNetTarget::Static(guid_fixture()),
            "OnlyGuid",
            vec![s(&format!("{{{}}}", GUID_TEXT.to_uppercase()))],
        )
        .unwrap();
    assert_eq!(text_of(&r), format!("guid {GUID_TEXT}"));
    sess.close();
}

#[test]
fn a_text_that_is_no_guid_or_an_overload_set_that_is_not_one_guid_stays_refused() {
    let Some(h) = host() else { return };
    let mut sess = h.open_session(&DotNetSessionConfig::default());
    let g = || DotNetTarget::Static(guid_fixture());
    let why = refused(sess.construct(&guid_fixture(), vec![s("not a guid")]));
    assert!(why.contains("no overload taking 1 argument"), "{why}");
    // A String overload exists: the text goes there, nothing is converted.
    let r = sess.invoke(g(), "Both", vec![s(GUID_TEXT)]).unwrap();
    assert_eq!(text_of(&r), format!("string {GUID_TEXT}"));
    assert!(!r.streams.text_converted_to_guid);
    // Two overloads would take the Guid.
    let why = refused(sess.invoke(g(), "Amb", vec![s(GUID_TEXT), arg(DotNetValue::Int32(1))]));
    assert!(why.contains("no overload taking 2 argument"), "{why}");
    // Only a parameter of exactly System.Guid converts.
    let why = refused(sess.invoke(g(), "Nullable", vec![s(GUID_TEXT)]));
    assert!(why.contains("no overload taking 1 argument"), "{why}");
    sess.close();
}

/// P12 of the ADR-040 amendment of 2026-11-12 (`al_builtins::rendered_text::DOTNET_ALLOWED`): the real `Regex.Replace` with the
/// pattern and replacement of `Email Message Impl.`.`ReplaceRgbaColorsWithRgb` hands a text that holds rendered content back
/// with every mark, so `dotnet_result` takes the answer (in the changed form). The known text beside a mark is rewritten as BC
/// does (corpus pull request 1371, corpus:"RX Email Body Tests"/Plain_AlphaOne_Forms alpha 1 becomes `rgb(r, g, b)`, corpus:"RX Email Body Tests"/Plain_AlphaNotOne_Unchanged another
/// alpha stays).
#[test]
fn the_rgba_replace_keeps_every_mark_of_rendered_content() {
    use al_builtins::rendered_text::{self, DOTNET_ALLOWED, Form};
    let Some(h) = host() else { return };
    let entry = &DOTNET_ALLOWED[0];
    let regex = DotNetTarget::Static(DotNetType {
        assembly: "System.Text.RegularExpressions".into(),
        name: entry.ty.into(),
        ..Default::default()
    });
    let n = rendered_text::register("Sidecar Report", "Html", "WordOne").expect("a render");
    let mark = rendered_text::mark_text(n, Form::Whole);
    let changed = rendered_text::to_changed(&mark);
    let mut sess = h.open_session(&DotNetSessionConfig::default());
    for (input, want) in [
        (mark.clone(), changed.clone()),
        (
            format!("<p style=\"color: rgba(1, 2, 3, 0.5)\">{mark}</p>{mark}"),
            format!("<p style=\"color: rgba(1, 2, 3, 0.5)\">{changed}</p>{changed}"),
        ),
        (
            format!("{mark}<p style=\"color: rgba(1,2,3,1)\">sig</p>"),
            format!("{changed}<p style=\"color: rgb(1, 2, 3)\">sig</p>"),
        ),
    ] {
        let r = sess
            .invoke(
                regex.clone(),
                entry.member,
                vec![s(&input), s(entry.pattern), s(entry.replacement)],
            )
            .unwrap();
        let out = rendered_text::dotnet_result(&input, text_of(&r)).expect("every mark kept");
        assert_eq!(out, want);
    }
    sess.close();
}

// ---- The formatting state the sidecar started with (al-runner pull request 9427, review round 1) ----------------------

/// The start culture's pattern: BC's plain space (corpus:"LT DotNet DtAmPmSpace"/AmPm_ObjectNowAndCulture).
const LONG_TIME: &str = "h:mm:ss tt";

fn current_format(sess: &mut dyn DotNetSession) -> DotNetTarget {
    let culture = sess
        .get_property(st("System.Globalization.CultureInfo"), "CurrentCulture")
        .unwrap();
    let format = sess
        .get_property(DotNetTarget::Instance(handle_of(&culture)), "DateTimeFormat")
        .unwrap();
    DotNetTarget::Instance(handle_of(&format))
}

#[test]
fn the_formatting_is_at_start_until_al_changes_the_culture_or_its_formats_and_again_when_set_back() {
    let mut cfg = config();
    cfg.reuse = Some(al_test_cli::dotnet::Reuse::Off);
    let Some(h) = host_with(cfg) else { return };
    let mut sess = h.open_session(&DotNetSessionConfig::default());
    let culture_type = st("System.Globalization.CultureInfo");
    assert!(sess.formatting_at_start(), "a fresh process");
    let format = current_format(&mut *sess);
    let pattern = sess.get_property(format.clone(), "LongTimePattern").unwrap().value;
    assert_eq!(pattern, DotNetValue::Str(LONG_TIME.into()), "BC's en-US");
    sess.set_property(format.clone(), "LongTimePattern", DotNetValue::Str("HH:mm:ss".into()))
        .unwrap();
    assert!(!sess.formatting_at_start(), "a format set in place");
    sess.set_property(format, "LongTimePattern", pattern).unwrap();
    assert!(sess.formatting_at_start(), "the format set back");
    let start = sess.get_property(culture_type.clone(), "CurrentCulture").unwrap();
    let start = DotNetValue::Handle {
        handle: handle_of(&start),
        ty: "System.Globalization.CultureInfo".into(),
    };
    let other = sess
        .construct(&ty("System.Globalization.CultureInfo"), vec![s("en-US")])
        .unwrap();
    let other = DotNetValue::Handle {
        handle: handle_of(&other),
        ty: "System.Globalization.CultureInfo".into(),
    };
    sess.set_property(culture_type.clone(), "CurrentCulture", other)
        .unwrap();
    assert!(!sess.formatting_at_start(), "another culture object, even an en-US one");
    sess.set_property(culture_type, "CurrentCulture", start).unwrap();
    assert!(sess.formatting_at_start(), "the start culture set back");
    sess.close();
}

/// Only the current culture has BC's plain space: the UI culture is an object of its own and keeps ICU's U+202F, main's text. No
/// corpus test measures it yet; a local BC 29.0 gave a plain space there too, so this expectation changes with that test.
#[test]
fn the_ui_culture_keeps_the_space_of_icu() {
    let Some(h) = host() else { return };
    let mut sess = h.open_session(&DotNetSessionConfig::default());
    let ui = sess
        .get_property(st("System.Globalization.CultureInfo"), "CurrentUICulture")
        .unwrap();
    let format = sess
        .get_property(DotNetTarget::Instance(handle_of(&ui)), "DateTimeFormat")
        .unwrap();
    let pattern = sess
        .get_property(DotNetTarget::Instance(handle_of(&format)), "LongTimePattern")
        .unwrap();
    assert_eq!(pattern.value, DotNetValue::Str("h:mm:ss\u{202F}tt".into()));
    sess.close();
}

#[test]
fn a_process_whose_session_changed_a_date_format_in_place_is_recycled() {
    let Some(h) = reuse_host() else { return };
    let mut a = h.open_session(&DotNetSessionConfig::default());
    let format = current_format(&mut *a);
    a.set_property(format, "LongTimePattern", DotNetValue::Str("HH:mm:ss".into()))
        .unwrap();
    a.close();
    let mut b = h.open_session(&DotNetSessionConfig::default());
    let format = current_format(&mut *b);
    assert_eq!(
        b.get_property(format, "LongTimePattern").unwrap().value,
        DotNetValue::Str(LONG_TIME.into()),
        "the next session does not see the pattern"
    );
    assert!(b.formatting_at_start());
    b.close();
    let st = h.stats();
    assert_eq!((st.started, st.reused, st.reset_dirty), (2, 0, 1), "{st:?}");
}

/// The UI culture is an object of its own, and the guard compares its formats too.
#[test]
fn a_process_whose_session_changed_a_date_format_of_the_ui_culture_is_recycled() {
    let Some(h) = reuse_host() else { return };
    let ui_format = |sess: &mut dyn DotNetSession| {
        let ui = sess
            .get_property(st("System.Globalization.CultureInfo"), "CurrentUICulture")
            .unwrap();
        let format = sess
            .get_property(DotNetTarget::Instance(handle_of(&ui)), "DateTimeFormat")
            .unwrap();
        DotNetTarget::Instance(handle_of(&format))
    };
    let mut a = h.open_session(&DotNetSessionConfig::default());
    let format = ui_format(&mut *a);
    let start = a.get_property(format.clone(), "LongTimePattern").unwrap().value;
    a.set_property(format, "LongTimePattern", DotNetValue::Str("HH:mm:ss".into()))
        .unwrap();
    a.close();
    let mut b = h.open_session(&DotNetSessionConfig::default());
    let format = ui_format(&mut *b);
    let next = b.get_property(format, "LongTimePattern").unwrap().value;
    assert_eq!(next, start, "the next session does not see the pattern");
    b.close();
    let st = h.stats();
    assert_eq!((st.started, st.reused, st.reset_dirty), (2, 0, 1), "{st:?}");
}

/// The places of a report that no corpus test measures keep .NET's U+202F, and the session's culture comes back after them. A
/// session that ends there leaves a clean process.
#[test]
fn the_culture_of_an_unmeasured_place_ends_with_it_and_with_its_session() {
    let Some(h) = reuse_host() else { return };
    let pattern = |sess: &mut dyn DotNetSession| {
        let format = current_format(sess);
        sess.get_property(format, "LongTimePattern").unwrap().value
    };
    let narrow = DotNetValue::Str("h:mm:ss\u{202F}tt".into());
    let mut a = h.open_session(&DotNetSessionConfig::default());
    a.set_region_culture(Some("en-US")).unwrap();
    assert_eq!(pattern(&mut *a), narrow);
    a.set_region_culture(None).unwrap();
    assert!(a.formatting_at_start(), "the start culture is back");
    a.close();
    let mut b = h.open_session(&DotNetSessionConfig::default());
    assert!(b.formatting_at_start());
    b.set_region_culture(Some("en-US")).unwrap();
    assert_eq!(pattern(&mut *b), narrow);
    b.close();
    let mut c = h.open_session(&DotNetSessionConfig::default());
    assert!(c.formatting_at_start());
    c.close();
    let st = h.stats();
    assert_eq!((st.started, st.reused, st.reset_dirty), (1, 2, 0), "{st:?}");
}

/// A time pattern that AL code wrote stays in every place, also one equal to a pattern the switch would take for its own, and so does
/// a written FullDateTimePattern, which .NET drops when the LongTimePattern is set (review of pull request 12027, round 3).
#[test]
fn a_time_pattern_written_by_al_stays_in_every_place() {
    let Some(h) = reuse_host() else { return };
    let text = |s: &str| DotNetValue::Str(s.into());
    for (written_in, pattern, value) in [
        (None, "ShortTimePattern", "h:mm\u{202F}tt"),
        (None, "LongTimePattern", "h:mm:ss\u{202F}tt"),
        (Some("en-US"), "ShortTimePattern", "h:mm tt"),
        (Some("en-US"), "LongTimePattern", LONG_TIME),
        (None, "FullDateTimePattern", "yyyy HH"),
        (Some("en-US"), "FullDateTimePattern", "yyyy HH"),
    ] {
        let mut a = h.open_session(&DotNetSessionConfig::default());
        a.set_region_culture(written_in).unwrap();
        let format = current_format(&mut *a);
        a.set_property(format.clone(), pattern, text(value)).unwrap();
        for place in [Some("en-US"), None, Some("en-US"), None] {
            a.set_region_culture(place).unwrap();
            let read = a.get_property(format.clone(), pattern).unwrap().value;
            assert_eq!(
                read,
                text(value),
                "{pattern} written in {written_in:?}, read in {place:?}"
            );
        }
        a.close();
    }
    // A later LongTimePattern of AL code ends the written FullDateTimePattern, as in .NET.
    let mut a = h.open_session(&DotNetSessionConfig::default());
    let format = current_format(&mut *a);
    for (pattern, value) in [("FullDateTimePattern", "yyyy HH"), ("LongTimePattern", "HH")] {
        a.set_property(format.clone(), pattern, text(value)).unwrap();
    }
    a.set_region_culture(Some("en-US")).unwrap();
    let full = a.get_property(format, "FullDateTimePattern").unwrap().value;
    assert_eq!(full, text("dddd, MMMM d, yyyy HH"));
    a.close();
    // So does SetAllDateTimePatterns for the long date.
    let mut a = h.open_session(&DotNetSessionConfig::default());
    let format = current_format(&mut *a);
    a.set_property(format.clone(), "FullDateTimePattern", text("yyyy HH"))
        .unwrap();
    let char = |c: char| arg(DotNetValue::Char(c as u16));
    let month = a
        .invoke(format.clone(), "GetAllDateTimePatterns", vec![char('Y')])
        .unwrap();
    a.invoke(
        format.clone(),
        "SetAllDateTimePatterns",
        vec![arg(month.value), char('D')],
    )
    .unwrap();
    a.set_region_culture(Some("en-US")).unwrap();
    let full = a.get_property(format, "FullDateTimePattern").unwrap().value;
    assert_eq!(full, text("MMMM yyyy h:mm:ss\u{202F}tt"));
    a.close();
}

/// A report without a region has the session's culture object in every place, so what AL code writes to its formats there stays
/// (corpus-pr2908:"DOT RcFormats Tests"/RcFormats_Date_OnOpenPage, _Number_OnOpenPage). The process is not used again.
#[test]
fn a_format_written_in_an_unmeasured_place_stays_after_it() {
    let Some(h) = reuse_host() else { return };
    let mut a = h.open_session(&DotNetSessionConfig::default());
    let numbers = |sess: &mut dyn DotNetSession| {
        let culture = sess
            .get_property(st("System.Globalization.CultureInfo"), "CurrentCulture")
            .unwrap();
        let format = sess
            .get_property(DotNetTarget::Instance(handle_of(&culture)), "NumberFormat")
            .unwrap();
        DotNetTarget::Instance(handle_of(&format))
    };
    a.set_region_culture(Some("en-US")).unwrap();
    let format = numbers(&mut *a);
    a.set_property(format, "NumberDecimalSeparator", DotNetValue::Str("#".into()))
        .unwrap();
    a.set_region_culture(None).unwrap();
    let format = numbers(&mut *a);
    let point = a.get_property(format, "NumberDecimalSeparator").unwrap();
    assert_eq!(text_of(&point), "#");
    let format = current_format(&mut *a);
    let time = a.get_property(format, "LongTimePattern").unwrap();
    assert_eq!(text_of(&time), LONG_TIME, "only the time patterns go back");
    a.close();
    h.open_session(&DotNetSessionConfig::default()).close();
    let st = h.stats();
    assert_eq!((st.reused, st.reset_dirty), (0, 1), "{st:?}");
}

/// The culture of a region has read-only formats (corpus-pr2908:"DOT RcFormats Tests"/RcFormats_Date_OnPreReport), and the host says
/// when an answer is the region's and not one the session's culture gives too.
#[test]
fn a_region_gives_its_own_answers_and_says_which_they_are() {
    let Some(h) = host() else { return };
    let mut sess = h.open_session(&DotNetSessionConfig::default());
    sess.set_region_culture(Some("de-DE")).unwrap();
    let format = current_format(&mut *sess);
    let name = sess.get_property(format.clone(), "ShortDatePattern").unwrap();
    assert_eq!(text_of(&name), "dd.MM.yyyy");
    let e = exception(sess.set_property(format, "ShortDatePattern", DotNetValue::Str("yyyy".into())));
    assert_eq!(e.message, "Instance is read-only.");
    sess.take_region_use();
    let mut read = |region: Option<&str>, text: &str| {
        sess.set_region_culture(region).unwrap();
        let _ = sess.invoke(st("System.DateTime"), "Parse", vec![s(text)]);
        sess.take_region_use().dates
    };
    assert!(read(Some("de-DE"), "03/04/2023"), "April 3, March 4 in the session");
    assert!(!read(Some("de-DE"), "2023-04-03"), "the same day in every culture");
    assert!(!read(Some("de-DE"), ""), "the same exception in every culture");
    assert!(!read(None, "03/04/2023"), "the session's own culture");
    sess.set_region_culture(Some("de-DE")).unwrap();
    let out = DotNetArg {
        by_ref: true,
        ..arg(DotNetValue::DateTime(0))
    };
    let r = sess
        .invoke(st("System.DateTime"), "TryParse", vec![s("03/04/2023"), out])
        .unwrap();
    let april_3 = DotNetValue::DateTime(638_160_768_000_000_000);
    assert_eq!(r.by_ref, [(1, april_3)], "what the region's own call wrote");
    assert!(sess.take_region_use().dates);
    let culture = sess
        .get_property(st("System.Globalization.CultureInfo"), "CurrentCulture")
        .unwrap();
    let region = DotNetTarget::Instance(handle_of(&culture));
    let copy = handle_of(&sess.invoke(region.clone(), "Clone", vec![]).unwrap());
    assert!(sess.take_region_use().dates, "a copy takes the region's formats");
    let format = sess
        .get_property(DotNetTarget::Instance(copy), "DateTimeFormat")
        .unwrap();
    let format = DotNetTarget::Instance(handle_of(&format));
    sess.set_property(format.clone(), "ShortDatePattern", DotNetValue::Str("yyyy".into()))
        .unwrap();
    let pattern = sess.get_property(format, "ShortDatePattern").unwrap();
    assert_eq!(text_of(&pattern), "yyyy", "a copy can be changed");
    sess.set_region_culture(None).unwrap();
    sess.get_property(region, "DateTimeFormat").unwrap();
    assert!(
        sess.take_region_use().dates,
        "a region's culture that AL code kept, where no region counts"
    );
    let why = refused(
        sess.set_region_culture(Some("fr-FR"))
            .and_then(|()| sess.get_property(st("System.Globalization.CultureInfo"), "CurrentCulture")),
    );
    assert!(why.contains("'fr-FR' is not measured"), "{why}");
    sess.close();
}
