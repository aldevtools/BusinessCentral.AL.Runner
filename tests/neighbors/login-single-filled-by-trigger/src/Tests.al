codeunit 50350 "SH Lazy T"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure T0_ReadsNothing()
    begin
    end;

    [Test]
    procedure T1_Lazy()
    var
        Lazy: Codeunit "SH Lazy";
    begin
        Error('OBS %1', Lazy.Dump());
    end;

    [Test]
    procedure T2_LazySelf()
    var
        LazySelf: Codeunit "SH Lazy Self";
    begin
        Error('OBS %1', LazySelf.Dump());
    end;
}
