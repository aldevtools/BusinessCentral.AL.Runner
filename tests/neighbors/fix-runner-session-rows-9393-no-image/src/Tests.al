codeunit 54110 "FRN H Hub Disabled"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure H_MarkHub()
    var
        Hub: Record "FRN Hub";
    begin
        Hub.Code := 'HUB';
        Hub.Value := SessionId();
        Hub.Insert();
        Commit();
    end;
}

codeunit 54120 "FRN I Insert"
{
    Subtype = Test;
    TestPermissions = NonRestrictive;

    trigger OnRun()
    var
        Row: Record "FRN Row";
    begin
        Row."Session Id" := SessionId();
        Row.Kind := 'INSERT';
        Row.Insert();
    end;

    // :787-:794.
    [Test]
    procedure I_Login()
    var
        Check: Codeunit "FRN Check";
    begin
        Check.Login();
    end;

    // :795: the codeunit's own row.
    [Test]
    procedure I_Own()
    var
        Check: Codeunit "FRN Check";
    begin
        Check.Equal(1, Check.Rows('INSERT', SessionId()), 'INSERT rows');
    end;
}

codeunit 54121 "FRN C Commit"
{
    Subtype = Test;
    TestPermissions = NonRestrictive;

    trigger OnRun()
    var
        Row: Record "FRN Row";
    begin
        Row."Session Id" := SessionId();
        Row.Kind := 'COMMIT';
        Row.Insert();
        Commit();
    end;

    // :831 (as :787-:794).
    [Test]
    procedure C_Login()
    var
        Check: Codeunit "FRN Check";
    begin
        Check.Login();
    end;

    // :840: its own COMMIT row is there.
    [Test]
    procedure C_Own()
    var
        Check: Codeunit "FRN Check";
    begin
        Check.Equal(1, Check.Rows('COMMIT', SessionId()), 'COMMIT rows');
    end;

    // :839: the INSERT row is gone on BC; main's carry kept (runner issue 9538).
    [Test]
    procedure C_EarlierRows()
    var
        Check: Codeunit "FRN Check";
    begin
        Check.Equal(0, Check.Rows('INSERT', SessionId()), 'INSERT rows');
    end;
}

codeunit 54130 "FRN N Reader"
{
    Subtype = Test;
    TestPermissions = NonRestrictive;

    // :869 (as :787-:794).
    [Test]
    procedure N_Login()
    var
        Check: Codeunit "FRN Check";
    begin
        Check.Login();
    end;

    // :877, :878: both rows are gone on BC; main's carry kept (runner issue 9538).
    [Test]
    procedure N_EarlierRows()
    var
        Check: Codeunit "FRN Check";
    begin
        Check.Equal(0, Check.Rows('INSERT', SessionId()) + Check.Rows('COMMIT', SessionId()), 'INSERT and COMMIT rows');
    end;
}

// The same with a MessageHandler and TestPermissions = Disabled.
codeunit 54131 "FRN D Reader Handler"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // :909 (as :787-:794).
    [Test]
    [HandlerFunctions('FrnMessage')]
    procedure D_Login()
    var
        Check: Codeunit "FRN Check";
    begin
        Message('FRN');
        Check.Login();
    end;

    // :917, :918: both rows are gone on BC; main's carry kept (runner issue 9538).
    [Test]
    procedure D_EarlierRows()
    var
        Check: Codeunit "FRN Check";
    begin
        Check.Equal(0, Check.Rows('INSERT', SessionId()) + Check.Rows('COMMIT', SessionId()), 'INSERT and COMMIT rows');
    end;

    [MessageHandler]
    procedure FrnMessage(Text: Text[1024])
    begin
    end;
}
