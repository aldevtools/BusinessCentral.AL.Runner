// PR 2374 measures the full-width Code link. Other adjacent calls keep the main behavior.
codeunit 59500 "Assist Neighbors"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure LinkBeforeId()
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        Host.OpenNew();
        Host."Detail Code".SetValue('DETAIL-A');
        Host.Id.SetValue(1);
        Host.Detail.Code.AssistEdit();
        Host.Close();
    end;

    [Test]
    procedure LinkWrittenTwice()
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        Host.OpenNew();
        Host.Id.SetValue(1);
        Host."Detail Code".SetValue('DETAIL-A');
        Host."Detail Code".SetValue('DETAIL-B');
        Host.Detail.Code.AssistEdit();
        Host.Close();
    end;

    [Test]
    procedure EmptyLinkThenCode()
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        Host.OpenNew();
        Host.Id.SetValue(1);
        Host."Detail Code".SetValue('');
        Host."Detail Code".SetValue('DETAIL-A');
        Host.Detail.Code.AssistEdit();
        Host.Close();
    end;

    [Test]
    procedure ValueInsteadOfSetValue()
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        Host.OpenNew();
        Host.Id.Value(1);
        Host."Detail Code".Value('DETAIL-A');
        Host.Detail.Code.AssistEdit();
        Host.Close();
    end;

    [Test]
    procedure LinkOnHeaderKey()
    var
        Host: TestPage "Assist Host 59504";
    begin
        Initialize();
        Host.OpenNew();
        Host.Id.SetValue('DETAIL-A');
        Host."Detail Code".SetValue('DETAIL-A');
        Host.Detail.Code.AssistEdit();
        Host.Close();
    end;

    [Test]
    procedure PartTriggerWritesRecord()
    var
        Host: TestPage "Assist Host 59505";
    begin
        Initialize();
        Host.OpenNew();
        Host.Id.SetValue(1);
        Host."Detail Code".SetValue('DETAIL-A');
        Host.Detail.Code.AssistEdit();
        Host.Close();
    end;

    [Test]
    procedure HostRowTrigger()
    var
        Host: TestPage "Assist Host 59506";
    begin
        Initialize();
        Host.OpenNew();
        Host.Id.SetValue(1);
        Host."Detail Code".SetValue('DETAIL-A');
        Host.Detail.Code.AssistEdit();
        Host.Close();
    end;

    [Test]
    procedure NewRecordTrigger()
    var
        Host: TestPage "Assist Host 59507";
    begin
        Initialize();
        Host.OpenNew();
        Host.Id.SetValue(1);
        Host."Detail Code".SetValue('DETAIL-A');
        Host.Detail.Code.AssistEdit();
        Host.Close();
    end;

    [Test]
    procedure ExtendedHost()
    var
        Host: TestPage "Assist Host 59508";
    begin
        Initialize();
        Host.OpenNew();
        Host.Id.SetValue(1);
        Host."Detail Code".SetValue('DETAIL-A');
        Host.Detail.Code.AssistEdit();
        Host.Close();
    end;

    [Test]
    procedure DetailInsertTrigger()
    var
        Host: TestPage "Assist Host 59509";
    begin
        Initialize();
        Host.OpenNew();
        Host.Id.SetValue(1);
        Host."Detail Code".SetValue('DETAIL-A');
        Host.Detail.Code.AssistEdit();
        Host.Close();
    end;

    [Test]
    procedure DetailSubscriber()
    var
        Host: TestPage "Assist Host 59510";
    begin
        Initialize();
        Host.OpenNew();
        Host.Id.SetValue(1);
        Host."Detail Code".SetValue('DETAIL-A');
        Host.Detail.Code.AssistEdit();
        Host.Close();
    end;

    [Test]
    procedure ExtensionWritesRecord()
    var
        Host: TestPage "Assist Host 59511";
    begin
        Initialize();
        Host.OpenNew();
        Host.Id.SetValue(1);
        Host."Detail Code".SetValue('DETAIL-A');
        Host.Detail.Code.AssistEdit();
        Host.Close();
    end;

    [Test]
    procedure ExtensionFieldValidates()
    var
        Host: TestPage "Assist Host 59512";
    begin
        Initialize();
        Host.OpenNew();
        Host.Id.SetValue(1);
        Host."Detail Code".SetValue('DETAIL-A');
        Host.Detail.Code.AssistEdit();
        Host.Close();
    end;

    [Test]
    procedure MarkerDiffers()
    var
        Host: TestPage "Assist Host 59513";
    begin
        Initialize();
        Host.OpenNew();
        Host.Id.SetValue(1);
        Host."Detail Code".SetValue('DETAIL-A');
        Host.Detail.Code.AssistEdit();
        Host.Close();
    end;

    [Test]
    procedure DisplayedValueDiffers()
    var
        Host: TestPage "Assist Host 59514";
    begin
        Initialize();
        Host.OpenNew();
        Host.Id.SetValue(1);
        Host."Detail Code".SetValue('DETAIL-A');
        Host.Detail.Code.AssistEdit();
        Host.Close();
    end;

    [Test]
    procedure SecondKeyControl()
    var
        Host: TestPage "Assist Host 59515";
    begin
        Initialize();
        Host.OpenNew();
        Host.Id.SetValue(1);
        Host."Detail Code".SetValue('DETAIL-A');
        Host.Detail.Code.AssistEdit();
        Host.Close();
    end;

    [Test]
    procedure FullWidthLink()
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        Host.OpenNew();
        Host.Id.SetValue(1);
        Host."Detail Code".SetValue('ABCDEFGHIJKLMNOPQRST');
        Host.Detail.Code.AssistEdit();
        Host.Close();
    end;

    [Test]
    procedure LowerCaseLink()
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        Host.OpenNew();
        Host.Id.SetValue(1);
        Host."Detail Code".SetValue('detail-a');
        Host.Detail.Code.AssistEdit();
        Host.Close();
    end;

    [Test]
    procedure PipeLink()
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        Host.OpenNew();
        Host.Id.SetValue(1);
        Host."Detail Code".SetValue('A|B');
        Host.Detail.Code.AssistEdit();
        Host.Close();
    end;

    [Test]
    procedure RangeLink()
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        Host.OpenNew();
        Host.Id.SetValue(1);
        Host."Detail Code".SetValue('A..B');
        Host.Detail.Code.AssistEdit();
        Host.Close();
    end;

    [Test]
    procedure IntersectionLink()
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        Host.OpenNew();
        Host.Id.SetValue(1);
        Host."Detail Code".SetValue('A&B');
        Host.Detail.Code.AssistEdit();
        Host.Close();
    end;

    [Test]
    procedure ComparisonLink()
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        Host.OpenNew();
        Host.Id.SetValue(1);
        Host."Detail Code".SetValue('<A');
        Host.Detail.Code.AssistEdit();
        Host.Close();
    end;

    [Test]
    procedure ZeroHeaderKey()
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        Host.OpenNew();
        Host.Id.SetValue(0);
        Host."Detail Code".SetValue('DETAIL-A');
        Host.Detail.Code.AssistEdit();
        Host.Close();
    end;

    [Test]
    procedure NegativeHeaderKey()
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        Host.OpenNew();
        Host.Id.SetValue(-1);
        Host."Detail Code".SetValue('DETAIL-A');
        Host.Detail.Code.AssistEdit();
        Host.Close();
    end;

    [Test]
    procedure HostGoToKeyAfterLink()
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        Host.OpenNew();
        Host.Id.SetValue(1);
        Host."Detail Code".SetValue('DETAIL-A');
        Host.GoToKey(1);
        Host.Detail.Code.AssistEdit();
        Host.Close();
    end;

    [Test]
    procedure HostNextAfterLink()
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        Host.OpenNew();
        Host.Id.SetValue(1);
        Host."Detail Code".SetValue('DETAIL-A');
        Host.Next();
        Host.Detail.Code.AssistEdit();
        Host.Close();
    end;

    [Test]
    procedure HostPreviousAfterLink()
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        Host.OpenNew();
        Host.Id.SetValue(1);
        Host."Detail Code".SetValue('DETAIL-A');
        Host.Previous();
        Host.Detail.Code.AssistEdit();
        Host.Close();
    end;

    [Test]
    procedure HostNewAfterLink()
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        Host.OpenNew();
        Host.Id.SetValue(1);
        Host."Detail Code".SetValue('DETAIL-A');
        Host.New();
        Host.Detail.Code.AssistEdit();
        Host.Close();
    end;

    [Test]
    procedure HostFirstAfterLink()
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        Host.OpenNew();
        Host.Id.SetValue(1);
        Host."Detail Code".SetValue('DETAIL-A');
        Host.First();
        Host.Detail.Code.AssistEdit();
        Host.Close();
    end;

    [Test]
    procedure HostFieldReadAfterLink()
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        Host.OpenNew();
        Host.Id.SetValue(1);
        Host."Detail Code".SetValue('DETAIL-A');
        Host.Id.AssertEquals(1);
        Host.Detail.Code.AssistEdit();
        Host.Close();
    end;

    [Test]
    procedure MarkerBeforeKey()
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        Host.OpenNew();
        Host.Id.SetValue(1);
        Host."Detail Code".SetValue('DETAIL-A');
        asserterror Host.Detail.Marker.AssistEdit();
        Host.Detail.Code.AssistEdit();
        Host.Close();
    end;

    [Test]
    procedure AssistInputBeforeKey()
    var
        Host: TestPage "PAG ON Assist Document";
    begin
        Initialize();
        Host.OpenNew();
        Host.Id.SetValue(1);
        Host."Detail Code".SetValue('DETAIL-A');
        asserterror Host.Detail.AssistInput.AssistEdit();
        Host.Detail.Code.AssistEdit();
        Host.Close();
    end;

    local procedure Initialize()
    var
        Header: Record "PAG ON Assist Header";
        Detail: Record "PAG ON Assist Detail Row";
    begin
        Detail.DeleteAll();
        Header.DeleteAll();
    end;
}
