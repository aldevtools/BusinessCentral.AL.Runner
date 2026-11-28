codeunit 51304 "NB ToText Tests"
{
    Subtype = Test;

    // The reporter's repro of al-runner issue 8202, unchanged in its calls (measured on BC 28.4).
    [Test]
    procedure ToTextOutsideTheText()
    var
        TB: TextBuilder;
    begin
        TB.Append('abcdef');
        if TB.ToText(2, 9) <> 'bcdef' then
            Error('BC: ToText(2, 9) is bcdef; got %1', TB.ToText(2, 9));
        if TB.ToText(-1, 1) <> 'a' then
            Error('BC: ToText(-1, 1) is a; got %1', TB.ToText(-1, 1));
        if TB.ToText(9, 1) <> '' then
            Error('BC: ToText(9, 1) is empty; got %1', TB.ToText(9, 1));
    end;

    // Neighbors: one fact changed each; the read stays refused as on main.
    [Test]
    procedure Neighbor_CountTen()
    begin
        ReadRange('abcdef', 2, 10);
    end;

    [Test]
    procedure Neighbor_NegativeStartCountTwo()
    begin
        ReadRange('abcdef', -1, 2);
    end;

    [Test]
    procedure Neighbor_StartPastEndCountTwo()
    begin
        ReadRange('abcdef', 9, 2);
    end;

    [Test]
    procedure Neighbor_SevenCharacters()
    begin
        ReadRange('abcdefg', 2, 9);
    end;

    [Test]
    procedure Neighbor_NegativeCount()
    begin
        ReadRange('abcdef', 2, -1);
    end;

    local procedure ReadRange(Content: Text; StartIndex: Integer; "Count": Integer)
    var
        TB: TextBuilder;
    begin
        TB.Append(Content);
        if TB.ToText(StartIndex, "Count") = 'never' then
            Error('never');
    end;
}
