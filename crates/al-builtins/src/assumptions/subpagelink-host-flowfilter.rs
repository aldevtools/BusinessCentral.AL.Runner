SubpagelinkHostFlowfilter => {
    id: "subpagelink-host-flowfilter",
    assumed: "A SubPageLink entry `field(F)` whose F is a FlowFilter of type Code, Integer, Date or Enum, without a Provider, on a host that shows a row and is not an unsaved new row, to a part field of exactly the same type: the part takes the host record's one filter on F as it is, and no filter when the host has none (a filter the part had from this entry goes away). Two filters on F, another type, a part field of another type, a Provider, a host without a row and an unsaved new host row keep the blank value of F, as on main.",
    tests: "No Microsoft test: the repro of al-runner issue 12101 (a Card whose FactBox part is linked `field(F)` on a FlowFilter shows the sum of the blank value).",
    probe: "Open corpus pull request 2919, \"XA HXT Tests\" Flow_* and FlowFilter_* (Enum, measured on the 28 series). Code, Integer and Date have no SubPageLink `field(F)` cell: the read of the host's filter is pinned for them in a RunPageLink (pages/lt-y72-page-probes, \"LT Y72 RunPageLink FlowFilter\"), the way into a part for Code in SubPageLink `field(filter(F))` (\"LT Y37 LF Tests\"/LT_C311_Link_HostFlowFilter).",
    awaiting: Awaiting {
        issues: &[12101],
        cases: &[r#"corpus-pr2919:"XA HXT Tests""#],
        since: "2026-12-27",
    },
}
