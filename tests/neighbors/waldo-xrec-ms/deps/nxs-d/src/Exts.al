// Table extensions of app D: each insert or delete trigger checks xRec.Name against the caller's record (NXS Log).

tableextension 54950 "NXS D Ext 0" extends "NXS Loc"
{
    trigger OnBeforeInsert()
    begin
        L('D0.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('D0.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('D0.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('D0.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('D0.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('D0.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54951 "NXS D Ext 1" extends "NXS Many8"
{
    trigger OnBeforeInsert()
    begin
        L('D1.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('D1.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('D1.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('D1.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('D1.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('D1.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54952 "NXS D Ext 2" extends "NXS Many8"
{
    trigger OnBeforeInsert()
    begin
        L('D2.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('D2.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('D2.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('D2.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('D2.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('D2.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54953 "NXS D Ext 3" extends "NXS Many10"
{
    trigger OnBeforeInsert()
    begin
        L('D3.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('D3.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('D3.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('D3.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('D3.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('D3.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54954 "NXS D Ext 4" extends "NXS Many10"
{
    trigger OnBeforeInsert()
    begin
        L('D4.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('D4.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('D4.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('D4.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('D4.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('D4.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54955 "NXS D Ext 5" extends "NXS Many10C"
{
    trigger OnBeforeInsert()
    begin
        L('D5.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('D5.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('D5.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('D5.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('D5.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('D5.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54956 "NXS D Ext 6" extends "NXS Many10C"
{
    trigger OnBeforeInsert()
    begin
        L('D6.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('D6.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('D6.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('D6.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('D6.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('D6.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54957 "NXS D Ext 7" extends "NXS Many10T"
{
    trigger OnBeforeInsert()
    begin
        L('D7.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('D7.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('D7.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('D7.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('D7.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('D7.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54958 "NXS D Ext 8" extends "NXS Many10T"
{
    trigger OnBeforeInsert()
    begin
        L('D8.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('D8.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('D8.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('D8.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('D8.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('D8.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54959 "NXS D Ext 9" extends "NXS Many9"
{
    trigger OnBeforeInsert()
    begin
        L('D9.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('D9.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('D9.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('D9.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('D9.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('D9.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54960 "NXS D Ext 10" extends "NXS Many9"
{
    trigger OnBeforeInsert()
    begin
        L('D10.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('D10.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('D10.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('D10.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('D10.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('D10.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54961 "NXS D Ext 11" extends "NXS Many11"
{
    trigger OnBeforeInsert()
    begin
        L('D11.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('D11.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('D11.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('D11.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('D11.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('D11.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54962 "NXS D Ext 12" extends "NXS Many11"
{
    trigger OnBeforeInsert()
    begin
        L('D12.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('D12.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('D12.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('D12.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('D12.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('D12.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54963 "NXS D Ext 13" extends "NXS Many8U"
{
    trigger OnBeforeInsert()
    begin
        L('D13.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('D13.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('D13.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('D13.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('D13.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('D13.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54964 "NXS D Ext 14" extends "NXS Many5"
{
    trigger OnBeforeInsert()
    begin
        L('D14.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('D14.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('D14.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('D14.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('D14.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('D14.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54965 "NXS D Ext 15" extends "NXS Six"
{
    trigger OnBeforeInsert()
    begin
        L('D15.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('D15.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('D15.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('D15.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('D15.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('D15.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54966 "NXS D Ext 16" extends "NXS SixDeps"
{
    trigger OnBeforeInsert()
    begin
        L('D16.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('D16.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('D16.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('D16.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('D16.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('D16.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54967 "NXS D Ext 17" extends "NXS Seven"
{
    trigger OnBeforeInsert()
    begin
        L('D17.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('D17.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('D17.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('D17.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('D17.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('D17.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54968 "NXS D Ext 18" extends "NXS Many8I"
{
    trigger OnBeforeInsert()
    begin
        L('D18.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('D18.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('D18.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('D18.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('D18.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('D18.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54969 "NXS D Ext 19" extends "NXS Many8I"
{
    trigger OnBeforeInsert()
    begin
        L('D19.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('D19.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('D19.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('D19.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('D19.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('D19.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54970 "NXS D Ext 20" extends "NXS Three5"
{
    trigger OnBeforeInsert()
    begin
        L('D20.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('D20.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('D20.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('D20.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('D20.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('D20.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}
