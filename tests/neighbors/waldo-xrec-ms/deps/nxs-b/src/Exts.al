// Table extensions of app B: each insert or delete trigger checks xRec.Name against the caller's record (NXS Log).

tableextension 54850 "NXS B Ext 0" extends "NXS Loc"
{
    trigger OnBeforeInsert()
    begin
        L('B0.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('B0.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('B0.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('B0.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('B0.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('B0.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54851 "NXS B Ext 1" extends "NXS Many8"
{
    trigger OnBeforeInsert()
    begin
        L('B1.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('B1.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('B1.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('B1.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('B1.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('B1.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54852 "NXS B Ext 2" extends "NXS Many8"
{
    trigger OnBeforeInsert()
    begin
        L('B2.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('B2.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('B2.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('B2.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('B2.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('B2.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54853 "NXS B Ext 3" extends "NXS Many10"
{
    trigger OnBeforeInsert()
    begin
        L('B3.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('B3.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('B3.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('B3.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('B3.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('B3.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54854 "NXS B Ext 4" extends "NXS Many10"
{
    trigger OnBeforeInsert()
    begin
        L('B4.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('B4.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('B4.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('B4.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('B4.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('B4.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54855 "NXS B Ext 5" extends "NXS Many10"
{
    trigger OnBeforeInsert()
    begin
        L('B5.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('B5.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('B5.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('B5.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('B5.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('B5.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54856 "NXS B Ext 6" extends "NXS Many10C"
{
    trigger OnBeforeInsert()
    begin
        L('B6.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('B6.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('B6.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('B6.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('B6.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('B6.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54857 "NXS B Ext 7" extends "NXS Many10C"
{
    trigger OnBeforeInsert()
    begin
        L('B7.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('B7.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('B7.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('B7.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('B7.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('B7.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54858 "NXS B Ext 8" extends "NXS Many10T"
{
    trigger OnBeforeInsert()
    begin
        L('B8.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('B8.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('B8.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('B8.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('B8.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('B8.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54859 "NXS B Ext 9" extends "NXS Many10T"
{
    trigger OnBeforeInsert()
    begin
        L('B9.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('B9.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('B9.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('B9.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('B9.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('B9.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54860 "NXS B Ext 10" extends "NXS Many10T"
{
    trigger OnBeforeInsert()
    begin
        L('B10.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('B10.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('B10.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('B10.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('B10.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('B10.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54861 "NXS B Ext 11" extends "NXS Many9"
{
    trigger OnBeforeInsert()
    begin
        L('B11.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('B11.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('B11.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('B11.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('B11.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('B11.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54862 "NXS B Ext 12" extends "NXS Many9"
{
    trigger OnBeforeInsert()
    begin
        L('B12.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('B12.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('B12.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('B12.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('B12.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('B12.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54863 "NXS B Ext 13" extends "NXS Many11"
{
    trigger OnBeforeInsert()
    begin
        L('B13.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('B13.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('B13.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('B13.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('B13.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('B13.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54864 "NXS B Ext 14" extends "NXS Many11"
{
    trigger OnBeforeInsert()
    begin
        L('B14.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('B14.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('B14.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('B14.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('B14.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('B14.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54865 "NXS B Ext 15" extends "NXS Many11"
{
    trigger OnBeforeInsert()
    begin
        L('B15.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('B15.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('B15.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('B15.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('B15.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('B15.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54866 "NXS B Ext 16" extends "NXS Many8U"
{
    trigger OnBeforeInsert()
    begin
        L('B16.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('B16.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('B16.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('B16.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('B16.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('B16.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54867 "NXS B Ext 17" extends "NXS Many8U"
{
    trigger OnBeforeInsert()
    begin
        L('B17.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('B17.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('B17.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('B17.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('B17.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('B17.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54868 "NXS B Ext 18" extends "NXS Many8U"
{
    trigger OnBeforeInsert()
    begin
        L('B18.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('B18.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('B18.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('B18.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('B18.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('B18.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54869 "NXS B Ext 19" extends "NXS Many5"
{
    trigger OnBeforeInsert()
    begin
        L('B19.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('B19.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('B19.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('B19.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('B19.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('B19.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54870 "NXS B Ext 20" extends "NXS Six"
{
    trigger OnBeforeInsert()
    begin
        L('B20.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('B20.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('B20.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('B20.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('B20.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('B20.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54871 "NXS B Ext 21" extends "NXS SixDeps"
{
    trigger OnBeforeInsert()
    begin
        L('B21.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('B21.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('B21.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('B21.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('B21.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('B21.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54872 "NXS B Ext 22" extends "NXS SixDeps"
{
    trigger OnBeforeInsert()
    begin
        L('B22.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('B22.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('B22.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('B22.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('B22.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('B22.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54873 "NXS B Ext 23" extends "NXS Seven"
{
    trigger OnBeforeInsert()
    begin
        L('B23.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('B23.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('B23.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('B23.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('B23.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('B23.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54874 "NXS B Ext 24" extends "NXS Own"
{
    trigger OnBeforeInsert()
    begin
        L('B24.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('B24.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('B24.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('B24.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('B24.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('B24.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54875 "NXS B Ext 25" extends "NXS Many8I"
{
    trigger OnBeforeInsert()
    begin
        L('B25.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('B25.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('B25.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('B25.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('B25.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('B25.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54876 "NXS B Ext 26" extends "NXS Many8I"
{
    trigger OnBeforeInsert()
    begin
        L('B26.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('B26.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('B26.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('B26.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('B26.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('B26.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}

tableextension 54877 "NXS B Ext 27" extends "NXS Three5"
{
    trigger OnBeforeInsert()
    begin
        L('B27.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        L('B27.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        L('B27.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        L('B27.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        L('B27.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        L('B27.OnAfterDelete');
    end;

    local procedure L(Tag: Text)
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Check(Tag, xRec.Name);
    end;
}
