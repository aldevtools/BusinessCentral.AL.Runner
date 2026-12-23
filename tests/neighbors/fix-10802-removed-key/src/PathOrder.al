// The order of one app's table extensions is the byte order of the percent-encoded source path, as the package stores it
// (assumption table-extension-key-order).
codeunit 71349 "Chk RK Path Order"
{
    Subtype = Test;

    [Test]
    procedure PathOrder_Auml()
    begin
        Check(Database::"Chk RK P Auml");
    end;

    [Test]
    procedure PathOrder_Eacute()
    begin
        Check(Database::"Chk RK P Eacute");
    end;

    [Test]
    procedure PathOrder_Sharps()
    begin
        Check(Database::"Chk RK P Sharps");
    end;

    [Test]
    procedure PathOrder_NaCase()
    begin
        Check(Database::"Chk RK P NaCase");
    end;

    [Test]
    procedure PathOrder_Folder()
    begin
        Check(Database::"Chk RK P Folder");
    end;

    [Test]
    procedure PathOrder_Cyrillic()
    begin
        Check(Database::"Chk RK P Cyrillic");
    end;

    [Test]
    procedure PathOrder_Dotless()
    begin
        Check(Database::"Chk RK P Dotless");
    end;

    [Test]
    procedure PathOrder_Surrogate()
    begin
        Check(Database::"Chk RK P Surrogate");
    end;

    [Test]
    procedure PathOrder_Brace()
    begin
        Check(Database::"Chk RK P Brace");
    end;

    [Test]
    procedure PathOrder_HashDollar()
    begin
        Check(Database::"Chk RK P HashDollar");
    end;

    [Test]
    procedure PathOrder_Caret()
    begin
        Check(Database::"Chk RK P Caret");
    end;

    [Test]
    procedure PathOrder_UmlHyphen()
    begin
        Check(Database::"Chk RK P UmlHyphen");
    end;

    [Test]
    procedure PathOrder_UmlBang()
    begin
        Check(Database::"Chk RK P UmlBang");
    end;

    [Test]
    procedure PathOrder_UmlDollar()
    begin
        Check(Database::"Chk RK P UmlDollar");
    end;

    [Test]
    procedure PathOrder_SpaceHash()
    begin
        Check(Database::"Chk RK P SpaceHash");
    end;

    [Test]
    procedure PathOrder_BraceUml()
    begin
        Check(Database::"Chk RK P BraceUml");
    end;

    [Test]
    procedure PathOrder_Percent()
    begin
        Check(Database::"Chk RK P Percent");
    end;

    [Test]
    procedure PathOrder_Backtick()
    begin
        Check(Database::"Chk RK P Backtick");
    end;

    local procedure Check(TableNo: Integer)
    var
        KeyRow: Record "Key";
        Found: Text;
    begin
        KeyRow.SetRange(TableNo, TableNo);
        if KeyRow.FindSet() then
            repeat
                Found += Format(KeyRow."No.") + '=' + KeyRow."Key" + ';';
            until KeyRow.Next() = 0;
        if Found <> '1=Id;2=First;3=Second;4=$systemId;' then
            Error('keys %1', Found);
    end;
}
