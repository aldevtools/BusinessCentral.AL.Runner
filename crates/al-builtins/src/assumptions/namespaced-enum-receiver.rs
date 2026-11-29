NamespacedEnumReceiver => {
    id: "namespaced-enum-receiver",
    assumed: "`Ns.Sub.\"Enum\".FromInteger(n)` without `Enum::`, where `Ns` is no variable, parameter, field or procedure in scope and no object of any kind in an app the file sees is named `Ns`, names the enum through its namespace and runs as `Enum::Ns.Sub.\"Enum\".FromInteger(n)` does (pinned by types/ProbeNamespacedEnumQualified.al:14). Only FromInteger is taken; Names, Ordinals and other members on such a receiver keep AL0118. Pinned: a quoted enum name after unquoted namespace parts in their declared letter case, from a caller file in another namespace, with and without a using (types/enum-option/NqReceiverNoUsing.al:18 and :39, NqReceiverUsing.al:19 and :40); the gate flags these too. Not measured but taken, and the reason the entry stays: an unquoted enum name, quoted namespace parts, other letter case, a caller file without a namespace.",
    tests: "No Microsoft test that the runner reaches. An outside report: alc 18.1 compiles it and Base Application's ServIntegrationMgt.Codeunit.al:442 uses it (al-runner issue 7920).",
    probe: "Corpus PR 1363 is pinned (NqReceiverNoUsing.al, NqReceiverUsing.al). Wanted: a types test per shape the entry takes without a measurement (an unquoted enum name, quoted namespace parts, other letter case, a caller file without a namespace), tests/al-language/types/enum-option/NqReceiverShapes.al (al-runner issue 9673).",
    awaiting: Awaiting {
        issues: &[7920, 9673],
        files: &["tests/al-language/types/enum-option/NqReceiverShapes.al"],
        since: "2026-11-12",
    },
}
