// Fixture of tests/al-language/table-objects/extensions/cross-app-order (cross-app table extension order probe, runner PR 10793).

tableextension 65054 "LT TX S1 Val Ext" extends "LT TX Val"
{
    fields
    {
        modify(Name)
        {
            trigger OnBeforeValidate()
            begin
                Log.Add('S1.BV');
            end;
            trigger OnAfterValidate()
            begin
                Log.Add('S1.AV');
            end;
        }
    }
    var
        Log: Codeunit "LT TX Log";
}

tableextension 65053 "LT TX S1 Ord Ext" extends "LT TX Ord"
{
    var
        Log: Codeunit "LT TX Log";
    trigger OnBeforeModify()
    begin
        Log.Add('S1.BM');
    end;
}

tableextension 65049 "LT TX S1 Log Ext" extends "LT TX Log"
{
    var
        Log: Codeunit "LT TX Log";
    trigger OnBeforeInsert()
    begin
        Log.Add('S1.BI');
    end;
    trigger OnInsert()
    begin
        Log.Add('S1.I');
    end;
    trigger OnAfterInsert()
    begin
        Log.Add('S1.AI');
    end;
    trigger OnBeforeModify()
    begin
        Log.Add('S1.BM');
    end;
    trigger OnModify()
    begin
        Log.Add('S1.M');
    end;
    trigger OnAfterModify()
    begin
        Log.Add('S1.AM');
    end;
    trigger OnBeforeDelete()
    begin
        Log.Add('S1.BD');
    end;
    trigger OnDelete()
    begin
        Log.Add('S1.D');
    end;
    trigger OnAfterDelete()
    begin
        Log.Add('S1.AD');
    end;
    trigger OnBeforeRename()
    begin
        Log.Add('S1.BR');
    end;
    trigger OnRename()
    begin
        Log.Add('S1.R');
    end;
    trigger OnAfterRename()
    begin
        Log.Add('S1.AR');
    end;
}

tableextension 65050 "LT TX S1 Set Ext" extends "LT TX Set"
{
    trigger OnBeforeModify()
    begin
        Rec.Name := CopyStr(Rec.Name + '>S1', 1, 30);
    end;
    trigger OnModify()
    begin
        Rec.Qty := 1;
    end;
}

tableextension 65051 "LT TX S1 Err Ext" extends "LT TX Err"
{
    var
        Log: Codeunit "LT TX Log";
    trigger OnBeforeModify()
    begin
        Log.Add('S1'); Error('S1 stop');
    end;
}



tableextension 65111 "LT TX K1 S1 Ext" extends "LT TX K1"
{
    fields
    {
        modify(Name)
        {
            trigger OnBeforeValidate()
            begin
                Log.Add('S1.BV');
            end;
            trigger OnAfterValidate()
            begin
                Log.Add('S1.AV');
            end;
        }
    }
    var
        Log: Codeunit "LT TX Mx Log";
    trigger OnBeforeInsert()
    begin
        Log.Add('S1.BI');
    end;
    trigger OnInsert()
    begin
        Log.Add('S1.I');
    end;
    trigger OnAfterInsert()
    begin
        Log.Add('S1.AI');
    end;
    trigger OnBeforeModify()
    begin
        Log.Add('S1.BM');
    end;
    trigger OnModify()
    begin
        Log.Add('S1.M');
    end;
    trigger OnAfterModify()
    begin
        Log.Add('S1.AM');
    end;
    trigger OnBeforeDelete()
    begin
        Log.Add('S1.BD');
    end;
    trigger OnDelete()
    begin
        Log.Add('S1.D');
    end;
    trigger OnAfterDelete()
    begin
        Log.Add('S1.AD');
    end;
    trigger OnBeforeRename()
    begin
        Log.Add('S1.BR');
    end;
    trigger OnRename()
    begin
        Log.Add('S1.R');
    end;
    trigger OnAfterRename()
    begin
        Log.Add('S1.AR');
    end;
}

tableextension 65113 "LT TX K2 S1 Ext" extends "LT TX K2"
{
    fields
    {
        modify(Name)
        {
            trigger OnBeforeValidate()
            begin
                Log.Add('S1.BV');
            end;
            trigger OnAfterValidate()
            begin
                Log.Add('S1.AV');
            end;
        }
    }
    var
        Log: Codeunit "LT TX Mx Log";
    trigger OnBeforeInsert()
    begin
        Log.Add('S1.BI');
    end;
    trigger OnInsert()
    begin
        Log.Add('S1.I');
    end;
    trigger OnAfterInsert()
    begin
        Log.Add('S1.AI');
    end;
    trigger OnBeforeModify()
    begin
        Log.Add('S1.BM');
    end;
    trigger OnModify()
    begin
        Log.Add('S1.M');
    end;
    trigger OnAfterModify()
    begin
        Log.Add('S1.AM');
    end;
    trigger OnBeforeDelete()
    begin
        Log.Add('S1.BD');
    end;
    trigger OnDelete()
    begin
        Log.Add('S1.D');
    end;
    trigger OnAfterDelete()
    begin
        Log.Add('S1.AD');
    end;
    trigger OnBeforeRename()
    begin
        Log.Add('S1.BR');
    end;
    trigger OnRename()
    begin
        Log.Add('S1.R');
    end;
    trigger OnAfterRename()
    begin
        Log.Add('S1.AR');
    end;
}

tableextension 65116 "LT TX K3 S1 Ext" extends "LT TX K3"
{
    fields
    {
        modify(Name)
        {
            trigger OnBeforeValidate()
            begin
                Log.Add('S1.BV');
            end;
            trigger OnAfterValidate()
            begin
                Log.Add('S1.AV');
            end;
        }
    }
    var
        Log: Codeunit "LT TX Mx Log";
    trigger OnBeforeInsert()
    begin
        Log.Add('S1.BI');
    end;
    trigger OnInsert()
    begin
        Log.Add('S1.I');
    end;
    trigger OnAfterInsert()
    begin
        Log.Add('S1.AI');
    end;
    trigger OnBeforeModify()
    begin
        Log.Add('S1.BM');
    end;
    trigger OnModify()
    begin
        Log.Add('S1.M');
    end;
    trigger OnAfterModify()
    begin
        Log.Add('S1.AM');
    end;
    trigger OnBeforeDelete()
    begin
        Log.Add('S1.BD');
    end;
    trigger OnDelete()
    begin
        Log.Add('S1.D');
    end;
    trigger OnAfterDelete()
    begin
        Log.Add('S1.AD');
    end;
    trigger OnBeforeRename()
    begin
        Log.Add('S1.BR');
    end;
    trigger OnRename()
    begin
        Log.Add('S1.R');
    end;
    trigger OnAfterRename()
    begin
        Log.Add('S1.AR');
    end;
}

tableextension 65119 "LT TX K4 S1 Ext" extends "LT TX K4"
{
    var
        Log: Codeunit "LT TX Mx Log";
    trigger OnBeforeModify()
    begin
        Log.Add('S1.BM');
    end;
    trigger OnModify()
    begin
        Log.Add('S1.M');
    end;
}

tableextension 65122 "LT TX K5 S1 Ext" extends "LT TX K5"
{
    var
        Log: Codeunit "LT TX Mx Log";
    trigger OnRename()
    begin
        Log.Add('S1.R');
    end;
}

tableextension 65125 "LT TX K6 S1 Ext" extends "LT TX K6"
{
    fields
    {
        modify(Name)
        {
            trigger OnBeforeValidate()
            begin
                Log.Add('S1.BV');
            end;
            trigger OnAfterValidate()
            begin
                Log.Add('S1.AV');
            end;
        }
    }
    var
        Log: Codeunit "LT TX Mx Log";
    trigger OnBeforeInsert()
    begin
        Log.Add('S1.BI');
    end;
    trigger OnInsert()
    begin
        Log.Add('S1.I');
    end;
    trigger OnAfterInsert()
    begin
        Log.Add('S1.AI');
    end;
    trigger OnBeforeModify()
    begin
        Log.Add('S1.BM');
    end;
    trigger OnModify()
    begin
        Log.Add('S1.M');
    end;
    trigger OnAfterModify()
    begin
        Log.Add('S1.AM');
    end;
    trigger OnBeforeDelete()
    begin
        Log.Add('S1.BD');
    end;
    trigger OnDelete()
    begin
        Log.Add('S1.D');
    end;
    trigger OnAfterDelete()
    begin
        Log.Add('S1.AD');
    end;
    trigger OnBeforeRename()
    begin
        Log.Add('S1.BR');
    end;
    trigger OnRename()
    begin
        Log.Add('S1.R');
    end;
    trigger OnAfterRename()
    begin
        Log.Add('S1.AR');
    end;
}

tableextension 65128 "LT TX K7 S1a Ext" extends "LT TX K7"
{
    fields
    {
        modify(Name)
        {
            trigger OnBeforeValidate()
            begin
                Log.Add('S1a.BV');
            end;
            trigger OnAfterValidate()
            begin
                Log.Add('S1a.AV');
            end;
        }
    }
    var
        Log: Codeunit "LT TX Mx Log";
    trigger OnBeforeInsert()
    begin
        Log.Add('S1a.BI');
    end;
    trigger OnInsert()
    begin
        Log.Add('S1a.I');
    end;
    trigger OnAfterInsert()
    begin
        Log.Add('S1a.AI');
    end;
    trigger OnBeforeModify()
    begin
        Log.Add('S1a.BM');
    end;
    trigger OnModify()
    begin
        Log.Add('S1a.M');
    end;
    trigger OnAfterModify()
    begin
        Log.Add('S1a.AM');
    end;
    trigger OnBeforeDelete()
    begin
        Log.Add('S1a.BD');
    end;
    trigger OnDelete()
    begin
        Log.Add('S1a.D');
    end;
    trigger OnAfterDelete()
    begin
        Log.Add('S1a.AD');
    end;
    trigger OnBeforeRename()
    begin
        Log.Add('S1a.BR');
    end;
    trigger OnRename()
    begin
        Log.Add('S1a.R');
    end;
    trigger OnAfterRename()
    begin
        Log.Add('S1a.AR');
    end;
}

tableextension 65130 "LT TX K7 S1b Ext" extends "LT TX K7"
{
    fields
    {
        modify(Name)
        {
            trigger OnBeforeValidate()
            begin
                Log.Add('S1b.BV');
            end;
            trigger OnAfterValidate()
            begin
                Log.Add('S1b.AV');
            end;
        }
    }
    var
        Log: Codeunit "LT TX Mx Log";
    trigger OnBeforeInsert()
    begin
        Log.Add('S1b.BI');
    end;
    trigger OnInsert()
    begin
        Log.Add('S1b.I');
    end;
    trigger OnAfterInsert()
    begin
        Log.Add('S1b.AI');
    end;
    trigger OnBeforeModify()
    begin
        Log.Add('S1b.BM');
    end;
    trigger OnModify()
    begin
        Log.Add('S1b.M');
    end;
    trigger OnAfterModify()
    begin
        Log.Add('S1b.AM');
    end;
    trigger OnBeforeDelete()
    begin
        Log.Add('S1b.BD');
    end;
    trigger OnDelete()
    begin
        Log.Add('S1b.D');
    end;
    trigger OnAfterDelete()
    begin
        Log.Add('S1b.AD');
    end;
    trigger OnBeforeRename()
    begin
        Log.Add('S1b.BR');
    end;
    trigger OnRename()
    begin
        Log.Add('S1b.R');
    end;
    trigger OnAfterRename()
    begin
        Log.Add('S1b.AR');
    end;
}

tableextension 65132 "LT TX K8 S1 Ext" extends "LT TX K8"
{
    fields
    {
        modify(Name)
        {
            trigger OnBeforeValidate()
            begin
                Log.Add('S1.BV');
            end;
            trigger OnAfterValidate()
            begin
                Log.Add('S1.AV');
            end;
        }
    }
    var
        Log: Codeunit "LT TX Mx Log";
    trigger OnBeforeInsert()
    begin
        Log.Add('S1.BI');
    end;
    trigger OnInsert()
    begin
        Log.Add('S1.I');
    end;
    trigger OnAfterInsert()
    begin
        Log.Add('S1.AI');
    end;
    trigger OnBeforeModify()
    begin
        Log.Add('S1.BM');
    end;
    trigger OnModify()
    begin
        Log.Add('S1.M');
    end;
    trigger OnAfterModify()
    begin
        Log.Add('S1.AM');
    end;
    trigger OnBeforeDelete()
    begin
        Log.Add('S1.BD');
    end;
    trigger OnDelete()
    begin
        Log.Add('S1.D');
    end;
    trigger OnAfterDelete()
    begin
        Log.Add('S1.AD');
    end;
    trigger OnBeforeRename()
    begin
        Log.Add('S1.BR');
    end;
    trigger OnRename()
    begin
        Log.Add('S1.R');
    end;
    trigger OnAfterRename()
    begin
        Log.Add('S1.AR');
    end;
}
