// Rows of tables and extensions of other apps, with BC's answers (standalone apps, BC 28.5).
tableextension 71129 "KP Dep Row Ext" extends "KP Dep Row"
{
    fields
    {
        field(71300; MLive; Integer) { }
        field(71301; MOff; Integer) { }
        field(71302; MOffSum; Integer) { }
        field(71303; MOffUni; Integer) { }
        field(71304; MOffPend; Integer) { }
        field(71305; MRem; Integer) { }
        field(71306; MRemAll; Integer) { }
        field(71307; MLast; Integer) { }
        field(71308; MAmt; Decimal) { }
    }
    keys
    {
        key(MKLive; MLive) {  }
        key(MKOff; MOff) { Enabled = false; }
        key(MKOffSum; MOffSum) { Enabled = false; SumIndexFields = MAmt; }
        key(MKOffUni; MOffUni) { Enabled = false; }
        key(MKOffPend; MOffPend) { Enabled = false; ObsoleteState = Pending; ObsoleteReason = 'r'; ObsoleteTag = '1.0'; }
        key(MKRem; MRem) { ObsoleteState = Removed; ObsoleteReason = 'r'; ObsoleteTag = '1.0'; }
        key(MKRemAll; MRemAll) { Enabled = false; SumIndexFields = MAmt; ObsoleteState = Removed; ObsoleteReason = 'r'; ObsoleteTag = '1.0'; }
        key(MKLast; MLast) {  }
    }
}

codeunit 71121 "Chk Removed Key Apps"
{
    Subtype = Test;

    local procedure CheckFull(Expected: Text; TableNo: Integer)
    var
        K: Record "Key";
        Found: Text;
    begin
        K.SetRange(TableNo, TableNo);
        if K.FindSet() then
            repeat
                Found += StrSubstNo('[%1 %2 E=%3 C=%4 U=%5 O=%6', K."No.", K."Key", Format(K.Enabled, 0, 2), Format(K.Clustered, 0, 2), Format(K.Unique, 0, 2), Format(K.ObsoleteState, 0, 2));
                Found += StrSubstNo(' S=%1 SIFT=%2]', K.SumIndexFields, Format(K.MaintainSIFTIndex, 0, 2));
            until K.Next() = 0;
        if Found <> Expected then
            Error('rows %1', Found);
    end;

    [Test]
    procedure DependencyTable_AndOwnExtension_RowsAsBc()
    var
        Expected: Text;
    begin
        Expected += '[1 Id E=1 C=1 U=0 O=0 S= SIFT=0][2 DLive E=1 C=0 U=0 O=0 S= SIFT=0][3 DOff E=0 C=0 U=0 O=0 S= SIFT=0]';
        Expected += '[4 DOffSum E=0 C=0 U=0 O=0 S=DAmt SIFT=0][5 DOffUni E=0 C=0 U=1 O=0 S= SIFT=0][6 DOffPend E=0 C=0 U=0 O=1 S= SIFT=0]';
        Expected += '[7 DRem E=1 C=0 U=0 O=2 S= SIFT=0][8 DRemAll E=0 C=0 U=1 O=2 S=DAmt SIFT=0][9 DLast E=1 C=0 U=0 O=0 S= SIFT=0]';
        Expected += '[10 MLive E=1 C=0 U=0 O=0 S= SIFT=0][11 MOff E=0 C=0 U=0 O=0 S= SIFT=0][12 MOffSum E=0 C=0 U=0 O=0 S=MAmt SIFT=0]';
        Expected += '[13 MOffUni E=0 C=0 U=0 O=0 S= SIFT=0][14 MOffPend E=0 C=0 U=0 O=1 S= SIFT=0][15 MRem E=1 C=0 U=0 O=2 S= SIFT=0]';
        Expected += '[16 MRemAll E=0 C=0 U=0 O=2 S=MAmt SIFT=0][17 MLast E=1 C=0 U=0 O=0 S= SIFT=0][18 $systemId E=1 C=0 U=1 O=0 S= SIFT=0]';
        CheckFull(Expected, Database::"KP Dep Row");
    end;

    [Test]
    procedure ExtensionsOfTwoApps_RowsAsBc()
    var
        Expected: Text;
    begin
        Expected += '[1 Id E=1 C=1 U=0 O=0 S= SIFT=0][2 SALive E=1 C=0 U=0 O=0 S= SIFT=0][3 SAOff E=0 C=0 U=0 O=0 S= SIFT=0]';
        Expected += '[4 SARem E=1 C=0 U=0 O=2 S= SIFT=0][5 XaLive E=1 C=0 U=0 O=0 S= SIFT=0][6 XaOff E=0 C=0 U=0 O=0 S= SIFT=0]';
        Expected += '[7 XaOffSum E=0 C=0 U=0 O=0 S=XaAmt SIFT=0][8 XaRem E=1 C=0 U=0 O=2 S= SIFT=0][9 XaLast E=1 C=0 U=0 O=0 S= SIFT=0]';
        Expected += '[10 YaLive E=1 C=0 U=0 O=0 S= SIFT=0][11 YaOff E=0 C=0 U=0 O=0 S= SIFT=0][12 YaOffSum E=0 C=0 U=0 O=0 S=YaAmt SIFT=0]';
        Expected += '[13 YaRem E=1 C=0 U=0 O=2 S= SIFT=0][14 YaLast E=1 C=0 U=0 O=0 S= SIFT=0][15 $systemId E=1 C=0 U=1 O=0 S= SIFT=0]';
        CheckFull(Expected, Database::"KP Shared A");
    end;

    [Test]
    procedure ExtensionsOfTwoApps_ReversedIdsAndNames_RowsAsBc()
    var
        Expected: Text;
    begin
        Expected += '[1 Id E=1 C=1 U=0 O=0 S= SIFT=0][2 SBLive E=1 C=0 U=0 O=0 S= SIFT=0][3 SBOff E=0 C=0 U=0 O=0 S= SIFT=0]';
        Expected += '[4 SBRem E=1 C=0 U=0 O=2 S= SIFT=0][5 XzLive E=1 C=0 U=0 O=0 S= SIFT=0][6 XzOff E=0 C=0 U=0 O=0 S= SIFT=0]';
        Expected += '[7 XzOffSum E=0 C=0 U=0 O=0 S=XzAmt SIFT=0][8 XzRem E=1 C=0 U=0 O=2 S= SIFT=0][9 XzLast E=1 C=0 U=0 O=0 S= SIFT=0]';
        Expected += '[10 YzLive E=1 C=0 U=0 O=0 S= SIFT=0][11 YzOff E=0 C=0 U=0 O=0 S= SIFT=0][12 YzOffSum E=0 C=0 U=0 O=0 S=YzAmt SIFT=0]';
        Expected += '[13 YzRem E=1 C=0 U=0 O=2 S= SIFT=0][14 YzLast E=1 C=0 U=0 O=0 S= SIFT=0][15 $systemId E=1 C=0 U=1 O=0 S= SIFT=0]';
        CheckFull(Expected, Database::"KP Shared B");
    end;
}
