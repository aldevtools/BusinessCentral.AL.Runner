//! The text `GetLastErrorText` gives for an error whose text is not pinned (`native::unread_error_text`): code that only
//! holds it runs, every read refuses. The corpus shape: install-upgrade/IsInstallSession.al:165-176, a CompanyOpen
//! subscriber that keeps `'error: ' + CopyStr(GetLastErrorText(), 1, 120)` of a failed `RecordRef.Open` in a
//! SingleInstance codeunit; only IsInstallSessionTests reads it.

use al_testkit::outcomes_in;
use al_testrun::Outcome;

const SRC: &str = r#"
table 50990 "UE Row" { fields { field(1; Id; Integer) { } field(2; Name; Text[100]) { } } }

codeunit 50991 "UE Tests"
{
    Subtype = Test;
    var
        Kept: Text;
        KeptBounded: Text[250];
        KeptVariant: Variant;

    // A table that is in no app: the missing-object error, whose text ends with an emit version this run does not know.
    local procedure ReadIt(): Text
    begin
        ClearLastError();
        if not TryOpen() then
            exit('error: ' + CopyStr(GetLastErrorText(), 1, 120));
        exit('opened');
    end;

    [TryFunction]
    local procedure TryOpen()
    var
        RecRef: RecordRef;
    begin
        RecRef.Open(50999);
    end;

    [Test] procedure Held() var T: Text; begin T := ReadIt(); Kept := T; end;
    [Test] procedure HeldCopyEqualsItself() var T: Text; U: Text; begin T := ReadIt(); U := T; if T <> U then Error('differs'); end;
    [Test] procedure Compared() begin if ReadIt() = '' then; end;
    [Test] procedure TwoReadsCompared() begin if ReadIt() = ReadIt() then; end;
    [Test] procedure Messaged() begin Message(ReadIt()); end;
    [Test] procedure Raised() begin Error(ReadIt()); end;
    [Test] procedure Measured() begin if StrLen(ReadIt()) = 0 then; end;
    [Test] procedure Formatted() var T: Text; begin T := Format(ReadIt()); end;
    [Test] procedure Substituted() var T: Text; begin T := StrSubstNo('%1', ReadIt()); end;
    [Test] procedure IntoBoundedText() var T: Text[250]; begin T := ReadIt(); end;
    [Test] procedure IntoBoundedGlobal() begin KeptBounded := ReadIt(); end;
    [Test] procedure IntoVariantGlobal() begin KeptVariant := ReadIt(); end;
    [Test] procedure IntoField() var R: Record "UE Row"; begin R.Name := ReadIt(); end;
    [Test] procedure IntoVariant() var V: Variant; begin V := ReadIt(); end;
    [Test] procedure Appended() var B: TextBuilder; begin B.Append(ReadIt()); end;
    [Test] procedure DictionaryKey() var D: Dictionary of [Text, Integer]; begin D.Add(ReadIt(), 1); if D.Count() <> 1 then Error('count'); end;
    [Test] procedure DictionaryTwoKeys() var D: Dictionary of [Text, Integer]; begin D.Add(ReadIt(), 1); D.Add(ReadIt(), 2); end;
    [Test] procedure ListHeld() var L: List of [Text]; begin L.Add(ReadIt()); if L.Count() <> 1 then Error('count'); end;
    [Test] procedure ListSearched() var L: List of [Text]; begin L.Add(ReadIt()); if L.Contains('x') then; end;
    [Test] procedure JsonValue() var J: JsonObject; begin J.Add('k', ReadIt()); end;
}
"#;

const READ: &str = "GetLastErrorText of an error whose text is not pinned";

#[test]
fn an_unread_error_text_runs_while_held_and_refuses_every_read() {
    let got = outcomes_in(SRC, "UE Tests");
    assert_eq!(got.len(), 20, "{got:?}");
    for (name, o) in &got {
        match name.as_str() {
            // Held, also as a Dictionary key or a List element: nothing reads the text.
            "Held" | "HeldCopyEqualsItself" | "DictionaryKey" | "ListHeld" => {
                assert_eq!(*o, Outcome::Pass, "{name}: {got:?}")
            }
            _ => assert!(matches!(o, Outcome::NotRun(w) if w.contains(READ)), "{name}: {o:?}"),
        }
    }
}
