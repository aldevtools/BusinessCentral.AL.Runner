SourcelessPartTextKeptAtHostMove => {
    id: "sourceless-part-text-kept-at-host-move",
    assumed: "After the test moves a host that stands over a table (after OpenEdit: GoToRecord on a Document, Card, List, ListPlus or Worksheet, and GoToKey on a Document; after OpenView: Next, Previous, First and Last on a Document or Card, and Next on a List), a CardPart (on a Document also a ListPart without a repeater) over no table, not linked, with no parts, row triggers or subscribers of its own, shows its Text, Integer, Decimal and Boolean page variables, outside a repeater, as before the move, until its own CurrPage.Update (an Update(false) asked from an OnAfterGetRecord refreshes nothing) or a host action. The host's Rec has no filter. The host was opened by the test's OpenEdit or OpenView; a Document opened another way (trapped, modal) only for GoToRecord. Also after a SetValue of a field with no OnValidate on a Document, and after the part field's Value, Visible, Enabled, AsInteger, AsBoolean, AsDecimal and AssertEquals. After any other call of the test client the parts show their variables as they are, as before this rule, also after a later host action, until the host is opened again (al-vm pages/part_shown_vars.rs).",
    tests: "No Microsoft test. The corpus cells below ran green on the three supported majors in the CI of corpus PRs 2427 and 2524.",
    probe: "testpage/parts/NoSrcPartStaleText.al (codeunit 64180 TP NSS Tests) and the NST cells of testpage/parts/NoSrcPartOwnUpdate.al.",
    awaiting: Awaiting {
        issues: &[11165],
        cases: &[
            r#"corpus-pr2524:"TP NSS Tests""#,
            r#"corpus-pr2427:"TP NSU Own Update Tests""#,
        ],
        since: "2026-12-24",
    },
}
