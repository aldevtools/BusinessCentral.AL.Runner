tableextension 51390 "NB BBR A Chain" extends "NB BBR Chain"
{
    trigger OnInsert()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('A.OnInsert');
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('A.OnModify');
    end;

    trigger OnDelete()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('A.OnDelete');
    end;

    trigger OnBeforeRename()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('A.OnBeforeRename');
    end;

    trigger OnRename()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('A.OnRename');
    end;

    trigger OnAfterRename()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('A.OnAfterRename');
    end;
}

tableextension 51391 "NB BBR A Own" extends "NB BBR Own"
{
    trigger OnInsert()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('A.OnInsert');
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('A.OnModify');
    end;

    trigger OnDelete()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('A.OnDelete');
    end;

    trigger OnBeforeRename()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('A.OnBeforeRename');
    end;

    trigger OnRename()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('A.OnRename');
    end;

    trigger OnAfterRename()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('A.OnAfterRename');
    end;
}

tableextension 51392 "NB BBR A Partial" extends "NB BBR Partial"
{
    trigger OnInsert()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('A.OnInsert');
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('A.OnModify');
    end;
}

tableextension 51393 "NB BBR A Two1" extends "NB BBR Two"
{
    trigger OnInsert()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('A.OnInsert');
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('A.OnModify');
    end;
}

tableextension 51394 "NB BBR A Two2" extends "NB BBR Two"
{
    trigger OnInsert()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('A2.OnInsert');
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('A2.OnModify');
    end;
}

tableextension 51395 "NB BBR A Dwn" extends "NB BBR Dwn"
{
    trigger OnModify()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('A.OnModify');
    end;
}

tableextension 51396 "NB BBR A Ms" extends "NB BBR Ms Own"
{
    trigger OnInsert()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('A.OnInsert');
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('A.OnModify');
    end;
}

codeunit 51397 "NB BBR A Subs"
{
    [EventSubscriber(ObjectType::Table, Database::"NB BBR Dwn", 'OnBeforeModifyEvent', '', false, false)]
    local procedure OnBeforeModify(var Rec: Record "NB BBR Dwn"; var xRec: Record "NB BBR Dwn"; RunTrigger: Boolean)
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('SA.BM rk=' + Rec.CurrentKey + ' xk=' + xRec.CurrentKey);
    end;
}

tableextension 51380 "NB BBR A ChainFld1" extends "NB BBR ChainFld"
{
    trigger OnInsert()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('A.OnInsert');
    end;

    trigger OnDelete()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('A.OnDelete');
    end;
}

tableextension 51381 "NB BBR A ChainFld2" extends "NB BBR ChainFld"
{
    fields
    {
        field(50000; ExtraNote; Text[20]) { }
    }
}

tableextension 51382 "NB BBR A ChainDecl1" extends "NB BBR ChainDecl"
{
    trigger OnInsert()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('A.OnInsert');
    end;

    trigger OnDelete()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('A.OnDelete');
    end;

    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('A.OnBeforeInsert');
    end;
}

tableextension 51383 "NB BBR A ChainDecl2" extends "NB BBR ChainDecl"
{
    trigger OnInsert()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('A2.OnInsert');
    end;

    trigger OnDelete()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('A2.OnDelete');
    end;

    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('A2.OnBeforeInsert');
    end;
}

tableextension 51384 "NB BBR A ChainPart1" extends "NB BBR ChainPart"
{
    trigger OnModify()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('A.OnModify');
    end;
}

tableextension 51385 "NB BBR A ChainPart2" extends "NB BBR ChainPart"
{
    fields
    {
        field(50000; ExtraNote; Text[20]) { }
    }
}
