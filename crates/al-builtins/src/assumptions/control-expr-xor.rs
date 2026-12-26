ControlExprXor => {
    id: "control-expr-xor",
    assumed: "The control expression `A xor B` of two different Boolean page variables, which the AL compiler accepts and the client fails to compile when the page opens, as the only expression of a Card with no source table, no page property but PageType, no extension, subscriber, part or dropped control, whose only page trigger is OnOpenPage doing `A := true`, with one action (an OnAction trigger, ApplicationArea = All), on the one field in the content area, with no trigger and no property but ApplicationArea = All and the expression, bound to a Text[30] page variable, opened by OpenEdit of a TestPage. Editable and Enabled fail the open with code Expression:Parse on every major, and Visible does on the two older majors (on the newest major that page opens, which needs no entry). BC's text quotes the expression as its client rewrites it and is not answered (GetLastErrorText refuses). A major the probe did not run takes the answer of the nearest measured one, flagged version-inherits-nearest-measured. Every other shape, property and route keeps the way of before.",
    tests: "No Microsoft test: al-runner issue 12096.",
    probe: "tests/al-language/pages/controls/ControlExpressionXor.al (corpus pull request 2921): XorExpr_Visible_OpenEdit_RaisesBefore29ReadsYesFrom29, XorExpr_Editable_OpenEdit_RaisesExpressionParse and XorExpr_Enabled_OpenEdit_RaisesExpressionParse, with XorExpr_OrExpression_OpenEdit_OpensAndEditableFollows as the control.",
    awaiting: Awaiting {
        issues: &[12096],
        cases: &[
            r#"corpus-pr2921:"PGC XorExpr Tests"/XorExpr_Editable_OpenEdit_RaisesExpressionParse"#,
            r#"corpus-pr2921:"PGC XorExpr Tests"/XorExpr_Enabled_OpenEdit_RaisesExpressionParse"#,
            r#"corpus-pr2921:"PGC XorExpr Tests"/XorExpr_Visible_OpenEdit_RaisesBefore29ReadsYesFrom29"#,
        ],
        since: "2026-12-26",
    },
}
