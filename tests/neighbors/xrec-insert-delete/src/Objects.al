// Neighbors of the xRec call shape of records/insert_delete_xrec.rs (corpus PR 1794): every extension trigger logs xRec. The
// extension declares the six insert and delete triggers, as every extension of the probe does.
table 50900 "NXI Row"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Serial; Integer) { }
        field(3; Name; Text[30]) { }
    }
    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
    trigger OnInsert()
    var
        Log: Codeunit "NXI Log";
    begin
        Log.Add('T.OnInsert x=' + Log.Fmt(xRec."Entry No.", xRec.Serial, xRec.Name));
        if Log.GetMode() = 'nested' then
            Log.InsertOther();
    end;

    procedure ReadXRec(): Text
    var
        Log: Codeunit "NXI Log";
    begin
        exit(Log.Fmt(xRec."Entry No.", xRec.Serial, xRec.Name));
    end;

    procedure ReadXRecFilters(): Text
    begin
        exit(xRec.GetFilters());
    end;
}

tableextension 50901 "NXI Row Ext" extends "NXI Row"
{
    trigger OnBeforeInsert()
    begin
        Probe('E.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        Probe('E.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        Probe('E.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        Probe('E.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        Probe('E.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        Probe('E.OnAfterDelete');
    end;

    trigger OnAfterModify()
    begin
        Probe('E.OnAfterModify');
    end;

    local procedure Probe(TriggerName: Text)
    var
        Log: Codeunit "NXI Log";
        Other: Record "NXI Row";
        Helper: Codeunit "NXI Helper";
    begin
        case Log.GetMode() of
            'fieldwrite':
                xRec.Name := 'W';
            'setrange':
                xRec.SetRange(Serial, 1, 2);
            'copyfrom':
                Other := xRec;
            'procfilters':
                Log.Add(ReadXRecFilters());
            'varparam':
                Log.Add(Helper.ReadVar(xRec));
            'format':
                Log.Add(Format(xRec));
            'findfirst':
                if xRec.FindFirst() then;
        end;
        Log.Add(TriggerName + ' x=' + Log.Fmt(xRec."Entry No.", xRec.Serial, xRec.Name) + ' rp=' + ReadXRec());
    end;
}

table 50902 "NXI Three"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Name; Text[30]) { }
    }
    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

tableextension 50903 "NXI Three A" extends "NXI Three"
{
    trigger OnAfterInsert()
    var
        Log: Codeunit "NXI Log";
    begin
        Log.Add('A x=' + xRec.Name);
    end;
}

tableextension 50904 "NXI Three B" extends "NXI Three" { }

tableextension 50905 "NXI Three C" extends "NXI Three" { }

table 50906 "NXI Starter"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
    }
    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
    trigger OnInsert()
    var
        Row: Record "NXI Row";
    begin
        Row."Entry No." := 70;
        Row.Name := 'FROMTRIGGER';
        Row.Insert(true);
    end;
}

codeunit 50907 "NXI Log"
{
    SingleInstance = true;
    var
        Lines: Text;
        Mode: Text;

    procedure Add(Line: Text)
    begin
        Lines += Line + '|';
    end;

    procedure Get(): Text
    begin
        exit(Lines);
    end;

    procedure Reset(NewMode: Text)
    begin
        Lines := '';
        Mode := NewMode;
    end;

    procedure GetMode(): Text
    begin
        exit(Mode);
    end;

    procedure Fmt(EntryNo: Integer; Serial: Integer; Name: Text): Text
    begin
        exit(Format(EntryNo) + '/' + Format(Serial) + '/' + Name);
    end;

    procedure InsertOther()
    var
        Row: Record "NXI Row";
    begin
        Row."Entry No." := 80;
        Row.Name := 'NESTED';
        Row.Insert(true);
    end;
}

codeunit 50908 "NXI Helper"
{
    procedure ReadVar(var X: Record "NXI Row"): Text
    begin
        exit('var=' + X.Name);
    end;

    [TryFunction]
    procedure TryInsert(var Row: Record "NXI Row")
    begin
        Row.Insert(true);
    end;
}

codeunit 50909 "NXI Subscribers"
{
    [EventSubscriber(ObjectType::Table, Database::"NXI Row", 'OnBeforeInsertEvent', '', false, false)]
    local procedure RowBeforeInsert(var Rec: Record "NXI Row"; RunTrigger: Boolean)
    var
        Log: Codeunit "NXI Log";
        Row: Record "NXI Row";
    begin
        case Log.GetMode() of
            'subwrite':
                Rec.Name := 'SUBW';
            'subdirect':
                Log.Add('S rp=' + Rec.ReadXRec());
            'subinsert':
                if Rec."Entry No." = 1 then begin
                    Row."Entry No." := 90;
                    Row.Name := 'FROMSUB';
                    Row.Insert(true);
                end;
        end;
    end;
}
