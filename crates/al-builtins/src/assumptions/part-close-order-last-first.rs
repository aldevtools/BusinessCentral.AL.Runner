PartCloseOrderLastFirst => {
    id: "part-close-order-last-first",
    assumed: "The open parts of a page run modally are asked and closed last declared first, then the page (al-vm pages/part_close_order.rs), when the page's ModalPageHandler answers with OK().Invoke(), and when the platform closes the page after a false answer refused that OK. Host: a Card without a source table, or a List with one. Run form: a Page variable's RunModal() in or outside lookup mode, the static Page.RunModal(Id) or Page.RunModal(Id, Rec) as a statement or with its result used, and for the List TestField.Lookup() over a TableRelation. Parts: any number of ListParts and CardParts, with or without a source table, without parts of their own, none of them in the FactBox area, and no part hidden by a Visible expression. Per part, with the action None: its trigger, its page extensions' triggers, its subscribers; the subscribers run also when the trigger answered false. A refusal of the trigger or of a subscriber ends the walk after that part: the next part and the page are not asked, the page stays open. The page gets OK, or LookupOK in lookup mode; the platform's close after the refusal asks it with OK, or LookupCancel in lookup mode. Not covered, so the earlier answer stays: a Card with a source table, any other page type, Cancel, TestPage.Close(), a close by AL code, a page the handler left open without a refused OK, Page.Run, a page the test opened itself, a static run with a field argument or with the table's lookup page (id 0).",
    tests: "No Microsoft test run on BC for this shape here.",
    probe: "Corpus PR 2401 (merged, not yet pinned), tests/al-language/datatypes/page/runmodal/ModalCloseEventsParts.al (LT MX Close Events A, Card over no table) and ModalCloseEventsLookup.al (LT MX Close Events B, List over a table): 0 to 3 parts, a trigger, an extension trigger, a subscriber or a mix on each, the run forms above, and a refusal by each part, by a subscriber of each part and by the page; equal on the 27, 28 and 29 series. A subscriber after a trigger that refused, and parts with and without a source table, are measured in the same walk after an error of the handler (the same pull request, and corpus PR 2390, ModalFormsParts.al).",
    awaiting: Awaiting {
        issues: &[11616],
        cases: &[
            r#"corpus-pr2401:"LT MX Close Events A""#,
            r#"corpus-pr2401:"LT MX Close Events B""#,
        ],
        since: "2026-12-27",
    },
}
