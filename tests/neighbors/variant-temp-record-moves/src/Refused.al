// Two measured shapes that the lowering refuses, on main too. The last codeunit of the app, so that no other test runs
// after a refused one.
codeunit 50149 "VBG Refused Tests"
{
    Subtype = Test;

    var
        Tools: Codeunit "VBG Tools";

    // BC: rows=3
    [Test]
    procedure B09_OtherExtensionGlobalRead()
    var
        TempLine: Record "VBG Line" temporary;
        Card: Page "VBG Card";
    begin
        Tools.Fill(TempLine, 3);
        Card.SetExt(TempLine);
        Error('rows=%1', Card.ReadOtherExtension());
    end;

    // BC: rec=1 X=0 V=0
    [Test]
    procedure T06_TernaryRecordParameterOverAssigned()
    var
        TempLine: Record "VBG Line" temporary;
        V: Variant;
    begin
        V := TempLine;
        Error('%1 V=%2', RecordParameterInTernary(V), Tools.Rows(V));
    end;

    local procedure RecordParameterInTernary(var TempLine: Record "VBG Line" temporary): Text
    var
        W: Variant;
        X: Variant;
    begin
        TempLine."Entry No." := 1;
        TempLine.Insert();
        W := 5;
        X := TempLine.IsTemporary() ? TempLine : W;
        exit(StrSubstNo('rec=%1 X=%2', TempLine.Count(), Tools.Rows(X)));
    end;
}
