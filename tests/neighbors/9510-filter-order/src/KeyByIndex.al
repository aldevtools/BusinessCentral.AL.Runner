// CurrentKeyIndex can select a key that SetCurrentKey never selects. The key text lists the current key's fields,
// however the key was selected (corpus PR 3097, "GFS Key Route Tests"). A RecordRef.Find keeps main's answer.
codeunit 77306 "NB FO Index Tests"
{
    Subtype = Test;

    [Test]
    procedure BareSetCurrentKeyThenIndexFindEquals()
    var
        Keyed: Record "NB FO Keyed";
        Ref: RecordRef;
    begin
        Keyed.SetCurrentKey(A);
        Ref.GetTable(Keyed);
        Ref.CurrentKeyIndex(2);
        Ref.SetTable(Keyed);
        Keyed.SetRange(Bare, 1);
        Keyed.Find('=');
    end;

    [Test]
    procedure BareShorterKeyRecordRefFindEquals()
    var
        Ref: RecordRef;
        Bare: FieldRef;
    begin
        Ref.Open(Database::"NB FO Keyed");
        Ref.CurrentKeyIndex(3);
        Bare := Ref.Field(4);
        Bare.SetRange(1);
        Ref.Find('=');
    end;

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
