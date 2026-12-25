PowerWholeExponentProducts => {
    id: "power-whole-exponent-products",
    assumed: "Power(Number, Exponent) with a whole exponent from 0 to 2147483646 is square and multiply, the lowest bit of the exponent first and no square after the last bit. The base and the exponent are kept to 18 significant digits first. Each product is a .NET Decimal (at most 28 decimals, rounded) and is then kept to 18 significant digits, half away from zero; there is no limit of 18 decimals. A product past the Decimal range raises AL:Overflow (al-builtins `mathfns.rs` `whole_power`). Flagged: every answer, an overflow and a zero too, where a factor of a product was rounded before, a product needed more than 28 decimals or more digits than a Decimal holds, an argument had more than 18 digits, or the exponent is above 10000. Not flagged: exact results, and those that only the last product cuts to 18 digits; the pinned corpus has them. A negative or fractional exponent, and one from 2147483647 on, stays a double of 15 digits. Not measured, and no input was found that reaches it: a last product whose 18-digit round-up passes the largest Decimal; it keeps the exact product, as the result did before this rule.",
    tests: "No Microsoft test. Corpus PR 2028 (merged, not yet in the pin), tests/al-language/types/decimal-integer/PowerWholeExponent.al: 145 whole exponents, measured on every supported major. Its cells do not tell 18 decimals from none, nor one rounding of a product from two.",
    probe: "Corpus PR 9999 (open), the same file. Small_1, Small_2, ResultsBelowOneDigit: no limit of 18 decimals. TwoRoundings, ProductsPast28Decimals: the .NET Decimal before the 18 digits. NegativeUnderflow: 0. WholeBases, IntegerArguments, IntegerArguments_Overflow, LongBigIntegers: Integer, BigInteger and Byte. Literals, LongLiterals, LongLiterals_Variable, LongExponentLiterals: literals of more than 18 digits. TinyArguments, ResultUses, ExponentEdges: products and quotients as the base, what a calculation does with the result, the first and the last exponents, a Variant.",
    awaiting: Awaiting {
        issues: &[11615],
        cases: &[
            r#"corpus-pr2028:"LT PW Small Bases""#,
            r#"corpus-pr2028:"LT PW Steps And Range""#,
            r#"corpus-pr2028:"LT PW Decimal Limit""#,
            r#"corpus-pr2028:"LT PW Not Whole Exponent""#,
            r#"corpus-pr9999:"LT PW Steps And Range"/Small_1"#,
            r#"corpus-pr9999:"LT PW Steps And Range"/TwoRoundings"#,
            r#"corpus-pr9999:"LT PW Chain"/ProductsPast28Decimals"#,
            r#"corpus-pr9999:"LT PW Chain"/ResultsBelowOneDigit"#,
            r#"corpus-pr9999:"LT PW Chain"/ExponentEdges"#,
        ],
        since: "2026-12-25",
    },
}
