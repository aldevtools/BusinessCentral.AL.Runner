// Review 7 of al-runner pull request 12071: an action stores the rows of a Worksheet over a temporary table. The part's rows are
// not rows this action inserted where it reads: each keeps main's one read at the fill. BC's answer is not measured (al-runner
// issue 12275). Every test ends in an error that carries the log of the fill, so main and head are compared by that text.

table 50200 "SR Host Line"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { } }
}

table 50201 "SR Part Line"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Other; Text[10]) { }
    }
    keys { key(PK; "Entry No.") { } }
}

codeunit 50200 "SR Log"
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

page 50200 "SR Part"
{
    PageType = CardPart;
    SourceTable = "SR Part Line";

    layout { area(Content) { field(EntryF; Rec."Entry No.") { } } }

    var
        L: Codeunit "SR Log";

    trigger OnAfterGetCurrRecord()
    begin
        L.Add(StrSubstNo('P:e=%1 o=%2;', Rec."Entry No.", Rec.Other));
    end;
}

page 50201 "SR Part TEMP"
{
    PageType = CardPart;
    SourceTable = "SR Part Line";
    SourceTableTemporary = true;

    layout { area(Content) { field(EntryF; Rec."Entry No.") { } } }

    var
        L: Codeunit "SR Log";

    trigger OnOpenPage()
    var
        I: Integer;
    begin
        for I := 1 to 3 do begin
            Rec."Entry No." := I;
            Rec.Other := 'own';
            Rec.Insert();
        end;
        Rec.FindFirst();
    end;

    trigger OnAfterGetCurrRecord()
    begin
        L.Add(StrSubstNo('P:e=%1 o=%2;', Rec."Entry No.", Rec.Other));
    end;
}

// The action inserts the same keys into another company: those are not the rows the part shows.
page 50210 "SR Host COMPANY"
{
    PageType = Worksheet;
    SourceTable = "SR Host Line";
    SourceTableTemporary = true;
    InsertAllowed = false;

    layout
    {
        area(Content) { repeater(R) { field(IdF; Rec.Id) { } } }
        area(FactBoxes) { part(Info; "SR Part") { SubPageLink = "Entry No." = field(Id); } }
    }
    actions
    {
        area(Processing)
        {
            action(Fill)
            {
                trigger OnAction()
                var
                    Company: Record Company;
                    Line: Record "SR Part Line";
                    I: Integer;
                begin
                    Company.Name := 'SR Other';
                    if Company.Insert() then;
                    Line.ChangeCompany('SR Other');
                    for I := 1 to 3 do begin
                        Rec.Id := I;
                        Rec.Insert();
                        Line."Entry No." := I;
                        Line.Other := 'there';
                        Line.Insert();
                    end;
                    Rec.FindFirst();
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

// The action deletes each row of the part and inserts it again: the rows were there before it.
page 50211 "SR Host AGAIN"
{
    PageType = Worksheet;
    SourceTable = "SR Host Line";
    SourceTableTemporary = true;
    InsertAllowed = false;

    layout
    {
        area(Content) { repeater(R) { field(IdF; Rec.Id) { } } }
        area(FactBoxes) { part(Info; "SR Part") { SubPageLink = "Entry No." = field(Id); } }
    }
    actions
    {
        area(Processing)
        {
            action(Fill)
            {
                trigger OnAction()
                var
                    Line: Record "SR Part Line";
                    I: Integer;
                begin
                    for I := 1 to 3 do begin
                        Rec.Id := I;
                        Rec.Insert();
                        Line.Get(I);
                        Line.Delete();
                        Line.Insert();
                    end;
                    Rec.FindFirst();
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

// The part shows its own temporary rows: database rows of the same keys are not those rows.
page 50212 "SR Host TEMP"
{
    PageType = Worksheet;
    SourceTable = "SR Host Line";
    SourceTableTemporary = true;
    InsertAllowed = false;

    layout
    {
        area(Content) { repeater(R) { field(IdF; Rec.Id) { } } }
        area(FactBoxes) { part(Info; "SR Part TEMP") { SubPageLink = "Entry No." = field(Id); } }
    }
    actions
    {
        area(Processing)
        {
            action(Fill)
            {
                trigger OnAction()
                var
                    Line: Record "SR Part Line";
                    I: Integer;
                begin
                    for I := 1 to 3 do begin
                        Rec.Id := I;
                        Rec.Insert();
                        Line."Entry No." := I;
                        Line.Other := 'database';
                        Line.Insert();
                    end;
                    Rec.FindFirst();
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

codeunit 50220 "SR Shown Row Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "SR Log";

    local procedure StoreRows()
    var
        Line: Record "SR Part Line";
        I: Integer;
    begin
        for I := 1 to 3 do begin
            Line."Entry No." := I;
            Line.Other := 'row';
            Line.Insert();
        end;
    end;

    [Test]
    procedure COMPANY_Fill()
    var
        P: TestPage "SR Host COMPANY";
    begin
        StoreRows();
        P.OpenEdit();
        Log.Take();
        P.Fill.Invoke();
        Error('f[%1]', Log.Take());
    end;

    [Test]
    procedure AGAIN_Fill()
    var
        P: TestPage "SR Host AGAIN";
    begin
        StoreRows();
        P.OpenEdit();
        Log.Take();
        P.Fill.Invoke();
        Error('f[%1]', Log.Take());
    end;

    [Test]
    procedure TEMP_Fill()
    var
        P: TestPage "SR Host TEMP";
    begin
        P.OpenEdit();
        Log.Take();
        P.Fill.Invoke();
        Error('f[%1]', Log.Take());
    end;
}
