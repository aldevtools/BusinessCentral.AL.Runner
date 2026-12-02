// XApp C's extension of the neighbor table "XA XSD Three": it declares OnInsert, with an object id below XApp A's.
tableextension 78289 "XC XSD Three Ext" extends "XA XSD Three"
{
    trigger OnInsert()
    var
        Log: Codeunit "XA XSD Log";
    begin
        Log.Add('C.I x=' + xRec.Name);
    end;
}
