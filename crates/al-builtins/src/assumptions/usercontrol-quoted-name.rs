UsercontrolQuotedName => {
    id: "usercontrol-quoted-name",
    assumed: "The not-instantiated error of a control add-in call names a usercontrol by its converted name when the declared name holds a character other than a letter, a digit, `_` or a space: ASCII letters and digits, `_` and non-ASCII letters stay, a space or a double quote is `_`, every other ASCII punctuation character is `a` and its decimal code, and a name that starts with an ASCII digit gets `_` in front. The page name is not converted, and a reference in another letter case shows the declared casing. A name with any other character (a control character, or a non-ASCII character that is no letter) refuses when the call runs. A name of only letters, digits, `_` and spaces is shown as declared and unflagged (issue 12773).",
    tests: "No Microsoft test: al-runner issue 12765 (an outside reporter's usercontrol with a hyphen in its name).",
    probe: "Corpus pull request 3167, open (48087f7439), codeunit 90232 LT CQN Tests in tests/al-language/datatypes/testpage/data-type/CqnAddIn.al: the hyphen, every ASCII punctuation character, a leading digit, another letter case, a doubled quote, é and a page extension's own usercontrol. The same cells, and the non-ASCII letters ß, Ø, Ж and 中, on the local probe container.",
    awaiting: Awaiting {
        issues: &[12765, 12773],
        cases: &[r#"corpus-pr3167:"LT CQN Tests""#],
        since: "2026-12-31",
    },
}
