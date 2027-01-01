SubpagelinkHostFlowfilter => {
    id: "subpagelink-host-flowfilter",
    assumed: "A SubPageLink entry `field(F)` whose F is a FlowFilter of type Code, Integer, Date or Enum, without a Provider, on a host (a page or a part) that shows a row and is not an unsaved new row, to a part field that is a FlowFilter of exactly the same type: the part takes the host record's one filter on F as it is when that filter is in filter group 0 or 2, and no filter when the host has none and the part holds none from this link. A Date filter is served only as a date or a range of dates, none blank and none a closing date. A filter the host no longer has is not measured: a part that holds one takes the blank value of F again, as on main. Two filters on F, another filter group, another type, a part field of another type, a Provider, a host without a row, an unsaved new host row and any other Date filter keep the blank value of F, as on main. A part whose link passed no filter is not a part filtered on key fields only for the part shapes that ask that.",
    tests: "No Microsoft test: the repro of al-runner issue 12101 (a Card whose FactBox part is linked `field(F)` on a FlowFilter shows the sum of the blank value).",
    probe: "Open corpus pull request 2983, \"XA FFL Tests\" (SubPageLink `field(F)` for Code, Date, Integer and Enum, CardPart and ListPart, measured on the 27, 28 and 29 series; Date_BlankValue differs on the 29 series and is not served), and open corpus pull request 2919, \"XA HXT Tests\" Flow_* and FlowFilter_* (Enum).",
    awaiting: Awaiting {
        issues: &[12101],
        cases: &[
            r#"corpus-pr2983:"XA FFL Tests""#,
            r#"corpus-pr2919:"XA HXT Tests""#,
        ],
        since: "2026-12-27",
    },
}
