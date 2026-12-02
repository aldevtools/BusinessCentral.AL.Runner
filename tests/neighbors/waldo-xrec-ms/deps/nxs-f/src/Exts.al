// Table extensions of app F: each insert or delete trigger checks xRec.Name against the caller's record (NXS Log).

tableextension 55050 "NXS F Ext 0" extends "NXS Six"
{
    trigger OnBeforeInsert()
    begin
        L('F0.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('F0.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('F0.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('F0.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('F0.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('F0.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 55051 "NXS F Ext 1" extends "NXS SixDeps"
{
    trigger OnBeforeInsert()
    begin
        L('F1.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('F1.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('F1.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('F1.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('F1.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('F1.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 55052 "NXS F Ext 2" extends "NXS Seven"
{
    trigger OnBeforeInsert()
    begin
        L('F2.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('F2.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('F2.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('F2.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('F2.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('F2.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

