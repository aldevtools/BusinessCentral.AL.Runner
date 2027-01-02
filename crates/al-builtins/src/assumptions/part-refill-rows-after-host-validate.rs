PartRefillRowsAfterHostValidate => {
    id: "part-refill-rows-after-host-validate",
    assumed: "After the OnValidate of a page-variable control of a Card over a stored table opened by OpenEdit, by SetValue or by a Lookup() whose OnLookup returns the value (no unsaved edit, no refresh or save of the host asked, no host page extension trigger or subscriber, no OnAfterGetCurrRecord on the host), the one temporary ListPart of the host, without page extensions, whose rows that OnValidate changed reads its rows again as its open read does, when the host declares an OnAfterGetRecord, or the part has a SubPageLink of field() entries only, or the value came from a Lookup(); the part declares OnAfterGetRecord alone and no property but those changing no read, asks no CurrPage.Update, holds 1 to 20 rows before and after with the same keys in the same places and stands on the first; no stored table is written by the OnValidate, and the earlier host calls are value reads, SetValue and action Invokes of the host, and value reads, First and Next of its parts. The Close of the host reads nothing more for it",
    tests: "",
    probe: "corpus PR 3349 pages/parts/PartRefillByHostValidate.al",
    awaiting: Awaiting { issues: &[13065], cases: &[r#"corpus-pr3349:"PAG RF Tests""#], since: "2027-01-02" },
}
