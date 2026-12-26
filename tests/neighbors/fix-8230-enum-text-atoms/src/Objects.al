// Own neighbor app: the shapes next to the text rule of TestPage.Filter.SetFilter on an Enum field.
enum 50100 "EA Doc"
{
    Extensible = true;

    value(0; Quote) { Caption = 'Quote'; }
    value(1; "Order") { Caption = 'Order'; }
    value(2; Mock) { Caption = 'Mock Document'; }
    value(3; "Blanket Order") { Caption = 'Blanket Order'; }
}

table 50101 "EA Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; DocType; Enum "EA Doc") { }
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
            Rec.Id := I;
            Rec.DocType := "EA Doc".FromInteger((I - 1) mod 4);
            Rec.Insert();
        end;
    end;
}

codeunit 50102 "EA Fill"
{
    procedure Rows()
    var
        Line: Record "EA Line";
    begin
        Line.Fill();
    end;
}
