codeunit 50150 "LT NC Tests"
{
    Subtype = Test;

    local procedure Check(Shape: Code[50])
    var
        R: Record "LT NC Result";
    begin
        if not R.Get(Shape) then
            Error('no row');
        if R.Answer <> 'ok' then
            Error('%1', R.Answer);
    end;

    [Test]
    procedure BlankCountUserLogin()
    begin
        Check('BLANKCOUNTUSERLOGIN');
    end;

    [Test]
    procedure BlankCountRecordRefUserLogin()
    begin
        Check('BLANKCOUNTRECORDREFUSERLOGIN');
    end;

    [Test]
    procedure BlankCountAppTable()
    begin
        Check('BLANKCOUNTAPPTABLE');
    end;

    [Test]
    procedure BlankIsEmptyUserLogin()
    begin
        Check('BLANKISEMPTYUSERLOGIN');
    end;

    [Test]
    procedure BlankGetUserLogin()
    begin
        Check('BLANKGETUSERLOGIN');
    end;

    [Test]
    procedure BlankTemporaryCount()
    begin
        Check('BLANKTEMPORARYCOUNT');
    end;

    [Test]
    procedure NamedIsEmpty()
    begin
        Check('NAMEDISEMPTY');
    end;

    [Test]
    procedure NamedCount()
    begin
        Check('NAMEDCOUNT');
    end;

    [Test]
    procedure NamedCountFiltered()
    begin
        Check('NAMEDCOUNTFILTERED');
    end;

    [Test]
    procedure NamedFindFirst()
    begin
        Check('NAMEDFINDFIRST');
    end;

    [Test]
    procedure NamedFindEquals()
    begin
        Check('NAMEDFINDEQUALS');
    end;

    [Test]
    procedure NamedOpenRecordRefCount()
    begin
        Check('NAMEDOPENRECORDREFCOUNT');
    end;

    [Test]
    procedure NamedGet()
    begin
        Check('NAMEDGET');
    end;

    [Test]
    procedure NamedFindSet()
    begin
        Check('NAMEDFINDSET');
    end;

    [Test]
    procedure NamedFindFirstChar()
    begin
        Check('NAMEDFINDFIRSTCHAR');
    end;

    [Test]
    procedure NamedAppTableIsEmpty()
    begin
        Check('NAMEDAPPTABLEISEMPTY');
    end;

    [Test]
    procedure NamedCaptionTableCount()
    begin
        Check('NAMEDCAPTIONTABLECOUNT');
    end;

    [Test]
    procedure PerCompanyInstallCount()
    begin
        Check('COMPANYCOUNT');
    end;
}
