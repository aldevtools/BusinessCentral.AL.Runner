tableextension 51290 "NB BBR B Chain" extends "NB BBR Chain"
{
    trigger OnInsert()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('B.OnInsert');
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('B.OnModify');
    end;

    trigger OnDelete()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('B.OnDelete');
    end;

    trigger OnBeforeRename()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('B.OnBeforeRename');
    end;

    trigger OnRename()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('B.OnRename');
    end;

    trigger OnAfterRename()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('B.OnAfterRename');
    end;
}

tableextension 51291 "NB BBR B Own" extends "NB BBR Own"
{
    trigger OnInsert()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('B.OnInsert');
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('B.OnModify');
    end;

    trigger OnDelete()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('B.OnDelete');
    end;

    trigger OnBeforeRename()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('B.OnBeforeRename');
    end;

    trigger OnRename()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('B.OnRename');
    end;

    trigger OnAfterRename()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('B.OnAfterRename');
    end;
}

tableextension 51292 "NB BBR B Partial" extends "NB BBR Partial"
{
    trigger OnInsert()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('B.OnInsert');
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('B.OnModify');
    end;
}

tableextension 51293 "NB BBR B Two" extends "NB BBR Two"
{
    trigger OnInsert()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('B.OnInsert');
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('B.OnModify');
    end;
}


tableextension 51280 "NB BBR B ChainFld" extends "NB BBR ChainFld"
{
    trigger OnInsert()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('B.OnInsert');
    end;

    trigger OnDelete()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('B.OnDelete');
    end;
}

tableextension 51282 "NB BBR B ChainDecl" extends "NB BBR ChainDecl"
{
    trigger OnInsert()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('B.OnInsert');
    end;

    trigger OnDelete()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('B.OnDelete');
    end;

    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('B.OnBeforeInsert');
    end;
}

tableextension 51284 "NB BBR B ChainPart" extends "NB BBR ChainPart"
{
    trigger OnModify()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('B.OnModify');
    end;
}
