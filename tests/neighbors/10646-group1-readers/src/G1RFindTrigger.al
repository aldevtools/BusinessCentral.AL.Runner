// A Card with OnFindRecord over a set another variable wrote: refused where it opens blank, main's answer else.
table 97990 "G1F Row" { fields { field(1; Id; Integer) { } field(2; Flag; Boolean) { } } keys { key(PK; Id) { } } }

page 97990 "G1F Card"
{
    PageType = Card;
    SourceTable = "G1F Row";
    layout { area(Content) { field(Id; Rec.Id) { } } }
    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;
}

codeunit 97995 "G1F 1"
{
    Subtype = Test;

    local procedure Seed()
    var R: Record "G1F Row"; I: Integer;
    begin
        for I := 1 to 2 do begin
            R.Id := I; R.Flag := I = 2; R.Insert();
        end;
        Commit();
    end;

    local procedure Flag()
    var R: Record "G1F Row";
    begin
        R.FilterGroup(1); R.SetRange(Flag, true); R.FilterGroup(0);
    end;

    local procedure Unflag()
    var R: Record "G1F Row";
    begin
        R.FilterGroup(1); R.SetRange(Flag); R.FilterGroup(0);
    end;

    [Test] [HandlerFunctions('CardH')]
    procedure BlankAfterAnotherVariableTookItBack()
    var V: Page "G1F Card";
    begin
        Seed(); Flag(); Unflag(); V.RunModal();
    end;

    [ModalPageHandler]
    procedure CardH(var P: TestPage "G1F Card")
    begin
    end;
}

codeunit 97996 "G1F 2"
{
    Subtype = Test;

    local procedure Seed()
    var R: Record "G1F Row"; I: Integer;
    begin
        for I := 1 to 2 do begin
            R.Id := I; R.Flag := I = 2; R.Insert();
        end;
        Commit();
    end;

    local procedure Flag()
    var R: Record "G1F Row";
    begin
        R.FilterGroup(1); R.SetRange(Flag, true); R.FilterGroup(0);
    end;

    local procedure Unflag()
    var R: Record "G1F Row";
    begin
        R.FilterGroup(1); R.SetRange(Flag); R.FilterGroup(0);
    end;

    [Test] [HandlerFunctions('CardH')]
    procedure BlankAfterTheSameVariableTookItBack()
    var V: Page "G1F Card"; R: Record "G1F Row";
    begin
        Seed();
        R.FilterGroup(1); R.SetRange(Flag, true); R.SetRange(Flag); R.FilterGroup(0);
        V.RunModal();
    end;

    [ModalPageHandler]
    procedure CardH(var P: TestPage "G1F Card")
    begin
    end;
}

codeunit 97997 "G1F 3"
{
    Subtype = Test;

    local procedure Seed()
    var R: Record "G1F Row"; I: Integer;
    begin
        for I := 1 to 2 do begin
            R.Id := I; R.Flag := I = 2; R.Insert();
        end;
        Commit();
    end;

    local procedure Flag()
    var R: Record "G1F Row";
    begin
        R.FilterGroup(1); R.SetRange(Flag, true); R.FilterGroup(0);
    end;

    local procedure Unflag()
    var R: Record "G1F Row";
    begin
        R.FilterGroup(1); R.SetRange(Flag); R.FilterGroup(0);
    end;

    [Test] [HandlerFunctions('CardH')]
    procedure StoredRowAfterAnotherVariableTookItBack()
    var V: Page "G1F Card"; R: Record "G1F Row";
    begin
        Seed(); Flag(); Unflag(); R.Get(2); V.SetRecord(R); V.RunModal();
    end;

    [ModalPageHandler]
    procedure CardH(var P: TestPage "G1F Card")
    begin
    end;
}
