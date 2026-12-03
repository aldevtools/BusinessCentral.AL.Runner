// Neighbors of the composed xRec of records/running_call_xrec.rs `through_subscriber` and of the insert and delete gate of
// records/insert_delete_xrec.rs `ext_order_measured`: the event that hands the record to the subscriber raised from the
// field trigger directly, from a procedure of the table, from a codeunit; other event parameters; platform events; a
// by-value record; an Insert(true) with many extensions in one app.
table 51700 "NWX Row"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Name; Text[30])
        {
            trigger OnValidate()
            var
                IsHandled: Boolean;
            begin
                OnNameDirect(Rec, IsHandled);
            end;
        }
        field(3; Vat; Text[30])
        {
            trigger OnValidate()
            begin
                VatCheck();
            end;
        }
        field(4; Code2; Text[30])
        {
            trigger OnValidate()
            var
                Raiser: Codeunit "NWX Raiser";
            begin
                Raiser.Raise(Rec);
            end;
        }
        field(5; City; Text[30])
        {
            trigger OnValidate()
            var
                IsHandled: Boolean;
            begin
                OnCityByValue(Rec, IsHandled, CurrFieldNo);
            end;
        }
        field(6; Street; Text[30])
        {
            trigger OnValidate()
            begin
                OnStreetCopy(Rec);
            end;
        }
        field(7; Phone; Text[30])
        {
            trigger OnValidate()
            begin
                Rec.Modify(true);
            end;
        }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    local procedure VatCheck()
    var
        IsHandled: Boolean;
    begin
        OnBeforeVatCheck(Rec, IsHandled);
    end;

    procedure ReadX(): Text
    begin
        exit(xRec.Name + '/' + xRec.Vat + '/' + xRec.Code2 + '/' + xRec.City + '/' + xRec.Street + '/' + xRec.Phone);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnNameDirect(var Row: Record "NWX Row"; var IsHandled: Boolean)
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnBeforeVatCheck(var Row: Record "NWX Row"; var IsHandled: Boolean)
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnCityByValue(var Row: Record "NWX Row"; var IsHandled: Boolean; FieldNo: Integer)
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnStreetCopy(Row: Record "NWX Row")
    begin
    end;
}

codeunit 51701 "NWX Raiser"
{
    procedure Raise(var Row: Record "NWX Row")
    begin
        OnRaised(Row);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnRaised(var Row: Record "NWX Row")
    begin
    end;
}

codeunit 51702 "NWX Log"
{
    SingleInstance = true;

    var
        Got: Text;

    procedure Reset()
    begin
        Got := '';
    end;

    procedure Put(Value: Text)
    begin
        Got := Value;
    end;

    procedure Value(): Text
    begin
        exit(Got);
    end;
}

codeunit 51703 "NWX Subs"
{
    var
        Log: Codeunit "NWX Log";

    [EventSubscriber(ObjectType::Table, Database::"NWX Row", 'OnNameDirect', '', false, false)]
    local procedure NameDirect(var Row: Record "NWX Row"; var IsHandled: Boolean)
    begin
        Log.Put(Row.ReadX());
    end;

    [EventSubscriber(ObjectType::Table, Database::"NWX Row", 'OnBeforeVatCheck', '', false, false)]
    local procedure BeforeVat(var Row: Record "NWX Row"; var IsHandled: Boolean)
    begin
        Log.Put(Row.ReadX());
    end;

    [EventSubscriber(ObjectType::Table, Database::"NWX Row", 'OnCityByValue', '', false, false)]
    local procedure CityByValue(var Row: Record "NWX Row"; var IsHandled: Boolean; FieldNo: Integer)
    begin
        Log.Put(Row.ReadX());
    end;

    [EventSubscriber(ObjectType::Table, Database::"NWX Row", 'OnStreetCopy', '', false, false)]
    local procedure StreetCopy(Row: Record "NWX Row")
    begin
        Log.Put(Row.ReadX());
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NWX Raiser", 'OnRaised', '', false, false)]
    local procedure Raised(var Row: Record "NWX Row")
    begin
        Log.Put(Row.ReadX());
    end;

    [EventSubscriber(ObjectType::Table, Database::"NWX Row", 'OnBeforeModifyEvent', '', false, false)]
    local procedure BeforeModify(var Rec: Record "NWX Row"; var xRec: Record "NWX Row"; RunTrigger: Boolean)
    begin
        Log.Put(Rec.ReadX());
    end;
}

// Insert(true) on a table with five extensions in one app, one declaring OnInsert; and with two declaring it.
table 51710 "NWX Five"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Name; Text[30]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

tableextension 51711 "NWX Five A" extends "NWX Five"
{
    trigger OnInsert()
    var
        Log: Codeunit "NWX Log";
    begin
        Log.Put(xRec.Name);
    end;
}

tableextension 51712 "NWX Five B" extends "NWX Five"
{
    fields { field(51712; B; Integer) { } }
}

tableextension 51713 "NWX Five C" extends "NWX Five"
{
    fields { field(51713; C; Integer) { } }
}

tableextension 51714 "NWX Five D" extends "NWX Five"
{
    fields { field(51714; D; Integer) { } }
}

tableextension 51715 "NWX Five E" extends "NWX Five"
{
    fields { field(51715; E; Integer) { } }
}

table 51720 "NWX Two"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Name; Text[30]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

tableextension 51721 "NWX Two A" extends "NWX Two"
{
    trigger OnInsert()
    var
        Log: Codeunit "NWX Log";
    begin
        Log.Put(xRec.Name);
    end;
}

tableextension 51722 "NWX Two B" extends "NWX Two"
{
    trigger OnInsert()
    var
        Log: Codeunit "NWX Log";
    begin
        Log.Put(Log.Value() + '+' + xRec.Name);
    end;
}
