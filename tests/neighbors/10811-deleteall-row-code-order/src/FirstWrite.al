// The first write of a table asks its setup. Under the mask 4 the probe's first write is RecordRef.DeleteAll(false), and its
// setup subscriber raises nothing. One test per codeunit, so that each write is the first one of its session.

codeunit 50120 "DN First 1"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Mask4_First_NormalSetupReturns_DeleteAll()
    var
        Mode: Codeunit "DN Mode";
        RecRef: RecordRef;
    begin
        Mode.Set('');
        RecRef.Open(Database::"DN Mask Row");
        RecRef.DeleteAll(false);
    end;
}

codeunit 50121 "DN First 2"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Mask4_First_NormalSetupReturns_InsertTrue()
    var
        Mode: Codeunit "DN Mode";
        RecRef: RecordRef;
    begin
        Mode.Set('');
        RecRef.Open(Database::"DN Mask Row");
        RecRef.Field(1).Value := 1;
        asserterror RecRef.Insert(true);
    end;
}

codeunit 50122 "DN First 3"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Mask4_First_NormalSetupRaises_DeleteAll()
    var
        Mode: Codeunit "DN Mode";
        RecRef: RecordRef;
    begin
        Mode.Set('setup raises');
        RecRef.Open(Database::"DN Mask Row");
        asserterror RecRef.DeleteAll(false);
    end;
}

codeunit 50123 "DN First 4"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Mask4_First_NormalSetupRaises_InsertTrue()
    var
        Mode: Codeunit "DN Mode";
        RecRef: RecordRef;
    begin
        Mode.Set('setup raises');
        RecRef.Open(Database::"DN Mask Row");
        RecRef.Field(1).Value := 1;
        asserterror RecRef.Insert(true);
    end;
}

codeunit 50124 "DN First 5"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Mask4_First_PlatformSetupReturns_DeleteAll()
    var
        Mode: Codeunit "DN Mode";
        RecRef: RecordRef;
    begin
        Mode.Set('platform');
        RecRef.Open(Database::"API Webhook Subscription");
        asserterror RecRef.DeleteAll(false);
    end;
}

codeunit 50125 "DN First 6"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Mask4_First_PlatformSetupReturns_InsertTrue()
    var
        Mode: Codeunit "DN Mode";
        RecRef: RecordRef;
    begin
        Mode.Set('platform');
        RecRef.Open(Database::"API Webhook Subscription");
        RecRef.Field(1).Value := 'a';
        asserterror RecRef.Insert(true);
    end;
}

codeunit 50126 "DN First 7"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Mask4_First_PlatformSetupRaises_DeleteAll()
    var
        Mode: Codeunit "DN Mode";
        RecRef: RecordRef;
    begin
        Mode.Set('platform setup raises');
        RecRef.Open(Database::"API Webhook Subscription");
        asserterror RecRef.DeleteAll(false);
    end;
}

codeunit 50127 "DN First 8"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Mask4_First_PlatformSetupRaises_InsertTrue()
    var
        Mode: Codeunit "DN Mode";
        RecRef: RecordRef;
    begin
        Mode.Set('platform setup raises');
        RecRef.Open(Database::"API Webhook Subscription");
        RecRef.Field(1).Value := 'a';
        asserterror RecRef.Insert(true);
    end;
}
