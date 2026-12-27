codeunit 70190 "RecRef Reach Tests"
{
    Subtype = Test;

    [Test]
    procedure ReadsRunTimeNumber()
    var
        R: Record "Open ReadsRunTimeNumber";
    begin
        if R.Get('B') then;
    end;

    [Test]
    procedure ReadsStaticNumber()
    var
        R: Record "Open ReadsStaticNumber";
    begin
        if R.Get('B') then;
    end;

    [Test]
    procedure Insert()
    var
        R: Record "Open Insert";
    begin
        if R.Get('B') then;
    end;

    [Test]
    procedure Modify()
    var
        R: Record "Open Modify";
    begin
        if R.Get('B') then;
    end;

    [Test]
    procedure Delete()
    var
        R: Record "Open Delete";
    begin
        if R.Get('B') then;
    end;

    [Test]
    procedure Rename()
    var
        R: Record "Open Rename";
    begin
        if R.Get('B') then;
    end;

    [Test]
    procedure DeleteAll()
    var
        R: Record "Open DeleteAll";
    begin
        if R.Get('B') then;
    end;

    [Test]
    procedure Validate()
    var
        R: Record "Open Validate";
    begin
        if R.Get('B') then;
    end;

    [Test]
    procedure HandedOn()
    var
        R: Record "Open HandedOn";
    begin
        if R.Get('B') then;
    end;

    [Test]
    procedure InVariant()
    var
        R: Record "Open InVariant";
    begin
        if R.Get('B') then;
    end;

    [Test]
    procedure UnlistedCall()
    var
        R: Record "Open UnlistedCall";
    begin
        if R.Get('B') then;
    end;
}
