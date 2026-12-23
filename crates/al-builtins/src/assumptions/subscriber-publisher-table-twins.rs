SubscriberPublisherTableTwins => {
    id: "subscriber-publisher-table-twins",
    assumed: "An `[EventSubscriber(ObjectType::Table, Database::\"Name\", ...)]` whose table name several app namespaces declare is bound to the twin its file names, for the subscriptions the twin-table cells measure beyond the pin (the pin, the TableSubscriber tests of SnUsingTests.al:81/:96 and SnOwnNamespaceTests.al:65/:80, covers a manual subscriber with an empty element to an `[IntegrationEvent]` the picked twin declares, on a twin without an `Access` property). The twin is the one a qualified name names; a plain name binds to the twin of the file's own namespace, else to the twin of the one namespace a `using` names, and the file's own namespace wins over a `using` of another twin. Beyond the pin, with the same bindings and for any number of twins (measured with 2, 3, 4 and 5): a `[BusinessEvent]` or `[InternalEvent]` the twin declares, the system event OnAfterInsertEvent of `Insert(true)`, an `[IntegrationEvent]`, `[BusinessEvent]` or `[InternalEvent]` that a table extension of the twin declares, a twin with `Access = Internal`, and the event raised from a procedure or from the OnInsert trigger of the table or of its extension. Beyond the pin too, for table twins and codeunit twins and marked on codeunit twins as well: an `Access = Internal` twin of an app that does not grant the subscriber's app its internals is no candidate, so the subscriber binds the twin it can access (its file in the internal twin's namespace with a `using` of the public one, a `using` of each, or a file without a namespace); with the grant the rules above hold, by plain and by qualified name. Other system events, a static subscriber, an element, another `Access` value, an id, a file without a namespace where every twin is accessible and page twins keep the refusal.",
    tests: "No Microsoft test. The probe's local runs on BC majors 27, 28 and 29 (observe host) gave the same results on each major: the plain subscriber fires for exactly the twin the file's namespace or `using` names (three twins: using Gamma and using Beta; four twins: using Delta, an Internal twin that makes its internals visible; own namespace Alpha, Delta), the own namespace Gamma plus `using` Beta binds Gamma, and the qualified subscriber fires only for its twin. The same for an IntegrationEvent, a BusinessEvent, OnInserted raised from the table's OnInsert trigger and OnAfterInsertEvent, and, on the twins that have a table extension (Alpha, Gamma), for the events the extension declares. A plain subscriber to an extension event of a twin without the extension does not compile. A local run on the 28 series, minor 5, measured the same for tables that 2, 3 and 5 apps declare, for an InternalEvent of the table and for a BusinessEvent and an InternalEvent of its table extension. A standalone app on the 28 series, minor 5, measured the access cells for table and codeunit twins (13 of 13 cells): the internal twin without the grant is not bound and the public twin is; with the grant the internal twin of the file's namespace or the qualified name is bound.",
    probe: "Corpus PR 2378 (commit ef485157a): tests/al-language/events/subscriber-namespace/TwTable*Tests.al (codeunits 86121-86126, 116 tests) with the five fixture apps tests/al-language-twin-*. Corpus PR 2560 (commit b16da26bf): tests/al-language/events/subscriber-namespace/SnAccess*Tests.al (codeunits 60027, 60043, 60046, 60248, 60251).",
    awaiting: Awaiting {
        issues: &[9893],
        cases: &[
            r#"corpus-pr2378:"LT TW UsingGamma""#,
            r#"corpus-pr2378:"LT TW UsingBeta""#,
            r#"corpus-pr2378:"LT TW UsingDelta""#,
            r#"corpus-pr2378:"LT TW OwnAlpha""#,
            r#"corpus-pr2378:"LT TW OwnDelta""#,
            r#"corpus-pr2378:"LT TW OwnGammaUsingBeta""#,
            r#"corpus-pr2560:"LT SNA Closed Own""#,
            r#"corpus-pr2560:"LT SNA Closed Using""#,
            r#"corpus-pr2560:"LT SNA Granted Own""#,
            r#"corpus-pr2560:"LT SNA Granted Qualified""#,
            r#"corpus-pr2560:"LT SNA No Namespace""#,
        ],
        since: "2026-12-18",
    },
}
