SubscriberPublisherTableTwins => {
    id: "subscriber-publisher-table-twins",
    assumed: "An `[EventSubscriber(ObjectType::Table, Database::<name>, ...)]` whose table name two visible tables have (the same name in namespaces of two apps) is bound to the twin the codeunit shapes of events/subscriber-namespace/ pick (al-sema `Workspace::pick_twin`): a qualified name in a file with a namespace binds the twin of the written namespace; a plain name binds the twin of the file's own namespace, else the twin of the one `using` that names a twin's namespace. Every other shape stays refused as for codeunits. The other twin's event no longer refuses and reaches no such subscriber. The mark is raised where the program asks for the subscribers of that event of any of the twins (al-vm `Registry::is_subscribed`, `Registry::subscribers_at`).",
    tests: "No Microsoft test. An extension that subscribes to its own table whose name a dependency app also declares in another namespace.",
    probe: "Corpus PR 1791: tests/al-language/events/subscriber-namespace/SnUsingTests.al and SnOwnNamespaceTests.al, the TableSubscriber tests at the end of each codeunit (twin tables 61132 and 61112 \"LT SN Shared Table\" of XApp A and B), measured on a local BC 29.1.",
    awaiting: Awaiting {
        issues: &[9893],
        cases: &[r#"corpus-pr1791:"LT SN Using Tests""#, r#"corpus-pr1791:"LT SN Own Ns Tests""#],
        since: "2026-12-01",
    },
}
