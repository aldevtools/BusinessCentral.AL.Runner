SessionCultureDeBooleanFilters => {
    id: "session-culture-de-boolean-filters",
    assumed: "In a session whose culture is de-DE (`--culture de-DE`, ADR-012 amendment 2026-12-08), a filter on a Boolean field is the session language's word: `SetFilter(Ok, 'Ja')` and `SetRange(Ok, true)` read back from `GetFilter` as `Ja`, and `SetFilter(Ok, 'Nein')` as `Nein` (al-vm `ctx.rs` `culture_filter_refusal` admits SetFilter, SetRange and GetFilter on a Boolean field; the words are the corpus-pinned ones per language, al-builtins `filter_boolean_words.rs`). The measured cells are at session language 1031 only (`al_builtins::culture::boolean_filter_language_measured`): AL `GlobalLanguage(1033)` and `GlobalLanguage(1036)` after session start refuse every Boolean filter route, including `GetFilter`, `GetFilters`, `GetView`, `CopyFilter`, `CopyFilters` and `SetRecFilter`, as does an unpinned language. A word the language does not accept keeps the corpus-pinned invalid-Boolean error. A Boolean filter is served in the multi-field and copy shapes through al-vm `views.rs` `culture_type_measured` and `culture_copy_field_measured` only at session language 1031: `GetFilters` writes `Ok: Ja`, a view writes `Ok=FILTER(true)`, and `CopyFilters` and `SetRecFilter` copy it. The `GetFilters` cell after `GlobalLanguage(1033)` is a probe.",
    tests: "No Microsoft test. A real de-DE Business Central session (probe app 51100 v1.0.0.17) measured on 2026-12-09 produced `SetFilter(Ok, 'Ja')` -> `GetFilter` = `Ja`, `SetRange(Ok, true)` -> `Ja` and `SetFilter(Ok, 'Nein')` -> `Nein`. The words per language are corpus-pinned (corpus:\"LT WF3 Bool Filter\" WF3_Words_German, WF3_Words_French); the filter cells above are not.",
    probe: "A corpus case run in a de-DE session (`De_Boolean_And_View_Filter_Cells` holds the served cells in language 1031; `De_Boolean_Filter_Languages` the refused language words): SetFilter `Ja` and `Nein` and SetRange true on a Boolean field in language 1031, each read back with GetFilter, a Boolean filter in GetFilters, GetView, SetView, CopyFilter, CopyFilters and SetRecFilter on a Boolean key, the other served types in GetView, SetView, GetFilters, CopyFilters and SetRecFilter, a refused word, and the SetFilter, GetFilter, GetFilters, CopyFilter, CopyFilters and GetView cells after `GlobalLanguage(1033)` and `GlobalLanguage(1036)`.",
    awaiting: Awaiting {
        issues: &[10444, 10456],
        cases: &[
            "corpus-pr2093:\"LT Session Culture De\"/De_Boolean_Filter_Languages",
            "corpus-pr2093:\"LT Session Culture De\"/De_Boolean_And_View_Filter_Cells",
        ],
        since: "2026-12-09",
    },
}
