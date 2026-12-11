//! The shapes next to the refill of a ListPart with an extension's OnAfterGetRecord (`part_refill_extension_reads.rs`) that the
//! probes do not measure (al-runner PR 10521, review round 2 of the Codex reviewer): which host trigger asked the part's Update
//! at the host's Next, the extension's own definition, and the part without an extension at the host's Next, which keeps main's
//! path whatever its host asked. What the extension's trigger does during the refill: `part_refill_extension_effects.rs`.

use super::find_list_first_above_held_rows::SRC;
use super::part_refill_extension_reads::MORE;
use al_builtins::assumptions::{self, Assumption};
use al_builtins::value::Value;
use al_testkit::{Built, text};

/// The trigger of page extension 50160 of the part, as `MORE` states it.
const EXT_TRIGGER: &str = "    trigger OnAfterGetRecord()\n    begin\n        Log.Add('XR');\n    end;\n\n    var\n        Log: Codeunit \"Wide Day Log\";\n}";

/// `MORE` with page extension 50160 of the part changed: `body` in place of its trigger and variables.
pub(super) fn with_part_extension(body: &str) -> String {
    let more = MORE.replacen(EXT_TRIGGER, body, 1);
    assert_ne!(more, MORE);
    format!("{SRC}{more}")
}

fn host_next_asks(b: &mut Built, mode: i32) -> String {
    let (oi, ri) = b.routine_in("T5", "HostNextAsks");
    text(b.call(oi, ri, vec![Value::Integer(mode)]).map(|(v, _)| v))
}

fn moved(observed: &str) -> &str {
    observed.split(" close=").next().unwrap_or_default()
}

// The host's OnAfterGetCurrRecord asks the part's Update(false) at the Next (Asks mode 4) while its OnAfterGetRecord asks nothing:
// the cells ask from OnAfterGetRecord (probe PR 2064 WD_DayReadHost_OpenEdit_Refill_ThenHostNext_Close), so main's path.
#[test]
fn a_host_next_whose_ask_comes_from_on_after_get_curr_record_keeps_mains_path() {
    let curr = "    trigger OnAfterGetCurrRecord()\n    begin\n        if Asks.Mode() = 4 then\n            CurrPage.Lines.Page.Refill(Rec.Code);\n    end;\n\n    // Asks mode 0";
    let more = MORE.replacen("    // Asks mode 0", curr, 1);
    assert_ne!(more, MORE);
    let mut b = Built::from_source(&format!("{SRC}{more}"));
    let observed = host_next_asks(&mut b, 4);
    assert!(moved(&observed).starts_with("Yes|B|"), "{observed}");
    assert!(!moved(&observed).contains("F(=>)"), "{observed}");
}

// A page extension of the host that declares OnAfterGetRecord runs inside the host's trigger, so an ask in it is not told
// apart from the host's own: the cells' host has none at the Next, so main's path.
#[test]
fn a_host_next_with_a_host_extensions_on_after_get_record_keeps_mains_path() {
    let host_ext = "\npageextension 50170 \"Wide Day Host Reads\" extends \"Wide Day Ext Refill Host\"\n{\n    trigger OnAfterGetRecord()\n    begin\n        Log.Add('HX');\n    end;\n\n    var\n        Log: Codeunit \"Wide Day Log\";\n}\n";
    let mut b = Built::from_source(&format!("{SRC}{MORE}{host_ext}"));
    let observed = host_next_asks(&mut b, 0);
    assert!(moved(&observed).starts_with("Yes|B|"), "{observed}");
    assert!(!moved(&observed).contains("F(=>)"), "{observed}");
}

/// `MORE` without page extension 50160: the part of corpus PR 2007's shape, refilled under `part-refill-from-host-variable`.
fn plain() -> String {
    let start = MORE.find("pageextension 50160").expect("extension 50160");
    let end = start + MORE[start..].find("\n}\n").expect("its end") + 3;
    format!("{SRC}{}{}", &MORE[..start], &MORE[end..])
}

// The part without an extension keeps main's result at the host's Next (recurring finding 2): one or two Update(false), one
// Update(true) and no ask with a refresh left waiting all refill it, as main does (`refill_part_after_host_next` on main).
#[test]
fn a_part_without_an_extension_refills_at_the_hosts_next_whatever_its_host_asked() {
    for mode in 0..=3 {
        let mut b = Built::from_source(&plain());
        assumptions::clear_hits();
        let observed = host_next_asks(&mut b, mode);
        assert!(moved(&observed).starts_with("Yes|B|"), "{mode}: {observed}");
        assert!(moved(&observed).contains("F(=>)"), "{mode}: {observed}");
        assert!(!moved(&observed).contains("XR"), "{mode}: {observed}");
        assert!(
            !assumptions::take_hits().contains(&Assumption::PartRefillWithExtensionReads),
            "{mode}"
        );
    }
}

fn refill_trap(b: &mut Built) -> String {
    let (oi, ri) = b.routine_in("T5", "Refill");
    text(
        b.call(oi, ri, vec![Value::Integer(1), Value::Integer(60)])
            .map(|(v, _)| v),
    )
}

/// Page extension 50160 with `field` added to the part's repeater, over variable `ExtDay` of type `ty`, and `props` on the
/// extension itself.
fn ext_field(props: &str, field: &str, ty: &str) -> String {
    let body = format!(
        "{props}    layout\n    {{\n        addlast(Rows)\n        {{\n            {field}\n        }}\n    }}\n\n    trigger OnAfterGetRecord()\n    begin\n        Log.Add('XR');\n    end;\n\n    var\n        Log: Codeunit \"Wide Day Log\";\n        ExtDay: {ty};\n}}"
    );
    with_part_extension(&body)
}

const MEASURED_FIELD: &str = "field(ExtDay; ExtDay) { ApplicationArea = All; Caption = 'Ext Day'; }";

// The field the cells add (probe PR 2064 page extension 89348: a Decimal variable, ApplicationArea All and a Caption) refills.
#[test]
fn an_extension_with_the_measured_field_refills() {
    let mut b = Built::from_source(&ext_field("", MEASURED_FIELD, "Decimal"));
    let observed = refill_trap(&mut b);
    assert!(observed.contains("F(=>)"), "{observed}");
}

// What the cells' extension does not have keeps main's path: a page property of the extension, a field over another type, a
// property the cells' field does not set, another ApplicationArea.
#[test]
fn an_extension_unlike_the_measured_one_keeps_mains_path() {
    let field_visible = "field(ExtDay; ExtDay) { ApplicationArea = All; Caption = 'Ext Day'; Visible = false; }";
    let field_basic = "field(ExtDay; ExtDay) { ApplicationArea = Basic; Caption = 'Ext Day'; }";
    for (what, source) in [
        (
            "page property",
            ext_field("    InsertAllowed = true;\n\n", MEASURED_FIELD, "Decimal"),
        ),
        ("Text field", ext_field("", MEASURED_FIELD, "Text[30]")),
        ("Visible", ext_field("", field_visible, "Decimal")),
        ("ApplicationArea", ext_field("", field_basic, "Decimal")),
    ] {
        let mut b = Built::from_source(&source);
        assumptions::clear_hits();
        let observed = refill_trap(&mut b);
        assert!(observed.starts_with("30|U(R):10;"), "{what}: {observed}");
        assert!(!observed.contains("F(=>)"), "{what}: {observed}");
        assert!(
            !assumptions::take_hits().contains(&Assumption::PartRefillWithExtensionReads),
            "{what}"
        );
    }
}
