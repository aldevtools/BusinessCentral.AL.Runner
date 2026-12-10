DivModResultType => {
    id: "div-mod-result-type",
    assumed: "`a div b` and `a mod b` have the result type BC gives from the static types of the two operands: Char, Byte, Option and Enum count as Integer, and a literal counts as a variable of its own type. `div` is a Decimal if an operand is a Decimal, a BigInteger if both are Durations, a Decimal if exactly one is a Duration, a BigInteger if an operand is a BigInteger, else an Integer. `mod` is a Decimal if an operand is a Decimal, a BigInteger if an operand is a BigInteger or a Duration, else an Integer. The quotient is cut toward zero, the remainder has the sign of the dividend, a zero divisor raises DivideByZero, and an Integer or BigInteger quotient past its range raises Overflow. The result keeps that type in a Variant (local, global, by-value and var parameter, return value, array element), in a typed variable and in Format. The typed operators serve the pairs where the general operators give another type or refuse: `div` with a Decimal operand, a Duration beside an operand that is not an Integer, a BigInteger or an Option on its right, and an Enum beside a Char or a Byte; every other pair of Integer, BigInteger, Decimal, Char, Byte, Option, Enum and Duration operands keeps its path, which gives the same type. An operand of another type (Date, Time, DateTime, Boolean, a Variant, a DotNet value), and an Enum beside a BigInteger, a Decimal or a Duration, keeps main's result, not pinned. The cells use a local variable or a literal for each operand; the rule reads the static types, so an operand of the same type from a field, a parameter or a call result takes it too, which no cell measures yet.",
    tests: "No Microsoft test. al-runner issue 10643 (SShadowS's repro and measurement of BC 27.5).",
    probe: "Corpus pull request (not opened yet), tests/al-language/types/operators-expressions/div-mod-result-type/ (branch probe-10643-div-mod-type-matrix): 488 cells, the same on BC 27.5, 28.5 and 29.0: every pair of the operand types above for `div` and `mod` (Div*.al, Mod*.al), the zero divisors (Div*Zero.al, Mod*Zero.al), the Variant sinks (Sinks*.al), the typed sinks, the overflow and conversion errors (TypedSinks1.al to TypedSinks5.al); must-not-compile cases 5300 to 5303. Corpus pull request 2099 `Variant_DecimalDiv` and its Write_DecimalDiv cells read the Decimal Variant.",
    awaiting: Awaiting {
        issues: &[10643],
        cases: &[
            "no-open-probe:div-mod-result-type",
        ],
        since: "2026-12-10",
    },
}
