// Host whose control validation inserts, deletes or replaces rows of its temporary table, or moves Rec.

enum 88640 "XA HXR Doc"
{
    Extensible = false;

    value(0; Quote) { Caption = 'Quote'; }
    value(1; "Order") { Caption = 'Order'; }
    value(2; "Return Order") { Caption = 'Return Order'; }
}

table 88640 "XA HXR Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; DocType; Enum "XA HXR Doc") { }
        field(3; IsHist; Boolean) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }

    procedure Fill()
    var
        I: Integer;
    begin
        Rec.Reset();
        Rec.DeleteAll();
        for I := 1 to 6 do begin
            Rec.Init();
            Rec.Id := 10 * I;
            Rec.DocType := "XA HXR Doc".FromInteger((I - 1) mod 3);
            Rec.IsHist := I mod 3 = 0;
            Rec.Insert();
        end;
    end;
}

codeunit 88640 "XA HXR Log"
{
    SingleInstance = true;

    var
        Entries: Text;

    procedure Add(Entry: Text)
    begin
        Entries += Entry;
    end;

    procedure Take() Result: Text
    begin
        Result := Entries;
        Entries := '';
    end;
}

// Body: a kind and a last letter: B = Rec goes back to row 30, M = to another row, S = it stays.
codeunit 88641 "XA HXR Body"
{
    procedure Run(var Line: Record "XA HXR Line"; Body: Text)
    var
        Kind: Text;
        Where: Text;
        Other: Integer;
    begin
        Kind := CopyStr(Body, 1, StrLen(Body) - 1);
        Where := CopyStr(Body, StrLen(Body));
        Other := 50;
        case Kind of
            'InsFront': Add(Line, 5);
            'InsBefore': Add(Line, 25);
            'InsAfter': Add(Line, 45);
            'InsEnd': Add(Line, 70);
            'DelFirst': Remove(Line, 10);
            'DelMid': Remove(Line, 40);
            'DelLast': Remove(Line, 60);
            'DelOwn': Line.Delete();
            'Repl':
                begin
                    Remove(Line, 10);
                    Remove(Line, 20);
                    Remove(Line, 40);
                    Remove(Line, 50);
                    Remove(Line, 60);
                    Add(Line, 15);
                    Add(Line, 35);
                    Add(Line, 55);
                    Other := 55;
                end;
        end;
        if (Kind = 'None') and (Where = 'B') then
            exit;
        if Where = 'B' then
            Line.Get(30);
        if Where = 'M' then
            Line.Get(Other);
    end;

    local procedure Add(var Line: Record "XA HXR Line"; Id: Integer)
    begin
        Line.Init();
        Line.Id := Id;
        Line.DocType := Line.DocType::"Order";
        Line.IsHist := true;
        Line.Insert();
    end;

    local procedure Remove(var Line: Record "XA HXR Line"; Id: Integer)
    begin
        Line.Get(Id);
        Line.Delete();
    end;
}

codeunit 88642 "XA HXR Subscribers"
{
    [EventSubscriber(ObjectType::Page, Page::"XA HXR Host", 'OnOpened', '', false, false)]
    local procedure OnHostOpened()
    var
        Log: Codeunit "XA HXR Log";
    begin
        Log.Add('E');
    end;

    [EventSubscriber(ObjectType::Page, Page::"XA HXR Host", 'OnBody', '', false, false)]
    local procedure OnHostBody(var Line: Record "XA HXR Line"; Body: Text)
    var
        Lib: Codeunit "XA HXR Body";
    begin
        Lib.Run(Line, Body);
    end;
}

page 88640 "XA HXR Host"
{
    PageType = Worksheet;
    SourceTable = "XA HXR Line";
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(BaseCtl; BaseText)
            {
                ApplicationArea = All;

                trigger OnValidate()
                var
                    Lib: Codeunit "XA HXR Body";
                begin
                    Lib.Run(Rec, BaseText);
                end;
            }
            field(SubCtl; SubText)
            {
                ApplicationArea = All;

                trigger OnValidate()
                begin
                    OnBody(Rec, SubText);
                end;
            }
            repeater(Lines)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
                field(DocCtl; Rec.DocType) { ApplicationArea = All; }
                field(HistCtl; Rec.IsHist) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Fill)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.Fill();
                    Rec.FindFirst();
                    CurrPage.Update(false);
                end;
            }
            action(Nop)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                end;
            }
            action(ShowId)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "XA HXR Log";
                begin
                    Log.Add('S' + Format(Rec.Id));
                end;
            }
            action(ModifyRec)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.IsHist := true;
                    Rec.Modify();
                end;
            }
            action(MoveRec)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.FindFirst();
                end;
            }
            action(UpdatePage)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Update(false);
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Fill();
        Rec.Get(30);
        OnOpened();
    end;

    var
        BaseText: Text;
        SubText: Text;

    [IntegrationEvent(false, false)]
    local procedure OnOpened()
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnBody(var Line: Record "XA HXR Line"; Body: Text)
    begin
    end;
}
