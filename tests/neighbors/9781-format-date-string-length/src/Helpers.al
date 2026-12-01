// Stand-ins for the corpus fixtures: Format with brackets around the text, and an observer that collects mismatches.
codeunit 50462 "NFD Fmt"
{
    procedure DateS(V: Date; L: Integer; S: Text): Text
    begin
        exit('[' + Format(V, L, S) + ']');
    end;

    procedure TimeS(V: Time; L: Integer; S: Text): Text
    begin
        exit('[' + Format(V, L, S) + ']');
    end;

    procedure DateTimeS(V: DateTime; L: Integer; S: Text): Text
    begin
        exit('[' + Format(V, L, S) + ']');
    end;
}

codeunit 50463 "NFD Observer"
{
    var
        Got: Dictionary of [Text, Text];
        Wrong: Text;

    procedure Observe(K: Text; V: Text)
    begin
        Got.Set(K, V);
    end;

    procedure Expect(K: Text; Want: Text)
    begin
        if Got.Get(K) <> Want then
            Wrong += StrSubstNo('%1: got %2, want %3; ', K, Got.Get(K), Want);
    end;

    procedure Verify()
    begin
        if Wrong <> '' then
            Error(Wrong);
    end;
}
