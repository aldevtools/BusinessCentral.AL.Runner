//! `Blob.Length` before CalcFields of a stored blob whose stored size is not pinned (al-runner issues 6896 and 11854): a comparison
//! with the literal 0 is answered from the stored content being non-empty; from the 29 series the number follows one rule, before it
//! the size is unknown and at least 7. An empty Blob and a field with `Compressed = false` have a known size on every version.

use al_builtins::native::Signal;
use al_builtins::value::Value;
use al_testkit::text;

const SRC: &str = r#"
table 69972 "BLS Plain" { fields { field(1; Id; Integer) { } field(2; Content; Blob) { Compressed = false; } } keys { key(PK; Id) { } } }
table 69970 "BLS Row" { fields { field(1; Id; Integer) { } field(2; Content; Blob) { } } keys { key(PK; Id) { } } }
codeunit 69971 C
{
    local procedure Store(Id: Integer; N: Integer)
    var Row: Record "BLS Row"; OutS: OutStream;
    begin
        Row.Id := Id;
        if N > 0 then begin
            Row.Content.CreateOutStream(OutS);
            OutS.WriteText(PadStr('', N, 'x'));
        end;
        Row.Insert();
    end;

    local procedure B(Value: Boolean): Text
    begin
        if Value then exit('1');
        exit('0');
    end;

    procedure PlainSize(N: Integer): Integer
    var Row: Record "BLS Plain"; Got: Record "BLS Plain"; OutS: OutStream;
    begin
        Row.Id := 1;
        Row.Content.CreateOutStream(OutS);
        OutS.WriteText(PadStr('', N, 'x'));
        Row.Insert();
        Got.Get(1);
        exit(Got.Content.Length);
    end;

    procedure PlainSizeThroughRecordRef(N: Integer): Integer
    var Row: Record "BLS Plain"; Got: Record "BLS Plain"; Back: Record "BLS Plain"; Ref: RecordRef;
    begin
        PlainSize(N);
        Got.Get(1);
        Ref.GetTable(Got);
        Ref.SetTable(Back);
        exit(Back.Content.Length);
    end;

    procedure EmptySizes(): Text
    var Row: Record "BLS Row"; Got: Record "BLS Row"; Plain: Record "BLS Plain"; NeverWritten: Integer; Cleared: Integer;
    begin
        Store(1, 0);
        Row.Get(1);
        NeverWritten := Row.Content.Length;
        Store(2, 1000);
        Row.Get(2);
        Clear(Row.Content);
        Row.Modify();
        Got.Get(2);
        Cleared := Got.Content.Length;
        Plain.Id := 1;
        Plain.Insert();
        Plain.Get(1);
        exit(Format(NeverWritten) + '/' + Format(Cleared) + '/' + Format(Plain.Content.Length));
    end;

    procedure AboveSix(): Boolean
    var Row: Record "BLS Row";
    begin
        Store(1, 1000);
        Row.Get(1);
        exit(Row.Content.Length > 6);
    end;

    procedure AboveSeven(): Boolean
    var Row: Record "BLS Row";
    begin
        Store(1, 1000);
        Row.Get(1);
        exit(Row.Content.Length > 7);
    end;

    procedure Comparisons(N: Integer): Text
    var Row: Record "BLS Row"; R: Text;
    begin
        Store(1, N);
        Row.Get(1);
        R := B(Row.Content.Length = 0) + B(Row.Content.Length <> 0) + B(Row.Content.Length > 0) + B(0 < Row.Content.Length);
        R += B(0 = Row.Content.Length) + B(0 > Row.Content.Length) + B(Row.Content.Length <= 0) + B(0 <= Row.Content.Length);
        R += B(Row.Content.Length >= 0) + B(0 <> Row.Content.Length) + B(Row.Content.Length < 0) + B(0 >= Row.Content.Length);
        if Row.Content.Length = 0 then R += 'z' else R += 'n';
        exit(R);
    end;

    procedure ComparisonsFindSet(N: Integer): Text
    var Row: Record "BLS Row";
    begin
        Store(1, N);
        Row.FindSet();
        exit(B(Row.Content.Length = 0) + B(Row.Content.Length > 0));
    end;

    procedure Shown(): Text
    var Row: Record "BLS Row";
    begin
        Store(1, 1000);
        Row.Get(1);
        exit(Format(Row.Content.Length));
    end;

    procedure Assigned(): Integer
    var Row: Record "BLS Row"; I: Integer;
    begin
        Store(1, 1000);
        Row.Get(1);
        I := Row.Content.Length;
        exit(I);
    end;

    procedure ComparedWithOne(): Boolean
    var Row: Record "BLS Row";
    begin
        Store(1, 1000);
        Row.Get(1);
        exit(Row.Content.Length = 1);
    end;

    procedure ComparedWithSixteen(): Boolean
    var Row: Record "BLS Row";
    begin
        Store(1, 1000);
        Row.Get(1);
        exit(Row.Content.Length = 16);
    end;

    procedure Arithmetic(): Boolean
    var Row: Record "BLS Row";
    begin
        Store(1, 1000);
        Row.Get(1);
        exit(Row.Content.Length - 0 = 0);
    end;

    procedure ComparedWithVariable(): Boolean
    var Row: Record "BLS Row"; Zero: Integer;
    begin
        Store(1, 1000);
        Row.Get(1);
        exit(Row.Content.Length = Zero);
    end;
}
"#;

fn run_n(routine: &str, n: i32) -> Result<Value, Signal> {
    al_testkit::run_with(SRC, "C", routine, vec![Value::Integer(n)]).map(|(v, _)| v)
}

fn run_on(bc: &str, routine: &str) -> Result<Value, Signal> {
    run_on_with(bc, routine, vec![])
}

fn run_on_with(bc: &str, routine: &str, args: Vec<Value>) -> Result<Value, Signal> {
    let target = al_version::Target::for_bc(al_version::BcVersion::parse(bc).unwrap());
    let lowered = al_testkit::compile(SRC);
    let engine = al_vm::Engine::with_target(lowered.program.clone(), al_testkit::blocked(&lowered), Some(target));
    let session = al_vm::Session::new(engine);
    let mut built = al_testkit::Built { lowered, session };
    let (object, index) = built.routine_in("C", routine);
    built.call(object, index, args).map(|(v, _)| v)
}

#[test]
fn comparisons_with_zero_of_an_unpinned_stored_size_are_answered() {
    // 600 bytes: not among the pinned stored sizes. Non-empty: = 0 No, <> 0 Yes, > 0 Yes, 0 < Yes, 0 = No, 0 > No, <= 0 No,
    // 0 <= Yes, >= 0 Yes, 0 <> Yes, < 0 No, 0 >= No, then the `if` form.
    assert_eq!(text(run_n("Comparisons", 600)), "011100011100n");
    assert_eq!(text(run_n("Comparisons", 1000)), "011100011100n");
    assert_eq!(text(run_n("ComparisonsFindSet", 4000)), "01");
}

#[test]
fn comparisons_with_zero_of_a_pinned_or_empty_blob_are_unchanged() {
    assert_eq!(text(run_n("Comparisons", 0)), "100010111001z");
    assert_eq!(text(run_n("Comparisons", 5)), "011100011100n");
}

#[test]
fn an_unpinned_stored_size_is_a_number_from_the_29_series() {
    // 1000 `x`: 16 (corpus PR 2813, Blob_LengthBeforeCalcFields_SameLetter1000_IsDeflatePlus4).
    assert_eq!(text(run_on("29.0", "Shown")), "16");
    assert_eq!(al_testkit::int(run_on("29.0", "Assigned")), 16);
    assert!(!al_testkit::boolean(run_on("29.0", "ComparedWithOne")));
    assert!(al_testkit::boolean(run_on("29.0", "ComparedWithSixteen")));
}

#[test]
fn an_unpinned_stored_size_is_at_least_seven_before_the_29_series() {
    for bc in ["27.5", "28.0"] {
        for routine in ["ComparedWithOne", "Arithmetic", "ComparedWithVariable"] {
            assert!(!al_testkit::boolean(run_on(bc, routine)), "{bc} {routine}");
        }
        // 7 is the size of one byte (corpus PR 2813, Blob_LengthBeforeCalcFields_Bytes1_IsDeflatePlus4).
        assert!(al_testkit::boolean(run_on(bc, "AboveSix")), "{bc}");
        for routine in ["ComparedWithSixteen", "AboveSeven"] {
            let refused = al_testkit::refusal(run_on(bc, routine));
            assert!(
                refused.contains("the stored size is not pinned"),
                "{bc} {routine}: {refused}"
            );
        }
    }
}

#[test]
fn an_empty_blob_is_zero_on_every_version() {
    // Never written and cleared: corpus:"LT BSS Probe"/StoredSize_EmptyAndCleared_Result.
    for bc in ["27.5", "28.0", "29.0"] {
        assert_eq!(text(run_on(bc, "EmptySizes")), "0/0/0", "{bc}");
    }
}

#[test]
fn a_field_without_compression_stores_the_content_size() {
    // corpus:"LT BSS Probe", the `U-` observations: the content size, for every size.
    for bc in ["27.5", "28.0", "29.0"] {
        for n in [1, 2, 5, 600, 1000, 4000, 100_000] {
            for routine in ["PlainSize", "PlainSizeThroughRecordRef"] {
                let size = run_on_with(bc, routine, vec![Value::Integer(n)]);
                assert_eq!(al_testkit::int(size), n, "{bc} {routine} {n}");
            }
        }
    }
}
