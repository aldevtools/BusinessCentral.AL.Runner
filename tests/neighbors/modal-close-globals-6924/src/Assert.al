codeunit 50149 Assert
{
    procedure AreEqual(E: Variant; A: Variant; M: Text)
    begin
        if Format(E) <> Format(A) then
            Error('%1: %2 <> %3', M, E, A);
    end;
}
