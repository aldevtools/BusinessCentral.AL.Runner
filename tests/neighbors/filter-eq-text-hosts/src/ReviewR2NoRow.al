// Review 2 of al-runner pull request 12071: a FactBox that shows no row. BC runs no part at a stay and reads at every row a
// GoToKey passes, also where the part shows no row (corpus PR 2919 "XA HXT Tests" ConstMiss_StayEqBoolRow1, ConstMiss_StayFirst,
// ConstMiss_Go3, PlainIns_Normal, PlainIns_First, PlainIns_Read). The log holds the link value on the blank record.
// A ListPart and a part with OnNewRecord that show no row are not measured: such a GoToKey reads as on main.

table 50192 "HXR3 Line"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Hist; Boolean) { }
        field(3; Kind; Integer) { }
    }
    keys { key(PK; Id) { } }
}

codeunit 50192 "HXR3 Log"
{
    SingleInstance = true;

    var
        Buf: Text;

    procedure Add(T: Text)
    begin
        Buf += T;
    end;

    procedure Take() Result: Text
    begin
        Result := Buf;
        Buf := '';
    end;
}

page 50192 "HXR3 Info"
{
    PageType = CardPart;
    SourceTable = "HXR3 Line";

    layout { area(Content) { field(IdF; Rec.Id) { } } }

    var
        L: Codeunit "HXR3 Log";

    trigger OnAfterGetCurrRecord()
    begin
        L.Add('P:' + Format(Rec.Id) + ';');
    end;
}

page 50193 "HXR3 Const Host"
{
    PageType = Worksheet;
    SourceTable = "HXR3 Line";
    SourceTableTemporary = true;
    InsertAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field(IdF; Rec.Id) { }
                field(HistF; Rec.Hist) { }
            }
        }
        area(FactBoxes) { part(Info; "HXR3 Info") { SubPageLink = Id = field(Id), Kind = const(7); } }
    }
    actions
    {
        area(Processing)
        {
            action(Fill)
            {
                trigger OnAction()
                var
                    I: Integer;
                begin
                    for I := 1 to 3 do begin
                        Rec.Id := I;
                        Rec.Insert();
                    end;
                    Rec.FindFirst();
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

page 50194 "HXR3 Host"
{
    PageType = Worksheet;
    SourceTable = "HXR3 Line";
    SourceTableTemporary = true;
    InsertAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field(IdF; Rec.Id) { }
                field(HistF; Rec.Hist) { }
            }
        }
        area(FactBoxes) { part(Info; "HXR3 Info") { SubPageLink = Id = field(Id); } }
    }
    actions
    {
        area(Processing)
        {
            action(Fill)
            {
                trigger OnAction()
                var
                    I: Integer;
                begin
                    for I := 1 to 3 do begin
                        Rec.Id := I;
                        Rec.Insert();
                    end;
                    Rec.FindFirst();
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

page 50195 "HXR3 List Info"
{
    PageType = ListPart;
    SourceTable = "HXR3 Line";

    layout { area(Content) { repeater(R) { field(IdF; Rec.Id) { } } } }

    var
        L: Codeunit "HXR3 Log";

    trigger OnAfterGetCurrRecord()
    begin
        L.Add('P:' + Format(Rec.Id) + ';');
    end;
}

page 50196 "HXR3 New Info"
{
    PageType = CardPart;
    SourceTable = "HXR3 Line";

    layout { area(Content) { field(IdF; Rec.Id) { } } }

    var
        L: Codeunit "HXR3 Log";

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
    end;

    trigger OnAfterGetCurrRecord()
    begin
        L.Add('P:' + Format(Rec.Id) + ';');
    end;
}

page 50197 "HXR3 List Host"
{
    PageType = Worksheet;
    SourceTable = "HXR3 Line";
    SourceTableTemporary = true;
    InsertAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field(IdF; Rec.Id) { }
                field(HistF; Rec.Hist) { }
            }
        }
        area(FactBoxes) { part(Info; "HXR3 List Info") { SubPageLink = Id = field(Id); } }
    }
    actions
    {
        area(Processing)
        {
            action(Fill)
            {
                trigger OnAction()
                var
                    I: Integer;
                begin
                    for I := 1 to 3 do begin
                        Rec.Id := I;
                        Rec.Insert();
                    end;
                    Rec.FindFirst();
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

page 50198 "HXR3 New Host"
{
    PageType = Worksheet;
    SourceTable = "HXR3 Line";
    SourceTableTemporary = true;
    InsertAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field(IdF; Rec.Id) { }
                field(HistF; Rec.Hist) { }
            }
        }
        area(FactBoxes) { part(Info; "HXR3 New Info") { SubPageLink = Id = field(Id); } }
    }
    actions
    {
        area(Processing)
        {
            action(Fill)
            {
                trigger OnAction()
                var
                    I: Integer;
                begin
                    for I := 1 to 3 do begin
                        Rec.Id := I;
                        Rec.Insert();
                    end;
                    Rec.FindFirst();
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

codeunit 50193 "HXR3 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "HXR3 Log";

    local procedure Store(Lacking: Integer)
    var
        Line: Record "HXR3 Line";
        I: Integer;
    begin
        Line.DeleteAll();
        for I := 1 to 3 do
            if I <> Lacking then begin
                Line.Id := I;
                Line.Insert();
            end;
    end;

    local procedure Check(Ran: Text; Expected: Text)
    begin
        if Ran <> Expected then
            Error('reads expected <%1>; was <%2>', Expected, Ran);
    end;

    [Test]
    procedure ConstMiss_EqStay()
    var
        P: TestPage "HXR3 Const Host";
        Ran: Text;
    begin
        Store(0);
        P.OpenEdit();
        P.Fill.Invoke();
        Log.Take();
        P.Filter.SetFilter(Hist, '=0');
        Ran := Log.Take();
        P.Close();
        Check(Ran, '');
    end;

    [Test]
    procedure ConstMiss_First()
    var
        P: TestPage "HXR3 Const Host";
        Ran: Text;
    begin
        Store(0);
        P.OpenEdit();
        P.Fill.Invoke();
        Log.Take();
        P.First();
        Ran := Log.Take();
        P.Close();
        Check(Ran, '');
    end;

    [Test]
    procedure ConstMiss_GoToKey()
    var
        P: TestPage "HXR3 Const Host";
        Ran: Text;
    begin
        Store(0);
        P.OpenEdit();
        P.Fill.Invoke();
        Log.Take();
        P.GoToKey(3);
        Ran := Log.Take();
        P.Close();
        Check(Ran, 'P:2;P:3;');
    end;

    [Test]
    procedure LacksFirst_EqStay()
    var
        P: TestPage "HXR3 Host";
        Ran: Text;
    begin
        Store(1);
        P.OpenEdit();
        P.Fill.Invoke();
        Log.Take();
        P.Filter.SetFilter(Hist, '=0');
        Ran := Log.Take();
        P.Close();
        Check(Ran, '');
    end;

    [Test]
    procedure LacksFirst_First()
    var
        P: TestPage "HXR3 Host";
        Ran: Text;
    begin
        Store(1);
        P.OpenEdit();
        P.Fill.Invoke();
        Log.Take();
        P.First();
        Ran := Log.Take();
        P.Close();
        Check(Ran, '');
    end;

    [Test]
    procedure LacksFirst_GoToKey()
    var
        P: TestPage "HXR3 Host";
        Ran: Text;
    begin
        Store(1);
        P.OpenEdit();
        P.Fill.Invoke();
        Log.Take();
        P.GoToKey(3);
        Ran := Log.Take();
        P.Close();
        Check(Ran, 'P:2;P:3;');
    end;

    [Test]
    procedure LacksMiddle_EqStay()
    var
        P: TestPage "HXR3 Host";
        Ran: Text;
    begin
        Store(2);
        P.OpenEdit();
        P.Fill.Invoke();
        Log.Take();
        P.Filter.SetFilter(Hist, '=0');
        Ran := Log.Take();
        P.Close();
        Check(Ran, '');
    end;

    [Test]
    procedure LacksMiddle_First()
    var
        P: TestPage "HXR3 Host";
        Ran: Text;
    begin
        Store(2);
        P.OpenEdit();
        P.Fill.Invoke();
        Log.Take();
        P.First();
        Ran := Log.Take();
        P.Close();
        Check(Ran, '');
    end;

    [Test]
    procedure LacksMiddle_GoToKey()
    var
        P: TestPage "HXR3 Host";
        Ran: Text;
    begin
        Store(2);
        P.OpenEdit();
        P.Fill.Invoke();
        Log.Take();
        P.GoToKey(3);
        Ran := Log.Take();
        P.Close();
        Check(Ran, 'P:2;P:3;');
    end;

    [Test]
    procedure LacksMiddle_StayOnTheLackingRow()
    var
        P: TestPage "HXR3 Host";
        Ran: Text;
    begin
        Store(2);
        P.OpenEdit();
        P.Fill.Invoke();
        P.GoToKey(2);
        Log.Take();
        P.Filter.SetFilter(Hist, 'false');
        Ran := Log.Take();
        P.Close();
        Check(Ran, '');
    end;

    [Test]
    procedure LacksMiddle_GoToKeyToTheLackingRow()
    var
        P: TestPage "HXR3 Host";
        Ran: Text;
    begin
        Store(2);
        P.OpenEdit();
        P.Fill.Invoke();
        Log.Take();
        P.GoToKey(2);
        Ran := Log.Take();
        P.Close();
        Check(Ran, 'P:2;');
    end;

    [Test]
    procedure LacksFirst_GoToKeyBackToTheLackingRow()
    var
        P: TestPage "HXR3 Host";
        Ran: Text;
    begin
        Store(1);
        P.OpenEdit();
        P.Fill.Invoke();
        P.GoToKey(3);
        Log.Take();
        P.GoToKey(1);
        Ran := Log.Take();
        P.Close();
        Check(Ran, 'P:1;');
    end;

    [Test]
    procedure LacksMiddle_ListPart_GoToKey()
    var
        P: TestPage "HXR3 List Host";
        Ran: Text;
    begin
        Store(2);
        P.OpenEdit();
        P.Fill.Invoke();
        Log.Take();
        P.GoToKey(3);
        Ran := Log.Take();
        P.Close();
        Check(Ran, 'P:3;');
    end;

    [Test]
    procedure LacksMiddle_PartWithOnNewRecord_GoToKey()
    var
        P: TestPage "HXR3 New Host";
        Ran: Text;
    begin
        Store(2);
        P.OpenEdit();
        P.Fill.Invoke();
        Log.Take();
        P.GoToKey(3);
        Ran := Log.Take();
        P.Close();
        Check(Ran, 'P:3;');
    end;
}
