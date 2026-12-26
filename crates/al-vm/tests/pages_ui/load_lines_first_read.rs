//! The Which of the first OnFindRecord of the load lines of a ListPlus host (al-runner issue 11673,
//! `pages/open/load_lines_which.rs`): a small form of the hosts of corpus PR 2661 (CardParts) and corpus PR 2039
//! (ListParts), pages/extensions/ModifyVariableControlLoadPartReads.al, until the corpus pin has the cells. Each run logs
//! the Which of each part and fails unless it is the one its name's shape gets.

use al_builtins::assumptions::{self, Assumption};
use al_testkit::{AppSource, Built};

/// One replacement in an app's source: the first `from` becomes `to`.
type Edit<'a> = Option<(&'a str, &'a str)>;

fn edited(source: &str, edit: Edit) -> String {
    let Some((from, to)) = edit else {
        return source.into();
    };
    assert!(source.contains(from), "{from}");
    source.replacen(from, to, 1)
}

fn built(base: Edit, ext: Edit) -> Built {
    let app = |id: &str, dependencies: Vec<String>, source: &str| AppSource {
        id: id.into(),
        name: id.into(),
        dependencies,
        files: vec![(format!("{id}.al"), source.into())],
    };
    let base = edited(include_str!("load_lines_first_read_base.al"), base);
    let ext = edited(include_str!("load_lines_first_read_ext.al"), ext);
    Built::new(al_testkit::compile_apps(vec![
        app("base", vec![], &base),
        app("ext", vec!["base".into()], &ext),
    ]))
}

/// Whether the run of `routine` passed through the assumption; panics when the Which it logged is not its shape's.
fn assumed(routine: &str) -> bool {
    assumptions::clear_hits();
    built(None, None)
        .run_in("NB Tests", routine)
        .unwrap_or_else(|e| panic!("{routine}: {e:?}"));
    assumptions::take_hits().contains(&Assumption::ListplusLoadLinesFirstReadForward)
}

#[test]
fn the_probed_hosts_ask_forward() {
    for routine in ["Cards_OpenEdit", "Lists_OpenEdit"] {
        assert!(assumed(routine), "{routine}");
    }
}

#[test]
fn another_shape_keeps_mains_answer() {
    for routine in ["CardsAndLists", "HostCodeCallsLines"] {
        assert!(!assumed(routine), "{routine}");
    }
}

/// `Cards_OpenEdit` with one fact changed that no cell has: the lines are asked as on main.
#[test]
fn a_changed_fact_of_the_cards_host_keeps_mains_answer() {
    let host = "PageType = ListPlus;\n    SourceTable = \"NB Row\";";
    let edits: [(&str, Edit, Edit); 12] = [
        (
            "host property",
            Some((
                host,
                "PageType = ListPlus;\n    SourceTable = \"NB Row\";\n    Editable = false;",
            )),
            None,
        ),
        (
            "group property",
            Some((
                "group(Options)\n            {",
                "group(Options)\n            {\n                Editable = false;",
            )),
            None,
        ),
        (
            "a systempart on the host",
            Some((
                "part(Lines; \"NB Lines 0\") { ApplicationArea = All; }",
                "part(Lines; \"NB Lines 0\") { ApplicationArea = All; }\n            systempart(Notes; Notes) { }",
            )),
            None,
        ),
        (
            "a filter on the host's Rec",
            None,
            Some((
                "trigger OnOpenPage()\n    begin\n    end;\n\n    trigger OnAfterGetRecord()",
                "trigger OnOpenPage()\n    begin\n        Rec.SetRange(\"No.\", 'ROW');\n    end;\n\n    trigger OnAfterGetRecord()",
            )),
        ),
        (
            "parts in the FactBox area",
            None,
            Some((
                "part(P0; \"NB Card\") { ApplicationArea = All; Visible = Flag;  }",
                "}\n        addlast(FactBoxes)\n        {\n            part(P0; \"NB Card\") { ApplicationArea = All; Visible = Flag; }",
            )),
        ),
        (
            "CurrPage.Editable(true)",
            None,
            Some((
                "trigger OnOpenPage()\n    begin\n    end;\n\n    trigger OnAfterGetRecord()",
                "trigger OnOpenPage()\n    begin\n        CurrPage.Editable(true);\n    end;\n\n    trigger OnAfterGetRecord()",
            )),
        ),
        (
            "the lines in a group",
            Some((
                "}\n            part(Lines; \"NB Lines 0\") { ApplicationArea = All; }",
                "part(Lines; \"NB Lines 0\") { ApplicationArea = All; }\n            }",
            )),
            None,
        ),
        (
            "CurrPage.Editable",
            None,
            Some((
                "trigger OnOpenPage()\n    begin\n    end;\n\n    trigger OnAfterGetRecord()",
                "trigger OnOpenPage()\n    begin\n        CurrPage.Editable(false);\n    end;\n\n    trigger OnAfterGetRecord()",
            )),
        ),
        (
            "the lines' CurrPage.Update",
            Some((
                "Rec.FillLines();\n",
                "Rec.FillLines();\n        CurrPage.Update(false);\n",
            )),
            None,
        ),
        (
            "a database write of the host",
            None,
            Some((
                "trigger OnAfterGetRecord()\n    begin\n        \n    end;",
                "trigger OnAfterGetRecord()\n    var Written: Record \"NB Row\";\n    begin\n        Written.\"No.\" := 'W'; if Written.Insert() then;\n    end;",
            )),
        ),
        (
            "another AutoFormatType",
            None,
            Some((
                "field(Extra; Extra) { ApplicationArea = All;",
                "field(Extra; Extra) { ApplicationArea = All; AutoFormatType = 11;",
            )),
        ),
        (
            "a card with no SourceTable",
            None,
            Some(("SourceTable = \"NB Line\";\n    Editable = false;", "Editable = false;")),
        ),
    ];
    for (name, base, ext) in edits {
        assumptions::clear_hits();
        // The run itself fails: it expects `=>`.
        let error = built(base, ext).run_in("NB Tests", "Cards_OpenEdit").expect_err(name);
        assert!(format!("{error:?}").contains("lines(=><)"), "{name}: {error:?}");
        assert!(
            !assumptions::take_hits().contains(&Assumption::ListplusLoadLinesFirstReadForward),
            "{name}"
        );
    }
}
