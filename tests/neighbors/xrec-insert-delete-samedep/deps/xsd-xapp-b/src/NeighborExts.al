// XApp B's extension of the neighbor table "XA XSD Part": it declares OnModify, with an object id below XApp A's.
tableextension 78290 "XB XSD Part Ext" extends "XA XSD Part"
{
    trigger OnModify()
    var
        Log: Codeunit "XA XSD Log";
    begin
        Log.Add('B.M');
    end;
}

// XApp B's extension of the neighbor table "XA XSD Three": it declares OnInsert, with an object id below XApp A's.
tableextension 78291 "XB XSD Three Ext" extends "XA XSD Three"
{
    trigger OnInsert()
    var
        Log: Codeunit "XA XSD Log";
    begin
        Log.Add('B.I x=' + xRec.Name);
    end;
}
