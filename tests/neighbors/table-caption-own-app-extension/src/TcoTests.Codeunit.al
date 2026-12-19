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
}
