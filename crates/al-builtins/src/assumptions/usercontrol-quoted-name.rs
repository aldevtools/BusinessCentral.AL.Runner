UsercontrolQuotedName => {
    id: "usercontrol-quoted-name",
    assumed: "The not-instantiated error of a control add-in call names a usercontrol by its converted name: ASCII letters, digits and `_` stay, a space or a double quote is `_`, every other ASCII punctuation character is `a` and its decimal code. A non-ASCII character stays when it is a lowercase, uppercase or other letter, a letter number, a nonspacing or spacing mark or a decimal digit; it is `a` and its code point when it is a currency symbol, dash punctuation, other punctuation or other number; a lowercase, uppercase or other letter outside the basic plane is `a` and the code of each of its two UTF-16 units. A name that starts with a decimal digit gets `_` in front. The page name is not converted, and a reference in another letter case shows the declared casing. A name with any other character, or that starts with a letter number or a mark, refuses when the call runs. The arguments run before the error, a procedure with or without parentheses. A call a text search finds (`CurrPage.` written so, a name of letters, digits, `_` and spaces, `usercontrol(<name>;` without other spacing, no parenthesised call among the arguments) keeps the declared name and evaluates nothing, unflagged (issue 12773).",
    tests: "No Microsoft test: al-runner issue 12765 (an outside reporter's usercontrol with a hyphen in its name).",
    probe: "Corpus pull request 3167, open, codeunit 90232 LT CQN Tests in tests/al-language/datatypes/testpage/data-type/CqnAddIn.al: the ASCII characters, a leading digit, another letter case, a doubled quote, a page extension's own usercontrol, each non-ASCII kind above (CQN_CharacterKinds, CQN_SymbolsAndNumbers) and arguments that call a procedure (CQN_ArgumentProcedureNoParentheses, CQN_ArgumentProcedureWithParentheses, CQN_ArgumentErrorComesFirst).",
    awaiting: Awaiting {
        issues: &[12765, 12773],
        cases: &[r#"corpus-pr3167:"LT CQN Tests""#],
        since: "2026-12-31",
    },
}
