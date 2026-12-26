// The rows of the Key table are the same for a table of every TableType, but for the key on the SystemId (BC cells: corpus
// PR 2781, "LT Key Type Matrix" and "LT Key OnPrem Matrix").
codeunit 50390 "KM Neighbors"
{
    Subtype = Test;

    var
        Assert: Codeunit "KM Assert";

    [Test]
    procedure Live_None()
    begin
        LiveRows(Database::"KM Live None", true);
    end;

    [Test]
    procedure Index_None()
    begin
        LiveIndex(Database::"KM Live None", 28);
    end;

    [Test]
    procedure Live_Normal()
    begin
        LiveRows(Database::"KM Live Normal", true);
    end;

    [Test]
    procedure Index_Normal()
    begin
        LiveIndex(Database::"KM Live Normal", 28);
    end;

    [Test]
    procedure Live_Temporary()
    begin
        LiveRows(Database::"KM Live Temporary", false);
    end;

    [Test]
    procedure Index_Temporary()
    begin
        LiveIndex(Database::"KM Live Temporary", 27);
    end;

    [Test]
    procedure Live_CRM()
    begin
        LiveRows(Database::"KM Live CRM", false);
    end;

    [Test]
    procedure Live_CDS()
    begin
        LiveRows(Database::"KM Live CDS", false);
    end;

    [Test]
    procedure Live_ExternalSQL()
    begin
        LiveRows(Database::"KM Live ExternalSQL", false);
    end;

    [Test]
    procedure Live_Exchange()
    begin
        LiveRows(Database::"KM Live Exchange", false);
    end;

    [Test]
    procedure Live_MicrosoftGraph()
    begin
        LiveRows(Database::"KM Live MicrosoftGraph", false);
    end;

    [Test]
    procedure Gone_None()
    begin
        GoneRows(Database::"KM Gone None", true);
    end;

    [Test]
    procedure Gone_Normal()
    begin
        GoneRows(Database::"KM Gone Normal", true);
    end;

    [Test]
    procedure Gone_Temporary()
    begin
        GoneRows(Database::"KM Gone Temporary", false);
    end;

    [Test]
    procedure Gone_CRM()
    begin
        GoneRows(Database::"KM Gone CRM", false);
    end;

    [Test]
    procedure Gone_CDS()
    begin
        GoneRows(Database::"KM Gone CDS", false);
    end;

    [Test]
    procedure Gone_ExternalSQL()
    begin
        GoneRows(Database::"KM Gone ExternalSQL", false);
    end;

    [Test]
    procedure Gone_Exchange()
    begin
        GoneRows(Database::"KM Gone Exchange", false);
    end;

    [Test]
    procedure Gone_MicrosoftGraph()
    begin
        GoneRows(Database::"KM Gone MicrosoftGraph", false);
    end;

    [Test]
    procedure PkTrue_None()
    begin
        PkTrueRows(Database::"KM PkTrue None", true);
    end;

    [Test]
    procedure PkTrue_Normal()
    begin
        PkTrueRows(Database::"KM PkTrue Normal", true);
    end;

    [Test]
    procedure PkTrue_Temporary()
    begin
        PkTrueRows(Database::"KM PkTrue Temporary", false);
    end;

    [Test]
    procedure PkTrue_CRM()
    begin
        PkTrueRows(Database::"KM PkTrue CRM", false);
    end;

    [Test]
    procedure PkTrue_CDS()
    begin
        PkTrueRows(Database::"KM PkTrue CDS", false);
    end;

    [Test]
    procedure PkTrue_ExternalSQL()
    begin
        PkTrueRows(Database::"KM PkTrue ExternalSQL", false);
    end;

    [Test]
    procedure PkTrue_Exchange()
    begin
        PkTrueRows(Database::"KM PkTrue Exchange", false);
    end;

    [Test]
    procedure PkTrue_MicrosoftGraph()
    begin
        PkTrueRows(Database::"KM PkTrue MicrosoftGraph", false);
    end;

    [Test]
    procedure PkFalse_None()
    begin
        PkFalseRows(Database::"KM PkFalse None", true);
    end;

    [Test]
    procedure PkFalse_Normal()
    begin
        PkFalseRows(Database::"KM PkFalse Normal", true);
    end;

    [Test]
    procedure PkFalse_Temporary()
    begin
        PkFalseRows(Database::"KM PkFalse Temporary", false);
    end;

    [Test]
    procedure PkFalse_CRM()
    begin
        PkFalseRows(Database::"KM PkFalse CRM", false);
    end;

    [Test]
    procedure PkFalse_CDS()
    begin
        PkFalseRows(Database::"KM PkFalse CDS", false);
    end;

    [Test]
    procedure PkFalse_ExternalSQL()
    begin
        PkFalseRows(Database::"KM PkFalse ExternalSQL", false);
    end;

    [Test]
    procedure PkFalse_Exchange()
    begin
        PkFalseRows(Database::"KM PkFalse Exchange", false);
    end;

    [Test]
    procedure PkFalse_MicrosoftGraph()
    begin
        PkFalseRows(Database::"KM PkFalse MicrosoftGraph", false);
    end;

    [Test]
    procedure TwoClust_None()
    begin
        TwoClustRows(Database::"KM TwoClust None", true);
    end;

    [Test]
    procedure TwoClust_Normal()
    begin
        TwoClustRows(Database::"KM TwoClust Normal", true);
    end;

    [Test]
    procedure TwoClust_Temporary()
    begin
        TwoClustRows(Database::"KM TwoClust Temporary", false);
    end;

    [Test]
    procedure TwoClust_CRM()
    begin
        TwoClustRows(Database::"KM TwoClust CRM", false);
    end;

    [Test]
    procedure TwoClust_CDS()
    begin
        TwoClustRows(Database::"KM TwoClust CDS", false);
    end;

    [Test]
    procedure TwoClust_ExternalSQL()
    begin
        TwoClustRows(Database::"KM TwoClust ExternalSQL", false);
    end;

    [Test]
    procedure TwoClust_Exchange()
    begin
        TwoClustRows(Database::"KM TwoClust Exchange", false);
    end;

    [Test]
    procedure TwoClust_MicrosoftGraph()
    begin
        TwoClustRows(Database::"KM TwoClust MicrosoftGraph", false);
    end;

    [Test]
    procedure DisClust_None()
    begin
        DisClustRows(Database::"KM DisClust None", true);
    end;

    [Test]
    procedure DisClust_Normal()
    begin
        DisClustRows(Database::"KM DisClust Normal", true);
    end;

    [Test]
    procedure DisClust_Temporary()
    begin
        DisClustRows(Database::"KM DisClust Temporary", false);
    end;

    [Test]
    procedure DisClust_CRM()
    begin
        DisClustRows(Database::"KM DisClust CRM", false);
    end;

    [Test]
    procedure DisClust_CDS()
    begin
        DisClustRows(Database::"KM DisClust CDS", false);
    end;

    [Test]
    procedure DisClust_ExternalSQL()
    begin
        DisClustRows(Database::"KM DisClust ExternalSQL", false);
    end;

    [Test]
    procedure DisClust_Exchange()
    begin
        DisClustRows(Database::"KM DisClust Exchange", false);
    end;

    [Test]
    procedure DisClust_MicrosoftGraph()
    begin
        DisClustRows(Database::"KM DisClust MicrosoftGraph", false);
    end;

    [Test]
    procedure GoneClust_None()
    begin
        GoneClustRows(Database::"KM GoneClust None", true);
    end;

    [Test]
    procedure GoneClust_Normal()
    begin
        GoneClustRows(Database::"KM GoneClust Normal", true);
    end;

    [Test]
    procedure GoneClust_Temporary()
    begin
        GoneClustRows(Database::"KM GoneClust Temporary", false);
    end;

    [Test]
    procedure GoneClust_CRM()
    begin
        GoneClustRows(Database::"KM GoneClust CRM", false);
    end;

    [Test]
    procedure GoneClust_CDS()
    begin
        GoneClustRows(Database::"KM GoneClust CDS", false);
    end;

    [Test]
    procedure GoneClust_ExternalSQL()
    begin
        GoneClustRows(Database::"KM GoneClust ExternalSQL", false);
    end;

    [Test]
    procedure GoneClust_Exchange()
    begin
        GoneClustRows(Database::"KM GoneClust Exchange", false);
    end;

    [Test]
    procedure GoneClust_MicrosoftGraph()
    begin
        GoneClustRows(Database::"KM GoneClust MicrosoftGraph", false);
    end;

    [Test]
    procedure PendClust_None()
    begin
        PendClustRows(Database::"KM PendClust None", true);
    end;

    [Test]
    procedure PendClust_Normal()
    begin
        PendClustRows(Database::"KM PendClust Normal", true);
    end;

    [Test]
    procedure PendClust_Temporary()
    begin
        PendClustRows(Database::"KM PendClust Temporary", false);
    end;

    [Test]
    procedure PendClust_CRM()
    begin
        PendClustRows(Database::"KM PendClust CRM", false);
    end;

    [Test]
    procedure PendClust_CDS()
    begin
        PendClustRows(Database::"KM PendClust CDS", false);
    end;

    [Test]
    procedure PendClust_ExternalSQL()
    begin
        PendClustRows(Database::"KM PendClust ExternalSQL", false);
    end;

    [Test]
    procedure PendClust_Exchange()
    begin
        PendClustRows(Database::"KM PendClust Exchange", false);
    end;

    [Test]
    procedure PendClust_MicrosoftGraph()
    begin
        PendClustRows(Database::"KM PendClust MicrosoftGraph", false);
    end;

    [Test]
    procedure PkProps_None()
    begin
        PkPropsRows(Database::"KM PkProps None", true);
    end;

    [Test]
    procedure PkProps_Normal()
    begin
        PkPropsRows(Database::"KM PkProps Normal", true);
    end;

    [Test]
    procedure PkProps_Temporary()
    begin
        PkPropsRows(Database::"KM PkProps Temporary", false);
    end;

    [Test]
    procedure PkProps_CRM()
    begin
        PkPropsRows(Database::"KM PkProps CRM", false);
    end;

    [Test]
    procedure PkProps_CDS()
    begin
        PkPropsRows(Database::"KM PkProps CDS", false);
    end;

    [Test]
    procedure PkProps_ExternalSQL()
    begin
        PkPropsRows(Database::"KM PkProps ExternalSQL", false);
    end;

    [Test]
    procedure PkProps_Exchange()
    begin
        PkPropsRows(Database::"KM PkProps Exchange", false);
    end;

    [Test]
    procedure PkProps_MicrosoftGraph()
    begin
        PkPropsRows(Database::"KM PkProps MicrosoftGraph", false);
    end;

    [Test]
    procedure PkNoSift_None()
    begin
        PkNoSiftRows(Database::"KM PkNoSift None", true);
    end;

    [Test]
    procedure PkNoSift_Normal()
    begin
        PkNoSiftRows(Database::"KM PkNoSift Normal", true);
    end;

    [Test]
    procedure PkNoSift_Temporary()
    begin
        PkNoSiftRows(Database::"KM PkNoSift Temporary", false);
    end;

    [Test]
    procedure PkNoSift_CRM()
    begin
        PkNoSiftRows(Database::"KM PkNoSift CRM", false);
    end;

    [Test]
    procedure PkNoSift_CDS()
    begin
        PkNoSiftRows(Database::"KM PkNoSift CDS", false);
    end;

    [Test]
    procedure PkNoSift_ExternalSQL()
    begin
        PkNoSiftRows(Database::"KM PkNoSift ExternalSQL", false);
    end;

    [Test]
    procedure PkNoSift_Exchange()
    begin
        PkNoSiftRows(Database::"KM PkNoSift Exchange", false);
    end;

    [Test]
    procedure PkNoSift_MicrosoftGraph()
    begin
        PkNoSiftRows(Database::"KM PkNoSift MicrosoftGraph", false);
    end;

    [Test]
    procedure UniqIncl_Temporary()
    begin
        UniqInclRows(Database::"KM UniqIncl Temporary", false);
    end;

    [Test]
    procedure UniqIncl_CRM()
    begin
        UniqInclRows(Database::"KM UniqIncl CRM", false);
    end;

    [Test]
    procedure UniqIncl_CDS()
    begin
        UniqInclRows(Database::"KM UniqIncl CDS", false);
    end;

    [Test]
    procedure UniqIncl_ExternalSQL()
    begin
        UniqInclRows(Database::"KM UniqIncl ExternalSQL", false);
    end;

    [Test]
    procedure UniqIncl_Exchange()
    begin
        UniqInclRows(Database::"KM UniqIncl Exchange", false);
    end;

    [Test]
    procedure UniqIncl_MicrosoftGraph()
    begin
        UniqInclRows(Database::"KM UniqIncl MicrosoftGraph", false);
    end;

    [Test]
    procedure NoKeys_None()
    begin
        NoKeysRows(Database::"KM NoKeys None", true);
    end;

    [Test]
    procedure NoKeys_Normal()
    begin
        NoKeysRows(Database::"KM NoKeys Normal", true);
    end;

    [Test]
    procedure NoKeys_Temporary()
    begin
        NoKeysRows(Database::"KM NoKeys Temporary", false);
    end;

    [Test]
    procedure NoKeys_CRM()
    begin
        NoKeysRows(Database::"KM NoKeys CRM", false);
    end;

    [Test]
    procedure NoKeys_CDS()
    begin
        NoKeysRows(Database::"KM NoKeys CDS", false);
    end;

    [Test]
    procedure NoKeys_ExternalSQL()
    begin
        NoKeysRows(Database::"KM NoKeys ExternalSQL", false);
    end;

    [Test]
    procedure NoKeys_Exchange()
    begin
        NoKeysRows(Database::"KM NoKeys Exchange", false);
    end;

    [Test]
    procedure NoKeys_MicrosoftGraph()
    begin
        NoKeysRows(Database::"KM NoKeys MicrosoftGraph", false);
    end;

    [Test]
    procedure Ext_None()
    begin
        ExtRows(Database::"KM Ext None", true);
    end;

    [Test]
    procedure Ext_Normal()
    begin
        ExtRows(Database::"KM Ext Normal", true);
    end;

    [Test]
    procedure Ext_Temporary()
    begin
        ExtRows(Database::"KM Ext Temporary", false);
    end;

    [Test]
    procedure Ext_CRM()
    begin
        ExtRows(Database::"KM Ext CRM", false);
    end;

    [Test]
    procedure Ext_CDS()
    begin
        ExtRows(Database::"KM Ext CDS", false);
    end;

    local procedure LiveRows(TableNo: Integer; HasSystemIdKey: Boolean)
    begin
        Row(TableNo, 1, 'PK|||true|true|false|true|0|false');
        Row(TableNo, 2, 'A|||true|true|false|false|0|false');
        Row(TableNo, 3, 'B|Amt||true|true|true|false|0|false');
        Row(TableNo, 4, 'Amt|Amt||true|true|false|false|0|false');
        Row(TableNo, 5, 'A,B|Amt||true|true|true|false|0|false');
        Row(TableNo, 6, 'B,A|Amt||true|false|true|false|0|false');
        Row(TableNo, 7, 'A,Amt||Amt,A|true|true|false|false|0|false');
        Row(TableNo, 8, 'Amt,A|||true|false|false|false|0|false');
        Row(TableNo, 9, 'B,Amt|Amt|B|true|true|true|false|0|false');
        Row(TableNo, 10, 'A,PK|||true|true|false|false|0|true');
        Row(TableNo, 11, 'B,PK|||true|true|false|false|0|false');
        Row(TableNo, 12, 'Amt,PK|Amt||true|true|true|false|0|true');
        Row(TableNo, 13, 'A,B,PK|||true|true|false|false|0|false');
        Row(TableNo, 14, 'B,A,PK|||true|true|false|false|0|false');
        Row(TableNo, 15, 'A,B,Amt|||false|false|false|false|0|false');
        Row(TableNo, 16, 'B,A,Amt|Amt||false|false|false|false|0|false');
        Row(TableNo, 17, 'Amt,A,B|Amt||false|false|false|false|0|false');
        Row(TableNo, 18, 'Amt,B,A|Amt||false|false|false|false|0|false');
        Row(TableNo, 19, 'A,Amt,B||B,A|false|false|false|false|0|false');
        Row(TableNo, 20, 'B,Amt,A|||false|false|false|false|0|false');
        Row(TableNo, 21, 'Amt,B|Amt|B|false|false|false|false|0|false');
        Row(TableNo, 22, 'Amt,B,PK|||false|false|false|false|0|true');
        Row(TableNo, 23, 'Amt,A,PK|||false|false|false|false|0|false');
        Row(TableNo, 24, 'A,Amt,PK|||true|true|false|false|1|false');
        Row(TableNo, 25, 'B,Amt,PK|Amt|B|true|true|true|false|1|false');
        Row(TableNo, 26, 'A,B,Amt,PK|Amt||false|false|false|false|1|false');
        Row(TableNo, 27, '"B,C",Say "Hi"|Say "Hi",Amt|"B,C",Say "Hi"|true|true|true|false|0|false');
        Last(TableNo, 27, HasSystemIdKey);
    end;

    local procedure GoneRows(TableNo: Integer; HasSystemIdKey: Boolean)
    begin
        Row(TableNo, 1, 'PK|||true|true|false|true|0|false');
        Row(TableNo, 2, 'A|||true|true|false|false|2|false');
        Row(TableNo, 3, 'B|Amt||true|true|true|false|0|false');
        Row(TableNo, 4, 'Amt|Amt||true|true|true|false|2|false');
        Row(TableNo, 5, 'A,B|Amt||true|true|false|false|2|false');
        Row(TableNo, 6, 'B,A||A,B|true|true|false|false|2|false');
        Row(TableNo, 7, 'A,Amt|||true|false|false|false|2|false');
        Row(TableNo, 8, 'Amt,A|||false|false|false|false|2|false');
        Row(TableNo, 9, 'B,Amt|Amt||false|false|false|false|2|false');
        Row(TableNo, 10, 'Amt,B||B|false|false|false|false|2|false');
        Row(TableNo, 11, 'A,PK|||true|true|false|false|2|true');
        Row(TableNo, 12, 'B,PK|||true|true|false|false|2|false');
        Row(TableNo, 13, '"B,C",PK|Say "Hi"|"B,C"|true|true|true|false|2|false');
        Row(TableNo, 14, 'Amt,PK|||false|false|false|false|0|false');
        Row(TableNo, 15, 'A,B,PK|||true|true|false|false|0|false');
        Last(TableNo, 15, HasSystemIdKey);
    end;

    local procedure PkTrueRows(TableNo: Integer; HasSystemIdKey: Boolean)
    begin
        Row(TableNo, 1, 'PK|||true|true|false|true|0|false');
        Row(TableNo, 2, 'A|||true|true|false|false|0|false');
        Last(TableNo, 2, HasSystemIdKey);
    end;

    local procedure PkFalseRows(TableNo: Integer; HasSystemIdKey: Boolean)
    begin
        Row(TableNo, 1, 'PK|||true|true|false|true|0|false');
        Row(TableNo, 2, 'A|||true|true|false|false|0|false');
        Last(TableNo, 2, HasSystemIdKey);
    end;

    local procedure TwoClustRows(TableNo: Integer; HasSystemIdKey: Boolean)
    begin
        Row(TableNo, 1, 'PK|||true|true|false|false|0|false');
        Row(TableNo, 2, 'A||A|true|true|false|true|0|false');
        Last(TableNo, 2, HasSystemIdKey);
    end;

    local procedure DisClustRows(TableNo: Integer; HasSystemIdKey: Boolean)
    begin
        Row(TableNo, 1, 'PK|||true|true|false|false|0|false');
        Row(TableNo, 2, 'A|Amt||false|false|false|true|0|false');
        Last(TableNo, 2, HasSystemIdKey);
    end;

    local procedure GoneClustRows(TableNo: Integer; HasSystemIdKey: Boolean)
    begin
        Row(TableNo, 1, 'PK|||true|true|false|false|0|false');
        Row(TableNo, 2, 'A|||true|true|false|true|2|false');
        Row(TableNo, 3, 'B|||true|true|false|false|0|false');
        Last(TableNo, 3, HasSystemIdKey);
    end;

    local procedure PendClustRows(TableNo: Integer; HasSystemIdKey: Boolean)
    begin
        Row(TableNo, 1, 'PK|||true|true|false|false|0|false');
        Row(TableNo, 2, 'A|||true|true|false|true|1|false');
        Last(TableNo, 2, HasSystemIdKey);
    end;

    local procedure PkPropsRows(TableNo: Integer; HasSystemIdKey: Boolean)
    begin
        Row(TableNo, 1, 'PK,A|Amt|A,PK|true|true|true|true|0|false');
        Row(TableNo, 2, 'B|||true|true|false|false|0|false');
        Last(TableNo, 2, HasSystemIdKey);
    end;

    local procedure PkNoSiftRows(TableNo: Integer; HasSystemIdKey: Boolean)
    begin
        Row(TableNo, 1, 'PK|Amt||true|true|false|true|0|false');
        Last(TableNo, 1, HasSystemIdKey);
    end;

    local procedure UniqInclRows(TableNo: Integer; HasSystemIdKey: Boolean)
    begin
        Row(TableNo, 1, 'PK|||true|true|false|true|0|false');
        Row(TableNo, 2, 'A|||true|true|false|false|0|true');
        Last(TableNo, 2, HasSystemIdKey);
    end;

    local procedure NoKeysRows(TableNo: Integer; HasSystemIdKey: Boolean)
    begin
        Row(TableNo, 1, 'PK|||true|true|false|true|0|false');
        Last(TableNo, 1, HasSystemIdKey);
    end;

    local procedure ExtRows(TableNo: Integer; HasSystemIdKey: Boolean)
    begin
        Row(TableNo, 1, 'PK|||true|true|false|true|0|false');
        Row(TableNo, 2, 'A|||true|true|false|false|0|false');
        Row(TableNo, 3, 'B|||true|true|false|false|0|false');
        Row(TableNo, 4, 'Amt|Amt||true|true|true|false|0|false');
        Row(TableNo, 5, 'A,B||B,A|true|true|false|false|0|false');
        Row(TableNo, 6, 'B,A|||true|false|false|false|0|false');
        Row(TableNo, 7, 'Amt,A|Amt||false|false|false|false|0|false');
        Row(TableNo, 8, 'A,Amt|Amt||true|true|true|false|2|false');
        Row(TableNo, 9, 'B,Amt|||true|true|false|false|1|false');
        Last(TableNo, 9, HasSystemIdKey);
    end;

    // KeyCount, a disabled key and the first index outside the keys, on a RecordRef opened temporary.
    local procedure LiveIndex(TableNo: Integer; Count: Integer)
    var
        Ref: RecordRef;
        KeyR: KeyRef;
    begin
        Ref.Open(TableNo, true);
        Assert.AreEqual(Count, Ref.KeyCount(), 'KeyCount');
        KeyR := Ref.KeyIndex(15);
        Assert.IsFalse(KeyR.Active(), 'the disabled key is not active');
        Ref.CurrentKeyIndex(Count);
        Assert.AreEqual(Count, Ref.CurrentKeyIndex(), 'the last key');
        asserterror Ref.CurrentKeyIndex(15);
        Assert.AreEqual('DB:KeyNotFound', GetLastErrorCode(), 'the disabled key');
        asserterror Ref.CurrentKeyIndex(Count + 1);
        Assert.AreEqual('DB:KeyNotFound', GetLastErrorCode(), 'CurrentKeyIndex above KeyCount');
        asserterror KeyR := Ref.KeyIndex(Count + 1);
        Assert.AreEqual('IndexOutOfBounds', GetLastErrorCode(), 'KeyIndex above KeyCount');
    end;

    // Key|SumIndexFields|SQLIndex|Enabled|MaintainSQLIndex|MaintainSIFTIndex|Clustered|ObsoleteState|Unique
    local procedure Row(TableNo: Integer; KeyNo: Integer; Expected: Text)
    var
        KeyRow: Record "Key";
    begin
        KeyRow.Get(TableNo, KeyNo);
        Assert.AreEqual(Expected,
            StrSubstNo('%1|%2|%3|%4|%5|', KeyRow."Key", KeyRow.SumIndexFields, KeyRow.SQLIndex, Format(KeyRow.Enabled, 0, 9), Format(KeyRow.MaintainSQLIndex, 0, 9)) +
            StrSubstNo('%1|%2|%3|%4', Format(KeyRow.MaintainSIFTIndex, 0, 9), Format(KeyRow.Clustered, 0, 9), Format(KeyRow.ObsoleteState, 0, 9), Format(KeyRow.Unique, 0, 9)),
            StrSubstNo('key %1', KeyNo));
    end;

    // The key on the SystemId follows the declared ones, or there is no further row.
    local procedure Last(TableNo: Integer; Declared: Integer; HasSystemIdKey: Boolean)
    var
        KeyRow: Record "Key";
    begin
        KeyRow.SetRange(TableNo, TableNo);
        if HasSystemIdKey then
            Row(TableNo, Declared + 1, '$systemId||$systemId|true|true|false|false|0|true')
        else
            Assert.AreEqual(Declared, KeyRow.Count(), 'no key on the SystemId');
    end;
}
