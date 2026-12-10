// Table extensions of app M: each insert or delete trigger checks xRec.Name against the caller's record (NXS Log).

tableextension 54800 "NXS M Ext 0" extends "NXS Loc"
{
    trigger OnBeforeInsert()
    begin
        L('M0.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('M0.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('M0.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('M0.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('M0.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('M0.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54801 "NXS M Ext 1" extends "NXS Many8"
{
    trigger OnBeforeInsert()
    begin
        L('M1.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('M1.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('M1.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('M1.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('M1.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('M1.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54802 "NXS M Ext 2" extends "NXS Many8"
{
    trigger OnBeforeInsert()
    begin
        L('M2.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('M2.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('M2.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('M2.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('M2.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('M2.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54803 "NXS M Ext 3" extends "NXS Many10"
{
    trigger OnBeforeInsert()
    begin
        L('M3.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('M3.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('M3.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('M3.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('M3.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('M3.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54804 "NXS M Ext 4" extends "NXS Many10"
{
    trigger OnBeforeInsert()
    begin
        L('M4.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('M4.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('M4.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('M4.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('M4.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('M4.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54805 "NXS M Ext 5" extends "NXS Many10"
{
    trigger OnBeforeInsert()
    begin
        L('M5.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('M5.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('M5.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('M5.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('M5.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('M5.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54806 "NXS M Ext 6" extends "NXS Many10C"
{
    trigger OnBeforeInsert()
    begin
        L('M6.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('M6.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('M6.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('M6.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('M6.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('M6.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54807 "NXS M Ext 7" extends "NXS Many10C"
{
    trigger OnBeforeInsert()
    begin
        L('M7.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('M7.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('M7.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('M7.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('M7.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('M7.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54808 "NXS M Ext 8" extends "NXS Many10C"
{
    trigger OnBeforeInsert()
    begin
        L('M8.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('M8.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('M8.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('M8.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('M8.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('M8.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54809 "NXS M Ext 9" extends "NXS Many10T"
{
    trigger OnBeforeInsert()
    begin
        L('M9.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('M9.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('M9.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('M9.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('M9.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('M9.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54810 "NXS M Ext 10" extends "NXS Many10T"
{
    trigger OnBeforeInsert()
    begin
        L('M10.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('M10.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('M10.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('M10.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('M10.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('M10.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54811 "NXS M Ext 11" extends "NXS Many9"
{
    trigger OnBeforeInsert()
    begin
        L('M11.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('M11.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('M11.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('M11.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('M11.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('M11.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54812 "NXS M Ext 12" extends "NXS Many9"
{
    trigger OnBeforeInsert()
    begin
        L('M12.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('M12.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('M12.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('M12.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('M12.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('M12.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54813 "NXS M Ext 13" extends "NXS Many9"
{
    trigger OnBeforeInsert()
    begin
        L('M13.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('M13.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('M13.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('M13.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('M13.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('M13.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54814 "NXS M Ext 14" extends "NXS Many11"
{
    trigger OnBeforeInsert()
    begin
        L('M14.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('M14.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('M14.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('M14.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('M14.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('M14.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54815 "NXS M Ext 15" extends "NXS Many11"
{
    trigger OnBeforeInsert()
    begin
        L('M15.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('M15.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('M15.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('M15.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('M15.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('M15.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54816 "NXS M Ext 16" extends "NXS Many11"
{
    trigger OnBeforeInsert()
    begin
        L('M16.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('M16.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('M16.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('M16.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('M16.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('M16.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54817 "NXS M Ext 17" extends "NXS Many8U"
{
    trigger OnBeforeInsert()
    begin
        L('M17.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('M17.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('M17.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('M17.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('M17.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('M17.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54818 "NXS M Ext 18" extends "NXS Many8U"
{
    trigger OnBeforeInsert()
    begin
        L('M18.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('M18.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('M18.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('M18.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('M18.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('M18.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54819 "NXS M Ext 19" extends "NXS Many8U"
{
    trigger OnBeforeInsert()
    begin
        L('M19.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('M19.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('M19.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('M19.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('M19.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('M19.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54820 "NXS M Ext 20" extends "NXS Many5"
{
    trigger OnBeforeInsert()
    begin
        L('M20.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('M20.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('M20.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('M20.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('M20.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('M20.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54821 "NXS M Ext 21" extends "NXS Many5"
{
    trigger OnBeforeInsert()
    begin
        L('M21.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('M21.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('M21.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('M21.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('M21.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('M21.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54822 "NXS M Ext 22" extends "NXS Six"
{
    trigger OnBeforeInsert()
    begin
        L('M22.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('M22.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('M22.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('M22.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('M22.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('M22.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54823 "NXS M Ext 23" extends "NXS Seven"
{
    trigger OnBeforeInsert()
    begin
        L('M23.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('M23.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('M23.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('M23.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('M23.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('M23.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54824 "NXS M Ext 24" extends "NXS Seven"
{
    trigger OnBeforeInsert()
    begin
        L('M24.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('M24.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('M24.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('M24.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('M24.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('M24.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54825 "NXS M Ext 25" extends "NXS Four"
{
    trigger OnBeforeInsert()
    begin
        L('M25.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('M25.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('M25.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('M25.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('M25.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('M25.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54826 "NXS M Ext 26" extends "NXS Four"
{
    trigger OnBeforeInsert()
    begin
        L('M26.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('M26.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('M26.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('M26.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('M26.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('M26.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54827 "NXS M Ext 27" extends "NXS Four"
{
    trigger OnBeforeInsert()
    begin
        L('M27.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('M27.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('M27.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('M27.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('M27.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('M27.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54828 "NXS M Ext 28" extends "NXS Four"
{
    trigger OnBeforeInsert()
    begin
        L('M28.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('M28.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('M28.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('M28.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('M28.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('M28.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54829 "NXS M Ext 29" extends "NXS Own"
{
    trigger OnBeforeInsert()
    begin
        ExtMode();
        L('M29.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('M29.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('M29.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('M29.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('M29.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('M29.OnAfterDelete');
    end;

    local procedure ExtMode()
    var
        Log: Codeunit "NXS Log";
    begin
        if Log.GetMode() = 'extvalidate' then
            Validate(Aux, 'EXTV');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54840 "NXS M ParentX Ext" extends "NXS ParentX"
{
    trigger OnInsert()
    var
        Loc: Record "NXS Loc";
    begin
        Loc.Init();
        Loc."Entry No." := 3;
        Loc.Validate(Name, 'CALLER');
        Loc.Insert(true);
    end;
}

tableextension 54841 "NXS M Ext 30" extends "NXS Many8I"
{
    trigger OnBeforeInsert()
    begin
        L('M30.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('M30.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('M30.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('M30.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('M30.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('M30.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54842 "NXS M Ext 31" extends "NXS Many8I"
{
    trigger OnBeforeInsert()
    begin
        L('M31.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('M31.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('M31.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('M31.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('M31.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('M31.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54843 "NXS M Ext 32" extends "NXS Three5"
{
    trigger OnBeforeInsert()
    begin
        L('M32.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('M32.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('M32.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('M32.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('M32.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('M32.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54844 "NXS M Ext 33" extends "NXS Three5"
{
    trigger OnBeforeInsert()
    begin
        L('M33.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('M33.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('M33.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('M33.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('M33.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('M33.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}
