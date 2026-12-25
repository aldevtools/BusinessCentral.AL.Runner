XmlportLinkedPassView => {
    id: "xmlport-linked-pass-view",
    assumed: "In an export, every pass of a table element with LinkTable and LinkFields below the table element its LinkTable names (right in it, with a text element between, or in an Xml export with another table element between) starts from one view: the view SetTableView gave, with the SourceTableView of the element. A key, direction, filter, filter group or MarkedOnly that OnPreXmlPort or a trigger of an earlier pass set on its record is gone. The link is the filter on the link field in filter group 4. Each pass sets it once, before OnPreXmlItem, from the record of the LinkTable, and it replaces a filter that stood there. So GetFilters, GetView, GetFilter and HasFilter show it only in group 4; a change of that record in OnPreXmlItem does not change the rows; a filter on the link field in another group counts beside the link; a filter the code sets in group 4 replaces it, and clearing it there or Reset frees the rows. After the export the link stays on the record, and the next export replaces it. A later export with the same instance of an element without a SourceTableView starts from the record as the export before left it. There is one exception: when GetFilters of the record lists the same filters as at the start of the export before (in the group that is current at each time, MarkedOnly included), the filters of all groups and the current group go back to that start; the key and the direction stay. Not part of this rule: where only this rule puts a filter of the SourceTableView back on the record (the pass before had taken it off), a copy handed by value is of the record as that pass left it, without this id. A pass is marked only when code reads filters or a part of the view, or code or the export reads rows, that the record would not have given without this rule.",
    tests: "No Microsoft test: an outside suite (al-runner issue 11492) has this shape.",
    probe: "Corpus PR 2678 (draft), tests/al-language/objects/xmlport/properties/minoccurs/textstates/: `LT XTN View Tests` (VariableText and Xml; SetTableView, the triggers of the element and of its parent, OnPreXmlPort; one, two and three exports of an instance; what the triggers read of the link) and `LT XTL Link Tests` (the filter on the link field in and outside group 4, a changed record of the LinkTable, MaxOccurs = Once, a text element or a table element between).",
    awaiting: Awaiting {
        issues: &[11492],
        cases: &[
            r#"corpus-pr2678:"LT XTN View Tests""#,
            r#"corpus-pr2678:"LT XTL Link Tests""#,
        ],
        since: "2026-12-25",
    },
}
