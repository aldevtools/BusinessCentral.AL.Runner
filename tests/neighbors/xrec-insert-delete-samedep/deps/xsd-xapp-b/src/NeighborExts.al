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
