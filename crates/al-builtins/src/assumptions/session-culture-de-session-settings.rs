SessionCultureDeSessionSettings => {
    id: "session-culture-de-session-settings",
    assumed: "In a session whose culture is de-DE (`--culture de-DE`, ADR-012 amendment 2026-12-08), `SessionSettings.Init` loads LanguageId 1031 and LocaleId 1031 (the culture's LCID) with the session's time zone (the measured `SessionSettings.Init` cell of a real de-DE session on 2026-12-09); a culture whose locale no probe measured refuses the Init read through `crate::culture`, naming SessionSettings.Init (al-builtins `sessiontypes.rs` `init`, al-vm `ctx.rs` `session_locale`).",
    tests: "No Microsoft test. A real de-DE Business Central session measured on 2026-12-09 answered 1031/1031; the corpus probe in corpus PR 2093 (`SessionCultureDe.al`) pins it.",
    probe: "A corpus case run in a de-DE session: SessionSettings.Init with LanguageId and LocaleId read back, and a refused culture.",
    awaiting: Awaiting {
        issues: &[10444, 10456],
        cases: &["corpus-pr2093:\"LT Session Culture De\""],
        since: "2026-12-09",
    },
}
