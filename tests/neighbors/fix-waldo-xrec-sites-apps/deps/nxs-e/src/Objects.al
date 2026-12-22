tableextension 51762 "NXS E Five" extends "NXS A Five"
{
    trigger OnInsert()
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Add(xRec.Name);
    end;
}

