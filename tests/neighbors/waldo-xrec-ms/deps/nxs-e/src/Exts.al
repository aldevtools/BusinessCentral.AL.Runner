// Table extensions of app E: each insert or delete trigger checks xRec.Name against the caller's record (NXS Log).

tableextension 55000 "NXS E Ext 0" extends "NXS Six"
{
    trigger OnBeforeInsert()
    begin
        L('E0.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('E0.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('E0.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('E0.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('E0.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('E0.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 55001 "NXS E Ext 1" extends "NXS SixDeps"
{
    trigger OnBeforeInsert()
    begin
        L('E1.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('E1.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('E1.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('E1.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('E1.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('E1.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 55002 "NXS E Ext 2" extends "NXS Seven"
{
    trigger OnBeforeInsert()
    begin
        L('E2.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('E2.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('E2.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('E2.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('E2.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('E2.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 55003 "NXS E Ext 3" extends "NXS Many8I"
{
    trigger OnBeforeInsert()
    begin
        L('E3.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('E3.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('E3.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('E3.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('E3.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('E3.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 55004 "NXS E Ext 4" extends "NXS Many8I"
{
    trigger OnBeforeInsert()
    begin
        L('E4.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('E4.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('E4.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('E4.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('E4.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('E4.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}
