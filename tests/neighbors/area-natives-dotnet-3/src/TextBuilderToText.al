codeunit 51304 "NB ToText Tests"
{
    Subtype = Test;

    // The reporter's calls of al-runner issue 8202 (measured on BC 28.4), one test each.
    [Test]
    procedure Reporter_CountPastEnd()
    begin
        ExpectRange('abcdef', 2, 9, 'bcdef');
    end;

    [Test]
    procedure Reporter_NegativeStart()
    begin
        ExpectRange('abcdef', -1, 1, 'a');
    end;

    // A start three past the end: no corpus cell; the read stays refused, as on main.
    [Test]
    procedure Reporter_StartThreePastEnd()
    begin
        ExpectRange('abcdef', 9, 1, '');
    end;

    // Neighbors: one fact changed each.
    [Test]
    procedure Neighbor_CountTen()
    begin
        ExpectRange('abcdef', 2, 10, 'bcdef');
    end;

    [Test]
    procedure Neighbor_NegativeStartCountTwo()
    begin
        ExpectRange('abcdef', -1, 2, 'ab');
    end;

    [Test]
    procedure Neighbor_StartPastEndCountTwo()
    begin
        ExpectRange('abcdef', 9, 2, '');
    end;

    [Test]
    procedure Neighbor_SevenCharacters()
    begin
        ExpectRange('abcdefg', 2, 9, 'bcdefg');
    end;

    [Test]
    procedure Neighbor_NegativeCount()
    begin
        ExpectRange('abcdef', 2, -1, '');
    end;

    [Test]
    procedure Neighbor_StartOnePastEnd()
    begin
        ExpectRange('abcdef', 7, 1, '');
    end;

    [Test]
    procedure Neighbor_StartOnePastEndCountTwo()
    begin
        ExpectRange('abcdef', 7, 2, '');
    end;

    [Test]
    procedure Neighbor_StartZeroCountPastEnd()
    begin
        ExpectRange('abcdef', 0, 9, 'abcdef');
    end;

    [Test]
    procedure Neighbor_NegativeStartNegativeCount()
    begin
        ExpectRange('abcdef', -1, -1, '');
    end;

    [Test]
    procedure Neighbor_StartOnePastEndNegativeCount()
    begin
        ExpectRange('abcdef', 7, -1, '');
    end;

    [Test]
    procedure Neighbor_SurrogatePair()
    begin
        ExpectRange('ab😀', 2, 9, 'b😀');
    end;

    local procedure ExpectRange(Content: Text; StartIndex: Integer; "Count": Integer; Expected: Text)
    var
        TB: TextBuilder;
    begin
        TB.Append(Content);
        if TB.ToText(StartIndex, "Count") <> Expected then
            Error('ToText(%1, %2) of %3 is not %4', StartIndex, "Count", Content, Expected);
    end;
}
