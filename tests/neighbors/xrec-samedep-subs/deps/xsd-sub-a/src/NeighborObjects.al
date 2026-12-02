// Neighbor tables of the subscriber shapes (tests/neighbors/xrec-samedep-subs, NeighborTests.al): each is placed as the
// Sub tables of corpus PR 1812 (table and one extension in this app), and differs from them in its subscribers only.
// Each extension's OnBeforeInsert logs xRec.Name; OnBeforeModify and OnBeforeDelete log Rec's key and filters.

codeunit 78399 "XA NB Log"
{
    SingleInstance = true;
    var
        L: Text;
    procedure Add(T: Text) begin L += T + ';'; end;
    procedure Get(): Text begin exit(L); end;
    procedure Reset() begin L := ''; end;
}

table 78380 "XA NB OtherField"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Serial; Integer) { }
        field(3; Name; Text[30])
        {
            trigger OnValidate()
            begin
            end;
        }
    }
    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
        key(ByName; Name) { }
    }
}

tableextension 78389 "XA NB OtherField Ext" extends "XA NB OtherField"
{
    fields
    {
        modify(Name)
        {
            trigger OnBeforeValidate()
            begin
            end;
            trigger OnAfterValidate()
            begin
            end;
        }
    }
    trigger OnBeforeInsert()
    var
        Log: Codeunit "XA NB Log";
    begin
        Log.Add('BI x=' + xRec.Name);
    end;
    trigger OnBeforeModify()
    var
        Log: Codeunit "XA NB Log";
    begin
        Log.Add('BM rk=' + Rec.CurrentKey() + ' xk=' + xRec.CurrentKey());
    end;
    trigger OnBeforeDelete()
    var
        Log: Codeunit "XA NB Log";
    begin
        Log.Add('BD rf=' + Rec.GetFilters());
    end;
}

table 78381 "XA NB EmptyField"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Serial; Integer) { }
        field(3; Name; Text[30])
        {
            trigger OnValidate()
            begin
            end;
        }
    }
    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
        key(ByName; Name) { }
    }
}

tableextension 78390 "XA NB EmptyField Ext" extends "XA NB EmptyField"
{
    fields
    {
        modify(Name)
        {
            trigger OnBeforeValidate()
            begin
            end;
            trigger OnAfterValidate()
            begin
            end;
        }
    }
    trigger OnBeforeInsert()
    var
        Log: Codeunit "XA NB Log";
    begin
        Log.Add('BI x=' + xRec.Name);
    end;
    trigger OnBeforeModify()
    var
        Log: Codeunit "XA NB Log";
    begin
        Log.Add('BM rk=' + Rec.CurrentKey() + ' xk=' + xRec.CurrentKey());
    end;
    trigger OnBeforeDelete()
    var
        Log: Codeunit "XA NB Log";
    begin
        Log.Add('BD rf=' + Rec.GetFilters());
    end;
}

table 78382 "XA NB Manual"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Serial; Integer) { }
        field(3; Name; Text[30])
        {
            trigger OnValidate()
            begin
            end;
        }
    }
    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
        key(ByName; Name) { }
    }
}

tableextension 78391 "XA NB Manual Ext" extends "XA NB Manual"
{
    fields
    {
        modify(Name)
        {
            trigger OnBeforeValidate()
            begin
            end;
            trigger OnAfterValidate()
            begin
            end;
        }
    }
    trigger OnBeforeInsert()
    var
        Log: Codeunit "XA NB Log";
    begin
        Log.Add('BI x=' + xRec.Name);
    end;
    trigger OnBeforeModify()
    var
        Log: Codeunit "XA NB Log";
    begin
        Log.Add('BM rk=' + Rec.CurrentKey() + ' xk=' + xRec.CurrentKey());
    end;
    trigger OnBeforeDelete()
    var
        Log: Codeunit "XA NB Log";
    begin
        Log.Add('BD rf=' + Rec.GetFilters());
    end;
}

table 78383 "XA NB TwoSubs"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Serial; Integer) { }
        field(3; Name; Text[30])
        {
            trigger OnValidate()
            begin
            end;
        }
    }
    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
        key(ByName; Name) { }
    }
}

tableextension 78392 "XA NB TwoSubs Ext" extends "XA NB TwoSubs"
{
    fields
    {
        modify(Name)
        {
            trigger OnBeforeValidate()
            begin
            end;
            trigger OnAfterValidate()
            begin
            end;
        }
    }
    trigger OnBeforeInsert()
    var
        Log: Codeunit "XA NB Log";
    begin
        Log.Add('BI x=' + xRec.Name);
    end;
    trigger OnBeforeModify()
    var
        Log: Codeunit "XA NB Log";
    begin
        Log.Add('BM rk=' + Rec.CurrentKey() + ' xk=' + xRec.CurrentKey());
    end;
    trigger OnBeforeDelete()
    var
        Log: Codeunit "XA NB Log";
    begin
        Log.Add('BD rf=' + Rec.GetFilters());
    end;
}

table 78384 "XA NB OwnEvent"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Serial; Integer) { }
        field(3; Name; Text[30])
        {
            trigger OnValidate()
            begin
            end;
        }
    }
    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
        key(ByName; Name) { }
    }
    [IntegrationEvent(false, false)]
    procedure OnNbEvent()
    begin
    end;

}

tableextension 78393 "XA NB OwnEvent Ext" extends "XA NB OwnEvent"
{
    fields
    {
        modify(Name)
        {
            trigger OnBeforeValidate()
            begin
            end;
            trigger OnAfterValidate()
            begin
            end;
        }
    }
    trigger OnBeforeInsert()
    var
        Log: Codeunit "XA NB Log";
    begin
        Log.Add('BI x=' + xRec.Name);
    end;
    trigger OnBeforeModify()
    var
        Log: Codeunit "XA NB Log";
    begin
        Log.Add('BM rk=' + Rec.CurrentKey() + ' xk=' + xRec.CurrentKey());
    end;
    trigger OnBeforeDelete()
    var
        Log: Codeunit "XA NB Log";
    begin
        Log.Add('BD rf=' + Rec.GetFilters());
    end;
}

table 78385 "XA NB Raise"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Serial; Integer) { }
        field(3; Name; Text[30])
        {
            trigger OnValidate()
            begin
            end;
        }
    }
    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
        key(ByName; Name) { }
    }
}

tableextension 78394 "XA NB Raise Ext" extends "XA NB Raise"
{
    fields
    {
        modify(Name)
        {
            trigger OnBeforeValidate()
            begin
            end;
            trigger OnAfterValidate()
            begin
            end;
        }
    }
    trigger OnBeforeInsert()
    var
        Log: Codeunit "XA NB Log";
    begin
        Log.Add('BI x=' + xRec.Name);
    end;
    trigger OnBeforeModify()
    var
        Log: Codeunit "XA NB Log";
    begin
        Log.Add('BM rk=' + Rec.CurrentKey() + ' xk=' + xRec.CurrentKey());
    end;
    trigger OnBeforeDelete()
    var
        Log: Codeunit "XA NB Log";
    begin
        Log.Add('BD rf=' + Rec.GetFilters());
    end;
}

table 78386 "XA NB ThirdDep"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Serial; Integer) { }
        field(3; Name; Text[30])
        {
            trigger OnValidate()
            begin
            end;
        }
    }
    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
        key(ByName; Name) { }
    }
}

tableextension 78395 "XA NB ThirdDep Ext" extends "XA NB ThirdDep"
{
    fields
    {
        modify(Name)
        {
            trigger OnBeforeValidate()
            begin
            end;
            trigger OnAfterValidate()
            begin
            end;
        }
    }
    trigger OnBeforeInsert()
    var
        Log: Codeunit "XA NB Log";
    begin
        Log.Add('BI x=' + xRec.Name);
    end;
    trigger OnBeforeModify()
    var
        Log: Codeunit "XA NB Log";
    begin
        Log.Add('BM rk=' + Rec.CurrentKey() + ' xk=' + xRec.CurrentKey());
    end;
    trigger OnBeforeDelete()
    var
        Log: Codeunit "XA NB Log";
    begin
        Log.Add('BD rf=' + Rec.GetFilters());
    end;
}

table 78387 "XA NB Served"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Serial; Integer) { }
        field(3; Name; Text[30])
        {
            trigger OnValidate()
            begin
            end;
        }
    }
    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
        key(ByName; Name) { }
    }
}

tableextension 78396 "XA NB Served Ext" extends "XA NB Served"
{
    fields
    {
        modify(Name)
        {
            trigger OnBeforeValidate()
            begin
            end;
            trigger OnAfterValidate()
            begin
            end;
        }
    }
    trigger OnBeforeInsert()
    var
        Log: Codeunit "XA NB Log";
    begin
        Log.Add('BI x=' + xRec.Name);
    end;
    trigger OnBeforeModify()
    var
        Log: Codeunit "XA NB Log";
    begin
        Log.Add('BM rk=' + Rec.CurrentKey() + ' xk=' + xRec.CurrentKey());
    end;
    trigger OnBeforeDelete()
    var
        Log: Codeunit "XA NB Log";
    begin
        Log.Add('BD rf=' + Rec.GetFilters());
    end;
}

table 78388 "XA NB Bulk"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Serial; Integer) { }
        field(3; Name; Text[30])
        {
            trigger OnValidate()
            begin
            end;
        }
    }
    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
        key(ByName; Name) { }
    }
}

tableextension 78397 "XA NB Bulk Ext" extends "XA NB Bulk"
{
    fields
    {
        modify(Name)
        {
            trigger OnBeforeValidate()
            begin
            end;
            trigger OnAfterValidate()
            begin
            end;
        }
    }
    trigger OnBeforeInsert()
    var
        Log: Codeunit "XA NB Log";
    begin
        Log.Add('BI x=' + xRec.Name);
    end;
    trigger OnBeforeModify()
    var
        Log: Codeunit "XA NB Log";
    begin
        Log.Add('BM rk=' + Rec.CurrentKey() + ' xk=' + xRec.CurrentKey());
    end;
    trigger OnBeforeDelete()
    var
        Log: Codeunit "XA NB Log";
    begin
        Log.Add('BD rf=' + Rec.GetFilters());
    end;
}
