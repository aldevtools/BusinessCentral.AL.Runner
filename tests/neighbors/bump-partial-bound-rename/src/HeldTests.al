// "PR W Switch" leaves the other company in the held records. Each writer names its audit tables and fails before its
// Rename; each reader then reads them. ReadsKey: the related field is in the primary key. ReadsField: it is not.
// One codeunit per reader: a test after a refused one of its codeunit is refused with it.

codeunit 78710 "PR W Switch"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure LeavesTheOtherCompany()
    var
        Holder: Codeunit "PR Holder";
    begin
        Holder.SwitchHelper();
        Holder.SwitchBound();
        Holder.SwitchCarrier();
    end;
}

codeunit 78711 "PR W Hlp"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure FailsBeforeTheRename()
    var
        AK: Record "PR AK Hlp";
        AF: Record "PR AF Hlp";
        Holder: Codeunit "PR Holder";
    begin
        if AK.IsEmpty() and AF.IsEmpty() then;
        Error('boom');
        Holder.RenameHelper();
    end;
}

codeunit 78712 "PR W Ctl"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure FailsBeforeTheRename()
    var
        AK: Record "PR AK Ctl";
        AF: Record "PR AF Ctl";
        Holder: Codeunit "PR Holder";
    begin
        if AK.IsEmpty() and AF.IsEmpty() then;
        Error('boom');
        Holder.RenameControl();
    end;
}

codeunit 78713 "PR W Man"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure FailsBeforeTheRename()
    var
        AK: Record "PR AK Man";
        AF: Record "PR AF Man";
        Holder: Codeunit "PR Holder";
    begin
        if AK.IsEmpty() and AF.IsEmpty() then;
        Error('boom');
        Holder.RenameBound();
    end;
}

codeunit 78714 "PR W Tab"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure FailsBeforeTheRename()
    var
        AK: Record "PR AK Tab";
        AF: Record "PR AF Tab";
        Holder: Codeunit "PR Holder";
    begin
        if AK.IsEmpty() and AF.IsEmpty() then;
        Error('boom');
        Holder.RenameCarrier();
    end;
}

codeunit 78721 "PR R Hlp"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure ReadsKeyHlp()
    var
        A: Record "PR AK Hlp";
    begin
        if A.IsEmpty() then;
    end;
}

codeunit 78725 "PR R Hlp Field"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure ReadsFieldHlp()
    var
        A: Record "PR AF Hlp";
    begin
        if A.IsEmpty() then;
    end;
}

codeunit 78722 "PR R Ctl"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure ReadsKeyCtl()
    var
        A: Record "PR AK Ctl";
    begin
        if A.IsEmpty() then;
    end;
}

codeunit 78726 "PR R Ctl Field"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure ReadsFieldCtl()
    var
        A: Record "PR AF Ctl";
    begin
        if A.IsEmpty() then;
    end;
}

codeunit 78723 "PR R Man"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure ReadsKeyMan()
    var
        A: Record "PR AK Man";
    begin
        if A.IsEmpty() then;
    end;
}

codeunit 78727 "PR R Man Field"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure ReadsFieldMan()
    var
        A: Record "PR AF Man";
    begin
        if A.IsEmpty() then;
    end;
}

codeunit 78724 "PR R Tab"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure ReadsKeyTab()
    var
        A: Record "PR AK Tab";
    begin
        if A.IsEmpty() then;
    end;
}

codeunit 78728 "PR R Tab Field"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure ReadsFieldTab()
    var
        A: Record "PR AF Tab";
    begin
        if A.IsEmpty() then;
    end;
}
