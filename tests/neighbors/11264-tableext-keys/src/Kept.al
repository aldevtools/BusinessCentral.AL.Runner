// Shapes next to issue 11264 that BC compiles: the app must run as on main. Clustered, Unique, AutoIncrement and
// SqlTimestamp stand in a table; a table extension's key, field and modify carry the properties they do take.
table 50100 "N11264 Base"
{
    fields
    {
        field(1; Id; Integer) { AutoIncrement = true; }
        field(2; Code; Code[10]) { }
        field(3; Stamp; BigInteger) { SqlTimestamp = true; }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(ByCode; Code) { Unique = true; }
    }
}

tableextension 50100 "N11264 Ext" extends "N11264 Base"
{
    fields
    {
        field(50100; Extra; Integer) { Caption = 'Extra'; }
        field(50101; Other; Integer) { }
        modify(Id) { Caption = 'Modified'; }
        modify(Stamp) { Caption = 'Stamped'; }
    }
    keys
    {
        key(ByExtra; Extra) { MaintainSqlIndex = false; MaintainSiftIndex = false; Description = 'x'; }
        key(ByOther; Other) { }
    }
}

codeunit 50100 "N11264 Kept"
{
    Subtype = Test;

    [Test]
    procedure TableKeyWithClusteredAndUnique()
    var
        Row: Record "N11264 Base";
    begin
        Row.Code := 'A';
        Row.Insert();
        Row.SetCurrentKey(Code);
        if not Row.FindFirst() then
            Error('no row');
    end;

    [Test]
    procedure ExtensionKeyWithAllowedProperties()
    var
        Row: Record "N11264 Base";
        Ref: RecordRef;
    begin
        Row.SetCurrentKey(Extra);
        if Row.CurrentKey() <> 'Extra' then
            Error('current key: %1', Row.CurrentKey());
        Ref.Open(Database::"N11264 Base");
        if Ref.KeyCount() <> 4 then
            Error('keys: %1', Ref.KeyCount());
    end;

    [Test]
    procedure ModifyWithAllowedProperties()
    var
        Row: Record "N11264 Base";
    begin
        if Row.FieldCaption(Id) + Row.FieldCaption(Stamp) <> 'ModifiedStamped' then
            Error('captions: %1 %2', Row.FieldCaption(Id), Row.FieldCaption(Stamp));
    end;
}
