// A field OnValidate that reads xRec itself, nested in an extension's insert or delete trigger. Expected values are main's
// answers (d22a7b440d), and BC 28.5 answers the same (standalone app): the rows show that the head runs every method main runs.
table 50117 "XN Nv Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Serial; Integer) { }
        field(3; Name; Text[20]) { }
        field(4; Mirror; Integer)
        {
            trigger OnValidate()
            var
                Mode: Codeunit "XN View Mode";
                Reader: Codeunit "XN Nv Reader";
                Other: Record "XN Nv Row";
                Ref: RecordRef;
                N: Integer;
            begin
                case Mode.What() of
                    'Field': begin Mode.Note(Format(xRec.Serial)); end;
                    'Filters': begin Mode.Note(xRec.GetFilters()); end;
                    'HasFilter': begin Mode.Note(Format(xRec.HasFilter(), 0, 9)); end;
                    'CurrentKey': begin Mode.Note(xRec.CurrentKey()); end;
                    'Count': begin Mode.Note(Format(xRec.Count())); end;
                    'IsEmpty': begin Mode.Note(Format(xRec.IsEmpty(), 0, 9)); end;
                    'FindSet': begin if xRec.FindSet() then repeat N += xRec.Serial; until xRec.Next() = 0; Mode.Note(Format(N)); end;
                    'Copy': begin Other.Copy(xRec); Mode.Note(Format(Other.Serial) + '/' + Other.GetFilters()); end;
                    'RecordRef': begin Ref.GetTable(xRec); Mode.Note(Format(Ref.Field(2).Value()) + '/' + Ref.GetFilters()); end;
                    'ByVar': begin Mode.Note(Reader.ByVar(xRec)); end;
                    'GetView': begin Mode.Note(xRec.GetView()); end;
                    'GetPosition': begin Mode.Note(xRec.GetPosition()); end;
                    'RecordId': begin Mode.Note(Format(xRec.RecordId())); end;
                    'IsTemporary': begin Mode.Note(Format(xRec.IsTemporary(), 0, 9)); end;
                    'SetRange': begin xRec.SetRange(Serial, 1, 99); Mode.Note(xRec.GetFilters() + '/' + Rec.GetFilters()); end;
                    'Write': begin xRec.Serial := 7; Mode.Note(Format(xRec.Serial) + '/' + Format(Rec.Serial)); end;
                    'Clear': begin Clear(xRec); Mode.Note(Format(xRec.Serial)); end;
                end;
            end;
        }
    }
    keys { key(PK; Id) { Clustered = true; } key(ByName; Name) { } }

    trigger OnInsert() begin end;
    trigger OnDelete() begin end;
}
tableextension 50118 "XN Nv Row Ext" extends "XN Nv Row"
{
    trigger OnBeforeInsert() var Mode: Codeunit "XN View Mode"; begin if Mode.At('BI') then Rec.Validate(Mirror, 1); end;
    trigger OnAfterInsert() var Mode: Codeunit "XN View Mode"; begin if Mode.At('AI') then Rec.Validate(Mirror, 1); end;
    trigger OnBeforeDelete() var Mode: Codeunit "XN View Mode"; begin if Mode.At('BD') then Rec.Validate(Mirror, 1); end;
    trigger OnAfterDelete() var Mode: Codeunit "XN View Mode"; begin if Mode.At('AD') then Rec.Validate(Mirror, 1); end;
}
codeunit 50118 "XN Nv Reader"
{
    procedure ByVar(var R: Record "XN Nv Row"): Text begin exit(Format(R.Serial) + '/' + R.GetFilters() + '/' + Format(R.Count())); end;
}
codeunit 50119 "XN Nv Tests"
{
    Subtype = Test;
    [Test] procedure BI_Field() begin Check('BI', 'Field', '42'); end;
    [Test] procedure BI_Filters() begin Check('BI', 'Filters', 'Serial: 40..50'); end;
    [Test] procedure BI_HasFilter() begin Check('BI', 'HasFilter', 'true'); end;
    [Test] procedure BI_CurrentKey() begin Check('BI', 'CurrentKey', 'Name'); end;
    [Test] procedure BI_Count() begin Check('BI', 'Count', '1'); end;
    [Test] procedure BI_IsEmpty() begin Check('BI', 'IsEmpty', 'false'); end;
    [Test] procedure BI_FindSet() begin Check('BI', 'FindSet', '45'); end;
    [Test] procedure BI_Copy() begin Check('BI', 'Copy', '42/Serial: 40..50'); end;
    [Test] procedure BI_RecordRef() begin Check('BI', 'RecordRef', '42/Serial: 40..50'); end;
    [Test] procedure BI_ByVar() begin Check('BI', 'ByVar', '42/Serial: 40..50/1'); end;
    [Test] procedure BI_GetView() begin Check('BI', 'GetView', 'VERSION(1) SORTING(Name) WHERE(Serial=FILTER(40..50))'); end;
    [Test] procedure BI_GetPosition() begin Check('BI', 'GetPosition', 'Id=CONST(1)'); end;
    [Test] procedure BI_RecordId() begin Check('BI', 'RecordId', 'XN Nv Row: 1'); end;
    [Test] procedure BI_IsTemporary() begin Check('BI', 'IsTemporary', 'false'); end;
    [Test] procedure BI_SetRange() begin Check('BI', 'SetRange', 'Serial: 1..99/Serial: 1..99'); end;
    [Test] procedure BI_Write() begin Check('BI', 'Write', '7/42'); end;
    [Test] procedure BI_Clear() begin Check('BI', 'Clear', '0'); end;
    [Test] procedure AI_Field() begin Check('AI', 'Field', '42'); end;
    [Test] procedure AI_Filters() begin Check('AI', 'Filters', 'Serial: 40..50'); end;
    [Test] procedure AI_HasFilter() begin Check('AI', 'HasFilter', 'true'); end;
    [Test] procedure AI_CurrentKey() begin Check('AI', 'CurrentKey', 'Name'); end;
    [Test] procedure AI_Count() begin Check('AI', 'Count', '2'); end;
    [Test] procedure AI_IsEmpty() begin Check('AI', 'IsEmpty', 'false'); end;
    [Test] procedure AI_FindSet() begin Check('AI', 'FindSet', '87'); end;
    [Test] procedure AI_Copy() begin Check('AI', 'Copy', '42/Serial: 40..50'); end;
    [Test] procedure AI_RecordRef() begin Check('AI', 'RecordRef', '42/Serial: 40..50'); end;
    [Test] procedure AI_ByVar() begin Check('AI', 'ByVar', '42/Serial: 40..50/2'); end;
    [Test] procedure AI_GetView() begin Check('AI', 'GetView', 'VERSION(1) SORTING(Name) WHERE(Serial=FILTER(40..50))'); end;
    [Test] procedure AI_GetPosition() begin Check('AI', 'GetPosition', 'Id=CONST(1)'); end;
    [Test] procedure AI_RecordId() begin Check('AI', 'RecordId', 'XN Nv Row: 1'); end;
    [Test] procedure AI_IsTemporary() begin Check('AI', 'IsTemporary', 'false'); end;
    [Test] procedure AI_SetRange() begin Check('AI', 'SetRange', 'Serial: 1..99/Serial: 1..99'); end;
    [Test] procedure AI_Write() begin Check('AI', 'Write', '7/42'); end;
    [Test] procedure AI_Clear() begin Check('AI', 'Clear', '0'); end;
    [Test] procedure BD_Field() begin Check('BD', 'Field', '42'); end;
    [Test] procedure BD_Filters() begin Check('BD', 'Filters', 'Serial: 40..50'); end;
    [Test] procedure BD_HasFilter() begin Check('BD', 'HasFilter', 'true'); end;
    [Test] procedure BD_CurrentKey() begin Check('BD', 'CurrentKey', 'Name'); end;
    [Test] procedure BD_Count() begin Check('BD', 'Count', '2'); end;
    [Test] procedure BD_IsEmpty() begin Check('BD', 'IsEmpty', 'false'); end;
    [Test] procedure BD_FindSet() begin Check('BD', 'FindSet', '87'); end;
    [Test] procedure BD_Copy() begin Check('BD', 'Copy', '42/Serial: 40..50'); end;
    [Test] procedure BD_RecordRef() begin Check('BD', 'RecordRef', '42/Serial: 40..50'); end;
    [Test] procedure BD_ByVar() begin Check('BD', 'ByVar', '42/Serial: 40..50/2'); end;
    [Test] procedure BD_GetView() begin Check('BD', 'GetView', 'VERSION(1) SORTING(Name) WHERE(Serial=FILTER(40..50))'); end;
    [Test] procedure BD_GetPosition() begin Check('BD', 'GetPosition', 'Id=CONST(1)'); end;
    [Test] procedure BD_RecordId() begin Check('BD', 'RecordId', 'XN Nv Row: 1'); end;
    [Test] procedure BD_IsTemporary() begin Check('BD', 'IsTemporary', 'false'); end;
    [Test] procedure BD_SetRange() begin Check('BD', 'SetRange', 'Serial: 1..99/Serial: 1..99'); end;
    [Test] procedure BD_Write() begin Check('BD', 'Write', '7/42'); end;
    [Test] procedure BD_Clear() begin Check('BD', 'Clear', '0'); end;
    [Test] procedure AD_Field() begin Check('AD', 'Field', '42'); end;
    [Test] procedure AD_Filters() begin Check('AD', 'Filters', 'Serial: 40..50'); end;
    [Test] procedure AD_HasFilter() begin Check('AD', 'HasFilter', 'true'); end;
    [Test] procedure AD_CurrentKey() begin Check('AD', 'CurrentKey', 'Name'); end;
    [Test] procedure AD_Count() begin Check('AD', 'Count', '1'); end;
    [Test] procedure AD_IsEmpty() begin Check('AD', 'IsEmpty', 'false'); end;
    [Test] procedure AD_FindSet() begin Check('AD', 'FindSet', '45'); end;
    [Test] procedure AD_Copy() begin Check('AD', 'Copy', '42/Serial: 40..50'); end;
    [Test] procedure AD_RecordRef() begin Check('AD', 'RecordRef', '42/Serial: 40..50'); end;
    [Test] procedure AD_ByVar() begin Check('AD', 'ByVar', '42/Serial: 40..50/1'); end;
    [Test] procedure AD_GetView() begin Check('AD', 'GetView', 'VERSION(1) SORTING(Name) WHERE(Serial=FILTER(40..50))'); end;
    [Test] procedure AD_GetPosition() begin Check('AD', 'GetPosition', 'Id=CONST(1)'); end;
    [Test] procedure AD_RecordId() begin Check('AD', 'RecordId', 'XN Nv Row: 1'); end;
    [Test] procedure AD_IsTemporary() begin Check('AD', 'IsTemporary', 'false'); end;
    [Test] procedure AD_SetRange() begin Check('AD', 'SetRange', 'Serial: 1..99/Serial: 1..99'); end;
    [Test] procedure AD_Write() begin Check('AD', 'Write', '7/42'); end;
    [Test] procedure AD_Clear() begin Check('AD', 'Clear', '0'); end;

    local procedure Check(Where: Text; What: Text; Expected: Text)
    var
        Row: Record "XN Nv Row";
        Mode: Codeunit "XN View Mode";
        Got: Text;
    begin
        Mode.Start('', '');
        Row.DeleteAll();
        Row.Id := 9; Row.Serial := 45; Row.Name := 'OLD'; Row.Insert();
        Clear(Row);
        Row.Id := 1; Row.Serial := 42; Row.Name := 'A';
        if CopyStr(Where, 2, 1) = 'D' then Row.Insert();
        Row.SetRange(Serial, 40, 50);
        Row.SetCurrentKey(Name);
        Mode.Start(Where, What);
        if CopyStr(Where, 2, 1) = 'D' then Row.Delete(true) else Row.Insert(true);
        Got := Mode.Result();
        if Got <> Expected then Error('got ' + Got);
    end;
}
