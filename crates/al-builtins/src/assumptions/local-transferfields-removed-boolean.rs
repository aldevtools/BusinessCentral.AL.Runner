LocalTransferFieldsRemovedBoolean => {
    id: "local-transferfields-removed-boolean",
    assumed: "TransferFields with normal type checking skips a removed Boolean source when its live destination is a Boolean of the same app. This holds both with and without copying primary key fields.",
    tests: "The neutral removed-Boolean probe passed on native BC 27.5, 28.5 and 29.0. Substituting a live Boolean source overwrites the destination on each version.",
    probe: "Pin the removed Boolean source to live Boolean destination case of TransferFields.",
    awaiting: Awaiting {
        issues: &[10464, 8494],
        cases: &[r#"corpus-pr2036:"TFR TransferFields Removed""#],
        since: "2026-12-02",
    },
}
