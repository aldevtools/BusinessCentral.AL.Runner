//! An array of a report whose request page ran (al-vm `returned_array.rs`): the request page leaves a page state in the
//! report's `CurrPage`, which keeps the report alive past its frame. The element read refuses and names the report;
//! `CopyArray` keeps main's values. The holders without a handler: al-vm `tests/language/returned_array_owner.rs`.

const SRC: &str = r#"
codeunit 50102 "X Box" { var V: Text; procedure SetVal(T: Text) begin V := T; end; procedure GetVal(): Text begin exit(V); end; }
report 50100 "X Report" {
    ProcessingOnly = true;
    requestpage { layout { area(Content) { field(N; N) { ApplicationArea = All; } } } }
    var N: Integer; B: array[3] of Codeunit "X Box";
    procedure Seed() begin B[2].SetVal('b'); end;
    procedure Boxes(): array[3] of Codeunit "X Box" begin exit(B); end;
}
codeunit 50101 "X Request Tests" {
    Subtype = Test;
    [Test]
    [HandlerFunctions('Request')]
    procedure Read()
    begin
        Check(OfRequested()[2].GetVal());
    end;

    [Test]
    [HandlerFunctions('Request')]
    procedure Copied()
    var
        L: array[3] of Codeunit "X Box";
    begin
        CopyArray(L, OfRequested(), 1);
        Check(L[2].GetVal());
    end;

    local procedure OfRequested(): array[3] of Codeunit "X Box"
    var
        R: Report "X Report";
    begin
        R.Seed();
        R.RunRequestPage();
        exit(R.Boxes());
    end;

    local procedure Check(Got: Text)
    begin
        if Got <> 'b' then
            Error('got %1', Got);
    end;

    [RequestPageHandler]
    procedure Request(var R: TestRequestPage "X Report")
    begin
        R.OK().Invoke();
    end;
}
"#;

#[test]
fn an_array_of_a_report_after_its_request_page_refuses_the_element_read_only() {
    let outcomes = al_testkit::outcomes_in(SRC, "X Request Tests");
    let of = |name: &str| {
        let found = outcomes.iter().find(|(n, _)| n == name);
        format!("{:?}", found.expect(name).1)
    };
    assert!(
        of("Read").contains("whose holder is not served: report"),
        "{}",
        of("Read")
    );
    assert!(of("Copied").starts_with("Pass"), "{}", of("Copied"));
}
