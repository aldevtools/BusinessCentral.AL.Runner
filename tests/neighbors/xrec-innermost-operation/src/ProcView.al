table 50108 "XN View Row"
{
    fields { field(1; Id; Integer) { } field(2; Serial; Integer) { } field(3; Name; Text[20]) { } }
    keys { key(PK; Id) { Clustered = true; } key(ByName; Name) { } }

    trigger OnInsert() begin end;
    trigger OnDelete() begin end;

    /// What a procedure that reads xRec with one record method sees.
    procedure Look(What: Text): Text
    var
        Other: Record "XN View Row";
        Reader: Codeunit "XN View Reader";
        Ref: RecordRef;
        N: Integer;
    begin
        case What of
            'Filters': exit(xRec.GetFilters());
            'GetFilter': exit(xRec.GetFilter(Serial));
            'HasFilter': exit(Format(xRec.HasFilter(), 0, 9));
            'CurrentKey': exit(xRec.CurrentKey());
            'Count': exit(Format(xRec.Count()));
            'IsEmpty': exit(Format(xRec.IsEmpty(), 0, 9));
            'FindSet': begin if xRec.FindSet() then repeat N += xRec.Serial; until xRec.Next() = 0; exit(Format(N)); end;
            'Next': begin N := xRec.Next(); exit(Format(N) + '/' + Format(xRec.Serial)); end;
            'Assign': begin Other := xRec; exit(Format(Other.Serial) + '/' + Other.GetFilters()); end;
            'Copy': begin Other.Copy(xRec); exit(Format(Other.Serial) + '/' + Other.GetFilters()); end;
            'CopyFilters': begin Other.CopyFilters(xRec); exit(Other.GetFilters()); end;
            'Transfer': begin Other.TransferFields(xRec); exit(Format(Other.Serial)); end;
            'RecordRef': begin Ref.GetTable(xRec); exit(Format(Ref.Field(2).Value()) + '/' + Ref.GetFilters()); end;
            'ByValue': exit(Reader.ByValue(xRec));
            'ByVar': exit(Reader.ByVar(xRec));
            'GetView': exit(xRec.GetView());
            'GetPosition': exit(xRec.GetPosition());
            'SetRange': begin xRec.SetRange(Serial, 1, 99); exit(xRec.GetFilters() + '/' + Rec.GetFilters()); end;
            'FieldNo': exit(Format(xRec.FieldNo(Serial)) + '/' + xRec.TableName());
            'Reread': begin N := xRec.Serial; if xRec.Get(9) then; exit(Format(N) + '/' + Format(xRec.Serial)); end;
        end;
    end;
}
tableextension 50109 "XN View Row Ext" extends "XN View Row"
{
    trigger OnBeforeInsert() var Mode: Codeunit "XN View Mode"; begin if Mode.At('BI') then Mode.Note(Rec.Look(Mode.What())); end;
    trigger OnAfterInsert() var Mode: Codeunit "XN View Mode"; begin if Mode.At('AI') then Mode.Note(Rec.Look(Mode.What())); end;
    trigger OnBeforeDelete() var Mode: Codeunit "XN View Mode"; begin if Mode.At('BD') then Mode.Note(Rec.Look(Mode.What())); end;
    trigger OnAfterDelete() var Mode: Codeunit "XN View Mode"; begin if Mode.At('AD') then Mode.Note(Rec.Look(Mode.What())); end;
}
codeunit 50111 "XN View Mode"
{
    SingleInstance = true;
    var Where, Act, Seen : Text;
    procedure Start(NewWhere: Text; NewAct: Text) begin Where := NewWhere; Act := NewAct; Seen := 'nothing'; end;
    procedure At(Here: Text): Boolean begin exit(Where = Here); end;
    procedure What(): Text begin exit(Act); end;
    procedure Note(Text: Text) begin Seen := Text; end;
    procedure Result(): Text begin exit(Seen); end;
}
codeunit 50112 "XN View Reader"
{
    procedure ByValue(R: Record "XN View Row"): Text begin exit(Format(R.Serial) + '/' + R.GetFilters()); end;
    procedure ByVar(var R: Record "XN View Row"): Text begin exit(Format(R.Serial) + '/' + R.GetFilters() + '/' + Format(R.Count())); end;
}
codeunit 50113 "XN View Tests"
{
    Subtype = Test;
    [Test] procedure BI_Filters() begin Check('BI', 'Filters', 'Serial: 40..50'); end;
    [Test] procedure BI_GetFilter() begin Check('BI', 'GetFilter', '40..50'); end;
    [Test] procedure BI_HasFilter() begin Check('BI', 'HasFilter', 'true'); end;
    [Test] procedure BI_CurrentKey() begin Check('BI', 'CurrentKey', 'Name'); end;
    [Test] procedure BI_Count() begin Check('BI', 'Count', '1'); end;
    [Test] procedure BI_IsEmpty() begin Check('BI', 'IsEmpty', 'false'); end;
    [Test] procedure BI_FindSet() begin Check('BI', 'FindSet', '45'); end;
    [Test] procedure BI_Next() begin Check('BI', 'Next', '1/45'); end;
    [Test] procedure BI_Assign() begin Check('BI', 'Assign', '42/'); end;
    [Test] procedure BI_Copy() begin Check('BI', 'Copy', '42/Serial: 40..50'); end;
    [Test] procedure BI_CopyFilters() begin Check('BI', 'CopyFilters', 'Serial: 40..50'); end;
    [Test] procedure BI_Transfer() begin Check('BI', 'Transfer', '42'); end;
    [Test] procedure BI_RecordRef() begin Check('BI', 'RecordRef', '42/Serial: 40..50'); end;
    [Test] procedure BI_ByValue() begin Check('BI', 'ByValue', '42/'); end;
    [Test] procedure BI_ByVar() begin Check('BI', 'ByVar', '42/Serial: 40..50/1'); end;
    [Test] procedure BI_GetView() begin Check('BI', 'GetView', 'VERSION(1) SORTING(Name) WHERE(Serial=FILTER(40..50))'); end;
    [Test] procedure BI_GetPosition() begin Check('BI', 'GetPosition', 'Id=CONST(1)'); end;
    [Test] procedure BI_SetRange() begin Check('BI', 'SetRange', 'Serial: 1..99/Serial: 1..99'); end;
    [Test] procedure BI_FieldNo() begin Check('BI', 'FieldNo', '2/XN View Row'); end;
    [Test] procedure BI_Reread() begin Check('BI', 'Reread', '42/45'); end;
    [Test] procedure AI_Filters() begin Check('AI', 'Filters', 'Serial: 40..50'); end;
    [Test] procedure AI_GetFilter() begin Check('AI', 'GetFilter', '40..50'); end;
    [Test] procedure AI_HasFilter() begin Check('AI', 'HasFilter', 'true'); end;
    [Test] procedure AI_CurrentKey() begin Check('AI', 'CurrentKey', 'Name'); end;
    [Test] procedure AI_Count() begin Check('AI', 'Count', '2'); end;
    [Test] procedure AI_IsEmpty() begin Check('AI', 'IsEmpty', 'false'); end;
    [Test] procedure AI_FindSet() begin Check('AI', 'FindSet', '87'); end;
    [Test] procedure AI_Next() begin Check('AI', 'Next', '1/45'); end;
    [Test] procedure AI_Assign() begin Check('AI', 'Assign', '42/'); end;
    [Test] procedure AI_Copy() begin Check('AI', 'Copy', '42/Serial: 40..50'); end;
    [Test] procedure AI_CopyFilters() begin Check('AI', 'CopyFilters', 'Serial: 40..50'); end;
    [Test] procedure AI_Transfer() begin Check('AI', 'Transfer', '42'); end;
    [Test] procedure AI_RecordRef() begin Check('AI', 'RecordRef', '42/Serial: 40..50'); end;
    [Test] procedure AI_ByValue() begin Check('AI', 'ByValue', '42/'); end;
    [Test] procedure AI_ByVar() begin Check('AI', 'ByVar', '42/Serial: 40..50/2'); end;
    [Test] procedure AI_GetView() begin Check('AI', 'GetView', 'VERSION(1) SORTING(Name) WHERE(Serial=FILTER(40..50))'); end;
    [Test] procedure AI_GetPosition() begin Check('AI', 'GetPosition', 'Id=CONST(1)'); end;
    [Test] procedure AI_SetRange() begin Check('AI', 'SetRange', 'Serial: 1..99/Serial: 1..99'); end;
    [Test] procedure AI_FieldNo() begin Check('AI', 'FieldNo', '2/XN View Row'); end;
    [Test] procedure AI_Reread() begin Check('AI', 'Reread', '42/45'); end;
    [Test] procedure BD_Filters() begin Check('BD', 'Filters', 'Serial: 40..50'); end;
    [Test] procedure BD_GetFilter() begin Check('BD', 'GetFilter', '40..50'); end;
    [Test] procedure BD_HasFilter() begin Check('BD', 'HasFilter', 'true'); end;
    [Test] procedure BD_CurrentKey() begin Check('BD', 'CurrentKey', 'Name'); end;
    [Test] procedure BD_Count() begin Check('BD', 'Count', '2'); end;
    [Test] procedure BD_IsEmpty() begin Check('BD', 'IsEmpty', 'false'); end;
    [Test] procedure BD_FindSet() begin Check('BD', 'FindSet', '87'); end;
    [Test] procedure BD_Next() begin Check('BD', 'Next', '1/45'); end;
    [Test] procedure BD_Assign() begin Check('BD', 'Assign', '42/'); end;
    [Test] procedure BD_Copy() begin Check('BD', 'Copy', '42/Serial: 40..50'); end;
    [Test] procedure BD_CopyFilters() begin Check('BD', 'CopyFilters', 'Serial: 40..50'); end;
    [Test] procedure BD_Transfer() begin Check('BD', 'Transfer', '42'); end;
    [Test] procedure BD_RecordRef() begin Check('BD', 'RecordRef', '42/Serial: 40..50'); end;
    [Test] procedure BD_ByValue() begin Check('BD', 'ByValue', '42/'); end;
    [Test] procedure BD_ByVar() begin Check('BD', 'ByVar', '42/Serial: 40..50/2'); end;
    [Test] procedure BD_GetView() begin Check('BD', 'GetView', 'VERSION(1) SORTING(Name) WHERE(Serial=FILTER(40..50))'); end;
    [Test] procedure BD_GetPosition() begin Check('BD', 'GetPosition', 'Id=CONST(1)'); end;
    [Test] procedure BD_SetRange() begin Check('BD', 'SetRange', 'Serial: 1..99/Serial: 1..99'); end;
    [Test] procedure BD_FieldNo() begin Check('BD', 'FieldNo', '2/XN View Row'); end;
    [Test] procedure BD_Reread() begin Check('BD', 'Reread', '42/45'); end;
    [Test] procedure AD_Filters() begin Check('AD', 'Filters', 'Serial: 40..50'); end;
    [Test] procedure AD_GetFilter() begin Check('AD', 'GetFilter', '40..50'); end;
    [Test] procedure AD_HasFilter() begin Check('AD', 'HasFilter', 'true'); end;
    [Test] procedure AD_CurrentKey() begin Check('AD', 'CurrentKey', 'Name'); end;
    [Test] procedure AD_Count() begin Check('AD', 'Count', '1'); end;
    [Test] procedure AD_IsEmpty() begin Check('AD', 'IsEmpty', 'false'); end;
    [Test] procedure AD_FindSet() begin Check('AD', 'FindSet', '45'); end;
    [Test] procedure AD_Next() begin Check('AD', 'Next', '1/45'); end;
    [Test] procedure AD_Assign() begin Check('AD', 'Assign', '42/'); end;
    [Test] procedure AD_Copy() begin Check('AD', 'Copy', '42/Serial: 40..50'); end;
    [Test] procedure AD_CopyFilters() begin Check('AD', 'CopyFilters', 'Serial: 40..50'); end;
    [Test] procedure AD_Transfer() begin Check('AD', 'Transfer', '42'); end;
    [Test] procedure AD_RecordRef() begin Check('AD', 'RecordRef', '42/Serial: 40..50'); end;
    [Test] procedure AD_ByValue() begin Check('AD', 'ByValue', '42/'); end;
    [Test] procedure AD_ByVar() begin Check('AD', 'ByVar', '42/Serial: 40..50/1'); end;
    [Test] procedure AD_GetView() begin Check('AD', 'GetView', 'VERSION(1) SORTING(Name) WHERE(Serial=FILTER(40..50))'); end;
    [Test] procedure AD_GetPosition() begin Check('AD', 'GetPosition', 'Id=CONST(1)'); end;
    [Test] procedure AD_SetRange() begin Check('AD', 'SetRange', 'Serial: 1..99/Serial: 1..99'); end;
    [Test] procedure AD_FieldNo() begin Check('AD', 'FieldNo', '2/XN View Row'); end;
    [Test] procedure AD_Reread() begin Check('AD', 'Reread', '42/45'); end;

    local procedure Check(Where: Text; What: Text; Expected: Text)
    var
        Row: Record "XN View Row";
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
