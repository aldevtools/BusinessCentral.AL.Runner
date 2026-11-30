// A table of its own app, so the neighbor app's extensions extend a table of another app; and one extension of this
// app on the cross-app table (NB X), so a Validate there runs extensions of two apps.
table 50850 "NB X"
{
    fields
    {
        field(1; K; Code[10]) { }
        field(2; F; Text[250]) { }
        field(3; Log; Text[250]) { }
    }
    keys { key(PK; K) { Clustered = true; } }
}

tableextension 50851 "NB X Base Ext" extends "NB X"
{
    fields
    {
        field(50851; Added; Text[30]) { }
        modify(F)
        {
            trigger OnAfterValidate() begin Rec.Log += 'base;'; end;
        }
    }
    trigger OnInsert() begin Rec.Log += 'base-insert;'; end;
}
