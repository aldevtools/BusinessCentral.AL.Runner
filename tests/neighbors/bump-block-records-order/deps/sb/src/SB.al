tableextension 51490 "NB BBR SB Sib" extends "NB BBR Sib"
{
    trigger OnInsert()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('SB.OnInsert');
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('SB.OnModify');
    end;

    trigger OnDelete()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('SB.OnDelete');
    end;

    trigger OnBeforeRename()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('SB.OnBeforeRename');
    end;

    trigger OnRename()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('SB.OnRename');
    end;

    trigger OnAfterRename()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('SB.OnAfterRename');
    end;
}


tableextension 51491 "NB BBR SB SibSet" extends "NB BBR SibSet"
{
    trigger OnBeforeModify()
    begin
        Rec.Name := CopyStr(Rec.Name + '>SB', 1, 30);
    end;

    trigger OnModify()
    begin
        Rec.Qty := 2;
    end;
}

tableextension 51492 "NB BBR SB SibErr" extends "NB BBR SibErr"
{
    trigger OnBeforeModify()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('SB');
    end;
}

tableextension 51493 "NB BBR SB ValSet" extends "NB BBR ValSet"
{
    fields
    {
        modify(Name)
        {
            trigger OnBeforeValidate()
            var
                Log: Codeunit "NB BBR Log";
            begin
                Log.Add('SB.B');
            end;

            trigger OnAfterValidate()
            var
                Log: Codeunit "NB BBR Log";
            begin
                Log.Add('SB.A');
            end;
        }
    }
}

tableextension 51494 "NB BBR SB ValPart" extends "NB BBR ValPart"
{
    fields
    {
        modify(Name)
        {
            trigger OnAfterValidate()
            var
                Log: Codeunit "NB BBR Log";
            begin
                Log.Add('SB.A');
            end;
        }
    }
}
