//! Finding test codeunits and their `[Test]` procedures in AL source text.
//!
//! A deliberately shallow text scan: it reads no syntax tree, so it is cheap enough to run over a
//! whole bucket before anything is compiled (to choose what to compile for a test filter).
//!
//! Finds `Subtype = Test` codeunits and their `[Test]` procedure names in AL text. `objects.rs`: the one walk
//! over a text, every object it declares with its members; this module asks it for the test codeunits and holds
//! the text helpers it reads with (the code of a text as the `al_syntax` lexer reads it, words, names).

pub mod objects;

use objects::ObjectDecl;

/// Every `Subtype = Test` codeunit in `src` with its id, in the order of the text.
fn test_objects(src: &str) -> impl Iterator<Item = (u32, ObjectDecl)> {
    let all = objects::declarations(src).into_iter().filter(|o| o.test_codeunit);
    all.filter_map(|o| Some((o.id?, o)))
}

/// The `[Test]` procedure names of `o`.
fn names(o: ObjectDecl) -> Vec<String> {
    o.members.into_iter().filter(|m| m.test).map(|m| m.name).collect()
}

/// `(codeunit id, [Test] procedure names)` for every `Subtype = Test` codeunit in `src`
/// (comments are ignored).
pub fn test_codeunits(src: &str) -> Vec<(u32, Vec<String>)> {
    test_objects(src).map(|(id, o)| (id, names(o))).collect()
}

/// A `[Test]` procedure of a `Subtype = Test` codeunit ([`test_procedures`]).
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct TestProcedure {
    pub codeunit: u32,
    pub codeunit_name: String,
    /// As [`test_codeunits`] names it: a quoted name without its quotes.
    pub name: String,
    /// Where the name starts (its opening quote, for a quoted name), from 1. The column counts bytes, as every
    /// position of the program does (`al_ir::SrcPos`).
    pub line: u32,
    pub column: u32,
}

/// Every `[Test]` procedure of the `Subtype = Test` codeunits in `src`, in the order of the text: the tests
/// [`test_codeunits`] finds, with where each name starts (`al-runner serve` `listTests`, al-runner issue 10245).
pub fn test_procedures(src: &str) -> Vec<TestProcedure> {
    let line_starts: Vec<usize> = std::iter::once(0)
        .chain(src.match_indices('\n').map(|(i, _)| i + 1))
        .collect();
    let mut out = Vec::new();
    for (codeunit, o) in test_objects(src) {
        for m in o.members.into_iter().filter(|m| m.test) {
            let line = line_starts.partition_point(|&s| s <= m.name_at);
            out.push(TestProcedure {
                codeunit,
                codeunit_name: o.name.clone(),
                name: m.name,
                line: line as u32,
                column: (m.name_at - line_starts[line - 1] + 1) as u32,
            });
        }
    }
    out
}

/// The ids of the `Subtype = Test` codeunits in `src` that set `RequiredTestIsolation = Disabled`. Microsoft's recipe
/// runs them only in a second pass of its UnitTest lane (BCApps `build/scripts/RunTestsInBcContainer.ps1`).
pub fn isolation_disabled_codeunits(src: &str) -> Vec<u32> {
    let disabled = |v: &str| v.eq_ignore_ascii_case("disabled");
    test_objects(src)
        .filter(|(_, o)| o.required_test_isolation.as_deref().is_some_and(disabled))
        .map(|(id, _)| id)
        .collect()
}

/// `(codeunit id, TestType)` for every `Subtype = Test` codeunit in `src`. The type is the value of the codeunit's
/// `TestType = ...;` property as written (`UnitTest`, `IntegrationTest`, `Uncategorized`, `AITest`), or `None` when the
/// codeunit has no such property. Microsoft's recipe picks the company of a run from it (BCApps
/// `build/scripts/AppObjectValidation.psm1`, regex `TestType\s+=\s+(\w+);`).
pub fn test_codeunit_types(src: &str) -> Vec<(u32, Option<String>)> {
    test_objects(src).map(|(id, o)| (id, o.test_type)).collect()
}

/// `(codeunit id, codeunit name, [Test] procedure names)` for every `Subtype = Test` codeunit in `src`: the tests a run
/// stopped at its memory limit before its compile ended reports as not run (ADR-066 amendment 10, decision 6).
pub fn test_codeunits_named(src: &str) -> Vec<(u32, String, Vec<String>)> {
    test_objects(src)
        .map(|(id, o)| (id, o.name.clone(), names(o)))
        .collect()
}

/// `src` as code only. The `al_syntax` lexer says what is what: white space, comments and directive lines are spaces, so
/// are the texts of string literals and quoted names (their first and last byte stay), and so is a literal or comment
/// it cannot read to its end. So a word or a brace in any of them is no code (`#region (former codeunit 50149)`,
/// al-runner issue 8350; `'codeunit 449'`; the lines of a multiline `@'..'` literal). Every byte keeps its offset and
/// every newline stays: a name is read from `src` at the same offset. Also returns where each directive starts.
fn code_of(src: &str) -> (String, Vec<usize>) {
    use al_syntax::SyntaxKind as K;
    let mut code = String::with_capacity(src.len());
    let mut directives = Vec::new();
    for t in al_syntax::lex(src) {
        let at = code.len();
        let text = &src[at..at + t.len as usize];
        if t.kind == K::Directive {
            directives.push(at);
        }
        match t.kind {
            K::StringLit | K::QuotedIdent => {
                let last = text.len() - 1;
                code.push_str(&text[..1]);
                blank(&mut code, &text[1..last]);
                code.push_str(&text[last..]);
            }
            K::Error if text.starts_with(['\'', '"', '@', '/']) => blank(&mut code, text),
            // Most tokens are ASCII spaces and line ends: already code as they are.
            K::Whitespace | K::Newline if text.is_ascii() => code.push_str(text),
            k if k.is_trivia() => blank(&mut code, text),
            _ => code.push_str(text),
        }
    }
    (code, directives)
}

/// One space per byte of `text`, except newlines.
fn blank(out: &mut String, text: &str) {
    for (n, line) in text.split('\n').enumerate() {
        if n > 0 {
            out.push('\n');
        }
        out.extend(std::iter::repeat_n(' ', line.len()));
    }
}

/// The procedure name that starts at `at` in `src`: a quoted identifier as written between its quotes
/// (`"Space Step"`), else the plain identifier.
fn name_at(src: &str, at: usize) -> Option<&str> {
    let rest = src.get(at..)?.trim_start();
    if let Some(q) = rest.strip_prefix('"') {
        return q
            .find(['"', '\n'])
            .filter(|&e| q.as_bytes()[e] == b'"')
            .map(|e| &q[..e]);
    }
    let end = rest
        .find(|c: char| !(c.is_alphanumeric() || c == '_'))
        .unwrap_or(rest.len());
    (end > 0).then(|| &rest[..end])
}

/// The words of [`code_of`]'s code with their byte offsets (the same in the original text).
fn words(src: &str) -> Vec<(usize, &str)> {
    let mut spans: Vec<(usize, &str)> = Vec::new();
    let mut start = None;
    for (i, c) in src.char_indices() {
        // A word that starts with `[` runs on over spaces up to its `]`, so `[ Test ]` is one word: the scan must find
        // every test the full run executes (review of al-runner PR 8237, probe 8237b).
        let in_brackets = start.is_some_and(|s| src.as_bytes()[s] == b'[') && matches!(c, ' ' | '\t');
        let word = c.is_alphanumeric() || c == '_' || c == '[' || c == ']' || in_brackets;
        match (word, start) {
            (true, None) => start = Some(i),
            (false, Some(s)) => {
                spans.push((s, &src[s..i]));
                start = None;
            }
            _ => {}
        }
        // A `]` ends its word, so `[Test][HandlerFunctions(..)]` is `[Test]` and then the next attribute (issue 8207).
        if c == ']'
            && let Some(s) = start.take()
        {
            spans.push((s, &src[s..=i]));
        }
    }
    if let Some(s) = start {
        spans.push((s, &src[s..]));
    }
    spans
}

#[cfg(test)]
mod tests {
    use super::*;

    // Al-runner issue 10245: each test with where its name starts, over CRLF lines, a quoted name at its quote.
    #[test]
    fn test_procedures_say_where_each_name_starts() {
        let src = "codeunit 50100 \"My Tests\"\r\n{\r\n Subtype = Test;\r\n [Test]\r\n procedure   A()\r\n begin end;\r\n [Test] procedure \"B c\"()\r\n begin end;\r\n}\r\n";
        let at = |name: &str, line, column| TestProcedure {
            codeunit: 50100,
            codeunit_name: "My Tests".into(),
            name: name.into(),
            line,
            column,
        };
        assert_eq!(test_procedures(src), vec![at("A", 5, 14), at("B c", 7, 19)]);
    }

    #[test]
    fn the_name_of_a_test_codeunit_is_read_quoted_or_plain() {
        let src = "codeunit 50100 \"My Tests\"\n{\n Subtype = Test;\n [Test]\n procedure A()\n begin end;\n}\ncodeunit 50101 Plain\n{\n Subtype = Test;\n}\n";
        assert_eq!(
            test_codeunits_named(src),
            vec![
                (50100, "My Tests".to_string(), vec!["A".to_string()]),
                (50101, "Plain".to_string(), vec![])
            ]
        );
    }

    // al-runner issue 8207: `[Test]` followed by another attribute on its line still marks the procedure a test.
    #[test]
    fn a_test_attribute_followed_by_another_attribute_on_its_line_is_found() {
        let src = "codeunit 50100 \"Scan Gap Tests\"\n{\n    Subtype = Test;\n    [Test]\n    procedure Alpha()\n    begin end;\n    [Test][HandlerFunctions('MsgHandler')]\n    procedure Beta()\n    begin end;\n    [Test] procedure Gamma()\n    begin end;\n    [MessageHandler]\n    procedure MsgHandler(Msg: Text[1024])\n    begin end;\n}\n";
        let names = |v: &[&str]| v.iter().map(|s| s.to_string()).collect::<Vec<_>>();
        assert_eq!(test_codeunits(src), vec![(50100, names(&["Alpha", "Beta", "Gamma"]))]);
    }

    // Review of PR 8237, probe 8237b: spaces inside the brackets still mark a test; the full run executes these tests.
    #[test]
    fn a_test_attribute_with_spaces_inside_its_brackets_is_found() {
        let src = "codeunit 50150 \"Spaces\"\n{\n    Subtype = Test;\n    [Test]\n    procedure Plain()\n    begin end;\n    [ Test ]\n    procedure SpacesInside()\n    begin end;\n    [Test ]\n    procedure SpaceBeforeClose()\n    begin end;\n    [ Test]\n    procedure SpaceAfterOpen()\n    begin end;\n    [\tTEST\t]\n    procedure Tabs()\n    begin end;\n    [ TestDataSource(Codeunit::\"S\", 'v')]\n    procedure Data(C: Interface ITestContext)\n    begin end;\n}\n";
        let names = [
            "Plain",
            "SpacesInside",
            "SpaceBeforeClose",
            "SpaceAfterOpen",
            "Tabs",
            "Data",
        ]
        .map(String::from)
        .to_vec();
        assert_eq!(test_codeunits(src), vec![(50150, names)]);
    }

    // Neighbors: an index or a length in brackets is not the attribute, with or without spaces.
    #[test]
    fn an_index_or_a_length_in_brackets_is_not_a_test_attribute() {
        let src = "codeunit 50151 \"Not Tests\"\n{\n    Subtype = Test;\n    procedure Helper(T: Text[30])\n    var Arr: array[2] of Integer; Test: Integer;\n    begin Arr[Test] := 1; Arr[ Test ] := 2; end;\n    procedure NotATest()\n    begin end;\n}\n";
        assert_eq!(test_codeunits(src), vec![(50151, vec![])]);
    }

    // The shapes the "]" rule of issue 8207 added: another attribute first, no space before `procedure`, three on a line.
    #[test]
    fn a_test_attribute_among_other_attributes_on_its_line_is_found() {
        let src = "codeunit 50152 \"Shapes\"\n{\n    Subtype = Test;\n    [HandlerFunctions('H')][Test]\n    procedure HandlerFirst()\n    begin end;\n    [Test]procedure Glued()\n    begin end;\n    [Test][HandlerFunctions('H')][TransactionModel(TransactionModel::AutoRollback)]\n    procedure Three()\n    begin end;\n    [Test][HandlerFunctions('H')] procedure OneLine()\n    begin end;\n}\n";
        let names = ["HandlerFirst", "Glued", "Three", "OneLine"].map(String::from).to_vec();
        assert_eq!(test_codeunits(src), vec![(50152, names)]);
    }

    #[test]
    fn a_codeunit_with_only_data_driven_procedures_is_a_test_codeunit() {
        let src = "codeunit 52132 \"R18 DD\"\n{\n    Subtype = Test;\n\n    [TestDataSource(Codeunit::\"R18 Source\", 'values')]\n    procedure Double(Context: Interface ITestContext)\n    begin\n    end;\n}\n";
        assert_eq!(test_codeunits(src), vec![(52132, vec!["Double".to_string()])]);
    }

    #[test]
    fn a_quoted_name_that_starts_with_a_number_does_not_start_a_codeunit() {
        // Tests-Misc "6.0SP1 - VAT 1 to 1" (132517): `Codeunit::"6.0SP1 - VAT 1 to 1"` reads as the words `Codeunit 6`; 38 tests were lost.
        let src = "codeunit 132517 \"6.0SP1 - VAT 1 to 1\"\n{\n Subtype = Test;\n [Test]\n procedure A()\n begin X(Codeunit::\"6.0SP1 - VAT 1 to 1\"); end;\n [Test]\n procedure B()\n begin end;\n}\n";
        assert_eq!(
            test_codeunits(src),
            vec![(132517, vec!["A".to_string(), "B".to_string()])]
        );
    }

    #[test]
    fn a_string_that_says_codeunit_and_a_number_does_not_start_a_codeunit() {
        // Tests-Misc "Test Job Queue SNAP" (139020): a Label text names "COD449" and "codeunit 449"; the scan took that for a
        // second codeunit header and lost every [Test] after it, so `--parity` dropped 68 tests that Microsoft does not disable.
        let src = "codeunit 139020 \"Snap\"\n{\n Subtype = Test;\n var T: Label 'run codeunit 449 now';\n [Test]\n procedure A()\n begin end;\n [Test]\n procedure B()\n begin end;\n}\n";
        assert_eq!(
            test_codeunits(src),
            vec![(139020, vec!["A".to_string(), "B".to_string()])]
        );
    }

    #[test]
    fn the_test_type_property_is_read_per_codeunit() {
        let src = "codeunit 1 \"A\" { Subtype = Test; TestType = UnitTest; [Test] procedure X() begin end; }\n\
                   codeunit 2 \"B\" { Subtype = Test; [Test] procedure Y() begin end; }\n\
                   codeunit 3 \"C\" { Subtype = Test; TestType = IntegrationTest; RequiredTestIsolation = Disabled; [Test] procedure Z() begin end; }\n\
                   codeunit 4 \"Lib\" { TestType = UnitTest; }";
        assert_eq!(
            test_codeunit_types(src),
            vec![
                (1, Some("UnitTest".to_string())),
                (2, None),
                (3, Some("IntegrationTest".to_string()))
            ]
        );
    }

    #[test]
    fn the_required_test_isolation_disabled_property_is_read_per_codeunit() {
        let src = "codeunit 1 \"A\" { Subtype = Test; RequiredTestIsolation = Disabled; [Test] procedure X() begin end; }\n\
                   codeunit 2 \"B\" { Subtype = Test; RequiredTestIsolation = None; [Test] procedure Y() begin end; }\n\
                   codeunit 3 \"C\" { Subtype = Test; TestType = UnitTest; [Test] procedure Z() begin end; }";
        assert_eq!(isolation_disabled_codeunits(src), vec![1]);
    }

    /// al-runner issue 8350, the reporter's repro: `#region` text that names "codeunit <id>" is a directive, not an
    /// object header. The scan took it for one and lost the codeunit's tests from every selection.
    #[test]
    fn region_text_that_names_a_codeunit_does_not_start_a_codeunit() {
        let src = "codeunit 50100 \"Region Plain Test\"\n{\n    Subtype = Test;\n    #region First block\n    [Test]\n    procedure PlainRegionRuns()\n    begin\n    end;\n    #endregion\n}\n\ncodeunit 50101 \"Region Names Missing Test\"\n{\n    Subtype = Test;\n    #region First block (former codeunit 50149)\n    [Test]\n    procedure RegionNamingAMissingCodeunitRuns()\n    begin\n    end;\n    #endregion\n}\n\ncodeunit 50102 \"Region Names Own Id Test\"\n{\n    Subtype = Test;\n    #region First block (former codeunit 50102)\n    [Test]\n    procedure RegionNamingItsOwnIdRuns()\n    begin\n    end;\n    #endregion\n}\n";
        let one = |id, name: &str| (id, vec![name.to_string()]);
        assert_eq!(
            test_codeunits(src),
            vec![
                one(50100, "PlainRegionRuns"),
                one(50101, "RegionNamingAMissingCodeunitRuns"),
                one(50102, "RegionNamingItsOwnIdRuns")
            ]
        );
    }

    /// Neighbors of issue 8350: a header under `#if` is still found (the scan does not preprocess; both branches count, as
    /// before), and a `#` that is not first on its line, or sits in a string, does not blank the line.
    #[test]
    fn lines_after_a_directive_and_a_hash_inside_code_keep_their_meaning() {
        let src = "#if BC28PLUS // codeunit 7 \"No\"\ncodeunit 1 \"A\"\n#else\ncodeunit 2 \"B\"\n#endif\n{ Subtype = Test;\n  #pragma warning disable AA0001\n  [Test] procedure X() begin Message('#region codeunit 9'); end; }\ncodeunit 3 \"C\" { Subtype = Test; [Test] procedure Y() begin end; }";
        assert_eq!(
            test_codeunits(src),
            vec![(2, vec!["X".to_string()]), (3, vec!["Y".to_string()])]
        );
    }

    /// The white space before a directive is the lexer's (`al_syntax` lexer): a non-breaking space (U+00A0) or a form
    /// feed before `#region` makes the line a directive too, so its "codeunit <id>" text starts no codeunit (review of
    /// al-runner issue 8350).
    #[test]
    fn a_directive_after_a_non_breaking_space_or_form_feed_is_no_header() {
        for indent in ["\u{a0}\u{a0} ", "\u{c}"] {
            let src = format!(
                "codeunit 50101 \"Shape Test\"\n{{\n    Subtype = Test;\n{indent}#region First block (former codeunit 50149)\n    [Test]\n    procedure ShapeRuns()\n    begin\n    end;\n    #endregion\n}}\n"
            );
            assert_eq!(
                test_codeunits(&src),
                vec![(50101, vec!["ShapeRuns".to_string()])],
                "{indent:?}"
            );
        }
    }

    #[test]
    fn two_codeunits_and_comments_are_still_found() {
        let src = "codeunit 1 \"A\" { Subtype = Test; [Test] procedure X() begin end; }\n// codeunit 9 \"no\"\ncodeunit 2 \"B\" { Subtype = Test; [Test] procedure Y() begin end; }";
        assert_eq!(
            test_codeunits(src),
            vec![(1, vec!["X".to_string()]), (2, vec!["Y".to_string()])]
        );
    }

    /// Issue 5572: a test whose name is a quoted identifier is found by its AL name (spaces, dots, a leading digit,
    /// a keyword, letters outside ASCII), also after a comment with letters outside ASCII.
    #[test]
    fn a_quoted_test_name_is_found_as_written() {
        let src = "codeunit 50650 \"Probe Tests\"\n{\n    Subtype = Test;\n    // Prüfung: ä\n    /* ö */\n    [Test] procedure \"Space Step\"() begin end;\n    [Test]\n    procedure \"Dot.Name\"()\n    begin\n    end;\n    [Test] procedure \"1Leading\"() begin end;\n    [Test] procedure \"Default\"() begin end;\n    [Test] procedure \"Blåbær Step\"() begin end;\n    [Test] procedure Passes() begin Message('procedure \"No\"'); end;\n}\n";
        assert_eq!(
            test_codeunits(src),
            vec![(
                50650,
                ["Space Step", "Dot.Name", "1Leading", "Default", "Blåbær Step", "Passes"]
                    .map(String::from)
                    .to_vec()
            )]
        );
    }

    fn two_tests(body: &str) -> String {
        format!(
            "codeunit 50150 \"Repro Tests\"\n{{\n    Subtype = Test;\n\n    [Test]\n    procedure FirstTest()\n    var\n        Lib: Codeunit \"Repro Lib\";\n        K: Enum \"Repro Kind\";\n    begin\n        {body}\n    end;\n\n    [Test]\n    procedure SecondTest()\n    begin\n    end;\n}}\n"
        )
    }

    fn both() -> Vec<(u32, Vec<String>)> {
        vec![(50150, vec!["FirstTest".to_string(), "SecondTest".to_string()])]
    }

    /// al-runner issue 11073: a word `Codeunit` before a number inside a codeunit is code, never a header.
    #[test]
    fn code_that_says_codeunit_and_a_number_does_not_start_a_codeunit() {
        for body in [
            "Lib.Take(\"Repro Kind\"::Codeunit, 12);",
            "Lib.Take(\"Repro Kind\"::Codeunit,12);",
            "Lib.Take(K::Codeunit, 12);",
            "Lib.Take(\"Repro Kind\"::\"Codeunit\", 12);",
            "case K of K::Codeunit: Codeunit 12 end;",
            "case K of\n            K::Codeunit:\n                12;\n        end;",
        ] {
            assert_eq!(test_codeunits(&two_tests(body)), both(), "{body}");
        }
    }

    // Al-runner issue 11073: the same in an attribute's arguments, and in a property of another object.
    #[test]
    fn an_attribute_or_property_that_says_codeunit_and_a_number_does_not_start_a_codeunit() {
        let subscriber = "codeunit 50150 \"Repro Tests\"\n{\n    Subtype = Test;\n    [EventSubscriber(ObjectType::Codeunit, 12, 'OnX', '', false, false)]\n    local procedure S()\n    begin end;\n    [Test]\n    procedure FirstTest()\n    begin end;\n    [Test]\n    procedure SecondTest()\n    begin end;\n}\npage 50100 P { actions { area(Processing) { action(A) { RunObject = codeunit 50150; } } } }\n";
        assert_eq!(test_codeunits(subscriber), both());
    }

    // Al-runner issue 11073: a property is read from the object body only, where it starts a declaration.
    #[test]
    fn code_that_compares_a_property_name_sets_no_property() {
        let src = "codeunit 50100 \"Lib\"\n{\n    procedure P(Subtype: Integer; TestType: Integer)\n    begin\n        if Subtype = Test then;\n        Take(Subtype, Test);\n    end;\n}\ncodeunit 50101 \"T\"\n{\n    Subtype = Test;\n    [Test]\n    procedure A()\n    begin\n        if TestType = UnitTest then;\n        if RequiredTestIsolation = Disabled then;\n    end;\n}\n";
        assert_eq!(test_codeunits(src), vec![(50101, vec!["A".to_string()])]);
        assert_eq!(test_codeunit_types(src), vec![(50101, None)]);
        assert_eq!(isolation_disabled_codeunits(src), Vec::<u32>::new());
    }

    // Headers that stay found: after a namespace and `using`, under `#if`, the id on the next line, two in a file.
    #[test]
    fn headers_in_every_layout_are_found() {
        let body = "{ Subtype = Test; [Test] procedure X() begin end; }";
        let one = |id| (id, vec!["X".to_string()]);
        let src = format!(
            "namespace A.Codeunit;\nusing B.C;\ncodeunit\n50100 \"A\" {body}\n#if CLEAN\ncodeunit 50101 \"B\" {body}\n#endif\ncodeunit 50102 \"C\" implements \"I\" {body}\n"
        );
        assert_eq!(test_codeunits(&src), vec![one(50100), one(50101), one(50102)]);
        // A comment between the id and the name.
        let src = format!("codeunit 50103 /* c */ \"D\" {body}");
        assert_eq!(test_codeunits_named(&src)[0].1, "D");
    }

    // Braces split between the branches of a `#if` count once: the codeunits after them are still at the top level.
    #[test]
    fn braces_split_between_the_branches_of_a_condition_count_once() {
        let test = "[Test] procedure X() begin end;";
        let one = |id| (id, vec!["X".to_string()]);
        let next = format!("codeunit 50102 \"N\" {{ Subtype = Test; {test} }}\n");
        for split in [
            format!(
                "#if A\ncodeunit 50101 \"S\"\n{{\n#elif B\ncodeunit 50101 \"S\"\n{{\n#else\ncodeunit 50101 \"S\"\n{{\n#endif\n Subtype = Test; {test}\n}}\n"
            ),
            format!(
                "codeunit 50101 \"S\"\n{{\n Subtype = Test;\n#if not CLEAN\n {test}\n}}\n#else\n {test}\n}}\n#endif\n"
            ),
            // Without `#else` the depth after `#endif` is the branch's: a brace opened and closed by the same condition.
            format!(
                "table 1 T {{ fields {{\n#if not CLEAN\n field(1; A; Integer) {{\n#endif\n#if not CLEAN\n }}\n#endif\n }} }}\ncodeunit 50101 \"S\" {{ Subtype = Test; {test} }}\n"
            ),
        ] {
            let src = format!("{split}{next}");
            let found = test_codeunits(&src);
            assert_eq!(
                found.iter().map(|c| c.0).collect::<Vec<_>>(),
                vec![50101, 50102],
                "{src}"
            );
            assert_eq!(found[1], one(50102));
        }
    }

    /// The ids and tests of `src` followed by one more test codeunit, 50102: nothing before it may hide it.
    fn with_next(src: &str) -> Vec<(u32, Vec<String>)> {
        test_codeunits(&format!(
            "{src}codeunit 50102 \"N\" {{ Subtype = Test; [Test] procedure Y() begin end; }}\n"
        ))
    }

    fn tests_of(id: u32, names: &[&str]) -> (u32, Vec<String>) {
        (id, names.iter().map(|s| s.to_string()).collect())
    }

    // Review r1 of PR 11086, HIGH 1: a multiline text literal is text, whatever braces and quotes its lines hold.
    #[test]
    fn braces_in_a_multiline_text_literal_are_text() {
        for literal in [
            "@'{\n  \"a\": 1\n}'",
            "@'{\n  \"a\": {\n'",
            "@'\n}\n}'",
            "@'it''s\n}\ncodeunit 7 No {\n'",
            "@'// /*\n#if X\n'",
        ] {
            let src = format!(
                "codeunit 50101 \"S\"\n{{\n Subtype = Test;\n [Test]\n procedure A()\n begin J := {literal}; end;\n [Test]\n procedure B()\n begin end;\n}}\n"
            );
            assert_eq!(
                with_next(&src),
                vec![tests_of(50101, &["A", "B"]), tests_of(50102, &["Y"])],
                "{literal}"
            );
        }
    }

    // Review r1 of PR 11086, HIGH 2: braces under a `#if` without `#else` hide no header and no test.
    #[test]
    fn braces_under_a_condition_without_else_hide_nothing() {
        let both = vec![tests_of(50101, &["A"]), tests_of(50102, &["Y"])];
        for src in [
            // The header and its `{` once per condition: the depth is 2 after the second.
            "#if A\ncodeunit 50101 \"S\" {\n#endif\n#if not A\ncodeunit 50101 \"S\" {\n#endif\n Subtype = Test;\n [Test] procedure A() begin end;\n}\n",
            // Switched-off code with an unmatched `{`, inside and above a codeunit.
            "codeunit 50101 \"S\" {\n Subtype = Test;\n#if OLD\n trigger OnRun() begin end; {\n#endif\n [Test] procedure A() begin end;\n}\n",
            "#if OLD\ntable 1 T {\n#endif\ncodeunit 50101 \"S\" { Subtype = Test; [Test] procedure A() begin end; }\n",
            // An unmatched `}`: the depth is 0 inside the codeunit.
            "codeunit 50101 \"S\" {\n#if OLD\n }\n#endif\n Subtype = Test;\n [Test] procedure A() begin end;\n}\n",
        ] {
            assert_eq!(with_next(src), both, "{src}");
        }
    }
}
