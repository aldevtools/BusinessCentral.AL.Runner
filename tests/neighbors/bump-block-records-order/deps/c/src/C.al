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


tableextension 51180 "NB BBR C ChainFld" extends "NB BBR ChainFld"
{
    trigger OnInsert()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('C.OnInsert');
    end;

    trigger OnDelete()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('C.OnDelete');
    end;
}

tableextension 51182 "NB BBR C ChainDecl" extends "NB BBR ChainDecl"
{
    trigger OnInsert()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('C.OnInsert');
    end;

    trigger OnDelete()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('C.OnDelete');
    end;

    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('C.OnBeforeInsert');
    end;
}

tableextension 51184 "NB BBR C ChainPart" extends "NB BBR ChainPart"
{
    trigger OnModify()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('C.OnModify');
    end;
}
