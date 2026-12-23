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


tableextension 51591 "NB BBR SA SibSet" extends "NB BBR SibSet"
{
    trigger OnBeforeModify()
    begin
        Rec.Name := CopyStr(Rec.Name + '>SA', 1, 30);
    end;

    trigger OnModify()
    begin
        Rec.Qty := 1;
    end;
}

tableextension 51592 "NB BBR SA SibErr" extends "NB BBR SibErr"
{
    trigger OnBeforeModify()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('SA'); Error('SA stop');
    end;
}

tableextension 51593 "NB BBR SA ValSet" extends "NB BBR ValSet"
{
    fields
    {
        modify(Name)
        {
            trigger OnBeforeValidate()
            var
                Log: Codeunit "NB BBR Log";
            begin
                Log.Add('SA.B');
            end;

            trigger OnAfterValidate()
            var
                Log: Codeunit "NB BBR Log";
            begin
                Log.Add('SA.A');
            end;
        }
    }
}

tableextension 51594 "NB BBR SA ValPart" extends "NB BBR ValPart"
{
    fields
    {
        modify(Name)
        {
            trigger OnBeforeValidate()
            var
                Log: Codeunit "NB BBR Log";
            begin
                Log.Add('SA.B');
            end;

            trigger OnAfterValidate()
            var
                Log: Codeunit "NB BBR Log";
            begin
                Log.Add('SA.A');
            end;
        }
    }
}

tableextension 51595 "NB BBR SA ZIns0" extends "NB BBR ZIns0"
{
    trigger OnInsert()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('SA.OnInsert');
    end;

    trigger OnDelete()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('SA.OnDelete');
    end;
}

tableextension 51596 "NB BBR SA ZIns1" extends "NB BBR ZIns1"
{
    trigger OnInsert()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('SA.OnInsert');
    end;
}

tableextension 51597 "NB BBR SA ZIns2" extends "NB BBR ZIns2"
{
    trigger OnInsert()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('SA.OnInsert');
    end;
}

tableextension 51598 "NB BBR SA MixMod1" extends "NB BBR MixMod"
{
    trigger OnModify()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('SA1.OnModify');
    end;
}

tableextension 51570 "NB BBR SA MixMod2" extends "NB BBR MixMod"
{
    trigger OnModify()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('SA2.OnModify');
    end;
}

tableextension 51571 "NB BBR SA MixBef1" extends "NB BBR MixBef"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('SA1.OnBeforeInsert');
    end;
}

tableextension 51572 "NB BBR SA MixBef2" extends "NB BBR MixBef"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('SA2.OnBeforeInsert');
    end;
}

tableextension 51560 "NB BBR SA Three1" extends "NB BBR Three"
{
    fields
    {
        modify(Name)
        {
            trigger OnBeforeValidate()
            var
                Log: Codeunit "NB BBR Log";
            begin
                Log.Add('SA1.B');
            end;

            trigger OnAfterValidate()
            var
                Log: Codeunit "NB BBR Log";
            begin
                Log.Add('SA1.A');
            end;
        }
    }

    trigger OnModify()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('SA1.OnModify');
    end;

    trigger OnBeforeRename()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('SA1.OnBeforeRename');
    end;

    trigger OnRename()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('SA1.OnRename');
    end;

    trigger OnAfterRename()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('SA1.OnAfterRename');
    end;
}

tableextension 51561 "NB BBR SA Three2" extends "NB BBR Three"
{
    fields
    {
        modify(Name)
        {
            trigger OnBeforeValidate()
            var
                Log: Codeunit "NB BBR Log";
            begin
                Log.Add('SA2.B');
            end;

            trigger OnAfterValidate()
            var
                Log: Codeunit "NB BBR Log";
            begin
                Log.Add('SA2.A');
            end;
        }
    }

    trigger OnModify()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('SA2.OnModify');
    end;

    trigger OnBeforeRename()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('SA2.OnBeforeRename');
    end;

    trigger OnRename()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('SA2.OnRename');
    end;

    trigger OnAfterRename()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('SA2.OnAfterRename');
    end;
}

tableextension 51562 "NB BBR SA Three3" extends "NB BBR Three"
{
    fields
    {
        modify(Name)
        {
            trigger OnBeforeValidate()
            var
                Log: Codeunit "NB BBR Log";
            begin
                Log.Add('SA3.B');
            end;

            trigger OnAfterValidate()
            var
                Log: Codeunit "NB BBR Log";
            begin
                Log.Add('SA3.A');
            end;
        }
    }

    trigger OnModify()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('SA3.OnModify');
    end;

    trigger OnBeforeRename()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('SA3.OnBeforeRename');
    end;

    trigger OnRename()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('SA3.OnRename');
    end;

    trigger OnAfterRename()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('SA3.OnAfterRename');
    end;
}

tableextension 51750 "NB BBR SA Four1" extends "NB BBR Four"
{
    fields
    {
        modify(Name)
        {
            trigger OnBeforeValidate()
            var
                Log: Codeunit "NB BBR Log";
            begin
                Log.Add('F1.B');
            end;

            trigger OnAfterValidate()
            var
                Log: Codeunit "NB BBR Log";
            begin
                Log.Add('F1.A');
            end;
        }
    }
}

tableextension 51751 "NB BBR SA Four2" extends "NB BBR Four"
{
    fields
    {
        modify(Name)
        {
            trigger OnBeforeValidate()
            var
                Log: Codeunit "NB BBR Log";
            begin
                Log.Add('F2.B');
            end;

            trigger OnAfterValidate()
            var
                Log: Codeunit "NB BBR Log";
            begin
                Log.Add('F2.A');
            end;
        }
    }
}

tableextension 51752 "NB BBR SA Four3" extends "NB BBR Four"
{
    fields
    {
        modify(Name)
        {
            trigger OnBeforeValidate()
            var
                Log: Codeunit "NB BBR Log";
            begin
                Log.Add('F3.B');
            end;

            trigger OnAfterValidate()
            var
                Log: Codeunit "NB BBR Log";
            begin
                Log.Add('F3.A');
            end;
        }
    }
}

tableextension 51753 "NB BBR SA Four4" extends "NB BBR Four"
{
    fields
    {
        modify(Name)
        {
            trigger OnBeforeValidate()
            var
                Log: Codeunit "NB BBR Log";
            begin
                Log.Add('F4.B');
            end;

            trigger OnAfterValidate()
            var
                Log: Codeunit "NB BBR Log";
            begin
                Log.Add('F4.A');
            end;
        }
    }
}

tableextension 51754 "NB BBR SA Rev3" extends "NB BBR ThreeRev"
{
    fields
    {
        modify(Name)
        {
            trigger OnBeforeValidate()
            var
                Log: Codeunit "NB BBR Log";
            begin
                Log.Add('R3.B');
            end;

            trigger OnAfterValidate()
            var
                Log: Codeunit "NB BBR Log";
            begin
                Log.Add('R3.A');
            end;
        }
    }
}

tableextension 51755 "NB BBR SA Rev2" extends "NB BBR ThreeRev"
{
    fields
    {
        modify(Name)
        {
            trigger OnBeforeValidate()
            var
                Log: Codeunit "NB BBR Log";
            begin
                Log.Add('R2.B');
            end;

            trigger OnAfterValidate()
            var
                Log: Codeunit "NB BBR Log";
            begin
                Log.Add('R2.A');
            end;
        }
    }
}

tableextension 51756 "NB BBR SA Rev1" extends "NB BBR ThreeRev"
{
    fields
    {
        modify(Name)
        {
            trigger OnBeforeValidate()
            var
                Log: Codeunit "NB BBR Log";
            begin
                Log.Add('R1.B');
            end;

            trigger OnAfterValidate()
            var
                Log: Codeunit "NB BBR Log";
            begin
                Log.Add('R1.A');
            end;
        }
    }
}

tableextension 51584 "NB BBR SA Mixa" extends "NB BBR RevMix"
{
    fields
    {
        modify(Name)
        {
            trigger OnBeforeValidate()
            var
                Log: Codeunit "NB BBR Log";
            begin
                Log.Add('Sa.B');
            end;

            trigger OnAfterValidate()
            var
                Log: Codeunit "NB BBR Log";
            begin
                Log.Add('Sa.A');
            end;
        }
    }

    trigger OnModify()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('Sa.M');
    end;
}

tableextension 51582 "NB BBR SA Mixb" extends "NB BBR RevMix"
{
    fields
    {
        modify(Name)
        {
            trigger OnBeforeValidate()
            var
                Log: Codeunit "NB BBR Log";
            begin
                Log.Add('Sb.B');
            end;

            trigger OnAfterValidate()
            var
                Log: Codeunit "NB BBR Log";
            begin
                Log.Add('Sb.A');
            end;
        }
    }

    trigger OnModify()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('Sb.M');
    end;
}

tableextension 51580 "NB BBR SA Mixc" extends "NB BBR RevMix"
{
    fields
    {
        modify(Name)
        {
            trigger OnBeforeValidate()
            var
                Log: Codeunit "NB BBR Log";
            begin
                Log.Add('Sc.B');
            end;

            trigger OnAfterValidate()
            var
                Log: Codeunit "NB BBR Log";
            begin
                Log.Add('Sc.A');
            end;
        }
    }

    trigger OnModify()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('Sc.M');
    end;
}
