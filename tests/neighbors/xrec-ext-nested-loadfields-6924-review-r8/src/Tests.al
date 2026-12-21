codeunit 53160 "NR8 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NR8 Log";

    local procedure Start(Read: Boolean)
    var
        Row: Record "NR8 Row";
    begin
        Row.DeleteAll(false);
        Row.K := 'OLD2';
        Row.V := 'stored2';
        Row.Insert(false);
        Row.K := 'OLD3';
        Row.V := 'stored3';
        Row.Insert(false);
        Log.Reset(Read);
        Commit();
    end;

    // The xRec read after the nested Rename: main and head give the same outcome (refused, or the same observed text).
    local procedure Done()
    begin
        Error('read: %1', Log.GetText());
    end;

    [Test]
    procedure Insert_RenameOther_ReadXRec()
    var
        Row: Record "NR8 Row";
    begin
        Start(true);
        Row.K := 'NEW';
        Row.V := 'buf';
        Row.Insert(true);
        Done();
    end;

    [Test]
    procedure Insert_RenameOther_NoXRecRead()
    var
        Row: Record "NR8 Row";
    begin
        Start(false);
        Row.K := 'NEW';
        Row.V := 'buf';
        Row.Insert(true);
    end;

    [Test]
    procedure Delete_RenameOther_ReadXRec()
    var
        Row: Record "NR8 Row";
    begin
        Start(true);
        Row.Get('OLD3');
        Row.Delete(true);
        Done();
    end;

    [Test]
    procedure Delete_RenameOther_NoXRecRead()
    var
        Row: Record "NR8 Row";
    begin
        Start(false);
        Row.Get('OLD3');
        Row.Delete(true);
    end;

    [Test]
    procedure Modify_RenameOther_ReadXRec()
    var
        Row: Record "NR8 Row";
    begin
        Start(true);
        Row.Get('OLD3');
        Row.V := 'changed';
        Row.Modify(true);
        Done();
    end;
}
