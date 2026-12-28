table 50110 "NB Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Txt; Text[50]) { trigger OnValidate() begin Log.Add('V.Txt ' + Txt); Own := 'own'; end; }
        field(3; Num; Integer) { trigger OnValidate() begin Log.Add('V.Num ' + Format(Num)); end; }
        field(4; Tim; Time) { trigger OnValidate() begin Log.Add('V.Tim ' + Format(Tim, 0, 9)); end; }
        field(5; Rel; Code[20]) { TableRelation = "NB Rel"; }
        field(6; Bin; RecordId) { trigger OnValidate() begin Log.Add('V.Bin'); end; }
        field(7; Own; Text[50]) { }
        field(8; Pln; Time) { }
        field(9; Cnt; Integer) { }
    }
    keys { key(PK; Id) { } }
    var
        Log: Codeunit "NB Log";
}

table 50111 "NB Rel"
{
    fields { field(1; Code; Code[20]) { } }
    keys { key(PK; Code) { } }
}

table 50112 "NB Doc"
{
    TableType = Temporary;
    fields { field(1; Id; Integer) { } field(2; Data; Blob) { } }
    keys { key(PK; Id) { } }
}

tableextension 50110 "NB Base Ext" extends "NB Base Row"
{
    fields
    {
        modify(Txt)
        {
            trigger OnBeforeValidate() begin Log.Add('XB.Txt ' + Txt); end;
            trigger OnAfterValidate() begin Log.Add('XA.Txt ' + Txt); end;
        }
        modify(Rel) { TableRelation = "NB Rel"; }
    }
    var
        Log: Codeunit "NB Log";
}

codeunit 50110 "NB Log"
{
    SingleInstance = true;
    var
        Trace: Text;
        TheField: Text;
        TheMode: Integer;

    procedure Reset(NewField: Text; NewMode: Integer)
    begin
        Trace := '';
        TheField := NewField;
        TheMode := NewMode;
    end;

    procedure Add(Line: Text) begin Trace += Line + ', '; end;
    procedure Assigned(FieldName: Text; Value: Text) begin Add('A.' + FieldName + ' ' + Value); end;
    procedure ModeOf(FieldName: Text): Integer begin if FieldName = TheField then exit(TheMode); end;
    procedure Get(): Text begin exit(Trace); end;
}
