// One cell = one (holder, bind time, run route, end) combination of one page type.
// Combo 1..5: the page's global holds the bound instance; 6..10: a global of its page extension.
// Mode (combo - 1) mod 5 + 1: 1 OnOpenPage + static Run, 2 OnOpenPage + variable Run,
// 3 action + static Run, 4 action + variable Run, 5 procedure before the variable Run.
table 78980 "NB3 Row"
{
    DataClassification = CustomerContent;

    fields
    {
        field(1; Id; Integer)
        {
            DataClassification = CustomerContent;
        }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

codeunit 78980 "NB3 Log"
{
    SingleInstance = true;

    var
        T: Text;
        Cell: Integer;
        Combo: Integer;
        List: Boolean;

    procedure Use(NewCell: Integer; NewCombo: Integer)
    begin
        Cell := NewCell;
        Combo := NewCombo;
    end;

    procedure Ext(): Boolean
    begin
        exit(Combo > 5);
    end;

    procedure Mode(): Integer
    begin
        exit((Combo - 1) mod 5 + 1);
    end;

    procedure OpenBinds(ForExt: Boolean): Boolean
    begin
        exit((Mode() in [1, 2]) and (Ext() = ForExt));
    end;

    // Part matrix (Part*.al), combo 1..3: the part page's global holds the bound instance; 4..6: a global of its page
    // extension. Mode (combo - 1) mod 3 + 1: 1 page procedure before the variable Run, 2 the part's OnOpenPage + static
    // Run, 3 the part's OnOpenPage + variable Run.
    procedure PartMode(): Integer
    begin
        exit((Combo - 1) mod 3 + 1);
    end;

    procedure PartExt(): Boolean
    begin
        exit(Combo in [4 .. 6, 10 .. 12]);
    end;

    procedure PartOpenBinds(ForExt: Boolean): Boolean
    begin
        exit((Cell > 10000) and (Combo <= 6) and (PartMode() > 1) and (PartExt() = ForExt));
    end;

    // CardPart matrix (CardPart*.al): combo 1..6 as above for the part in the content area, 7..12 the same six for the
    // part in the FactBoxes area of the same host.
    procedure InFactBox(): Boolean
    begin
        exit(Combo > 6);
    end;

    procedure FactBoxOpenBinds(ForExt: Boolean): Boolean
    begin
        exit(InFactBox() and (Cell > 20000) and (PartMode() > 1) and (PartExt() = ForExt));
    end;

    // Hosts 6..8 (NavigatePage, StandardDialog, ConfirmationDialog): BC 28 does not run the OnOpenPage of a part in the
    // FactBoxes area there, so the four combos that bind in it have no binding to end. The runner runs that trigger (main
    // too): another topic, and no cell here.
    procedure PartBinds(Host: Integer; C: Integer): Boolean
    begin
        exit((Host < 6) or not (C in [8, 9, 11, 12]));
    end;

    procedure StartCardPartCell(Host: Integer; NewCombo: Integer; EndNo: Integer; var Row: Record "NB3 Row")
    begin
        Use(20000 + Host * 1000 + NewCombo * 10 + EndNo, NewCombo);
        Add(';' + Format(Cell, 0, 9) + ':');
        if not Row.Get(1) then begin
            Row.Id := 1;
            Row.Insert();
            Commit();
        end;
    end;

    procedure CardPartCheck(Host: Integer)
    var
        Expected: Text;
        Result: Text;
        Base: Integer;
        C: Integer;
    begin
        Base := 20000 + Host * 1000;
        for C := 1 to 12 do
            if PartBinds(Host, C) then
                Expected += ';' + Format(Base + C * 10 + 1, 0, 9) + ':oSx;' + Format(Base + C * 10 + 3, 0, 9) + ':oSx';
        for C := 1 to 12 do
            if PartBinds(Host, C) then
                Expected += ';' + Format(Base + C * 10 + 4, 0, 9) + ':oS';
        Expected += 'next=';
        Result := T;
        T := '';
        List := false;
        if Result <> Expected then
            Error('GOT %1', Result);
    end;

    procedure PartCheck(Base: Integer)
    var
        Expected: Text;
        Result: Text;
        C: Integer;
    begin
        for C := 1 to 6 do
            Expected += Format(Base + C * 10 + 1, 0, 9) + ':oSx;' + Format(Base + C * 10 + 3, 0, 9) + ':oSx;';
        for C := 1 to 6 do
            Expected += Format(Base + C * 10 + 4, 0, 9) + ':oS;';
        Expected += 'next=';
        Result := T;
        T := '';
        List := false;
        if Result <> Expected then
            Error('GOT %1', Result);
    end;

    procedure CurrCell(): Integer
    begin
        exit(Cell);
    end;

    procedure Listing(): Boolean
    begin
        exit(List);
    end;

    procedure SetListing(NewList: Boolean)
    begin
        List := NewList;
    end;

    procedure Add(S: Text)
    begin
        T += S;
    end;

    // A close trigger of the current cell's page, logged for TestPage.Close() (end 1) only. BC 28 also runs both
    // triggers at Clear, at the helper's return and after a test that left pages open; the runner does not run them
    // there (main too), which is not the binding's result.
    procedure Trig(Letter: Text; PageCell: Integer)
    begin
        if (PageCell = Cell) and (Cell mod 10 = 1) then
            T += Letter;
    end;

    procedure TakeText(): Text
    var
        Result: Text;
    begin
        Result := T;
        T := '';
        exit(Result);
    end;

    // What BC 28 showed for one page type: the subscriber runs while the page is open, both close triggers run at
    // TestPage.Close() and the helper's return (ends 1 and 3), and no later raise reaches the subscriber, not in the next
    // test either. TestPage does not find an action of a dialog page type (combos 3, 4, 8, 9).
    procedure Check(Base: Integer; Dialog: Boolean)
    var
        Expected: Text;
        Result: Text;
        C: Integer;
        EndNo: Integer;
    begin
        for C := 1 to 10 do
            if not (Dialog and (C in [3, 4, 8, 9])) then
                for EndNo := 1 to 3 do
                    case EndNo of
                        1:
                            Expected += Format(Base + C * 10 + EndNo, 0, 9) + ':oSqcx;';
                        3:
                            Expected += Format(Base + C * 10 + EndNo, 0, 9) + ':oSx;';
                    end;
        for C := 1 to 10 do
            if not (Dialog and (C in [3, 4, 8, 9])) then
                Expected += Format(Base + C * 10 + 4, 0, 9) + ':oS;';
        Expected += 'next=';
        Result := T;
        T := '';
        List := false;
        if Result <> Expected then
            Error('GOT %1', Result);
    end;
}

codeunit 78981 "NB3 Pub"
{
    procedure Raise(Tag: Text)
    var
        Log: Codeunit "NB3 Log";
    begin
        Log.Add(Tag);
        OnRaise();
    end;

    [IntegrationEvent(false, false)]
    local procedure OnRaise()
    begin
    end;
}

codeunit 78982 "NB3 Sub"
{
    EventSubscriberInstance = Manual;

    var
        MyCell: Integer;

    procedure SetCell(NewCell: Integer)
    begin
        MyCell := NewCell;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB3 Pub", 'OnRaise', '', false, false)]
    local procedure OnRaise()
    var
        Log: Codeunit "NB3 Log";
    begin
        if Log.Listing() then
            Log.Add(Format(MyCell, 0, 9) + ' ')
        else
            if MyCell = Log.CurrCell() then
                Log.Add('S');
    end;
}
