// A control that passes on both binaries: on BC 27 the corpus harness refuses StartSession in a test, so every cell of
// Links.al fails on both and the two runs would not be compared.
codeunit 64213 "BGR Link Control"
{
    Subtype = Test;

    [Test]
    procedure Case()
    begin
    end;
}
