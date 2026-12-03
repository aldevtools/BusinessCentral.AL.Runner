table 51900 "NXA Row"
{
    fields
    {
        field(1; Code; Code[10]) { }
        field(2; Name; Text[30]) { }
    }
    keys
    {
        key(PK; Code) { Clustered = true; }
    }

    trigger OnRename()
    begin
        if Log.GetMode() = 'mutate' then
            MutX();
        if Log.GetMode() = 'direct' then
            xRec.Name := 'TD';
    end;

    procedure ReadX()
    begin
        Log.AddText('P.X x=' + xRec.Code + '/' + xRec.Name);
    end;

    procedure MutX()
    begin
        xRec.Name := 'PM';
    end;

    procedure FiltX()
    begin
        xRec.SetRange(Code, 'ZZ');
    end;

    var
        Log: Codeunit "NXA Log";
}

tableextension 51901 "NXA Row Ext" extends "NXA Row"
{
    trigger OnBeforeInsert()
    begin
        Log.Add('E.BI', xRec);
    end;

    trigger OnBeforeModify()
    begin
        Log.Add('E.BM', xRec);
    end;

    trigger OnBeforeDelete()
    begin
        Log.Add('E.BD', xRec);
    end;

    var
        Log: Codeunit "NXA Log";
}

codeunit 51902 "NXA Log"
{
    SingleInstance = true;

    var
        Lines: List of [Text];
        Mode: Text;
        Kept: Variant;

    procedure Reset()
    begin
        Clear(Lines);
        Mode := '';
    end;

    procedure SetMode(Value: Text)
    begin
        Mode := Value;
    end;

    procedure GetMode(): Text
    begin
        exit(Mode);
    end;

    procedure AddText(Value: Text)
    begin
        Lines.Add(Value);
    end;

    // The read of corpus PR 1864 (XRecWholeObjects.al Fmt): RecordRef.GetTable of the Variant, Number, Field, FieldRef.Value.
    procedure Add(Site: Text; X: Variant)
    var
        RecRef: RecordRef;
        FieldRef: FieldRef;
        Result: Text;
    begin
        if Mode = 'keep' then begin
            Kept := X;
            exit;
        end;
        RecRef.GetTable(X);
        if Mode = 'filters' then begin
            Lines.Add(Site + ' f=' + RecRef.GetFilters());
            exit;
        end;
        Result := Site + ' n=' + Format(RecRef.Number) + ' x=';
        FieldRef := RecRef.Field(1);
        Result += Format(FieldRef.Value) + '/';
        FieldRef := RecRef.Field(2);
        Result += Format(FieldRef.Value);
        Lines.Add(Result);
    end;

    procedure AddKept(Site: Text)
    begin
        Mode := '';
        Add(Site, Kept);
    end;

    procedure Text() Result: Text
    var
        L: Text;
    begin
        foreach L in Lines do begin
            if Result <> '' then
                Result += ';';
            Result += L;
        end;
    end;
}

// No OnRename trigger, no table extension, no rename event subscriber (corpus PR 1876 RenameLayout_Row_TrigNo_ExtNo_SubsNo).
table 51904 "NXA Plain"
{
    fields
    {
        field(1; Code; Code[10]) { }
        field(2; Name; Text[30]) { }
    }
    keys
    {
        key(PK; Code) { Clustered = true; }
    }

    procedure ReadX()
    begin
        Log.AddText('P.X x=' + xRec.Code + '/' + xRec.Name);
    end;

    var
        Log: Codeunit "NXA Log";
}
