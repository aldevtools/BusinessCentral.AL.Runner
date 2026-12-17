// These adjacent calls must keep the original outcome and carry no OpenNew assumption.
// Native claims for the two measured sequences stay in the original codeunit.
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

    local procedure Initialize()
    var
        Header: Record "PAG ON Assist Header";
        Detail: Record "PAG ON Assist Detail Row";
    begin
        Detail.DeleteAll();
        Header.DeleteAll();
    end;
}
