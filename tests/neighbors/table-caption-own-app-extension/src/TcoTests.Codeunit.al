codeunit 51870 "TCO Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure T01TableCaptionOneExtWithFields()
    var
        R: Record "TCO One Ext";
    begin
        GlobalLanguage(1031);
        Error('T01|' + R.TableCaption());
    end;

    [Test]
    procedure T02RecordRefCaptionOneExtWithFields()
    var
        RR: RecordRef;
    begin
        GlobalLanguage(1031);
        RR.Open(DATABASE::"TCO One Ext");
        Error('T02|' + RR.Caption());
    end;

    [Test]
    procedure T03TableCaptionOneExtNoFields()
    var
        R: Record "TCO One No Field";
    begin
        GlobalLanguage(1031);
        Error('T03|' + R.TableCaption());
    end;

    [Test]
    procedure T04RecordRefCaptionOneExtNoFields()
    var
        RR: RecordRef;
    begin
        GlobalLanguage(1031);
        RR.Open(DATABASE::"TCO One No Field");
        Error('T04|' + RR.Caption());
    end;

    [Test]
    procedure T05TableCaptionTwoExt()
    var
        R: Record "TCO Two Ext";
    begin
        GlobalLanguage(1031);
        Error('T05|' + R.TableCaption());
    end;

    [Test]
    procedure T06RecordRefCaptionTwoExt()
    var
        RR: RecordRef;
    begin
        GlobalLanguage(1031);
        RR.Open(DATABASE::"TCO Two Ext");
        Error('T06|' + RR.Caption());
    end;

    [Test]
    procedure T07TableCaptionNs()
    var
        R: Record "TCO Ns Ext";
    begin
        GlobalLanguage(1031);
        Error('T07|' + R.TableCaption());
    end;

    [Test]
    procedure T08RecordRefCaptionNs()
    var
        RR: RecordRef;
    begin
        GlobalLanguage(1031);
        RR.Open(DATABASE::"TCO Ns Ext");
        Error('T08|' + RR.Caption());
    end;

    [Test]
    procedure T09FormatRecordId1OneExt()
    var
        R: Record "TCO One Ext";
    begin
        R.Init();
        R."No." := 'A';
        GlobalLanguage(1031);
        Error('T09|' + Format(R.RecordId, 0, 1));
    end;

    [Test]
    procedure T10FormatRecordId1Ns()
    var
        R: Record "TCO Ns Ext";
    begin
        R.Init();
        R."No." := 'A';
        GlobalLanguage(1031);
        Error('T10|' + Format(R.RecordId, 0, 1));
    end;

    [Test]
    procedure T11FormatRecordId9Ns()
    var
        R: Record "TCO Ns Ext";
    begin
        R.Init();
        R."No." := 'A';
        GlobalLanguage(1031);
        Error('T11|' + Format(R.RecordId, 0, 9));
    end;

    [Test]
    procedure T12GetOtherOneExtended()
    var
        Own: Record "TCO One Ext";
        Other: Record "TCO Plain";
    begin
        Other.Init();
        Other."No." := 'X';
        GlobalLanguage(1031);
        Own.Get(Other.RecordId);
    end;

    [Test]
    procedure T13GetOtherBothExtended()
    var
        Own: Record "TCO One Ext";
        Other: Record "TCO Two Ext";
    begin
        Other.Init();
        Other."No." := 'X';
        GlobalLanguage(1031);
        Own.Get(Other.RecordId);
    end;

    [Test]
    procedure T14GetOtherReceiverExtended()
    var
        Own: Record "TCO Plain";
        Other: Record "TCO One Ext";
    begin
        Other.Init();
        Other."No." := 'X';
        GlobalLanguage(1031);
        Own.Get(Other.RecordId);
    end;

    [Test]
    procedure T15TableCaptionPlain()
    var
        R: Record "TCO Plain";
    begin
        GlobalLanguage(1031);
        Error('T15|' + R.TableCaption());
    end;

    [Test]
    procedure T16RecordRefCaptionPlain()
    var
        RR: RecordRef;
    begin
        GlobalLanguage(1031);
        RR.Open(DATABASE::"TCO Plain");
        Error('T16|' + RR.Caption());
    end;

    [Test]
    procedure T17FormatRecordId1OneExtNoFields()
    var
        R: Record "TCO One No Field";
    begin
        R.Init();
        R."No." := 'A';
        GlobalLanguage(1031);
        Error('T17|' + Format(R.RecordId, 0, 1));
    end;

    [Test]
    procedure T18FormatRecordId1TwoExt()
    var
        R: Record "TCO Two Ext";
    begin
        R.Init();
        R."No." := 'A';
        GlobalLanguage(1031);
        Error('T18|' + Format(R.RecordId, 0, 1));
    end;

    [Test]
    procedure T19FormatRecordId9OneExt()
    var
        R: Record "TCO One Ext";
    begin
        R.Init();
        R."No." := 'A';
        GlobalLanguage(1031);
        Error('T19|' + Format(R.RecordId, 0, 9));
    end;

    [Test]
    procedure T20TableCaptionForeignExtension()
    var
        R: Record "TCO Foreign Base";
    begin
        GlobalLanguage(1031);
        Error('T20|' + R.TableCaption());
    end;

    [Test]
    procedure T21RecordRefCaptionForeignExtension()
    var
        RR: RecordRef;
    begin
        GlobalLanguage(1031);
        RR.Open(DATABASE::"TCO Foreign Base");
        Error('T21|' + RR.Caption());
    end;

    [Test]
    procedure T22TableCaptionMixedExtensions()
    var
        R: Record "TCO Mixed Base";
    begin
        GlobalLanguage(1031);
        Error('T22|' + R.TableCaption());
    end;

    [Test]
    procedure T23TableCaptionTwoForeignExtensions()
    var
        R: Record "TCO Two Foreign Base";
    begin
        GlobalLanguage(1031);
        Error('T23|' + R.TableCaption());
    end;

    [Test]
    procedure T24TableCaptionForeignExtensionOfNoFileBase()
    var
        R: Record "TCO No File Base";
    begin
        GlobalLanguage(1031);
        Error('T24|' + R.TableCaption());
    end;

    [Test]
    procedure T25TableCaptionThreeOwnExtensions()
    var
        R: Record "TCO Three Own Ext Base";
    begin
        GlobalLanguage(1031);
        Error('T25|' + R.TableCaption());
    end;

    [Test]
    procedure T26RecordRefCaptionThreeOwnExtensions()
    var
        RR: RecordRef;
    begin
        GlobalLanguage(1031);
        RR.Open(DATABASE::"TCO Three Own Ext Base");
        Error('T26|' + RR.Caption());
    end;

    [Test]
    procedure T27TableCaptionMixedOwnFirst()
    var
        R: Record "TCO Mixed Own First Base";
    begin
        GlobalLanguage(1031);
        Error('T27|' + R.TableCaption());
    end;

    [Test]
    procedure T28RecordRefCaptionMixedOwnFirst()
    var
        RR: RecordRef;
    begin
        GlobalLanguage(1031);
        RR.Open(DATABASE::"TCO Mixed Own First Base");
        Error('T28|' + RR.Caption());
    end;

    [Test]
    procedure T29RecordRefCaptionMixedForeignFirst()
    var
        RR: RecordRef;
    begin
        GlobalLanguage(1031);
        RR.Open(DATABASE::"TCO Mixed Base");
        Error('T29|' + RR.Caption());
    end;

    [Test]
    procedure T30RecordRefCaptionTwoForeignExtensions()
    var
        RR: RecordRef;
    begin
        GlobalLanguage(1031);
        RR.Open(DATABASE::"TCO Two Foreign Base");
        Error('T30|' + RR.Caption());
    end;

    [Test]
    procedure T31TableCaptionThreeForeignOneApp()
    var
        R: Record "TCO Three Foreign One App Base";
    begin
        GlobalLanguage(1031);
        Error('T31|' + R.TableCaption());
    end;

    [Test]
    procedure T32RecordRefCaptionThreeForeignOneApp()
    var
        RR: RecordRef;
    begin
        GlobalLanguage(1031);
        RR.Open(DATABASE::"TCO Three Foreign One App Base");
        Error('T32|' + RR.Caption());
    end;

    [Test]
    procedure T33TableCaptionTwoAppsMainFirst()
    var
        R: Record "TCO Two Apps Foreign First";
    begin
        GlobalLanguage(1031);
        Error('T33|' + R.TableCaption());
    end;

    [Test]
    procedure T34RecordRefCaptionTwoAppsMainFirst()
    var
        RR: RecordRef;
    begin
        GlobalLanguage(1031);
        RR.Open(DATABASE::"TCO Two Apps Foreign First");
        Error('T34|' + RR.Caption());
    end;

    [Test]
    procedure T35TableCaptionTwoAppsForeignFirst()
    var
        R: Record "TCO Two Apps Foreign Swap";
    begin
        GlobalLanguage(1031);
        Error('T35|' + R.TableCaption());
    end;

    [Test]
    procedure T36RecordRefCaptionTwoAppsForeignFirst()
    var
        RR: RecordRef;
    begin
        GlobalLanguage(1031);
        RR.Open(DATABASE::"TCO Two Apps Foreign Swap");
        Error('T36|' + RR.Caption());
    end;

    [Test]
    procedure T37TableCaptionThreeForeignTwoApps()
    var
        R: Record "TCO Three Foreign Two Apps";
    begin
        GlobalLanguage(1031);
        Error('T37|' + R.TableCaption());
    end;

    [Test]
    procedure T38RecordRefCaptionThreeForeignTwoApps()
    var
        RR: RecordRef;
    begin
        GlobalLanguage(1031);
        RR.Open(DATABASE::"TCO Three Foreign Two Apps");
        Error('T38|' + RR.Caption());
    end;

    [Test]
    procedure T39TableCaptionFourForeignTwoApps()
    var
        R: Record "TCO Four Foreign Two Apps Base";
    begin
        GlobalLanguage(1031);
        Error('T39|' + R.TableCaption());
    end;

    [Test]
    procedure T40RecordRefCaptionFourForeignTwoApps()
    var
        RR: RecordRef;
    begin
        GlobalLanguage(1031);
        RR.Open(DATABASE::"TCO Four Foreign Two Apps Base");
        Error('T40|' + RR.Caption());
    end;

    [Test]
    procedure T41TableCaptionOwnAndTwoForeign()
    var
        R: Record "TCO Own And Two Foreign Base";
    begin
        GlobalLanguage(1031);
        Error('T41|' + R.TableCaption());
    end;

    [Test]
    procedure T42RecordRefCaptionOwnAndTwoForeign()
    var
        RR: RecordRef;
    begin
        GlobalLanguage(1031);
        RR.Open(DATABASE::"TCO Own And Two Foreign Base");
        Error('T42|' + RR.Caption());
    end;

    [Test]
    procedure T43TableCaptionMixedTwoForeign()
    var
        R: Record "TCO Mixed Two Foreign Base";
    begin
        GlobalLanguage(1031);
        Error('T43|' + R.TableCaption());
    end;

    [Test]
    procedure T44RecordRefCaptionMixedTwoForeign()
    var
        RR: RecordRef;
    begin
        GlobalLanguage(1031);
        RR.Open(DATABASE::"TCO Mixed Two Foreign Base");
        Error('T44|' + RR.Caption());
    end;

}
