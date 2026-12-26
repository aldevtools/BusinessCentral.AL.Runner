//! `GetView(false)` of a Record or RecordRef writes a Boolean filter value as its number: `1(1)`, `1(0)`
//! (corpus:"LT FRM Scalar Tests"/Filter_Bool_View pins five forms for a RecordRef; the Record form and the further
//! forms: corpus PR 2583, RECFG1StaleReaders.Codeunit.al, measured on BC).

use al_builtins::assumptions::take_hits;
use al_testkit::text;

const SRC: &str = r#"
table 69740 "GVB Row" { fields { field(1; Id; Integer) { } field(2; B; Boolean) { } } keys { key(PK; Id) { } } }
codeunit 69741 C
{
    procedure Yes(): Text
    var R: Record "GVB Row";
    begin
        R.SetRange(B, true);
        exit(R.GetView(false));
    end;
    procedure NoRef(): Text
    var R: Record "GVB Row"; Ref: RecordRef;
    begin
        R.SetRange(B, false);
        Ref.GetTable(R);
        exit(Ref.GetView(false));
    end;
    procedure Forms(): Text
    var R: Record "GVB Row"; O: Text;
    begin
        R.SetFilter(B, '<>%1', true);
        O := R.GetView(false);
        R.SetFilter(B, '%1|%2', false, true);
        O += ';' + R.GetView(false);
        R.SetRange(B, false, true);
        O += ';' + R.GetView(false);
        R.SetFilter(B, '>%1', false);
        O += ';' + R.GetView(false);
        R.SetFilter(B, '<=%1', false);
        O += ';' + R.GetView(false);
        R.SetFilter(B, '<>%1&<>%2', false, true);
        O += ';' + R.GetView(false);
        R.SetFilter(B, '%1..', true);
        exit(O + ';' + R.GetView(false));
    end;
    procedure PinnedRef(): Text
    var Ref: RecordRef; O: Text; Form: Text;
    begin
        Ref.Open(Database::"GVB Row");
        foreach Form in 'false,<>false,>false,false..true,false|true'.Split(',') do begin
            Ref.Field(2).SetFilter(Form);
            O += ';' + Ref.GetView(false);
        end;
        exit(O);
    end;
    procedure OtherRef(): Text
    var Ref: RecordRef;
    begin
        Ref.Open(Database::"GVB Row");
        Ref.Field(2).SetFilter('<>false&<>true');
        exit(Ref.GetView(false));
    end;
    procedure ThreeValues(): Text
    var R: Record "GVB Row";
    begin
        R.SetFilter(B, 'true|false|true');
        exit(R.GetView(false));
    end;
    procedure Named(): Text
    var R: Record "GVB Row";
    begin
        R.SetRange(B, true);
        exit(R.GetView(true));
    end;
}
"#;

fn view(value: &str) -> String {
    format!("VERSION(1) SORTING(Field1) WHERE(Field2=1({value}))")
}

#[test]
fn a_boolean_value_is_its_number() {
    assert_eq!(text(al_testkit::run_in(SRC, "C", "Yes")), view("1"));
    assert_eq!(text(al_testkit::run_in(SRC, "C", "NoRef")), view("0"));
}

#[test]
fn only_the_number_form_is_flagged() {
    let flag = [al_builtins::assumptions::Assumption::RecordGetViewBooleanNumber];
    take_hits();
    for routine in ["Yes", "NoRef"] {
        text(al_testkit::run_in(SRC, "C", routine));
        assert_eq!(take_hits(), flag, "{routine}");
    }
    text(al_testkit::run_in(SRC, "C", "Named"));
    assert_eq!(take_hits(), []);
}

#[test]
fn the_pinned_forms_of_a_record_ref_are_not_flagged() {
    take_hits();
    let expected: String = ["0", "<>0", ">0", "0..1", "0|1"]
        .map(|v| format!(";{}", view(v)))
        .concat();
    assert_eq!(text(al_testkit::run_in(SRC, "C", "PinnedRef")), expected);
    assert_eq!(take_hits(), []);
}

#[test]
fn a_record_ref_form_that_only_the_measurement_has_is_flagged() {
    take_hits();
    assert_eq!(text(al_testkit::run_in(SRC, "C", "OtherRef")), view("<>0&<>1"));
    assert_eq!(
        take_hits(),
        [al_builtins::assumptions::Assumption::RecordGetViewBooleanNumber]
    );
}

#[test]
fn a_form_without_a_measurement_keeps_the_words() {
    take_hits();
    assert_eq!(
        text(al_testkit::run_in(SRC, "C", "ThreeValues")),
        view("true|false|true")
    );
    assert_eq!(take_hits(), []);
}

#[test]
fn every_measured_filter_form_writes_numbers() {
    let expected = ["<>1", "0|1", "0..1", ">0", "<=0", "<>0&<>1", "1.."]
        .map(view)
        .join(";");
    assert_eq!(text(al_testkit::run_in(SRC, "C", "Forms")), expected);
}

#[test]
fn the_named_form_keeps_the_words() {
    assert_eq!(
        text(al_testkit::run_in(SRC, "C", "Named")),
        "VERSION(1) SORTING(Id) WHERE(B=FILTER(true))"
    );
}
