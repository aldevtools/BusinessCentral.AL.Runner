// Review 1 of al-runner pull request 12071: the FactBox's table lacks the row of one row stored, and a GoToKey to the row shown.

table 50190 "HXR2 Line"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { } }
}

codeunit 50190 "HXR2 Log"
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

page 50190 "HXR2 Info"
{
    PageType = CardPart;
    SourceTable = "HXR2 Line";

    layout { area(Content) { field(IdF; Rec.Id) { } } }

    var
        L: Codeunit "HXR2 Log";

    trigger OnAfterGetCurrRecord()
    begin
        L.Add('P:' + Format(Rec.Id) + ';');
    end;
}

page 50191 "HXR2 Host"
{
    PageType = Worksheet;
    SourceTable = "HXR2 Line";
    SourceTableTemporary = true;
    InsertAllowed = false;

    layout
    {
        area(Content) { repeater(R) { field(IdF; Rec.Id) { } } }
        area(FactBoxes) { part(Info; "HXR2 Info") { SubPageLink = Id = field(Id); } }
    }
    actions
    {
        area(Processing)
        {
            action(Fill)
            {
                trigger OnAction()
                var
                    Stored: Record "HXR2 Line";
                    I: Integer;
                begin
                    for I := 1 to 3 do begin
                        Rec.Id := I;
                        Rec.Insert();
                        if I <> 3 then begin
                            Stored := Rec;
                            Stored.Insert();
                        end;
                    end;
                    Rec.FindFirst();
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

codeunit 50191 "HXR2 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Corpus pull request 2919 PlainIns_Read: BC reads the FactBox once at the fill. The value is that of main.
    [Test]
    procedure PartLacksAStoredRow_Fill()
    var
        Line: Record "HXR2 Line";
        Log: Codeunit "HXR2 Log";
        P: TestPage "HXR2 Host";
        Ran: Text;
    begin
        Line.DeleteAll();
        P.OpenEdit();
        Log.Take();
        P.Fill.Invoke();
        Ran := Log.Take();
        P.Close();
        if Ran <> 'P:1;' then
            Error('one read of row 1 expected; was %1', Ran);
    end;

    // The row the page shows is the first one: no row is passed. The value is that of main (BC runs no part).
    [Test]
    procedure GoToKeyToTheFirstRowShown()
    var
        Line: Record "HXR2 Line";
        Log: Codeunit "HXR2 Log";
        P: TestPage "HXR2 Host";
        Ran: Text;
    begin
        Line.DeleteAll();
        P.OpenEdit();
        P.Fill.Invoke();
        Log.Take();
        P.GoToKey(1);
        Ran := Log.Take();
        P.Close();
        if Ran <> 'P:1;' then
            Error('one read of row 1 expected; was %1', Ran);
    end;
}
