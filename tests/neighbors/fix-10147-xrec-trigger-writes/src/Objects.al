// Objects of the neighbor app of xrec-one-per-operation clause (3) (al-vm records/xrec_operation.rs): the table's own OnInsert
// or OnDelete writes a field of xRec, and the table extension's later triggers read xRec through a Variant and
// RecordRef.GetTable. "NXW Row" has the layout of the served cells (one extension with the six insert and delete triggers,
// one manual subscriber per table event); "NXW Few" an extension with fewer triggers; "NXW Whole" an own trigger that
// writes xRec in other ways than a field assignment.
table 51910 "NXW Row"
{
    DataClassification = CustomerContent;

    fields
    {
        field(1; K; Code[10]) { }
        field(2; FldA; Code[10]) { }
        field(3; FldB; Integer) { }
        field(4; FldC; Code[10]) { }
    }

    keys
    {
        key(PK; K) { Clustered = true; }
    }

    var
        Log: Codeunit "NXW Log";

    trigger OnInsert()
    begin
        Log.Site('T.I', xRec);
        case Log.Write() of
            'C':
                xRec.FldC := 'TW';
            'AC':
                begin
                    xRec.FldA := 'TW';
                    xRec.FldC := 'TW';
                end;
            'B':
                xRec.FldB := 99;
            'K':
                xRec.K := 'TW';
        end;
    end;

    trigger OnDelete()
    begin
        Log.Site('T.D', xRec);
        if Log.Write() = 'C' then
            xRec.FldC := 'TW';
    end;

    procedure ReadX()
    begin
        Log.Add('P.X ' + xRec.FldC);
    end;
}

tableextension 51911 "NXW Row Ext" extends "NXW Row"
{
    var
        Log: Codeunit "NXW Log";

    trigger OnBeforeInsert()
    begin
        Log.Site('E.BI', xRec);
    end;

    trigger OnInsert()
    begin
        Log.Site('E.I', xRec);
        case Log.Read() of
            'Field':
                Log.Add('f=' + xRec.FldC);
            'Format':
                Log.Add(Format(xRec));
            'Proc':
                Rec.ReadX();
            'Count':
                Log.SiteCount(xRec);
            'Keep', 'KeepReadAfter':
                Log.Keep(xRec);
            'ReadKept':
                Log.ReadKept();
        end;
    end;

    trigger OnAfterInsert()
    begin
        Log.Site('E.AI', xRec);
        if Log.Read() = 'KeepReadAfter' then
            Log.ReadKept();
    end;

    trigger OnBeforeDelete()
    begin
        Log.Site('E.BD', xRec);
    end;

    trigger OnDelete()
    begin
        Log.Site('E.D', xRec);
    end;

    trigger OnAfterDelete()
    begin
        Log.Site('E.AD', xRec);
    end;
}

table 51912 "NXW Few"
{
    DataClassification = CustomerContent;

    fields
    {
        field(1; K; Code[10]) { }
        field(2; FldA; Code[10]) { }
        field(3; FldB; Integer) { }
        field(4; FldC; Code[10]) { }
    }

    keys
    {
        key(PK; K) { Clustered = true; }
    }

    var
        Log: Codeunit "NXW Log";

    trigger OnInsert()
    begin
        Log.Site('T.I', xRec);
        if Log.Write() = 'C' then
            xRec.FldC := 'TW';
    end;
}

tableextension 51913 "NXW Few Ext" extends "NXW Few"
{
    var
        Log: Codeunit "NXW Log";

    trigger OnInsert()
    begin
        Log.Site('E.I', xRec);
    end;

    trigger OnAfterInsert()
    begin
        Log.Site('E.AI', xRec);
    end;
}

table 51914 "NXW Whole"
{
    DataClassification = CustomerContent;

    fields
    {
        field(1; K; Code[10]) { }
        field(2; FldA; Code[10]) { }
        field(3; FldB; Integer) { }
        field(4; FldC; Code[10]) { }
    }

    keys
    {
        key(PK; K) { Clustered = true; }
    }

    var
        Log: Codeunit "NXW Log";

    trigger OnInsert()
    begin
        Log.Site('T.I', xRec);
        case Log.Write() of
            'C':
                xRec.FldC := 'TW';
            'Assign':
                xRec := Rec;
            'Init':
                xRec.Init();
            'Var':
                Log.WriteVar(xRec);
            'Proc':
                WriteX();
        end;
    end;

    local procedure WriteX()
    begin
        xRec.FldC := 'TW';
    end;
}

tableextension 51915 "NXW Whole Ext" extends "NXW Whole"
{
    var
        Log: Codeunit "NXW Log";

    trigger OnBeforeInsert()
    begin
        Log.Site('E.BI', xRec);
    end;

    trigger OnInsert()
    begin
        Log.Site('E.I', xRec);
    end;

    trigger OnAfterInsert()
    begin
        Log.Site('E.AI', xRec);
    end;

    trigger OnBeforeDelete()
    begin
        Log.Site('E.BD', xRec);
    end;

    trigger OnDelete()
    begin
        Log.Site('E.D', xRec);
    end;

    trigger OnAfterDelete()
    begin
        Log.Site('E.AD', xRec);
    end;
}

codeunit 51916 "NXW Log"
{
    SingleInstance = true;

    var
        Lines: Text;
        WriteMode: Text;
        ReadMode: Text;
        Kept: Variant;

    procedure Reset()
    begin
        Lines := '';
        WriteMode := '';
        ReadMode := '';
        Clear(Kept);
    end;

    procedure SetWrite(Mode: Text)
    begin
        WriteMode := Mode;
    end;

    procedure Write(): Text
    begin
        exit(WriteMode);
    end;

    procedure SetRead(Mode: Text)
    begin
        ReadMode := Mode;
    end;

    procedure Read(): Text
    begin
        exit(ReadMode);
    end;

    procedure Site(SiteName: Text; X: Variant)
    begin
        Add(SiteName + ' x=' + Fmt(X));
    end;

    procedure SiteCount(X: Variant)
    var
        RecRef: RecordRef;
    begin
        RecRef.GetTable(X);
        Add('n=' + Format(RecRef.Count()));
    end;

    procedure Keep(X: Variant)
    begin
        Kept := X;
    end;

    procedure ReadKept()
    begin
        Add('k=' + Fmt(Kept));
    end;

    procedure WriteVar(var X: Record "NXW Whole")
    begin
        X.FldC := 'TW';
    end;

    procedure Add(Line: Text)
    begin
        if Lines <> '' then
            Lines += ';';
        Lines += Line;
    end;

    procedure Text(): Text
    begin
        exit(Lines);
    end;

    local procedure Fmt(V: Variant) Result: Text
    var
        RecRef: RecordRef;
        FieldRef: FieldRef;
        FieldNo: Integer;
    begin
        RecRef.GetTable(V);
        for FieldNo := 1 to 4 do begin
            if FieldNo > 1 then
                Result += '/';
            FieldRef := RecRef.Field(FieldNo);
            Result += Format(FieldRef.Value);
        end;
    end;
}

codeunit 51917 "NXW Subs"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Table, Database::"NXW Row", 'OnBeforeInsertEvent', '', false, false)]
    local procedure RowOnBeforeInsert(var Rec: Record "NXW Row"; RunTrigger: Boolean)
    begin
    end;

    [EventSubscriber(ObjectType::Table, Database::"NXW Row", 'OnAfterInsertEvent', '', false, false)]
    local procedure RowOnAfterInsert(var Rec: Record "NXW Row"; RunTrigger: Boolean)
    begin
    end;

    [EventSubscriber(ObjectType::Table, Database::"NXW Row", 'OnBeforeDeleteEvent', '', false, false)]
    local procedure RowOnBeforeDelete(var Rec: Record "NXW Row"; RunTrigger: Boolean)
    begin
    end;

    [EventSubscriber(ObjectType::Table, Database::"NXW Row", 'OnAfterDeleteEvent', '', false, false)]
    local procedure RowOnAfterDelete(var Rec: Record "NXW Row"; RunTrigger: Boolean)
    begin
    end;

    [EventSubscriber(ObjectType::Table, Database::"NXW Few", 'OnBeforeInsertEvent', '', false, false)]
    local procedure FewOnBeforeInsert(var Rec: Record "NXW Few"; RunTrigger: Boolean)
    begin
    end;

    [EventSubscriber(ObjectType::Table, Database::"NXW Few", 'OnAfterInsertEvent', '', false, false)]
    local procedure FewOnAfterInsert(var Rec: Record "NXW Few"; RunTrigger: Boolean)
    begin
    end;

    [EventSubscriber(ObjectType::Table, Database::"NXW Whole", 'OnBeforeInsertEvent', '', false, false)]
    local procedure WholeOnBeforeInsert(var Rec: Record "NXW Whole"; RunTrigger: Boolean)
    begin
    end;

    [EventSubscriber(ObjectType::Table, Database::"NXW Whole", 'OnAfterInsertEvent', '', false, false)]
    local procedure WholeOnAfterInsert(var Rec: Record "NXW Whole"; RunTrigger: Boolean)
    begin
    end;
}
