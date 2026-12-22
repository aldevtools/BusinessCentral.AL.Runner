// Three extensions of this app on a table of another app (NB Foreign of deps/other-app): id, name and file order differ.
tableextension 50800 "NB FB Z" extends "NB Foreign"
{
    fields
    {
        modify(F)
        {
            trigger OnBeforeValidate() begin Rec.Log += '50800b;'; end;
            trigger OnAfterValidate() begin Rec.Log += '50800a;'; end;
        }
        modify(F2)
        {
            trigger OnBeforeValidate() begin Rec.Log += '50800b2;'; end;
        }
    }
    trigger OnInsert() begin Rec.Log += '50800insert;'; end;
}
tableextension 50801 "NB FB A" extends "NB Foreign"
{
    fields
    {
        modify(F)
        {
            trigger OnBeforeValidate() begin Rec.Log += '50801b;'; end;
            trigger OnAfterValidate() begin Rec.Log += '50801a;'; end;
        }
        modify(F2)
        {
            trigger OnBeforeValidate() begin Rec.Log += '50801b2;'; end;
        }
    }
    trigger OnInsert() begin Rec.Log += '50801insert;'; end;
}
tableextension 50802 "NB FB M" extends "NB Foreign"
{
    fields
    {
        modify(F)
        {
            trigger OnBeforeValidate() begin Rec.Log += '50802b;'; end;
            trigger OnAfterValidate() begin Rec.Log += '50802a;'; end;
        }
    }
}
