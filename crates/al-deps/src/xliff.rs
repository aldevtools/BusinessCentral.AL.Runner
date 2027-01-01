//! The translation files of an app (`Translations/*.xlf`, XLIFF 1.2), ADR-053 step 2.
//!
//! Only what a lookup needs is kept: the file's `target-language` and, for each `<trans-unit>` that gives a text, its `id`,
//! its `<target>` and the hash of its `<source>`. A unit with `translate="no"`, without a `<target>` or with an empty one gives no text: the source text
//! stays (ADR-053 decision 1). The `state` attribute of a `<target>` is kept per unit (`al_ir::UnitState`); which states
//! give the text is decided where a unit is looked up (al-vm `translations.rs`).

/// One parsed translation file.
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct Xliff {
    /// The `target-language` attribute of `<file>`, as written (`nl-BE`).
    pub target_language: String,
    /// `(id, target)` of every unit that gives a text, sorted by id.
    pub units: Vec<(String, String)>,
    /// The state of each unit of `units`, in the same order; empty when no unit has one.
    pub states: Vec<al_ir::UnitState>,
    /// [`al_ir::TranslationFile::irregular`].
    pub irregular: bool,
    /// [`al_ir::TranslationFile::dropped`].
    pub dropped: Option<Vec<(String, String)>>,
    /// The hash of the source text of each unit of `units` (`al_ir::TranslationFile::sources`), in the same order.
    pub sources: Vec<Option<i64>>,
    /// [`al_ir::TranslationFile::without_translate`].
    pub without_translate: Vec<String>,
    /// The `original` attribute of `<file>`, empty without one.
    pub original: String,
}

/// The text of the `<target>` being read. An element or a comment inside it cuts the text into pieces, and the last piece
/// that is not all white space is the target (measured, the 28 series, minor 5: corpus PR 2733, TlIrregularFiles).
#[derive(Default)]
struct Target {
    piece: String,
    last: Option<String>,
    cut: bool,
    /// How many child elements are open.
    depth: u32,
}

impl Target {
    fn push(&mut self, text: &str) {
        if self.depth == 0 {
            self.piece.push_str(text);
        }
    }

    fn cut(&mut self) {
        self.cut = true;
        let piece = std::mem::take(&mut self.piece);
        if self.depth == 0 && !piece.trim_matches([' ', '\t', '\r', '\n']).is_empty() {
            self.last = Some(piece);
        }
    }

    fn finish(mut self) -> (String, bool) {
        if !self.cut {
            return (self.piece, false);
        }
        self.cut();
        (self.last.unwrap_or_default(), true)
    }
}

/// The `target-language` of the first `<file>` of an XLIFF file whose first bytes are `start` (enough to hold the `<file>`
/// tag): the language of a package's file without reading all of it.
pub fn target_language(start: &[u8]) -> Result<String, String> {
    use quick_xml::events::Event;
    let start = start.strip_prefix(b"\xEF\xBB\xBF").unwrap_or(start);
    let mut reader = quick_xml::Reader::from_reader(start);
    let mut buf = Vec::new();
    loop {
        match reader.read_event_into(&mut buf) {
            Ok(Event::Start(e) | Event::Empty(e)) if e.name().as_ref() == b"file" => {
                for a in e.attributes() {
                    let a = a.map_err(|err| err.to_string())?;
                    if a.key.as_ref() == b"target-language" {
                        return Ok(a.unescape_value().map_err(|err| err.to_string())?.into_owned());
                    }
                }
                return Err("a <file> without target-language".into());
            }
            Ok(Event::Eof) | Err(_) => return Err("no <file target-language> at the start of the file".into()),
            Ok(_) => {}
        }
        buf.clear();
    }
}

/// Parses an XLIFF 1.2 file, as BC was measured to read it (assumption `xliff-irregular-body` for the forms an app's own
/// generated file lacks): only the first `<file>` counts, also a self-closed one; of the units with one id the first that
/// gives a text stands; of a unit's `<target>`s the first outside `<alt-trans>` counts; in a `<target>` with `<g>`, `<x>` or a
/// comment the last piece of text stands ([`Target`]). An element inside the first `<source>` of a unit, outside `<alt-trans>`,
/// makes BC drop the file; a comment, CDATA and a processing instruction there do not cut the text. A file with no
/// `<file target-language>` first, or with another element inside a `<target>`, is an error.
pub fn parse(bytes: &[u8]) -> Result<Xliff, String> {
    use quick_xml::events::Event;
    let text = std::str::from_utf8(bytes.strip_prefix(b"\xEF\xBB\xBF").unwrap_or(bytes))
        .map_err(|e| format!("not UTF-8: {e}"))?;
    let mut reader = quick_xml::Reader::from_str(text);
    let attr = |e: &quick_xml::events::BytesStart, k: &[u8]| -> Result<Option<String>, String> {
        for a in e.attributes() {
            let a = a.map_err(|err| err.to_string())?;
            if a.key.as_ref() == k {
                return Ok(Some(a.unescape_value().map_err(|err| err.to_string())?.into_owned()));
            }
        }
        Ok(None)
    };
    let mut language: Option<String> = None;
    let mut original = String::new();
    let mut units = Vec::new();
    // The unit being read: its id, whether it is translated and whether its own first `<target>` was seen.
    let mut unit: Option<(String, bool, bool)> = None;
    // Whether that unit has a `translate` attribute.
    let mut has_translate = true;
    let mut target: Option<Target> = None;
    // Whether the open `<target>` is the one BC reads: the first of its unit, outside `<alt-trans>`.
    let mut read = false;
    let mut alternative = false;
    let mut ids = std::collections::HashSet::new();
    let mut repeated = std::collections::HashSet::new();
    let mut irregular = false;
    // Whether the first `<file>` has ended. BC reads nothing after it; the XML still has to be well formed.
    let mut first_file_read = false;
    // The text that target gives the unit, with its state.
    let mut given: Option<(String, al_ir::UnitState)> = None;
    // The first source text of the unit, outside `<alt-trans>`, and whether the reader is inside it.
    let (mut source, mut in_source): (Option<String>, bool) = (None, false);
    let mut dropped = false;
    let mut state = al_ir::UnitState::Absent;
    loop {
        match reader.read_event().map_err(|e| e.to_string())? {
            Event::Eof => break,
            Event::Start(e) | Event::Empty(e) if first_file_read => {
                irregular |= e.name().as_ref() == b"file";
            }
            _ if first_file_read => {}
            ev @ (Event::Start(_) | Event::Empty(_)) if target.is_some() => {
                let child = matches!(ev, Event::Start(_));
                let (Event::Start(e) | Event::Empty(e)) = ev else {
                    unreachable!()
                };
                if !matches!(e.name().as_ref(), b"g" | b"x") {
                    return Err(format!(
                        "markup <{}> inside a <target>",
                        String::from_utf8_lossy(e.name().as_ref())
                    ));
                }
                if let Some(t) = target.as_mut() {
                    t.cut();
                    t.depth += u32::from(child);
                }
            }
            Event::Start(_) | Event::Empty(_) if in_source => dropped = true,
            ev @ (Event::Start(_) | Event::Empty(_)) => {
                let empty = matches!(ev, Event::Empty(_));
                let (Event::Start(e) | Event::Empty(e)) = ev else {
                    unreachable!()
                };
                match e.name().as_ref() {
                    b"file" => {
                        let l = attr(&e, b"target-language")?.ok_or("a <file> without target-language")?;
                        original = attr(&e, b"original")?.unwrap_or_default();
                        language = Some(l);
                        first_file_read = empty;
                    }
                    b"alt-trans" => alternative = !empty,
                    b"trans-unit" if !empty => {
                        let id = attr(&e, b"id")?.ok_or("a <trans-unit> without id")?;
                        let translate = attr(&e, b"translate")?;
                        has_translate = translate.is_some();
                        let translate = translate.is_none_or(|v| !v.eq_ignore_ascii_case("no"));
                        if !ids.insert(id.clone()) {
                            irregular = true;
                            repeated.insert(id.clone());
                        }
                        unit = Some((id, translate, false));
                        (source, given) = (None, None);
                    }
                    b"source" if unit.is_some() && !alternative && source.is_none() => {
                        (source, in_source) = (Some(String::new()), !empty)
                    }
                    b"target" => {
                        if let Some((_, _, seen)) = unit.as_mut() {
                            read = !alternative && !*seen;
                            *seen |= !alternative;
                            if !empty {
                                target = Some(Target::default());
                                if read {
                                    state = match attr(&e, b"state")? {
                                        None => al_ir::UnitState::Absent,
                                        Some(v) if v == "translated" => al_ir::UnitState::Translated,
                                        Some(v) => al_ir::UnitState::Other(v),
                                    };
                                }
                            }
                        }
                    }
                    _ => {}
                }
            }
            Event::Text(t) => {
                if let Some(s) = target.as_mut() {
                    s.push(&t.unescape().map_err(|e| e.to_string())?);
                } else if let Some(s) = source.as_mut().filter(|_| in_source) {
                    s.push_str(&t.unescape().map_err(|e| e.to_string())?);
                }
            }
            Event::CData(t) => {
                if let Some(s) = target.as_mut() {
                    s.push(&String::from_utf8_lossy(&t));
                } else if let Some(s) = source.as_mut().filter(|_| in_source) {
                    s.push_str(&String::from_utf8_lossy(&t));
                }
            }
            Event::Comment(_) => {
                if let Some(t) = target.as_mut() {
                    t.cut();
                }
            }
            Event::End(_) if target.as_ref().is_some_and(|t| t.depth > 0) => {
                if let Some(t) = target.as_mut() {
                    t.cut();
                    t.depth -= 1;
                }
            }
            Event::End(e) => match e.name().as_ref() {
                b"target" => {
                    if let (Some(t), Some((_, translate, _))) = (target.take(), &unit) {
                        let (text, cut) = t.finish();
                        irregular |= cut;
                        if *translate && !text.is_empty() {
                            if read {
                                given = Some((text, std::mem::take(&mut state)));
                            } else {
                                irregular = true;
                            }
                        }
                    }
                }
                b"alt-trans" => alternative = false,
                b"source" if !alternative => in_source = false,
                b"trans-unit" => {
                    if let (Some((id, ..)), Some((text, state))) = (unit.take(), given.take()) {
                        let source = source.take().map(|s| al_ir::xliff_hash(&s));
                        units.push((id, text, state, source, has_translate));
                    }
                }
                b"file" => first_file_read = true,
                _ => {}
            },
            _ => {}
        }
    }
    let target_language = language.ok_or("no <file target-language>")?;
    // Of the units with one id the first counts, and one without a `translate` attribute does not, whichever comes first
    // (corpus-pr2854:"LOC XlfSrc Markup Tests"/FieldCaption_XliffSource_RepeatedUnit).
    units.retain(|u| u.4 || !repeated.contains(&u.0));
    units.sort_by(|a, b| a.0.cmp(&b.0));
    units.dedup_by(|later, first| later.0 == first.0);
    let without_translate = units.iter().filter(|u| !u.4).map(|u| u.0.clone()).collect();
    let stated = units.iter().any(|u| u.2 != al_ir::UnitState::Absent);
    let mut states = Vec::with_capacity(if stated { units.len() } else { 0 });
    let mut sources = Vec::with_capacity(units.len());
    let units = units
        .into_iter()
        .map(|(id, text, state, source, _)| {
            sources.push(source);
            if stated {
                states.push(state);
            }
            (id, text)
        })
        .collect();
    let (units, dropped) = if dropped {
        (Vec::new(), Some(units))
    } else {
        (units, None)
    };
    Ok(Xliff {
        target_language,
        units,
        states,
        sources,
        original,
        irregular,
        dropped,
        without_translate,
    })
}

/// The file `name` (relative to its app) as the IR keeps it, from its parse: a file that could not be read keeps the reason,
/// and its language refuses every translated read.
pub fn translation_file(name: String, parsed: Result<Xliff, String>) -> al_ir::TranslationFile {
    match parsed {
        Ok(x) => al_ir::TranslationFile {
            name,
            target_language: x.target_language,
            units: x.units,
            error: None,
            states: x.states,
            sources: x.sources,
            original: x.original,
            irregular: x.irregular,
            dropped: x.dropped,
            without_translate: x.without_translate,
        },
        Err(e) => al_ir::TranslationFile {
            name,
            error: Some(e),
            ..Default::default()
        },
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    /// The file of al-runner issue 5772, cut down, with units that give no text.
    const FILE: &str = r#"<?xml version="1.0" encoding="utf-8"?>
<xliff version="1.2" xmlns="urn:oasis:names:tc:xliff:document:1.2">
  <file datatype="xml" source-language="en-US" target-language="nl-BE" original="AL Runner Repros">
    <body>
      <group id="body">
        <trans-unit id="Codeunit 414859830 - NamedType 868134460" size-unit="char" translate="yes" xml:space="preserve">
          <source>Hello world</source>
          <target>Hallo &amp; wereld </target>
          <note from="Xliff Generator" annotates="general" priority="3">Codeunit ALR Labels - NamedType HelloLbl</note>
        </trans-unit>
        <trans-unit id="Enum 1 - EnumValue 2 - Property 2879900210" translate="no">
          <source>Released</source>
          <target>Vrijgegeven</target>
        </trans-unit>
        <trans-unit id="Enum 1 - EnumValue 3 - Property 2879900210">
          <source>Open</source>
          <target></target>
        </trans-unit>
        <trans-unit id="Enum 1 - EnumValue 4 - Property 2879900210">
          <source>Done</source>
          <target/>
        </trans-unit>
        <trans-unit id="Enum 1 - EnumValue 5 - Property 2879900210">
          <source>None</source>
        </trans-unit>
      </group>
    </body>
  </file>
</xliff>"#;

    #[test]
    fn a_file_gives_its_language_and_the_units_that_give_a_text() {
        let x = parse(FILE.as_bytes()).unwrap();
        assert_eq!(x.target_language, "nl-BE");
        assert_eq!(x.original, "AL Runner Repros");
        assert_eq!(
            x.units,
            vec![(
                "Codeunit 414859830 - NamedType 868134460".to_string(),
                "Hallo & wereld ".to_string()
            )]
        );
    }

    #[test]
    fn a_unit_keeps_the_state_of_its_target() {
        let file = r#"<xliff><file target-language="nl-NL"><body>
<trans-unit id="b"><source>B</source><target state="translated">Bt</target></trans-unit>
<trans-unit id="a"><source>A</source><target>At</target></trans-unit>
<trans-unit id="c"><source>C</source><target state="needs-translation">Ct</target></trans-unit>
</body></file></xliff>"#;
        let x = parse(file.as_bytes()).unwrap();
        let ids: Vec<&str> = x.units.iter().map(|(k, _)| k.as_str()).collect();
        assert_eq!(ids, ["a", "b", "c"]);
        assert_eq!(
            x.states,
            vec![
                al_ir::UnitState::Absent,
                al_ir::UnitState::Translated,
                al_ir::UnitState::Other("needs-translation".into())
            ]
        );
        // A file whose units have no state keeps no states.
        assert!(parse(FILE.as_bytes()).unwrap().states.is_empty());
    }

    #[test]
    fn a_unit_knows_the_text_it_was_written_for() {
        let file = r#"<xliff><file target-language="nl-NL"><body>
<trans-unit id="c"><target>Ct</target><source>It's &amp; C</source></trans-unit>
<trans-unit id="b"><target>Bt</target></trans-unit>
<trans-unit id="n"><source>None</source></trans-unit>
<trans-unit id="e"><source/><target>Et</target></trans-unit>
</body></file></xliff>"#;
        let f = translation_file("f.xlf".into(), parse(file.as_bytes()));
        assert!(f.has_source("c", "It's & C") && f.has_source("e", ""));
        assert!(!f.has_source("c", "C") && !f.has_source("c", "Ct") && !f.has_source("n", "None"));
        assert!(!["", "Bt"].iter().any(|s| f.has_source("b", s)));
    }

    /// Which elements inside a unit make BC drop the file (corpus PR 2854, XliffMarkupInSource).
    #[test]
    fn an_element_in_the_first_source_of_a_unit_drops_the_file() {
        const G: &str = r#"<source>Press <g id="1">a</g> now</source>"#;
        for (unit, dropped) in [
            (format!("{G}<target>t</target>"), true),
            (r#"<source>Press <x id="1"/></source><target>t</target>"#.into(), true),
            (r#"<source><b>a</b></source><target>t</target>"#.into(), true),
            (format!("<target>t</target>{G}"), true),
            (G.into(), true),
            (format!("<source>s</source>{G}<target>t</target>"), false),
            (
                format!("<source>s</source><target>t</target><alt-trans>{G}</alt-trans>"),
                false,
            ),
            (
                r#"<source>s</source><target>t</target><note>a <g id="1">b</g></note>"#.into(),
                false,
            ),
            (
                "<source>a<!-- c -->b<![CDATA[c]]><?p i?></source><target>t</target>".into(),
                false,
            ),
        ] {
            let file = format!(
                r#"<xliff><file target-language="de-DE"><trans-unit id="a"><source>A</source><target>At</target></trans-unit><trans-unit id="b">{unit}</trans-unit></file></xliff>"#
            );
            let f = translation_file("f".into(), parse(file.as_bytes()));
            assert_eq!(
                (f.lost("a"), f.target("a").is_none()),
                (dropped.then_some("At"), dropped),
                "{unit}"
            );
            assert_eq!(f.error, None);
        }
        let joined = r#"<xliff><file target-language="de-DE"><trans-unit id="a"><source>Colo<!-- c -->ur</source><target>t</target></trans-unit></file></xliff>"#;
        assert!(translation_file("f".into(), parse(joined.as_bytes())).has_source("a", "Colour"));
    }

    /// Of two units with one id, one without a `translate` attribute does not count, whichever comes first
    /// (corpus-pr2854:"LOC XlfSrc Markup Tests"/FieldCaption_XliffSource_RepeatedUnit).
    #[test]
    fn a_repeated_unit_with_translate_stands() {
        const YES: &str = r#" translate="yes""#;
        for (units, text) in [
            ([(YES, "1"), ("", "")], Some("1")),
            ([("", ""), (YES, "2")], Some("2")),
            ([("", "1"), (YES, "2")], Some("2")),
            ([("", "1"), (YES, "")], None),
            ([("", "1"), ("", "2")], None),
        ] {
            for (extra, dropped) in [
                ("", false),
                (r#"<trans-unit id="b"><source><g/></source></trans-unit>"#, true),
            ] {
                let body: String = units
                    .iter()
                    .map(|(at, t)| {
                        format!(r#"<trans-unit id="a"{at}><source>s</source><target>{t}</target></trans-unit>"#)
                    })
                    .collect();
                let file = format!(r#"<xliff><file target-language="de-DE">{body}{extra}</file></xliff>"#);
                let f = translation_file("f".into(), parse(file.as_bytes()));
                assert_eq!(
                    if dropped { f.lost("a") } else { f.target("a") },
                    text,
                    "{units:?} {dropped}"
                );
                assert!(f.has_translate("a"), "{units:?} {dropped}");
            }
        }
    }

    /// The source kept is that of the unit that gives the text, not of an `<alt-trans>` or of a later unit with the same id.
    #[test]
    fn the_source_belongs_to_the_unit_that_gives_the_text() {
        let file = r#"<xliff><file target-language="de-DE" original="App"><trans-unit id="a" translate="yes"><source>First</source><target>A</target><alt-trans><source>Alt</source><target>x</target></alt-trans></trans-unit><trans-unit id="a" translate="yes"><source>Second</source><target/></trans-unit></file></xliff>"#;
        let f = translation_file("f".into(), parse(file.as_bytes()));
        assert_eq!((f.target("a"), f.original.as_str()), (Some("A"), "App"));
        assert!(f.irregular && f.has_source("a", "First") && !f.has_source("a", "Second") && !f.has_source("a", "Alt"));
    }

    #[test]
    fn the_language_is_read_from_the_start_of_a_file() {
        let start = &FILE.as_bytes()[..FILE.find("<body>").unwrap()];
        assert_eq!(target_language(start).unwrap(), "nl-BE");
        assert_eq!(target_language(FILE.as_bytes()).unwrap(), "nl-BE");
        assert!(target_language(b"<?xml version=\"1.0\"?><xliff><fi").is_err());
    }

    /// The cells of corpus PR 2733, TlIrregularFiles (the 28 series, minor 5).
    #[test]
    fn markup_inside_a_target_leaves_the_last_piece_of_text() {
        for (target, text) in [
            (r#"a <g id="1">b</g> c"#, Some(" c")),
            (r#"a <g id="1">b</g>"#, Some("a ")),
            (r#"<g id="1">b</g> c"#, Some(" c")),
            (r#"<g id="1">b</g>"#, None),
            (r#"a <x id="1"/> c"#, Some(" c")),
            (r#"a <x id="1"/>"#, Some("a ")),
            (r#"a<g id="1">b</g>c<g id="2">d</g>e"#, Some("e")),
            (r#"a <g id="1">b <g id="2">c</g> d</g> e"#, Some(" e")),
            ("a <!-- c --> b", Some(" b")),
            (r#"a<g id="1">b</g> "#, Some("a")),
        ] {
            let file = format!(
                r#"<xliff><file target-language="de-DE"><trans-unit id="u"><target>{target}</target></trans-unit></file></xliff>"#
            );
            let x = parse(file.as_bytes()).unwrap();
            assert_eq!(x.units.first().map(|u| u.1.as_str()), text, "{target}");
            assert!(x.irregular, "{target}");
        }
        // CDATA and the text around it are one piece: nothing is cut, so the file is a regular one.
        let file = r#"<xliff><file target-language="de-DE"><trans-unit id="u"><target>a <![CDATA[b]]> c</target></trans-unit></file></xliff>"#;
        let x = parse(file.as_bytes()).unwrap();
        assert_eq!(x.units[0].1, "a b c");
        assert!(!x.irregular);
    }

    /// The same file of cells: only the first `<file>` counts, and of the units with one id the first that gives a text.
    #[test]
    fn a_second_file_is_not_read_and_the_first_unit_with_a_text_stands() {
        let second = |language: &str| {
            format!(
                r#"<xliff><file target-language="de-DE"><trans-unit id="a"><target>A</target></trans-unit></file><file {language}><trans-unit id="b"><target>B</target></trans-unit></file></xliff>"#
            )
        };
        for language in [r#"target-language="fr-FR""#, r#"target-language="de-DE""#, ""] {
            let x = parse(second(language).as_bytes()).unwrap();
            assert_eq!(x.target_language, "de-DE");
            assert_eq!(x.units, [("a".into(), "A".into())], "{language}");
            assert!(x.irregular);
        }
        for first in [
            "<trans-unit id=\"a\"></trans-unit>",
            "<trans-unit id=\"a\"><target/></trans-unit>",
            "<trans-unit id=\"a\"><target></target></trans-unit>",
            "<trans-unit id=\"a\" translate=\"no\"><target>no</target></trans-unit>",
        ] {
            let file = format!(
                r#"<xliff><file target-language="de-DE">{first}<trans-unit id="a" translate="yes"><target>second</target></trans-unit></file></xliff>"#
            );
            let x = parse(file.as_bytes()).unwrap();
            assert_eq!(x.units, [("a".into(), "second".into())], "{first}");
            assert!(x.irregular);
        }
        assert!(!parse(FILE.as_bytes()).unwrap().irregular);
    }

    /// Cells of the second round of probes: of a unit's targets only the first counts, and `<alt-trans>` is not read.
    #[test]
    fn only_the_first_target_of_a_unit_is_read() {
        const ALT: &str = "<alt-trans><source>s</source><target>ALT</target></alt-trans>";
        for (body, text, irregular) in [
            ("<target>t1</target><target>t2</target>", Some("t1"), true),
            ("<target></target><target>t2</target>", None, true),
            ("<target/><target>t2</target>", None, true),
            ("<target>t1</target><target></target>", Some("t1"), false),
            (&*format!("<target>own</target>{ALT}"), Some("own"), true),
            (&*format!("{ALT}<target>own</target>"), Some("own"), true),
            (ALT, None, true),
            (&*format!("<target></target>{ALT}"), None, true),
            (&*format!("<target/>{ALT}"), None, true),
            (&*format!("{ALT}<target></target>"), None, true),
            (
                "<target>own</target><alt-trans><source>s</source></alt-trans>",
                Some("own"),
                false,
            ),
        ] {
            let file = format!(
                r#"<xliff><file target-language="de-DE"><trans-unit id="u">{body}</trans-unit></file></xliff>"#
            );
            let x = parse(file.as_bytes()).unwrap();
            assert_eq!(x.units.first().map(|u| u.1.as_str()), text, "{body}");
            assert_eq!(x.irregular, irregular, "{body}");
        }
    }

    /// Nothing is read after a self-closed first `<file/>`, whatever the language of the next one.
    #[test]
    fn a_self_closed_first_file_is_the_first_file() {
        for language in ["de-DE", "fr-FR"] {
            let file = format!(
                r#"<xliff><file target-language="de-DE"/><file target-language="{language}"><trans-unit id="a"><target>A</target></trans-unit></file></xliff>"#
            );
            let x = parse(file.as_bytes()).unwrap();
            assert_eq!(x.target_language, "de-DE");
            assert!(x.units.is_empty(), "{language}");
            assert!(x.irregular);
        }
        assert!(
            !parse(br#"<xliff><file target-language="de-DE"/></xliff>"#)
                .unwrap()
                .irregular
        );
    }

    #[test]
    fn a_file_without_a_language_or_with_markup_in_a_target_is_an_error() {
        assert!(parse(b"<xliff><file></file></xliff>").is_err());
        let markup = r#"<xliff><file target-language="nl-BE"><trans-unit id="a"><target>x<b>y</b></target></trans-unit></file></xliff>"#;
        assert!(parse(markup.as_bytes()).unwrap_err().contains("markup"));
        let twice = r#"<xliff><file target-language="nl-BE"><trans-unit id="a" translate="yes"><target>x</target></trans-unit><trans-unit id="a" translate="yes"><target>y</target></trans-unit></file></xliff>"#;
        assert_eq!(
            parse(twice.as_bytes()).unwrap().units,
            [("a".to_string(), "x".to_string())]
        );
    }
}
