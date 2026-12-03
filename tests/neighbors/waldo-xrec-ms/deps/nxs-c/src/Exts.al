// Table extensions of app C: each insert or delete trigger checks xRec.Name against the caller's record (NXS Log).

tableextension 54900 "NXS C Ext 0" extends "NXS Loc"
{
    trigger OnBeforeInsert()
    begin
        L('C0.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('C0.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('C0.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('C0.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('C0.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('C0.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54901 "NXS C Ext 1" extends "NXS Many8"
{
    trigger OnBeforeInsert()
    begin
        L('C1.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('C1.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('C1.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('C1.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('C1.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('C1.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54902 "NXS C Ext 2" extends "NXS Many8"
{
    trigger OnBeforeInsert()
    begin
        L('C2.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('C2.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('C2.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('C2.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('C2.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('C2.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54903 "NXS C Ext 3" extends "NXS Many10"
{
    trigger OnBeforeInsert()
    begin
        L('C3.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('C3.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('C3.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('C3.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('C3.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('C3.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54904 "NXS C Ext 4" extends "NXS Many10"
{
    trigger OnBeforeInsert()
    begin
        L('C4.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('C4.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('C4.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('C4.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('C4.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('C4.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54905 "NXS C Ext 5" extends "NXS Many10C"
{
    trigger OnBeforeInsert()
    begin
        L('C5.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('C5.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('C5.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('C5.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('C5.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('C5.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54906 "NXS C Ext 6" extends "NXS Many10C"
{
    trigger OnBeforeInsert()
    begin
        L('C6.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('C6.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('C6.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('C6.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('C6.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('C6.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54907 "NXS C Ext 7" extends "NXS Many10C"
{
    trigger OnBeforeInsert()
    begin
        L('C7.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('C7.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('C7.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('C7.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('C7.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('C7.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54908 "NXS C Ext 8" extends "NXS Many10T"
{
    trigger OnBeforeInsert()
    begin
        L('C8.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('C8.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('C8.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('C8.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('C8.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('C8.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54909 "NXS C Ext 9" extends "NXS Many10T"
{
    trigger OnBeforeInsert()
    begin
        L('C9.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('C9.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('C9.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('C9.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('C9.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('C9.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54910 "NXS C Ext 10" extends "NXS Many10T"
{
    trigger OnBeforeInsert()
    begin
        L('C10.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('C10.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('C10.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('C10.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('C10.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('C10.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54911 "NXS C Ext 11" extends "NXS Many9"
{
    trigger OnBeforeInsert()
    begin
        L('C11.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('C11.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('C11.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('C11.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('C11.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('C11.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54912 "NXS C Ext 12" extends "NXS Many9"
{
    trigger OnBeforeInsert()
    begin
        L('C12.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('C12.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('C12.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('C12.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('C12.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('C12.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54913 "NXS C Ext 13" extends "NXS Many11"
{
    trigger OnBeforeInsert()
    begin
        L('C13.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('C13.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('C13.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('C13.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('C13.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('C13.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54914 "NXS C Ext 14" extends "NXS Many11"
{
    trigger OnBeforeInsert()
    begin
        L('C14.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('C14.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('C14.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('C14.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('C14.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('C14.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54915 "NXS C Ext 15" extends "NXS Many11"
{
    trigger OnBeforeInsert()
    begin
        L('C15.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('C15.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('C15.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('C15.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('C15.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('C15.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54916 "NXS C Ext 16" extends "NXS Many8U"
{
    trigger OnBeforeInsert()
    begin
        L('C16.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('C16.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('C16.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('C16.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('C16.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('C16.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54917 "NXS C Ext 17" extends "NXS Many5"
{
    trigger OnBeforeInsert()
    begin
        L('C17.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('C17.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('C17.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('C17.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('C17.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('C17.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54918 "NXS C Ext 18" extends "NXS Six"
{
    trigger OnBeforeInsert()
    begin
        L('C18.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('C18.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('C18.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('C18.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('C18.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('C18.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54919 "NXS C Ext 19" extends "NXS SixDeps"
{
    trigger OnBeforeInsert()
    begin
        L('C19.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('C19.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('C19.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('C19.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('C19.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('C19.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54920 "NXS C Ext 20" extends "NXS Seven"
{
    trigger OnBeforeInsert()
    begin
        L('C20.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('C20.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('C20.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('C20.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('C20.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('C20.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54921 "NXS C Ext 21" extends "NXS Three5"
{
    trigger OnBeforeInsert()
    begin
        L('C21.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('C21.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('C21.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('C21.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('C21.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('C21.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}
