// CurrentKeyIndex can select a key that SetCurrentKey never selects. The key text keeps main's answer.
codeunit 77306 "NB FO Index Tests"
{
    Subtype = Test;

    [Test]
    procedure BareShorterKeyByIndexFindEquals()
    var
        Keyed: Record "NB FO Keyed";
    begin
        SelectShorterKey(Keyed);
        Keyed.SetRange(Bare, 1);
        Keyed.Find('=');
    end;

    [Test]
    procedure BareShorterKeyByIndexFindNotBefore()
    var
        Keyed: Record "NB FO Keyed";
    begin
        SelectShorterKey(Keyed);
        Keyed.SetRange(Bare, 1);
        Keyed.SetRange(Id, 55);
        Keyed.Find('>=');
    end;

    [Test]
    procedure BareShorterKeyByIndexFindNotAfter()
    var
        Keyed: Record "NB FO Keyed";
    begin
        SelectShorterKey(Keyed);
        Keyed.SetRange(Bare, 1);
        Keyed.SetRange(Id, 55);
        Keyed.Find('<=');
    end;

    local procedure SelectShorterKey(var Keyed: Record "NB FO Keyed")
    var
        Ref: RecordRef;
    begin
        Ref.Open(Database::"NB FO Keyed");
        Ref.CurrentKeyIndex(3);
        Ref.SetTable(Keyed);
    end;
}
