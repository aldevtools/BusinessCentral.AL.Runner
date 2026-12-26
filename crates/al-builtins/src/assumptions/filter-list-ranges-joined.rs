FilterListRangesJoined => {
    id: "filter-list-ranges-joined",
    assumed: "GetRangeMin and GetRangeMax of a field (Record and FieldRef) whose filter is a list (`|`) of values, ranges, open ends, `<`, `<=`, `>`, `>=`, `<>` and reversed ranges: BC sorts the parts by their lower end and joins equal, overlapping and touching ones. One range left gives its bounds, with an exclusive end the value itself (`<3|2` has the upper bound 3); a side it does not have raises the no-bound error with the joined text (`<=4` for `..4|3`, `==` when every value passes). More ranges raise the more-than-one-range error with the joined list, from four ranges on with brackets (`1|2|(3|4)`). Neighbors join for Integer, BigInteger, Duration, Option and Enum (by ordinal, declared or not), not for Decimal, Date, Time, DateTime, Code and Text; `<4|>3` stays two ranges for those five. Text is case-sensitive, and Text and Code sort as key values (`10` before `9`), for letters A to Z, digits, `ä`, and a blank or hyphen inside. On a Code field a list of single values and wildcard or `@` patterns has no bound. `3..3` alone on an Integer field has the bound 3. A list of three or more parts that leaves such a gap, or with another type, another letter, a nested list or `&`, a pattern beside a range or on a Text field, or on a Code field with SQLDataType keeps the error with the list as set.",
    tests: "None of Microsoft's tests.",
    probe: "Corpus pull request 2853: tests/al-language/record/filters/P68B_RangeMinMax.al (tests GetRange_*).",
    awaiting: Awaiting {
        issues: &[],
        cases: &[r#"corpus-pr2853:"LT P68 Range MinMax""#],
        since: "2026-12-25",
    },
}
