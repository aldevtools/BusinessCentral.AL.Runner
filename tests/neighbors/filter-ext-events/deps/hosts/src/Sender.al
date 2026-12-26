// Objects of corpus PR 2919 (codeunit "XA HXS Snd Tests"): the table, part and log of HxsXaObjects.al and the page of HxsSndXaObjects.al.
// Objects of tests/al-language/testpage/filters/ExtendedWorksheetEventSiteTests.al (al-runner issue 8230).

enum 99166 "XA HXS Doc"
{
    Extensible = false;

    value(0; Quote) { Caption = 'Quote'; }
    value(1; "Order") { Caption = 'Order'; }
    value(2; "Return Order") { Caption = 'Return Order'; }
}

codeunit 99166 "XA HXS Log"
{
    SingleInstance = true;

    var
        Entries: Text;

    procedure Add(Entry: Text)
    begin
        Entries += Entry + ';';
    end;

    procedure Take() Result: Text
    begin
        Result := Entries;
        Entries := '';
    end;
}

table 99166 "XA HXS Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; DocType; Enum "XA HXS Doc") { }
        field(3; IsHist; Boolean) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

page 99166 "XA HXS Part"
{
    PageType = CardPart;
    SourceTable = "XA HXS Line";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
            field(DocCtl; Rec.DocType) { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "XA HXS Log";
    begin
        Log.Add('P:' + Format(Rec.Id));
    end;
}

page 99159 "XA HXS ExtSnd"
{
    PageType = Worksheet;
    SourceTable = "XA HXS Line";
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
                field(DocCtl; Rec.DocType) { ApplicationArea = All; }
                field(HistCtl; Rec.IsHist) { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(InfoPart; "XA HXS Part")
            {
                ApplicationArea = All;
                SubPageLink = Id = field(Id);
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
                var
                    Info: Record "XA HXS Line";
                    I: Integer;
                begin
                    for I := 1 to 6 do begin
                        Rec.Init();
                        Rec.Id := I;
                        Rec.DocType := Enum::"XA HXS Doc".FromInteger((I - 1) mod 3);
                        Rec.IsHist := I mod 3 = 0;
                        Rec.Insert();
                        Info := Rec;
                        Info.Insert();
                    end;
                    Rec.FindFirst();
                    CurrPage.Update(false);
                end;
            }
        }
    }
}
