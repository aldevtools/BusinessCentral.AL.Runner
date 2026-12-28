// Review 6 of al-runner pull request 12071: shapes no BC cell has. Each keeps main's answer; BC's value is not measured
// (al-runner follow-up issue). Every test ends in an error that carries its log, so main and head are compared by that text.

// VW: the page is opened with OpenView. EXT: an extension of the part sets the filter. SUBS: a subscriber sets it.
page 50150 "PB Part VW"
{
    PageType = CardPart;
    SourceTable = "PB Sub Line";

    layout { area(Content) { field(EntryF; Rec."Entry No.") { } } }

    var
        L: Codeunit "PB Log";

    trigger OnOpenPage()
    begin
        Rec.SetRange("Entry No.", 3);
    end;

    trigger OnAfterGetCurrRecord()
    begin
        L.Add(StrSubstNo('P:e=%1 o=%2;', Rec."Entry No.", Rec.Other));
    end;
}

page 50151 "PB Part EXT"
{
    PageType = CardPart;
    SourceTable = "PB Sub Line";

    layout { area(Content) { field(EntryF; Rec."Entry No.") { } } }

    var
        L: Codeunit "PB Log";

    trigger OnAfterGetCurrRecord()
    begin
        L.Add(StrSubstNo('P:e=%1 o=%2;', Rec."Entry No.", Rec.Other));
    end;
}

pageextension 50152 "PB Part EXT Ext" extends "PB Part EXT"
{
    trigger OnOpenPage()
    begin
        Rec.SetRange("Entry No.", 3);
    end;
}

page 50153 "PB Part SUBS"
{
    PageType = CardPart;
    SourceTable = "PB Sub Line";

    layout { area(Content) { field(EntryF; Rec."Entry No.") { } } }

    var
        L: Codeunit "PB Log";

    trigger OnAfterGetCurrRecord()
    begin
        L.Add(StrSubstNo('P:e=%1 o=%2;', Rec."Entry No.", Rec.Other));
    end;
}

codeunit 50154 "PB Open Subscriber"
{
    [EventSubscriber(ObjectType::Page, Page::"PB Part SUBS", 'OnOpenPageEvent', '', false, false)]
    local procedure Opened(var Rec: Record "PB Sub Line")
    begin
        Rec.SetRange("Entry No.", 3);
    end;
}

// ROWS: no filter. Its action stores part rows too, as the test asks.
page 50155 "PB Part ROWS"
{
    PageType = CardPart;
    SourceTable = "PB Sub Line";

    layout { area(Content) { field(EntryF; Rec."Entry No.") { } } }

    var
        L: Codeunit "PB Log";

    trigger OnAfterGetCurrRecord()
    begin
        L.Add(StrSubstNo('P:e=%1 o=%2;', Rec."Entry No.", Rec.Other));
    end;
}

page 50160 "PB Host VW"
{
    PageType = Worksheet;
    SourceTable = "PB Host Line";
    SourceTableTemporary = true;
    InsertAllowed = false;

    layout
    {
        area(Content) { repeater(R) { field(IdF; Rec.Id) { } } }
        area(FactBoxes) { part(Info; "PB Part VW") { SubPageLink = "Entry No." = field(Id); } }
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

page 50161 "PB Host EXT"
{
    PageType = Worksheet;
    SourceTable = "PB Host Line";
    SourceTableTemporary = true;
    InsertAllowed = false;

    layout
    {
        area(Content) { repeater(R) { field(IdF; Rec.Id) { } } }
        area(FactBoxes) { part(Info; "PB Part EXT") { SubPageLink = "Entry No." = field(Id); } }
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

page 50162 "PB Host SUBS"
{
    PageType = Worksheet;
    SourceTable = "PB Host Line";
    SourceTableTemporary = true;
    InsertAllowed = false;

    layout
    {
        area(Content) { repeater(R) { field(IdF; Rec.Id) { } } }
        area(FactBoxes) { part(Info; "PB Part SUBS") { SubPageLink = "Entry No." = field(Id); } }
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

// The action inserts part rows: from 10 for other link values (UNREL), from 2 beside the row of host 1 (MIXED).
page 50163 "PB Host ROWS"
{
    PageType = Worksheet;
    SourceTable = "PB Host Line";
    SourceTableTemporary = true;
    InsertAllowed = false;

    layout
    {
        area(Content) { repeater(R) { field(IdF; Rec.Id) { } } }
        area(FactBoxes) { part(Info; "PB Part ROWS") { SubPageLink = "Entry No." = field(Id); } }
    }
    actions
    {
        area(Processing)
        {
            action(Unrelated)
            {
                trigger OnAction()
                begin
                    Fill(10, 1);
                end;
            }
            action(Mixed)
            {
                trigger OnAction()
                begin
                    Fill(0, 2);
                end;
            }
        }
    }

    local procedure Fill(Offset: Integer; FirstPartRow: Integer)
    var
        Sub: Record "PB Sub Line";
        I: Integer;
    begin
        for I := 1 to 3 do begin
            Rec.Id := I;
            Rec.Insert();
            if I >= FirstPartRow then begin
                Sub."Entry No." := Offset + I;
                Sub.Other := 'new';
                Sub.Insert();
            end;
        end;
        Rec.FindFirst();
        CurrPage.Update(false);
    end;
}

codeunit 50170 "PB Unmeasured Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "PB Log";
        T: Text;

    local procedure StoreSub(EntryNo: Integer)
    var
        Sub: Record "PB Sub Line";
    begin
        Sub."Entry No." := EntryNo;
        Sub.Other := 'row';
        Sub.Insert();
    end;

    [Test]
    procedure OPENVIEW_Steps()
    var
        P: TestPage "PB Host VW";
    begin
        StoreSub(1);
        StoreSub(3);
        Log.Take();
        P.OpenView();
        T := 'o[' + Log.Take();
        P.Fill.Invoke();
        T += ']f[' + Log.Take();
        P.GoToKey(3);
        T += ']3[' + Log.Take();
        Error('%1]', T);
    end;

    [Test]
    procedure EXT_Steps()
    var
        P: TestPage "PB Host EXT";
    begin
        StoreSub(1);
        StoreSub(3);
        Log.Take();
        P.OpenEdit();
        T := 'o[' + Log.Take();
        P.Fill.Invoke();
        T += ']f[' + Log.Take();
        P.GoToKey(3);
        T += ']3[' + Log.Take();
        Error('%1]', T);
    end;

    [Test]
    procedure SUBS_Steps()
    var
        P: TestPage "PB Host SUBS";
    begin
        StoreSub(1);
        StoreSub(3);
        Log.Take();
        P.OpenEdit();
        T := 'o[' + Log.Take();
        P.Fill.Invoke();
        T += ']f[' + Log.Take();
        P.GoToKey(3);
        T += ']3[' + Log.Take();
        Error('%1]', T);
    end;

    // Only the fill is compared: the blank record at the open is a measured shape of this pull request.
    [Test]
    procedure UNREL_Fill()
    var
        P: TestPage "PB Host ROWS";
    begin
        StoreSub(1);
        StoreSub(2);
        StoreSub(3);
        P.OpenEdit();
        Log.Take();
        P.Unrelated.Invoke();
        Error('f[%1]', Log.Take());
    end;

    [Test]
    procedure MIXED_Fill()
    var
        P: TestPage "PB Host ROWS";
    begin
        StoreSub(1);
        P.OpenEdit();
        Log.Take();
        P.Mixed.Invoke();
        Error('f[%1]', Log.Take());
    end;
}
