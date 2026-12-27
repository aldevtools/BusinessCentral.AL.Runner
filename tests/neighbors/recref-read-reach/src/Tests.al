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

    [Test]
    procedure OwnTriggers()
    var
        R: Record "Open OwnTriggers";
    begin
        if R.Get('B') then;
    end;

    [Test]
    procedure TableExtension()
    var
        R: Record "Open TableExtension";
    begin
        if R.Get('B') then;
    end;

    [Test]
    procedure FlowField()
    var
        R: Record "Open FlowField";
    begin
        if R.Get('B') then;
    end;

    [Test]
    procedure FlowFieldCalcField()
    var
        R: Record "Open FlowFieldCalcField";
    begin
        if R.Get('B') then;
    end;

    [Test]
    procedure TemporaryRef()
    var
        R: Record "Open TemporaryRef";
    begin
        if R.Get('B') then;
    end;

    [Test]
    procedure TemporaryRefTwoArgs()
    var
        R: Record "Open TemporaryRefTwoArgs";
    begin
        if R.Get('B') then;
    end;

    [Test]
    procedure VirtualTable()
    var
        R: Record "Open VirtualTable";
    begin
        if R.Get('B') then;
    end;

    [Test]
    procedure PlatformTable()
    var
        R: Record "Open PlatformTable";
    begin
        if R.Get('B') then;
    end;
}
