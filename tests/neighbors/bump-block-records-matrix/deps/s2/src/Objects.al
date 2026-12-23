// Fixture of tests/al-language/table-objects/extensions/cross-app-order (cross-app table extension order probe, runner PR 10793).

tableextension 65064 "LT TX S2 Val Ext" extends "LT TX Val"
{
    fields
    {
        modify(Name)
        {
            trigger OnBeforeValidate()
            begin
                Log.Add('S2.BV');
            end;
            trigger OnAfterValidate()
            begin
                Log.Add('S2.AV');
            end;
        }
    }
    var
        Log: Codeunit "LT TX Log";
}

tableextension 65063 "LT TX S2 Ord Ext" extends "LT TX Ord"
{
    var
        Log: Codeunit "LT TX Log";
    trigger OnBeforeModify()
    begin
        Log.Add('S2.BM');
    end;
}

tableextension 65059 "LT TX S2 Log Ext" extends "LT TX Log"
{
    var
        Log: Codeunit "LT TX Log";
    trigger OnBeforeInsert()
    begin
        Log.Add('S2.BI');
    end;
    trigger OnInsert()
    begin
        Log.Add('S2.I');
    end;
    trigger OnAfterInsert()
    begin
        Log.Add('S2.AI');
    end;
    trigger OnBeforeModify()
    begin
        Log.Add('S2.BM');
    end;
    trigger OnModify()
    begin
        Log.Add('S2.M');
    end;
    trigger OnAfterModify()
    begin
        Log.Add('S2.AM');
    end;
    trigger OnBeforeDelete()
    begin
        Log.Add('S2.BD');
    end;
    trigger OnDelete()
    begin
        Log.Add('S2.D');
    end;
    trigger OnAfterDelete()
    begin
        Log.Add('S2.AD');
    end;
    trigger OnBeforeRename()
    begin
        Log.Add('S2.BR');
    end;
    trigger OnRename()
    begin
        Log.Add('S2.R');
    end;
    trigger OnAfterRename()
    begin
        Log.Add('S2.AR');
    end;
}

tableextension 65060 "LT TX S2 Set Ext" extends "LT TX Set"
{
    trigger OnBeforeModify()
    begin
        Rec.Name := CopyStr(Rec.Name + '>S2', 1, 30);
    end;
    trigger OnModify()
    begin
        Rec.Qty := 2;
    end;
}

tableextension 65061 "LT TX S2 Err Ext" extends "LT TX Err"
{
    var
        Log: Codeunit "LT TX Log";
    trigger OnBeforeModify()
    begin
        Log.Add('S2');
    end;
}



tableextension 65112 "LT TX K1 S2 Ext" extends "LT TX K1"
{
    fields
    {
        modify(Name)
        {
            trigger OnBeforeValidate()
            begin
                Log.Add('S2.BV');
            end;
            trigger OnAfterValidate()
            begin
                Log.Add('S2.AV');
            end;
        }
    }
    var
        Log: Codeunit "LT TX Mx Log";
    trigger OnBeforeInsert()
    begin
        Log.Add('S2.BI');
    end;
    trigger OnInsert()
    begin
        Log.Add('S2.I');
    end;
    trigger OnAfterInsert()
    begin
        Log.Add('S2.AI');
    end;
    trigger OnBeforeModify()
    begin
        Log.Add('S2.BM');
    end;
    trigger OnModify()
    begin
        Log.Add('S2.M');
    end;
    trigger OnAfterModify()
    begin
        Log.Add('S2.AM');
    end;
    trigger OnBeforeDelete()
    begin
        Log.Add('S2.BD');
    end;
    trigger OnDelete()
    begin
        Log.Add('S2.D');
    end;
    trigger OnAfterDelete()
    begin
        Log.Add('S2.AD');
    end;
    trigger OnBeforeRename()
    begin
        Log.Add('S2.BR');
    end;
    trigger OnRename()
    begin
        Log.Add('S2.R');
    end;
    trigger OnAfterRename()
    begin
        Log.Add('S2.AR');
    end;
}

tableextension 65114 "LT TX K2 S2 Ext" extends "LT TX K2"
{
    fields
    {
        modify(Name)
        {
            trigger OnBeforeValidate()
            begin
                Log.Add('S2.BV');
            end;
            trigger OnAfterValidate()
            begin
                Log.Add('S2.AV');
            end;
        }
    }
    var
        Log: Codeunit "LT TX Mx Log";
    trigger OnBeforeInsert()
    begin
        Log.Add('S2.BI');
    end;
    trigger OnInsert()
    begin
        Log.Add('S2.I');
    end;
    trigger OnAfterInsert()
    begin
        Log.Add('S2.AI');
    end;
    trigger OnBeforeModify()
    begin
        Log.Add('S2.BM');
    end;
    trigger OnModify()
    begin
        Log.Add('S2.M');
    end;
    trigger OnAfterModify()
    begin
        Log.Add('S2.AM');
    end;
    trigger OnBeforeDelete()
    begin
        Log.Add('S2.BD');
    end;
    trigger OnDelete()
    begin
        Log.Add('S2.D');
    end;
    trigger OnAfterDelete()
    begin
        Log.Add('S2.AD');
    end;
    trigger OnBeforeRename()
    begin
        Log.Add('S2.BR');
    end;
    trigger OnRename()
    begin
        Log.Add('S2.R');
    end;
    trigger OnAfterRename()
    begin
        Log.Add('S2.AR');
    end;
}

tableextension 65117 "LT TX K3 S2 Ext" extends "LT TX K3"
{
    fields
    {
        modify(Name)
        {
            trigger OnBeforeValidate()
            begin
                Log.Add('S2.BV');
            end;
            trigger OnAfterValidate()
            begin
                Log.Add('S2.AV');
            end;
        }
    }
    var
        Log: Codeunit "LT TX Mx Log";
    trigger OnBeforeInsert()
    begin
        Log.Add('S2.BI');
    end;
    trigger OnInsert()
    begin
        Log.Add('S2.I');
    end;
    trigger OnAfterInsert()
    begin
        Log.Add('S2.AI');
    end;
    trigger OnBeforeModify()
    begin
        Log.Add('S2.BM');
    end;
    trigger OnModify()
    begin
        Log.Add('S2.M');
    end;
    trigger OnAfterModify()
    begin
        Log.Add('S2.AM');
    end;
    trigger OnBeforeDelete()
    begin
        Log.Add('S2.BD');
    end;
    trigger OnDelete()
    begin
        Log.Add('S2.D');
    end;
    trigger OnAfterDelete()
    begin
        Log.Add('S2.AD');
    end;
    trigger OnBeforeRename()
    begin
        Log.Add('S2.BR');
    end;
    trigger OnRename()
    begin
        Log.Add('S2.R');
    end;
    trigger OnAfterRename()
    begin
        Log.Add('S2.AR');
    end;
}

tableextension 65120 "LT TX K4 S2 Ext" extends "LT TX K4"
{
    var
        Log: Codeunit "LT TX Mx Log";
    trigger OnModify()
    begin
        Log.Add('S2.M');
    end;
    trigger OnAfterModify()
    begin
        Log.Add('S2.AM');
    end;
}

tableextension 65123 "LT TX K5 S2 Ext" extends "LT TX K5"
{
    var
        Log: Codeunit "LT TX Mx Log";
    trigger OnBeforeRename()
    begin
        Log.Add('S2.BR');
    end;
    trigger OnRename()
    begin
        Log.Add('S2.R');
    end;
    trigger OnAfterRename()
    begin
        Log.Add('S2.AR');
    end;
}

tableextension 65127 "LT TX K6 S2 Ext" extends "LT TX K6"
{
    fields
    {
        modify(Name)
        {
            trigger OnBeforeValidate()
            begin
                Log.Add('S2.BV');
            end;
            trigger OnAfterValidate()
            begin
                Log.Add('S2.AV');
            end;
        }
    }
    var
        Log: Codeunit "LT TX Mx Log";
    trigger OnBeforeInsert()
    begin
        Log.Add('S2.BI');
    end;
    trigger OnInsert()
    begin
        Log.Add('S2.I');
    end;
    trigger OnAfterInsert()
    begin
        Log.Add('S2.AI');
    end;
    trigger OnBeforeModify()
    begin
        Log.Add('S2.BM');
    end;
    trigger OnModify()
    begin
        Log.Add('S2.M');
    end;
    trigger OnAfterModify()
    begin
        Log.Add('S2.AM');
    end;
    trigger OnBeforeDelete()
    begin
        Log.Add('S2.BD');
    end;
    trigger OnDelete()
    begin
        Log.Add('S2.D');
    end;
    trigger OnAfterDelete()
    begin
        Log.Add('S2.AD');
    end;
    trigger OnBeforeRename()
    begin
        Log.Add('S2.BR');
    end;
    trigger OnRename()
    begin
        Log.Add('S2.R');
    end;
    trigger OnAfterRename()
    begin
        Log.Add('S2.AR');
    end;
}

tableextension 65129 "LT TX K7 S2a Ext" extends "LT TX K7"
{
    fields
    {
        modify(Name)
        {
            trigger OnBeforeValidate()
            begin
                Log.Add('S2a.BV');
            end;
            trigger OnAfterValidate()
            begin
                Log.Add('S2a.AV');
            end;
        }
    }
    var
        Log: Codeunit "LT TX Mx Log";
    trigger OnBeforeInsert()
    begin
        Log.Add('S2a.BI');
    end;
    trigger OnInsert()
    begin
        Log.Add('S2a.I');
    end;
    trigger OnAfterInsert()
    begin
        Log.Add('S2a.AI');
    end;
    trigger OnBeforeModify()
    begin
        Log.Add('S2a.BM');
    end;
    trigger OnModify()
    begin
        Log.Add('S2a.M');
    end;
    trigger OnAfterModify()
    begin
        Log.Add('S2a.AM');
    end;
    trigger OnBeforeDelete()
    begin
        Log.Add('S2a.BD');
    end;
    trigger OnDelete()
    begin
        Log.Add('S2a.D');
    end;
    trigger OnAfterDelete()
    begin
        Log.Add('S2a.AD');
    end;
    trigger OnBeforeRename()
    begin
        Log.Add('S2a.BR');
    end;
    trigger OnRename()
    begin
        Log.Add('S2a.R');
    end;
    trigger OnAfterRename()
    begin
        Log.Add('S2a.AR');
    end;
}

tableextension 65131 "LT TX K7 S2b Ext" extends "LT TX K7"
{
    fields
    {
        modify(Name)
        {
            trigger OnBeforeValidate()
            begin
                Log.Add('S2b.BV');
            end;
            trigger OnAfterValidate()
            begin
                Log.Add('S2b.AV');
            end;
        }
    }
    var
        Log: Codeunit "LT TX Mx Log";
    trigger OnBeforeInsert()
    begin
        Log.Add('S2b.BI');
    end;
    trigger OnInsert()
    begin
        Log.Add('S2b.I');
    end;
    trigger OnAfterInsert()
    begin
        Log.Add('S2b.AI');
    end;
    trigger OnBeforeModify()
    begin
        Log.Add('S2b.BM');
    end;
    trigger OnModify()
    begin
        Log.Add('S2b.M');
    end;
    trigger OnAfterModify()
    begin
        Log.Add('S2b.AM');
    end;
    trigger OnBeforeDelete()
    begin
        Log.Add('S2b.BD');
    end;
    trigger OnDelete()
    begin
        Log.Add('S2b.D');
    end;
    trigger OnAfterDelete()
    begin
        Log.Add('S2b.AD');
    end;
    trigger OnBeforeRename()
    begin
        Log.Add('S2b.BR');
    end;
    trigger OnRename()
    begin
        Log.Add('S2b.R');
    end;
    trigger OnAfterRename()
    begin
        Log.Add('S2b.AR');
    end;
}

tableextension 65133 "LT TX K8 S2 Ext" extends "LT TX K8"
{
    fields
    {
        modify(Name)
        {
            trigger OnBeforeValidate()
            begin
                Log.Add('S2.BV');
            end;
            trigger OnAfterValidate()
            begin
                Log.Add('S2.AV');
            end;
        }
    }
    var
        Log: Codeunit "LT TX Mx Log";
    trigger OnBeforeInsert()
    begin
        Log.Add('S2.BI');
    end;
    trigger OnInsert()
    begin
        Log.Add('S2.I');
    end;
    trigger OnAfterInsert()
    begin
        Log.Add('S2.AI');
    end;
    trigger OnBeforeModify()
    begin
        Log.Add('S2.BM');
    end;
    trigger OnModify()
    begin
        Log.Add('S2.M');
    end;
    trigger OnAfterModify()
    begin
        Log.Add('S2.AM');
    end;
    trigger OnBeforeDelete()
    begin
        Log.Add('S2.BD');
    end;
    trigger OnDelete()
    begin
        Log.Add('S2.D');
    end;
    trigger OnAfterDelete()
    begin
        Log.Add('S2.AD');
    end;
    trigger OnBeforeRename()
    begin
        Log.Add('S2.BR');
    end;
    trigger OnRename()
    begin
        Log.Add('S2.R');
    end;
    trigger OnAfterRename()
    begin
        Log.Add('S2.AR');
    end;
}
