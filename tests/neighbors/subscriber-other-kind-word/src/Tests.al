codeunit 53910 "NB KW Tests"
{
    Subtype = Test;

    [Test]
    procedure Call_CodeunitEvent()
    var
        Pub: Codeunit "NB KW Pub";
    begin
        Check(Pub.Raise(), 'CodeunitTypeDatabaseWord;CodeunitTypeOwnWord;CodeunitTypePageWord;CodeunitTypeReportWord;');
    end;

    [Test]
    procedure Call_ReportEvent()
    var
        Rep: Report "NB KW Rep";
    begin
        Check(Rep.Raise(), 'ReportTypeCodeunitWord;ReportTypePageWord;');
    end;

    [Test]
    procedure Call_Twin_SameId()
    var
        Other: Codeunit "NB KW Other";
    begin
        Check(Other.Raise(), 'CodeunitTypeTwinReportWord;');
    end;

    [Test]
    procedure Call_Twin_SameName()
    var
        Twin: Codeunit "NB KW Twin";
    begin
        Check(Twin.Raise(), '');
    end;

    [Test]
    procedure Call_DepSubscriber_SameId()
    var
        WithTheId: Codeunit "NB KW Dep Id";
    begin
        Check(WithTheId.Raise(), 'DepReportWord;');
    end;

    [Test]
    procedure Call_DepSubscriber_SameName()
    var
        WithTheName: Codeunit "NB KW Dep Rep 2";
    begin
        Check(WithTheName.Raise(), '');
    end;

    [Test]
    procedure Call_TableInsert()
    var
        Rec: Record "NB KW Rec";
    begin
        Rec.Id := 1;
        Rec.Insert();
        Check(Rec.Log, 'TableTypeCodeunitWordInsert;');
    end;

    [Test]
    procedure Call_TableValidate()
    var
        Rec: Record "NB KW Rec";
    begin
        Rec.Validate(Txt, 'A');
        Check(Rec.Log, 'TableTypeReportWordValidate;');
    end;

    [Test]
    procedure Call_PageOpen()
    var
        Rec: Record "NB KW Rec";
        Card: TestPage "NB KW Card";
    begin
        Card.OpenView();
        Card.Close();
        Check(Format(Rec.Get(77), 0, 9), 'true');
    end;

    [Test]
    procedure Call_Manual()
    var
        Pub: Codeunit "NB KW Pub";
        ManualSubscriber: Codeunit "NB KW Manual";
        Log: Text;
    begin
        Log := '1' + Pub.RaiseManual();
        BindSubscription(ManualSubscriber);
        Log += '2' + Pub.RaiseManual();
        UnbindSubscription(ManualSubscriber);
        Log += '3' + Pub.RaiseManual();
        Check(Log, '12ManualReportWord;3');
    end;

    // The Query:: word is not measured: main's answer (the subscriber is not called).
    [Test]
    procedure Call_BusinessEvent_QueryWordNotCalled()
    var
        Pub: Codeunit "NB KW Pub";
    begin
        Check(Pub.RaiseBusiness(), 'CodeunitTypeReportWordBusiness;');
    end;

    [Test]
    procedure Row_CodeunitTypeReportWord()
    begin
        Row(53903, 'CodeunitTypeReportWord', 'Integration;Codeunit;53900;OnKwd;Yes;;Static-Automatic');
    end;

    [Test]
    procedure Row_CodeunitTypePageWord()
    begin
        Row(53903, 'CodeunitTypePageWord', 'Integration;Codeunit;53900;OnKwd;Yes;;Static-Automatic');
    end;

    [Test]
    procedure Row_CodeunitTypeDatabaseWord()
    begin
        Row(53903, 'CodeunitTypeDatabaseWord', 'Integration;Codeunit;53900;OnKwd;Yes;;Static-Automatic');
    end;

    [Test]
    procedure Row_CodeunitTypeOwnWord()
    begin
        Row(53903, 'CodeunitTypeOwnWord', 'Integration;Codeunit;53900;OnKwd;Yes;;Static-Automatic');
    end;

    [Test]
    procedure Row_Business()
    begin
        Row(53903, 'CodeunitTypeReportWordBusiness', 'Business;Codeunit;53900;OnKwdBusiness;Yes;;Static-Automatic');
    end;

    [Test]
    procedure Row_Twin()
    begin
        Row(53903, 'CodeunitTypeTwinReportWord', 'Integration;Codeunit;53901;OnKwdTwin;Yes;;Static-Automatic');
    end;

    [Test]
    procedure Row_ReportTypeCodeunitWord()
    begin
        Row(53903, 'ReportTypeCodeunitWord', 'Integration;Report;53900;OnKwdRep;Yes;;Static-Automatic');
    end;

    [Test]
    procedure Row_ReportTypePageWord()
    begin
        Row(53903, 'ReportTypePageWord', 'Integration;Report;53900;OnKwdRep;Yes;;Static-Automatic');
    end;

    [Test]
    procedure Row_TableInsert()
    begin
        Row(53903, 'TableTypeCodeunitWordInsert', 'Trigger;Table;53900;OnBeforeInsertEvent;Yes;;Static-Automatic');
    end;

    [Test]
    procedure Row_TableValidate()
    begin
        Row(53903, 'TableTypeReportWordValidate', 'Trigger;Table;53900;OnAfterValidateEvent - Txt;Yes;;Static-Automatic');
    end;

    [Test]
    procedure Row_PageOpen()
    begin
        Row(53903, 'PageTypeCodeunitWordOpen', 'Trigger;Page;53900;OnOpenPageEvent;Yes;;Static-Automatic');
    end;

    [Test]
    procedure Row_Manual()
    begin
        Row(53904, 'ManualReportWord', 'Integration;Codeunit;53900;OnKwdManual;Yes;;Manual');
    end;

    [Test]
    procedure Row_QueryWord_NotMeasured()
    begin
        Row(53905, 'CodeunitTypeQueryWord', 'Business;Codeunit;53900;OnKwdBusiness;Yes;;Static-Automatic');
    end;

    [Test]
    procedure Reader_CountPerPublisher()
    var
        EventSubscription: Record "Event Subscription";
    begin
        EventSubscription.SetRange("Subscriber Codeunit ID", 53903);
        EventSubscription.SetRange("Publisher Object Type", EventSubscription."Publisher Object Type"::Codeunit);
        EventSubscription.SetRange("Publisher Object ID", 53900);
        Check(Format(EventSubscription.Count()), '5');
    end;

    local procedure Row(SubscriberId: Integer; SubscriberFunction: Text; Expected: Text)
    var
        EventSubscription: Record "Event Subscription";
    begin
        EventSubscription.SetRange("Subscriber Codeunit ID", SubscriberId);
        EventSubscription.SetRange("Subscriber Function", SubscriberFunction);
        EventSubscription.FindFirst();
        Check(StrSubstNo('%1;%2;%3;%4;%5;%6;%7', EventSubscription."Event Type", EventSubscription."Publisher Object Type",
            EventSubscription."Publisher Object ID", EventSubscription."Published Function", EventSubscription.Active,
            EventSubscription."Error Information", EventSubscription."Subscriber Instance"), Expected);
    end;

    local procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('got <%1> expected <%2>', Actual, Expected);
    end;
}
