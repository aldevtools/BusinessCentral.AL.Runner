// The objects of "PTL Held List Part Tests": a List page used as a part, one object per place in the host.
// Slot 1 content area, 2 FactBoxes area, 3 content area with Visible = false, 4 FactBoxes area with Visible = false.
// A cell is H * 1000 + variant * 10000 + slot * 100 + combo * 10 + end.
// H 1..8: Card, List, ListPlus, Document, Worksheet, NavigatePage, StandardDialog, ConfirmationDialog.
// variant: 0 plain, 1 a false Visible expression, 2 Enabled = false and Editable = false (slots 1 and 2).
// combo 1..4 a global of the part, 5..8 a global of the part's page extension; (combo - 1) mod 4: 0 a host procedure
// before the Page variable's Run, 1 the part's OnOpenPage and Page.Run, 2 OnOpenPage and the variable's Run,
// 3 a host control's OnValidate while the page is open.
// end: 1 TestPage.Close, 3 a helper returns, 4 the page is left open at the end of the test method.
table 93210 "PTL Row"
{
    DataClassification = CustomerContent;
    fields
    {
        field(1; Id; Integer) { DataClassification = CustomerContent; }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

codeunit 94264 "PTL Log"
{
    SingleInstance = true;

    var
        T: Text;
        Bad: Text;
        Cell: Integer;
        Listing: Boolean;

    procedure At(H: Integer; I: Integer; Gaps: Boolean): Integer
    var
        SV: Integer;
        Candidate: Integer;
    begin
        SV := (I - 1) div 8;
        if SV < 6 then
            Candidate := (SV div 2) * 10000 + (SV mod 2 + 1) * 100
        else
            Candidate := (SV - 3) * 100;
        Candidate += H * 1000 + ((I - 1) mod 8 + 1) * 10;
        if IsGap(Candidate) <> Gaps then
            exit(0);
        exit(Candidate);
    end;

    // Not asserted here: a part with Visible = false bound before the Run (al-runner issue 12463), and the OnOpenPage of a
    // FactBoxes part on NavigatePage, StandardDialog and ConfirmationDialog (al-runner issue 12458).
    local procedure IsGap(C: Integer): Boolean
    var
        Slot: Integer;
        Mode: Integer;
    begin
        Slot := (C div 100) mod 10;
        Mode := ((C div 10) mod 10 - 1) mod 4;
        if (Slot >= 3) and (Mode = 0) then
            exit(true);
        exit((Slot = 2) and ((C div 1000) mod 10 >= 6) and (Mode in [1, 2]));
    end;

    procedure Start(NewCell: Integer)
    var
        Row: Record "PTL Row";
    begin
        Cell := NewCell;
        T := '';
        if not Row.Get(1) then begin
            Row.Id := 1;
            Row.Insert();
            Commit();
        end;
    end;

    // Business Central runs no OnOpenPage of a part with Visible = false, nor of a FactBoxes part on NavigatePage,
    // StandardDialog and ConfirmationDialog; every other cell binds, and the binding ends with the page.
    procedure Check(NewCell: Integer; Got: Text)
    var
        Slot: Integer;
        Expected: Text;
    begin
        Slot := (NewCell div 100) mod 10;
        Expected := 'oS';
        if (((NewCell div 10) mod 10 - 1) mod 4) in [1, 2] then
            if (Slot >= 3) or ((Slot = 2) and ((NewCell div 1000) mod 10 >= 6)) then
                Expected := 'o';
        if NewCell mod 10 <> 4 then
            Expected += 'x';
        if Got <> Expected then
            Bad += Format(NewCell, 0, 9) + ':' + Got + ';';
    end;

    procedure Report()
    var
        Result: Text;
    begin
        Result := Bad;
        Bad := '';
        if Result <> '' then
            Error('cells that differ: %1', Result);
    end;

    procedure Take() Result: Text
    begin
        Result := T;
        T := '';
    end;

    procedure Add(S: Text)
    begin
        T += S;
    end;

    procedure Cur(): Integer
    begin
        exit(Cell);
    end;

    procedure Variant(): Integer
    begin
        exit(Cell div 10000);
    end;

    procedure Slot(): Integer
    begin
        exit((Cell div 100) mod 10);
    end;

    procedure Ext(): Boolean
    begin
        exit((Cell div 10) mod 10 > 4);
    end;

    procedure OpenBinds(ForSlot: Integer; ForExt: Boolean): Boolean
    begin
        exit(((((Cell div 10) mod 10 - 1) mod 4) in [1, 2]) and (Ext() = ForExt) and (Slot() = ForSlot));
    end;

    procedure SetListing(NewListing: Boolean)
    begin
        Listing := NewListing;
        T := '';
    end;

    procedure IsListing(): Boolean
    begin
        exit(Listing);
    end;
}

codeunit 94261 "PTL Pub"
{
    procedure Raise(Tag: Text)
    var
        Log: Codeunit "PTL Log";
    begin
        Log.Add(Tag);
        OnRaise();
    end;

    [IntegrationEvent(false, false)]
    local procedure OnRaise()
    begin
    end;
}

codeunit 94262 "PTL Sub"
{
    EventSubscriberInstance = Manual;

    var
        MyCell: Integer;

    procedure SetCell(NewCell: Integer)
    begin
        MyCell := NewCell;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"PTL Pub", 'OnRaise', '', false, false)]
    local procedure OnRaise()
    var
        Log: Codeunit "PTL Log";
    begin
        if Log.IsListing() then
            Log.Add(Format(MyCell, 0, 9) + ' ')
        else
            if MyCell = Log.Cur() then
                Log.Add('S');
    end;
}

page 93218 "PTL Part 1"
{
    PageType = List;
    SourceTable = "PTL Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
            }
        }
    }

    var
        Sub: Codeunit "PTL Sub";

    trigger OnOpenPage()
    var
        Log: Codeunit "PTL Log";
    begin
        if Log.OpenBinds(1, false) then
            Hold();
    end;

    procedure Hold()
    var
        Log: Codeunit "PTL Log";
    begin
        Sub.SetCell(Log.Cur());
        BindSubscription(Sub);
    end;
}

page 93219 "PTL Part 2"
{
    PageType = List;
    SourceTable = "PTL Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
            }
        }
    }

    var
        Sub: Codeunit "PTL Sub";

    trigger OnOpenPage()
    var
        Log: Codeunit "PTL Log";
    begin
        if Log.OpenBinds(2, false) then
            Hold();
    end;

    procedure Hold()
    var
        Log: Codeunit "PTL Log";
    begin
        Sub.SetCell(Log.Cur());
        BindSubscription(Sub);
    end;
}

page 93220 "PTL Part 3"
{
    PageType = List;
    SourceTable = "PTL Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
            }
        }
    }

    var
        Sub: Codeunit "PTL Sub";

    trigger OnOpenPage()
    var
        Log: Codeunit "PTL Log";
    begin
        if Log.OpenBinds(3, false) then
            Hold();
    end;

    procedure Hold()
    var
        Log: Codeunit "PTL Log";
    begin
        Sub.SetCell(Log.Cur());
        BindSubscription(Sub);
    end;
}

page 93221 "PTL Part 4"
{
    PageType = List;
    SourceTable = "PTL Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
            }
        }
    }

    var
        Sub: Codeunit "PTL Sub";

    trigger OnOpenPage()
    var
        Log: Codeunit "PTL Log";
    begin
        if Log.OpenBinds(4, false) then
            Hold();
    end;

    procedure Hold()
    var
        Log: Codeunit "PTL Log";
    begin
        Sub.SetCell(Log.Cur());
        BindSubscription(Sub);
    end;
}

pageextension 93218 "PTL Part 1 Ext" extends "PTL Part 1"
{
    var
        XSub: Codeunit "PTL Sub";

    trigger OnOpenPage()
    var
        Log: Codeunit "PTL Log";
    begin
        if Log.OpenBinds(1, true) then
            XHold();
    end;

    procedure XHold()
    var
        Log: Codeunit "PTL Log";
    begin
        XSub.SetCell(Log.Cur());
        BindSubscription(XSub);
    end;
}

pageextension 93219 "PTL Part 2 Ext" extends "PTL Part 2"
{
    var
        XSub: Codeunit "PTL Sub";

    trigger OnOpenPage()
    var
        Log: Codeunit "PTL Log";
    begin
        if Log.OpenBinds(2, true) then
            XHold();
    end;

    procedure XHold()
    var
        Log: Codeunit "PTL Log";
    begin
        XSub.SetCell(Log.Cur());
        BindSubscription(XSub);
    end;
}

pageextension 93220 "PTL Part 3 Ext" extends "PTL Part 3"
{
    var
        XSub: Codeunit "PTL Sub";

    trigger OnOpenPage()
    var
        Log: Codeunit "PTL Log";
    begin
        if Log.OpenBinds(3, true) then
            XHold();
    end;

    procedure XHold()
    var
        Log: Codeunit "PTL Log";
    begin
        XSub.SetCell(Log.Cur());
        BindSubscription(XSub);
    end;
}

pageextension 93221 "PTL Part 4 Ext" extends "PTL Part 4"
{
    var
        XSub: Codeunit "PTL Sub";

    trigger OnOpenPage()
    var
        Log: Codeunit "PTL Log";
    begin
        if Log.OpenBinds(4, true) then
            XHold();
    end;

    procedure XHold()
    var
        Log: Codeunit "PTL Log";
    begin
        XSub.SetCell(Log.Cur());
        BindSubscription(XSub);
    end;
}
