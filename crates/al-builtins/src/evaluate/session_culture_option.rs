//! The de-DE cells of `Evaluate` into an Option (ADR-012 amendment 2026-12-08, al-runner issue 10456),
//! measured in a real Business Central de-DE session on 2026-12-12 (GlobalLanguage 1031, session locale 1031;
//! `OptEval Probe` codeunit 51331, app 1.0.0.0, tests P80 to P84).
//!
//! The Option readers are the same in de-DE as in en-US for these cells: a text of spaces names the member
//! declared `" "` (ordinal 0), a member name in any case names its member, an ordinal below the member count
//! names its member, and a text that names nothing answers false with the result used and leaves no last
//! error. The measured statement form of a text that names nothing raises the German option error
//! (`'<text>' ist keine Option. Die vorhandenen Optionen sind: <members>`), which the reader does not serve;
//! it refuses through the culture owner, as every cell this module does not list does.

use super::platform_options;

/// Whether the de-DE session measured this cell, so the Option path may serve it: the target is no platform
/// option, the format number is 0, and
/// - the text is empty or made of spaces and a member is declared `" "` (measured `''`, `' '` and `'  '`
///   name that member, ordinal 0);
/// - the text is a member name in any case (measured `Draft`, `draft`, `DRAFT`, `Active`);
/// - the text is an ASCII ordinal below the member count (measured `1` and `2`);
/// - `ret_used`, the target read by the Option variable reader (an Option variable or a FieldRef without an
///   OptionCaption), and the text names neither a member nor an ordinal: the reader answers false and leaves
///   the last error unchanged (measured `Nope`).
///
/// An ordinal at or past the member count (the variable reader keeps it), a name or ordinal with blanks around
/// it, a whitespace-only text other than spaces, a NUL, and every other text keep the refusal, as do a format
/// number other than 0, a platform option and an Option with the IsolationLevel member list.
pub(super) fn measured_cell(
    text: &str,
    members: &[String],
    number: i64,
    ret_used: bool,
    variable_option: bool,
) -> bool {
    if number != 0 || platform_options::reads(members) || crate::sysenum::is_isolation_level(members) {
        return false;
    }
    if text.chars().all(|c| c == ' ') {
        return members.iter().any(|m| m == " ");
    }
    // A NUL or a whitespace other than spaces reads as a blank or is trimmed by the Option readers; no probe
    // measured that shape in de-DE.
    if text == "\0" || text.chars().any(|c| c.is_whitespace() && c != ' ') {
        return false;
    }
    let t = text.trim_matches(' ');
    if members.iter().any(|m| m.eq_ignore_ascii_case(t)) {
        // The reader trims the text; the measured cells are the bare names, so a padded one keeps the refusal.
        return text == t;
    }
    // The ordinal classification is the variable reader's (`evaluate/option_text.rs` `ordinal`): digits after an
    // optional `+`. A `+1`, `+3` or `01` is such an ordinal and only the bare measured spelling (`1`, `2`) is served;
    // every other ordinal spelling refuses instead of falling through to the unknown-name arm (review round 4).
    let ordinal = t.starts_with(|ch: char| ch.is_ascii_digit() || ch == '+') && t.parse::<u64>().is_ok();
    if ordinal {
        return text == t
            && t.parse::<usize>()
                .ok()
                .is_some_and(|n| n < members.len() && n.to_string() == t);
    }
    // The variable reader answers false with the result used and raises the German option error as a statement;
    // the field reader refuses a text that names nothing. Only the variable target, for the bare text, is measured.
    ret_used && variable_option && text == t
}

#[cfg(test)]
mod tests {
    use super::*;

    fn members() -> Vec<String> {
        [" ", "Draft", "Active"].iter().map(|s| s.to_string()).collect()
    }

    #[test]
    fn the_measured_option_cells_are_served() {
        let m = members();
        for text in ["", " ", "  "] {
            assert!(measured_cell(text, &m, 0, false, false), "{text:?}");
        }
        for text in ["Draft", "draft", "DRAFT", "Active"] {
            assert!(measured_cell(text, &m, 0, false, false), "{text:?}");
        }
        assert!(measured_cell("1", &m, 0, false, false));
        assert!(!measured_cell("+1", &m, 0, false, false));
        assert!(!measured_cell("+3", &m, 0, false, false));
        assert!(!measured_cell("01", &m, 0, false, false));
        assert!(measured_cell("2", &m, 0, false, false));
        assert!(measured_cell("Nope", &m, 0, true, true));
        assert!(!measured_cell("Nope ", &m, 0, true, true));
    }

    #[test]
    fn every_other_option_cell_refuses() {
        let m = members();
        // An ordinal at or past the member count, a format number other than 0, the statement form of a text
        // that names nothing, and the field reader's refusal of it.
        for (text, number, ret_used, variable) in [
            ("3", 0, true, true),
            ("Draft", 9, true, false),
            ("", 9, true, false),
            ("Nope", 0, false, true),
            ("Nope", 0, true, false),
            ("\t", 0, true, true),
            ("\0", 0, true, true),
            ("Draft ", 0, false, false),
            (" 1", 0, false, false),
        ] {
            assert!(
                !measured_cell(text, &m, number, ret_used, variable),
                "{text:?} {number} {ret_used} {variable}"
            );
        }
        // A blank text into an Option without a member declared " ".
        let no_blank: Vec<String> = ["Draft", "Active"].iter().map(|s| s.to_string()).collect();
        assert!(!measured_cell("", &no_blank, 0, true, false));
        assert!(!measured_cell(" ", &no_blank, 0, true, false));
        // A platform option keeps the refusal.
        let client = [
            "Current",
            "Default",
            "Windows",
            "Web",
            "SOAP",
            "OData",
            "NAS",
            "Background",
            "Management",
            "Tablet",
            "Phone",
            "Desktop",
            "Teams",
            "ODataV4",
            "Api",
            "ChildSession",
        ]
        .iter()
        .map(|s| s.to_string())
        .collect::<Vec<_>>();
        assert!(platform_options::reads(&client));
        assert!(!measured_cell("Windows", &client, 0, false, false));
        // The declared IsolationLevel type keeps the refusal.
        let iso = crate::sysenum::isolation_level_members();
        assert!(crate::sysenum::is_isolation_level(&iso));
        assert!(!measured_cell(&iso[0], &iso, 0, false, false));
    }
}
