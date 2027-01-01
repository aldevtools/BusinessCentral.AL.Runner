DecimalFieldPlacesSource => {
    id: "decimal-field-places-source",
    assumed: "Which decimal places Format, StrSubstNo, Message and Error take for a Decimal table field. (1) DecimalPlaces = a : means at least a places and no maximum. (2) A format string takes the places of AutoFormatType 1 or 2 whose AutoFormatExpression is a constant or a field of the row, from the 28 series on: the places of the currency, or of General Ledger Setup for a code that is no currency. (3) Beside DecimalPlaces, a constant currency code of AutoFormatType 1 decides, and beside DecimalPlaces = a : a constant AutoFormatType 10 format decides. (4) AutoFormatType 1 without an expression shows its places for a value with fewer than two decimals too, in formats 0, 1, 2 and 9, and AutoFormatType 2 without an expression shows at least two places in them, from the 28 series on. (5) In standard format 0 a positive Length longer than the text fills it with blanks on the left. A call whose field rule is not measured keeps the text of a plain Decimal.",
    tests: "No Microsoft test: al-runner issues 12466 and 12050.",
    probe: "Standalone probe on a local Business Central 28.5 (codeunit 78901, content 0d61a7c61f9a); the corpus pull request is not open yet.",
    awaiting: Awaiting {
        issues: &[12466, 12050],
        cases: &[],
        since: "2027-01-01",
    },
}
