EventSubscriberWordConstant => {
    id: "event-subscriber-word-constant",
    assumed: "The publisher constant of an EventSubscriber is only an id. When its word names another kind than the ObjectType argument, the publisher is the object of the ObjectType that has the id of the named object, never the object of the ObjectType that has its name (al-sema workspace/subscriber_publisher.rs, other_kind_word). Asking for the subscribers of an event of the object of the ObjectType that has the name, where it is not the one with the id, marks it too. When name and id are one object, nothing differs and nothing is marked. The subscriber is called for that object's events, a manual one only while it is bound, and its Event Subscription row names that object: Event Type of the event, Publisher Object Type of the ObjectType, Publisher Object ID the shared id, Published Function, Active Yes, Error Information blank. For these pairs of ObjectType and word: Codeunit with Report, Page or Database; Report with Codeunit or Page; Table with Codeunit or Report; Page with Codeunit. The constant gives a name, and exactly one object the subscriber's app sees has that name and exactly one has the id. Every other pair (the words Query and XmlPort, ObjectType Query and XmlPort, Table with Page, Page with Report or Database, Report with Database), and a number after the word, keep the lookup by name. The app that declares the subscriber does not matter: raising the event compiles a subscriber of a dependency app, by the same rule.",
    tests: "Corpus PR 3005 (codeunit \"EVT KWD Tests\", alike on every supported major): the calls of integration, business, table insert, field validate and page open events, a manual subscriber, a codeunit that has the name of the report next to one that has its id, a Base Application codeunit named by a Base Application report, and the row of each subscriber.",
    probe: "Corpus PR 3005, events/general/TestSubscriberOtherKindWord.al.",
    awaiting: Awaiting {
        issues: &[8557],
        cases: &[
            r#"corpus-pr3005:"EVT KWD Tests"/EventSubscriber_OtherKindWord_CodeunitEvent_AllSubscribersCalled"#,
            r#"corpus-pr3005:"EVT KWD Tests"/EventSubscriber_OtherKindWord_BusinessEvent_SubscriberCalled"#,
            r#"corpus-pr3005:"EVT KWD Tests"/EventSubscriber_OtherKindWord_ReportEvent_AllSubscribersCalled"#,
            r#"corpus-pr3005:"EVT KWD Tests"/EventSubscriber_OtherKindWord_TwinName_CodeunitWithTheReportIdIsThePublisher"#,
            r#"corpus-pr3005:"EVT KWD Tests"/EventSubscriber_OtherKindWord_TableInsertEvent_SubscriberCalled"#,
            r#"corpus-pr3005:"EVT KWD Tests"/EventSubscriber_OtherKindWord_TableValidateEvent_SubscriberCalled"#,
            r#"corpus-pr3005:"EVT KWD Tests"/EventSubscriber_OtherKindWord_PageOpenEvent_SubscriberCalled"#,
            r#"corpus-pr3005:"EVT KWD Tests"/EventSubscriber_OtherKindWord_BaseAppCodeunitEvent_SubscriberCalled"#,
            r#"corpus-pr3005:"EVT KWD Tests"/EventSubscriber_OtherKindWord_ManualSubscriber_CalledOnlyWhileBound"#,
            r#"corpus-pr3005:"EVT KWD Tests"/EventSubscriber_OtherKindWord_Row_CodeunitTypeReportWord_NamesTheObjectOfTheObjectType"#,
        ],
        since: "2026-12-30",
    },
}
