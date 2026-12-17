namespace Nb.Other;

using Nb.Lib;

// The caller finds the same table by the name: no change.
codeunit 50153 "Using Tests"
{
    Subtype = Test;

    [Test]
    procedure FieldOfResultWithUsing()
    var
        Maker: Codeunit "Doc Maker";
    begin
        if Maker.Make()."Code" <> 'LIB' then
            Error('field: %1', Maker.Make()."Code");
    end;
}
