//! The declared dependencies and floors of an app folder's `app.json`, as `ModuleInfo.Dependencies` reads them: the one
//! reader of al-deps (`al_deps::load::parse_app_json`), so an older `appId` spelling counts and an empty `platform` does not.

#[test]
fn an_app_folder_reads_its_listed_dependencies_through_the_al_deps_reader() {
    let dir = tempfile::tempdir().unwrap();
    std::fs::write(
        dir.path().join("app.json"),
        r#"{ "publisher": "AL Harness", "version": "1.0.0.0", "platform": "", "application": "27.0.0.0",
             "dependencies": [ { "appId": "63CA2FA4-4F03-4F2B-A480-172FEF340D3F", "name": "System Application",
                                 "publisher": "Microsoft", "version": "27.0.0.0" } ] }"#,
    )
    .unwrap();
    let listed = al_testrun::runtime::load_manifest(dir.path())
        .unwrap()
        .listed_dependencies
        .unwrap();
    assert_eq!(listed.declared, ["63ca2fa4-4f03-4f2b-a480-172fef340d3f"]);
    assert!(!listed.platform, "an empty `platform` is not set");
    assert!(listed.application);
}
