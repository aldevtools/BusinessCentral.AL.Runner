FilterListRangesJoined => {
    id: "filter-list-ranges-joined",
    assumed: "GetRangeMin and GetRangeMax of a field (Record and FieldRef) whose filter is a list (`|`) of values, ranges, open ends, `<`, `<=`, `>`, `>=`, `<>` and reversed ranges: BC puts the parts into an ordered list of ranges one after the other and joins equal, overlapping and touching ones; a part that ends at or below the end of the range before it is dropped, also a reversed one that does not touch it (`3..1|2` has the bounds 2 and 2). One range left gives its bounds, with an exclusive end the value itself (`<3|2` has the upper bound 3); a side it does not have raises the no-bound error with the joined text (`<=4` for `..4|3`, `==` when every value passes). More ranges raise the more-than-one-range error with the joined list, from four ranges on with brackets (`1|2|(3|4)`). Neighbors join for Integer, BigInteger, Duration, Option and Enum (by ordinal, declared or not), not for Decimal, Date, Time, DateTime, Code and Text; For those five `<4` and `>3` stay two ranges, in a list of any length, until a later part that starts at 4 joins `<4` (`<4|>3|4` passes every value, `>3|4|<4` is two ranges), and of `<4` and `<=3` the first one stays (`<=3|<4` has the upper bound 3). Text is case-sensitive, and Text and Code sort as key values (`10` before `9`), for letters A to Z, digits, `ä`, and a blank or hyphen inside. On a Code or Text field a list with a wildcard or `@` pattern anywhere, negated (`<>A*`) or not, beside other patterns, values, ranges and comparisons, has no bound; the error shows the list as set. `3..3` alone on an Integer field has the bound 3. A list with another type, another letter, a nested list or `&`, or on a Code field with SQLDataType keeps the error with the list as set.",
    tests: "None of Microsoft's tests.",
    probe: "Corpus pull request 2853: tests/al-language/record/filters/P68B_RangeMinMax.al (tests GetRange_*).",
    awaiting: Awaiting {
        issues: &[],
        cases: &[r#"corpus-pr2853:"LT P68 Range MinMax""#],
        since: "2026-12-25",
    },
}
