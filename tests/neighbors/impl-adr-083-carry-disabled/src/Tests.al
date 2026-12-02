// Row 1: a Disabled codeunit whose OnRun is refused writes ARC Other; a later codeunit reads it.
codeunit 58320 "ARC A OnRun Disabled"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    trigger OnRun()
    var
        D: Date;
    begin
        Evaluate(D, '1D');
    end;

    [Test]
    procedure A1_WritesOther()
    var
        Other: Record "ARC Other";
    begin
        Other.Code := 'A';
        Other.Insert();
    end;
}

codeunit 58321 "ARC B Reads Other"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure B1_ReadsOther()
    var
        Other: Record "ARC Other";
    begin
        if Other.Count() <> 1 then
            Error('count %1', Other.Count());
    end;
}

// Row 2: a Disabled codeunit's test touches the table of the refused install code and copies its rows; a later codeunit
// reads the copies.
codeunit 58322 "ARC C Install Disabled"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure C1_CopiesInstallRows()
    var
        Row: Record "ARC Row";
        Copy: Record "ARC Copy";
    begin
        if Row.FindSet() then
            repeat
                Copy.Code := Row.Code;
                Copy.Insert();
            until Row.Next() = 0;
    end;
}

codeunit 58323 "ARC D Reads Copies"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure D1_ReadsCopies()
    var
        Copy: Record "ARC Copy";
    begin
        if Copy.Count() <> 1 then
            Error('count %1', Copy.Count());
    end;
}

// Row 3 (control, main's path): a Disabled codeunit's test is refused after it wrote ARC Refused Out; a later codeunit
// reads it.
codeunit 58324 "ARC E Refused Test Disabled"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure E1_WritesThenRefused()
    var
        Out: Record "ARC Refused Out";
        D: Date;
    begin
        Out.Code := 'E';
        Out.Insert();
        Evaluate(D, '1D');
    end;
}

codeunit 58325 "ARC F Reads Refused Out"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure F1_ReadsRefusedOut()
    var
        Out: Record "ARC Refused Out";
    begin
        if Out.Count() <> 1 then
            Error('count %1', Out.Count());
    end;
}

// Row 4: a later codeunit that reads nothing an earlier one wrote.
codeunit 58326 "ARC G Reads Nothing"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure G1_ReadsNothing()
    var
        N: Integer;
    begin
        N := 2;
        if N * 2 <> 4 then
            Error('arithmetic');
    end;
}
