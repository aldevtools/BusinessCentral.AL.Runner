XmlportLinkedPassView => {
    id: "xmlport-linked-pass-view",
    assumed: "In an export, every pass of a table element that has LinkTable and LinkFields and stands below another table element starts from one view: the view SetTableView gave, with the SourceTableView of the element. A key, direction, filter, filter group or MarkedOnly that OnPreXmlPort or a trigger of an earlier pass set on its record is gone. The link has a filter group of its own (group 4): GetFilters, GetView, GetFilter and HasFilter of the record do not show it in the group the record is in, and the rows of a pass are those that match the link and every filter on a link field. A second export with the same instance of an element without a SourceTableView starts from the SetTableView view with what the first export left on the record of these: the filters of its current filter group, its key, its direction and MarkedOnly. A filter a trigger left in another group and the group it left current are gone. When a trigger left another group current and that group has filters, the second export starts from the record as it was left: no cell measures it, and that is what the runner did before. A pass is marked only when code or the row read uses a part of the view that the record did not hold already.",
    tests: "No Microsoft test: an outside suite (al-runner issue 11492) has this shape.",
    probe: "Corpus PR 2678 (draft), tests/al-language/objects/xmlport/properties/minoccurs/textstates/: `LT XTN View Tests` (VariableText, FixedText and Xml; SetTableView, the triggers of the element and of its parent, OnPreXmlPort; one and two exports of an instance; what the triggers read of the link).",
    awaiting: Awaiting {
        issues: &[11492],
        cases: &[r#"corpus-pr2678:"LT XTN View Tests""#],
        since: "2026-12-25",
    },
}
