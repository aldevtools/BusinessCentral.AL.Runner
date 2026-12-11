namespace Nb.Other;

// No table Doc in this namespace and no using of Nb.Lib.
codeunit 50152 "No Twin Tests"
{
    Subtype = Test;

    [Test]
    procedure FieldOfResultWithoutTwin()
    var
        Maker: Codeunit Nb.Lib."Doc Maker";
    begin
        if Maker.Make()."Code" <> 'LIB' then
            Error('field: %1', Maker.Make()."Code");
    end;
}
