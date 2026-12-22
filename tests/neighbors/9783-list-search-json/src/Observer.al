// Stand-in for the corpus observer: collects the values and the mismatches.
codeunit 50482 "NLJ Observer"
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
