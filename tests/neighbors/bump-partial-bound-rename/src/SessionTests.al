// Each writer fails before its Rename; each reader then reads the audit table of its cell. The readers run after all writers.

// Runs as a whole: main and head know what it left, unless a later codeunit leaves a carry its tables do not bound.
codeunit 78596 "PR W Known"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure WritesAndPasses()
    var
        K: Record "PR Known";
    begin
        if K.Insert() then;
        Commit();
    end;
}

codeunit 78599 "PR W Link Seed"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure LeavesARowAndFails()
    var
        Seed: Record "PR Link Seed";
    begin
        if Seed.Insert() then;
        Commit();
        Error('boom');
    end;
}

codeunit 78600 "PR W Ses Key Write"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure FailsBeforeTheRename()
    var
        A: Record "PR A Ses Key Write";
        P: Record "PR P Ses Key Write";
    begin
        if A.IsEmpty() then;
        Error('boom');
        P.Rename('B');
    end;
}

codeunit 78601 "PR W Ses Fld Write"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure FailsBeforeTheRename()
    var
        A: Record "PR A Ses Fld Write";
        P: Record "PR P Ses Fld Write";
    begin
        if A.IsEmpty() then;
        Error('boom');
        P.Rename('B');
    end;
}

codeunit 78602 "PR W Ses Key Run"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure FailsBeforeTheRename()
    var
        P: Record "PR P Ses Key Run";
    begin
        Error('boom');
        P.Rename('B');
    end;
}

codeunit 78603 "PR W Ses Fld Run"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure FailsBeforeTheRename()
    var
        P: Record "PR P Ses Fld Run";
    begin
        Error('boom');
        P.Rename('B');
    end;
}

codeunit 78604 "PR W Link Key Write"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure FailsBeforeTheRename()
    var
        P: Record "PR P Link Key Write";
        Seed: Record "PR Link Seed";
    begin
        if Seed.IsEmpty() then;
        Error('boom');
        P.Rename('B');
    end;
}

codeunit 78605 "PR W Link Fld Write"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure FailsBeforeTheRename()
    var
        P: Record "PR P Link Fld Write";
        Seed: Record "PR Link Seed";
    begin
        if Seed.IsEmpty() then;
        Error('boom');
        P.Rename('B');
    end;
}

codeunit 78606 "PR W Link Key Run"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure FailsBeforeTheRename()
    var
        P: Record "PR P Link Key Run";
        Seed: Record "PR Link Seed";
    begin
        if Seed.IsEmpty() then;
        Error('boom');
        P.Rename('B');
    end;
}

codeunit 78607 "PR W Link Fld Run"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure FailsBeforeTheRename()
    var
        P: Record "PR P Link Fld Run";
        Seed: Record "PR Link Seed";
    begin
        if Seed.IsEmpty() then;
        Error('boom');
        P.Rename('B');
    end;
}

codeunit 78608 "PR W Ses Other Tab"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure FailsBeforeTheRename()
    var
        A: Record "PR A Ses Other Tab";
        P: Record "PR P Ses Other Tab";
        U: Record "PR Unrelated";
    begin
        if A.IsEmpty() then;
        Error('boom');
        U.ChangeCompany('PR OTHER');
        P.Rename('B');
    end;
}

codeunit 78609 "PR W Ses Global"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    var
        P: Record "PR P Ses Global";

    [Test]
    procedure FailsBeforeTheRename()
    var
        A: Record "PR A Ses Global";
    begin
        if A.IsEmpty() then;
        Error('boom');
        P.Rename('B');
    end;
}

codeunit 78610 "PR W Ses Empty Name"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure FailsBeforeTheRename()
    var
        A: Record "PR A Ses Empty Name";
        P: Record "PR P Ses Empty Name";
    begin
        if A.IsEmpty() then;
        Error('boom');
        P.ChangeCompany('');
        P.Rename('B');
    end;
}

codeunit 78611 "PR W Ses Key Modify"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure FailsBeforeTheRename()
    var
        A: Record "PR A Ses Key Modify";
        P: Record "PR P Ses Key Modify";
    begin
        if A.IsEmpty() then;
        Error('boom');
        P.ChangeCompany('PR OTHER');
        P.Rename('B');
    end;
}

codeunit 78612 "PR W Oth Global"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    var
        P: Record "PR P Oth Global";

    [Test]
    procedure ANamesTheOtherCompany()
    begin
        if P.ChangeCompany('PR OTHER') then;
    end;

    [Test]
    procedure FailsBeforeTheRename()
    var
        A: Record "PR A Oth Global";
    begin
        if A.IsEmpty() then;
        Error('boom');
        P.Rename('B');
    end;
}

codeunit 78613 "PR W Oth Single"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure FailsBeforeTheRename()
    var
        A: Record "PR A Oth Single";
        Keeper: Codeunit "PR Keeper";
    begin
        if A.IsEmpty() then;
        Error('boom');
        Keeper.RenameKept();
    end;
}

codeunit 78630 "PR R Ses Key Write"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure ReadsSesKeyWrite()
    var
        A: Record "PR A Ses Key Write";
    begin
        if A.IsEmpty() then;
    end;
}

codeunit 78631 "PR R Ses Fld Write"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure ReadsSesFldWrite()
    var
        A: Record "PR A Ses Fld Write";
    begin
        if A.IsEmpty() then;
    end;
}

codeunit 78632 "PR R Ses Key Run"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure ReadsSesKeyRun()
    var
        A: Record "PR Known";
    begin
        if A.IsEmpty() then;
    end;
}

codeunit 78633 "PR R Ses Fld Run"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure ReadsSesFldRun()
    var
        A: Record "PR Known";
    begin
        if A.IsEmpty() then;
    end;
}

codeunit 78634 "PR R Link Key Write"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure ReadsLinkKeyWrite()
    var
        A: Record "PR A Link Key Write";
    begin
        if A.IsEmpty() then;
    end;
}

codeunit 78635 "PR R Link Fld Write"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure ReadsLinkFldWrite()
    var
        A: Record "PR A Link Fld Write";
    begin
        if A.IsEmpty() then;
    end;
}

codeunit 78636 "PR R Link Key Run"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure ReadsLinkKeyRun()
    var
        A: Record "PR Known";
    begin
        if A.IsEmpty() then;
    end;
}

codeunit 78637 "PR R Link Fld Run"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure ReadsLinkFldRun()
    var
        A: Record "PR Known";
    begin
        if A.IsEmpty() then;
    end;
}

codeunit 78638 "PR R Ses Other Tab"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure ReadsSesOtherTab()
    var
        A: Record "PR A Ses Other Tab";
    begin
        if A.IsEmpty() then;
    end;
}

codeunit 78639 "PR R Ses Global"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure ReadsSesGlobal()
    var
        A: Record "PR A Ses Global";
    begin
        if A.IsEmpty() then;
    end;
}

codeunit 78640 "PR R Ses Empty Name"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure ReadsSesEmptyName()
    var
        A: Record "PR A Ses Empty Name";
    begin
        if A.IsEmpty() then;
    end;
}

codeunit 78641 "PR R Ses Key Modify"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure ReadsSesKeyModify()
    var
        A: Record "PR A Ses Key Modify";
    begin
        if A.IsEmpty() then;
    end;
}

codeunit 78642 "PR R Oth Global"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure ReadsOthGlobal()
    var
        A: Record "PR A Oth Global";
    begin
        if A.IsEmpty() then;
    end;
}

codeunit 78643 "PR R Oth Single"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure ReadsOthSingle()
    var
        A: Record "PR A Oth Single";
    begin
        if A.IsEmpty() then;
    end;
}
