ArrayElementsShareOneObject => {
    id: "array-elements-share-one-object",
    assumed: "The elements of an array of TextBuilder, Notification, XmlDocument, ErrorInfo or XmlNamespaceManager are one object: a write through one element shows in every other one. `Clear` of an element, a row or the array, `ClearAll` of a codeunit, table, page or report or of an extension of the table or page, `Clear` and `Reset` of a record variable, and the reset of the table's globals before a page validates or saves its record, each also for an array further down, at any depth, through a codeunit, an interface, a record or an array of these, give an element that object back with the content it has, also after `:=` or CopyArray replaced it. CopyArray, a by-value array parameter, a row as an argument and the array a procedure returns hand over the objects; a by-value parameter and a row keep the shared object of the caller's array, the target of CopyArray keeps its own. Two arrays, two instances of a codeunit and two calls of a procedure share nothing. `:=` puts another object into one element or variable. For a Notification it copies the content into the object the element or variable has, so a caller or an event publisher that passed it by value and a Variant that holds it see the new content; `Clear` empties that object. A procedure that returns a global Notification returns a copy, and `ClearAll` gives a global Notification a new object: a Variant that holds the old one keeps its content. `Clear` of an XmlNamespaceManager variable gives it a new manager. `Clear` of a codeunit, page or report variable gives new arrays. A page or report variable the reset object holds gets new arrays, and a SingleInstance codeunit it holds is not touched. A second variable on a held codeunit sees the reset, and so does that codeunit when it is running; temporary rows beside the array stay, and the record a held codeunit ran on is not reset. A page resets a copy of what the table holds: a second variable keeps its values, the copy has the same objects and temporary rows. Not measured, as on main: after a page's reset two globals of the table that held one codeunit hold two. Refused, as on main: `ClearAll` in a query, an XMLport or a report extension, and in the owner of a codeunit, an array of codeunits or an interface whose instance another variable shares (a codeunit that is not SingleInstance and holds itself is one). Flagged: every read of an element of such an array, `:=` and `Clear` of a Notification something else holds, `Clear` of an XmlNamespaceManager variable, every reset that reaches such an array through what the object holds (al-builtins `shared_elements.rs`, al-vm `shared_elements.rs` and `shared_elements/held.rs`).",
    tests: "No Microsoft test. A partner app's report engine writes each page four times on BC (al-runner issue 10653).",
    probe: "Corpus PR 2103 (merged on corpus master, not yet in the pin), collections/array-reference-elements/Array{TextBuilder,Notification,XmlDocument,ErrorInfo,XmlNamespaceManager}Elements.al and datatypes/textbuilder/data-type/LRETxBMembers.Codeunit.al; corpus PR 2811, collections/array-reference-elements/ArraySharedObject{TextBuilder,Notification,XmlDocument,ErrorInfo,XmlNamespaceManager}.al.",
    awaiting: Awaiting {
        issues: &[10653],
        cases: &[
            r#"corpus-pr2103:"LRE TextBuilder Tests""#,
            r#"corpus-pr2103:"LRE Notification Tests""#,
            r#"corpus-pr2103:"LRE XmlDocument Tests""#,
            r#"corpus-pr2103:"LRE ErrorInfo Tests""#,
            r#"corpus-pr2103:"LRE XmlNamespaceManager Tests""#,
            r#"corpus-pr2103:"LRE TxB Members""#,
            r#"corpus-pr2811:"COL ASO TB Tests""#,
            r#"corpus-pr2811:"COL ASO NT Tests""#,
            r#"corpus-pr2811:"COL ASO XD Tests""#,
            r#"corpus-pr2811:"COL ASO EI Tests""#,
            r#"corpus-pr2811:"COL ASO NM Tests""#,
        ],
        since: "2026-12-25",
    },
}
