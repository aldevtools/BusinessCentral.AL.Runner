// The scans of production code stop at the first `#[cfg(test)]` of a file; a test module in a file of its own starts with one.
#[cfg(test)]
use super::*;
use crate::workspace::AppSource;

// AL0192, AL0130 for Clear, AL0133 for XmlDocument.ReadFrom and a codeunit to a `var Interface`, and AL0371: the
// outside repros of al-runner issues 9585, 9586 and 9520 and the shape of must-not-compile 3833, each beside the
// neighbor shapes that keep compiling. The pinned shapes are the must-not-compile cases 1601, 2628, 2640, 2718, 1444.

fn diags(files: &[&str]) -> Vec<String> {
    let w = Workspace::load(
        vec![AppSource {
            id: "a".into(),
            name: "a".into(),
            dependencies: vec![],
            files: files
                .iter()
                .enumerate()
                .map(|(i, s)| (format!("f{i}.al"), s.to_string()))
                .collect(),
        }],
        &Default::default(),
    );
    assert!(w.diagnostics.is_empty(), "load diagnostics: {:?}", w.diagnostics);
    let m = crate::members::build(&w);
    check(&w, &m, &Catalog::load())
        .diagnostics
        .iter()
        .map(|d| format!("{} {}", d.code, d.message))
        .collect()
}

fn cu(body: &str) -> String {
    format!("codeunit 50100 C {{ {body} }}")
}

const NONE: &[&str] = &[];

#[test]
fn keyref_fieldcount_as_a_statement_is_al0192_issue_9585_repro() {
    let src = "codeunit 50500 \"Sample KeyRef FieldCount\" { Subtype = Test; \
        [Test] procedure FieldCountAsStatement() var KR: KeyRef; begin KR.FieldCount(); end; \
        [Test] procedure FieldCountUsed() var KR: KeyRef; N: Integer; begin asserterror N := KR.FieldCount(); end; }";
    assert_eq!(
        diags(&[src]),
        ["AL0192 The return value must be used for the method 'FieldCount'"]
    );
}

#[test]
fn keyref_fieldcount_neighbors_keep_compiling() {
    // A parameter and a global KeyRef, and the call without parentheses: not measured.
    // A statement under `asserterror` or a bare `then`: not measured.
    let src = cu(
        "var G: KeyRef; procedure P(KR: KeyRef) var L: KeyRef; begin KR.FieldCount(); G.FieldCount(); L.FieldCount; \
         asserterror L.FieldCount(); if true then L.FieldCount(); end;",
    );
    assert_eq!(diags(&[&src]), NONE);
}

#[test]
fn testpage_methods_beside_ok_and_cancel_keep_compiling() {
    // 1601 pins OK and Cancel on a local TestPage; Edit and View (also a TestAction) and a TestPage parameter are not
    // measured.
    let page = "table 50101 T { fields { field(1; Id; Integer) { } } } page 50101 P { SourceTable = T; }";
    let src = cu(
        "procedure P(var Pp: TestPage P) var Pg: TestPage P; begin Pg.OpenView(); Pg.Edit(); Pg.View(); Pp.OK(); Pp.Cancel(); end;",
    );
    assert_eq!(diags(&[page, &src]), NONE);
    let src = cu("procedure P() var Pg: TestPage P; begin Pg.OpenView(); Pg.OK(); Pg.Cancel(); end;");
    assert_eq!(
        diags(&[page, &src]),
        [
            "AL0192 The return value must be used for the method 'OK'",
            "AL0192 The return value must be used for the method 'Cancel'"
        ]
    );
}

#[test]
fn clear_neighbors_keep_compiling() {
    // 2628 pins a global Label and TextConst, an Integer literal, an own procedure's result and `I + 1`. A local Label, a
    // text literal, a builtin's result, another operator and a variable are not measured, or compile.
    let src = cu(
        "procedure P() var L: Label 'x'; I: Integer; T: Text; begin Clear(L); Clear('abc'); Clear(StrLen(T)); \
         Clear(I - 1); Clear(I * 2); Clear(1 + I); Clear(I); Clear(T); end;",
    );
    assert_eq!(diags(&[&src]), NONE);
}

#[test]
fn clear_of_a_constant_or_expression_is_al0130() {
    let src = cu(
        "var Lbl: Label 'abc'; TCo: TextConst ENU = 'x'; procedure P() var I: Integer; begin Clear(Lbl); Clear(TCo); \
         Clear(5); Clear(F()); Clear(I + 1); end; procedure F(): Integer begin end;",
    );
    let one = "AL0130 A 'var' argument must be an assignable variable (field, variable, or parameter), not a constant or expression.";
    assert_eq!(diags(&[&src]), [one; 5]);
}

#[test]
fn clear_of_a_procedure_result_of_an_unmeasured_type_keeps_compiling() {
    // 2628:21 measures an own procedure returning Integer, 2640:18 another codeunit's procedure returning
    // array[2] of Guid. Every other return type, and each type on the other call form, is not measured.
    let src = "table 50110 T { fields { field(1; F; Integer) { } } } \
        interface I { procedure M(); } \
        codeunit 50111 Prov { procedure GetInt(): Integer begin end; procedure GetText(): Text begin end; } \
        codeunit 50100 C { procedure GetRec(): Record T begin end; procedure GetText(): Text begin end; \
        procedure GetCu(): Codeunit Prov begin end; procedure GetIface(): Interface I begin end; \
        procedure GetDec(): Decimal begin end; procedure GetGuids(): array[2] of Guid begin end; \
        procedure P() var Pv: Codeunit Prov; begin Clear(GetRec()); Clear(GetText()); Clear(GetCu()); Clear(GetIface()); \
        Clear(GetDec()); Clear(GetGuids()); Clear(Pv.GetInt()); Clear(Pv.GetText()); end; }";
    let got = diags(&[src]);
    assert!(!got.iter().any(|d| d.starts_with("AL0130")), "{got:?}");
}

#[test]
fn xmldocument_readfrom_an_outstream_is_al0133_issue_9586_repro() {
    let src = "codeunit 50501 \"Sample Xml ReadFrom OutStream\" { Subtype = Test; \
        [Test] procedure ReadFromOutStream() var OutS: OutStream; XD: XmlDocument; B: Boolean; begin B := XmlDocument.ReadFrom(OutS, XD); end; }";
    assert_eq!(
        diags(&[src]),
        ["AL0133 Argument 1: cannot convert from 'OutStream' to 'Text'"]
    );
}

#[test]
fn xmldocument_readfrom_neighbors_keep_compiling() {
    // The InStream control; the call as a statement, with XmlReadOptions, and an OutStream parameter: not measured.
    let src = cu(
        "procedure P(PO: OutStream) var InS: InStream; OutS: OutStream; XD: XmlDocument; O: XmlReadOptions; B: Boolean; begin \
         B := XmlDocument.ReadFrom(InS, XD); XmlDocument.ReadFrom(OutS, XD); B := XmlDocument.ReadFrom(OutS, O, XD); \
         B := XmlDocument.ReadFrom(PO, XD); B := XD.ReadFrom(OutS, XD); end;",
    );
    let got = diags(&[&src]);
    assert!(!got.iter().any(|d| d.starts_with("AL0133")), "{got:?}");
}

/// AL0133 for the dimension of `ArrayLen` only in the shapes must-not-compile 3961 measures: a local Boolean variable, `true`
/// and `'a'`. `false`, `''` and `'ab'` are not measured and keep compiling.
#[test]
fn arraylen_dimension_is_al0133_only_for_the_measured_boolean_and_text() {
    let one = |dim: &str| {
        diags(&[&cu(&format!(
            "procedure P() var A: array[3, 4] of Integer; B: Boolean; N: Integer; begin B := true; N := ArrayLen(A, {dim}); end;"
        ))])
    };
    assert_eq!(
        one("B"),
        ["AL0133 Argument 2: cannot convert from 'Boolean' to 'Integer'"]
    );
    assert_eq!(
        one("true"),
        ["AL0133 Argument 2: cannot convert from 'Boolean' to 'Integer'"]
    );
    assert_eq!(
        one("'a'"),
        ["AL0133 Argument 2: cannot convert from 'Text' to 'Integer'"]
    );
    for neighbor in ["false", "''", "'ab'", "2"] {
        let got = one(neighbor);
        assert!(!got.iter().any(|d| d.starts_with("AL0133")), "{neighbor}: {got:?}");
    }
}

const IFACE: &str = "interface \"MNC I3833\" { procedure Calc(): Integer; } \
    codeunit 50171 \"MNC C3833\" implements \"MNC I3833\" { procedure Calc(): Integer begin exit(1); end; } \
    codeunit 50173 \"Other\" { procedure Calc(): Integer begin exit(1); end; }";

#[test]
fn a_codeunit_to_a_var_interface_parameter_is_al0133() {
    let src = "codeunit 50172 \"MNC D3833\" { procedure Take(var I: Interface \"MNC I3833\") begin end; \
        procedure Run1() var C: Codeunit \"MNC C3833\"; begin Take(C); end; }";
    assert_eq!(
        diags(&[IFACE, src]),
        ["AL0133 Argument 1: cannot convert from 'Codeunit \"MNC C3833\"' to 'var Interface \"MNC I3833\"'"]
    );
}

#[test]
fn codeunit_to_interface_neighbors_keep_main() {
    // By value compiles; a global codeunit variable and a codeunit parameter are not measured.
    let src = "codeunit 50172 \"MNC D3833\" { var G: Codeunit \"MNC C3833\"; procedure Take(var I: Interface \"MNC I3833\") begin end; \
        procedure ByValue(I: Interface \"MNC I3833\") begin end; \
        procedure Run1(Pc: Codeunit \"MNC C3833\") var C: Codeunit \"MNC C3833\"; D: Codeunit \"MNC D3833\"; begin ByValue(C); Take(G); Take(Pc); D.Take(C); end; }";
    assert_eq!(diags(&[IFACE, src]), NONE);
}

#[test]
fn a_decimal_literal_product_past_the_range_is_al0371_issue_9520_repro() {
    let src = "codeunit 50200 \"Sample Literal Overflow\" { Subtype = Test; \
        [Test] procedure LiteralTimesTen() var D: Decimal; begin D := 79228162514264337593543950335.0 * 10; Error('reached: %1', D); end; }";
    assert_eq!(diags(&[src]), ["AL0371 The operation overflows at compile time."]);
}

#[test]
fn literal_products_that_stay_in_range_or_are_not_measured_keep_compiling() {
    // Corpus pull request 1669 compiles MAX * 1, MAX + 0 and -MAX * 1. An Integer product that fits, an Integer product
    // into an Integer or a Decimal, and a BigInteger product are not measured or compile.
    let src = cu(
        "procedure P() var D: Decimal; B: BigInteger; I: Integer; begin D := 79228162514264337593543950335.0 * 1; \
         D := 79228162514264337593543950335.0 + 0; D := -79228162514264337593543950335.0 * 1; B := 30 * 24 * 60 * 60; \
         D := 30 * 24 * 60 * 60 * 1000; B := 30L * 24 * 60 * 60 * 1000; end;",
    );
    assert_eq!(diags(&[&src]), NONE);
}

#[test]
fn an_integer_literal_product_into_a_biginteger_is_al0371() {
    let src = cu(
        "procedure P(): BigInteger var bigInt: BigInteger; begin bigInt := 30 * 24 * 60 * 60 * 1000; exit(bigInt); end;",
    );
    assert_eq!(diags(&[&src]), ["AL0371 The operation overflows at compile time."]);
}

#[test]
fn clear_of_a_procedure_result_in_unmeasured_call_forms_keeps_compiling() {
    // 2628:21 measures a bare call of the enclosing codeunit's own procedure from a procedure, with no `with`; 2640:18 a
    // call on a local variable of another codeunit. A `with` around the call, `this.`, a codeunit parameter, a page
    // variable, a page or table procedure and a codeunit trigger are not measured.
    let src = "table 50110 T { fields { field(1; F; Integer) { } } procedure TInt(): Integer begin end; \
        procedure Own(): Integer begin end; procedure P() begin Clear(Own()); end; } \
        page 50112 Pg { SourceTable = T; procedure PgGuids(): array[2] of Guid begin end; \
        procedure PgInt(): Integer begin end; procedure P() begin Clear(PgInt()); end; } \
        codeunit 50111 Prov { procedure GetGuids(): array[2] of Guid begin end; } \
        codeunit 50100 C { procedure GetGuids(): array[2] of Guid begin end; procedure GetInt(): Integer begin end; \
        trigger OnRun() begin Clear(GetInt()); end; \
        procedure P(Pp: Codeunit Prov) var R: Record T; Page1: Page Pg; begin with R do Clear(TInt()); \
        with R do Clear(GetInt()); Clear(this.GetGuids()); Clear(this.GetInt()); Clear(Pp.GetGuids()); \
        Clear(Page1.PgGuids()); end; }";
    let got = diags(&[src]);
    assert!(!got.iter().any(|d| d.starts_with("AL0130")), "{got:?}");
}

#[test]
fn a_codeunit_to_a_var_interface_parameter_in_unmeasured_call_forms_keeps_compiling() {
    // 3833:26 measures a bare call, from a procedure, of the enclosing codeunit's own procedure with one parameter, with
    // no `with`. A `with` around the call, a table or page procedure, a codeunit trigger and a second parameter are not
    // measured.
    let src = "table 50110 T { fields { field(1; F; Integer) { } } \
        procedure Take(var I: Interface \"MNC I3833\") begin end; \
        procedure P() var C: Codeunit \"MNC C3833\"; begin Take(C); end; } \
        page 50112 Pg { SourceTable = T; procedure TakeP(var I: Interface \"MNC I3833\") begin end; \
        procedure P() var C: Codeunit \"MNC C3833\"; begin TakeP(C); end; } \
        codeunit 50172 \"MNC D3833\" { procedure Take(var I: Interface \"MNC I3833\") begin end; \
        procedure Take2(N: Integer; var I: Interface \"MNC I3833\") begin end; \
        trigger OnRun() var C: Codeunit \"MNC C3833\"; begin Take(C); end; \
        procedure Run1() var C: Codeunit \"MNC C3833\"; R: Record T; begin with R do Take(C); Take2(1, C); end; }";
    let got = diags(&[IFACE, src]);
    assert!(!got.iter().any(|d| d.starts_with("AL0133")), "{got:?}");
}

#[test]
fn clear_of_another_codeunits_array_result_on_a_local_variable_is_al0130() {
    // The shape of must-not-compile 2640.
    let src = "codeunit 52640 \"MNC Y66 Array Provider\" { procedure Get(): array[2] of Guid begin end; } \
        codeunit 52641 \"MNC Y66 Clear Array Result\" { procedure P() var Provider: Codeunit \"MNC Y66 Array Provider\"; \
        begin Clear(Provider.Get()); end; }";
    let one = "AL0130 A 'var' argument must be an assignable variable (field, variable, or parameter), not a constant or expression.";
    assert_eq!(diags(&[src]), [one]);
}
