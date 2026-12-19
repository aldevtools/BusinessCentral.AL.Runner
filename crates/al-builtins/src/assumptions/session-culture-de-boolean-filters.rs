SessionCultureDeBooleanFilters => {
    id: "session-culture-de-boolean-filters",
    assumed: "In a session whose culture is de-DE (`--culture de-DE`, ADR-012 amendment 2026-12-08), a filter on a Boolean field is the session language's word: `SetFilter(Ok, 'Ja')` and `SetRange(Ok, true)` read back from `GetFilter` as `Ja`, and `SetFilter(Ok, 'Nein')` as `Nein` (al-vm `ctx.rs` `culture_filter_refusal` admits SetFilter, SetRange and GetFilter on a Boolean field; the words are the corpus-pinned ones per language, al-builtins `filter_boolean_words.rs`). A word the language does not accept keeps the corpus-pinned invalid-Boolean error, and a filter on a Boolean field in a language whose words the corpus does not pin refuses through `crate::culture`. A Boolean filter is served in the multi-field and copy shapes through al-vm `views.rs` `culture_filter_text_measured` and `culture_copy_field_measured` only when the session language's words are pinned: `GetFilters` writes `Ok: Ja`, a view writes `Ok=FILTER(true)`, and `CopyFilters` and `SetRecFilter` copy it; an unpinned session language refuses on every Boolean filter route. The `GetFilters` cell after `GlobalLanguage(1033)` is a probe.",
    tests: "No Microsoft test. A real de-DE Business Central session (probe app 51100 v1.0.0.17) measured on 2026-12-09 produced `SetFilter(Ok, 'Ja')` -> `GetFilter` = `Ja`, `SetRange(Ok, true)` -> `Ja` and `SetFilter(Ok, 'Nein')` -> `Nein`. The words per language are corpus-pinned (corpus:\"LT WF3 Bool Filter\" WF3_Words_German, WF3_Words_French); the filter cells above are not.",
    probe: "A corpus case run in a de-DE session: SetFilter `Ja` and `Nein` and SetRange true on a Boolean field, each read back with GetFilter, a Boolean filter in GetFilters, GetView and CopyFilters, and a refused word or language.",
    awaiting: Awaiting {
        issues: &[10444, 10456],
        cases: &["corpus-pr2093:\"SessionCultureDe\"/De_DateTime_And_Integer_Filters"],
        since: "2026-12-09",
    },
}
