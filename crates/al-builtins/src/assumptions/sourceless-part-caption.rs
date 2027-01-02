SourcelessPartCaption => {
    id: "sourceless-part-caption",
    assumed: "`TestPart.Caption()` of a CardPart, a ListPart or a List page without a source table, shown as a part of a top-level Card, Document, ListPlus, List, Worksheet, NavigatePage or StandardDialog page, or of a RoleCenter page the test opened with OpenEdit or OpenView (al-vm pages/sourceless_part_caption.rs): the part page's declared caption, the Caption of a page extension before it, and the page's name when the declared caption is empty. A `CurrPage.Caption` the part sets, in any trigger, action or procedure or in an extension, or that the host sets on the part, is not read, nor is a Caption on the host's part control. Measured with and without a source table on the host, however the host opens (OpenEdit, OpenView, OpenNew, Trap, RunModal, a Page variable, lookup mode, a PageHandler), in the content area and in the FactBoxes, and after reads, SetValue, actions, CurrPage.Update, Next and First on either page. Flagged: a read where the page's code set a caption, where the declared one is empty, and on the shapes that stopped the run before (a Card, Document, ListPlus or List host the test opened, or a static run with a record). A caption read on another shape without a set caption is the declared one on main's path, unflagged. Not served: after the host's View or Edit action, a RoleCenter host opened another way, a Card page as a part, a part with a DataCaptionExpression (refused), a caption a translation file could change, a CaptionML in another language than English. Measured on the two newest tested majors, not on the oldest one.",
    tests: "No Microsoft test.",
    probe: "Corpus branch sourceless-part-caption, testpage/parts/SourcelessPartCaption.al, \"TP SPC Tests\" (182 cells).",
    awaiting: Awaiting {
        issues: &[],
        cases: &["no-open-probe:SourcelessPartCaption"],
        since: "2027-01-02",
    },
}
