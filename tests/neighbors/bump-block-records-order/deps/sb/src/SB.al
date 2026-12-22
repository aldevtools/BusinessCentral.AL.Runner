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

tableextension 51495 "NB BBR SB ZIns0" extends "NB BBR ZIns0"
{
    trigger OnInsert()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('SB.OnInsert');
    end;

    trigger OnDelete()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('SB.OnDelete');
    end;
}

tableextension 51496 "NB BBR SB ZIns1" extends "NB BBR ZIns1"
{
    trigger OnInsert()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('SB.OnInsert');
    end;
}

tableextension 51497 "NB BBR SB ZIns2" extends "NB BBR ZIns2"
{
    trigger OnInsert()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('SB.OnInsert');
    end;
}

tableextension 51498 "NB BBR SB MixMod" extends "NB BBR MixMod"
{
    trigger OnModify()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('SB.OnModify');
    end;
}

tableextension 51499 "NB BBR SB MixBef" extends "NB BBR MixBef"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('SB.OnBeforeInsert');
    end;
}

tableextension 51489 "NB BBR SB Three" extends "NB BBR Three"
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

    trigger OnModify()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('SB.OnModify');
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

tableextension 51760 "NB BBR SB ThreeOwn" extends "NB BBR ThreeOwn"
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

tableextension 51479 "NB BBR SB MixZ" extends "NB BBR RevMix"
{
    fields
    {
        modify(Name)
        {
            trigger OnBeforeValidate()
            var
                Log: Codeunit "NB BBR Log";
            begin
                Log.Add('Z.B');
            end;

            trigger OnAfterValidate()
            var
                Log: Codeunit "NB BBR Log";
            begin
                Log.Add('Z.A');
            end;
        }
    }

    trigger OnModify()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('Z.M');
    end;
}
