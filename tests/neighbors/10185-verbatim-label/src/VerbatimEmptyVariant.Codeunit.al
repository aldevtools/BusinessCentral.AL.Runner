// Neighbors of the empty Label or TextConst going into a Variant as a TextConstant (corpus PR 1892,
// VerbatimLiteralDeclarations.al:109 and :144: global `Label ''`, `Label @'', MaxLength = 5`, `TextConst ENU = ''` and
// `TextConst ENU = @''`, assigned to a local Variant in a [Test] procedure). Each test reports IsText through Error, so a
// shape that keeps main's answer shows no difference.
codeunit 50113 "Verbatim Empty Variant"
{
    Subtype = Test;

    var
        GEmptyVerbatim: Label @'';
        GEmptyPlainMax5: Label '', MaxLength = 5;
        GEmptyPlainMax6: Label '', MaxLength = 6;
        GEmptyVerbatimMax6: Label @'', MaxLength = 6;
        GEmptyLocked: Label '', Locked = true;
        GEmptyComment: Label '', Comment = 'c';
        GTcEmptyDeu: TextConst DEU = '';
        GTcEmptyTwo: TextConst DEU = '', ENU = '';

    // The other quote form of the measured `Label ''`: served by the assumption.
    [Test]
    procedure GlobalVerbatimEmptyNoMaxLength()
    var
        V: Variant;
    begin
        V := GEmptyVerbatim;
        Error('istext %1', V.IsText());
    end;

    // The other quote form of the measured `Label @'', MaxLength = 5`: served by the assumption.
    [Test]
    procedure GlobalPlainEmptyMaxLength5()
    var
        V: Variant;
    begin
        V := GEmptyPlainMax5;
        Error('istext %1', V.IsText());
    end;

    // MaxLength other than 5: not measured, keeps main.
    [Test]
    procedure GlobalPlainEmptyMaxLength6()
    var
        V: Variant;
    begin
        V := GEmptyPlainMax6;
        Error('istext %1', V.IsText());
    end;

    [Test]
    procedure GlobalVerbatimEmptyMaxLength6()
    var
        V: Variant;
    begin
        V := GEmptyVerbatimMax6;
        Error('istext %1', V.IsText());
    end;

    // Locked or Comment on an empty Label: not measured, keeps main.
    [Test]
    procedure GlobalEmptyLocked()
    var
        V: Variant;
    begin
        V := GEmptyLocked;
        Error('istext %1', V.IsText());
    end;

    [Test]
    procedure GlobalEmptyComment()
    var
        V: Variant;
    begin
        V := GEmptyComment;
        Error('istext %1', V.IsText());
    end;

    // A local empty Label: not measured, keeps main.
    [Test]
    procedure LocalEmptyLabel()
    var
        LEmpty: Label '';
        V: Variant;
    begin
        V := LEmpty;
        Error('istext %1', V.IsText());
    end;

    // A local empty TextConst: main refuses, head keeps the refusal.
    [Test]
    procedure LocalEmptyTextConst()
    var
        TcEmpty: TextConst ENU = '';
        V: Variant;
    begin
        V := TcEmpty;
        Error('istext %1', V.IsText());
    end;

    // An empty TextConst in another language or in two languages: not measured, keeps main's refusal.
    [Test]
    procedure GlobalEmptyTextConstDeu()
    var
        V: Variant;
    begin
        V := GTcEmptyDeu;
        Error('istext %1', V.IsText());
    end;

    [Test]
    procedure GlobalEmptyTextConstTwoLanguages()
    var
        V: Variant;
    begin
        V := GTcEmptyTwo;
        Error('istext %1', V.IsText());
    end;

    // The empty Label as an argument of a Variant parameter: not measured, keeps main.
    [Test]
    procedure EmptyLabelAsVariantArgument()
    begin
        ShowIsText(GEmptyPlainMax5);
    end;

    // The empty Label assigned to a Variant outside a [Test] procedure: not measured, keeps main.
    [Test]
    procedure EmptyLabelInHelper()
    begin
        Helper();
    end;

    local procedure ShowIsText(V: Variant)
    begin
        Error('istext %1', V.IsText());
    end;

    local procedure Helper()
    var
        V: Variant;
    begin
        V := GEmptyPlainMax5;
        Error('istext %1', V.IsText());
    end;
}
