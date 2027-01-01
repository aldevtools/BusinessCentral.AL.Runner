//! XmlNamespaceManager scopes, RemoveNamespace and LookupPrefix (corpus:"LT P104 NsManager").

use al_testkit::text;

const SRC: &str = r#"
codeunit 69799 C
{
    local procedure Lk(var M: XmlNamespaceManager; U: Text): Text
    var R: Text; F: Boolean;
    begin
        R := 'unset';
        F := M.LookupPrefix(U, R);
        exit(Format(F) + ':[' + R + '];');
    end;

    local procedure Has(var M: XmlNamespaceManager; P: Text): Text
    var U: Text; F: Boolean;
    begin
        F := M.LookupNamespace(P, U);
        exit(Format(M.HasNamespace(P)) + ':' + Format(F) + ':[' + U + '];');
    end;

    procedure Prefixes(): Text
    var M: XmlNamespaceManager; T: Text;
    begin
        T += Lk(M, 'urn:p');
        M.AddNamespace('p', 'urn:p');
        T += Lk(M, 'urn:p') + Lk(M, 'URN:P') + Lk(M, '') + Lk(M, 'http://www.w3.org/2000/xmlns/');
        M.AddNamespace('q', 'urn:p');
        T += Lk(M, 'urn:p');
        M.AddNamespace('r', '');
        T += Lk(M, '');
        M.AddNamespace('p', 'urn:other');
        T += Lk(M, 'urn:p') + Lk(M, 'urn:other');
        exit(T);
    end;

    procedure Scopes(): Text
    var M: XmlNamespaceManager; T: Text;
    begin
        M.PopScope();
        M.AddNamespace('p', 'urn:outer');
        M.PushScope();
        T += Has(M, 'p');
        M.AddNamespace('q', 'urn:inner');
        M.AddNamespace('p', 'urn:shadow');
        T += Has(M, 'p') + Lk(M, 'urn:outer') + Lk(M, 'urn:shadow');
        M.RemoveNamespace('q', 'urn:inner');
        T += Has(M, 'q');
        M.PopScope();
        T += Has(M, 'q') + Has(M, 'p') + Lk(M, 'urn:outer');
        M.RemoveNamespace('p', 'urn:wrong');
        M.RemoveNamespace('xml', 'http://www.w3.org/XML/1998/namespace');
        T += Has(M, 'p') + Has(M, 'xml');
        M.RemoveNamespace('p', 'urn:outer');
        T += Has(M, 'p') + Lk(M, 'urn:outer');
        exit(T);
    end;

    local procedure Xmlns(var M: XmlNamespaceManager): Text
    var U: Text; F: Boolean;
    begin
        F := M.LookupNamespace('xmlns', U);
        exit(Format(F) + ':[' + U + '];');
    end;

    procedure OwnXmlnsPopped(): Text
    var M: XmlNamespaceManager;
    begin
        M.PushScope();
        M.AddNamespace('xmlns', 'urn:own');
        M.PopScope();
        exit(Xmlns(M));
    end;

    procedure OwnXmlnsLostToTable(): Text
    var M: XmlNamespaceManager; Doc: XmlDocument;
    begin
        Doc := XmlDocument.Create();
        M.AddNamespace('xmlns', 'urn:own');
        M.NameTable(Doc.NameTable());
        exit(Xmlns(M));
    end;

    procedure OwnXmlnsCopied(): Text
    var M: XmlNamespaceManager; Other: XmlNamespaceManager;
    begin
        M.PushScope();
        M.AddNamespace('xmlns', 'urn:own');
        Other := M;
        M.PopScope();
        exit(Xmlns(Other));
    end;

    procedure OwnXmlnsCleared(): Text
    var M: XmlNamespaceManager;
    begin
        M.AddNamespace('xmlns', 'urn:own');
        Clear(M);
        exit(Xmlns(M));
    end;

    procedure OwnXmlnsOtherElement(): Text
    var A: array[2] of XmlNamespaceManager;
    begin
        A[1].AddNamespace('xmlns', 'urn:own');
        exit(Xmlns(A[2]));
    end;

    procedure OwnXmlnsElementHandedOn(): Text
    var A: array[2, 2] of XmlNamespaceManager; M: XmlNamespaceManager; L: List of [XmlNamespaceManager];
    begin
        M := A[1, 1];
        L.Add(A[1, 2]);
        A[2, 2].AddNamespace('xmlns', 'urn:own');
        M := A[1, 1];
        exit(Xmlns(M) + Xmlns(A[2, 1]) + ListedXmlns(L));
    end;

    local procedure ListedXmlns(L: List of [XmlNamespaceManager]): Text
    var M: XmlNamespaceManager;
    begin
        M := L.Get(1);
        exit(Xmlns(M));
    end;

    procedure ElementsOfTwoArrays(): Text
    var A: array[2] of XmlNamespaceManager; B: array[2] of XmlNamespaceManager;
    begin
        A[1].AddNamespace('xmlns', 'urn:own');
        B[1].AddNamespace('p', 'urn:p');
        exit(Xmlns(B[2]));
    end;
}
"#;

// BC gives the elements of an array one manager, so a declaration through one element counts for all of them, also for
// an element that was handed on. An array that never declared `xmlns` keeps the measured answer.
#[test]
fn a_declaration_of_xmlns_through_one_array_element_counts_for_all_of_them() {
    let got = ["OwnXmlnsOtherElement", "OwnXmlnsElementHandedOn", "ElementsOfTwoArrays"]
        .map(|routine| text(al_testkit::run_in(SRC, "C", routine)));
    assert_eq!(
        got,
        ["No:[];", "No:[];No:[];No:[];", "Yes:[http://www.w3.org/2000/xmlns/];"]
    );
}

// A manager that declared `xmlns` itself and lost the declaration is not measured: it keeps answering false, until
// `Clear` makes it a never-used one.
#[test]
fn a_manager_that_declared_xmlns_does_not_know_it_again_before_clear() {
    let got = [
        "OwnXmlnsPopped",
        "OwnXmlnsLostToTable",
        "OwnXmlnsCopied",
        "OwnXmlnsCleared",
    ]
    .map(|routine| text(al_testkit::run_in(SRC, "C", routine)));
    assert_eq!(
        got,
        ["No:[];", "No:[];", "No:[];", "Yes:[http://www.w3.org/2000/xmlns/];"]
    );
}

#[test]
fn lookup_prefix_gives_the_newest_prefix_still_standing_for_the_namespace() {
    assert_eq!(
        text(al_testkit::run_in(SRC, "C", "Prefixes")),
        "No:[unset];Yes:[p];No:[unset];Yes:[];Yes:[xmlns];Yes:[q];Yes:[r];Yes:[q];Yes:[p];"
    );
}

#[test]
fn scopes_shadow_and_pop_and_remove_works_on_the_current_scope() {
    assert_eq!(
        text(al_testkit::run_in(SRC, "C", "Scopes")),
        "No:Yes:[urn:outer];Yes:Yes:[urn:shadow];No:[unset];Yes:[p];No:No:[];No:No:[];Yes:Yes:[urn:outer];Yes:[p];\
         Yes:Yes:[urn:outer];No:Yes:[http://www.w3.org/XML/1998/namespace];No:No:[];No:[unset];"
    );
}
