DecimalLiteralProductOverflow => {
    id: "decimal-literal-product-overflow",
    assumed: "A Decimal literal times an Integer literal whose product leaves the Decimal range, assigned with `:=` to a Decimal (`D := 79228162514264337593543950335.0 * 10;`), does not compile: AL0371 `The operation overflows at compile time.` at the expression (al-sema `check/fold_overflow.rs`). A product that stays in range (`* 1`) compiles. Sums, differences, quotients, a signed literal, a named constant and any other target are not judged and compile as before. A compile refusal ends before any test runs, so it carries no flagged-pass mark.",
    tests: "No Microsoft test. Outside report al-runner issue 9520: its repro gives AL0371 at the `*` expression on AL compilers 16.2.28.57946 (runtime 16.0), 17.0.34.45391 (17.0) and 18.0.43.1464 (18.0), each with the System.app of its own release. Corpus pull request 1669 (tests/al-language/types/decimal-integer/DecimalOverflowMore.al, merged at cd48874a, not pinned yet) notes the same AL0371 on AL 18 and compiles `MAX * 1`, `MAX + 0` and `-MAX * 1`.",
    probe: "Wanted: a must-not-compile case `<n>-decimal-literal-product-overflows.al` with `// @expect AL0371 | The operation overflows at compile time.` (listed for the probe writer; no corpus pull request yet). The awaited file name is the planned one; the probe's pull request sets its number here.",
    awaiting: Awaiting {
        issues: &[9520],
        files: &["tests/must-not-compile/cases/decimal-literal-product-overflows.al"],
        since: "2026-11-29",
    },
}
