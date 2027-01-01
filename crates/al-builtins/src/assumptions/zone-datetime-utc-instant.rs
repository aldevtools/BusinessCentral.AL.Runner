ZoneDatetimeUtcInstant => {
    id: "zone-datetime-utc-instant",
    assumed: "TimeZoneInfo.GetUtcOffset(DateTime) of a zone the host holds reads an AL DateTime that is a by-value DateTime parameter of the running AL procedure as a UTC moment: .NET gets it with kind Utc. The kind does not depend on the zone or the year; the zone data is the host's, as on main. Off Windows GetUtcOffset takes a DateTime of the session clock's year for every zone, as on main, and of the years 2026 up to the clock's year and at most 2036 for a measured Windows time zone id, asked for in the exact spelling of the list (al-vm zone_rules SERVED_PAST_ZONES, al-runner issue 12824). Every other year, and every other id in a year other than the clock's, is refused: Central Asia and Cuba (BC and the host differ), Mountain Standard Time (Mexico) (hosts disagree), Morocco, West Bank, Israel, Egypt, Greenland, Pacific SA and Easter Island (Windows may differ), and every id outside the CLDR list of Windows ids (not read). BC was read on Linux only, so a Windows server can answer another offset for a zone. A DateTime of another origin (a local or global variable, a record field, the result of an AL procedure, CreateDateTime, CurrentDateTime, a DotNet DateTime, any other expression), a Date, IsDaylightSavingTime (measured on BC on Linux only) and every other TimeZoneInfo member with a DateTime or Date argument are refused.",
    tests: "No Microsoft test: al-runner issue 8587 (the reporter's run on a sandbox of major 29: System App Time Zone.GetTimezoneOffset for W. Europe Standard Time at eight moments of 2023, the transitions included). The probe's observe run (corpus pull request 1582, observe form) passes the DateTime as a procedure parameter only (`Run(ZoneId, Dt, Member)`, `DoMember`); that run gave the same values on the corpus CI run of each of majors 27, 28 and 29. No other origin was measured. For the years 2026 to 2036, a standalone run on BC on Linux (the 28 series) read the offsets of every Windows time zone id of the CLDR list through System App Time Zone.GetTimezoneOffset; the corpus test of pull request 3205 asserts those values. No Windows reading of those years exists.",
    probe: "tests/al-language-onprem-dotnet/dotnet/timezone-info/DotNetTimeZoneDst.al (corpus pull request 1582): an AL DateTime in a DotNet DateTime has kind Utc; GetUtcOffset and IsDaylightSavingTime of an AL DateTime switch at the UTC moment of each transition of W. Europe (2023 and the current year), AUS Eastern and Pacific Standard Time (2023), one second before and after included. The DateTime is a parameter in every cell. Corpus pull request 3205 (tests/al-language/codeunits/time-zone/gettimezoneoffset/LTZYTimeZoneOffsets.Codeunit.al): the offsets of W. Europe, Romance, AUS Eastern, Pacific, Central (Mexico), Jordan, Greenland, Paraguay, Central Asia and Qyzylorda Standard Time in 2026 and 2027, each change to the second, and of every Windows time zone id of the CLDR list in 2026 to 2036.",
    awaiting: Awaiting {
        issues: &[8587, 12824],
        cases: &[
            r#"corpus-pr1582:"LT DotNet TzDst""#,
            r#"corpus-pr3205:"LT ZY Time Zone Offsets"/Offsets2026And2027_WEurope"#,
            r#"corpus-pr3205:"LT ZY Time Zone Offsets"/Offsets2026And2027_Romance"#,
            r#"corpus-pr3205:"LT ZY Time Zone Offsets"/Offsets2026And2027_AusEastern"#,
            r#"corpus-pr3205:"LT ZY Time Zone Offsets"/Offsets2026And2027_Pacific"#,
            r#"corpus-pr3205:"LT ZY Time Zone Offsets"/Offsets2026And2027_Mexico"#,
            r#"corpus-pr3205:"LT ZY Time Zone Offsets"/Offsets2026And2027_Jordan"#,
            r#"corpus-pr3205:"LT ZY Time Zone Offsets"/Offsets2026And2027_Paraguay"#,
            r#"corpus-pr3205:"LT ZY Time Zone Offsets"/Offsets2026And2027_Qyzylorda"#,
            r#"corpus-pr3205:"LT ZY Time Zone Offsets"/EveryZone2026To2036"#,
        ],
        since: "2026-11-25",
    },
}
