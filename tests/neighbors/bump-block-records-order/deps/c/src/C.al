tableextension 51190 "NB BBR C Chain" extends "NB BBR Chain"
{
    trigger OnInsert()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('C.OnInsert');
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('C.OnModify');
    end;

    trigger OnDelete()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('C.OnDelete');
    end;

    trigger OnBeforeRename()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('C.OnBeforeRename');
    end;

    trigger OnRename()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('C.OnRename');
    end;

    trigger OnAfterRename()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('C.OnAfterRename');
    end;
}

tableextension 51191 "NB BBR C Partial" extends "NB BBR Partial"
{
    trigger OnDelete()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('C.OnDelete');
    end;
}

