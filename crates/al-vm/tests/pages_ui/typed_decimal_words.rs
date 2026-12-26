//! `SetValue` of a text that a number control refuses, under the languages whose platform words are measured, and the empty text in
//! a Variant (corpus-pr2842:"TP Typed Number Shapes"/Words_1036, Words_1030, Words_1031, Words_1043, NoRow_Variant).

use al_testkit::{run_in, text};

const SRC: &str = r#"
table 50100 "Words Row"
{
    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Two; Decimal) { DecimalPlaces = 2 : 2; }
        field(3; Whole; Integer) { }
        field(4; Big; BigInteger) { }
        field(5; Bound; Integer) { MinValue = 1; MaxValue = 10; }
        field(6; BigBound; BigInteger) { MaxValue = 10; }
        field(7; DecBound; Decimal) { MaxValue = 10; }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}
page 50100 "Words Card"
{
    PageType = Card;
    SourceTable = "Words Row";
    layout
    {
        area(Content)
        {
            field(T02; Rec.Two) { }
            field(Whole; Rec.Whole) { }
            field(Big; Rec.Big) { }
            field(Bound; Rec.Bound) { }
            field(BigBound; Rec.BigBound) { }
            field(VInt; VInt) { }
            field(DecBound; Rec.DecBound) { }
            field(VDec; VDec) { }
        }
    }
    var
        VInt: Integer;
        VDec: Decimal;
}
codeunit 50100 T
{
    local procedure Typed(Language: Integer; Which: Integer; Entry: Text; InVariant: Boolean; WithRow: Boolean): Text
    var
        Row: Record "Words Row";
        P: TestPage "Words Card";
        V: Variant;
    begin
        GlobalLanguage(Language);
        V := Entry;
        if WithRow then begin
            Row.Insert();
            P.OpenEdit();
            P.GoToRecord(Row);
        end else
            P.OpenView();
        case true of
            (Which = 1) and InVariant: asserterror P.T02.SetValue(V);
            Which = 1: asserterror P.T02.SetValue(Entry);
            (Which = 2) and InVariant: asserterror P.Whole.SetValue(V);
            Which = 2: asserterror P.Whole.SetValue(Entry);
            (Which = 3) and InVariant: asserterror P.Big.SetValue(V);
            Which = 3: asserterror P.Big.SetValue(Entry);
            Which = 4: asserterror P.Bound.SetValue(Entry);
            Which = 5: asserterror P.BigBound.SetValue(Entry);
            (Which = 6) and InVariant: asserterror P.VInt.SetValue(V);
            Which = 7: asserterror P.DecBound.SetValue(Entry);
            Which = 8: asserterror P.VDec.SetValue(Entry);
        end;
        exit(GetLastErrorText());
    end;

    procedure Places1036(): Text
    begin
        exit(Typed(1036, 1, '1.234', false, true));
    end;

    procedure NotAPart1036(): Text
    begin
        exit(Typed(1036, 1, 'abc', false, true));
    end;

    procedure NoValue1036(): Text
    begin
        exit(Typed(1036, 1, '5*', false, true));
    end;

    procedure Zero1036(): Text
    begin
        exit(Typed(1036, 1, '1/0', false, true));
    end;

    procedure Missing1036(): Text
    begin
        exit(Typed(1036, 1, '(1+2', false, true));
    end;

    procedure Opened1036(): Text
    begin
        exit(Typed(1036, 1, '1+2)', false, true));
    end;

    procedure Whole1036(): Text
    begin
        exit(Typed(1036, 2, '1.5', false, true));
    end;

    procedure BigText1036(): Text
    begin
        exit(Typed(1036, 3, 'abc', false, true));
    end;

    procedure Variant1036(): Text
    begin
        exit(Typed(1036, 2, 'abc', true, true));
    end;

    procedure Bound1036(): Text
    begin
        exit(Typed(1036, 4, '20', false, true));
    end;

    procedure Places1030(): Text
    begin
        exit(Typed(1030, 1, '1.234', false, true));
    end;

    procedure NotAPart1030(): Text
    begin
        exit(Typed(1030, 1, 'abc', false, true));
    end;

    procedure NoValue1030(): Text
    begin
        exit(Typed(1030, 1, '5*', false, true));
    end;

    procedure Zero1030(): Text
    begin
        exit(Typed(1030, 1, '1/0', false, true));
    end;

    procedure Missing1030(): Text
    begin
        exit(Typed(1030, 1, '(1+2', false, true));
    end;

    procedure Opened1030(): Text
    begin
        exit(Typed(1030, 1, '1+2)', false, true));
    end;

    procedure Whole1030(): Text
    begin
        exit(Typed(1030, 2, '1.5', false, true));
    end;

    procedure BigText1030(): Text
    begin
        exit(Typed(1030, 3, 'abc', false, true));
    end;

    procedure Variant1030(): Text
    begin
        exit(Typed(1030, 2, 'abc', true, true));
    end;

    procedure Bound1030(): Text
    begin
        exit(Typed(1030, 4, '20', false, true));
    end;

    procedure Bound1031(): Text
    begin
        exit(Typed(1031, 4, '20', false, true));
    end;

    procedure Bound1043(): Text
    begin
        exit(Typed(1043, 4, '20', false, true));
    end;

    procedure EmptyInt(): Text
    begin
        exit(Typed(1033, 2, '', true, true));
    end;

    procedure EmptyIntNoRow(): Text
    begin
        exit(Typed(1033, 2, '', true, false));
    end;

    procedure EmptyBig(): Text
    begin
        exit(Typed(1033, 3, '', true, true));
    end;

    procedure EmptyBigNoRow(): Text
    begin
        exit(Typed(1033, 3, '', true, false));
    end;

    procedure EmptyVar(): Text
    begin
        exit(Typed(1033, 6, '', true, true));
    end;

    procedure EmptyVarNoRow(): Text
    begin
        exit(Typed(1033, 6, '', true, false));
    end;

    procedure EmptyDec(): Text
    begin
        exit(Typed(1033, 1, '', true, true));
    end;

    procedure EmptyDecNoRow(): Text
    begin
        exit(Typed(1033, 1, '', true, false));
    end;

    procedure PageVariable1040(): Text
    begin
        exit(Typed(1040, 8, '(1+2', false, true));
    end;

    procedure DecimalBound1040(): Text
    begin
        exit(Typed(1040, 7, '99', false, true));
    end;

    procedure DecimalBoundZeros(): Text
    begin
        exit(Typed(1033, 7, '99.50', false, true));
    end;
}
"#;

fn read(name: &str) -> String {
    text(run_in(SRC, "T", name))
}

/// The frame, the hint and the reason under 1036; the bound sentence stays English.
#[test]
fn the_words_of_1036() {
    assert_eq!(
        read("Places1036"),
        "Erreur de validation pour le champ\u{a0}: T02, Message = «\u{a0}Your entry of '1.234' is not an acceptable value for 'Two'. Le champ peut contenir au maximum 2 décimales. (Sélectionnez Actualiser pour annuler les erreurs)\u{a0}»"
    );
    assert_eq!(
        read("NotAPart1036"),
        "Erreur de validation pour le champ\u{a0}: T02, Message = «\u{a0}Your entry of 'abc' is not an acceptable value for 'Two'. 'abc' ne fait pas partie d'une expression décimale valide. (Sélectionnez Actualiser pour annuler les erreurs)\u{a0}»"
    );
    assert_eq!(
        read("NoValue1036"),
        "Erreur de validation pour le champ\u{a0}: T02, Message = «\u{a0}Your entry of '5*' is not an acceptable value for 'Two'. La valeur est manquante après *. (Sélectionnez Actualiser pour annuler les erreurs)\u{a0}»"
    );
    assert_eq!(
        read("Zero1036"),
        "Erreur de validation pour le champ\u{a0}: T02, Message = «\u{a0}Your entry of '1/0' is not an acceptable value for 'Two'. Vous ne pouvez pas utiliser une expression qui permet de diviser par zéro. (Sélectionnez Actualiser pour annuler les erreurs)\u{a0}»"
    );
    assert_eq!(
        read("Missing1036"),
        "Erreur de validation pour le champ\u{a0}: T02, Message = «\u{a0}Your entry of '(1+2' is not an acceptable value for 'Two'. Un caractère est manquant à la fin de l'expression. (Sélectionnez Actualiser pour annuler les erreurs)\u{a0}»"
    );
    assert_eq!(
        read("Opened1036"),
        "Erreur de validation pour le champ\u{a0}: T02, Message = «\u{a0}Your entry of '1+2)' is not an acceptable value for 'Two'. Aucune parenthèse ouvrante correspondant à la parenthèse fermante. (Sélectionnez Actualiser pour annuler les erreurs)\u{a0}»"
    );
    assert_eq!(
        read("Whole1036"),
        "Erreur de validation pour le champ\u{a0}: Whole, Message = «\u{a0}Your entry of '1.5' is not an acceptable value for 'Whole'. La valeur «\u{a0}1.5\u{a0}» ne peut pas être évaluée en type Integer. (Sélectionnez Actualiser pour annuler les erreurs)\u{a0}»"
    );
    assert_eq!(
        read("BigText1036"),
        "Erreur de validation pour le champ\u{a0}: Big, Message = «\u{a0}Your entry of 'abc' is not an acceptable value for 'Big'. La valeur «\u{a0}abc\u{a0}» ne peut pas être évaluée en type BigInteger. (Sélectionnez Actualiser pour annuler les erreurs)\u{a0}»"
    );
    assert_eq!(
        read("Variant1036"),
        "La valeur «\u{a0}abc\u{a0}» ne peut pas être évaluée en type Integer."
    );
    assert_eq!(
        read("Bound1036"),
        "Erreur de validation pour le champ\u{a0}: Bound, Message = «\u{a0}The value must be less than or equal to 10. Value: 20. (Sélectionnez Actualiser pour annuler les erreurs)\u{a0}»"
    );
}

/// The frame, the hint and the reason under 1030; the bound sentence stays English.
#[test]
fn the_words_of_1030() {
    assert_eq!(
        read("Places1030"),
        "Valideringsfejl for felt: T02, Meddelelse = 'Your entry of '1.234' is not an acceptable value for 'Two'. Feltet kan maksimalt have 2 decimaler. (Vælg Opdater for at afvise fejl)'"
    );
    assert_eq!(
        read("NotAPart1030"),
        "Valideringsfejl for felt: T02, Meddelelse = 'Your entry of 'abc' is not an acceptable value for 'Two'. 'abc' er ikke en del af et gyldigt decimaludtryk. (Vælg Opdater for at afvise fejl)'"
    );
    assert_eq!(
        read("NoValue1030"),
        "Valideringsfejl for felt: T02, Meddelelse = 'Your entry of '5*' is not an acceptable value for 'Two'. Der mangler en værdi efter *. (Vælg Opdater for at afvise fejl)'"
    );
    assert_eq!(
        read("Zero1030"),
        "Valideringsfejl for felt: T02, Meddelelse = 'Your entry of '1/0' is not an acceptable value for 'Two'. Du kan ikke bruge et udtryk, hvor der divideres med nul. (Vælg Opdater for at afvise fejl)'"
    );
    assert_eq!(
        read("Missing1030"),
        "Valideringsfejl for felt: T02, Meddelelse = 'Your entry of '(1+2' is not an acceptable value for 'Two'. Der mangler et tegn til sidst i udtrykket. (Vælg Opdater for at afvise fejl)'"
    );
    assert_eq!(
        read("Opened1030"),
        "Valideringsfejl for felt: T02, Meddelelse = 'Your entry of '1+2)' is not an acceptable value for 'Two'. Der er ingen startparenteser, der matcher slutparenteserne. (Vælg Opdater for at afvise fejl)'"
    );
    assert_eq!(
        read("Whole1030"),
        "Valideringsfejl for felt: Whole, Meddelelse = 'Your entry of '1.5' is not an acceptable value for 'Whole'. Værdien \"1.5\" kan ikke evalueres til typen Integer. (Vælg Opdater for at afvise fejl)'"
    );
    assert_eq!(
        read("BigText1030"),
        "Valideringsfejl for felt: Big, Meddelelse = 'Your entry of 'abc' is not an acceptable value for 'Big'. Værdien \"abc\" kan ikke evalueres til typen BigInteger. (Vælg Opdater for at afvise fejl)'"
    );
    assert_eq!(
        read("Variant1030"),
        "Værdien \"abc\" kan ikke evalueres til typen Integer."
    );
    assert_eq!(
        read("Bound1030"),
        "Valideringsfejl for felt: Bound, Meddelelse = 'The value must be less than or equal to 10. Value: 20. (Vælg Opdater for at afvise fejl)'"
    );
}

/// German and Dutch translate the frame and the hint of a bound.
#[test]
fn a_bound_has_a_translated_frame_and_hint() {
    assert_eq!(
        read("Bound1031"),
        "Überprüfungsfehler für das Feld 'Bound'. Fehlermeldung: The value must be less than or equal to 10. Value: 20. (Wählen Sie 'Aktualisieren' aus, um Fehler zu verwerfen.)"
    );
    assert_eq!(
        read("Bound1043"),
        "Validatiefout voor veld: Bound, bericht = 'The value must be less than or equal to 10. Value: 20. (Selecteer Vernieuwen om fouten te verwijderen)'"
    );
}

/// With a row and without one (NoRow_Variant).
#[test]
fn the_empty_text_in_a_variant_is_no_number() {
    assert_eq!(read("EmptyInt"), "The value \"\" can't be evaluated into type Integer.");
    assert_eq!(
        read("EmptyIntNoRow"),
        "The value \"\" can't be evaluated into type Integer."
    );
    assert_eq!(
        read("EmptyBig"),
        "The value \"\" can't be evaluated into type BigInteger."
    );
    assert_eq!(
        read("EmptyBigNoRow"),
        "The value \"\" can't be evaluated into type BigInteger."
    );
    assert_eq!(read("EmptyVar"), "The value \"\" can't be evaluated into type Integer.");
    assert_eq!(
        read("EmptyVarNoRow"),
        "The value \"\" can't be evaluated into type Integer."
    );
    assert_eq!(read("EmptyDec"), "The value \"\" can't be evaluated into type Decimal.");
    assert_eq!(
        read("EmptyDecNoRow"),
        "The value \"\" can't be evaluated into type Decimal."
    );
}

/// Italian is not measured: the page variable gives no reason and the bound keeps two places, as before the assumption.
#[test]
fn a_language_that_is_not_measured_reads_as_before() {
    let variable = read("PageVariable1040");
    assert!(!variable.contains("expression"), "{variable}");
    let bound = read("DecimalBound1040");
    assert!(bound.contains("Value: 99.00."), "{bound}");
}

/// The bound names the number with the zeros it was typed with
/// (corpus-pr2842:"TP Typed Number Forms"/Typed_BoundText1).
#[test]
fn a_bound_keeps_the_typed_zeros() {
    let bound = read("DecimalBoundZeros");
    assert!(bound.contains("Value: 99.50."), "{bound}");
}
