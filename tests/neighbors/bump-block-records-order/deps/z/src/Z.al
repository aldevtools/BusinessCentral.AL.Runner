// An app of no table extension: the lowest id of the siblings' neighbors, depending on SB alone (matrix layout g2).
codeunit 51000 "NB BBR Z Dummy"
{
}

tableextension 51001 "NB BBR Z ZIns1" extends "NB BBR ZIns1"
{
    trigger OnModify()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('Z.OnModify');
    end;
}

tableextension 51002 "NB BBR Z ZIns2" extends "NB BBR ZIns2"
{
    trigger OnInsert()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('Z.OnInsert');
    end;
}
