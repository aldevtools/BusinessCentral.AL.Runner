tableextension 51590 "NB BBR SA Sib" extends "NB BBR Sib"
{
    trigger OnInsert()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('SA.OnInsert');
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('SA.OnModify');
    end;

    trigger OnDelete()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('SA.OnDelete');
    end;

    trigger OnBeforeRename()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('SA.OnBeforeRename');
    end;

    trigger OnRename()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('SA.OnRename');
    end;

    trigger OnAfterRename()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('SA.OnAfterRename');
    end;
}

