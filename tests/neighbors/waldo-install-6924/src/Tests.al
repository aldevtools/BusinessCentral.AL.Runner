codeunit 69350 "SI Trial Tests"
{
    Subtype = Test;

    [Test]
    procedure ReadsAnExistingSingleInstanceOnly()
    var
        Row: Record "SI Trial Row1";
    begin
        // B1's install routine 1 inserts it after raising the event C's subscriber handles
        Row.Get('ROW1');
    end;

    [Test]
    procedure WritesASingleInstanceGlobal()
    var
        Row: Record "SI Trial Row2";
    begin
        // B1's install routine 2 inserts it after raising the event C's subscriber handles
        Row.Get('ROW2');
    end;

    [Test]
    procedure FindsAMemoTheInstallFilled()
    var
        Row: Record "SI Trial Row3";
    begin
        // B1's install routine 3 inserts it after raising the event C's subscriber handles
        Row.Get('ROW3');
    end;

    [Test]
    procedure FillsAMemoItself()
    var
        Row: Record "SI Trial Row4";
    begin
        // B1's install routine 4 inserts it after raising the event C's subscriber handles
        Row.Get('ROW4');
    end;

    [Test]
    procedure WritesANonSingleInstanceCodeunit()
    var
        Row: Record "SI Trial Row5";
    begin
        // B1's install routine 5 inserts it after raising the event C's subscriber handles
        Row.Get('ROW5');
    end;

    [Test]
    procedure BindsASingleInstanceCodeunit()
    var
        Row: Record "SI Trial Row6";
    begin
        // B1's install routine 6 inserts it after raising the event C's subscriber handles
        Row.Get('ROW6');
    end;

    [Test]
    procedure MakesASingleInstanceAndLeavesItNew()
    var
        Row: Record "SI Trial Row7";
    begin
        // B1's install routine 7 inserts it after raising the event C's subscriber handles
        Row.Get('ROW7');
    end;

    [Test]
    procedure ReadsASingleInstanceWithARecordGlobal()
    var
        Row: Record "SI Trial Row8";
    begin
        // B1's install routine 8 inserts it after raising the event C's subscriber handles
        Row.Get('ROW8');
    end;

    [Test]
    procedure ReadsThroughASingleInstanceCodeunitGlobal()
    var
        Row: Record "SI Trial Row9";
    begin
        // B1's install routine 9 inserts it after raising the event C's subscriber handles
        Row.Get('ROW9');
    end;

}
