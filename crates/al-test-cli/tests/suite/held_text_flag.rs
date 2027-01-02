//! Which runs through a Label or TextConst in a Variant carry the assumption `text-constant-into-variant` (al-runner
//! issue 11944). Where the runner gave a Text before the assumption (a Label, or a name in parentheses), the value acts
//! as that Text for every reader but `IsText` and `IsTextConstant`, and only those tests are flagged; a bare TextConst
//! was refused before, so the run that puts it into the Variant is flagged.

use crate::record_copy_reports::{PASS, check, run};

const SOURCE: &str = r##"
table 50180 "HT Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[50]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

codeunit 50181 "HT Tests"
{
    Subtype = Test;

    var
        Lbl: Label 'alpha';
        Tc: TextConst ENU = 'beta';

    local procedure LabelLocal(): Variant
    var
        V: Variant;
    begin
        V := Lbl;
        exit(V);
    end;

    local procedure TextConstLocal(): Variant
    var
        V: Variant;
    begin
        V := Tc;
        exit(V);
    end;

    local procedure LabelExit(): Variant
    begin
        exit(Lbl);
    end;

    local procedure Need(Ok: Boolean)
    begin
        if not Ok then
            Error('wrong');
    end;

    [Test]
    procedure LabelReadAsText()
    var
        V: Variant;
        T: Text;
    begin
        V := LabelLocal();
        T := V;
        Need((T = 'alpha') and (Format(V) = 'alpha'));
        Need(Format(LabelExit()) = 'alpha');
    end;

    [Test]
    procedure LabelIsTextConstant()
    var
        V: Variant;
    begin
        V := LabelLocal();
        Need(V.IsTextConstant);
    end;

    [Test]
    procedure LabelIsNoText()
    var
        V: Variant;
    begin
        V := LabelExit();
        Need(not V.IsText);
    end;

    [Test]
    procedure ParenTextConstIntoField()
    var
        Row: Record "HT Row";
        V: Variant;
    begin
        V := (Tc);
        Row.Name := V;
        Need((Row.Name = 'beta') and (StrLen(V) = 4));
    end;

    [Test]
    procedure BareTextConstFromHelper()
    var
        V: Variant;
    begin
        V := TextConstLocal();
        Need(Format(V) = 'beta');
    end;
}
"##;

#[test]
fn only_a_run_whose_answer_differs_is_flagged() {
    let o = run(SOURCE, "HT Tests");
    check(
        &o,
        &[
            ("LabelReadAsText", PASS, false),
            ("LabelIsTextConstant", PASS, true),
            ("LabelIsNoText", PASS, true),
            ("ParenTextConstIntoField", PASS, false),
            ("BareTextConstFromHelper", PASS, true),
        ],
    );
}
