SourcelessPartTextKeptAtHostMove => {
    id: "sourceless-part-text-kept-at-host-move",
    assumed: "After the test moves a host that stands over a table (after OpenEdit: GoToRecord on a Document, Card, List, ListPlus or Worksheet, and GoToKey on a Document; after OpenView: Next, Previous, First and Last on a Document or Card, and Next on a List), an Editable = false CardPart (on a Document also such a ListPart without a repeater) in FactBoxes, with no Visible property unless the host is a Document opened with OpenEdit, over no table, not linked, with no parts, row triggers or subscribers of its own, shows its own Text and Integer page variables, outside a repeater (an expression control keeps its own rule), and after a GoToRecord on a Document opened with OpenEdit also its Code, BigInteger, Decimal, Boolean, Date, Time, DateTime, Option and Enum variables and Text array elements, as at its last refresh (the open or a host action; a move refreshes nothing, and only notes the values when none are held); after its own CurrPage.Update it reads as it is until the next measured move or refresh (an Update(false) asked from a host's OnAfterGetRecord refreshes nothing). The host's Rec has no filter. The host was opened by the test's OpenEdit or OpenView; a Document opened another way (trapped, modal) only for GoToRecord. The host is editable, not over a temporary source, and has no subscriber, OnFindRecord or OnNextRecord. Also, for that GoToRecord alone, after a SetValue of a non-key field of a stored row on a Document whose save runs no code (no OnValidate, no OnModifyRecord, a table with no trigger or subscriber, table extensions with no OnBeforeValidate on the field, no global modify trigger), after the host field's Value, and after the part field's Value, Visible, Enabled, AsInteger on an Integer, AsBoolean on a Boolean, AsDecimal on a Decimal and AssertEquals on a Text. After a CurrPage.SaveRecord, a call that raises an error, a host's own CurrPage.Update outside OnAfterGetCurrRecord and actions, or any other call of the test client the parts show their variables as they are, as before this rule, also after a later host action, until the host is opened again (al-vm pages/part_shown_vars.rs).",
    tests: "No Microsoft test. The corpus cells of PRs 2427 and 2524 ran green on the three supported majors in their CI; those of PR 2667 ran green on them too.",
    probe: "testpage/parts/NoSrcPartStaleText.al (codeunit 64180 TP NSS Tests) and the NST cells of testpage/parts/NoSrcPartOwnUpdate.al; testpage/parts/NoSrcPartStaleVars.al (the other variable types and table-extension saves).",
    awaiting: Awaiting {
        issues: &[11165],
        cases: &[
            r#"corpus-pr2524:"TP NSS Tests""#,
            r#"corpus-pr2667:"TP NSV Tests""#,
            r#"corpus-pr2427:"TP NSU Own Update Tests""#,
        ],
        since: "2026-12-24",
    },
}
